#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0（2026-12-20 修参数：补全 query 常量 + unique_key 毫秒时间戳；改走 fqclient 签名）

POST https://api5-normal-sinfonlinea.fqnovel.com/reading/user/privilege/add/v/

端点: POST /reading/user/privilege/add/v/
方法: POST
Host: api5-normal-sinfonlinea.fqnovel.com
Path: /reading/user/privilege/add/v/
签名: 需要 —— fqclient.request 自动签名（补签名后 code=0；文档原写“无 header 不签名”已过时）
来源:
  - docs/endpoints/s2-pure-reader/049-post-https-api5-normal-sinfonlinea-fqnovel-com-reading-u.md
文档参数原文:
  aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android, device_type, iid,
  os_version=0, version_code=61532, version_name=6.1.5.32, manifest_version_code=61532,
  update_version_code=61532
备注:
  位置：rust/src/device/register.rs:379-426（activate_premium）
  body 的 unique_key 为当前毫秒时间戳字符串（留空/占位时自动填充）

用法: python3 scripts/endpoints/077_post_fqnovel_reading_user_privilege_add_v.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402
import fqsign  # noqa: E402

HOST = "https://api5-normal-sinfonlinea.fqnovel.com"
PATH = "/reading/user/privilege/add/v/"
METHOD = "POST"

# 文档示例默认值（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    'aid': '1967',
    'app_name': 'novelapp',
    'channel': '0',
    'device_type': '25053RT47C',
    'os_version': '0',
    'version_code': '61532',
    'version_name': '6.1.5.32',
    'manifest_version_code': '61532',
    'update_version_code': '61532',
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = {
    'add_count_daily': 0,
    'amount': 2592000,
    'privilege_id': 7210376203117531962,
    'from': 8,
    'unique_key': '',
}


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
    p['device_id'] = p.get('device_id') or fqsign.DEVICE_ID
    p['iid'] = p.get('iid') or fqsign.INSTALL_ID
    return p


def build_body(ctx, body=None):
    obj = body if body is not None else DEFAULT_BODY
    if obj is None:
        return None
    if isinstance(obj, str):
        return obj
    obj = _resolve(obj, ctx)
    if isinstance(obj, dict) and not obj.get('unique_key'):
        obj['unique_key'] = str(int(time.time() * 1000))
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))


def fetch(params=None, body=None, verbose=True):
    p = build_params(params)
    return fqclient.request(HOST + build_path(p), params=p, body=build_body(p, body),
                            method=METHOD, verbose=verbose)


def main(argv):
    ap = argparse.ArgumentParser(description="POST https://api5-normal-sinfonlinea.fqnovel.com/reading/user/privilege/add/v/ — /reading/user/privilege/add/v/")
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    ap.add_argument("-q", "--quiet", action="store_true", help="不打印请求日志")
    args = ap.parse_args(argv[1:])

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
