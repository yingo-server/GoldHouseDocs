#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，768238B（2026-12-19 实跑）

POST /novel/player/video_detail/v1/

端点: POST /novel/player/video_detail/v1/
方法: POST
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /novel/player/video_detail/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/043-post-novel-player-video-detail-v1.md
参数:
  - book_id（默认 7143038691944959011）
文档参数原文:
  body 由 video_detail_body（:1084-1114）构造：biz_param{device_level:3, need_all_video_definition:true,
  need_mp4_align:false, source(默认 5), use_os_player:false, video_id_type(默认 1), video_platform(可选),
  ...}；series_id 来自 series_id/book_id 参数
备注:
  位置：rust/src/endpoints/video.rs:44,1048-1054,1072-1074（video_detail）
文档 header:
  phoenix_player_headers()；DeviceSigned POST

用法: python3 scripts/endpoints/072_post_fqnovel_novel_player_video_detail_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/novel/player/video_detail/v1/"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'book_id': '7143038691944959011',
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = {'series_id': '7143038691944959011', 'biz_param': {'device_level': 3, 'need_all_video_definition': True, 'need_mp4_align': False, 'source': 5, 'use_os_player': False, 'video_id_type': 1}}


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
    ap = argparse.ArgumentParser(description="POST /novel/player/video_detail/v1/ — /novel/player/video_detail/v1/")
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
