#!/usr/bin/env python3
"""book_share

端点: GET /reading/bookapi/excerpt/list/v?limit=0&book_id=
参数: book_id, mode
状态: ⚠️ 模板（路径/参数已按源码填好，未逐个实测）

用法:
    python3 11_book_share.py 

返回模板:
  见 docs/ENDPOINTS.md
"""
import json
import os

UID = "2165407966301368"
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f

PATH = "/reading/bookapi/excerpt/list/v?limit=0&book_id="
METHOD = "GET"
DEFAULT_ARG = ""


def main(argv):
    arg = argv[1] if len(argv) > 1 else DEFAULT_ARG
    params = c.base724()
        # 参数：book_id, mode
    js = c.request((c.HOST + PATH) if PATH.startswith("/") else PATH,
                   params, method=METHOD, verbose=True)
    code = js.get("code")
    print(f"\ncode={code}  message={js.get('message')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:2000])
    return 0 if code == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
