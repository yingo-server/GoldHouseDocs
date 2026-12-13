#!/usr/bin/env python3
"""热搜榜

用法:
    python3 08_hot_search.py [参数...]
    python3 08_hot_search.py --help


返回模板（真实响应字段，节选）:
  data.* 榜单单元格，含热搜词与热度
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 热搜榜 ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

def main():
    js = c.request(f"{c.HOST}/reading/bookapi/search/rank_list/v:version/",
                   c.base724(show_type="472"))
    print(f"\ncode={js.get('code')}")
    show(js.get("data"), "热搜榜")
    return 0


if __name__ == "__main__":
    sys.exit(main())
