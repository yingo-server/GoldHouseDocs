#!/usr/bin/env python3
"""章节信息（走 novel.snssdk.com 主机）

用法: python3 24_item_info.py [item_ids]
端点: GET https://novel.snssdk.com/api/novel/book/directory/detail/v/
状态: ✅ 实测 code=0（返回书籍+章节元数据）

注意: 该端点只在 novel.snssdk.com 上有效，api5-normal 会 404。
"""
import json
import os
import sys

sys.path.insert(0, os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".."))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f

BOOK = "7647823184720301118"
ITEM = "7647823214860567102"


def main(argv):
    ids = argv[1] if len(argv) > 1 else ITEM
    js = c.request("https://novel.snssdk.com/api/novel/book/directory/detail/v/",
                   c.base724(item_ids=ids))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
