#!/usr/bin/env python3
"""一键跑全部端点（冒烟测试）

用法:
    python3 00_run_all.py [参数...]
    python3 00_run_all.py --help

  依次调用 9 个端点并汇总 code/耗时。
返回模板（真实响应字段，节选）:
  不需要参数，退出码 0 表示全部 code==0
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 一键跑全部端点（冒烟测试） ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

CASES = [
    ("用户资料", lambda: c.user_info()),
    ("书架", lambda: c.bookshelf()),
    ("目录", lambda: c.catalog("7647823184720301118")),
    ("评论", lambda: c.book_reviews("7647823184720301118", count=2)),
    ("搜索", lambda: c.request(f"{c.HOST}/reading/bookapi/search/tab/v",
                               c.base724(query="诡舍", offset="0", tab_name="store",
                                         show_type="472", category_tab="1"))),
    ("分类", lambda: c.request(f"{c.HOST}/reading/bookapi/new_category/front/v",
                               c.base724(category_tab="1"))),
    ("热搜", lambda: c.request(f"{c.HOST}/reading/bookapi/search/rank_list/v:version/",
                               c.base724(show_type="472"))),
    ("联想", lambda: c.request(f"{c.HOST}/reading/bookapi/search/cue/v",
                               c.base724(query="诡", cue_type="0", bookstore_tab="0"))),
]


def main():
    fails = 0
    for name, fn in CASES:
        try:
            js = fn()
            code = js.get("code")
            ok = code == 0
            print(f"{'OK ' if ok else 'ERR'} {name:6} code={code}")
            fails += 0 if ok else 1
        except Exception as e:
            print(f"ERR {name:6} 异常: {e}")
            fails += 1
    print(f"\n失败 {fails} 项")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
