#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0（2026-12-20 修参数：target 改为有效分享页 URL + share_info_device_params）

GET /reading/user/share/short_url/

端点: GET /reading/user/share/short_url/
方法: GET
Host: api5-normal-sinfonlineb.fqnovel.com
Path: /reading/user/share/short_url/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/023-get-reading-user-share-short-url.md
文档参数原文:
  target（必填）+ share_info_device_params()（book.rs:498-513：ac=wifi, channel=xiaomi_1967_64, aid=1967,
  app_name=novelapp, version_code=65132, version_name=6.5.1.32, device_platform=android, os=android,
  ssmix=a, device_type=FRD-AL10, device_brand=honor, language=zh, os_api=28, os_version=9,
  manifest_version_code=65132, resolution=1080*1920, dpi=480, update_version_code=65132, pv_player=65132,
  need_personal_recommend=1, player_so_load=1, is_android_pad_screen=0, host_abi=arm64-v8a,
  dragon_device_type=phone, compliance_status=0）
备注:
  位置：rust/src/endpoints/book.rs:516,472-479（share_short_url）
文档 header:
  dragon_read_headers()；DeviceSigned

用法: python3 scripts/endpoints/053_get_fqnovel_reading_user_share_short_url.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"
PATH = "/reading/user/share/short_url/"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'target': ('https://changdunovel.com/wap/share-v2.html?aid=1967'
               '&book_id=7143038691944959011&share_type=0'
               '&share_code=lSqTDN0JVaTgvhRcMhDRII24DhP9eHRpFD6A-PRpLPA='
               '&uid=a445b23071b66802f511c3c431753356'
               '&use_open_launch_app=1'),
    'ac': 'wifi',
    'channel': 'xiaomi_1967_64',
    'aid': '1967',
    'app_name': 'novelapp',
    'version_code': '65132',
    'version_name': '6.5.1.32',
    'device_platform': 'android',
    'os': 'android',
    'ssmix': 'a',
    'device_type': 'FRD-AL10',
    'device_brand': 'honor',
    'language': 'zh',
    'os_api': '28',
    'os_version': '9',
    'manifest_version_code': '65132',
    'resolution': '1080*1920',
    'dpi': '480',
    'update_version_code': '65132',
    'pv_player': '65132',
    'need_personal_recommend': '1',
    'player_so_load': '1',
    'is_android_pad_screen': '0',
    'host_abi': 'arm64-v8a',
    'dragon_device_type': 'phone',
    'compliance_status': '0',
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
    ap = argparse.ArgumentParser(description="GET /reading/user/share/short_url/ — /reading/user/share/short_url/")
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
