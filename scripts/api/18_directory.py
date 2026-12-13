#!/usr/bin/env python3
"""目录 + 书籍详情（book_info）

用法: python3 18_directory.py [book_id]
端点: GET /reading/bookapi/directory/all_items/v
参数: book_id, book_type=0, item_data_list_md5="", catalog_data_md5=""
状态: ✅ 已实测 code=0，654 章

返回模板:
    data.book_info{book_name,author,abstract,thumb_url,word_number,category,status}
    data.catalog_data[]{item_id, catalog_title}
    data.item_data_list[]{item_id,title,chapter_word_number}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f

DEFAULT_BOOK = "7647823184720301118"


def main(argv):
    book_id = argv[1] if len(argv) > 1 else DEFAULT_BOOK
    js = c.catalog(book_id)
    d = js.get("data") or {}
    info = d.get("book_info") or {}
    cat = d.get("catalog_data") or []
    print(f"\ncode={js.get('code')}  《{info.get('book_name')}》 "
          f"{info.get('author')} {info.get('word_number')}字 | {len(cat)} 章")
    print(f"分类: {info.get('category')} | 最新: {info.get('last_chapter_title')}")
    print(f"封面: {str(info.get('thumb_url'))[:110]}")
    for x in cat[:15]:
        print(f"  {x.get('catalog_title')}  ({x.get('item_id')})")
    print("\nbook_info（前 14 个字段）:")
    print(json.dumps({k: info[k] for k in list(info)[:14]}, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
