#!/usr/bin/env python3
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
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f

DEFAULT_BOOK = "7647823184720301118"


def main(argv):
    book_id = argv[1] if len(argv) > 1 else DEFAULT_BOOK
    n = int(argv[2]) if len(argv) > 2 else 2
    cat = (c.catalog(book_id, verbose=False).get("data") or {}).get("catalog_data") or []
    if not cat:
        print("目录为空，检查 book_id")
        return 1
    ids = [x["item_id"] for x in cat[:n]]
    print(f"\n取 {len(ids)} 章: {ids}")
    res = c.content(book_id, ids)
    ok = 0
    for iid, html in res.items():
        text = c.html_to_text(html)
        ok += 1 if text else 0
        print(f"\n--- {iid} | {len(text)} 字 ---")
        print(text[:500])
    print(f"\n解密成功 {ok}/{len(res)} 章")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
