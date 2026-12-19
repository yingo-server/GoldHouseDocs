#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0（2026-12-20 修参数：comment_id 改真实 id + body.comment_source=5）

POST /novel/commentapi/reply/list/{comment_id}/v1/

端点: POST /novel/commentapi/reply/list/{comment_id}/v1/
方法: POST
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /novel/commentapi/reply/list/{comment_id}/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/032-post-novel-commentapi-reply-list-comment-id-v1.md
参数:
  - comment_id（默认 7671223070784078617）
  - group_id（默认 7143038691944959011）
  - count（默认 20）
文档参数原文:
  query reading724_params()；body 含 business_param.book_id、group_id、count、cursor
备注:
  位置：rust/src/endpoints/comments.rs:17,824-830（comment_replies）；comments.rs:867-873（playlet_comment_replies，query
  换成 reading724_large_screen_params()，body 含 business_param{book_id=series_id, ref_reply_id,
  insert_reply_ids}、group_id、comment_id、count）
文档 header:
  dragon_read_json_headers()；DeviceSigned POST

用法: python3 scripts/endpoints/062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/novel/commentapi/reply/list/{comment_id}/v1/"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'comment_id': '7669423995826684734',
    'group_id': '7143038691944959011',
    'count': '10',
    'book_id': '7143038691944959011',
    'offset': '0',
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = {'business_param': {'book_id': '7143038691944959011'}, 'group_id': '7143038691944959011', 'comment_id': '{comment_id}', 'count': 20, 'cursor': '', 'comment_source': 5}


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
    ap = argparse.ArgumentParser(description="POST /novel/commentapi/reply/list/{comment_id}/v1/ — /novel/commentapi/reply/list/{comment_id}/v1/")
    ap.add_argument("comment_id", nargs="?", default='7669423995826684734', help="路径参数 comment_id")
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    ap.add_argument("-q", "--quiet", action="store_true", help="不打印请求日志")
    args = ap.parse_args(argv[1:])

    ctx = {"comment_id": args.comment_id}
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
