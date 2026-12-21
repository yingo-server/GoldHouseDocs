#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
状态: ✅ 实测通过：返回 data.token + qrcode(base64 PNG) + expire_time（2026-12-21）

GET https://fanqienovel.com/passport/web/get_qrcode/

端点: GET /passport/web/get_qrcode/
方法: GET
Host: fanqienovel.com
Path: /passport/web/get_qrcode/
签名: 免签名（Web passport，需浏览器 UA + 先 GET 登录页拿 passport_csrf_token cookie）
来源:
  - MoYiC6/fanqie-desktop src-tauri/src/account.rs（get_qrcode）
  - hesan1232/fanqie.koplugin fanqie/qrlogin.lua
  - 番茄 App 扫码登录：拿 token → 轮询 102 check_qrconnect → 成功后 Cookie 含 sessionid
说明:
  - query: passport_jssdk_version=3.0.16, passport_jssdk_type=normal, aid=2503,
    language=zh, account_sdk_source=web, need_logo=true, next=https://fanqienovel.com/
  - 二维码图片写到 /tmp/fanqie_qr.png（data.qrcode 是 base64 PNG，去掉 data:image/png;base64,）
  - 用番茄小说 App 扫码并确认后，用 102 轮询 check_qrconnect（同一 cookie jar）直到 status=success

用法: python3 scripts/endpoints/101_get_fanqienovel_passport_web_get_qrcode.py"""
from __future__ import annotations

import argparse
import base64
import http.cookiejar
import json
import os
import sys
import urllib.parse
import urllib.request

HOST = "https://fanqienovel.com"
PATH = "/passport/web/get_qrcode/"
METHOD = "GET"
LOGIN_PAGE = "https://fanqienovel.com/main/writer/login"
UA = (
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36 Edg/151.0.0.0"
)
QR_PATH = "/tmp/fanqie_qr.png"
COOKIE_PATH = "/tmp/fanqie_cookies.txt"


def _opener() -> urllib.request.OpenerDirector:
    jar = http.cookiejar.MozillaCookieJar(COOKIE_PATH)
    jar.load(ignore_discard=True, ignore_expires=True) if os.path.exists(COOKIE_PATH) else None
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
    op._jar = jar  # type: ignore[attr-defined]
    return op


def _get(opener, url: str, referer: str = "https://fanqienovel.com/") -> str:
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
        "need_logo": "true",
        "next": HOST + "/",
    }
    p.update(params or {})
    opener = _opener()
    try:
        _get(opener, LOGIN_PAGE, referer=HOST + "/")
    except Exception:  # noqa: BLE001 - 预热 cookie 失败不阻断
        pass
    raw = _get(opener, HOST + PATH + "?" + urllib.parse.urlencode(p), referer=LOGIN_PAGE)
    try:
        opener._jar.save(ignore_discard=True, ignore_expires=True)  # type: ignore[attr-defined]
    except Exception:  # noqa: BLE001
        pass
    try:
        js = json.loads(raw)
    except json.JSONDecodeError:
        return {"_raw": raw[:500]}
    data = js.get("data") if isinstance(js, dict) else None
    if isinstance(data, dict) and data.get("qrcode"):
        qr = str(data["qrcode"])
        try:
            img = base64.b64decode(qr.split(",", 1)[-1])
            with open(QR_PATH, "wb") as fh:
                fh.write(img)
            if verbose:
                print(f"二维码已保存: {QR_PATH}（用番茄小说 App 扫码，token={data.get('token')}）")
        except Exception:  # noqa: BLE001
            pass
        data["qrcode"] = f"<base64 PNG, {len(qr)} chars, saved to {QR_PATH}>"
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
    ok = bool((js.get("data") or {}).get("token"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
