#!/usr/bin/env python3
"""段评 / 章节想法（按段落聚合）

用法: python3 23_idea_list.py [item_id]
端点: POST /novel/commentapi/idea/list/<item_id>/v1
状态: ✅ 实测 code=0（返回每段评论数与气泡）

返回模板:
    data.data["0"].bubble_data[]  段落气泡 {channel, count}
    data.data["0"].comments[]     具体段评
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
    item_id = argv[1] if len(argv) > 1 else ITEM
    js = c.request(f"{c.HOST}/novel/commentapi/idea/list/{item_id}/v1/",
                   c.base724(count="5", offset="0", sort="1"), method="POST")
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
