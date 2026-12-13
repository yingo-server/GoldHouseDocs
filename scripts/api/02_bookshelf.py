#!/usr/bin/env python3
"""用户书架（作者作品列表）

用法:
    python3 02_bookshelf.py [参数...]
    python3 02_bookshelf.py --help

  参数: [offset] [count]   例: python3 02_bookshelf.py 0 30
返回模板（真实响应字段，节选）:
  data.total            总数（示例账号为 39）
  data.has_more         是否还有下一页
  data.bookshelf_tab[]  {tab_name, count} 分类
  data.items[].book     {book_id, book_name, author, abstract,
                         thumb_url, word_number, last_chapter_title}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 用户书架（作者作品列表） ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

def main():
    offset = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 30
    js = c.bookshelf(offset=offset, count=count)
    d = js.get("data") or {}
    items = d.get("items") or []
    print(f"\n总数 {d.get('total')} | 本页 {len(items)} 本 | has_more={d.get('has_more')}")
    for i, it in enumerate(items, 1):
        b = it.get("book") or {}
        print(f"{i:3}. {b.get('book_id')}  {b.get('book_name')}  "
              f"{b.get('author')}  {b.get('word_number')}字")
    if len(items) > 0:
        show(items[0], "首本书完整结构")
    return 0


if __name__ == "__main__":
    sys.exit(main())
