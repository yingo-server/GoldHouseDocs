#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，12749B（2026-12-19 实跑）

POST /novel/commentapi/idea/list/{item_id}/v1/

端点: POST /novel/commentapi/idea/list/{item_id}/v1/
方法: POST
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /novel/commentapi/idea/list/{item_id}/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/031-post-novel-commentapi-idea-list-item-id-v1.md
参数:
  - item_id（默认 7173216089122439711）
  - comment_source（默认 3）
文档参数原文:
  query reading724_params()；body idea_list_body（:223-231）：item_id、item_version、comment_source（默认 0）
备注:
  位置：rust/src/endpoints/comments.rs:16,721-727（idea_list）
文档 header:
  dragon_read_json_headers()；DeviceSigned POST

用法: python3 scripts/endpoints/061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/novel/commentapi/idea/list/{item_id}/v1/"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'item_id': '7173216089122439711',
    'comment_source': '3',
    'count': '5',
    'offset': '0',
    'sort': '1',
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = {'item_id': '{item_id}', 'item_version': '', 'comment_source': 0}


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
    ap = argparse.ArgumentParser(description="POST /novel/commentapi/idea/list/{item_id}/v1/ — /novel/commentapi/idea/list/{item_id}/v1/")
    ap.add_argument("item_id", nargs="?", default='7173216089122439711', help="路径参数 item_id")
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    ap.add_argument("-q", "--quiet", action="store_true", help="不打印请求日志")
    args = ap.parse_args(argv[1:])

    ctx = {"item_id": args.item_id}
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
