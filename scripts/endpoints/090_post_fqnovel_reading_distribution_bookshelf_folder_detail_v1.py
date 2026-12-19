#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ⚠️ 参数已核对（2026-12-20 实测）：folder_id=0 仍 code=100001 网络错误（需登录/真实 folder_id；本机 folder list 为空）

GET/POST /reading/bookapi/read_history/list/v1/ 等 9 个资源

端点: POST /reading/distribution/bookshelf_folder/detail/v1/
方法: POST
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/distribution/bookshelf_folder/detail/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md
文档参数原文:
  公共
  aid=1967&app_name=novelapp&device_platform=android&version_code=73932&version_name=7.3.9.32&device_id&iid；history
  附加 book_type, limit=0, offset, last_min_read_timestamp_ms=0, full_field=true, is_first_load=true,
  query_soft_deleted=false；shelf_list server_time=0；progress_list limit=0；topping min_data_version=0；tabs
  session_data=""；POST body：progress_batch {"book_ids":{<book_type>:[ids]}}、folder_list
  {"offset":..,"count":50,"preview_items_limit":50,"target_id":"","has_detail":true}、folder_detail
  {"folder_id":..,"offset":..,"limit":50,"target_id":"","has_detail":true}
备注:
  位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）
文档 header:
  签名头 Manager::new().generate_headers(query, body) + Cookie + DEFAULT_USER_AGENT +（POST 时）Content-Type:
  application/json; charset=utf-8

用法: python3 scripts/endpoints/090_post_fqnovel_reading_distribution_bookshelf_folder_detail_v1.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/reading/distribution/bookshelf_folder/detail/v1/"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = {'folder_id': 0, 'offset': 0, 'limit': 50, 'target_id': '', 'has_detail': True}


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
    ap = argparse.ArgumentParser(description="GET/POST /reading/bookapi/read_history/list/v1/ 等 9 个资源 — /reading/distribution/bookshelf_folder/detail/v1/")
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
