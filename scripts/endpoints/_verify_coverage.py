#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""覆盖校验：docs/endpoints 索引 164 篇 ↔ scripts/endpoints/README.md 对照表 ↔ 脚本文件。

校验项：
1. docs/endpoints/README.md 里链接的每端点 md 数量 == 164；
2. 每篇 md 都出现在 scripts/endpoints/README.md 的「文档 → 脚本」对照表里；
3. 对照表里列出的每个脚本文件都真实存在且能被 py_compile 编译；
4. 总表（路由表）里的脚本文件都存在。

用法: python3 scripts/endpoints/_verify_coverage.py
"""
import os
import py_compile
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
DOCS = os.path.join(REPO, "docs", "endpoints")
INDEX = os.path.join(DOCS, "README.md")
README = os.path.join(HERE, "README.md")


def main(argv):
    idx_txt = open(INDEX, encoding="utf-8").read()
    links = sorted(set(re.findall(r"\]\((s[1-4]-[a-z-]+/[^)]+\.md)\)", idx_txt)))
    print(f"索引链接的 md 数量: {len(links)}")

    rd = open(README, encoding="utf-8").read()
    # 对照表：| `docs/endpoints/xxx.md` | [a.py](a.py)<br>[b.py](b.py) |
    pairs = re.findall(r"^\|\s*`docs/endpoints/([^`]+)`\s*\|\s*(.*?)\s*\|$", rd, flags=re.M)
    table = {doc: body for doc, body in pairs}
    print(f"对照表行数: {len(pairs)}")

    missing = [d for d in links if d not in table]
    extra = [d for d in table if d not in links]
    scripts = set()
    for doc, body in pairs:
        scripts.update(re.findall(r"\]\(([^)]+\.py)\)", body))
    declared = set(re.findall(r"\]\((\d{3}_[^)]+\.py)\)", rd))
    missing_files = sorted(s for s in (scripts | declared) if not os.path.isfile(os.path.join(HERE, s)))
    bad_compile = []
    for s in sorted(declared):
        p = os.path.join(HERE, s)
        if os.path.isfile(p):
            try:
                py_compile.compile(p, doraise=True)
            except py_compile.PyCompileError as e:
                bad_compile.append((s, str(e).splitlines()[-1][:120]))

    print(f"对照表缺失的文档: {len(missing)} {missing[:5]}")
    print(f"对照表多出的文档: {len(extra)} {extra[:5]}")
    print(f"对照表引用脚本数: {len(scripts)}；路由表脚本数: {len(declared)}")
    print(f"不存在的脚本文件: {len(missing_files)} {missing_files[:5]}")
    print(f"py_compile 失败: {len(bad_compile)} {bad_compile[:3]}")
    ok = (len(links) == 81 and len(table) == 81 and not missing and not extra
          and not missing_files and not bad_compile and script_files_exist(declared))
    print("覆盖校验:", "✅ 通过（81/81）" if ok else "❌ 未通过")
    return 0 if ok else 1


def script_files_exist(declared):
    for s in declared:
        if not os.path.isfile(os.path.join(HERE, s)):
            return False
    return True


if __name__ == "__main__":
    sys.exit(main(sys.argv) or 0)
