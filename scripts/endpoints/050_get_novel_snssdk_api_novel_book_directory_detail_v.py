#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过 code=0，返回书籍详情（2026-12-21 按纯净阅读 book.rs:389 item_info 配方修正：aid=1319 + iPhone UA + Referer + Accept-Language）

GET /api/novel/book/directory/detail/v/

端点: GET /api/novel/book/directory/detail/v/
方法: GET
Host: novel.snssdk.com
Path: /api/novel/book/directory/detail/v/
签名: 免签名 —— urllib 直连（带浏览器 UA / Referer）
来源:
  - docs/endpoints/s2-pure-reader/020-get-api-novel-book-directory-detail-v.md
参数:
  - item_ids（默认 7173216089122439711）
文档参数原文:
  aid=1319、item_ids（必填）等
备注:
  位置：rust/src/endpoints/book.rs:354,389-396（item_info）
文档 header:
  item_info_headers()（含 Referer: https://novel.snssdk.com/）；模式 NoSign

用法: python3 scripts/endpoints/050_get_novel_snssdk_api_novel_book_directory_detail_v.py [参数...]   （--set k=v 追加 query；--body JSON 覆盖请求体）"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

HOST = "https://novel.snssdk.com"
PATH = "/api/novel/book/directory/detail/v/"
METHOD = "GET"
REFERER = "https://novel.snssdk.com/"

UA = ("Mozilla/5.0 (iPhone; CPU iPhone OS 16_5 like Mac OS X) AppleWebKit/605.1.15 "
      "(KHTML, like Gecko) Version/16.5 Mobile/15E148 Safari/604.1")
DEFAULT_PARAMS = {
    'aid': '1319',
    'item_ids': '7173216089122439711',
}
DEFAULT_BODY = None
COOKIE = os.environ.get("OB_COOKIE", "")


def build_path(ctx=None):
    try:
        return PATH.format(**{k: urllib.parse.quote(str(v), safe="") for k, v in (ctx or {}).items()})
    except (KeyError, IndexError, ValueError):
        return PATH


def build_url(params=None):
    p = dict(DEFAULT_PARAMS)
    p.update(params or {})
    q = urllib.parse.urlencode({k: v for k, v in p.items() if v not in ("", None)})
    return HOST + build_path(p) + ("?" + q if q else "")


def fetch(params=None, body=None, timeout=30):
    """免签名直连（urllib），返回解析后的 JSON 或 {_status/_error/_raw}。"""
    url = build_url(params)
    headers = {"User-Agent": UA, "Accept": "application/json", "Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8"}
    if REFERER:
        headers["Referer"] = REFERER
    if COOKIE:
        headers["Cookie"] = COOKIE
    data = None
    if METHOD != "GET":
        payload = body if body is not None else DEFAULT_BODY
        if payload is None:
            payload = ""
        if isinstance(payload, str):
            data = payload.encode("utf-8")
        else:
            data = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        headers["Content-Type"] = "application/json; charset=utf-8"
    req = urllib.request.Request(url, data=data, headers=headers, method=METHOD)
    status = 0
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            raw = r.read().decode("utf-8", "replace")
            status = r.status
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        status = e.code
    except Exception as e:  # noqa: BLE001
        print(f"status=0 error={type(e).__name__}: {e}")
        return {"_status": 0, "_error": f"{type(e).__name__}: {e}"}
    try:
        js = json.loads(raw)
    except ValueError:
        js = {"_status": status, "_raw": raw[:2000]}
    if isinstance(js, dict):
        js.setdefault("_status", status)
    return js


def main(argv):
    ap = argparse.ArgumentParser(description="GET /api/novel/book/directory/detail/v/ — /api/novel/book/directory/detail/v/")
    # 本端点无路径参数
    ap.add_argument("--set", action="append", default=[], metavar="K=V",
                    help="追加/覆盖 query 参数，可重复")
    ap.add_argument("--body", default=None, help="JSON 请求体（覆盖默认）")
    args = ap.parse_args(argv[1:])

    ctx = {}
    overrides = {}
    for item in args.set:
        if "=" in item:
            k, v = item.split("=", 1)
            overrides[k.strip()] = v
    js = fetch(overrides, args.body)
    print(json.dumps(js, ensure_ascii=False)[:2000])
    st = js.get("_status") if isinstance(js, dict) else None
    key = "code" if isinstance(js, dict) and "code" in js else "_status"
    print(f"{key}={js.get(key) if isinstance(js, dict) else None}")
    return 0 if (st in (200, None) or (isinstance(js, dict) and js.get("code") == 0)) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv) or 0)
