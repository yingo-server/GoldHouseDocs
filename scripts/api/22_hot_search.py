#!/usr/bin/env python3
"""热搜榜

用法: python3 22_hot_search.py
端点: GET /reading/bookapi/search/rank_list/v:version/
状态: ✅ 已实测 code=0
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def main(argv):
    js = c.request(f"{c.HOST}/reading/bookapi/search/rank_list/v:version/",
                   c.base724(show_type="472"))
    print(f"\ncode={js.get('code')}")
    print(json.dumps(js.get("data"), ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
