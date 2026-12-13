#!/usr/bin/env python3
"""冒烟测试：依次运行端点脚本，逐条流式打印进度。

用法:
    python3 00_run_all.py                 # 全部（排除自身）
    python3 00_run_all.py --ok            # 只跑已实测通过的 9 个
    python3 00_run_all.py --from 1 --to 12
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SELF = os.path.basename(__file__)

VERIFIED = {"01_audio_book_detail.py", "04_author_bookshelf.py", "05_author_info.py", "06_book.py", "07_book_comments_legacy.py", "08_book_detail_legacy.py", "09_book_full.py", "10_book_reviews.py", "11_book_share.py", "12_category_front.py", "13_channel_tabs.py", "14_chapter_summary.py", "18_directory.py", "20_full.py", "21_homepage_recommend.py", "22_hot_search.py", "23_idea_list.py", "24_item_info.py", "38_related.py", "39_search.py", "40_search_cue.py", "44_tones.py"}


def main(argv):
    only_ok = "--ok" in argv
    lo = int(argv[argv.index("--from") + 1]) if "--from" in argv else 1
    hi = int(argv[argv.index("--to") + 1]) if "--to" in argv else 99

    files = sorted(f for f in os.listdir(HERE)
                   if f.endswith(".py") and re.match(r"\d\d_", f) and f != SELF)
    files = [f for f in files if lo <= int(f[:2]) <= hi]
    if only_ok:
        files = [f for f in files if f in VERIFIED]

    total = len(files)
    ok = err = exc = 0
    for idx, f in enumerate(files, 1):
        try:
            proc = subprocess.run([sys.executable, os.path.join(HERE, f)],
                                  capture_output=True, text=True, timeout=120)
            out = proc.stdout + proc.stderr
            m = re.search(r"code=([A-Za-z0-9_]+)", out)
            if m and m.group(1) == "0":
                ok += 1
                status = "OK "
            elif proc.returncode == 0 and not m:
                ok += 1
                status = "OK "
            elif m:
                err += 1
                status = f"ERR code={m.group(1)}"
            else:
                exc += 1
                tail = out.strip().splitlines()[-1][:70] if out.strip() else ""
                status = f"EXC {tail}"
        except subprocess.TimeoutExpired:
            exc += 1
            status = "EXC timeout(120s)"
        print(f"[{idx}/{total}] {status:v<28} {f}", flush=True)

    print(f"\n合计 {total}：OK {ok} / ERR {err} / EXC {exc}", flush=True)
    return 0 if err == 0 and exc == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
