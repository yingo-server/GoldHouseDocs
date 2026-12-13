#!/usr/bin/env python3
"""逐个试探剩余端点，确定哪些用现有 ID 就能拿到 code=0。"""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "scripts"))

import fqclient as c

BOOK = "7647823184720301118"
ITEM = "7647823214860567102"
UID = "2165407966301368"
TAB = "472"

CASES = [
    ("book_detail_legacy", "GET", "/reading/bookapi/detail/v",
     {"book_id": BOOK}),
    ("book_comments_legacy", "GET", "/reading/ugc/novel_comment/book/v/",
     {"book_id": BOOK, "count": "10", "offset": "0"}),
    ("book_share", "GET", "/reading/user/share/info/v",
     {"book_id": BOOK, "share_type": "0", "tone_id": "0"}),
    ("forum_id", "GET", "/reading/ugc/item/mix_data/get/v",
     {"book_id": BOOK, "item_id": ITEM, "author_user_id": UID}),
    ("item_info", "GET", "/api/novel/book/directory/detail/v/",
     {"item_ids": ITEM}),
    ("chapter_summary", "GET", "/reading/reader/item_summary/mget/v",
     {"book_id": BOOK, "item_ids": ITEM}),
    ("idea_list", "POST", "/novel/commentapi/idea/list/",
     {"item_id": ITEM}),
    ("tones", "GET", "/reading/bookapi/audio/toneinfo/",
     {"book_id": BOOK}),
    ("audio_book_detail", "GET", "/reading/bookapi/audio/detail/",
     {"book_id": BOOK}),
    ("related", "GET", "/reading/reader/book/recommend_data_plan/v",
     {"book_id": BOOK}),
    ("channel_tabs", "GET", "/reading/bookapi/bookmall/tab/v",
     {"tab_type": "1"}),
    ("homepage_recommend", "GET", "/reading/bookapi/bookmall/tab/v",
     {"client_template": "1", "offset": "0", "tab_type": "1"}),
    ("rank_data", "GET", "/reading/bookapi/bookmall/cell/change/v1/",
     {"rank_id": "1", "genre_tab": "1", "offset": "0"}),
]


def main():
    for name, method, path, params in CASES:
        try:
            js = c.request(c.HOST + path, c.base724(**params),
                           method=method, verbose=False)
            code = js.get("code")
            msg = str(js.get("message"))[:40]
            n = len(json.dumps(js, ensure_ascii=False))
            print(f"{name:24} code={str(code):6} {n:8}B  {msg}", flush=True)
        except Exception as e:
            print(f"{name:24} EXC {e}", flush=True)


if __name__ == "__main__":
    main()
