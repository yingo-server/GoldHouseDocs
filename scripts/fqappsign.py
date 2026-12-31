"""番茄 App 新版请求签名（appsign）：x-gorgon / x-helios / x-medusa + x-argus/x-ladon 时间戳。

2026-12 起正文接口（reading/reader/full/v）只认这套签名；旧签名（argus/ladon/ss-stub）只拿到
HTTP 200 空包。移植自 Linmord/fanqie-go internal/appsign/appsign.go（Go 版是
MoYiC6/fanqie-desktop appsign.rs 的逐字节移植）；黄金向量见 tests 或上游 testdata。
"""

from __future__ import annotations

import base64
import hashlib
import os
import struct
import time

BRANCH2_SV = [
    2813263392,
    1900671446,
    1206176263,
    3920990055,
    2478384350,
    3323252981,
    951050479,
    2998644083,
    3796124867,
    2637884571,
    3749394404,
    3635506496,
    4172034488,
    1991878923,
    836252654,
    2503986788,
    892704164,
    1175044411,
    915558408,
    2355956005,
    1576386935,
    486274347,
    2320476144,
    290235230,
    2173958532,
    2054850355,
    829076693,
    1008783305,
    2799191123,
    974671884,
    2039399546,
    2544331560,
    1724186518,
    1366385731,
    231930939,
    3043585447,
    3152755397,
    1548997124,
    3542485198,
    1920580076,
    4095250127,
    4158100443,
    858571921,
    2876681749,
    2615928615,
    413143940,
    1542060199,
    1603315540,
    968254400,
    912735363,
    2090005780,
    2642253015,
    3806910890,
    1602133673,
    2059224401,
    1453196762,
    1084380722,
    1039509925,
    3132325248,
    1161987804,
    1063079544,
    64468829,
    2986232567,
    2779457187,
]
BRANCH0_IV = [3299313024, 3015769401, 3314308742, 3383376807, 4121406962, 2520526545]
BRANCH0_TT = [
    3954593711,
    128638146,
    3476129727,
    3759225087,
    1829502207,
    1513137086,
    3021657656,
    873991864,
    4063488879,
    2980414668,
    3435335111,
    1204935505,
    3579204574,
    1890078625,
    1464286226,
    4151247496,
    738688778,
    3658336976,
    4223168364,
    4257533696,
    1753874957,
    3866543782,
    2362848139,
    440175886,
    3437801579,
    1792077067,
    2689738519,
    3698437251,
    579197809,
    3585400230,
    1936688720,
    1700802668,
    1635574438,
    3827515774,
    172024131,
    1414414386,
    2296380202,
    1902910176,
    1279687304,
    95566771,
    3788552294,
    3131301048,
    2922607827,
    3275233872,
    386070363,
    4268598120,
    4038381384,
    1309670328,
    1923797261,
    650459709,
    4072464630,
    3025499521,
    1243971549,
    2352054946,
    2869640070,
    1029569300,
    1326462516,
    3548074711,
    1146027798,
    3943314385,
    1822977902,
    2640807,
    137919738,
    1605596550,
]
BRANCH0_INIT = [
    2059030472,
    1729520903,
    1677982208,
    873419055,
    984304912,
    3005047866,
    2874125293,
    2152413264,
]
BRANCH0_ROUNDS = [
    (101, 5, 7, 6, 3, 2, 1, 0, 5, 4, 3),
    (96, 0, 6, 7, 5, 3, 2, 1, 5, 4, 4),
    (96, 7, 6, 2, 1, 4, 0, 5, 4, 3, 5),
    (99, 3, 6, 2, 4, 5, 1, 0, 0, 7, 6),
    (96, 0, 5, 6, 7, 3, 1, 2, 5, 4, 4),
    (100, 2, 0, 3, 5, 4, 6, 7, 2, 1, 5),
]
AES_CON2 = [(1, 0, 2, 3), (2, 0, 3, 1), (0, 1, 3, 2), (1, 0, 2, 3)]
AES_ORDER = [
    (0, 9, 14, 11, 4, 13, 2, 7, 8, 1, 6, 15, 12, 5, 10, 3),
    (0, 9, 14, 15, 4, 13, 2, 7, 8, 1, 6, 3, 12, 5, 10, 11),
    (0, 9, 14, 7, 4, 13, 2, 11, 8, 1, 6, 3, 12, 5, 10, 15),
    (0, 9, 14, 11, 4, 13, 2, 7, 8, 1, 6, 15, 12, 5, 10, 3),
]
AES_INIT_WORD = [3389152732, 2185086278, 3376547203, 3264750175]
BRANCH2_ORDERS_HEX = "0f0704000908030a060b050d0e010c020f05080c0009020103070e060b0a0d04060500070c000a04080f010b0d09020e060b02050403080101070a000d0c090e0d070e0f0b0208030c0509010004060a0d0902060f0b0a040807000c0503010e0c090f07060f030e020d0405010b0a000c050a090e0802040407030f01060b000b0f0408020a0700090d06010e03050c0b060a0508020c03070f0e090d0001040906080f050800040a0b030d01020c0e090d0c0604070a03030f00080105020e01000d0f090a0b0e0402080703060c0501080a0c0f0905060b000304020e070d04080f000c0f0e0d0a01060207090503040205080d0b0a0606000e0f070c09030a08040f000b01060d0c0709030e05020a070b050f00020e0108030d0c0609040d070f08050f06040b0a0e0c090002030d0c020704010b0e0e08060f09050003"
MEDUSA_SBOX_B64 = "+n0Ia5xZs0sEXznQOEqRmQBnpiCf9U2Ccybu3xhmgzOAAxn72f6uqqmwUsYL83klTni0NqxdGieeiNu9PGPsSRXBMB/cuFbUbM3KCUPINaPvHvSW0vwOcnuUhNHqRVpiAj/TEoE0K91+5ijypUYTATsh9mE3KSoN7Yyvv51cuyR2D3XkU4nhmI2xmmVwT1RMWKtub4sjxAcRDLrPoKSO2AU9FLLadMPX577Wf95IFj6FkKFVt3dCIsmGUC4X+WQxLJvxbRxEaOPpqJOXyzJX6+Vxaq3AzMfF/WAdoi1Hp+JRaV56zgpBtpWP97mH4DoGEIq1+FvV8LyS/3wvwugbQOwb2r26mJEMsiuDQTRn+wrYdrVGBVlhI3WQhyrjUBVMrLF5667llUcEaPCGPVGLD8qO5LlO8hKCvA7V9+8oJc9bXelqVQLhM76T5/WtnT45JKji+hdX0HoNCDDWuKON/QeaxB5uImSX0h2wv0VmP2zd2yeApxHcpsVS+MC2yFwAc2B7oBkTqsk1SEvTpM2fmfMQREBUfin0Bh+iq6EvPPavhWI2IX9e3yAas7Tm/3KEj2UmlFp36kN4x0rMLBRrxuh0U/zUHM4xcAMYjJY4MonxOl/X+alpt2M3WMI7w3HLnpIBigtNiJu7T21v4P6lSd5WFgntnMEt7oF92XzRLkJbTcGmXepE/UVOG6E/0YnhfS+q26utWcuxzpooyeD2cDlK1/8w9d28VzsRjbLuALbmGlp8+d7EzS6Au7lMpZ+ECMZvQmzwJ+eLOpxR+2chdUExp8ogQyq3v9l68rX4jCwjg0+PYKAEEzcU4wHFY2ZcdIHfWL1okD3SszT0GZMyKdZJrg1L2AeerB4tC0C4crp2EHGo5FYdSP7lwkeR2ocmnR+Ia8CYviUJlzOjhRZef9xuVOn3qcjow3fQgivsAmKKkg4+sA8F8/GWeDiGNhg8JM8KtFPMYWWkx5TVFX5t73kiNRJqjlIGVXtGZFCV4gzt0xcDopuZ6xz8r9Rzafpf9ywev8jh8592gHFIqpStZPuJxmDDMrNN0uBE3V+oscdoIzTJbRJ/t+sVvqnReJOgDJKk10fjisJwqyZBmnmn2BSFj8BvVtCMEbkuPOKdzw7eA11GPs04Qw8zWtkaZWwiO/wwpojqN6K0jY5RnNZA7vn4hPSul+nKCkVnVwQvg1zVxcSCtqORmB9KrJaBbssbCQivGJVJfVTt+hYxOtq4ZvWl8f4QAQZ0zGPffCgl9s6yT4vlvIdpu4YhBwA25wtQWZsc6GJYGWHyvSdeuh3mmUI9DSq13Fsp8C1MU3tqc04/df9LoTUXVXI5INOw/e8C7Hd+5CvbkMEFnnrUUmskEw=="
MEDUSA_SIGN_KEY_HEX = "8ebdfa3806ecc5cee79423e6029ed82540bc2218bb7eaef71cb691f7aa8aa2f5"
MEDUSA_AES_KEY_HEX = "f1593376766ea98d34f31b057a9d5be4"
MEDUSA_AES_IV_HEX = "1fe109a4125283f418de9e051a969e12"


APP_ID = "1967"
CHANNEL_ID = "1588093228"
GORGON_SDK_VER = 67503104

_MASK32 = 0xFFFFFFFF
_MASK64 = 0xFFFFFFFFFFFFFFFF

SM3_IV = (
    0x7380166F,
    0x4914B2B9,
    0x172442D7,
    0xDA8A0600,
    0xA96F30BC,
    0x163138AA,
    0xE38DEE4D,
    0xB0FB0E4E,
)


def _rotl32(v: int, n: int) -> int:
    n &= 31
    return ((v << n) | (v >> ((32 - n) & 31))) & _MASK32


def _rotl64(v: int, n: int) -> int:
    n &= 63
    return ((v << n) | (v >> ((64 - n) & 63))) & _MASK64


def _rotl8(v: int, n: int) -> int:
    n &= 7
    return ((v << n) | (v >> ((8 - n) & 7))) & 0xFF


def _rev8(v: int) -> int:
    return int(f"{v & 0xFF:08b}"[::-1], 2)


def _le32(v: int) -> bytes:
    return struct.pack("<I", v & _MASK32)


def _be32(v: int) -> bytes:
    return struct.pack(">I", v & _MASK32)


def _le64(v: int) -> bytes:
    return struct.pack("<Q", v & _MASK64)


def _p0sm3(x: int) -> int:
    return (x ^ _rotl32(x, 9) ^ _rotl32(x, 17)) & _MASK32


def _p1sm3(x: int) -> int:
    return (x ^ _rotl32(x, 15) ^ _rotl32(x, 23)) & _MASK32


def sm3_sum(data: bytes) -> bytes:
    bit_len = len(data) * 8
    msg = bytearray(data)
    msg.append(0x80)
    while len(msg) % 64 != 56:
        msg.append(0)
    msg += struct.pack(">Q", bit_len)
    state = list(SM3_IV)
    w = [0] * 68
    for block in range(0, len(msg), 64):
        chunk = msg[block : block + 64]
        for i in range(16):
            w[i] = struct.unpack_from(">I", chunk, i * 4)[0]
        for i in range(16, 68):
            w[i] = (
                _p1sm3(w[i - 16] ^ w[i - 9] ^ _rotl32(w[i - 3], 15))
                ^ _rotl32(w[i - 13], 7)
                ^ w[i - 6]
            )
        a, b, c, d, e, f, g, h = state
        for i in range(64):
            t = 0x79CC4519 if i <= 15 else 0x7A879D8A
            ss1 = _rotl32((_rotl32(a, 12) + e + _rotl32(t, i % 32)) & _MASK32, 7)
            ss2 = ss1 ^ _rotl32(a, 12)
            if i <= 15:
                ff = a ^ b ^ c
                gg = e ^ f ^ g
            else:
                ff = (a & b) | (a & c) | (b & c)
                gg = (e & f) | ((~e & _MASK32) & g)
            tt1 = (ff + d + ss2 + (w[i] ^ w[i + 4])) & _MASK32
            tt2 = (gg + h + ss1 + w[i]) & _MASK32
            d = c
            c = _rotl32(b, 9)
            b = a
            a = tt1
            h = g
            g = _rotl32(f, 19)
            f = e
            e = _p0sm3(tt2)
        fin = (a, b, c, d, e, f, g, h)
        state = [state[i] ^ fin[i] for i in range(8)]
    return b"".join(struct.pack(">I", v) for v in state)


def _get_iv(iv: int, data: bytes) -> int:
    for i, b in enumerate(data):
        if i & 1 == 0:
            iv = ((iv >> 4) ^ iv ^ ((iv << 6) & _MASK32) ^ b) & _MASK32
        else:
            iv = (~(((iv >> 7) ^ iv) ^ (b | ((iv << 12) & _MASK32)))) & _MASK32
    return iv


def _sum_md5(data: bytes) -> int:
    check = 0x20220420
    for i, d in enumerate(data[:12]):
        if i & 1 == 0:
            temp = (check >> 3) ^ check
            check = (d ^ ((check << 7) & _MASK32)) & _MASK32
        else:
            temp = (check >> 5) ^ check
            check = (~(d | ((check << 11) & _MASK32))) & _MASK32
        check ^= temp
    return ((check | 4) ^ 0x01000000) & _MASK32


def _branch_of(query_sm3: bytes, body_md5: bytes, ts: bytes) -> int:
    iv = _get_iv(_get_iv(_get_iv(0x20230928, query_sm3), body_md5), ts)
    low = iv & 15
    return low - ((low * 171) >> 9) * 3


def _rc4_gorgon(data: bytes, key: bytes) -> bytes:
    s = list(range(256))
    j = 0
    for i in range(256):
        j = (j + s[i] + key[i % len(key)]) & 255
        s[i] = s[j]
    i = 0
    jj = 0
    out = bytearray()
    for d in data:
        i += 1
        jj = (jj + s[i & 255]) & 255
        y = s[jj]
        s[i & 255] = y
        out.append(d ^ s[(y * 2) & 255])
    return bytes(out)


def x_gorgon(query: str, body: bytes | None, khronos: int, r: int) -> str:
    query_md5 = hashlib.md5(query.encode()).digest()
    body_md5 = hashlib.md5(body).digest() if body is not None else bytes(16)
    payload = bytes(query_md5[:4]) + bytes(body_md5[:4]) + bytes(4)
    payload += _le32(GORGON_SDK_VER) + _be32(khronos)
    key = bytes([0x4A, 0x40, 0x16, (r >> 8) & 255, 0x47, 0x6C, 0x01, r & 255])
    out = bytearray(_rc4_gorgon(payload, key))
    n = len(out)
    for i in range(n):
        swapped = _rotl8(out[i], 4)
        nxt = out[0] if i + 1 >= n else out[i + 1]
        out[i] = (~(_rev8(nxt ^ swapped) ^ 20)) & 255
    result = bytes([0x84, 0x04, r & 255, (r >> 8) & 255, 0x40, 0x01]) + bytes(out)
    return result.hex()


def _diffuse(words: list[int]) -> list[int]:
    table = [words[0]]
    b0, b8 = words[0], words[1]
    queue = [words[2], words[3]]
    for i in range(34):
        x8 = ((_rotl64(b8, 56) + b0) & _MASK64) ^ i
        queue.append(x8)
        x8 ^= _rotl64(b0, 3)
        table.append(x8)
        b0 = x8
        b8 = queue[0]
        queue = queue[1:]
    return table


def x_helios(khronos: int, r: int) -> str:
    seed = _le32(r) + APP_ID.encode()
    ascii_hex = hashlib.md5(seed).hexdigest().encode()
    words = [struct.unpack_from("<Q", ascii_hex, i * 8)[0] for i in range(4)]
    table = _diffuse(words)
    text = f"{khronos}-{CHANNEL_ID}-{APP_ID}".encode()
    fill = (16 - len(text) % 16) % 16
    padded = bytearray(bytes([fill]) * ((len(text) + 16) // 16 * 16))
    padded[: len(text)] = text
    out = bytearray(_le32(r))
    for off in range(0, len(padded), 16):
        block = padded[off : off + 16]
        a = struct.unpack_from("<Q", block, 0)[0]
        b = struct.unpack_from("<Q", block, 8)[0]
        for t in table[:34]:
            b = t ^ ((a + _rotl64(b, 56)) & _MASK64)
            a = b ^ _rotl64(a, 3)
        out += _le64(a) + _le64(b)
    return base64.b64encode(bytes(out)).decode()


class _PB:
    def __init__(self) -> None:
        self.data = bytearray()

    def raw_varint(self, v: int) -> None:
        v &= _MASK64
        while v >= 0x80:
            self.data.append((v & 0x7F) | 0x80)
            v >>= 7
        self.data.append(v)

    def varint(self, field: int, v: int) -> _PB:
        self.raw_varint(field * 8)
        self.raw_varint(v)
        return self

    def bytes_(self, field: int, data: bytes) -> _PB:
        if not data:
            return self
        self.raw_varint((field << 3) | 2)
        self.raw_varint(len(data))
        self.data += data
        return self

    def str_(self, field: int, s: str) -> _PB:
        return self.bytes_(field, s.encode())

    def sint(self, field: int, v: int) -> _PB:
        self.raw_varint(field << 3)
        self.raw_varint(((v << 1) ^ (v >> 63)) & _MASK64)
        return self

    def flt(self, field: int, v: float) -> _PB:
        self.raw_varint((field << 3) | 5)
        self.data += struct.pack("<f", v)
        return self

    def buf(self) -> bytes:
        return bytes(self.data)


_MEDUSA_SBOX: bytes | None = None


def _medusa_sbox() -> bytes:
    global _MEDUSA_SBOX
    if _MEDUSA_SBOX is None:
        _MEDUSA_SBOX = base64.b64decode(MEDUSA_SBOX_B64)
    return _MEDUSA_SBOX


def _expand_aes(key: bytes, word: int) -> list[bytes]:
    init = AES_INIT_WORD[word]
    bx = _medusa_sbox()[word * 256 : (word + 1) * 256]
    initial = _le32(init)
    e = bytearray(48)
    for i in range(16):
        e[i] = initial[i % 4] ^ key[i]
    rounds = 8
    for i in range(4, 12):
        at = 4 * (i - 1)
        a, b, c, d = e[at], e[at + 1], e[at + 2], e[at + 3]
        if i & 3 == 0:
            t = ((init >> (rounds & 24)) & 0xFF) ^ bx[b]
            b = bx[c]
            c = bx[d]
            d = bx[a]
            a = t
        rounds += 2
        e[at + 4] = a ^ e[at - 12]
        e[at + 5] = b ^ e[at - 11]
        e[at + 6] = c ^ e[at - 10]
        e[at + 7] = d ^ e[at - 9]
    return [bytes(e[i * 4 : i * 4 + 4]) for i in range(12)]


def _add_con(state: list[list[int]], keys: list[bytes], con2: tuple[int, ...]) -> None:
    for i in range(4):
        for j in range(4):
            state[i][j] ^= keys[i][con2[j]]


def _aes_sub(bx: bytes, state: list[list[int]], con2: tuple[int, ...]) -> None:
    for i in range(4):
        for j in range(4):
            state[i][j] = bx[state[i][j]]
    old = [row[:] for row in state]
    for i in range(4):
        state[i] = old[con2[i]][:]


def _aes_shift(order: tuple[int, ...], state: list[list[int]]) -> None:
    flat = []
    for i in range(4):
        for j in range(4):
            flat.append(state[i][j])
    for i in range(16):
        state[i // 4][i % 4] = flat[order[i]]


def _aes_shift_con(state: list[list[int]], con2: tuple[int, ...]) -> None:
    old = [row[:] for row in state]
    for i in range(4):
        for j in range(4):
            state[i][j] = old[i][con2[j]]


def _xt(x: int) -> int:
    v = (x << 1) & 0xFF
    if x & 128:
        return v ^ 0x1B
    return v


def _mix_columns(s: list[list[int]]) -> None:
    for i in range(4):
        t = s[0][i] ^ s[1][i] ^ s[2][i] ^ s[3][i]
        u = s[0][i]
        s[0][i] ^= t ^ _xt(s[0][i] ^ s[1][i])
        s[1][i] ^= t ^ _xt(s[1][i] ^ s[2][i])
        s[2][i] ^= t ^ _xt(s[2][i] ^ s[3][i])
        s[3][i] ^= t ^ _xt(s[3][i] ^ u)


def _aes_block(
    bx: bytes, con2: tuple[int, ...], order: tuple[int, ...], keys: list[bytes], value: bytes
) -> bytes:
    state = [[value[i * 4 + j] for j in range(4)] for i in range(4)]
    _add_con(state, keys[0:4], con2)
    for i in (1, 2):
        _aes_sub(bx, state, con2)
        _aes_shift(order, state)
        if i == 1:
            _aes_shift_con(state, con2)
            _mix_columns(state)
        _add_con(state, keys[i * 4 : i * 4 + 4], con2)
    for i in range(4):
        for j in range(4):
            state[i][j] ^= keys[4 + i][j]
    out = bytearray(16)
    for k in range(16):
        out[k] = state[k // 4][k % 4]
    return bytes(out)


def medusa_encrypt(data: bytes, khronos: int) -> bytes:
    src = bytearray(data)
    plaintext = bytearray(32)
    for i in range(31):
        s = src[i * 8 : i * 8 + 8]
        plaintext[i] = (
            ((s[0] >> 4) & 2)
            | (s[1] & 64)
            | ((s[2] >> 2) & 1)
            | ((s[3] << 3) & 128)
            | ((s[4] >> 1) & 4)
            | ((s[5] << 3) & 16)
            | ((s[6] << 5) & 32)
            | ((s[7] >> 4) & 8)
        ) & 0xFF
    plaintext[31] = 1
    word = khronos & 3
    bx = _medusa_sbox()[word * 256 : (word + 1) * 256]
    keys = _expand_aes(bytes.fromhex(MEDUSA_AES_KEY_HEX), word)
    previous = bytes.fromhex(MEDUSA_AES_IV_HEX)
    blocks = bytearray()
    for off in (0, 16):
        inp = bytes(plaintext[off + i] ^ previous[i] for i in range(16))
        value = _aes_block(bx, AES_CON2[word], AES_ORDER[word], keys, inp)
        blocks += value
        previous = value
    for i in range(31):
        at = i * 8
        k = blocks[i]
        src[at] = (src[at] & 0xDF) | ((k << 4) & 32)
        src[at + 1] = (src[at + 1] & 0xBF) | (k & 64)
        src[at + 2] = (src[at + 2] & 0xFB) | ((k << 2) & 4)
        src[at + 3] = (src[at + 3] & 0xEF) | ((k >> 3) & 16)
        src[at + 4] = (src[at + 4] & 0xF7) | ((k + k) & 8)
        src[at + 5] = (src[at + 5] & 0xFD) | ((k >> 3) & 2)
        src[at + 6] = (src[at + 6] & 0xFE) | ((k >> 5) & 1)
        src[at + 7] = (src[at + 7] & 0x7F) | ((k << 4) & 128)
    return bytes([blocks[31]]) + bytes(src)


def _expand_words(data: bytes) -> list[int]:
    di = [struct.unpack_from(">I", data, i)[0] for i in range(0, len(data) - 3, 4)]
    di0 = di[0]
    for i in range(112):
        di1 = di[i + 1]
        di14 = di[i + 14]
        r1 = _rotl32(di1, 14) ^ _rotl32(di1, 25) ^ (di1 >> 3)
        r2 = _rotl32(di14, 13) ^ _rotl32(di14, 15) ^ (di14 >> 10)
        di.append((di0 + di[i + 9] + r1 + r2) & _MASK32)
        di0 = di1
    return di


def _mix_rounds(
    s: list[int], r: tuple[int, ...], di: list[int], tt: list[int], iv_v1: int
) -> list[int]:
    idx = list(r)
    for i in range(r[0]):
        base = (iv_v1 + i) & _MASK32
        w = di[base & 127]
        n1 = ((s[idx[3]] ^ s[idx[4]]) & s[idx[1]]) ^ s[idx[3]]
        n2 = _rotl32(s[idx[1]], 26) ^ _rotl32(s[idx[1]], 21) ^ _rotl32(s[idx[1]], 7)
        n4 = (w + n1 + n2 + tt[base & 63] + s[idx[5]]) & _MASK32
        n5 = _rotl32(s[idx[2]], 30) ^ _rotl32(s[idx[2]], 19) ^ _rotl32(s[idx[2]], 10)
        n6 = (s[idx[2]] & s[idx[6]]) | ((s[idx[2]] | s[idx[6]]) & s[idx[7]])
        n7 = (n5 + n6) & _MASK32
        old = s[idx[9]]
        last = s[-1]
        s[1:] = s[:-1]
        s[0] = last
        s[idx[10]] = (n7 + n4) & _MASK32
        s[idx[8]] = (old + n4) & _MASK32
    return s


def _shifted_pad(seed: list[int], shift: int) -> bytes:
    return bytes((((s | (s << 8)) >> shift) & 255) for s in seed)


def _branch0_f13(query_sm3: bytes, body_md5: bytes, ts: bytes, khronos: int, iv_v0: int) -> bytes:
    iv_v1 = BRANCH0_IV[min(iv_v0, len(BRANCH0_IV) - 1)]
    count_v1 = (iv_v1 + khronos + 1) & 255
    count_v2 = (iv_v1 + khronos) & _MASK32
    tt = [_rotl32(v, (32 - count_v1) & 31) for v in BRANCH0_TT]
    n0 = (count_v2 + 2) & 7
    data = query_sm3 + body_md5 + ts
    data += _shifted_pad([0xFA, 0x45, 0x61, 0xD7], n0)
    data += bytes.fromhex("00000000000001a0")
    di = _expand_words(data)
    init = [_rotl32(v, (32 - count_v2) & 31) for v in BRANCH0_INIT]
    d = _mix_rounds(list(init), BRANCH0_ROUNDS[iv_v0], di, tt, iv_v1)
    ret = bytearray(24)
    for i in range(8):
        ret[i * 4 : i * 4 + 4] = struct.pack(">I", (d[i] + init[i]) & _MASK32)
    for i in range(16):
        ret[i] ^= ret[16 + i]
    out = bytes(ret[:16])
    return out + _le32(_sum_md5(out))


def _md5_v3_step(kind: int, a: int, b: int, c: int, d: int, m: int, shift: int, k: int) -> int:
    if kind == 0:
        f = (b & c) | ((~b & _MASK32) & d)
    elif kind == 1:
        f = (b & d) | (c & (~d & _MASK32))
    elif kind == 2:
        f = b ^ c ^ d
    else:
        f = c ^ (b | (~d & _MASK32))
    return (b + _rotl32((a + f + m + k) & _MASK32, shift)) & _MASK32


def _md5_sum_v3(message: bytes, count_v2: int, orders: bytes, count_v1: int) -> bytes:
    sv = [_rotl32(v, (32 - count_v1) & 31) for v in BRANCH2_SV]

    def rot(v: int, n: int) -> int:
        return _rotl32(v, (32 - n) & 31)

    start = [rot(v, count_v2) for v in (0x79E0F2FB, 0xC8B52570, 0xEBC2F8CD, 0x7C104D93)]
    end_count = (count_v2 + 6) & 255
    end = [rot(v, end_count) for v in (0x19BE4866, 0xE85986B4, 0xE19B326E, 0x71D1D7D4)]
    m = []
    for i in range(0, len(message) - 3, 4):
        if len(m) >= 16:
            break
        m.append(struct.unpack_from("<I", message, i)[0])
    a, b, c, dd = start
    shifts = ((7, 12, 17, 22), (5, 9, 14, 20), (4, 11, 16, 23), (6, 10, 15, 21))
    for rnd in range(4):
        kind = rnd
        for i in range(16):
            w = m[orders[rnd * 16 + i]]
            k = sv[rnd * 16 + i]
            sh = shifts[rnd][i & 3]
            mod = i & 3
            if mod == 0:
                a = _md5_v3_step(kind, a, b, c, dd, w, sh, k)
            elif mod == 1:
                dd = _md5_v3_step(kind, dd, a, b, c, w, sh, k)
            elif mod == 2:
                c = _md5_v3_step(kind, c, dd, a, b, w, sh, k)
            else:
                b = _md5_v3_step(kind, b, c, dd, a, w, sh, k)
    words = bytearray()
    for i, v in enumerate((a, b, c, dd)):
        words += _le32(((start[i] + v) & _MASK32) ^ end[i])
    words += _le32(_sum_md5(bytes(words)))
    return bytes(words)


_BRANCH2_ORDERS = bytes.fromhex(BRANCH2_ORDERS_HEX)


def _branch2_f13(iv: int, query_sm3: bytes, body_md5: bytes, ts: bytes, khronos: int) -> bytes:
    v = (iv & 13) * 86
    iv_v0 = int(((v >> 15) & 255) + ((v >> 8) & 255))
    n1s = (0x8980F29B, 0xEB549C7F, 0xB08726DB, 0xD40CB5E6, 0xE8F559E4)
    n1 = n1s[min(iv_v0, len(n1s) - 1)]
    count_v1 = (n1 + khronos + 1) & 255
    count_v2 = (n1 + khronos) & _MASK32
    shift = (count_v2 + 5) & 7
    data = query_sm3 + body_md5 + ts
    data += _shifted_pad([0x84, 0x96, 0x77, 0x9D, 0xD4, 0x15, 0x0B, 0xF8], shift)
    data += bytes.fromhex("a0010000")
    orders = _BRANCH2_ORDERS
    begin = iv_v0 << 6
    return _md5_sum_v3(data, count_v2, orders[begin : begin + 64], count_v1)


def _hash_f13(query_sm3: bytes, body_md5: bytes, ts: bytes, khronos: int) -> bytes:
    iv = _get_iv(_get_iv(_get_iv(0x20230928, query_sm3), body_md5), ts)
    low = iv & 15
    iv_v0 = (low * 171) >> 9
    br = low - iv_v0 * 3
    if br == 2:
        return _branch2_f13(iv, query_sm3, body_md5, ts, khronos)
    if br == 0:
        return _branch0_f13(query_sm3, body_md5, ts, khronos, int(iv_v0))
    out = bytes(query_sm3[:16]) + body_md5
    return out + _le32(_sum_md5(query_sm3 + body_md5))


def _xmxor(data: bytes, key: bytes) -> bytes:
    n = len(data)
    e = bytearray(n)
    for i in range(n):
        at = (i * 4) & 28
        d0 = key[at]
        d1 = key[at + 1]
        d2 = (_rotl8(data[i], 4) + d0) & 0xFF
        d2 = ((~d2) & 0xFF) ^ d1
        d2 = (_rotl8(d2, 3) + d1) & 0xFF
        d2 ^= d0
        e[n - i - 1] = (~d2) & 0xFF
    last = e[n - 1] ^ e[n - 2]
    first = e[0]
    e[0] = (((~last) & 0xFF) + first) & 0xFF
    e[1] = ((e[0] ^ e[n - 1] ^ 254) + e[1]) & 0xFF
    shifted = _rotl8(e[1], 3)
    fix2 = (last - first) ^ (shifted ^ 2)
    e[2] = (e[2] + fix2) & 0xFF
    for i in range(n - 4):
        temp = _rotl8(e[i + 2], 3) ^ e[i + 1] ^ ((i + 3) & 0xFF)
        e[i + 3] = (((~temp) & 0xFF) + e[i + 3]) & 0xFF
    e[n - 1] ^= e[n - 2]
    total = sum(e[1:]) & 0xFFFFFFFF
    e[0] = ((e[0] ^ e[1]) + (total & 0xFF)) & 0xFF
    return bytes(e)


def _device_proto(device_id: str) -> bytes:
    t = 1728388016635
    p = _PB()
    p.sint(1, 1).sint(2, 2).str_(3, APP_ID).str_(4, device_id)
    p.str_(5, "Ai6svO3PyrwDOUSmO6ZcResxu").str_(6, "!noperm!")
    p.sint(7, -888888).sint(8, -888888).sint(9, 3).sint(10, -888888)
    p.str_(11, "!notset!").str_(12, "Asia/Shanghai,8").str_(13, "zh_CN").sint(14, 4)
    p.flt(16, 255.24993896484375).flt(17, 35.58599090576172)
    p.flt(18, 3.467449188232422).flt(19, 3.467449188232422)
    p.flt(20, 255.1754913330078).flt(21, 42.17544174194336)
    p.str_(22, "16").sint(23, 41).sint(24, 36).sint(25, t).sint(26, t).sint(27, t)
    p.sint(28, t + 2).sint(29, -1)
    p.str_(30, "25053RT47C").str_(31, "Redmi").str_(32, "25053RT47C")
    p.str_(33, "25053RT47C").str_(34, "Xiaomi").str_(35, "Redmi").str_(36, "Redmi")
    p.sint(38, 31)
    return p.buf()


def x_medusa(
    query: str, body: bytes | None, khronos: int, device_id: str, version_name: str, ent: dict
) -> str:
    body_md5 = hashlib.md5(body).digest() if body is not None else bytes(16)
    query_sm3 = sm3_sum(query.encode())
    ts = _le32(khronos)
    qbt = _hash_f13(query_sm3, body_md5, ts, khronos)
    check = ((query_sm3[0] & 63) << 14) | 0x18000001 | ((qbt[0] & 63) << 8)

    nested = _PB().sint(1, 111).sint(2, 10).sint(3, 694367).sint(5, 586952199).buf()
    nested13 = _PB().sint(1, ent["now_secs"]).sint(2, -2).sint(4, 200).buf()
    env = (
        _PB()
        .sint(1, ent["env_launch"])
        .sint(2, 146331399)
        .sint(3, 146331396)
        .sint(5, 7)
        .str_(6, "v04.06.04.03-bugfix")
        .sint(7, ent["env_pid"])
        .bytes_(12, _device_proto(device_id))
        .bytes_(13, nested13)
        .str_(14, version_name)
        .buf()
    )
    query_hash = sm3_sum(query.encode() + body_md5 + b"none")
    fixed1 = bytes.fromhex("f7e85ffad7d7dc3bd62ac87057cf6118")
    fixed2 = bytes.fromhex("4001000000000000")
    message = (
        _PB()
        .bytes_(1, fixed1)
        .sint(2, 3)
        .sint(3, ent["message_random"])
        .str_(4, APP_ID)
        .str_(5, device_id)
        .str_(6, CHANNEL_ID)
        .str_(7, version_name)
        .str_(8, "v04.06.04-ml-android")
        .sint(9, 67503104)
        .bytes_(10, fixed2)
        .sint(12, khronos)
        .bytes_(13, qbt)
        .bytes_(14, bytes(query_sm3[:6]))
        .bytes_(15, nested)
        .str_(16, "AXYQOS6n2m60x1fVZHIrH3iol")
        .sint(17, khronos)
        .bytes_(19, query_hash)
        .str_(20, "none")
        .sint(21, 312)
        .bytes_(23, env)
        .str_(
            24,
            '{"cmr":16777216,"cmr2":16777216,"un_h":1879194040,"vpn":0,"kd":0,'
            '"fkd":3672518972,"pd":-1872573247,"dyn":"","do":0,"tk":true}',
        )
        .buf()
    )
    r = ent["random"]
    sign_key = bytes.fromhex(MEDUSA_SIGN_KEY_HEX)
    h = sm3_sum(sign_key + _le32(r) + sign_key)
    d1 = (r >> 16) & 255
    seed_u = (~((((d1 << 11) | (r >> 24)) ^ (d1 >> 5)) ^ d1)) & _MASK32
    seed_le = _le32(seed_u)
    transformed = bytearray(fixed2 + _xmxor(message, h))
    transformed.reverse()
    for i in range(len(transformed)):
        transformed[i] ^= seed_le[3 - (i & 3)]
    packed = bytearray([0x35]) + _le32(ent["packed_random"]) + _le32(check) + transformed
    packed += bytes([(r >> 16) & 255, (r >> 24) & 255])
    encrypted = medusa_encrypt(bytes(packed), khronos)
    version = bytes.fromhex("03000000f7e85ffad7d7dc3bd62ac87057cf6118")
    out = bytearray()
    for i in range(0, len(version), 4):
        out += _le32(struct.unpack_from("<I", version, i)[0] ^ khronos)
    out += bytes([r & 255, (r >> 8) & 255, 0, 1])
    out += encrypted
    return base64.b64encode(bytes(out)).decode()


def draw_entropy(now_ms: int) -> dict:
    b = os.urandom(16)

    def u32_at(i: int) -> int:
        return struct.unpack_from("<I", b, i)[0]

    n = struct.unpack_from("<Q", b, 0)[0]
    return {
        "env_launch": 100 + n % 21,
        "env_pid": 10001 + struct.unpack_from("<H", b, 8)[0] % 2000,
        "now_secs": now_ms // 1000,
        "message_random": u32_at(0),
        "random": u32_at(4),
        "packed_random": u32_at(8),
        "gorgon_random": struct.unpack_from("<H", b, 12)[0],
        "helios_random": u32_at(12),
    }


def encode_component(s: str) -> str:
    out: list[str] = []
    for c in s.encode():
        if 0x61 <= c <= 0x7A or 0x41 <= c <= 0x5A or 0x30 <= c <= 0x39 or c in b"-_.!~*'()":
            out.append(chr(c))
        else:
            out.append(f"%{c:02X}")
    return "".join(out)


def encode_query(pairs: list[tuple[str, str]]) -> str:
    return "&".join(f"{encode_component(k)}={encode_component(v)}" for k, v in pairs)


def sign_with(
    pairs: list[tuple[str, str]],
    now_ms: int,
    device_id: str,
    version_name: str,
    body: bytes | None,
    ent: dict,
) -> tuple[str, dict[str, str]]:
    ent = dict(ent)  # Go 按值传 ent：本地 now_secs 赋值不回写调用方
    body_md5 = hashlib.md5(body).digest() if body is not None else bytes(16)
    query = ""
    ticket = 0
    khronos = 0
    for offset in range(32):
        ticket = now_ms + offset
        khronos = ticket // 1000
        with_ticket = list(pairs) + [("ts", str(khronos)), ("_rticket", str(ticket))]
        query = encode_query(with_ticket)
        if _branch_of(sm3_sum(query.encode()), body_md5, _le32(khronos)) != 1:
            break
    if ent.get("now_secs", 0) == 0:
        ent["now_secs"] = khronos
    headers = {
        "Accept": "application/json; charset=utf-8,application/x-protobuf",
        "x-xs-from-web": "0",
        "x-ss-req-ticket": str(ticket),
        "x-tt-request-tag": "t=0;n=0",
        "sdk-version": "2",
        "passport-sdk-version": "50561",
        "x-vc-bdturing-sdk-version": "3.7.2.cn",
        "x-khronos": str(khronos),
        "x-ladon": base64.b64encode(_be32(khronos)).decode(),
        "x-argus": base64.b64encode(_le32(khronos)).decode(),
        "x-gorgon": x_gorgon(query, body, khronos, ent["gorgon_random"]),
        "x-helios": x_helios(khronos, ent["helios_random"]),
        "x-medusa": x_medusa(query, body, khronos, device_id, version_name, ent),
    }
    if body is not None:
        headers["Content-Type"] = "application/json; charset=UTF-8"
        headers["x-ss-stub"] = hashlib.md5(body).hexdigest().upper()
    return query, headers


def sign(
    pairs: list[tuple[str, str]], device_id: str, version_name: str, body: bytes | None = None
):
    """同 Go 的 Sign：用当前毫秒时间戳与随机熵签名；返回 (query, headers)。"""
    now_ms = int(time.time() * 1000)
    return sign_with(pairs, now_ms, device_id, version_name, body, draw_entropy(now_ms))
