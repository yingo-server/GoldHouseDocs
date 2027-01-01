#!/usr/bin/env python3
"""
fqclient — 番茄网关请求封装（签名 Python 实现，传输走 curl）

为什么用 curl 传输：novelfm/正文 等网关会做 TLS/客户端指纹校验，
Python 自带 http.client 的 ClientHello 会被判定为「非官方客户端」并返回
code 6000「当前版本不安全」。curl 的握手能通过校验，因此：
    签名（x-argus / x-ladon / x-ss-stub）全部在 Python 里完成，
    只把已构造好的 URL + headers + body 交给 curl 发送。
"""
from __future__ import annotations

import json
import os
import subprocess

import fqsign as f

# --------------------------------------------------------------------------
# 登录态 Cookie（需要登录的端点：账号库/书架/进度/消息/IM/评论写……）
# 优先环境变量 OB_COOKIE，其次 ~/.fq_cookie（可用 OB_COOKIE_FILE 覆盖路径）。
# 文件格式随意：整行 Cookie 头、多行 k=v、或 Netscape 的 cookies.txt 都认。
# --------------------------------------------------------------------------
def cookie() -> str:
    raw = os.environ.get("OB_COOKIE", "").strip()
    if not raw:
        path = os.path.expanduser(os.environ.get("OB_COOKIE_FILE", "~/.fq_cookie"))
        try:
            raw = open(path, encoding="utf-8").read().strip()
        except OSError:
            return ""
    if not raw:
        return ""
    if "\n" not in raw and ";" not in raw and "=" in raw:
        return raw  # 已是 "k=v" 或 "a=1; b=2"
    if ";" in raw and "\n" not in raw:
        return raw  # 整行 Cookie 头
    pairs: list[str] = []
    for line in raw.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if "\t" in line:  # Netscape cookie jar: domain flag path secure expiry name value
            parts = line.split("\t")
            if len(parts) >= 7:
                pairs.append(f"{parts[5]}={parts[6]}")
            continue
        pairs.append(line)
    return "; ".join(pairs)

HOST = "https://api5-normal-sinfonlineb.fqnovel.com"


# --------------------------------------------------------------------------
# 传输层
# --------------------------------------------------------------------------
def _curl(url: str, method: str, headers: dict, body: bytes | None,
          timeout: int = 40) -> tuple[int, bytes]:
    cmd = ["curl", "-sS", "--http1.1", "--max-time", str(timeout), "-X", method, url]
    for k, v in headers.items():
        cmd += ["-H", f"{k}: {v}"]
    if body is not None:
        cmd += ["--data-binary", "@-"]
    proc = subprocess.run(cmd, input=body or b"", capture_output=True)
    if proc.returncode != 0:
        raise RuntimeError(f"curl failed: {proc.stderr.decode('utf-8', 'replace')}")
    # 用 -D 拿到状态码太重；这里用 HEAD 技巧也不必要，curl 用 --write-out 更简单
    return 0, proc.stdout


def request(url: str, params: dict | None = None, body: str | None = None,
            method: str = "GET", ua: str = f.UA, verbose: bool = True,
            headers_extra: dict | None = None,
            device_id: str | None = None, install_id: str | None = None,
            gorgon: bool = False) -> dict:
    """发一个已签名请求，返回解析后的 JSON（或 {_raw}/{_status}）。"""
    q = f.canonical_query(params or {})
    full = f"{url}?{q}" if q else url

    headers = f.build_headers(
        q, device_id or f.DEVICE_ID, install_id or f.INSTALL_ID,
        body=body, gorgon=gorgon,
    )
    headers["User-Agent"] = ua
    if body is not None:
        headers["content-type"] = "application/json; charset=utf-8"
    if headers_extra:
        headers.update(headers_extra)
    ck = cookie()
    if ck and not any(k.lower() == "cookie" for k in headers):
        headers["Cookie"] = ck

    cmd = ["curl", "-sS", "--http1.1", "--max-time", "40", "-X", method,
           "-w", "\n__STATUS__%{http_code}", full]
    for k, v in headers.items():
        cmd += ["-H", f"{k}: {v}"]
    payload = body.encode() if body is not None else None
    if payload is not None:
        cmd += ["--data-binary", "@-"]

    if verbose:
        print(f"→ {method} {url}")
        short = q if len(q) <= 150 else q[:150] + "…"
        print(f"  query: {short}")

    proc = subprocess.run(cmd, input=payload or b"", capture_output=True)
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.decode("utf-8", "replace"))

    out = proc.stdout.decode("utf-8", "replace")
    status = 0
    if "__STATUS__" in out:
        out, _, tail = out.rpartition("__STATUS__")
        try:
            status = int(tail.strip())
        except ValueError:
            status = 0
    out = out.rstrip("\n")
    if verbose:
        print(f"← {status}  {len(out.encode())} bytes")

    try:
        return json.loads(out)
    except json.JSONDecodeError:
        return {"_status": status, "_raw": out}


# --------------------------------------------------------------------------
# 设备/公共参数
# --------------------------------------------------------------------------
def base724(**extra) -> dict:
    p = dict(f.BASE_724)
    p.update({"iid": f.INSTALL_ID, "device_id": f.DEVICE_ID})
    p.update(extra)
    return p


# --------------------------------------------------------------------------
# 端点封装
# --------------------------------------------------------------------------
def user_info(uid: str | None = None, verbose: bool = True) -> dict:
    return request(f"{HOST}/reading/user/basic_info/get/v",
                   base724(user_id=uid or f.UID), verbose=verbose)


def bookshelf(uid: str | None = None, offset: int = 0, count: int = 30,
              verbose: bool = True) -> dict:
    return request(f"{HOST}/reading/ugc/person/bookshelf/v",
                   base724(user_id=uid or f.UID, count=str(count),
                           offset=str(offset), tab_name=""), verbose=verbose)


def catalog(book_id: str, verbose: bool = True) -> dict:
    return request(f"{HOST}/reading/bookapi/directory/all_items/v",
                   base724(book_type="0", item_data_list_md5="",
                           catalog_data_md5="", book_id=book_id), verbose=verbose)


def content(book_id: str, item_ids: list[str], verbose: bool = True) -> dict[str, str]:
    """正文：CM 握手 + mget + 逐章 AES 解密，返回 {item_id: HTML}"""
    cm = f.CM()
    body = json.dumps({"book_id": book_id, "item_ids": item_ids, "key": cm.handshake()},
                      separators=(",", ":"), ensure_ascii=False)
    p = {"aid": "3040", "app_name": "novelapp", "channel": "0",
         "device_id": f.DEVICE_ID, "device_platform": "android",
         "device_type": "UGFFI55", "iid": f.INSTALL_ID, "os_version": "0",
         "version_code": "58932", "version_name": "5.8.9.32"}
    js = request("https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/",
                 p, body=body, method="POST", verbose=verbose)
    infos = (js.get("data") or {}).get("item_infos") or {}
    return {iid: cm.decrypt(str(v.get("key", "")), str(v.get("content", "")))
            for iid, v in infos.items()}


def book_reviews(book_id: str, count: int = 20, sort: int = 1,
                 cursor: str = "", fold_type: int = 1,
                 verbose: bool = True) -> dict:
    """书评：POST /novel/commentapi/comment/list/<group_id>/v1

    注意：业务字段大多在**顶层**，business_param 只放阅读定位相关字段
    （sort/count/group_id 等若塞进 business_param，网关会报
     InvalidRequest … expected string/int 类型不符）。
    """
    business = {
        "book_id": book_id,
        "comment_sort_debug": False,
        "end_offset_time": 0,
        "fold_type": fold_type,
        "item_count": 0,
        "item_version": "",
        "max_item_count": 0,
        "need_danmaku_occlusion_face_data": False,
        "para_index": 0,
        "playlet_item_duration": 0,
        "read_item_count": 0,
        "req_type": 0,
        "start_offset_time": 0,
        "need_count": cursor == "",
    }
    body_map = {
        "business_param": business,
        "comment_source": 1,
        "comment_type": 2,
        "count": count,
        "group_id": book_id,
        "group_type": 1,
        "server_channel": 7,
        "sort": sort,
    }
    if cursor:
        body_map["cursor"] = cursor
    body = json.dumps(body_map, separators=(",", ":"), ensure_ascii=False)
    url = f"{HOST}/novel/commentapi/comment/list/{book_id}/v1/"
    return request(url, base724(), body=body, method="POST", verbose=verbose)


# --------------------------------------------------------------------------
# 工具
# --------------------------------------------------------------------------
def html_to_text(html: str) -> str:
    """正文 HTML → 纯文本（按 <p> 分段）。"""
    import re
    parts = re.findall(r"<p[^>]*>(.*?)</p>", html, flags=re.S | re.I)
    if not parts:
        parts = [html]
    out = []
    for p in parts:
        t = re.sub(r"<br\s*/?>", "\n", p, flags=re.I)
        t = re.sub(r"<[^>]+>", "", t)
        t = (t.replace("&nbsp;", " ").replace("&amp;", "&").replace("&lt;", "<")
             .replace("&gt;", ">").replace("&quot;", '"').replace("&#39;", "'"))
        t = re.sub(r"[ \t]+", " ", t).strip()
        if t:
            out.append(t)
    return "\n".join(out)


__all__ = ["request", "base724", "user_info", "bookshelf", "catalog",
           "content", "book_reviews", "html_to_text", "HOST"]
