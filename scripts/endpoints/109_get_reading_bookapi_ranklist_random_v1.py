#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2：appsign + 新画像设备；rank_name=popular&limit=15）

端点: GET /reading/bookapi/ranklist/random/v1/
方法: GET
Host: reading.snssdk.com
Path: /reading/bookapi/ranklist/random/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
来源:
  - Linmord/fanqie-go fanqie-go
说明: 随机榜单

用法: python3 scripts/endpoints/109_get_reading_bookapi_ranklist_random_v1.py [--set k=v ...] [--body JSON]"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402
import fqv2  # noqa: E402

HOST = 'https://reading.snssdk.com'
PATH = '/reading/bookapi/ranklist/random/v1/'
METHOD = 'GET'
DEFAULT_PARAMS = {'rank_name': 'popular', 'limit': '15'}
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
    p = build_params(params)
    extra = [(k, p[k]) for k in ("rank_name", "limit") if k in p]
    return fqv2.v2_request("https://reading.snssdk.com", "/reading/bookapi/ranklist/random/v1/", extra)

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
