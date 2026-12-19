#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 HTTP 200，55B（2026-12-19 实跑）

POST https://log.snssdk.com/service/2/device_register/

端点: POST /service/2/device_register/
方法: POST
Host: log.snssdk.com
Path: /service/2/device_register/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s2-pure-reader/047-post-https-log-snssdk-com-service-2-device-register.md
文档参数原文:
  DevInfo::url_params（:96-140）：tt_data=a, os_api=29, device_type=MI 12, ssmix=a,
  manifest_version_code=65132, dpi=560, version_name=6.5.1.32, ts=<now_secs>, cpu_support64=true,
  app_type=normal, appTheme=light, ac=wifi, host_abi=arm64-v8a, update_version_code=65132,
  channel=xiaomi_1967_64, _rticket=<now_millis>, device_platform=android, version_code=65132, cdid=<uuid>,
  os=android, is_android_pad=0, openudid=<hex16>, package=com.dragon.read, resolution=1440*2392,
  os_version=10, language=zh, device_brand=Xiaomi, need_personal_recommend=1, aid=1967, minor_status=0,
  app_name=novel, mcc_mnc=46007（按 key 排序后拼接）
备注:
  位置：rust/src/device/register.rs:286-323（device_register）
文档 header:
  content-type: application/octet-stream;tt-data=a、accept-encoding: gzip、user-agent: com.dragon.read/65132
  (Linux; U; Android 10; zh_CN; MI 12; Build/MMB29M; Cronet/TTNetVersion:9ac8d95c 2024-11-25
  QuicVersion:3f326df4 2024-11-14)、host: log.snssdk.com、connection: Keep-Alive

用法: python3 scripts/endpoints/075_post_log_snssdk_service_2_device_register.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = "https://log.snssdk.com"
PATH = "/service/2/device_register/"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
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
    ap = argparse.ArgumentParser(description="POST https://log.snssdk.com/service/2/device_register/ — /service/2/device_register/")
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
