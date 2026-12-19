#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""依次运行 scripts/endpoints/ 下所有 NNN_*.py（番茄官方端点脚本）。

用法:
    python3 scripts/endpoints/00_run_all.py                 # 全部
    python3 scripts/endpoints/00_run_all.py --only 001,010  # 指定
    python3 scripts/endpoints/00_run_all.py --from 1 --to 30
每条单独 timeout 45s（subprocess.run(timeout=45)）；打印汇总「通过 N / 失败 M」。
"""
from __future__ import annotations

import argparse
import glob
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="", help="逗号分隔编号，如 001,010")
    ap.add_argument("--from", dest="lo", type=int, default=0)
    ap.add_argument("--to", dest="hi", type=int, default=999)
    ap.add_argument("--timeout", type=int, default=45)
    a = ap.parse_args(argv[1:])

    files = sorted(f for f in glob.glob(os.path.join(HERE, "[0-9][0-9][0-9]_*.py")))
    only = {x.strip().zfill(3) for x in a.only.split(",") if x.strip()}
    picked = []
    for f in files:
        num = os.path.basename(f)[:3]
        if only and num not in only:
            continue
        if not only and not (a.lo <= int(num) <= a.hi):
            continue
        picked.append(f)

    ok = bad = 0
    failed: list[str] = []
    for f in picked:
        name = os.path.basename(f)
        try:
            p = subprocess.run([sys.executable, f], capture_output=True, timeout=a.timeout, cwd=HERE)
            rc = p.returncode
        except subprocess.TimeoutExpired:
            rc = 124
        if rc == 0:
            ok += 1
            print(f"✅ {name}")
        else:
            bad += 1
            failed.append(name)
            print(f"❌ {name}  rc={rc}")

    print(f"\n==== 通过 {ok} / 失败 {bad} ====")
    if failed:
        print("失败清单:")
        for n in failed:
            print("  -", n)
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
