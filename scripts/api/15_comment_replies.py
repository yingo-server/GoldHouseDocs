#!/usr/bin/env python3
"""评论回复列表

用法: python3 15_comment_replies.py [comment_id] [book_id]
端点: GET /novel/commentapi/reply/list/<comment_id>/v1
参数: comment_id（必填）, group_id / book_id（评论所属书）
状态: 需真实 comment_id（可用 10_book_reviews.py 输出的 comment_id）

返回模板:
    data.data_list[].comment{comment_id, common{content}, ...}
    data.common_list_info{cursor, has_more, total}
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c

BOOK = "7647823184720301118"


def main(argv):
    # 未给 comment_id 时先取一条最新书评
    if len(argv) > 1:
        comment_id = argv[1]
    else:
        reviews = c.book_reviews(BOOK, count=1, verbose=False)
        lst = ((reviews.get("data") or {}).get("data_list")) or []
        if not lst:
            print("取不到可用 comment_id，请手动传入")
            return 1
        comment_id = str(((lst[0].get("comment") or {}).get("comment_id")))
        print(f"自动选用 comment_id={comment_id}")

    book_id = argv[2] if len(argv) > 2 else BOOK
    js = c.request(f"{c.HOST}/novel/commentapi/reply/list/{comment_id}/v1/",
                   c.base724(book_id=book_id, group_id=book_id,
                             count="10", offset="0"))
    print(f"code={js.get('code')}  message={js.get('message')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
