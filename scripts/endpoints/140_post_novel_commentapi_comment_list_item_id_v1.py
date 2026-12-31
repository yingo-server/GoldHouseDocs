#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：段评 comment_source=2/group_type=15）

端点: POST /novel/commentapi/comment/list/{item_id}/v1/
方法: POST
Host: api5-normal-sinfonlinec.fqnovel.com
Path: /novel/commentapi/comment/list/{item_id}/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
来源:
  - Linmord/fanqie-go appapi.go:1051
说明: 段评/弹幕评论列表（comment_source/group_type）

用法: python3 scripts/endpoints/140_post_novel_commentapi_comment_list_item_id_v1.py [--set k=v ...] [--body JSON]"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402
import fqv2  # noqa: E402

HOST = 'https://api5-normal-sinfonlinec.fqnovel.com'
PATH = '/novel/commentapi/comment/list/{item_id}/v1/'
METHOD = 'POST'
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
    import json as _json
    if body is None:
        body = _json.dumps({"chapter_id": "7173216089122439711", "comment_source": 2,
                            "comment_type": 1, "group_type": 15, "count": 20, "sort": 1, "cursor": "",
                            "business_param": {"book_id": "7143038691944959011", "item_version": "0",
                                               "para_index": 0}}, separators=(",", ":")).encode()
    elif isinstance(body, str):
        body = body.encode()
    return fqv2.v2_request("https://api5-normal-sinfonlinec.fqnovel.com",
                           "/novel/commentapi/comment/list/7173216089122439711/v1/",
                           [("compliance_status", "0")], body)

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
