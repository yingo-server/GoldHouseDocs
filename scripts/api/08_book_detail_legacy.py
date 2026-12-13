#!/usr/bin/env python3
"""书籍详情（legacy）

用法: python3 08_book_detail_legacy.py [book_id]
端点: GET /reading/bookapi/detail/v
状态: ✅ 实测 code=0（约 25KB）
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
    js = c.request(f"{c.HOST}/reading/bookapi/detail/v", c.base724(book_id=book_id))
    d = js.get("data") or {}
    print(f"code={js.get('code')}  书名={d.get('book_name')}  "
          f"字数={d.get('word_number')}  章数={d.get('serial_count')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1600])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
