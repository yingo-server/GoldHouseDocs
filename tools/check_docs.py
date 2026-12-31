#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""校验 scripts/endpoints 与 docs 的一致性（格式完备性检查，不联网）。

检查项：
  1. 每个端点脚本可解析；docstring 必备字段（状态/端点/方法/Host/Path/签名/来源）齐全
  2. docstring 的 方法/Path 与代码常量 METHOD/PATH 一致
  3. 编号唯一；scripts/endpoints/README.md 行数 = 脚本数
  4. docs/API.md 的「实测通过 N 端点」= ✅ 脚本数；附录行数 = 🟡 脚本数
  5. 所有 markdown 相对链接可解析；docs/sources/README.md 里列出的笔记文件存在
退出码：0 全部通过；1 有问题。
"""
from __future__ import annotations

import ast
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EP = os.path.join(ROOT, "scripts", "endpoints")
NEED = ("状态", "端点", "方法", "Host", "Path", "签名", "来源")


def main() -> int:
    errs: list[str] = []
    files = sorted(glob.glob(os.path.join(EP, "[0-9][0-9][0-9]_*.py")))
    nums: list[str] = []
    tested = untested = 0
    for f in files:
        base = os.path.basename(f)
        nums.append(base[:3])
        src = open(f, encoding="utf-8").read()
        try:
            tree = ast.parse(src)
        except SyntaxError as exc:
            errs.append(f"{base}: SyntaxError {exc}")
            continue
        doc = ast.get_docstring(tree) or ""
        for k in NEED:
            if not re.search(rf"^{k}:", doc, re.M):
                errs.append(f"{base}: docstring 缺字段 {k}")
        st = (re.search(r"^状态: (.*)$", doc, re.M) or [None, ""])[1].strip()
        if st.startswith("✅"):
            tested += 1
        else:
            untested += 1
        vals = {}
        for n in tree.body:
            if isinstance(n, ast.Assign) and isinstance(n.targets[0], ast.Name):
                if n.targets[0].id in ("HOST", "PATH", "METHOD"):
                    try:
                        vals[n.targets[0].id] = ast.literal_eval(n.value)
                    except Exception:  # noqa: BLE001
                        pass
        for k in ("方法", "Path"):
            m = re.search(rf"^{k}: (.*)$", doc, re.M)
            want = vals.get("METHOD" if k == "方法" else "PATH")
            if m and want and m.group(1).strip() != want:
                errs.append(f"{base}: docstring {k}={m.group(1).strip()!r} != code {want!r}")
    if len(nums) != len(set(nums)):
        dup = sorted({x for x in nums if nums.count(x) > 1})
        errs.append(f"编号重复: {dup}")

    # README 行数
    rd = open(os.path.join(EP, "README.md"), encoding="utf-8").read()
    rows = re.findall(r"^\| (\d{3}) \|", rd, re.M)
    if len(rows) != len(files):
        errs.append(f"scripts/endpoints/README.md 行数 {len(rows)} != 脚本数 {len(files)}")

    # API.md 计数
    api = open(os.path.join(ROOT, "docs", "API.md"), encoding="utf-8").read()
    m = re.search(r"实测通过 (\d+) 端点", api)
    if m and int(m.group(1)) != tested:
        errs.append(f"docs/API.md 实测通过 {m.group(1)} != ✅ 脚本数 {tested}")
    m = re.search(r"附录\. 源码确认未实测端点（(\d+) 个）", api)
    if untested and (not m or int(m.group(1)) != untested):
        errs.append(f"docs/API.md 附录数 {m.group(1) if m else 0} != 🟡 脚本数 {untested}")

    # markdown 相对链接
    for doc in (
        "README.md",
        "docs/API.md",
        "docs/ALGORITHMS.md",
        "docs/sources/README.md",
        "docs/sources/REGISTRY.md",
        "scripts/endpoints/README.md",
        "docs/FEATURES.md",
        "docs/sources/08_fanqie_go.md",
        "docs/sources/09_fanqie_desktop.md",
        "docs/sources/10_fanqie_desktop_enhanced.md",
    ):
        path = os.path.join(ROOT, doc)
        if not os.path.exists(path):
            errs.append(f"缺文件 {doc}")
            continue
        s = open(path, encoding="utf-8").read()
        base_dir = os.path.dirname(path)
        for m in re.finditer(r"\]\(([^)#]+)\)", s):
            link = m.group(1).strip()
            if link.startswith(("http", "mailto:", "minis:")):
                continue
            if not os.path.exists(os.path.normpath(os.path.join(base_dir, link))):
                errs.append(f"{doc}: 链接失效 {link}")

    # docs/sources/README.md 笔记文件存在
    sr = open(os.path.join(ROOT, "docs", "sources", "README.md"), encoding="utf-8").read()
    for name in re.findall(r"`(\d\d_[a-z0-9_]+\.md|REGISTRY\.md)`", sr):
        if not os.path.exists(os.path.join(ROOT, "docs", "sources", name)):
            errs.append(f"docs/sources/README.md 引用的笔记不存在: {name}")

    print(f"scripts={len(files)} tested={tested} untested={untested} errors={len(errs)}")
    for e in errs[:50]:
        print("  -", e)
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
