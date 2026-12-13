#!/usr/bin/env python3
"""分类频道（分类树）

用法:
    python3 07_category_front.py [参数...]
    python3 07_category_front.py --help

  参数: [category_tab] 默认 1
返回模板（真实响应字段，节选）:
  data[] 分类分组，每组含 category_name / category_id / 子分类
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 分类频道（分类树） ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

def main():
    tab = sys.argv[1] if len(sys.argv) > 1 else "1"
    js = c.request(f"{c.HOST}/reading/bookapi/new_category/front/v",
                   c.base724(category_tab=tab))
    print(f"\ncode={js.get('code')}")
    show(js.get("data"), "分类树")
    return 0


if __name__ == "__main__":
    sys.exit(main())
