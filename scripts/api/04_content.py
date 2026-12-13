#!/usr/bin/env python3
"""正文（CM 握手 + AES 解密，输出纯文本）

用法:
    python3 04_content.py [参数...]
    python3 04_content.py --help

  参数: [book_id] [章数]   默认取该书前 2 章
返回模板（真实响应字段，节选）:
  data.item_infos[item_id].content   base64 密文（需 CM 解密）
  data.item_infos[item_id].key       服务端 DH 公钥（base64）
  data.item_infos[item_id].crypt_status  1=已加密
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 正文（CM 握手 + AES 解密，输出纯文本） ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

DEFAULT_BOOK = "7647823184720301118"


def main():
    book_id = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_BOOK
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 2

    cat = (c.catalog(book_id, verbose=False).get("data") or {}).get("catalog_data") or []
    if not cat:
        print("目录为空，检查 book_id")
        return 1
    ids = [x["item_id"] for x in cat[:n]]
    print(f"取前 {len(ids)} 章: {ids}")

    res = c.content(book_id, ids)
    for iid, html in res.items():
        text = c.html_to_text(html)
        print(f"\n--- {iid} | {len(text)} 字 ---")
        print(text[:400])
    return 0


if __name__ == "__main__":
    sys.exit(main())
