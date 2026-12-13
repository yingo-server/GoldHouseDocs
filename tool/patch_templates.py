#!/usr/bin/env python3
"""为模板脚本补齐必需参数（这些端点本身可用，只是模板没给 id）。"""
import os
import re

API = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "scripts", "api")

BOOK = "7647823184720301118"       # 我一个校长，听学生劝怎么了？
ITEM = "7647823214860567102"        # 第 1 章 item_id
UID = "2165407966301368"
COMMENT = "7669423995826684734"

PATCH = {
    "14_chapter_summary.py": [
        ('params["book_id"] = arg', f'params["book_id"] = "{BOOK}"'),
        ('params["item_ids"] = arg', f'params["item_ids"] = "{ITEM}"'),
    ],
    "23_idea_list.py": [
        ('params["item_id"] = arg', f'params["item_id"] = "{ITEM}"'),
    ],
    "24_item_info.py": [
        ('params["item_ids"] = arg', f'params["item_ids"] = "{ITEM}"'),
    ],
    "19_forum_id.py": [
        ('params["book_id"] = arg', f'params["book_id"] = "{BOOK}"'),
        ('params["item_id"] = arg', f'params["item_id"] = "{ITEM}"'),
        ('params["author_user_id"] = arg', f'params["author_user_id"] = "{UID}"'),
    ],
    "15_comment_replies.py": [
        ('params["comment_id"] = arg', f'params["comment_id"] = "{COMMENT}"'),
        ('params["group_id"] = arg', f'params["group_id"] = "{BOOK}"'),
        ('params["book_id"] = arg', f'params["book_id"] = "{BOOK}"'),
    ],
}

for name, pairs in PATCH.items():
    path = os.path.join(API, name)
    if not os.path.exists(path):
        print("skip", name)
        continue
    src = open(path, encoding="utf-8").read()
    hits = 0
    for old, new in pairs:
        if old in src:
            src = src.replace(old, new)
            hits += 1
    # 若模板里没有该赋值行，追加到 params 之后
    if hits == 0:
        inject = "\n".join(new for _, new in pairs)
        src = src.replace("    params = c.base724()",
                          f"    params = c.base724()\n{inject}", 1)
        hits = len(pairs)
    open(path, "w", encoding="utf-8").write(src)
    print(f"patched {name} ({hits} lines)")
