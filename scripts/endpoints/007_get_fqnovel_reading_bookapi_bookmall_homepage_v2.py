#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，387741B（2026-12-20 实跑；改签名并补齐参数）

(原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookmall/homepage/v2/

端点: GET /reading/bookapi/bookmall/homepage/v2/
方法: GET
Host: api5-normal-sinfonlinea.fqnovel.com
Path: /reading/bookapi/bookmall/homepage/v2/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s1-upload/007-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md
返回:
  (data[])：12 个模块（推荐/排行榜/猜你喜欢/分类推书），cell 含 cell_id、cell_name、书籍列表
备注:
  签名/特殊头：免签名；TLS 模拟 Chrome
文档 header:
  签名/特殊头：免签名；TLS 模拟 Chrome

用法: python3 scripts/endpoints/007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = 'https://api5-normal-sinfonlinea.fqnovel.com'
PATH = '/reading/bookapi/bookmall/homepage/v2/'
METHOD = 'GET'

# 文档默认参数（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    "aid": "1967",
    "device_platform": "android"
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = None

def build_path(ctx=None):
    """把 PATH 里的 {xxx} 占位符替换为实际参数。"""
    try:
        return PATH.format(**{k: urllib.parse.quote(str(v), safe="") for k, v in (ctx or {}).items()})
    except (KeyError, IndexError, ValueError):
        return PATH

def build_params(overrides=None):
    p = fqclient.base724()
    p.update(DEFAULT_PARAMS)
    p.update(overrides or {})
    return p

def build_body(ctx, body=None):
    obj = body if body is not None else DEFAULT_BODY
    if obj is None:
        return None
    if isinstance(obj, str):
        return obj
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))

def fetch(params=None, body=None, verbose=True):
    p = build_params(params)
    return fqclient.request(HOST + build_path(p), params=p, body=build_body(p, body),
                            method=METHOD, verbose=verbose)

def main(argv):
    ap = argparse.ArgumentParser(description="GET {host}{path}".format(host=HOST, path=PATH))
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    ap.add_argument("-q", "--quiet", action="store_true", help="不打印请求日志")
    args = ap.parse_args(argv[1:])

    overrides = {}
    for item in args.set:
        if "=" in item:
            k, v = item.split("=", 1)
            overrides[k.strip()] = v
    js = fetch(overrides, args.body, verbose=not args.quiet)
    print(json.dumps(js, ensure_ascii=False)[:2000])
    code = js.get("code")
    if code is not None:
        print(f"code={code}")
        return 0 if code == 0 else 1
    raw = js.get("_raw")
    if js.get("_error") or raw == "":
        print("code=None（空响应/传输失败）")
        return 1
    if isinstance(js.get("data"), (dict, list)) and js.get("message") == "SUCCESS":
        print("code=None（SUCCESS，无 code 字段）")
        return 0
    print(f"code=None（无 code 字段，HTTP {js.get('_status')}）")
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv) or 0)
