#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：group_ids + group_type=3）

端点: POST /novel/articleapi/post_data/multi_get/v1/
方法: POST
Host: api5-normal-sinfonlinec.fqnovel.com
Path: /novel/articleapi/post_data/multi_get/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
来源:
  - Linmord/fanqie-go fanqie-go
说明: 帖子批量取

用法: python3 scripts/endpoints/133_get_novel_articleapi_post_data_multi_get_v1.py [--set k=v ...] [--body JSON]"""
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
PATH = '/novel/articleapi/post_data/multi_get/v1/'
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
        body = _json.dumps({"group_ids": ["7720819677680632344"], "group_type": 3,
                            "source": 0}, separators=(",", ":"))
    if isinstance(body, str):
        body = body.encode()
    return fqv2.v2_request("https://api5-normal-sinfonlinec.fqnovel.com",
                           "/novel/articleapi/post_data/multi_get/v1/", None, body)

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
