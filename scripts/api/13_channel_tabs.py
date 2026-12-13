#!/usr/bin/env python3
"""频道 Tab（书城首页分区）

用法: python3 13_channel_tabs.py [tab_type]
端点: GET /reading/bookapi/bookmall/tab/v
状态: ✅ 实测 code=0（约 760KB）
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
    js = c.request(f"{c.HOST}/reading/bookapi/bookmall/tab/v",
                   c.base724(tab_type=tab_type))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
