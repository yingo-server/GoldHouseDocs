#!/usr/bin/env python3
"""书圈 ID / 章节混排数据（forum_id）

用法: python3 19_forum_id.py [book_id] [item_id] [author_user_id]
端点: GET /reading/ugc/item/mix_data/get/v
status: 需三件套（book_id + item_id + author_user_id）同时给

返回模板:
    data 混排数据（书圈帖子/互动）
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f

BOOK = "7647823184720301118"
ITEM = "7647823214860567102"


def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    item_id = argv[2] if len(argv) > 2 else ITEM
    author = argv[3] if len(argv) > 3 else f.UID
    js = c.request(f"{c.HOST}/reading/ugc/item/mix_data/get/v",
                   c.base724(book_id=book_id, item_id=item_id,
                             author_user_id=author))
    print(f"code={js.get('code')}  message={js.get('message')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
