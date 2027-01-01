#!/usr/bin/env python3
"""
fqsign — 番茄 App 网关签名与解密库（纯 Python，零第三方依赖）

包含：
  * SM3 哈希                    (GB/T 32905-2016)
  * Simon 分组密码               (128-bit key / 64-bit block / 72 rounds)
  * 有序 protobuf 编码
  * x-argus (ArgusBean551)
  * x-ladon (34 轮 ARX)
  * x-khronos / x-ss-req-ticket / x-ss-stub
  * CM 握手 + 正文 AES-CBC 解密    (3072-bit MODP DH)
  * Go 风格 query 规范化（签名串必须与实发 URL 逐字节一致）

与 Rust 参考实现（fanqie-pure-reader）和 Dart 实现（OriginalBook_Flutter）
逐字节一致，已用黄金向量校验。
"""
from __future__ import annotations

import base64
import gzip
import hashlib
import os
import random
import struct
import time
import zlib

MASK32 = 0xFFFFFFFF
MASK64 = 0xFFFFFFFFFFFFFFFF


# --------------------------------------------------------------------------
# SM3
# --------------------------------------------------------------------------
_SM3_IV = [
    0x7380166F, 0x4914B2B9, 0x172442D7, 0xDA8A0600,
    0xA96F30BC, 0x163138AA, 0xE38DEE4D, 0xB0FB0E4E,
]


def _rotl32(a: int, k: int) -> int:
    k &= 31
    a &= MASK32
    if k == 0:
        return a
    return ((a << k) | (a >> (32 - k))) & MASK32


def _sm3_p0(x: int) -> int:
    return (x ^ _rotl32(x, 9) ^ _rotl32(x, 17)) & MASK32


def _sm3_p1(x: int) -> int:
    return (x ^ _rotl32(x, 15) ^ _rotl32(x, 23)) & MASK32


def _sm3_cf(v, block: bytes, off: int):
    w = [0] * 68
    for i in range(16):
        p = off + i * 4
        w[i] = int.from_bytes(block[p:p + 4], "big")
    for j in range(16, 68):
        w[j] = (_sm3_p1(w[j - 16] ^ w[j - 9] ^ _rotl32(w[j - 3], 15))
                ^ _rotl32(w[j - 13], 7) ^ w[j - 6]) & MASK32
    w1 = [(w[j] ^ w[j + 4]) & MASK32 for j in range(64)]

    a, b, c, d, e, f, g, h = v
    for j in range(64):
        tj = 0x79CC4519 if j < 16 else 0x7A879D8A
        ss1 = _rotl32((_rotl32(a, 12) + e + _rotl32(tj, j)) & MASK32, 7)
        ss2 = ss1 ^ _rotl32(a, 12)
        if j < 16:
            ff = a ^ b ^ c
            gg = e ^ f ^ g
        else:
            ff = (a & b) | (a & c) | (b & c)
            gg = (e & f) | ((~e & MASK32) & g)
        tt1 = (ff + d + ss2 + w1[j]) & MASK32
        tt2 = (gg + h + ss1 + w[j]) & MASK32
        d, c, b, a = c, _rotl32(b, 9), a, tt1
        h, g, f, e = g, _rotl32(f, 19), e, _sm3_p0(tt2)
    return [a ^ v[0], b ^ v[1], c ^ v[2], d ^ v[3],
            e ^ v[4], f ^ v[5], g ^ v[6], h ^ v[7]]


def sm3(data: bytes) -> bytes:
    stored = bytes(data)
    orig_len = len(stored)
    padded = bytearray(stored)
    padded.append(0x80)
    reserve = (orig_len % 64) + 1
    range_end = 56
    if range_end < reserve:
        range_end += 64
    padded.extend(b"\x00" * (range_end - reserve))
    padded.extend(struct.pack(">Q", orig_len * 8))

    v = list(_SM3_IV)
    for i in range(len(padded) // 64):
        v = _sm3_cf(v, padded, i * 64)
    return b"".join(struct.pack(">I", x & MASK32) for x in v)


# --------------------------------------------------------------------------
# Simon（argus 用）
# --------------------------------------------------------------------------
_SIMON_Z = 0x3DC94C3A046D678B


def _rotl64(v: int, n: int) -> int:
    n &= 63
    v &= MASK64
    if n == 0:
        return v
    return ((v << n) | (v >> (64 - n))) & MASK64


def _rotr64(v: int, n: int) -> int:
    n &= 63
    v &= MASK64
    if n == 0:
        return v
    return ((v >> n) | (v << (64 - n))) & MASK64


def _simon_expand(k: list) -> list:
    key = list(k) + [0] * (72 - len(k))
    for i in range(4, 72):
        tmp = _rotr64(key[i - 1], 3)
        tmp ^= key[i - 3]
        tmp ^= _rotr64(tmp, 1)
        bit = (_SIMON_Z >> ((i - 4) % 62)) & 1
        key[i] = ((~key[i - 4]) & MASK64) ^ tmp ^ bit ^ 3
        key[i] &= MASK64
    return key


def simon_encrypt(pt: list, k: list) -> list:
    key = _simon_expand(k)
    x, y = pt[0] & MASK64, pt[1] & MASK64
    for r in range(72):
        tmp = y
        f = (_rotl64(y, 1) & _rotl64(y, 8)) & MASK64
        y = (x ^ f ^ _rotl64(y, 2) ^ key[r]) & MASK64
        x = tmp
    return [x, y]


# --------------------------------------------------------------------------
# 有序 protobuf 编码
# --------------------------------------------------------------------------
def _write_varint(out: bytearray, v: int) -> None:
    x = v & MASK32
    while x >= 128:
        out.append((x & 127) | 128)
        x >>= 7
    out.append(x & 127)


class ProtoBuf:
    def __init__(self) -> None:
        self._fields = []   # (idx, typ, value)

    def put_varint(self, idx: int, v: int) -> None:
        self._fields.append((idx, 0, v & MASK32))

    def put_bytes(self, idx: int, data: bytes) -> None:
        self._fields.append((idx, 2, bytes(data)))

    def put_utf8(self, idx: int, s: str) -> None:
        self.put_bytes(idx, s.encode("utf-8"))

    def put_protobuf(self, idx: int, nested: "ProtoBuf") -> None:
        self.put_bytes(idx, nested.to_buf())

    def to_buf(self) -> bytes:
        out = bytearray()
        for idx, typ, val in self._fields:
            _write_varint(out, (idx << 3) | typ)
            if typ == 0:
                _write_varint(out, val)
            else:
                _write_varint(out, len(val))
                out.extend(val)
        return bytes(out)


# --------------------------------------------------------------------------
# x-argus
# --------------------------------------------------------------------------
SIGN_KEY = bytes.fromhex(
    "fc78e0a9657a0c748ce51559903ccf03510e51d3cff232d71343e88a321c5304")
AES_KEY = bytes.fromhex("d31e3718288a1027baab59f146a09a9c")
AES_IV = bytes.fromhex("ea180a0336ed352fcd24e4d50018ae54")

PREFIX_551 = bytes([0xF2, 0x81])
MAGIC8_551 = bytes([0xF2, 0xF7, 0xFC, 0xFF, 0xF2, 0xF7, 0xFC, 0xFF])
TAIL9_551 = bytes([0xEA, 0xFB, 0x2C, 0xFE, 0x85, 0x68, 0x51, 0x91, 0x54])


def _pkcs7(data: bytes, block: int = 16) -> bytes:
    pad = block - len(data) % block
    return bytes(data) + bytes([pad]) * pad


def _aes_cbc_encrypt(data: bytes, key: bytes, iv: bytes) -> bytes:
    try:
        from Crypto.Cipher import AES
    except ImportError:  # 没装 pycryptodome：退回纯 Python 实现（scripts/fq_aes.py）
        import fq_aes
        return fq_aes.cbc_encrypt(data, key, iv)
    return AES.new(key, AES.MODE_CBC, iv).encrypt(data)


def _aes_cbc_decrypt(data: bytes, key: bytes, iv: bytes) -> bytes:
    try:
        from Crypto.Cipher import AES
    except ImportError:  # 没装 pycryptodome：退回纯 Python 实现（scripts/fq_aes.py）
        import fq_aes
        return fq_aes.cbc_decrypt(data, key, iv)
    return AES.new(key, AES.MODE_CBC, iv).decrypt(data)


def argus_body_hash(stub_hex: str) -> bytes:
    raw = b"\x00" * 16 if not stub_hex else bytes.fromhex(stub_hex)
    return sm3(raw)[:6]


def argus_query_hash(query: str) -> bytes:
    raw = b"\x00" * 16 if not query else query.encode("utf-8")
    return sm3(raw)[:6]


def _argus_encrypt_551(bean: ProtoBuf) -> str:
    pb = _pkcs7(bean.to_buf())

    key = [int.from_bytes(SIGN_KEY[i * 8:(i + 1) * 8], "little") for i in range(4)]
    enc = bytearray()
    for i in range(len(pb) // 16):
        a = int.from_bytes(pb[i * 16:i * 16 + 8], "little")
        b = int.from_bytes(pb[i * 16 + 8:i * 16 + 16], "little")
        c0, c1 = simon_encrypt([a, b], key)
        enc += c0.to_bytes(8, "little") + c1.to_bytes(8, "little")

    un = MAGIC8_551 + bytes(enc) + TAIL9_551
    buf = bytearray(len(un))
    buf[:8] = MAGIC8_551
    for i in range(8, len(un)):
        buf[i] = un[i] ^ MAGIC8_551[i % 8]

    rev = bytes(buf)[::-1] + bytes([0x61, 0x6F])
    out = _aes_cbc_encrypt(_pkcs7(rev), AES_KEY, AES_IV)
    return base64.b64encode(PREFIX_551 + out).decode()


def argus_sign(query: str, stub_hex: str, ts: int, device_id: str,
               install_id: str, version_name: str = "",
               aid: int = 1967, license_id: int = 1611921764,
               rand_field: int | None = None) -> str:
    """生成 x-argus（ArgusBean551 布局）。"""
    rand_field = rand_field if rand_field is not None else random.getrandbits(32)
    b = ProtoBuf()
    b.put_varint(1, 1077940818)
    b.put_varint(2, 2)
    b.put_varint(3, rand_field)
    b.put_utf8(4, str(aid))
    b.put_utf8(5, device_id)
    b.put_utf8(6, str(license_id))
    b.put_utf8(7, version_name)
    b.put_utf8(8, "v04.04.05-ov-android")
    b.put_varint(9, 134744640)
    b.put_bytes(10, b"\x00" * 8)
    b.put_varint(11, 0)
    b.put_varint(12, (ts << 1) & MASK32)
    b.put_bytes(13, argus_body_hash(stub_hex))
    b.put_bytes(14, argus_query_hash(query))

    sub15 = ProtoBuf()
    sub15.put_varint(1, 1)
    sub15.put_varint(2, 1)
    sub15.put_varint(3, 1)
    sub15.put_varint(7, 0xC792ECCC)
    b.put_protobuf(15, sub15)

    b.put_utf8(16, install_id)
    b.put_utf8(20, "none")
    b.put_varint(21, 738)

    sub23 = ProtoBuf()
    sub23.put_utf8(1, "NX551J")
    sub23.put_varint(2, 8196)
    sub23.put_varint(4, 0x80E0D800)
    b.put_protobuf(23, sub23)

    b.put_varint(25, 2)
    return _argus_encrypt_551(b)


# --------------------------------------------------------------------------
# x-ladon
# --------------------------------------------------------------------------
def _ladon_expand(md5_hex: str) -> bytes:
    ht = bytearray(288)
    src = md5_hex.encode()[:32]
    ht[:len(src)] = src

    def load(off: int) -> int:
        return int.from_bytes(ht[off:off + 8], "little")

    b0, b8 = load(0), load(8)
    temp = [load(0), load(8), load(16), load(24)]
    del temp[0:2]

    for i in range(34):
        x9 = b0
        x8 = _rotr64(b8, 8)
        x8 = (x8 + x9) & MASK64
        x8 ^= i
        temp.append(x8)
        x8 ^= _rotl64(x9, 3)
        ht[(i + 1) * 8:(i + 1) * 8 + 8] = x8.to_bytes(8, "little")
        b0 = x8
        b8 = temp.pop(0)
    return bytes(ht)


def _ladon_block(ht: bytes, block: bytes) -> bytes:
    d0 = int.from_bytes(block[:8], "little")
    d1 = int.from_bytes(block[8:16], "little")
    for i in range(34):
        h = int.from_bytes(ht[i * 8:i * 8 + 8], "little")
        d1 = h ^ ((d0 + _rotr64(d1, 8)) & MASK64)
        d1 &= MASK64
        d0 = (d1 ^ _rotl64(d0, 3)) & MASK64
    return d0.to_bytes(8, "little") + d1.to_bytes(8, "little")


def ladon_encrypt_raw(md5_hex: str, data: bytes) -> bytes:
    ht = _ladon_expand(md5_hex)
    size = len(data)
    pad = 16 - size % 16
    buf = bytes(data) + bytes([pad]) * pad
    out = bytearray()
    for i in range(len(buf) // 16):
        out += _ladon_block(ht, buf[i * 16:i * 16 + 16])
    return bytes(out)


def ladon_sign(ts: int, lc_id: int, aid: int, random_bytes: bytes,
               license_id: int = 1611921764) -> str:
    data = f"{ts}-{license_id}-{aid}".encode()
    keygen = bytes(random_bytes) + str(aid).encode()
    md5_hex = hashlib.md5(keygen).hexdigest()
    enc = ladon_encrypt_raw(md5_hex, data)
    return base64.b64encode(bytes(random_bytes) + enc).decode()


# --------------------------------------------------------------------------
# 请求头组装
# --------------------------------------------------------------------------
def canonical_query(params: dict) -> str:
    """Go url.Values.Encode：key 排序、百分号编码、空格→+、*→%2A。"""
    from urllib.parse import quote

    def enc(s: str) -> str:
        return quote(str(s), safe="-_.~").replace("%20", "+").replace("*", "%2A")

    return "&".join(f"{enc(k)}={enc(v)}" for k, v in sorted(params.items()))


def build_headers(query: str, device_id: str, install_id: str,
                  body: str | None = None, ts: int | None = None,
                  aid: int = 1967, license_id: int = 1611921764,
                  gorgon: bool = False) -> dict:
    """生成 x-ss-req-ticket / x-khronos / x-ladon / x-argus (+ x-ss-stub)。"""
    ts = ts if ts is not None else int(time.time())
    version_name = ""
    # aid 必须取自 query（正文 mget 用 aid=3040，其余 1967），
    # 且 x-ladon 与 x-argus 都要用同一个 aid。
    for part in query.split("&"):
        if part.startswith("version_name="):
            version_name = part.split("=", 1)[1]
        elif part.startswith("aid="):
            try:
                aid = int(part.split("=", 1)[1])
            except ValueError:
                pass

    if body is None:
        stub_hex = ""
    elif isinstance(body, (bytes, bytearray)):
        stub_hex = hashlib.md5(bytes(body)).hexdigest() if body else ""
    else:
        stub_hex = hashlib.md5(body.encode()).hexdigest() if body else ""
    headers = {
        "x-ss-req-ticket": str(ts * 1000),
        "x-khronos": str(ts),
        "x-ladon": ladon_sign(ts, license_id, aid, os.urandom(4)),
        "x-argus": argus_sign(query, stub_hex, ts, device_id, install_id, version_name),
    }
    if stub_hex:
        headers["x-ss-stub"] = stub_hex
    if gorgon:
        headers["x-gorgon"] = x_gorgon(query, ts)
    return headers


# --------------------------------------------------------------------------
# 公共参数集（724 —— 书架/目录/资料/评论都用它）
# --------------------------------------------------------------------------
BASE_724 = {
    "ac": "wifi",
    "aid": "1967",
    "app_name": "novelapp",
    "channel": "xiaomi_1967_64",
    "compliance_status": "0",
    "device_brand": "Redmi",
    "device_platform": "android",
    "device_type": "25053RT47C",
    "dpi": "520",
    "dragon_device_type": "phone",
    "host_abi": "arm64-v8a",
    "is_android_pad_screen": "0",
    "language": "zh",
    "manifest_version_code": "72432",
    "need_personal_recommend": "1",
    "os": "android",
    "os_api": "36",
    "os_version": "16",
    "player_so_load": "1",
    "pv_player": "72432",
    "resolution": "1280*2620",
    "rom_version": "miui_V816_OS3.0.9.0.WOLCNXM",
    "ssmix": "a",
    "update_version_code": "72432",
    "version_code": "72432",
    "version_name": "7.2.4.32",
}


# --------------------------------------------------------------------------
# CM：3072-bit MODP DH + AES-CBC（正文解密）
# --------------------------------------------------------------------------
CM_PRIME = int(
    "ffffffffffffffffc90fdaa22168c234c4c6628b80dc1cd129024e088a67cc74"
    "020bbea63b139b22514a08798e3404ddef9519b3cd3a431b302b0a6df25f1437"
    "4fe1356d6d51c245e485b576625e7ec6f44c42e9a637ed6b0bff5cb6f406b7ed"
    "ee386bfb5a899fa5ae9f24117c4b1fe649286651ece45b3dc2007cb8a163bf05"
    "98da48361c55d39a69163fa8fd24cf5f83655d23dca3ad961c62f356208552bb"
    "9ed529077096966d670c354e4abc9804f1746c08ca237327ffffffffffffffff", 16)
CM_G = 2
DH_REQ_KEY = bytes.fromhex("ac25c67ddd8f38c1b37a2348828e222e")


class CM:
    """一次握手，用于解密本章所有章节。"""

    def __init__(self) -> None:
        self._priv = int.from_bytes(os.urandom(32), "big")
        pub = pow(CM_G, self._priv, CM_PRIME)
        raw = pub.to_bytes((pub.bit_length() + 7) // 8, "big")
        if raw and raw[0] & 0x80:
            raw = b"\x00" + raw      # Java BigInteger.toByteArray
        self._iv = os.urandom(16)
        self._pub = raw

    def handshake(self) -> str:
        ct = _aes_cbc_encrypt(_pkcs7(self._pub), DH_REQ_KEY, self._iv)
        return base64.b64encode(self._iv + ct).decode()

    def decrypt(self, server_key_b64: str, content_b64: str) -> str:
        if not server_key_b64 or not content_b64:
            return ""
        blob = base64.b64decode(content_b64)
        if len(blob) <= 16:
            return ""
        iv, ct = blob[:16], blob[16:]
        if len(ct) % 16:
            return ""
        server_key = int.from_bytes(base64.b64decode(server_key_b64), "big")
        shared = pow(server_key, self._priv, CM_PRIME)
        shared_bytes = shared.to_bytes((shared.bit_length() + 7) // 8, "big")
        if len(shared_bytes) < 32:
            return ""
        pt = _aes_cbc_decrypt(ct, shared_bytes[:32], iv)
        pad = pt[-1] if pt else 0
        if 1 <= pad <= 16 and pad <= len(pt):
            pt = pt[:-pad]
        if pt[:2] == b"\x1f\x8b":
            try:
                pt = gzip.decompress(pt)
            except Exception:
                pass
        return pt.decode("utf-8", "replace")


# --------------------------------------------------------------------------
# 设备身份（已实测可用；脚本可直接用，无需再跑 device_register）
# --------------------------------------------------------------------------
DEVICE_ID = os.environ.get("OB_DEVICE_ID", "4447944712936391")
INSTALL_ID = os.environ.get("OB_INSTALL_ID", "4447944712940487")
OPENUDID = os.environ.get("OB_OPENUDID", "eb14c4a8319ec729")
UID = os.environ.get("OB_UID", "2165407966301368")
UA = "com.dragon.read"

__all__ = [
    "sm3", "simon_encrypt", "ProtoBuf", "argus_sign", "ladon_sign",
    "canonical_query", "build_headers", "BASE_724", "CM",
    "DEVICE_ID", "INSTALL_ID", "OPENUDID", "UID", "UA",
]

# --------------------------------------------------------------------------
# x-gorgon（仅设备注册链条的 registerkey 需要；纯阅读 Registrar 启用 enable_gorgon）
# 移植自 Maicy0609/fanqie-api-collection crates/fqapi-core/src/sign/gorgon.rs
# --------------------------------------------------------------------------
def x_gorgon(param: str, ts: int | None = None, rnd: bytes | None = None) -> str:
    import hashlib as _h
    import os as _os

    ts = int(time.time()) if ts is None else int(ts)
    rnd = _os.urandom(2) if rnd is None else rnd
    md5_prefix = _h.md5(param.encode()).digest()[:4]
    data = list(md5_prefix) + [0, 0, 0, 0, 0, 1, 7, 4] + list(ts.to_bytes(4, "big"))
    table = list(range(256))
    r1, r2 = rnd[0], rnd[1]
    key = [74, 0, 22, r2, 71, 108, 0, r1]
    j = 0
    for i in range(256):
        j = (j + table[i] + key[i & 7]) & 0xFFFFFFFF
        j &= 255
        table[i] = table[j]
    dlen = len(data)
    k = 0
    for i in range(1, dlen + 1):
        idx = ((((i - 1) ^ 1) + ((i - 1) & 1)) << 1) & 255
        tv = table[idx]
        xorv = k ^ tv
        k = (((k | tv) << 1) - xorv) & 0xFFFFFFFF
        idx2 = k & 255
        tv2 = table[idx2]
        table[idx] = tv2
        table[idx2] = tv2
        enc_idx = ((tv2 | tv2) + (tv2 & tv2)) & 255
        data[i - 1] = (data[i - 1] ^ table[enc_idx]) & 255
    W2, W3, W4 = 0xFFFFFFAA, 85, 51
    len_inv = (~dlen) & 0xFFFFFFFF
    for i in range(1, dlen + 1):
        val = data[i - 1]
        val = ((val >> 4) & 15) | ((val & 15) << 4)
        data[i - 1] = val & 255
        if i == dlen:
            data[i - 1] = (val ^ data[0]) & 255
        else:
            nxt = data[i]
            data[i - 1] = ((val | nxt) - (val & nxt)) & 255
        val = data[i - 1]
        t1 = W2 & (val << 1)
        t2 = W3 & (val >> 1)
        val = t1 | t2
        t3 = val << 2
        t4 = W4 & (val >> 2)
        mix = (t3 & 0xFFFFFFCF) | t4
        high = (mix >> 4) & 15
        low = mix & 268435455
        mix = (low << 4) | high
        val = mix ^ len_inv
        data[i - 1] = val & 255
    out = bytes([132, 4, rnd[0], rnd[1], 0, 0]) + bytes(data)
    return out.hex()
