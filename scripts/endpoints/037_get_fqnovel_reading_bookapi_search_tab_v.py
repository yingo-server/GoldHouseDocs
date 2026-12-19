#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，778471B（2026-12-20 实跑；补齐参数）

GET /reading/bookapi/search/tab/v

端点: GET /reading/bookapi/search/tab/v
方法: GET
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/bookapi/search/tab/v
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/004-get-reading-bookapi-search-tab-v.md
参数:
  - query（默认 十日终焉）
  - q（默认 十日终焉）
  - offset（默认 0）
  - count（默认 20）
  - tab_type（默认 1）
文档参数原文:
  query/q（必填）、offset 默认 0、count 默认 0、tab_type 默认 1、passback 默认 =offset；need_personal_recommend 会被替换为
  personal_recommendation_flag（0/1）
备注:
  位置：rust/src/endpoints/search.rs:13,15,82,93-115（search_reading，route search 默认路径）
文档 header:
  dragon_read_headers()；DeviceSigned（因为 suffix 含 {install_id}/{device_id} 占位符）

用法: python3 scripts/endpoints/037_get_fqnovel_reading_bookapi_search_tab_v.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/reading/bookapi/search/tab/v"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    "query": "十日终焉",
    "q": "十日终焉",
    "offset": "0",
    "count": "20",
    "tab_type": "1",
    "bookshelf_search_plan": "4",
    "user_is_login": "1",
    "bookstore_tab": "2",
    "passback": "0",
    "search_source": "1",
    "clicked_content": "search_history",
    "use_lynx": "False",
    "use_correct": "True",
    "tab_name": "store",
    "pad_column_cover": "0",
    "is_first_enter_search": "False"
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = None


def _resolve(obj, ctx):
    """把字符串里的 {key} 占位符替换为实际参数。"""
    if isinstance(obj, dict):
        return {k: _resolve(v, ctx) for k, v in obj.items()}
    if isinstance(obj, list):
        return [_resolve(v, ctx) for v in obj]
    if isinstance(obj, str):
        try:
            return obj.format(**ctx)
        except (KeyError, IndexError, ValueError):
            return obj
    return obj


def build_path(ctx=None):
    """把 PATH 里的 {xxx} 占位符替换为实际参数。"""
    try:
        return PATH.format(**(ctx or {}))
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
    obj = _resolve(obj, ctx)

    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))


def fetch(params=None, body=None, verbose=True):
    p = build_params(params)
    return fqclient.request(HOST + build_path(p), params=p, body=build_body(p, body),
                            method=METHOD, verbose=verbose)


def main(argv):
    ap = argparse.ArgumentParser(description="GET /reading/bookapi/search/tab/v — /reading/bookapi/search/tab/v")
    # 本端点无路径参数
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    ap.add_argument("-q", "--quiet", action="store_true", help="不打印请求日志")
    args = ap.parse_args(argv[1:])

    ctx = {}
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
    print(f"code=None（无 code 字段，HTTP {js.get('_status')}）")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv) or 0)
