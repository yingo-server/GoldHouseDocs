#!/usr/bin/env python3
"""fqv2 — 2026-12 新版签名通道（appsign + 新画像设备 7.3.9.32）。

迁移自 Linmord/fanqie-go `internal/appapi/device.go`（registerDevice / registerKey /
contentPairs / v2Send）与 `internal/appsign/appsign.go`（见 fqappsign.py）。

用途：Reader/full/v 正文、评论区、社区、消息等 2026-12 起只认 appsign 的接口。
对外接口：
  ready() -> (device, key)
  v2_request(base, path, extra=None, body=None, method=None, cookie="", ver=None) -> dict
  fetch_content(item_id, book_id="0") -> str  （明文 HTML，已 AES 解密 + gzip）
"""
from __future__ import annotations

import base64
import gzip
import json
import os
import subprocess
import sys
import time
import urllib.parse
import uuid

import fqappsign as A
import fqalgos

V2_VERSION_NAME = "7.3.9.32"
V2_VERSION_CODE = 73932
V2_CHANNEL = "xiaomi_1967_64"
REGISTER_URL = "https://log5-applog-lq.fqnovel.com/service/2/device_register/"
CONTENT_HOST = "https://api5-normal-sinfonlinea.fqnovel.com"
APP_BASE = "https://reading.snssdk.com/reading"
SHARED_KEY = bytes.fromhex("ac25c67ddd8f38c1b37a2348828e222e")
DEVICE_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".v2_device.json")

PROFILES = [
    {"brand": "Xiaomi", "model": "23127PN0CC", "os_version": "14", "os_api": 34,
     "build_id": "UKQ1.230804.001", "resolution": "1200*2670", "dpi": "460", "cpu_abi": "arm64-v8a"},
    {"brand": "vivo", "model": "V2218A", "os_version": "14", "os_api": 34,
     "build_id": "PD2230F_EX_A_14.2.8.2", "resolution": "1080*2400", "dpi": "480", "cpu_abi": "arm64-v8a"},
    {"brand": "OPPO", "model": "CPH2573", "os_version": "14", "os_api": 34,
     "build_id": "CPH2573_14.0.1.20240115", "resolution": "1080*2412", "dpi": "480", "cpu_abi": "arm64-v8a"},
    {"brand": "HONOR", "model": "LNA-AL00", "os_version": "15", "os_api": 35,
     "build_id": "LNA-AL00_15.0.0.203", "resolution": "1200*2652", "dpi": "480", "cpu_abi": "arm64-v8a"},
]


def ua_for(profile: dict) -> str:
    return (
        f"com.dragon.read/{V2_VERSION_CODE} (Linux; U; Android {profile['os_version']}; zh-CN; "
        f"{profile['model']}; Build/{profile['build_id']}; Cronet/TTNetVersion:8d40f833 2026-03-03 "
        "QuicVersion:21ac1950 2025-11-18)"
    )


def _curl(url: str, method: str = "GET", headers: dict | None = None,
          body: bytes | None = None, timeout: int = 30) -> tuple[int, bytes]:
    cmd = ["curl", "-sS", "--http1.1", "--max-time", str(timeout), "-X", method,
           "-w", "\n__STATUS__%{http_code}", url]
    for k, v in (headers or {}).items():
        cmd += ["-H", f"{k}: {v}"]
    if body is not None:
        cmd += ["--data-binary", "@-"]
    proc = subprocess.run(cmd, input=body or b"", capture_output=True)
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.decode("utf-8", "replace"))
    out = proc.stdout
    status = 0
    marker = b"__STATUS__"
    if marker in out:
        out, _, tail = out.rpartition(marker)
        try:
            status = int(tail.strip())
        except ValueError:
            status = 0
    return status, out


def _load():
    if os.path.exists(DEVICE_FILE):
        try:
            d = json.load(open(DEVICE_FILE, encoding="utf-8"))
            if d.get("device") and d.get("key"):
                return d["device"], bytes.fromhex(d["key"])
        except Exception:  # noqa: BLE001
            pass
    return None, None


def _save(dev: dict, key: bytes) -> None:
    json.dump({"device": dev, "key": key.hex(), "updated_at": int(time.time())},
              open(DEVICE_FILE, "w", encoding="utf-8"), ensure_ascii=False)


def _register_device(profile_idx: int = 0) -> dict:
    profile = PROFILES[profile_idx % len(PROFILES)]
    cdid = str(uuid.uuid4())
    openudid = os.urandom(8).hex()
    req_id = str(uuid.uuid4())
    gen_ms = int(time.time() * 1000)
    oaid = str(uuid.uuid4())
    body = {
        "magic_tag": "ss_app_log",
        "header": {
            "display_name": "番茄免费小说", "aid": 1967, "channel": V2_CHANNEL,
            "package": "com.dragon.read", "app_version": V2_VERSION_NAME,
            "version_code": V2_VERSION_CODE, "update_version_code": V2_VERSION_CODE,
            "manifest_version_code": V2_VERSION_CODE, "os": "Android",
            "os_version": profile["os_version"], "os_api": profile["os_api"],
            "device_model": profile["model"], "device_brand": profile["brand"],
            "device_manufacturer": profile["brand"], "cpu_abi": profile["cpu_abi"],
            "language": "zh", "timezone": 8, "access": "wifi", "region": "CN",
            "tz_name": "Asia/Shanghai", "tz_offset": 28800,
            "cdid": cdid, "openudid": openudid, "clientudid": str(uuid.uuid4()),
            "ipv6_list": [], "sim_serial_number": [],
            "oaid": {"req_id": oaid, "hw_id_version_code": "0", "take_ms": "6",
                     "is_track_limited": "false", "query_times": "1", "id": oaid,
                     "time": str(gen_ms - 200)},
            "oaid_may_support": True, "req_id": req_id, "device_platform": "android",
            "guest_mode": 0, "is_system_app": 0, "sdk_flavor": "china",
            "device_id": "0", "install_id": "0",
        },
        "_gen_time": gen_ms,
    }
    plain = json.dumps(body, ensure_ascii=False, separators=(",", ":")).encode()
    enc = fqalgos.tt_encrypt(gzip.compress(plain, mtime=0))
    headers = {
        "User-Agent": ua_for(profile), "Content-Type": "application/octet-stream;tt-data=a",
        "log-encode-type": "gzip", "sdk-version": "2", "passport-sdk-version": "5051452",
        "x-vc-bdturing-sdk-version": "4.0.3.cn", "x-ss-dp": "1967",
        "X-SS-STUB": __import__("hashlib").md5(enc).hexdigest().upper(),
    }
    status, out = _curl(f"{REGISTER_URL}?req_id={req_id}&tt_data=a", "POST", headers, enc)
    if status != 200:
        raise RuntimeError(f"device register HTTP {status}: {out[:200]!r}")
    data = json.loads(out.decode("utf-8", "replace"))
    dev = {"device_id": str(data["device_id_str"]), "install_id": str(data["install_id_str"]),
           "cdid": cdid, "openudid": openudid, "profile": profile}
    return dev


def _cookie_header(dev: dict, cookie: str = "") -> str:
    """设备 cookie + 登录 cookie（OB_COOKIE / ~/.fq_cookie）。

    需要登录的端点（账号库/消息/IM/评论写）靠这里的 sessionid；
    不登录时就是单纯的 store-region + install_id 组合。
    """
    base = cookie or f"store-region=; store-region-src=; install_id={dev['install_id']}; ttreq="
    try:
        import fqclient

        extra = fqclient.cookie()
    except Exception:  # noqa: BLE001
        extra = ""
    if extra and extra not in base:
        base = f"{base} {extra}" if not base.endswith(";") else f"{base} {extra}"
    return base

def _pairs(dev: dict) -> list[tuple[str, str]]:
    p = dev["profile"]
    return [
        ("iid", dev["install_id"]), ("device_id", dev["device_id"]), ("ac", "wifi"),
        ("channel", V2_CHANNEL), ("aid", "1967"), ("app_name", "novelapp"), ("cdid", dev["cdid"]),
        ("version_code", str(V2_VERSION_CODE)), ("version_name", V2_VERSION_NAME),
        ("device_platform", "android"), ("os", "android"), ("ssmix", "a"),
        ("device_type", p["model"]), ("device_brand", p["brand"]), ("language", "zh"),
        ("os_api", str(p["os_api"])), ("os_version", p["os_version"]),
        ("manifest_version_code", str(V2_VERSION_CODE)), ("resolution", p["resolution"]),
        ("dpi", p["dpi"]), ("update_version_code", str(V2_VERSION_CODE)),
        ("host_abi", p["cpu_abi"]), ("dragon_device_type", "phone"),
        ("pv_player", str(V2_VERSION_CODE)), ("compliance_status", "0"),
        ("need_personal_recommend", "1"), ("player_so_load", "1"),
        ("is_android_pad_screen", "0"), ("openudid", dev["openudid"]),
    ]


def v2_request(base: str, path: str, extra=None, body: bytes | None = None,
               method: str | None = None, cookie: str = "") -> dict:
    """appsgn 签名请求。base 如 https://api5-normal-sinfonlinea.fqnovel.com，
    path 如 /reading/reader/full/v（base 里已带 /reading 的传 reading.snssdk.com/reading）。"""
    dev, key = ready()
    pairs = _pairs(dev)
    for e in (extra or []):
        for i, (k, _v) in enumerate(pairs):
            if k == e[0]:
                pairs[i] = (e[0], str(e[1]))
                break
        else:
            pairs.append((e[0], str(e[1])))
    query, headers = A.sign(pairs, dev["device_id"], V2_VERSION_NAME, body)
    url = base + path + "?" + query
    h = {
        "User-Agent": ua_for(dev["profile"]), "x-ss-dp": "1967", "lc": "101",
        "Cookie": _cookie_header(dev, cookie),
        "x-reading-request": f"{int(time.time() * 1000)}-{int.from_bytes(os.urandom(4), 'big') % (1 << 30)}",
    }
    h.update(headers)
    if body is not None:
        h["Content-Type"] = "application/json; UTF-8"
    m = method or ("POST" if body is not None else "GET")
    status, out = _curl(url, m, h, body)
    txt = out.decode("utf-8", "replace")
    try:
        js = json.loads(txt)
    except Exception:  # noqa: BLE001
        js = {"_status": status, "_raw": txt[:500]}
    if isinstance(js, dict):
        js.setdefault("_status", status)
    return js


_STATE: dict = {"device": None, "key": None}
_LOCK = False


def ready() -> tuple[dict, bytes]:
    global _STATE
    if _STATE["device"] and _STATE["key"]:
        return _STATE["device"], _STATE["key"]
    dev, key = _load()
    if dev is None:
        dev = _register_device(0)
        _save(dev, b"")
        key = _register_key(dev)
        _save(dev, key)
    _STATE = {"device": dev, "key": key}
    return dev, key


def _register_key(dev: dict) -> bytes:
    iv = os.urandom(8).hex().encode()
    plain = int(dev["device_id"]).to_bytes(8, "little") + bytes(8)
    enc = fqalgos._aes_cbc_encrypt(fqalgos._pkcs7(plain), SHARED_KEY, iv[:16])
    content = base64.b64encode(iv + enc).decode()
    body = json.dumps({"content": content, "keyver": 0}, separators=(",", ":")).encode()
    js = _v2_send_with(dev, APP_BASE, "/crypt/registerkey", None, body)
    data = (js or {}).get("data") or {}
    key_b64 = data.get("key") or ""
    if not key_b64:
        raise RuntimeError(f"registerkey failed: {js}")
    raw = base64.b64decode(key_b64)
    return fqalgos._unpad(fqalgos._aes_cbc_decrypt(raw[16:], SHARED_KEY, raw[:16]))


def _v2_send_with(dev: dict, base: str, path: str, extra, body) -> dict:
    pairs = _pairs(dev)
    for e in (extra or []):
        pairs.append((e[0], str(e[1])))
    query, headers = A.sign(pairs, dev["device_id"], V2_VERSION_NAME, body)
    url = base + path + "?" + query
    h = {"User-Agent": ua_for(dev["profile"]), "x-ss-dp": "1967", "lc": "101",
         "Cookie": _cookie_header(dev, ""),
         "x-reading-request": f"{int(time.time() * 1000)}-{int.from_bytes(os.urandom(4), 'big') % (1 << 30)}"}
    h.update(headers)
    if body is not None:
        h["Content-Type"] = "application/json; UTF-8"
    status, out = _curl(url, "POST" if body is not None else "GET", h, body)
    try:
        return json.loads(out.decode("utf-8", "replace"))
    except Exception:  # noqa: BLE001
        return {"_status": status, "_raw": out[:300].decode("utf-8", "replace")}


def reset_device() -> None:
    """丢弃当前设备/密钥（内存态 + 磁盘缓存），下次 ready() 会重新注册。

    什么时候用：正文接口 HTTP 200 空包 / content == "Invalid" / code 110 ——
    上游把设备作废了（2026-12 起设备会被批量淘汰；网关那边踩过的坑，见
    docs/ALGORITHMS.md §D「网关实践」）。单设备缓存的脚本不加这一步就会一直空包。
    """
    global _STATE
    _STATE = {"device": None, "key": None}
    try:
        if os.path.exists(DEVICE_FILE):
            os.remove(DEVICE_FILE)
    except OSError:  # noqa: BLE001 - 删不掉也不影响内存态重建
        pass

def fetch_content(item_id: str, book_id: str = "0", retries: int = 2) -> dict:
    """取一章正文 → {html, title}。

    失败（HTTP 200 空包 / content=Invalid / code 110）时**换一台新画像设备重试**；
    retries 次都失败才抛 RuntimeError。
    """
    last_err = ""
    for attempt in range(max(1, retries)):
        dev, key = ready()
        js = v2_request(CONTENT_HOST, "/reading/reader/full/v",
                        [("book_id", str(book_id)), ("item_id", str(item_id))])
        if not isinstance(js, dict):
            raise RuntimeError(f"content response unexpected: {str(js)[:200]}")
        data = js.get("data") if isinstance(js, dict) else None
        content = str((data or {}).get("content") or "") if isinstance(data, dict) else ""
        if not isinstance(data, dict) or not content or content == "Invalid":
            last_err = f"content response unexpected: {str(js)[:160]}"
            reset_device()
            if attempt + 1 < retries:
                time.sleep(0.8)
            continue
        try:
            raw = base64.b64decode(content)
            plain = fqalgos._aes_cbc_decrypt(raw[16:], key, raw[:16])
            plain = fqalgos._unpad(plain)
            if str(data.get("compress_status") or "") == "1":
                plain = gzip.decompress(plain)
            return {"html": plain.decode("utf-8"), "title": str(data.get("title") or "")}
        except Exception as exc:  # noqa: BLE001 - 密钥失效也按换设备处理
            last_err = f"content decrypt failed: {exc}"
            reset_device()
            if attempt + 1 < retries:
                time.sleep(0.8)
    raise RuntimeError(last_err or "content empty/Invalid")
