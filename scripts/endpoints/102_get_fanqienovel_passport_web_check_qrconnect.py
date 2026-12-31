#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过（2026-12-21）；需先跑 101 取 token（无 token 时返回 missing token）

GET https://fanqienovel.com/passport/web/check_qrconnect/

端点: GET /passport/web/check_qrconnect/
方法: GET
Host: fanqienovel.com
Path: /passport/web/check_qrconnect/
签名: 免签名（Web passport；与 101 共用 /tmp/fanqie_cookies.txt）
来源:
  - MoYiC6/fanqie-desktop src-tauri/src/account.rs（check_qrcode）
  - hesan1232/fanqie.koplugin fanqie/qrlogin.lua
说明:
  - query: passport_jssdk_version=3.0.16, passport_jssdk_type=normal, aid=2503,
    language=zh, account_sdk_source=web, token=<101 拿到的 token>, next=https://fanqienovel.com/
  - status: new=等待扫码 / scanned=已扫码待确认 / expired=已过期 / success=登录成功
    （success 时跟随 data.redirect_url 拿 sessionid cookie，写入 /tmp/fanqie_cookies.txt）
  - 登录成功后 Cookie（sessionid/sessionid_ss/sid_tt）可直接用于 103 /api/user/info/v2
    以及 account_library 的 8 个书架/进度接口

用法: python3 scripts/endpoints/102_get_fanqienovel_passport_web_check_qrconnect.py --set token=<TOKEN>"""
from __future__ import annotations

import argparse
import http.cookiejar
import json
import os
import sys
import urllib.parse
import urllib.request

HOST = "https://fanqienovel.com"
PATH = "/passport/web/check_qrconnect/"
METHOD = "GET"
LOGIN_PAGE = "https://fanqienovel.com/main/writer/login"
UA = (
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36 Edg/151.0.0.0"
)
COOKIE_PATH = "/tmp/fanqie_cookies.txt"


def _opener() -> urllib.request.OpenerDirector:
    jar = http.cookiejar.MozillaCookieJar(COOKIE_PATH)
    if os.path.exists(COOKIE_PATH):
        try:
            jar.load(ignore_discard=True, ignore_expires=True)
        except Exception:  # noqa: BLE001
            pass
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
    op._jar = jar  # type: ignore[attr-defined]
    return op


def _get(opener, url: str, referer: str = "https://fanqienovel.com/", follow: bool = True) -> str:
    req = urllib.request.Request(
        url,
        headers={
            "User-Agent": UA,
            "Accept": "application/json, text/plain, */*",
            "Accept-Language": "zh-CN,zh;q=0.9",
            "Referer": referer,
            "Origin": HOST,
        },
    )
    with opener.open(req, timeout=25) as resp:
        return resp.read().decode("utf-8", "replace")


def fetch(params=None, body=None, verbose=True):
    p = {
        "passport_jssdk_version": "3.0.16",
        "passport_jssdk_type": "normal",
        "aid": "2503",
        "language": "zh",
        "account_sdk_source": "web",
        "next": HOST + "/",
    }
    p.update(params or {})
    if not p.get("token"):
        return {"_error": "missing token (先用 101 get_qrcode 拿 token)"}
    opener = _opener()
    raw = _get(opener, HOST + PATH + "?" + urllib.parse.urlencode(p), referer=LOGIN_PAGE)
    try:
        js = json.loads(raw)
    except json.JSONDecodeError:
        return {"_raw": raw[:500]}
    data = js.get("data") if isinstance(js, dict) else {}
    if isinstance(data, dict):
        status = data.get("status")
        if status in ("success", "confirmed") and data.get("redirect_url"):
            try:
                _get(opener, str(data["redirect_url"]), referer=LOGIN_PAGE)
            except Exception:  # noqa: BLE001
                pass
    try:
        opener._jar.save(ignore_discard=True, ignore_expires=True)  # type: ignore[attr-defined]
    except Exception:  # noqa: BLE001
        pass
    return js


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--set", action="append", default=[], metavar="K=V")
    ap.add_argument("-q", "--quiet", action="store_true")
    a = ap.parse_args(argv[1:])
    ov = {}
    for item in a.set:
        if "=" in item:
            k, v = item.split("=", 1)
            ov[k.strip()] = v
    js = fetch(ov, verbose=not a.quiet)
    print(json.dumps(js, ensure_ascii=False)[:1500])
    ok = isinstance(js, dict) and (js.get("data") or {}).get("status") is not None
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
