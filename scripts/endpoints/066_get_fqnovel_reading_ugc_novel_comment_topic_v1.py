#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，7588B（2026-12-19 实跑）

GET /reading/ugc/novel_comment/topic/v1/ 与 /reading/ugc/topic/content/v1/

端点: GET /reading/ugc/novel_comment/topic/v1/
方法: GET
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/ugc/novel_comment/topic/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/036-get-reading-ugc-novel-comment-topic-v1-reading-ugc-topic.md
参数:
  - offset（默认 0）
文档参数原文:
  reading724_params() + topic_id（必填，10–20 位纯数字校验）、book_id=11111；comments 模式追加
  service_id=6、source=bookstore、has_book=true、count=20、offset（默认 0，clamp 0..1_000_000）、sort（create_time 或默认
  smart_hot）、session_id（可选）
备注:
  位置：rust/src/endpoints/community.rs:44-54（community_topic）
文档 header:
  dragon_read_headers()；DeviceSigned

用法: python3 scripts/endpoints/066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/reading/ugc/novel_comment/topic/v1/"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'offset': '0',
    'topic_id': '7381334221975339547',
    'book_id': '11111',
    'count': '20',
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
    ap = argparse.ArgumentParser(description="GET /reading/ugc/novel_comment/topic/v1/ 与 /reading/ugc/topic/content/ — /reading/ugc/novel_comment/topic/v1/")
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
