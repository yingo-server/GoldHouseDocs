#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，478730B（2026-12-20 实跑；补齐参数）

GET /reading/bookapi/bookmall/cell/change/v

端点: GET /reading/bookapi/bookmall/cell/change/v
方法: GET
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/bookapi/bookmall/cell/change/v
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/002-get-reading-bookapi-bookmall-cell-change-v.md
参数:
  - tab_type（默认 1）
  - offset（默认 0）
文档参数原文:
  cell_id（必填）、tab_type 默认 16、client_template 默认 2、client_req_type 默认 2、unlimited_selector_change_type 默认
  2、screen_width_px 默认 1281、offset 默认 0、可选
  cell_name/cell_sub_id/selected_items/sub_selected_items/session_id/filter_ids，另加
  last_search_query_from_rec=false、ClickedContent=""、last_tab_index=0、classic_tab_style=v3、first_use_category_select=false、disable_digg_stat=false、ecom_refresh_type=0、pad_column_cover=0、last_tab_type=0、req_rank_category_id=0、video_tab_cold_start=0、last_session_video_tab_type=0、current_name=""
备注:
  位置：rust/src/endpoints/home.rs:246（series_feed，route series_feed）
文档 header:
  dragon_read_headers()；DeviceSigned

用法: python3 scripts/endpoints/035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/reading/bookapi/bookmall/cell/change/v"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    "cell_id": "7098235271900037133",
    "tab_type": "16",
    "offset": "0",
    "client_template": "2",
    "client_req_type": "2",
    "unlimited_selector_change_type": "2",
    "screen_width_px": "1281",
    "last_tab_index": "0",
    "classic_tab_style": "v3",
    "first_use_category_select": "False",
    "last_search_query_from_rec": "False",
    "ClickedContent": "",
    "disable_digg_stat": "False",
    "ecom_refresh_type": "0",
    "pad_column_cover": "0",
    "last_tab_type": "0",
    "req_rank_category_id": "0",
    "video_tab_cold_start": "0",
    "last_session_video_tab_type": "0",
    "current_name": ""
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
    ap = argparse.ArgumentParser(description="GET /reading/bookapi/bookmall/cell/change/v — /reading/bookapi/bookmall/cell/change/v")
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
