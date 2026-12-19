#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ⚠️ 参数已按文档补全（2026-12-20 实测）：有效格式 post_id 返回 code=101031 该帖子已被删除（需真实 UGC 帖子 id）

GET /reading/ugc/postdata/detail/v

端点: GET /reading/ugc/postdata/detail/v
方法: GET
Host: api3-normal-sinfonlinea.fqnovel.com
Path: /reading/ugc/postdata/detail/v
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/017-get-reading-ugc-postdata-detail-v.md
文档参数原文:
  post_id（必填）、relative_id=0、source_type=16、relative_type=5、ac=wifi、channel=43536133a、aid=1967、app_name=novelapp、version_code=70932、version_name=7.0.9.32、device_platform=android、os=android、ssmix=a、device_type=2112123AC、device_brand=Xiaomi、language=zh、os_api=33、os_version=13、manifest_version_code=70932、resolution=1080*2313、dpi=440、update_version_code=70932、host_abi=armeabi-v7a、dragon_device_type=phone、pv_player=70932、compliance_status=0、need_personal_recommend=1、player_so_load=1、is_android_pad_screen=0、rom_version=miui_V816_V816.0.10.0.TLDCNXM
备注:
  位置：rust/src/endpoints/book.rs:185-186,246-252（novel_detail）
文档 header:
  novel_detail_headers()（book.rs:186 附近，7.0.9.32 UA）；模式 Signed（非 DeviceSigned）

用法: python3 scripts/endpoints/047_get_fqnovel_reading_ugc_postdata_detail_v.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api3-normal-sinfonlinea.fqnovel.com"
PATH = "/reading/ugc/postdata/detail/v"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'post_id': '7173216089122439711',
    'relative_id': '0',
    'source_type': '16',
    'relative_type': '5',
    'ac': 'wifi',
    'channel': '43536133a',
    'aid': '1967',
    'app_name': 'novelapp',
    'version_code': '70932',
    'version_name': '7.0.9.32',
    'device_platform': 'android',
    'os': 'android',
    'ssmix': 'a',
    'device_type': '2112123AC',
    'device_brand': 'Xiaomi',
    'language': 'zh',
    'os_api': '33',
    'os_version': '13',
    'manifest_version_code': '70932',
    'resolution': '1080*2313',
    'dpi': '440',
    'update_version_code': '70932',
    'host_abi': 'armeabi-v7a',
    'dragon_device_type': 'phone',
    'pv_player': '70932',
    'compliance_status': '0',
    'need_personal_recommend': '1',
    'player_so_load': '1',
    'is_android_pad_screen': '0',
    'rom_version': 'miui_V816_V816.0.10.0.TLDCNXM',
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
    ap = argparse.ArgumentParser(description="GET /reading/ugc/postdata/detail/v — /reading/ugc/postdata/detail/v")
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
