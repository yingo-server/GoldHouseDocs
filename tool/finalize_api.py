#!/usr/bin/env python3
"""为 9 个已实测通过的端点写入完整实现脚本，并生成 00_run_all.py 冒烟测试。"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
API = os.path.join(ROOT, "scripts", "api")

COMMON = '''import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f
'''

S = {}

S["18_directory.py"] = '''#!/usr/bin/env python3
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
''' + COMMON + '''
DEFAULT_BOOK = "7647823184720301118"


def main(argv):
    book_id = argv[1] if len(argv) > 1 else DEFAULT_BOOK
    js = c.catalog(book_id)
    d = js.get("data") or {}
    info = d.get("book_info") or {}
    cat = d.get("catalog_data") or []
    print(f"\\ncode={js.get('code')}  《{info.get('book_name')}》 "
          f"{info.get('author')} {info.get('word_number')}字 | {len(cat)} 章")
    print(f"分类: {info.get('category')} | 最新: {info.get('last_chapter_title')}")
    print(f"封面: {str(info.get('thumb_url'))[:110]}")
    for x in cat[:15]:
        print(f"  {x.get('catalog_title')}  ({x.get('item_id')})")
    print("\\nbook_info（前 14 个字段）:")
    print(json.dumps({k: info[k] for k in list(info)[:14]}, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

S["20_full.py"] = '''#!/usr/bin/env python3
"""正文（CM 3072-bit DH 握手 + AES 解密，输出纯文本）

用法: python3 20_full.py [book_id] [章数]
端点: POST https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/
参数: book_id, item_ids[], key(CM handshake)；query 用 aid=3040
状态: ✅ 已实测 code=0，单章 2167 字

返回模板:
    data.item_infos[item_id].content   base64 密文
    data.item_infos[item_id].key       服务端 DH 公钥
    data.item_infos[item_id].crypt_status 1=已加密
"""
''' + COMMON + '''
DEFAULT_BOOK = "7647823184720301118"


def main(argv):
    book_id = argv[1] if len(argv) > 1 else DEFAULT_BOOK
    n = int(argv[2]) if len(argv) > 2 else 2
    cat = (c.catalog(book_id, verbose=False).get("data") or {}).get("catalog_data") or []
    if not cat:
        print("目录为空，检查 book_id")
        return 1
    ids = [x["item_id"] for x in cat[:n]]
    print(f"\\n取 {len(ids)} 章: {ids}")
    res = c.content(book_id, ids)
    ok = 0
    for iid, html in res.items():
        text = c.html_to_text(html)
        ok += 1 if text else 0
        print(f"\\n--- {iid} | {len(text)} 字 ---")
        print(text[:500])
    print(f"\\n解密成功 {ok}/{len(res)} 章")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

S["10_book_reviews.py"] = '''#!/usr/bin/env python3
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
''' + COMMON + '''
DEFAULT_BOOK = "7647823184720301118"


def main(argv):
    book_id = argv[1] if len(argv) > 1 else DEFAULT_BOOK
    count = int(argv[2]) if len(argv) > 2 else 5
    cursor = argv[3] if len(argv) > 3 else ""
    js = c.book_reviews(book_id, count=count, cursor=cursor)
    d = js.get("data") or {}
    info = d.get("common_list_info") or {}
    lst = d.get("data_list") or []
    print(f"\\ncode={js.get('code')}  总数={info.get('total')}  "
          f"本页={len(lst)}  has_more={info.get('has_more')}")
    print(f"下一页 cursor: {info.get('cursor')}")
    for it in lst:
        cm = it.get("comment") or {}
        common = cm.get("common") or {}
        user = (cm.get("user_info") or {}).get("user_name", "读者")
        text = (common.get("content") or {}).get("text", "")
        print(f"  [{user}] {text[:70]}")
    if lst:
        print("\\n首条完整结构（节选）:")
        print(json.dumps(lst[0], ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

S["39_search.py"] = '''#!/usr/bin/env python3
"""书籍搜索

用法: python3 39_search.py [关键词] [offset]
端点: GET /reading/bookapi/search/tab/v
参数: query / offset / tab_name=store / show_type=472 / category_tab=1
状态: ✅ 已实测 code=0

返回模板:
    书籍条目散落在 data[].book_list[].book 等位置
    {book_id, book_name, author, abstract, thumb_url, word_number}
"""
''' + COMMON + '''

def main(argv):
    kw = argv[1] if len(argv) > 1 else "诡舍"
    offset = argv[2] if len(argv) > 2 else "0"
    js = c.request(f"{c.HOST}/reading/bookapi/search/tab/v",
                   c.base724(query=kw, offset=offset, tab_name="store",
                             show_type="472", category_tab="1"))
    books = []

    def walk(node):
        if isinstance(node, list):
            for x in node:
                walk(x)
        elif isinstance(node, dict):
            if node.get("book_id") and node.get("book_name"):
                books.append(node)
            for v in node.values():
                walk(v)

    walk(js)
    seen, out = set(), []
    for b in books:
        bid = str(b["book_id"])
        if bid not in seen:
            seen.add(bid)
            out.append(b)
    print(f"\\ncode={js.get('code')}  解析出 {len(out)} 本书")
    for b in out[:20]:
        print(f"  {b['book_id']}  {b['book_name']}  "
              f"{b.get('author', '')}  {b.get('word_number', '')}字")
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

S["12_category_front.py"] = '''#!/usr/bin/env python3
"""分类频道（分类树）

用法: python3 12_category_front.py [category_tab]
端点: GET /reading/bookapi/new_category/front/v
状态: ✅ 已实测 code=0
"""
''' + COMMON + '''

def main(argv):
    tab = argv[1] if len(argv) > 1 else "1"
    js = c.request(f"{c.HOST}/reading/bookapi/new_category/front/v",
                   c.base724(category_tab=tab))
    print(f"\\ncode={js.get('code')}")
    print(json.dumps(js.get("data"), ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

S["22_hot_search.py"] = '''#!/usr/bin/env python3
"""热搜榜

用法: python3 22_hot_search.py
端点: GET /reading/bookapi/search/rank_list/v:version/
状态: ✅ 已实测 code=0
"""
''' + COMMON + '''

def main(argv):
    js = c.request(f"{c.HOST}/reading/bookapi/search/rank_list/v:version/",
                   c.base724(show_type="472"))
    print(f"\\ncode={js.get('code')}")
    print(json.dumps(js.get("data"), ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

S["40_search_cue.py"] = '''#!/usr/bin/env python3
"""搜索联想词

用法: python3 40_search_cue.py [前缀]
端点: GET /reading/bookapi/search/cue/v
状态: ✅ 已实测 code=0
"""
''' + COMMON + '''

def main(argv):
    kw = argv[1] if len(argv) > 1 else "诡"
    js = c.request(f"{c.HOST}/reading/bookapi/search/cue/v",
                   c.base724(query=kw, cue_type="0", bookstore_tab="0"))
    print(f"\\ncode={js.get('code')}")
    print(json.dumps(js.get("data"), ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

RUN_ALL = '''#!/usr/bin/env python3
"""冒烟测试：依次运行全部端点脚本，汇总 code=0 / 非 0 / 异常。

用法:
    python3 00_run_all.py          # 跑全部 48 个
    python3 00_run_all.py --ok     # 只跑已实测通过的
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
VERIFIED = {"18_directory.py", "20_full.py", "10_book_reviews.py", "39_search.py",
            "12_category_front.py", "22_hot_search.py", "40_search_cue.py",
            "04_author_bookshelf.py", "05_author_info.py"}


def main(argv):
    only_ok = "--ok" in argv
    files = sorted(f for f in os.listdir(HERE) if f.endswith(".py") and re.match(r"\\d\\d_", f))
    if only_ok:
        files = [f for f in files if f in VERIFIED]

    ok = err = exc = 0
    for f in files:
        proc = subprocess.run([sys.executable, os.path.join(HERE, f)],
                              capture_output=True, text=True, timeout=180)
        out = proc.stdout + proc.stderr
        m = re.search(r"code=(\\d+)", out)
        if proc.returncode != 0 and not m:
            exc += 1
            print(f"EXC  {f:32} {out.strip().splitlines()[-1][:70] if out.strip() else ''}")
        elif m and m.group(1) == "0":
            ok += 1
            print(f"OK   {f}")
        else:
            err += 1
            print(f"ERR  {f:32} code={m.group(1) if m else '?'}")
    print(f"\\n合计 {len(files)}：OK {ok} / ERR {err} / EXC {exc}")
    return 0 if err == 0 and exc == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

for name, content in {**S, "00_run_all.py": RUN_ALL}.items():
    path = os.path.join(API, name)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(content)
    os.chmod(path, 0o755)
    print("wrote", name)
