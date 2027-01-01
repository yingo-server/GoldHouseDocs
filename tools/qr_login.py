#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""番茄网页扫码登录：101 取二维码 → 番茄 App 扫码确认 → 102 轮询拿 sessionid。

成功后把 Cookie 写到 ~/.fq_cookie（k=v; ...），之后 `fqclient.request` / `fqv2.v2_request`
会自动带上（需要登录的端点：账号库/书架/进度/消息/IM/评论写……）。

用法:
    python3 tools/qr_login.py                 # 默认 120 秒轮询超时
    python3 tools/qr_login.py --timeout 180
    python3 tools/qr_login.py --verify        # 登录后调 103 user/info/v2 验一下

二维码图片：/tmp/fanqie_qr.png（自己用图片查看器/手机扫）
"""
from __future__ import annotations

import argparse
import glob
import http.cookiejar
import importlib.util
import json
import os
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EP = os.path.join(ROOT, "scripts", "endpoints")
COOKIE_PATH = "/tmp/fanqie_cookies.txt"
OUT_PATH = os.path.expanduser(os.environ.get("OB_COOKIE_FILE", "~/.fq_cookie"))

def _load(num: str):
    path = glob.glob(os.path.join(EP, f"{num}_*.py"))[0]
    spec = importlib.util.spec_from_file_location(f"ep_{num}", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod

def _jar_to_cookie_header(path: str) -> str:
    jar = http.cookiejar.MozillaCookieJar(path)
    jar.load(ignore_discard=True, ignore_expires=True)
    want = ("sessionid", "sessionid_ss", "sid_tt", "uid_tt", "sid_guard", "passport_csrf_token")
    got: dict[str, str] = {}
    for c in jar:
        if c.name in want and c.value:
            got[c.name] = c.value
    if not got:
        got = {c.name: c.value for c in jar if c.value}
    return "; ".join(f"{k}={v}" for k, v in got.items())

def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--timeout", type=int, default=120)
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args(argv[1:])

    ep101 = _load("101")
    ep102 = _load("102")

    qr = ep101.fetch(verbose=False)
    data = qr.get("data") if isinstance(qr, dict) else None
    if not isinstance(data, dict) or not data.get("token"):
        print("取二维码失败:", json.dumps(qr, ensure_ascii=False)[:300])
        return 1
    token = str(data["token"])
    print(f"二维码已保存到 /tmp/fanqie_qr.png（token={token}），请用番茄小说 App 扫码并确认。")
    print(f"过期时间: {data.get('expire_time')}")

    deadline = time.time() + args.timeout
    last = None
    while time.time() < deadline:
        time.sleep(2.5)
        js = ep102.fetch({"token": token}, verbose=False)
        d = (js or {}).get("data") if isinstance(js, dict) else None
        status = (d or {}).get("status") if isinstance(d, dict) else None
        if status != last:
            print(f"  status={status}")
            last = status
        if status in ("success", "confirmed"):
            break
        if status in ("expired", "fail"):
            print("二维码失效，请重跑本脚本。")
            return 1
    else:
        print("轮询超时，未完成扫码。")
        return 1

    if not os.path.exists(COOKIE_PATH):
        print(f"登录成功但没找到 {COOKIE_PATH}（cookie jar 未落盘）")
        return 1
    header = _jar_to_cookie_header(COOKIE_PATH)
    if not header:
        print("cookie jar 里没有任何 cookie")
        return 1
    with open(OUT_PATH, "w", encoding="utf-8") as fh:
        fh.write(header + "\n")
    os.chmod(OUT_PATH, 0o600)
    names = [p.split("=", 1)[0] for p in header.split("; ")]
    print(f"登录成功，已写 {OUT_PATH}（{len(names)} 个 cookie：{', '.join(names)}）")

    if args.verify:
        ep103 = _load("103")
        js = ep103.fetch(verbose=False)
        d = (js or {}).get("data") if isinstance(js, dict) else None
        name = (d or {}).get("name") if isinstance(d, dict) else None
        print("103 user/info/v2 =>", "code=", (js or {}).get("code"), "name=", name)
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv))
