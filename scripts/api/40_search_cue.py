#!/usr/bin/env python3
"""搜索联想词

用法: python3 40_search_cue.py [前缀]
端点: GET /reading/bookapi/search/cue/v
状态: ✅ 已实测 code=0
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def main(argv):
    kw = argv[1] if len(argv) > 1 else "诡"
    js = c.request(f"{c.HOST}/reading/bookapi/search/cue/v",
                   c.base724(query=kw, cue_type="0", bookstore_tab="0"))
    print(f"\ncode={js.get('code')}")
    print(json.dumps(js.get("data"), ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
