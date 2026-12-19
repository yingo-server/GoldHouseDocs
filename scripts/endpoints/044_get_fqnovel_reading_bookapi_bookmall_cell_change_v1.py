#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，4771647B（2026-12-20 实跑；补齐参数）

GET /reading/bookapi/bookmall/cell/change/v1/

端点: GET /reading/bookapi/bookmall/cell/change/v1/
方法: GET
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/bookapi/bookmall/cell/change/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/011-get-reading-bookapi-bookmall-cell-change-v1.md
参数:
  - offset（默认 0）
文档参数原文:
  reading724_params() + cell_id={rank_id}、offset 默认 0、genre_tab 默认 2、rank_sub_info_id 默认 2、algo_type 默认
  101、cell_gender=2、main_algo_type=101,100,108,207,109,102,200,208,188,111,205、gender_list_type=1、change_type=1、rank_list_sub_tab_type_list=1,2、web_page_version_code=1、tab_type=2、list_gender=1、limit=12、genre_tab_name_list=小说,出版,短剧,漫剧,听书,短篇、support_gender_list=true、rank_sub_info_type=0、book_type=0、genre_tab_list=2,3,4,5,6,7、web_page_key=common-
  rank-
  list-v1、main_algo_name=推荐榜,完本榜,新书榜,书友榜,追更榜,黑马榜,巅峰榜,书荒榜,礼物榜,阅读榜,作者榜、list_type=daily、rank_list_style_type=1、client_req_type=1、normal_session_cnt_in_day=65、gender=2、cold_start_session_cnt_in_day=3、sys_mini_window=1、app_mini_window=0、har_status=0、cold_st
备注:
  位置：rust/src/endpoints/author.rs:157（rank_data）
文档 header:
  dragon_read_headers()；DeviceSigned

用法: python3 scripts/endpoints/044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/reading/bookapi/bookmall/cell/change/v1/"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    "cell_id": "7294257141911650341",
    "offset": "0",
    "genre_tab": "2",
    "rank_sub_info_id": "2",
    "algo_type": "101",
    "cell_gender": "2",
    "main_algo_type": "101,100,108,207,109,102,200,208,188,111,205",
    "gender_list_type": "1",
    "change_type": "1",
    "rank_list_sub_tab_type_list": "1,2",
    "web_page_version_code": "1",
    "tab_type": "2",
    "list_gender": "1",
    "limit": "12",
    "genre_tab_name_list": "小说,出版,短剧,漫剧,听书,短篇",
    "support_gender_list": "True",
    "rank_sub_info_type": "0",
    "book_type": "0",
    "genre_tab_list": "2,3,4,5,6,7",
    "web_page_key": "common-rank-list-v1",
    "main_algo_name": "推荐榜,完本榜,新书榜,书友榜,追更榜,黑马榜,巅峰榜,书荒榜,礼物榜,阅读榜,作者榜",
    "list_type": "daily",
    "rank_list_style_type": "1",
    "client_req_type": "1",
    "gender": "2"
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
    ap = argparse.ArgumentParser(description="GET /reading/bookapi/bookmall/cell/change/v1/ — /reading/bookapi/bookmall/cell/change/v1/")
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
