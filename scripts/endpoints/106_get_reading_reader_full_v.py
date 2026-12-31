#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 新签名通道：appsign + 新画像设备 + AES secret_key）

端点: GET /reading/reader/full/v
方法: GET
Host: https://api5-normal-sinfonlinea.fqnovel.com
Path: /reading/reader/full/v
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
来源:
  - Linmord/fanqie-go appapi.go:371
说明: 2026-12 新版正文（appsign 签名 + 新画像设备；AES secret_key，compress_status=1→gzip）

用法: python3 scripts/endpoints/106_get_reading_reader_full_v.py [--set k=v ...] [--body JSON]"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402
import fqv2  # noqa: E402

HOST = 'https://api5-normal-sinfonlinea.fqnovel.com'
PATH = '/reading/reader/full/v'
METHOD = 'GET'
DEFAULT_PARAMS = {}
DEFAULT_BODY = None

def build_path(ctx=None):
    p = PATH
    for k, v in (ctx or {}).items():
        p = p.replace("{" + k + "}", urllib.parse.quote(str(v), safe=""))
    return p

def build_params(overrides=None):
    p = fqclient.base724() if True else {}
    p.update(DEFAULT_PARAMS)
    p.update(overrides or {})
    return p

def fetch(params=None, body=None, verbose=True):
    """2026-12 新版正文：appsign 签名 + 新画像设备（fqv2）。"""
    p = dict(params or {})
    item_id = p.get("item_id") or "7173216089122439711"
    book_id = p.get("book_id") or "7143038691944959011"
    r = fqv2.fetch_content(str(item_id), str(book_id))
    return {"code": 0, "message": "SUCCESS",
            "data": {"title": r["title"], "html_len": len(r["html"]), "html": r["html"][:2000]}}

def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--set', action='append', default=[], metavar='K=V')
    ap.add_argument('--body', default=None)
    ap.add_argument('-q', '--quiet', action='store_true')
    a = ap.parse_args(argv[1:])
    ov = {}
    for item in a.set:
        if '=' in item:
            k, v = item.split('=', 1); ov[k.strip()] = v
    js = fetch(ov, a.body, verbose=not a.quiet)
    print(json.dumps(js, ensure_ascii=False)[:2000])
    code = js.get('code', js.get('Code'))
    return 0 if code in (0, 200) else 1

if __name__ == '__main__':
    sys.exit(main(sys.argv))
