#!/usr/bin/env python3
"""首页推荐

用法: python3 21_homepage_recommend.py [tab_type] [offset]
端点: GET /reading/bookapi/bookmall/tab/v
状态: ✅ 实测 code=0（约 737KB）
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
    tab_type = argv[1] if len(argv) > 1 else "1"
    offset = argv[2] if len(argv) > 2 else "0"
    js = c.request(f"{c.HOST}/reading/bookapi/bookmall/tab/v",
                   c.base724(client_template="1", tab_type=tab_type, offset=offset))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
