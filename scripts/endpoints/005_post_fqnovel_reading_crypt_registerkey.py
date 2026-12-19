#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ⚠️ 上游业务失败：code=500002 verify fail（2026-12-20 实跑；需加密 content 体）

POST https://api5-normal-sinfonlinea.fqnovel.com/reading/crypt/registerkey

端点: POST /reading/crypt/registerkey
方法: POST
Host: api5-normal-sinfonlinea.fqnovel.com
Path: /reading/crypt/registerkey
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s1-upload/005-post-https-api5-normal-sinfonlinea-fqnovel-com-reading-c.md
文档参数原文:
  content（content 由 device_id(LE8)+user_id(LE8,固定0) 构造后 AES-CBC 加密（见 crypto.py
  build_register_content））；keyver（—）
返回:
  v1_key（大写 hex 16 字节）
备注:
  签名/特殊头：需签名桥；全量 DEVICE。
文档 header:
  签名/特殊头：需签名桥；全量 DEVICE。

用法: python3 scripts/endpoints/005_post_fqnovel_reading_crypt_registerkey.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlinea.fqnovel.com"
PATH = "/reading/crypt/registerkey"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = {"content":"","keyver":1}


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
    ap = argparse.ArgumentParser(description="POST https://api5-normal-sinfonlinea.fqnovel.com/reading/crypt/registe — /reading/crypt/registerkey")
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
