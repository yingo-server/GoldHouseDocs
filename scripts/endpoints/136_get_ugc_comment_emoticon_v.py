#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: 🟡 fqv2 code=0 但 info_list 为空（匿名无表情数据；需具体书/场景）

端点: GET /ugc/comment/emoticon/v
方法: GET
Host: reading.snssdk.com
Path: /reading/ugc/comment/emoticon/v
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
来源:
  - Linmord/fanqie-go dramaextra.go:81
说明: 评论表情

用法: python3 scripts/endpoints/136_get_ugc_comment_emoticon_v.py [--set k=v ...] [--body JSON]"""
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
PATH = '/reading/ugc/comment/emoticon/v'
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
    p = build_params(params)
    extra = [("book_id", p.get("book_id") or "7143038691944959011")]
    return fqv2.v2_request("https://reading.snssdk.com", "/reading/ugc/comment/emoticon/v", extra)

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
