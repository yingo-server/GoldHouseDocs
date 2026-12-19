#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ⚠️ 参数已核对（2026-12-20 实测）：body 补 cursor 后仍 code=110001 未知异常（服务端 handler 缺省）

POST /novel/commentapi/comment/list/{group_id}/v1

端点: POST /novel/commentapi/comment/list/{group_id}/v1
方法: POST
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /novel/commentapi/comment/list/{group_id}/v1
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/028-post-novel-commentapi-comment-list-group-id-v1.md
参数:
  - group_id（默认 7143038691944959011）
  - book_id（默认 7143038691944959011）
  - count（默认 20）
  - offset（默认 0）
文档参数原文:
  reading724_params()；POST body 来自 book_review_body（comments.rs:100-134）：business_param 内
  book_id、count、cursor（可选，仅当非空）、need_count（cursor.is_empty()）、insert_comment_ids（可选）、group_id、sort（默认
  1）、offset（可选）等；playlet 版 playlet_comment_body（:157-182）多
  book_id=series_id、tag（可选）、insert_comment_ids；playlet danmaku（:201-219）count=90、group_id=vid、sort=1
备注:
  位置：rust/src/endpoints/comments.rs:15,267-275（后半段同端点，path 带尾斜杠：format!("{BOOK_REVIEWS_PATH}{}/v1/",
  ...)，comments.rs:649、694 用于 playlet_hot_comments/danmaku、comments.rs:314 用于 playlet_comments）
文档 header:
  dragon_read_json_headers()；DeviceSigned，method 显式 POST

用法: python3 scripts/endpoints/058_post_fqnovel_novel_commentapi_comment_list_group_id_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/novel/commentapi/comment/list/{group_id}/v1"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'group_id': '7143038691944959011',
    'book_id': '7143038691944959011',
    'count': '20',
    'offset': '0',
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = {
    'business_param': {'book_id': '{group_id}', 'comment_sort_debug': False, 'end_offset_time': 0, 'fold_type': 1, 'item_count': 0, 'item_version': '', 'max_item_count': 0, 'need_danmaku_occlusion_face_data': False, 'para_index': 0, 'playlet_item_duration': 0, 'read_item_count': 0, 'req_type': 0, 'start_offset_time': 0, 'need_count': True},
    'comment_source': 1,
    'comment_type': 2,
    'count': 20,
    'group_id': '{group_id}',
    'group_type': 1,
    'server_channel': 7,
    'sort': 1,
    'cursor': '',
}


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
    ap = argparse.ArgumentParser(description="POST /novel/commentapi/comment/list/{group_id}/v1 — /novel/commentapi/comment/list/{group_id}/v1")
    ap.add_argument("group_id", nargs="?", default='7143038691944959011', help="路径参数 group_id")
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    ap.add_argument("-q", "--quiet", action="store_true", help="不打印请求日志")
    args = ap.parse_args(argv[1:])

    ctx = {"group_id": args.group_id}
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
