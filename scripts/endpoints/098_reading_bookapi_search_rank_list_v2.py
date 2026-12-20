#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，21024B（热搜/榜单）

端点: GET /reading/bookapi/search/rank_list/v2/
方法: GET
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/bookapi/search/rank_list/v2/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - 纯净阅读 2.4.2 / Maicy（rank_list）
返回:
  data[]: cell_id/show_type/cell_name/search_tag_data[]{tag_title,tag_attached,display_tag}

用法: python3 scripts/endpoints/098_reading_bookapi_search_rank_list_v2.py [--set k=v ...] [--body JSON]"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = 'https://api5-normal-sinfonlineb.fqnovel.com'
PATH = '/reading/bookapi/search/rank_list/v2/'
METHOD = 'GET'
DEFAULT_PARAMS = {'aid': '1967'}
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
    ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0.0.0 Safari/537.36' if False else None
    extra = {}
    if ua: extra['ua'] = ua
    return fqclient.request(HOST + build_path(p), params=p, body=body, method=METHOD, verbose=verbose, **extra)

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
    sys.exit(main(sys.argv[1:]))
