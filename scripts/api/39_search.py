#!/usr/bin/env python3
"""书籍搜索

用法: python3 39_search.py [关键词] [offset]
端点: GET /reading/bookapi/search/tab/v
参数: query / offset / tab_name=store / show_type=472 / category_tab=1
状态: ✅ 已实测 code=0

返回模板:
    书籍条目散落在 data[].book_list[].book 等位置
    {book_id, book_name, author, abstract, thumb_url, word_number}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def main(argv):
    kw = argv[1] if len(argv) > 1 else "诡舍"
    offset = argv[2] if len(argv) > 2 else "0"
    js = c.request(f"{c.HOST}/reading/bookapi/search/tab/v",
                   c.base724(query=kw, offset=offset, tab_name="store",
                             show_type="472", category_tab="1"))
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
    seen, out = set(), []
    for b in books:
        bid = str(b["book_id"])
        if bid not in seen:
            seen.add(bid)
            out.append(b)
    print(f"\ncode={js.get('code')}  解析出 {len(out)} 本书")
    for b in out[:20]:
        print(f"  {b['book_id']}  {b['book_name']}  "
              f"{b.get('author', '')}  {b.get('word_number', '')}字")
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
