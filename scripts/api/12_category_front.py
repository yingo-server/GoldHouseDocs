#!/usr/bin/env python3
"""分类频道（分类树）

用法: python3 12_category_front.py [category_tab]
端点: GET /reading/bookapi/new_category/front/v
状态: ✅ 已实测 code=0
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def main(argv):
    tab = argv[1] if len(argv) > 1 else "1"
    js = c.request(f"{c.HOST}/reading/bookapi/new_category/front/v",
                   c.base724(category_tab=tab))
    print(f"\ncode={js.get('code')}")
    print(json.dumps(js.get("data"), ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
