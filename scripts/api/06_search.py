#!/usr/bin/env python3
"""书籍搜索

用法:
    python3 06_search.py [参数...]
    python3 06_search.py --help

  参数: [关键词] [offset]   例: python3 06_search.py 诡舍 0
返回模板（真实响应字段，节选）:
  data[] 为搜索页 cell 列表，书籍条目在
  data[].book_list[].book / data[].cell_data[].book
  {book_id, book_name, author, abstract, thumb_url, word_number}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 书籍搜索 ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

def main():
    kw = sys.argv[1] if len(sys.argv) > 1 else "诡舍"
    offset = sys.argv[2] if len(sys.argv) > 2 else "0"
    js = c.request(f"{c.HOST}/reading/bookapi/search/tab/v",
                   c.base724(query=kw, offset=offset, tab_name="store",
                             show_type="472", category_tab="1"))
    print(f"\ncode={js.get('code')}  响应 {len(str(js))} 字节")
    books = []
    def walk(node):
        if isinstance(node, list):
            for x in node:
                walk(x)
        elif isinstance(node, dict):
            if node.get("book_id") and node.get("book_name"):
                books.append(node)
            for v in node.values():
                walk(v)
    walk(js)
    seen = set()
    for b in books:
        bid = str(b["book_id"])
        if bid in seen:
            continue
        seen.add(bid)
        print(f"  {bid}  {b['book_name']}  {b.get('author', '')}  {b.get('word_number', '')}字")
    print(f"\n共解析出 {len(seen)} 本书")
    return 0


if __name__ == "__main__":
    sys.exit(main())
