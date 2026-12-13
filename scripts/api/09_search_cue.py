#!/usr/bin/env python3
"""搜索联想词

用法:
    python3 09_search_cue.py [参数...]
    python3 09_search_cue.py --help

  参数: [前缀] 默认 诡
返回模板（真实响应字段，节选）:
  data[] 联想词列表
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 搜索联想词 ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

def main():
    kw = sys.argv[1] if len(sys.argv) > 1 else "诡"
    js = c.request(f"{c.HOST}/reading/bookapi/search/cue/v",
                   c.base724(query=kw, cue_type="0", bookstore_tab="0"))
    print(f"\ncode={js.get('code')}")
    show(js.get("data"), "联想词")
    return 0


if __name__ == "__main__":
    sys.exit(main())
