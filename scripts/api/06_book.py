#!/usr/bin/env python3
"""Web 目录（fanqienovel.com，无需签名）

用法: python3 06_book.py [book_id]
端点: GET https://fanqienovel.com/api/reader/directory/detail?bookId=…
状态: ✅ 实测可用，返回 allItemIds + chapterListWithVolume

返回模板:
    data.allItemIds[]            全部章节 item_id
    data.volumeNameList[]        卷名
    data.chapterListWithVolume[] 每卷章节 [{itemId,title,volume_name,needPay}]
"""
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
    js = c.request("https://fanqienovel.com/api/reader/directory/detail",
                   {"bookId": book_id}, verbose=True)
    d = js.get("data") or {}
    ids = d.get("allItemIds") or []
    vols = d.get("chapterListWithVolume") or []
    print(f"\n共 {len(ids)} 章 / {len(vols)} 卷")
    for vol in vols[:3]:
        name = (vol[0].get("volume_name") if vol else "") or ""
        print(f"  [{name}] {len(vol)} 章  例: {vol[0].get('title') if vol else ''}")
    return 0 if ids else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
