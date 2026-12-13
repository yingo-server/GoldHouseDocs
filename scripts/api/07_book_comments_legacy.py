#!/usr/bin/env python3
"""书评（legacy 通道）

用法: python3 07_book_comments_legacy.py [book_id] [count]
端点: GET /reading/ugc/novel_comment/book/v/
状态: ✅ 实测 code=0（约 110KB）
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
    count = argv[2] if len(argv) > 2 else "10"
    js = c.request(f"{c.HOST}/reading/ugc/novel_comment/book/v/",
                   c.base724(book_id=book_id, count=count, offset="0"))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
