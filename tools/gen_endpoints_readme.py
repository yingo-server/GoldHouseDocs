#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""重建 scripts/endpoints/README.md（表头按当前脚本数与状态动态生成）。"""
from __future__ import annotations

import ast
import glob
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EP = os.path.join(ROOT, "scripts", "endpoints")

rows = []
for f in sorted(glob.glob(os.path.join(EP, "[0-9][0-9][0-9]_*.py"))):
    src = open(f, encoding="utf-8").read()
    doc = ast.get_docstring(ast.parse(src)) or ""
    try:
        v = {}
        for n in ast.parse(src).body:
            if isinstance(n, ast.Assign) and isinstance(n.targets[0], ast.Name) and n.targets[0].id in ("HOST", "PATH", "METHOD"):
                v[n.targets[0].id] = ast.literal_eval(n.value)
    except Exception:
        v = {}
    st = re.search(r"^状态: (.*)$", doc, re.M)
    status = st.group(1).strip() if st else ""
    sig = re.search(r"^签名: (.*)$", doc, re.M)
    rows.append((os.path.basename(f)[:3], os.path.basename(f), v.get("METHOD", "?"),
                 v.get("HOST", "").replace("https://", ""), v.get("PATH", "?"), status,
                 sig.group(1).strip() if sig else ""))

_tested = [r for r in rows if r[5].startswith("✅")]
_untested = [r for r in rows if not r[5].startswith("✅")]
out: list[str] = []
w = out.append
w(f"# scripts/endpoints/ —— 番茄官方端点逐脚本（{len(rows)} 个：{len(_tested)} 实测可运行 + {len(_untested)} 源码确认未实测）")
w("")
w(f"> 共 **{len(rows)} 个**端点脚本：**{len(_tested)} 个**实测可运行（2026-12-21 复跑核验）；**{len(_untested)} 个**为 2026-12-30 新增数据源（fanqie-go 等）源码确认、状态 🟡 未实测。")
w("> 口径：**连续两次调用都返回非空业务数据**才算实测通过；返回空列表/元信息/仅消息的单独标注；未通过（404 占位 / 服务端异常 / 已废弃通道）的脚本不收录。")
w("> 完整文档（域名、参数、返回、签名算法）：[docs/API.md](../../docs/API.md)。")
w("")
w("## 目录")
w("")
w("```")
w("scripts/endpoints/")
w(f"├── README.md   # 本文件：判定规则 + {len(rows)} 行总表")
w("├── 00_run_all.py  # 依次运行全部脚本，末尾汇总「通过 N / 失败 M」")
w("├── NNN_*.py    # 每个 (method, host, path) 一个脚本，编号沿用旧编号（有跳号）")
w("```")
w("")
w("依赖：`scripts/fqsign.py` / `scripts/fqalgos.py` / `scripts/fqclient.py`（签名型端点，`sys.path` 自动上溯到 `scripts/`）、")
w("系统 `curl`（签名型端点传输）、Python 3 标准库（免签名端点 `urllib`）。")
w("")
w("## 运行")
w("")
w("```bash")
w("python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py")
w("python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011")
w("python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011")
w("python3 scripts/endpoints/00_run_all.py             # 全部跑一遍")
w("python3 scripts/endpoints/00_run_all.py --only 010,057")
w("```")
w("")
w("每个脚本：`main(argv)`；路径占位符（`{book_id}` / `{item_id}` / `{id}` …）为位置参数；")
w("`--set K=V` 追加/覆盖 query（可重复）；`--body '<json>'` 覆盖默认请求体；返回码 0 = `code=0`，1 = 失败。")
w("")
w("环境变量（可选）：`OB_DEVICE_ID` / `OB_INSTALL_ID` / `OB_UID`（`fqsign` 内置默认已可用）、`OB_COOKIE`。")
w("")
w("## 两种模板")
w("")
w("| 类型 | 走什么 |")
w("|---|---|")
w("| 签名型（fq） | `fqclient.request(url, params=fqclient.base724(**extra), body=..., method=...)`：`x-argus/x-ladon/x-khronos/x-ss-req-ticket`（+有 body 时的 `x-ss-stub`），curl 传输 |")
w("| 免签名（none） | `urllib.request` 直连 + 浏览器 UA；`fanqienovel.com` 需 `Referer: https://fanqienovel.com/` |")
w("")
w(f"## 总表（{len(rows)} 条；✅ = 2026-12-21 复跑核验，🟡 = 源码确认未实测）")
w("")
w("| # | 脚本 | 方法 | Host | Path | 签名 | 实测 |")
w("|---|---|---|---|---|---|---|")
for num, fn, met, host, path, status, sig in rows:
    s = "签名" if "需要" in sig else "免签"
    w(f"| {num} | [{fn}]({fn}) | {met} | {host} | `{path}` | {s} | {status} |")
w("")
open(os.path.join(EP, "README.md"), "w", encoding="utf-8").write("\n".join(out) + "\n")
print("README rebuilt rows=", len(rows))
