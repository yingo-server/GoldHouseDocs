#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""fqalgos —— 番茄算法实现与登记表（算法管理入口）。

每个算法在这里登记：上游源码出处（repo:file:line）、本仓库实现位置、自测状态。
`python3 scripts/algos_selftest.py` 用固定输入校验实现没有漂移。

实现分两处：
  - scripts/fqsign.py  —— 请求签名栈（SM3 / SIMON / x-argus / x-ladon / x-gorgon / CM 握手）
  - scripts/fqalgos.py  —— 本文件：DH 正文握手、设备注册链加解密（tt_encrypt / registerkey）
"""
from __future__ import annotations

import base64
import hashlib
import os
import random
import string

from fqsign import (  # noqa: F401 - 统一从 fqalgos 导出
    CM,
    build_headers,
    canonical_query,
    sm3,
    x_gorgon,
)

# --------------------------------------------------------------------------
# 算法登记表：source = 上游源码出处；impl = 本仓库实现；selftest = 自测项
# --------------------------------------------------------------------------
ALGO_REGISTRY: list[dict[str, str]] = [
    {
        "id": "argus",
        "name": "x-argus（ArgusBean551，SM3 + SIMON + AES-128-CBC + PB）",
        "source": "pure-reader rust/src/sign/argus.rs:13-120,177",
        "impl": "fqsign.py argus_sign / _argus_encrypt_551 / ProtoBuf",
        "selftest": "argus_51_deterministic + 与网关 app/upstream/sign.py 交叉比对",
    },
    {
        "id": "ladon",
        "name": "x-ladon（34 轮 ARX）",
        "source": "pure-reader rust/src/sign/ladon.rs:7,49,78,95",
        "impl": "fqsign.py ladon_sign / _ladon_expand / _ladon_block",
        "selftest": "ladon_deterministic",
    },
    {
        "id": "sm3",
        "name": "SM3 国密哈希",
        "source": "GB/T 32905；pure-reader rust/src/sign/sm3.rs:3,55,117",
        "impl": "fqsign.py sm3",
        "selftest": "sm3_abc / sm3_empty 标准向量",
    },
    {
        "id": "simon",
        "name": "SIMON-128 分组密码",
        "source": "pure-reader rust/src/sign/simon.rs:3,16,28,48",
        "impl": "fqsign.py simon_encrypt / _simon_expand",
        "selftest": "simon_roundtrip（argus 使用）",
    },
    {
        "id": "gorgon",
        "name": "x-gorgon 8404（registerkey 链需要）",
        "source": "maicy crates/fqapi-core/src/sign/gorgon.rs:76-166",
        "impl": "fqsign.py x_gorgon",
        "selftest": "gorgon_deterministic",
    },
    {
        "id": "cm",
        "name": "CM 正文握手（3072-bit MODP DH + AES-128-CBC + gzip）",
        "source": "pure-reader rust/src/upstream/cm.rs:17,42,74,92,108",
        "impl": "fqsign.py class CM",
        "selftest": "真实调用 057 正文接口",
    },
    {
        "id": "dh",
        "name": "DH 正文握手（3071-bit 素数 + AES-256-CBC）",
        "source": "pure-reader rust/src/upstream/dh.rs:10-143；upstream/mod.rs:35-47 validate_peer_pubkey",
        "impl": "fqalgos.py dh_generate_y / dh_decrypt_content / validate_peer_pubkey",
        "selftest": "dh_peer_pubkey（用 rust 测试同款 p=23,q=11）+ dh_self_handshake",
    },
    {
        "id": "tt_encrypt",
        "name": "设备注册体 tt_encrypt（SHA-512 + AES-128-CBC）",
        "source": "pure-reader rust/src/device/crypto.rs:18-56",
        "impl": "fqalgos.py tt_encrypt",
        "selftest": "tt_encrypt_deterministic + 解密回环",
    },
    {
        "id": "registerkey",
        "name": "registerkey 请求加密 / 响应解密",
        "source": "pure-reader rust/src/device/crypto.rs:58-126",
        "impl": "fqalgos.py encrypt_register_key_request / decrypt_register_key / reverse_hex",
        "selftest": "reverse_hex 12345 → 39300000000000000000000000000000（rust 同款向量）",
    },
    {
        "id": "decrypt_upstream",
        "name": "正文 AES 解密 decrypt_upstream（base64[iv16|ct] + AES-128-CBC + PKCS7 + gzip）",
        "source": "pure-reader rust/src/crypto.rs:196-224",
        "impl": "fqalgos.py decrypt_upstream（key = 设备 secret_key hex）",
        "selftest": "decrypt_upstream_roundtrip",
    },
    {
        "id": "v5",
        "name": "短剧 V5 签名（1433 行，含 v5_tables）",
        "source": "maicy crates/fqapi-core/src/sign/v5.rs:19-1100 + v5_tables.rs",
        "impl": "未移植（见 docs/ALGORITHMS.md §A.6）",
        "selftest": "-",
    },
    {
        "id": "shuqi",
        "name": "书旗加密口（x-sq-public / sign(row, SKEY) / xor_base64）",
        "source": "maicy upstream/shuqi/{params,request,crypto}.rs；pure-reader upstream/shuqi/*",
        "impl": "未移植（见 docs/ALGORITHMS.md §A.8）",
        "selftest": "-",
    },
    {
        "id": "abogus",
        "name": "a_bogus（fanqienovel.com web 目录）",
        "source": "pure-reader rust/src/sign/abogus.rs:398",
        "impl": "未移植（见 docs/ALGORITHMS.md §A.2）",
        "selftest": "-",
    },
    {
        "id": "cenc_spade",
        "name": "短剧 CENC-AES-CTR 解密 + spade 密钥派生",
        "source": "maicy endpoints/video.rs:28,2846,2880,4098,4151",
        "impl": "未移植（见 docs/ALGORITHMS.md §A.7）",
        "selftest": "-",
    },
]

# --------------------------------------------------------------------------
# DH 正文握手（pure-reader rust/src/upstream/dh.rs）
# --------------------------------------------------------------------------
DH_PRIME_DEC = (
    "2410312426921032588552076022197566074856950548502459942654116941958108831682612228890093858261341614673227141477904012196503648957050582631942730706805009223062734745341073406696246014589361659774041027169249453200378729434170325843778659198143763193776859869524088940195577346119843545301547043747207749969763750084308926339295559968882457872412993810129130294592999947926365264059284647209730384947211681434464714438488520940127459844288859336526896320919633919"
)
DH_PRIME = int(DH_PRIME_DEC)
DH_ORDER = (DH_PRIME - 1) // 2
DH_G = 2
DH_REQ_KEY_B64 = "rCXGfd2POMGzeiNIgo4iLg=="


def _pkcs7(data: bytes, block: int = 16) -> bytes:
    pad = block - len(data) % block
    return data + bytes([pad]) * pad


def _unpad(data: bytes) -> bytes:
    if not data:
        raise ValueError("empty plaintext")
    pad = data[-1]
    if pad < 1 or pad > 16 or data[-pad:] != bytes([pad]) * pad:
        raise ValueError("bad pkcs7 padding")
    return data[:-pad]


def _aes_cbc_encrypt(data: bytes, key: bytes, iv: bytes) -> bytes:
    try:
        from Crypto.Cipher import AES
    except ImportError:  # 没装 pycryptodome：退回纯 Python 实现（scripts/fq_aes.py）
        import fq_aes
        return fq_aes.cbc_encrypt(data, key, iv)
    return AES.new(key, AES.MODE_CBC, iv).encrypt(data)

    return AES.new(key, AES.MODE_CBC, iv).encrypt(data)


def _aes_cbc_decrypt(data: bytes, key: bytes, iv: bytes) -> bytes:
    try:
        from Crypto.Cipher import AES
    except ImportError:  # 没装 pycryptodome：退回纯 Python 实现（scripts/fq_aes.py）
        import fq_aes
        return fq_aes.cbc_decrypt(data, key, iv)
    return AES.new(key, AES.MODE_CBC, iv).decrypt(data)

    return AES.new(key, AES.MODE_CBC, iv).decrypt(data)


def java_big_int_bytes(n: int) -> bytes:
    """Java BigInteger.toByteArray：大端，最高位为 1 时前补 0x00。"""
    if n == 0:
        return b""
    b = n.to_bytes((n.bit_length() + 7) // 8, "big")
    return (b"\x00" + b) if (b[0] & 0x80) else b


def validate_peer_pubkey(y: int, p: int, q: int) -> None:
    """pure-reader rust/src/upstream/mod.rs:35-47。"""
    if y < 2 or y > p - 2:
        raise ValueError("peer public key out of range")
    if pow(y, q, p) != 1:
        raise ValueError("peer public key is not in the prime-order subgroup")


def dh_generate_y() -> tuple[str, int]:
    """返回 (base64(y) 请求头, 私钥 a)。对应 dh.rs:69 generate_y。"""
    priv = os.urandom(32)
    a = int.from_bytes(priv, "big")
    big_a = pow(DH_G, a, DH_PRIME)
    a_bytes = java_big_int_bytes(big_a)
    iv = os.urandom(16)
    key = base64.b64decode(DH_REQ_KEY_B64)
    ct = _aes_cbc_encrypt(_pkcs7(a_bytes), key, iv)
    return base64.b64encode(iv + ct).decode(), a


def dh_decrypt_content(server_y_b64: str, content_b64: str, a: int) -> bytes:
    """对应 dh.rs:98 decrypt_dh_content（AES-256-CBC，key = 共享密钥前 32 字节）。"""
    b = int.from_bytes(base64.b64decode(server_y_b64), "big")
    validate_peer_pubkey(b, DH_PRIME, DH_ORDER)
    s = pow(b, a, DH_PRIME)
    s_bytes = s.to_bytes((s.bit_length() + 7) // 8, "big") if s else b""
    if len(s_bytes) < 32:
        raise ValueError("shared secret too short")
    key = s_bytes[:32]
    content = base64.b64decode(content_b64)
    if len(content) < 16:
        raise ValueError("content too short")
    iv, ct = content[:16], content[16:]
    if len(ct) % 16 != 0:
        raise ValueError("content not block-aligned")
    return _unpad(_aes_cbc_decrypt(ct, key, iv))


# --------------------------------------------------------------------------
# 设备注册链（pure-reader rust/src/device/crypto.rs）
# --------------------------------------------------------------------------
TT_FIXED_STRING_B64 = (
    "TdTC5rgxYgkOUrPHpnM7pByyRiuCmrWKGWs521cXdST0m69/COjWjSanLjfBqVovHwWlGJKu8pSXMrYqOKrdWA=="
)
TT_MAGIC = bytes([0x74, 0x63, 0x05, 0x10, 0x00, 0x00])
REGISTER_KEY_MASTER_HEX = "ac25c67ddd8f38c1b37a2348828e222e"
REGISTER_KEY_REQ_KEY_B64 = "rCXGfd2POMGzeiNIgo4iLg=="
_ALNUM = string.ascii_letters + string.digits


def tt_encrypt(data: bytes, rnd: bytes | None = None) -> bytes:
    """crypto.rs:18 tt_encrypt：SHA-512 派生 key/iv，AES-128-CBC(PKCS7(SHA512(data)+data))。"""
    rnd = rnd or os.urandom(32)
    fixed = base64.b64decode(TT_FIXED_STRING_B64)
    inner = hashlib.sha512(rnd).digest()
    hv = hashlib.sha512(inner + fixed).digest()
    key, iv = hv[:16], hv[16:32]
    hashed = hashlib.sha512(data).digest() + data
    enc = _aes_cbc_encrypt(_pkcs7(hashed), key, iv)
    return TT_MAGIC + rnd + enc


def tt_decrypt(blob: bytes) -> bytes:
    """tt_encrypt 的逆（自测与排查用）。"""
    if len(blob) < 6 + 32 or blob[:6] != TT_MAGIC:
        raise ValueError("bad tt_encrypt magic")
    rnd = blob[6:38]
    fixed = base64.b64decode(TT_FIXED_STRING_B64)
    hv = hashlib.sha512(hashlib.sha512(rnd).digest() + fixed).digest()
    key, iv = hv[:16], hv[16:32]
    pt = _unpad(_aes_cbc_decrypt(blob[38:], key, iv))
    if len(pt) < 64:
        raise ValueError("tt_encrypt plaintext too short")
    dig, data = pt[:64], pt[64:]
    if hashlib.sha512(data).digest() != dig:
        raise ValueError("tt_encrypt digest mismatch")
    return data


def reverse_hex(device_id: str) -> str:
    """crypto.rs:114 reverse_hex：十进制 id → 32 位 hex → 字节对逆序。"""
    n = int(device_id)
    if n < 0 or n >= 1 << 64:
        raise ValueError("device_id out of range")
    h = f"{n:032x}"
    return "".join(h[i : i + 2] for i in range(len(h) - 2, -1, -2))


def encrypt_register_key_request(device_id: str, iv: bytes | None = None) -> str:
    """crypto.rs:84：base64(iv + AES-128-CBC-PKCS7(hex2bin(reverse_hex(device_id))))。"""
    key = base64.b64decode(REGISTER_KEY_REQ_KEY_B64)
    iv = iv or os.urandom(16)
    raw = bytes.fromhex(reverse_hex(device_id))
    enc = _aes_cbc_encrypt(_pkcs7(raw), key, iv)
    return base64.b64encode(iv + enc).decode()


def decrypt_register_key(encrypted_key_b64: str) -> bytes:
    """crypto.rs:58：响应 data.key → 设备 secret_key 原始字节。"""
    data = base64.b64decode(encrypted_key_b64)
    if len(data) < 32 or (len(data) - 16) % 16 != 0:
        raise ValueError("registerkey ciphertext length invalid")
    iv, ct = data[:16], data[16:]
    key = bytes.fromhex(REGISTER_KEY_MASTER_HEX)
    return _unpad(_aes_cbc_decrypt(ct, key, iv))


def decrypt_upstream(encrypted_b64: str, secret_key_hex: str) -> bytes:
    """crypto.rs:196 decrypt_upstream：base64[iv16|ct] → AES-128-CBC → PKCS7 → 可选 gzip。"""
    import gzip

    raw = base64.b64decode(encrypted_b64)
    if len(raw) < 16:
        raise ValueError("ciphertext too short")
    key = bytes.fromhex(secret_key_hex)
    if len(key) != 16:
        raise ValueError("bad secret key")
    iv, ct = raw[:16], raw[16:]
    if len(ct) % 16 != 0:
        raise ValueError("ciphertext not block-aligned")
    pt = _unpad(_aes_cbc_decrypt(ct, key, iv))
    if pt[:2] == b"\x1f\x8b":
        return gzip.decompress(pt)
    return pt


def _rand_hex(n: int) -> str:
    return "".join(random.choice("0123456789abcdef") for _ in range(n))


def _uuid_v4() -> str:
    a, b, c = (random.getrandbits(16) for _ in range(3))
    d = random.getrandbits(12) | 0x4000
    e = random.getrandbits(14) | 0x8000
    f, g, h = (random.getrandbits(16) for _ in range(3))
    return f"{a:04x}{b:04x}-{c:04x}-{d:04x}-{e:04x}-{f:04x}{g:04x}{h:04x}"


def _rand_alnum(n: int) -> str:
    return "".join(random.choice(_ALNUM) for _ in range(n))


def _rand_mac() -> str:
    return ":".join(
        "".join(random.choice("0123456789ABCDEF") for _ in range(2)) for _ in range(6)
    )


if __name__ == "__main__":
    print(f"{'id':14} {'status':12} source")
    for a in ALGO_REGISTRY:
        st = "已移植" if not a["impl"].startswith("未移植") else "未移植"
        print(f"{a['id']:14} {st:12} {a['source']}")
