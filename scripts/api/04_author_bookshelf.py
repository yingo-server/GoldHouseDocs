#!/usr/bin/env python3
"""书架（作者作品列表）

用法: python3 04_author_bookshelf.py [offset] [count]
端点: GET /reading/ugc/person/bookshelf/v
参数: author_id(=UID) / count / offset / tab_name
状态: ✅ 已实测 code=0，total=39

返回模板:
    data.total / has_more / bookshelf_tab[]
    data.items[].book{book_id,book_name,author,thumb_url,word_number}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c


def main(argv):
    offset = int(argv[1]) if len(argv) > 1 else 0
    count = int(argv[2]) if len(argv) > 2 else 30
    js = c.bookshelf(offset=offset, count=count)
    d = js.get("data") or {}
    items = d.get("items") or []
    print(f"code={js.get('code')}  总数={d.get('total')}  "
          f"本页={len(items)}  has_more={d.get('has_more')}")
    for tab in (d.get("bookshelf_tab") or [])[:8]:
        print(f"  · {tab.get('tab_name')}: {tab.get('count')}")
    for i, it in enumerate(items, 1):
        b = it.get("book") or {}
        print(f"{i:3}. {b.get('book_id')}  {b.get('book_name')}  "
              f"{b.get('author')}  {b.get('word_number')}字")
    if items:
        print(json.dumps(items[0], ensure_ascii=False, indent=2)[:1200])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
