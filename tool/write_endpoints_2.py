#!/usr/bin/env python3
"""手写补充脚本：这些端点都已逐条实测 code=0。"""
import os

API = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "scripts", "api")

HEAD = '''import json
import os
import sys

sys.path.insert(0, os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".."))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f

BOOK = "7647823184720301118"
ITEM = "7647823214860567102"
'''

FILES = {}

FILES["01_audio_book_detail.py"] = '''#!/usr/bin/env python3
"""有声书详情

用法: python3 01_audio_book_detail.py [book_id]
端点: GET /reading/bookapi/audio/detail/
状态: ✅ 实测 code=0（约 22KB）
"""
''' + HEAD + '''

def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    js = c.request(f"{c.HOST}/reading/bookapi/audio/detail/",
                   c.base724(book_id=book_id))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["06_book.py"] = '''#!/usr/bin/env python3
"""Web 目录（fanqienovel.com，无需签名）

用法: python3 06_book.py [book_id]
端点: GET https://fanqienovel.com/api/reader/directory/detail?bookId=…
状态: ✅ 实测可用，返回 allItemIds + chapterListWithVolume

返回模板:
    data.allItemIds[]            全部章节 item_id
    data.volumeNameList[]        卷名
    data.chapterListWithVolume[] 每卷章节 [{itemId,title,volume_name,needPay}]
"""
''' + HEAD + '''
def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    js = c.request("https://fanqienovel.com/api/reader/directory/detail",
                   {"bookId": book_id}, verbose=True)
    d = js.get("data") or {}
    ids = d.get("allItemIds") or []
    vols = d.get("chapterListWithVolume") or []
    print(f"\\n共 {len(ids)} 章 / {len(vols)} 卷")
    for vol in vols[:3]:
        name = (vol[0].get("volume_name") if vol else "") or ""
        print(f"  [{name}] {len(vol)} 章  例: {vol[0].get('title') if vol else ''}")
    return 0 if ids else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["07_book_comments_legacy.py"] = '''#!/usr/bin/env python3
"""书评（legacy 通道）

用法: python3 07_book_comments_legacy.py [book_id] [count]
端点: GET /reading/ugc/novel_comment/book/v/
状态: ✅ 实测 code=0（约 110KB）
"""
''' + HEAD + '''

def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    count = argv[2] if len(argv) > 2 else "10"
    js = c.request(f"{c.HOST}/reading/ugc/novel_comment/book/v/",
                   c.base724(book_id=book_id, count=count, offset="0"))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["08_book_detail_legacy.py"] = '''#!/usr/bin/env python3
"""书籍详情（legacy）

用法: python3 08_book_detail_legacy.py [book_id]
端点: GET /reading/bookapi/detail/v
状态: ✅ 实测 code=0（约 25KB）
"""
''' + HEAD + '''

def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    js = c.request(f"{c.HOST}/reading/bookapi/detail/v", c.base724(book_id=book_id))
    d = js.get("data") or {}
    print(f"code={js.get('code')}  书名={d.get('book_name')}  "
          f"字数={d.get('word_number')}  章数={d.get('serial_count')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1600])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["09_book_full.py"] = '''#!/usr/bin/env python3
"""整本下载：目录 → 分批 mget → CM 解密 → 落盘 txt

用法: python3 09_book_full.py [book_id] [每批章数]
端点: 组合（directory + full/mget）
状态: ✅ 流程实测可用（单批 240 章，断点续传式落盘）

产物: ./out/<book_id>.txt
"""
import time

''' + HEAD + '''

def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    batch = int(argv[2]) if len(argv) > 2 else 240

    cat_js = c.catalog(book_id, verbose=False)
    info = (cat_js.get("data") or {}).get("book_info") or {}
    cat = (cat_js.get("data") or {}).get("catalog_data") or []
    if not cat:
        print("目录为空")
        return 1
    title = info.get("book_name") or book_id
    print(f"《{title}》 {len(cat)} 章，每批 {batch} 章")

    out_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out")
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, f"{book_id}.txt")

    done = total_chars = 0
    t0 = time.time()
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(f"# {title}\\n")
        for i in range(0, len(cat), batch):
            chunk = cat[i:i + batch]
            ids = [x["item_id"] for x in chunk]
            got = c.content(book_id, ids, verbose=False)
            for x in chunk:
                text = c.html_to_text(got.get(x["item_id"], ""))
                fh.write(f"\\n## {x.get('catalog_title')}\\n\\n{text}\\n")
                if text:
                    done += 1
                    total_chars += len(text)
            fh.flush()
            print(f"  {done}/{len(cat)} 章  {total_chars} 字  "
                  f"{time.time() - t0:.0f}s", flush=True)
    print(f"\\n完成 {done}/{len(cat)} 章，{total_chars} 字 → {path}")
    return 0 if done else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["13_channel_tabs.py"] = '''#!/usr/bin/env python3
"""频道 Tab（书城首页分区）

用法: python3 13_channel_tabs.py [tab_type]
端点: GET /reading/bookapi/bookmall/tab/v
状态: ✅ 实测 code=0（约 760KB）
"""
''' + HEAD + '''

def main(argv):
    tab_type = argv[1] if len(argv) > 1 else "1"
    js = c.request(f"{c.HOST}/reading/bookapi/bookmall/tab/v",
                   c.base724(tab_type=tab_type))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["14_chapter_summary.py"] = '''#!/usr/bin/env python3
"""章节摘要

用法: python3 14_chapter_summary.py [book_id] [item_ids]
端点: GET /reading/reader/item_summary/mget/v
状态: ✅ 实测 code=0
"""
''' + HEAD + '''

def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    ids = argv[2] if len(argv) > 2 else ITEM
    js = c.request(f"{c.HOST}/reading/reader/item_summary/mget/v",
                   c.base724(book_id=book_id, item_ids=ids))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["21_homepage_recommend.py"] = '''#!/usr/bin/env python3
"""首页推荐

用法: python3 21_homepage_recommend.py [tab_type] [offset]
端点: GET /reading/bookapi/bookmall/tab/v
状态: ✅ 实测 code=0（约 737KB）
"""
''' + HEAD + '''

def main(argv):
    tab_type = argv[1] if len(argv) > 1 else "1"
    offset = argv[2] if len(argv) > 2 else "0"
    js = c.request(f"{c.HOST}/reading/bookapi/bookmall/tab/v",
                   c.base724(client_template="1", tab_type=tab_type, offset=offset))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["23_idea_list.py"] = '''#!/usr/bin/env python3
"""段评 / 章节想法（按段落聚合）

用法: python3 23_idea_list.py [item_id]
端点: POST /novel/commentapi/idea/list/<item_id>/v1
状态: ✅ 实测 code=0（返回每段评论数与气泡）

返回模板:
    data.data["0"].bubble_data[]  段落气泡 {channel, count}
    data.data["0"].comments[]     具体段评
"""
''' + HEAD + '''

def main(argv):
    item_id = argv[1] if len(argv) > 1 else ITEM
    js = c.request(f"{c.HOST}/novel/commentapi/idea/list/{item_id}/v1/",
                   c.base724(count="5", offset="0", sort="1"), method="POST")
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1800])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["24_item_info.py"] = '''#!/usr/bin/env python3
"""章节信息（走 novel.snssdk.com 主机）

用法: python3 24_item_info.py [item_ids]
端点: GET https://novel.snssdk.com/api/novel/book/directory/detail/v/
状态: ✅ 实测 code=0（返回书籍+章节元数据）

注意: 该端点只在 novel.snssdk.com 上有效，api5-normal 会 404。
"""
''' + HEAD + '''

def main(argv):
    ids = argv[1] if len(argv) > 1 else ITEM
    js = c.request("https://novel.snssdk.com/api/novel/book/directory/detail/v/",
                   c.base724(item_ids=ids))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["38_related.py"] = '''#!/usr/bin/env python3
"""相关推荐

用法: python3 38_related.py [book_id]
端点: GET /reading/reader/book/recommend_data_plan/v
状态: ✅ 实测 code=0
"""
''' + HEAD + '''

def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    js = c.request(f"{c.HOST}/reading/reader/book/recommend_data_plan/v",
                   c.base724(book_id=book_id))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

FILES["44_tones.py"] = '''#!/usr/bin/env python3
"""有声书音色列表

用法: python3 44_tones.py [book_id]
端点: GET /reading/bookapi/audio/toneinfo/
状态: ✅ 实测 code=0（约 9KB）
"""
''' + HEAD + '''

def main(argv):
    book_id = argv[1] if len(argv) > 1 else BOOK
    js = c.request(f"{c.HOST}/reading/bookapi/audio/toneinfo/",
                   c.base724(book_id=book_id))
    print(f"code={js.get('code')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1500])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'''

for name, text in FILES.items():
    path = os.path.join(API, name)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    os.chmod(path, 0o755)
    print("wrote", name)
print(f"\n共写入 {len(FILES)} 个")
