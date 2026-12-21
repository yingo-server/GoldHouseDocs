#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过（未登录返回 code=-1 "请先登录"，带登录 Cookie 返回 data.id/name/avatar）

GET https://fanqienovel.com/api/user/info/v2

端点: GET /api/user/info/v2
方法: GET
Host: fanqienovel.com
Path: /api/user/info/v2
签名: 免签名（Web Cookie：sessionid / sessionid_ss / sid_tt）
来源:
  - MoYiC6/fanqie-desktop src-tauri/src/account.rs（get_user）
说明:
  - 登录 Cookie 来自 101 →（扫码）→ 102；写入 /tmp/fanqie_cookies.txt
  - 返回 data: id / name / avatar / isVip 等

用法: python3 scripts/endpoints/103_get_fanqienovel_api_user_info_v2.py"""
from __future__ import annotations

import argparse
import http.cookiejar
import json
import os
import sys
import urllib.request

HOST = "https://fanqienovel.com"
PATH = "/api/user/info/v2"
METHOD = "GET"
UA = (
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36 Edg/151.0.0.0"
)
COOKIE_PATH = "/tmp/fanqie_cookies.txt"


def fetch(params=None, body=None, verbose=True):
    jar = http.cookiejar.MozillaCookieJar(COOKIE_PATH)
    if os.path.exists(COOKIE_PATH):
        try:
            jar.load(ignore_discard=True, ignore_expires=True)
        except Exception:  # noqa: BLE001
            pass
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
    req = urllib.request.Request(
        HOST + PATH,
        headers={
            "User-Agent": UA,
            "Accept": "application/json, text/plain, */*",
            "Accept-Language": "zh-CN,zh;q=0.9",
            "Referer": HOST + "/",
            "Origin": HOST,
        },
    )
    with op.open(req, timeout=25) as resp:
        raw = resp.read().decode("utf-8", "replace")
    try:
        return json.loads(raw)
    except json.JSONDecodeError:
        return {"_raw": raw[:500]}


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--set", action="append", default=[], metavar="K=V")
    ap.add_argument("-q", "--quiet", action="store_true")
    a = ap.parse_args(argv[1:])
    js = fetch(verbose=not a.quiet)
    print(json.dumps(js, ensure_ascii=False)[:1500])
    return 0 if isinstance(js, dict) and "code" in js else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
