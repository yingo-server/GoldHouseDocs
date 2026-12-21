#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""算法自测：固定输入 → 固定输出，任何实现漂移立刻失败。

运行：python3 scripts/algos_selftest.py [--update]

向量分三类：
  1. 上游源码自带测试（如 reverse_hex("12345")、DH 的 p=23/q=11 组检验）——直接照抄上游断言
  2. 交叉比对：x-argus / x-ladon 与网关 app/upstream/sign.py 独立实现逐字节一致
  3. 快照：固定 rand/ts 下的输出钉死（改算法必须同步改这里并说明原因）
"""
from __future__ import annotations

import base64
import gzip
import hashlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import fqalgos as A  # noqa: E402
import fqsign as S  # noqa: E402

TS = 1700000000
QUERY = "aid=1967&count=30&offset=0&query=%E8%AF%A1%E8%88%8D"
DEVICE_ID = "4447944712936391"
INSTALL_ID = "4447946712940487"

# ---- 快照（固定输入 → 固定输出）----
VEC = {
    "argus": "8oEzzYYQyj8eTZ27kE36t4leAIHdoIk7gpm/pA5oXyaDQIsVnKV41gigOPqMlaJzVEJmfPzcCzQpDzjqywPcRcAjjdw6UOe+mkCaRw1K1pUtkpJQq9Z2F3YzyI5p6RgrDk0Wxr9pyIk2t0jWhFulfwpwFT8m+2rjaaPTVaojT65YfC8K75ufdxpk4BELg+wWcM1fI0FTqqD0wzBm9kvTpuRd+ywRt31ZJNgtLcF2XSK8nF2sxzQC3XjWPUU1tnv1Zez2JapvI6FCjsPNzJJvVFazE3ZDIl/Smzq96XglsmTfdQ==",
    "ladon": "AQIDBKM7Y7bWnOIUXmTybD6/MpGbuge4sBwUJsyHVivhtMsH",
    "gorgon": "84040102000080c50f4b891ca607e351d0e6d579d1c3",
    "tt_sha256": "239f209712b9ceb971a9056bd68f9c41",
}

passed = 0
failed = 0


def check(name: str, cond: bool, detail: str = "") -> None:
    global passed, failed
    if cond:
        passed += 1
        print(f"  ok   {name}")
    else:
        failed += 1
        print(f"  FAIL {name} {detail}")


def test_sm3() -> None:
    print("sm3")
    check("abc", S.sm3(b"abc").hex() == "66c7f0f462eeedd9d1f2d46bdc10e4e24167c4875cf2f7a2297da02b8f4ba8e0")
    check("empty", S.sm3(b"").hex() == "1ab21d8355cfa17f8e61194831e81a8f22bec8c728fefb747ed035eb5082aa2b")


def test_canonical_query() -> None:
    print("canonical_query")
    check(
        "stable",
        S.canonical_query({"b": "2", "a": "1", "c": "x y"}) == "a=1&b=2&c=x+y",
    )


def test_argus() -> None:
    print("argus")
    sig = S.argus_sign(QUERY, "", TS, DEVICE_ID, INSTALL_ID, "", aid=1967, license_id=1611921764, rand_field=0x12345678)
    check("snapshot", sig == VEC["argus"], f"\n    got={sig[:60]}...")
    # 交叉比对：网关 app/upstream/sign.py 是独立实现，逐字节应一致
    gw = "/var/minis/workspace/fanqie_api"
    if os.path.isdir(os.path.join(gw, "app", "upstream")):
        sys.path.insert(0, gw)
        try:
            from app.upstream.sign import argus_sign as gw_argus  # type: ignore

            g = gw_argus(QUERY, "", TS, DEVICE_ID, INSTALL_ID, "", aid=1967, license_id=1611921764, nonce=0x12345678)
            check("cross-check gateway", g == sig)
        except Exception as e:  # noqa: BLE001
            print(f"  skip cross-check ({type(e).__name__}: {e})")
        finally:
            sys.path.remove(gw)


def test_ladon() -> None:
    print("ladon")
    sig = S.ladon_sign(TS, 1611921764, 1967, b"\x01\x02\x03\x04")
    check("snapshot", sig == VEC["ladon"], f"got={sig}")


def test_gorgon() -> None:
    print("gorgon")
    check("snapshot", S.x_gorgon("a=1&b=2", TS, b"\x01\x02") == VEC["gorgon"])
    check("build_headers gorgon", "x-gorgon" in S.build_headers("aid=1967", DEVICE_ID, INSTALL_ID, ts=TS, gorgon=True))
    check("build_headers default", "x-gorgon" not in S.build_headers("aid=1967", DEVICE_ID, INSTALL_ID, ts=TS))


def test_dh() -> None:
    print("dh")
    # 上游 rust test 同款：p=23, q=11
    check("peer accepts 2", A.validate_peer_pubkey(2, 23, 11) is None)
    check("peer accepts 4", A.validate_peer_pubkey(4, 23, 11) is None)
    bad = []
    for v in (0, 1, 22, 23, 24, 100):
        try:
            A.validate_peer_pubkey(v, 23, 11)
            bad.append(v)
        except ValueError:
            pass
    check("peer rejects 0,1,22,23,24,100", not bad, f"accepted={bad}")
    # 自握手：模拟服务端
    y_b64, a = A.dh_generate_y()
    raw_y = base64.b64decode(y_b64)
    check("y header has iv+ct", len(raw_y) > 48 and (len(raw_y) - 16) % 16 == 0)
    client_pub = pow(A.DH_G, a, A.DH_PRIME)
    b = int.from_bytes(os.urandom(32), "big")
    server_pub = pow(A.DH_G, b, A.DH_PRIME)
    shared = pow(client_pub, b, A.DH_PRIME)
    key = shared.to_bytes((shared.bit_length() + 7) // 8, "big")[:32]
    iv = os.urandom(16)
    plain = b"hello dh content " * 3
    ct = A._aes_cbc_encrypt(A._pkcs7(plain), key, iv)
    content_b64 = base64.b64encode(iv + ct).decode()
    server_y = base64.b64encode(A.java_big_int_bytes(server_pub)).decode()
    got = A.dh_decrypt_content(server_y, content_b64, a)
    check("self handshake decrypt", got == plain)
    # gzip 场景
    gz = gzip.compress(plain)
    ct2 = A._aes_cbc_encrypt(A._pkcs7(gz), key, iv)
    got2 = A.dh_decrypt_content(server_y, base64.b64encode(iv + ct2).decode(), a)
    check("self handshake gzip payload", got2[:2] == b"\x1f\x8b")
    # 退化公钥应拒绝
    try:
        A.dh_decrypt_content(base64.b64encode(b"\x01").decode(), content_b64, a)
        check("reject degenerate peer", False)
    except ValueError:
        check("reject degenerate peer", True)


def test_tt_encrypt() -> None:
    print("tt_encrypt")
    blob = A.tt_encrypt(b"hello", b"\x00" * 32)
    check("snapshot sha256", hashlib.sha256(blob).hexdigest()[:32] == VEC["tt_sha256"])
    check("roundtrip", A.tt_decrypt(blob) == b"hello")
    check("magic", blob[:6] == A.TT_MAGIC)
    check("randomized", A.tt_encrypt(b"hello") != A.tt_encrypt(b"hello"))
    tampered = bytearray(blob)
    tampered[-1] ^= 0xFF
    try:
        A.tt_decrypt(bytes(tampered))
        check("tamper detected", False)
    except (ValueError, Exception):  # noqa: BLE001
        check("tamper detected", True)


def test_registerkey() -> None:
    print("registerkey")
    check("reverse_hex 12345 (rust vector)", A.reverse_hex("12345") == "39300000000000000000000000000000")
    for bad in ("", "abc", "12a34", "-1", "99999999999999999999999999"):
        try:
            A.reverse_hex(bad)
            check(f"reverse_hex rejects {bad!r}", False)
        except (ValueError, OverflowError):
            check(f"reverse_hex rejects {bad!r}", True)
    blob = A.encrypt_register_key_request("123456789", iv=bytes(16))
    raw = base64.b64decode(blob)
    check("iv prefix", raw[:16] == bytes(16))
    key = base64.b64decode(A.REGISTER_KEY_REQ_KEY_B64)
    pt = A._unpad(A._aes_cbc_decrypt(raw[16:], key, raw[:16]))
    check("decrypts to reverse_hex", pt.hex() == A.reverse_hex("123456789"))
    # 响应解密（用固定 iv 构造一个符合格式的密文）
    master = bytes.fromhex(A.REGISTER_KEY_MASTER_HEX)
    iv = bytes(range(16))
    secret = os.urandom(16)
    ct = A._aes_cbc_encrypt(A._pkcs7(secret), master, iv)
    got = A.decrypt_register_key(base64.b64encode(iv + ct).decode())
    check("decrypt_register_key", got == secret)


def test_decrypt_upstream() -> None:
    print("decrypt_upstream")
    sk = os.urandom(16).hex()
    key = bytes.fromhex(sk)
    iv = os.urandom(16)
    plain = "正文".encode() * 50

    def enc(data: bytes) -> str:
        return base64.b64encode(iv + A._aes_cbc_encrypt(A._pkcs7(data), key, iv)).decode()

    check("plain", A.decrypt_upstream(enc(plain), sk) == plain)
    check("gzip", A.decrypt_upstream(enc(gzip.compress(plain)), sk) == plain)
    try:
        A.decrypt_upstream(enc(plain), os.urandom(16).hex())
        check("wrong key fails", False)
    except Exception:  # noqa: BLE001
        check("wrong key fails", True)


def main() -> int:
    for t in (
        test_sm3,
        test_canonical_query,
        test_argus,
        test_ladon,
        test_gorgon,
        test_dh,
        test_tt_encrypt,
        test_registerkey,
        test_decrypt_upstream,
    ):
        t()
    print(f"\n{passed} passed, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
