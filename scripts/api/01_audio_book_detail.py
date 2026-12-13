#!/usr/bin/env python3
"""有声书详情

用法: python3 01_audio_book_detail.py [book_id]
端点: GET /reading/bookapi/audio/detail/
状态: ✅ 实测 code=0（约 22KB）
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
    js = c.request(f"{c.HOST}/reading/bookapi/audio/detail/",
                   c.base724(book_id=book_id))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
