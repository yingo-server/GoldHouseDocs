#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过：返回章节正文 HTML（DH 解密后明文，约 8KB）

GET https://novel.snssdk.com/api/novel/book/reader/content/v1

端点: GET /api/novel/book/reader/content/v1
方法: GET
Host: novel.snssdk.com
Path: /api/novel/book/reader/content/v1
签名: 需要 —— x-argus / x-ladon / x-khronos（aid=13 取自 query）；另加 DH 头 y
来源:
  - GodBook/fanqie-pure-reader v2.4.2 rust/src/endpoints/dhcontent.rs:11-120
    + rust/src/upstream/dh.rs:10-143（算法在 scripts/fqalgos.py）
说明:
  - query: aid=13&app_name=novelapp&channel=0&device_platform=android&device_type=25053RT47C
          &item_id=<章节id>&os_version=10&support_image=1&version_code=66.9
  - 请求头 y = base64(iv + AES-128-CBC(pkcs7(2^a mod p)))（generate_y）
  - 响应头 y = 服务端公钥、c=1 表示 data.content 为密文
  - 共享密钥 s = y_resp^a mod p；key = s 前 32 字节；AES-256-CBC 解密 data.content；结果可能是 gzip
用法: python3 scripts/endpoints/104_get_novel_snssdk_api_novel_book_reader_content_v1.py [--set item_id=...]
"""
from __future__ import annotations

import argparse
import base64
import gzip
import json
import os
import subprocess
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqalgos  # noqa: E402
import fqsign as f  # noqa: E402

HOST = "https://novel.snssdk.com"
PATH = "/api/novel/book/reader/content/v1"
METHOD = "GET"
DEFAULT_PARAMS = {
    "aid": "13",
    "app_name": "novelapp",
    "channel": "0",
    "device_platform": "android",
    "device_type": "25053RT47C",
    "item_id": "7173216089122439711",
    "os_version": "10",
    "support_image": "1",
    "version_code": "66.9",
}
UA = (
    "com.ss.android.article.news/13400 (Linux; U; Android 10; zh_CN; tb8788p1_64_bsp; "
    "Build/QQ3A.200805.001; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)"
)


def fetch(params=None, body=None, verbose=True):
    p = dict(DEFAULT_PARAMS)
    p.update(params or {})
    q = f.canonical_query(p)
    y, priv = fqalgos.dh_generate_y()
    headers = f.build_headers(q, f.DEVICE_ID, f.INSTALL_ID)
    headers["User-Agent"] = UA
    headers["Accept-Encoding"] = "gzip, deflate"
    headers["y"] = y
    url = f"{HOST}{PATH}?{q}"
    cmd = ["curl", "-sS", "--http1.1", "--compressed", "--max-time", "25", "-D", "-", url]
    for k, v in headers.items():
        cmd += ["-H", f"{k}: {v}"]
    if verbose:
        print(f"→ GET {HOST}{PATH}  item_id={p.get('item_id')}")
    proc = subprocess.run(cmd, capture_output=True)
    if proc.returncode != 0:
        return {"_error": proc.stderr.decode("utf-8", "replace")[:200]}
    raw = proc.stdout
    head, _, body_bytes = raw.partition(b"\r\n\r\n")
    hdr = {}
    for line in head.decode("utf-8", "replace").split("\r\n")[1:]:
        if ":" in line:
            k, v = line.split(":", 1)
            hdr[k.strip().lower()] = v.strip()
    try:
        js = json.loads(body_bytes.decode("utf-8", "replace"))
    except json.JSONDecodeError:
        return {"_raw": body_bytes[:300].decode("utf-8", "replace")}
    data = js.get("data") if isinstance(js, dict) else None
    if not isinstance(data, dict):
        return js
    content = str(data.get("content") or "")
    y_resp = hdr.get("y", "")
    c_resp = hdr.get("c", "")
    if (c_resp in ("1", "")) and content:
        c_resp = content
    if not y_resp or not c_resp:
        return js
    plain = fqalgos.dh_decrypt_content(y_resp, c_resp, priv)
    if plain[:2] == b"\x1f\x8b":
        plain = gzip.decompress(plain)
    data["content"] = plain.decode("utf-8", "replace")
    data["content_decrypted"] = True
    if verbose:
        print(f"← 200  解密正文 {len(data['content'])} 字符")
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
    data = js.get("data") if isinstance(js, dict) else None
    if isinstance(data, dict) and isinstance(data.get("content"), str):
        preview = data["content"][:300]
        data["content"] = f"<{len(data['content'])} chars: {preview}...>"
    print(json.dumps(js, ensure_ascii=False)[:1200])
    ok = isinstance(js, dict) and js.get("code") == 0 and isinstance(data, dict) and data.get("content_decrypted")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
