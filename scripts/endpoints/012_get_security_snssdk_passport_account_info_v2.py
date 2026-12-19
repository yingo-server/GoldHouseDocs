#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ⚠️ 上游返回 error_code=13 会话过期，请重新登录（2026-12-20 实跑）

GET https://security.snssdk.com/passport/account/info/v2/?aid=1967

端点: GET /passport/account/info/v2/
方法: GET
Host: security.snssdk.com
Path: /passport/account/info/v2/
签名: 免签名 —— urllib 直连（带浏览器 UA / Referer）
来源:
  - docs/endpoints/s1-upload/012-get-https-security-snssdk-com-passport-account-info-v2-a.md
返回:
  账号信息（未登录: error_code:13 会话过期）。需要登录态的接口返回 USER_NOT_LOGIN（code 101108）。

用法: python3 scripts/endpoints/012_get_security_snssdk_passport_account_info_v2.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

HOST = "https://security.snssdk.com"
PATH = "/passport/account/info/v2/"
METHOD = "GET"
REFERER = ""

UA = ("Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/136.0.0.0 Mobile Safari/537.36")
DEFAULT_PARAMS = {
    "aid": "1967"
}
DEFAULT_BODY = None
COOKIE = os.environ.get("OB_COOKIE", "")


def build_path(ctx=None):
    try:
        return PATH.format(**{k: urllib.parse.quote(str(v), safe="") for k, v in (ctx or {}).items()})
    except (KeyError, IndexError, ValueError):
        return PATH


def build_url(params=None):
    p = dict(DEFAULT_PARAMS)
    p.update(params or {})
    q = urllib.parse.urlencode({k: v for k, v in p.items() if v not in ("", None)})
    return HOST + build_path(p) + ("?" + q if q else "")


def fetch(params=None, body=None, timeout=30):
    """免签名直连（urllib），返回解析后的 JSON 或 {_status/_error/_raw}。"""
    url = build_url(params)
    headers = {"User-Agent": UA, "Accept": "application/json, text/plain, */*"}
    if REFERER:
        headers["Referer"] = REFERER
    if COOKIE:
        headers["Cookie"] = COOKIE
    data = None
    if METHOD != "GET":
        payload = body if body is not None else DEFAULT_BODY
        if payload is None:
            payload = ""
        if isinstance(payload, str):
            data = payload.encode("utf-8")
        else:
            data = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        headers["Content-Type"] = "application/json; charset=utf-8"
    req = urllib.request.Request(url, data=data, headers=headers, method=METHOD)
    status = 0
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            raw = r.read().decode("utf-8", "replace")
            status = r.status
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        status = e.code
    except Exception as e:  # noqa: BLE001
        print(f"status=0 error={type(e).__name__}: {e}")
        return {"_status": 0, "_error": f"{type(e).__name__}: {e}"}
    try:
        js = json.loads(raw)
    except ValueError:
        js = {"_status": status, "_raw": raw[:2000]}
    if isinstance(js, dict):
        js.setdefault("_status", status)
    return js


def main(argv):
    ap = argparse.ArgumentParser(description="GET https://security.snssdk.com/passport/account/info/v2/?aid=1967 — /passport/account/info/v2/")
    # 本端点无路径参数
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    args = ap.parse_args(argv[1:])

    ctx = {}
    overrides = {}
    for item in args.set:
        if "=" in item:
            k, v = item.split("=", 1)
            overrides[k.strip()] = v
    js = fetch(overrides, args.body)
    print(json.dumps(js, ensure_ascii=False)[:2000])
    st = js.get("_status") if isinstance(js, dict) else None
    key = "code" if isinstance(js, dict) and "code" in js else "_status"
    print(f"{key}={js.get(key) if isinstance(js, dict) else None}")
    return 0 if (st in (200, None) or (isinstance(js, dict) and js.get("code") == 0)) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv) or 0)
