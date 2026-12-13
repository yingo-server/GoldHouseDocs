#!/usr/bin/env python3
"""书评 / 评论列表

用法:
    python3 05_book_reviews.py [参数...]
    python3 05_book_reviews.py --help

  参数: [book_id] [count]   默认取 5 条
返回模板（真实响应字段，节选）:
  data.common_list_info.total   评论总数
  data.common_list_info.cursor  翻页游标（原样回传即可）
  data.data_list[].comment      {comment_id, common{content,user_info}, stat, ...}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 书评 / 评论列表 ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

DEFAULT_BOOK = "7647823184720301118"


def main():
    book_id = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_BOOK
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 5
    js = c.book_reviews(book_id, count=count)
    d = js.get("data") or {}
    info = d.get("common_list_info") or {}
    lst = d.get("data_list") or []
    print(f"\n总数 {info.get('total')} | 本页 {len(lst)} 条")
    for it in lst:
        cm = it.get("comment") or {}
        common = cm.get("common") or {}
        user = (cm.get("user_info") or {}).get("user_name", "读者")
        text = (common.get("content") or {}).get("text", "")
        print(f"  [{user}] {text[:60]}")
    if lst:
        show(lst[0], "首条评论完整结构")
    return 0


if __name__ == "__main__":
    sys.exit(main())
