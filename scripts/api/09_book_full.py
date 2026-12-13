#!/usr/bin/env python3
"""整本下载：目录 → 分批 mget → CM 解密 → 落盘 txt

用法: python3 09_book_full.py [book_id] [每批章数]
端点: 组合（directory + full/mget）
状态: ✅ 流程实测可用（单批 240 章，断点续传式落盘）

产物: ./out/<book_id>.txt
"""
import time

import json
import os
import sys

sys.path.insert(0, os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".."))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f

BOOK = "7647823184720301118"
ITEM = "7647823214860567102"


def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    batch = int(argv[2]) if len(argv) > 2 else 240

    cat_js = c.catalog(book_id, verbose=False)
    info = (cat_js.get("data") or {}).get("book_info") or {}
    cat = (cat_js.get("data") or {}).get("catalog_data") or []
    if not cat:
        print("目录为空")
        return 1
    title = info.get("book_name") or book_id
    print(f"《{title}》 {len(cat)} 章，每批 {batch} 章")

    out_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out")
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, f"{book_id}.txt")

    done = total_chars = 0
    t0 = time.time()
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(f"# {title}\n")
        for i in range(0, len(cat), batch):
            chunk = cat[i:i + batch]
            ids = [x["item_id"] for x in chunk]
            got = c.content(book_id, ids, verbose=False)
            for x in chunk:
                text = c.html_to_text(got.get(x["item_id"], ""))
                fh.write(f"\n## {x.get('catalog_title')}\n\n{text}\n")
                if text:
                    done += 1
                    total_chars += len(text)
            fh.flush()
            print(f"  {done}/{len(cat)} 章  {total_chars} 字  "
                  f"{time.time() - t0:.0f}s", flush=True)
    print(f"\n完成 {done}/{len(cat)} 章，{total_chars} 字 → {path}")
    return 0 if done else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
