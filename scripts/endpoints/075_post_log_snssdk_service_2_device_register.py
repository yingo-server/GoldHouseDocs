#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过：返回 device_id / install_id（设备注册链，2026-12-21 按纯净阅读 register.rs 重写 tt_encrypt + gzip body）

POST https://log.snssdk.com/service/2/device_register/

端点: POST /service/2/device_register/
方法: POST
Host: log.snssdk.com
Path: /service/2/device_register/
签名: 不需要签名（无签名头）；body 做 tt_encrypt + gzip
来源:
  - GodBook/fanqie-pure-reader v2.4.2 rust/src/device/register.rs:286-400（device_register）
    + rust/src/device/crypto.rs:18（tt_encrypt）
说明:
  - query 32 键（DevInfo::url_params，register.rs:96-140），按 key 排序后拼接；
  - body = tt_encrypt(gzip(json({"magic_tag":"ss_app_log","header":{...},"_gen_time":<ms>})))
    tt_encrypt: key/iv = SHA512(SHA512(random32) + fixedString)[0:16]/[16:32]；
    AES-128-CBC(PKCS7(SHA512(data) + data))；输出 = magic(6) + random32 + 密文；
  - header: content-type: application/octet-stream;tt-data=a, accept-encoding: gzip,
    user-agent(DevInfo.user_agent), host: log.snssdk.com, connection: Keep-Alive；
  - 响应 gzip 压缩，解压后 JSON 含 device_id_str / install_id_str。

用法: python3 scripts/endpoints/075_post_log_snssdk_service_2_device_register.py [--set k=v ...]"""
from __future__ import annotations

import argparse
import base64
import gzip
import hashlib
import json
import os
import random
import string
import subprocess
import sys
import time
import urllib.parse

TT_FIXED_STRING_B64 = (
    "TdTC5rgxYgkOUrPHpnM7pByyRiuCmrWKGWs521cXdST0m69/COjWjSanLjfBqVovHwWlGJKu8pSXMrYqOKrdWA=="
)
TT_MAGIC = bytes([0x74, 0x63, 0x05, 0x10, 0x00, 0x00])

HOST = "https://log.snssdk.com"
PATH = "/service/2/device_register/"
METHOD = "POST"


def _pkcs7(data: bytes, n: int = 16) -> bytes:
    pad = n - len(data) % n
    return data + bytes([pad]) * pad


def tt_encrypt(data: bytes, rnd: bytes | None = None) -> bytes:
    """pure-reader device/crypto.rs:18 tt_encrypt。"""
    from Crypto.Cipher import AES

    rnd = rnd or os.urandom(32)
    fixed = base64.b64decode(TT_FIXED_STRING_B64)
    inner = hashlib.sha512(rnd).digest()
    hv = hashlib.sha512(inner + fixed).digest()
    key, iv = hv[:16], hv[16:32]
    hashed = hashlib.sha512(data).digest() + data
    enc = AES.new(key, AES.MODE_CBC, iv).encrypt(_pkcs7(hashed))
    return TT_MAGIC + rnd + enc


def _rand_hex(n: int) -> str:
    return "".join(random.choice("0123456789abcdef") for _ in range(n))


def _rand_alnum(n: int) -> str:
    return "".join(random.choice(string.ascii_letters + string.digits) for _ in range(n))


def _uuid_v4() -> str:
    a, b, c = (random.getrandbits(16) for _ in range(3))
    d = random.getrandbits(12) | 0x4000
    e = random.getrandbits(14) | 0x8000
    f, g, h = (random.getrandbits(16) for _ in range(3))
    return f"{a:04x}{b:04x}-{c:04x}-{d:04x}-{e:04x}-{f:04x}{g:04x}{h:04x}"


def _rand_mac() -> str:
    return ":".join(
        "".join(random.choice("0123456789ABCDEF") for _ in range(2)) for _ in range(6)
    )


def _go_escape(s: object) -> str:
    return urllib.parse.quote_plus(str(s), safe="-_.~")


def _sorted_query(pairs: list[tuple[str, str]]) -> str:
    return "&".join(f"{_go_escape(k)}={_go_escape(v)}" for k, v in sorted(pairs))


def _devinfo() -> dict[str, str]:
    """pure-reader device/register.rs:63 new_dev_info。"""
    di = {
        "device_type": "MI 12",
        "os_api": "29",
        "os_version": "10",
        "openudid": _rand_hex(16),
        "resolution": "1440*2392",
        "dpi": "560",
        "cdid": _uuid_v4(),
        "uuid": _uuid_v4(),
        "clientudid": _uuid_v4(),
        "rom": "EMUI-" + _rand_alnum(13),
        "rom_version": _rand_alnum(2),
        "device_brand": "Xiaomi",
        "channel": "xiaomi_1967_64",
        "version_code": "65132",
        "version_name": "6.5.1.32",
        "manifest_version_code": "65132",
        "update_version_code": "65132",
    }
    tt_net = "TTNetVersion:9ac8d95c 2024-11-25 QuicVersion:3f326df4 2024-11-14"
    di["user_agent"] = (
        f"com.dragon.read/{di['manifest_version_code']} (Linux; U; Android {di['os_version']}; "
        f"zh_CN; {di['device_type']}; Build/MMB29M; Cronet/{tt_net})"
    )
    return di


def _url_params(di: dict[str, str]) -> list[tuple[str, str]]:
    now = int(time.time())
    return [
        ("tt_data", "a"),
        ("os_api", di["os_api"]),
        ("device_type", di["device_type"]),
        ("ssmix", "a"),
        ("manifest_version_code", di["manifest_version_code"]),
        ("dpi", di["dpi"]),
        ("version_name", di["version_name"]),
        ("ts", str(now)),
        ("cpu_support64", "true"),
        ("app_type", "normal"),
        ("appTheme", "light"),
        ("ac", "wifi"),
        ("host_abi", "arm64-v8a"),
        ("update_version_code", di["update_version_code"]),
        ("channel", di["channel"]),
        ("_rticket", str(now * 1000)),
        ("device_platform", "android"),
        ("version_code", di["version_code"]),
        ("cdid", di["cdid"]),
        ("os", "android"),
        ("is_android_pad", "0"),
        ("openudid", di["openudid"]),
        ("package", "com.dragon.read"),
        ("resolution", di["resolution"]),
        ("os_version", di["os_version"]),
        ("language", "zh"),
        ("device_brand", di["device_brand"]),
        ("need_personal_recommend", "1"),
        ("aid", "1967"),
        ("minor_status", "0"),
        ("app_name", "novel"),
        ("mcc_mnc", "46007"),
    ]


def fetch(params=None, body=None, verbose=True):
    di = _devinfo()
    gtime = int(time.time() * 1000)
    header = {
        "display_name": "番茄小说",
        "update_version_code": di["update_version_code"],
        "manifest_version_code": di["manifest_version_code"],
        "aid": 1967,
        "channel": di["channel"],
        "package": "com.dragon.read",
        "app_version": di["version_name"],
        "version_code": di["version_code"],
        "sdk_version": "v04.04.05-ov-android",
        "sdk_target_version": 29,
        "os": "Android",
        "os_version": di["os_version"],
        "os_api": di["os_api"],
        "device_model": di["device_type"],
        "device_brand": di["device_brand"],
        "device_manufacturer": "Google",
        "device_category": "phone",
        "cpu_abi": "arm64-v8a",
        "release_build": _uuid_v4(),
        "density_dpi": di["dpi"],
        "display_density": "mdpi",
        "resolution": di["resolution"].replace("*", "x"),
        "language": "zh",
        "mac": _rand_mac(),
        "timezone": 8,
        "access": "wifi",
        "not_request_sender": 0,
        "carrier": "CHINA MOBILE",
        "mcc_mnc": "46007",
        "rom": di["rom"],
        "rom_version": di["rom_version"],
        "sig_hash": hashlib.md5(_uuid_v4().encode()).hexdigest(),
        "openudid": di["openudid"],
        "clientudid": di["clientudid"],
        "sim_serial_number": [],
        "region": "CN",
        "tz_name": "Asia/Shanghai",
        "tz_offset": 28800,
        "sim_region": "cn",
    }
    payload = {"magic_tag": "ss_app_log", "header": header, "_gen_time": gtime}
    raw = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    post = tt_encrypt(gzip.compress(raw))
    q = _sorted_query(_url_params(di))
    url = f"{HOST}{PATH}?{q}"
    headers = {
        "content-type": "application/octet-stream;tt-data=a",
        "accept-encoding": "gzip",
        "user-agent": di["user_agent"],
        "host": "log.snssdk.com",
        "connection": "Keep-Alive",
    }
    cmd = ["curl", "-sS", "--http1.1", "--max-time", "30", "-X", "POST", url]
    for k, v in headers.items():
        cmd += ["-H", f"{k}: {v}"]
    cmd += ["--data-binary", "@-"]
    if verbose:
        print(f"→ POST {HOST}{PATH}")
    proc = subprocess.run(cmd, input=post, capture_output=True)
    if proc.returncode != 0:
        return {"_error": proc.stderr.decode("utf-8", "replace")[:200]}
    data = proc.stdout
    if data[:2] == b"\x1f\x8b":
        try:
            data = gzip.decompress(data)
        except OSError:
            pass
    try:
        js = json.loads(data.decode("utf-8", "replace"))
    except json.JSONDecodeError:
        return {"_raw": data[:200].decode("utf-8", "replace")}
    if isinstance(js, dict) and verbose:
        print(
            f"← device_id={js.get('device_id_str') or js.get('device_id')} "
            f"install_id={js.get('install_id_str') or js.get('install_id')}"
        )
    return js


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--set", action="append", default=[], metavar="K=V")
    ap.add_argument("--body", default=None)
    ap.add_argument("-q", "--quiet", action="store_true")
    a = ap.parse_args(argv[1:])
    js = fetch(None, None, verbose=not a.quiet)
    print(json.dumps(js, ensure_ascii=False)[:2000])
    ok = bool(js.get("device_id_str") or js.get("device_id"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
