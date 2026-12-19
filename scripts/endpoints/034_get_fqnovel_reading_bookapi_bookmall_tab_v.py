#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，691989B（2026-12-20 实跑；补齐 UI 参数）

GET /reading/bookapi/bookmall/tab/v

端点: GET /reading/bookapi/bookmall/tab/v
方法: GET
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/bookapi/bookmall/tab/v
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/001-get-reading-bookapi-bookmall-tab-v.md
文档参数原文:
  reading724_params() 全量 28 项 + 约 60 个 UI 场景参数，代码默认值：need_personal_recommend（由 personalized 决定，"0"/"false"→0
  否则
  1）、last_search_query_from_rec=false、ClickedContent=""、client_template=0、last_tab_index（默认=tab_index）、screen_width_px=1281、classic_tab_style=v3、tab_type=2、first_use_category_select=false、last_session_video_tab_type=0、current_name=""、disable_digg_stat=false、ecom_refresh_type=0、pad_column_cover=0、last_tab_type=0、req_rank_category_id=0、video_tab_cold_start=0、offset=0、session_id（透传）、video_type_preferences_str=[]、auth_aweme=false、cold_start_is_double_gd=false、page_entry_time=0、cold_start_session=1、tab_index=0、lore_tab_style=v5、device_level=3、unlimited_short_series_change_type=0、book_id=0、e
备注:
  位置：rust/src/endpoints/home.rs:123（homepage_recommend，route homepage_recommend）；home.rs:315（同端点，另一条 tab 分支）
文档 header:
  dragon_read_headers()（User-Agent: com.dragon.read）；签名 DeviceSigned（x-ladon/x-argus/x-khronos/x-ss-req-
  ticket）

用法: python3 scripts/endpoints/034_get_fqnovel_reading_bookapi_bookmall_tab_v.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/reading/bookapi/bookmall/tab/v"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    "tab_type": "2",
    "offset": "0",
    "tab_index": "0",
    "client_template": "0",
    "classic_tab_style": "v3",
    "screen_width_px": "1281",
    "req_rank_algo": "101",
    "client_req_type": "1",
    "need_personal_recommend": "1",
    "last_search_query_from_rec": "False",
    "ClickedContent": "",
    "last_tab_index": "0",
    "first_use_category_select": "False",
    "disable_digg_stat": "False",
    "ecom_refresh_type": "0",
    "pad_column_cover": "0",
    "last_tab_type": "0",
    "req_rank_category_id": "0",
    "video_tab_cold_start": "0",
    "last_session_video_tab_type": "0",
    "current_name": "",
    "session_id": "",
    "cold_start_session": "1",
    "device_level": "3",
    "lore_tab_style": "v5",
    "unlimited_short_series_change_type": "0",
    "book_id": "0",
    "charging": "0",
    "app_dark_mode": "0",
    "screen_brightness": "36",
    "battery_pct": "10",
    "down_speed": "51430",
    "font_scale": "100",
    "network_type": "4",
    "current_volume": "0"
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
    ap = argparse.ArgumentParser(description="GET /reading/bookapi/bookmall/tab/v — /reading/bookapi/bookmall/tab/v")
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
