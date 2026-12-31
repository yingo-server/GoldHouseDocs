#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: 🟡 HTTP 200 空 body（需有效 video_id；v5 路径见 fanqie-go video_v5.go）

端点: GET /novel/player/multi_video_model/player/v1
方法: GET
Host: https://api5-normal-sinfonlineb.fqnovel.com
Path: /novel/player/multi_video_model/player/v1
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
来源:
  - Linmord/fanqie-go video.go
说明: 短剧多视频模型（新）

用法: python3 scripts/endpoints/135_get_novel_player_multi_video_model_player_v1.py [--set k=v ...] [--body JSON]"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = 'https://api5-normal-sinfonlineb.fqnovel.com'
PATH = '/novel/player/multi_video_model/player/v1'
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
    return fqclient.request(HOST + build_path(p), params=p, body=body, method=METHOD, verbose=verbose)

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
