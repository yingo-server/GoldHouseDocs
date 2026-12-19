#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，15579B（2026-12-20 修参数：补 gold_browser 全量常量 + TTS item_id）

GET /api/novel/audio/speech/text/v1/

端点: GET /api/novel/audio/speech/text/v1/
方法: GET
Host: api-sinfonlinea.fanqiesdk.com
Path: /api/novel/audio/speech/text/v1/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/040-get-api-novel-audio-speech-text-v1.md
参数:
  - item_id（默认 7173216089122439711）
  - item_ids（默认 7173216089122439711）
  - genre（默认 4）
  - tone_id（默认 0）
文档参数原文:
  item_id（缺省取 item_ids）、genre 默认 4、tone_id 默认 99；其余固定为浏览器端（aid=6589）常量：device_platform=android, os=android,
  ssmix=a, aid=6589, app_name=gold_browser, version_code=150800, version_name=15.8.0,
  manifest_version_code=15800, update_version_code=158004(wkcontent 为 15800), ab_group=94569,102754,
  ab_feature=94563,102749, resolution=1080*1920, dpi=480, device_type=FRD-AL10, device_brand=honor,
  language=zh, os_api=28, os_version=9, ac=wifi, current_launch_mode=enter_launch, pass_through=update64,
  recommend_switch=true, current_launch_mode_hot=enter_launch, is_db=0,
  today_first_launch_mode=enter_launch, dq_param=1, isTTWebViewHeifSupport=0, plugin=0,
  openlive_plugin_status=0, client_vid=13599182,1569719
备注:
  位置：rust/src/endpoints/audio_text.rs:22-23,83-90（audio_timeline）；wkcontent.rs:10-11,39-47（wkcontent，raw_url
  拼接）
文档 header:
  audio_text 用 dragon_read_headers()；wkcontent 用 wkcontent_headers()（com.cat.readall/15800 UA、sdk-
  version:2、passport-sdk-version:505317、x-vc-bdturing-sdk-version:4.0.3.cn、x-tt-request-
  tag:n=0;s=1;p=0、x-ss-dp:6589）；均 DeviceSigned

用法: python3 scripts/endpoints/069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://api-sinfonlinea.fanqiesdk.com"
PATH = "/api/novel/audio/speech/text/v1/"
METHOD = "GET"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'item_id': '7664612923993670206',
    'item_ids': '7664612923993670206',
    'genre': '4',
    'tone_id': '0',
    'device_platform': 'android',
    'os': 'android',
    'ssmix': 'a',
    'aid': '6589',
    'app_name': 'gold_browser',
    'version_code': '150800',
    'version_name': '15.8.0',
    'manifest_version_code': '15800',
    'update_version_code': '158004',
    'ab_group': '94569,102754',
    'ab_feature': '94563,102749',
    'resolution': '1080*1920',
    'dpi': '480',
    'device_type': 'FRD-AL10',
    'device_brand': 'honor',
    'language': 'zh',
    'os_api': '28',
    'os_version': '9',
    'ac': 'wifi',
    'current_launch_mode': 'enter_launch',
    'pass_through': 'update64',
    'recommend_switch': 'true',
    'current_launch_mode_hot': 'enter_launch',
    'is_db': '0',
    'today_first_launch_mode': 'enter_launch',
    'dq_param': '1',
    'isTTWebViewHeifSupport': '0',
    'plugin': '0',
    'openlive_plugin_status': '0',
    'client_vid': '13599182,15697199,13812938',
    'rom_version': '28',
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
    ap = argparse.ArgumentParser(description="GET /api/novel/audio/speech/text/v1/ — /api/novel/audio/speech/text/v1/")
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
