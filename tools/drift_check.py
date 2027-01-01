#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""上游漂移检测：把标了 ✅ 的端点脚本真跑一遍，看有没有「以前能用、现在不行了」。

与 00_run_all.py 的区别：
  - 只跑 ✅ 子集（🟡 本来就没通过，失败不算回归）
  - 输出 JSON 报告 + 退出码（有回归 → 1），供 GitHub Actions 日检开 issue
  - 并发跑（默认 4 个），带单脚本超时

用法:
    python3 tools/drift_check.py                  # 全量 ✅ 子集
    python3 tools/drift_check.py --only 010,057
    python3 tools/drift_check.py --json report.json
"""
from __future__ import annotations

import argparse
import ast
import concurrent.futures as cf
import glob
import json
import os
import re
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EP = os.path.join(ROOT, "scripts", "endpoints")

# 需要前置步骤的脚本：单独跑必失败，不算上游漂移（原因写在这里，报告里列出来）
SKIP = {
    "102": "需先跑 101 get_qrcode 拿 token（扫码登录的第二步）",
}

def _status(path: str) -> str:
    try:
        doc = ast.get_docstring(ast.parse(open(path, encoding="utf-8").read())) or ""
    except SyntaxError:
        return ""
    m = re.search(r"^状态: (.*)$", doc, re.M)
    return (m.group(1) if m else "").strip()

def _run(path: str, timeout: int) -> tuple[bool, int, float, str]:
    started = time.monotonic()
    try:
        p = subprocess.run(
            [sys.executable, path],
            capture_output=True,
            timeout=timeout,
            cwd=EP,
            env={**os.environ, "PYTHONIOENCODING": "utf-8"},
        )
        out = (p.stdout or b"").decode("utf-8", "replace") + (p.stderr or b"").decode("utf-8", "replace")
        return p.returncode == 0, p.returncode, time.monotonic() - started, out[-300:]
    except subprocess.TimeoutExpired:
        return False, 124, time.monotonic() - started, f"timeout {timeout}s"

def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="", help="逗号分隔编号，如 010,057")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--timeout", type=int, default=40)
    ap.add_argument("--json", default="", help="把报告写到这个文件")
    args = ap.parse_args(argv[1:])

    only = {x.strip().zfill(3) for x in args.only.split(",") if x.strip()}
    picked = []
    for f in sorted(glob.glob(os.path.join(EP, "[0-9][0-9][0-9]_*.py"))):
        num = os.path.basename(f)[:3]
        if only:
            if num in only:
                picked.append(f)
            continue
        if num in SKIP:
            continue
        if _status(f).startswith("✅"):
            picked.append(f)

    results: list[dict] = []
    with cf.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        futs = {pool.submit(_run, f, args.timeout): f for f in picked}
        for fut in cf.as_completed(futs):
            f = futs[fut]
            ok, rc, secs, tail = fut.result()
            num = os.path.basename(f)[:3]
            results.append(
                {
                    "num": num,
                    "file": os.path.basename(f),
                    "ok": ok,
                    "rc": rc,
                    "secs": round(secs, 2),
                    "tail": tail,
                    "expected": "✅" if not only else "",
                }
            )
    results.sort(key=lambda r: r["num"])
    for num, why in sorted(SKIP.items()):
        if not only or num in only:
            print(f"  skip {num}: {why}")
    passed = sum(1 for r in results if r["ok"])
    regressions = [r for r in results if not r["ok"]]
    print(f"drift_check: {passed}/{len(results)} passed, {len(regressions)} failed")
    for r in regressions:
        print(f"  ❌ {r['file']} rc={r['rc']} ({r['secs']}s) {r['tail'].strip().splitlines()[-1][:160] if r['tail'].strip() else ''}")
    if args.json:
        with open(args.json, "w", encoding="utf-8") as fh:
            json.dump(
                {
                    "generated_at": time.strftime("%Y-%m-%d %H:%M:%S UTC", time.gmtime()),
                    "total": len(results),
                    "passed": passed,
                    "failed": len(regressions),
                    "results": results,
                },
                fh,
                ensure_ascii=False,
                indent=2,
            )
    return 1 if regressions else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv))
