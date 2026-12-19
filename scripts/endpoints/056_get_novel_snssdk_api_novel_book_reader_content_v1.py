#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ⚠️ 参数已按文档补全（2026-12-20 实测）：仍 code=1101001（需 DH y 头解密，非 query 参数问题）

GET /api/novel/book/reader/content/v1

端点: GET /api/novel/book/reader/content/v1
方法: GET
Host: novel.snssdk.com
Path: /api/novel/book/reader/content/v1
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/026-get-api-novel-book-reader-content-v1.md
参数:
  - item_id（默认 7173216089122439711）
  - item_ids（默认 7173216089122439711）
文档参数原文:
  item_id（必填，item_ids 别名）
备注:
  位置：rust/src/endpoints/dhcontent.rs:13-17,96-105（fetch_novel_reader_content，被 content.rs api_type=novel 与
  toutiao.rs:11-19 route toutiao 调用）
文档 header:
  novel_reader_content_headers(y)：User-Agent: com.ss.android.article.news/13400 (Linux; U; Android 10;
  zh_CN; tb8788p1_64_bsp; Build/QQ3A.200805.001; Cronet/TTNetVersion:fc4cebd3 2024-12-10
  QuicVersion:d9628e3d 2024-10-11)，Accept-Encoding: gzip, deflate，y: {DH y}；模式 Signed

用法: python3 scripts/endpoints/056_get_novel_snssdk_api_novel_book_reader_content_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://novel.snssdk.com"
PATH = "/api/novel/book/reader/content/v1"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'item_id': '7173216089122439711',
    'aid': '13',
    'app_name': 'novelapp',
    'channel': '0',
    'device_platform': 'android',
    'device_type': '25053RT47C',
    'os_version': '10',
    'support_image': '1',
    'version_code': '66.9',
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
    ap = argparse.ArgumentParser(description="GET /api/novel/book/reader/content/v1 — /api/novel/book/reader/content/v1")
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
