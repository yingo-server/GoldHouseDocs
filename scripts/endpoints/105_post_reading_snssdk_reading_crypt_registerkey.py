#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过：返回 data.key，解密得 secret_key（32 hex）——设备注册链第 2 步

POST https://reading.snssdk.com/reading/crypt/registerkey

端点: POST /reading/crypt/registerkey
方法: POST
Host: reading.snssdk.com
Path: /reading/crypt/registerkey
签名: 需要 —— x-argus / x-ladon / x-khronos / x-ss-stub / **x-gorgon**（enable_gorgon）
来源:
  - GodBook/fanqie-pure-reader v2.4.2 rust/src/device/register.rs:430-520（register_key）
    + rust/src/device/crypto.rs:58-126（encrypt_register_key_request / decrypt_register_key）
    + maicy crates/fqapi-core/src/sign/gorgon.rs:76-166（x-gorgon 8404）
说明:
  - 先用 075 注册设备拿 device_id / install_id（也可 --set 传入已有值）
  - query 9 键排序：aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android,
    iid, os_version=0, version_code=6.1.5.32, version_name=6.1.5.32
  - body = gzip({"content": base64(iv + AES-128-CBC(pkcs7(reverse_hex(device_id))))})，
    Content-Encoding: gzip，x-ss-stub = md5(压缩后的 body 字节)
  - 响应 data.key 再 AES-128-CBC 解密 → secret_key（正文 full/v 的 decrypt_upstream 用）

用法: python3 scripts/endpoints/105_post_reading_snssdk_reading_crypt_registerkey.py
      python3 scripts/endpoints/105_post_reading_snssdk_reading_crypt_registerkey.py --set device_id=... --set install_id=...
"""
from __future__ import annotations

import argparse
import gzip
import importlib.util
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import fqalgos  # noqa: E402
import fqsign  # noqa: E402

HOST = "https://reading.snssdk.com"
PATH = "/reading/crypt/registerkey"
METHOD = "POST"
DEFAULT_PARAMS = {
    "aid": "1967",
    "app_name": "novelapp",
    "channel": "0",
    "device_id": "",
    "device_platform": "android",
    "iid": "",
    "os_version": "0",
    "version_code": "6.1.5.32",
    "version_name": "6.1.5.32",
}


def _register_device() -> tuple[str, str]:
    """调用 075 的设备注册流程拿一对新 device_id / install_id。"""
    f = [x for x in os.listdir(HERE) if x.startswith("075_")][0]
    spec = importlib.util.spec_from_file_location("ep075", os.path.join(HERE, f))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    js = mod.fetch(None, None, False)
    dev = str(js.get("device_id_str") or js.get("device_id"))
    inst = str(js.get("install_id_str") or js.get("install_id"))
    return dev, inst


def fetch(params=None, body=None, verbose=True):
    p = dict(DEFAULT_PARAMS)
    p.update(params or {})
    dev, inst = str(p.get("device_id") or ""), str(p.get("iid") or "")
    if not dev or not inst:
        dev, inst = _register_device()
        p["device_id"], p["iid"] = dev, inst
    if dev == "0" or inst == "0":
        return {"_error": "device_register 未返回有效 device_id"}
    content = fqalgos.encrypt_register_key_request(dev)
    q = "&".join(f"{k}={p[k]}" for k in sorted(p))
    payload = gzip.compress(
        json.dumps({"content": content}, separators=(",", ":")).encode("utf-8")
    )
    headers = fqsign.build_headers(q, dev, inst, body=payload, gorgon=True)
    headers["User-Agent"] = "com.dragon.read"
    headers["Content-Encoding"] = "gzip"
    url = f"{HOST}{PATH}?{q}"
    cmd = ["curl", "-sS", "--http1.1", "--max-time", "30", "-X", "POST", url]
    for k, v in headers.items():
        cmd += ["-H", f"{k}: {v}"]
    cmd += ["--data-binary", "@-"]
    if verbose:
        print(f"→ POST {HOST}{PATH}  device_id={dev} iid={inst}")
    proc = subprocess.run(cmd, input=payload, capture_output=True)
    if proc.returncode != 0:
        return {"_error": proc.stderr.decode("utf-8", "replace")[:200]}
    try:
        js = json.loads(proc.stdout.decode("utf-8", "replace"))
    except json.JSONDecodeError:
        return {"_raw": proc.stdout[:200].decode("utf-8", "replace")}
    key_b64 = ((js.get("data") or {}).get("key")) if isinstance(js, dict) else None
    if key_b64:
        secret = fqalgos.decrypt_register_key(key_b64).hex().upper()
        js["data"]["secret_key"] = secret
        if verbose:
            print(f"← secret_key={secret}")
    return js


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--set", action="append", default=[], metavar="K=V")
    ap.add_argument("-q", "--quiet", action="store_true")
    a = ap.parse_args(argv[1:])
    ov = {}
    for item in a.set:
        if "=" in item:
            k, v = item.split("=", 1)
            ov[k.strip()] = v
    js = fetch(ov, verbose=not a.quiet)
    print(json.dumps(js, ensure_ascii=False)[:800])
    ok = bool(((js.get("data") or {}).get("secret_key")) if isinstance(js, dict) else False)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
