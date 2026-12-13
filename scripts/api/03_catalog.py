#!/usr/bin/env python3
"""目录 + 书籍详情（book_info）

用法:
    python3 03_catalog.py [参数...]
    python3 03_catalog.py --help

  参数: [book_id]   默认使用示例书《我一个校长，听学生劝怎么了？》
返回模板（真实响应字段，节选）:
  data.book_info       书籍元数据（abstract/author/book_name/
                       thumb_url/word_number/category/last_chapter_title/status）
  data.catalog_data[]  {catalog_id, catalog_title, item_id}
  data.item_data_list[] {item_id, title, chapter_word_number, content_md5}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 目录 + 书籍详情（book_info） ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

DEFAULT_BOOK = "7647823184720301118"      # 我一个校长，听学生劝怎么了？


def main():
    book_id = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_BOOK
    js = c.catalog(book_id)
    d = js.get("data") or {}
    info = d.get("book_info") or {}
    cat = d.get("catalog_data") or []
    print(f"\n《{info.get('book_name')}》 {info.get('author')} "
          f"{info.get('word_number')}字 | {len(cat)} 章")
    print(f"封面: {str(info.get('thumb_url'))[:100]}")
    for x in cat[:10]:
        print(f"  {x.get('catalog_title')}  ({x.get('item_id')})")
    show({k: info[k] for k in list(info)[:12]}, "book_info 前 12 个字段")
    return 0


if __name__ == "__main__":
    sys.exit(main())
