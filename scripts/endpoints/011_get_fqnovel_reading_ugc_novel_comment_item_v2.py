#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，112733B（2026-12-20 实跑；改签名并补 item_id/book_id/offset/count）

(原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/item/v2/

端点: GET /reading/ugc/novel_comment/item/v2/
方法: GET
Host: api5-normal-sinfonlinea.fqnovel.com
Path: /reading/ugc/novel_comment/item/v2/
签名: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
来源:
  - docs/endpoints/s1-upload/011-https-api5-normal-sinfonlinea-fqnovel-com-reading-ugc-no.md
返回:
  data.comment[]：comment_id/text/digg_count/reply_count/user_info{...}/detail_reply_list[]（楼中楼预览；**没有 reply_list 字段**）
  另有 comment_cnt/has_more/next_offset/user_comment/novel_topics 等；42 个键详见 docs/API.md §2.1

用法: python3 scripts/endpoints/011_get_fqnovel_reading_ugc_novel_comment_item_v2.py   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fqclient  # noqa: E402

HOST = 'https://api5-normal-sinfonlinea.fqnovel.com'
PATH = '/reading/ugc/novel_comment/item/v2/'
METHOD = 'GET'

# 文档默认参数（可用 --set k=v 覆盖）
DEFAULT_PARAMS = {
    "item_id": "7173216089122439711",
    "book_id": "7143038691944959011",
    "aid": "1967",
    "offset": "0",
    "count": "20"
}

# 默认 JSON body（POST 用；--body 可覆盖）
DEFAULT_BODY = None

def build_path(ctx=None):
    """把 PATH 里的 {xxx} 占位符替换为实际参数。"""
    try:
        return PATH.format(**{k: urllib.parse.quote(str(v), safe="") for k, v in (ctx or {}).items()})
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
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))

def fetch(params=None, body=None, verbose=True):
    p = build_params(params)
    return fqclient.request(HOST + build_path(p), params=p, body=build_body(p, body),
                            method=METHOD, verbose=verbose)

def main(argv):
    ap = argparse.ArgumentParser(description="GET {host}{path}".format(host=HOST, path=PATH))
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
    if isinstance(js.get("data"), (dict, list)) and js.get("message") == "SUCCESS":
        print("code=None（SUCCESS，无 code 字段）")
        return 0
    print(f"code=None（无 code 字段，HTTP {js.get('_status')}）")
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv) or 0)
