#!/usr/bin/env python3
"""书评 / 评论列表

用法: python3 10_book_reviews.py [book_id] [count] [cursor]
端点: POST /novel/commentapi/comment/list/<group_id>/v1/
参数（顶层）: count / sort / group_id / group_type / comment_source /
              comment_type / server_channel / cursor
      business_param: book_id / fold_type / item_count / para_index /
                      req_type / need_count / 各类偏移
状态: ✅ 已实测 code=0，total=2285

返回模板:
    data.common_list_info{total, cursor, has_more}
    data.data_list[].comment{comment_id, common{content,user_info}, stat}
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
    count = int(argv[2]) if len(argv) > 2 else 5
    cursor = argv[3] if len(argv) > 3 else ""
    js = c.book_reviews(book_id, count=count, cursor=cursor)
    d = js.get("data") or {}
    info = d.get("common_list_info") or {}
    lst = d.get("data_list") or []
    print(f"\ncode={js.get('code')}  总数={info.get('total')}  "
          f"本页={len(lst)}  has_more={info.get('has_more')}")
    print(f"下一页 cursor: {info.get('cursor')}")
    for it in lst:
        cm = it.get("comment") or {}
        common = cm.get("common") or {}
        user = (cm.get("user_info") or {}).get("user_name", "读者")
        text = (common.get("content") or {}).get("text", "")
        print(f"  [{user}] {text[:70]}")
    if lst:
        print("\n首条完整结构（节选）:")
        print(json.dumps(lst[0], ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
