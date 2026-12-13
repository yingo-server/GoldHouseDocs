#!/usr/bin/env python3
"""playlet_comment_add

端点: POST /novel/commentapi/comment/add/v1/
参数: comment_type, data_type, mode, offset, score, series_id, text, vid
状态: ⚠️ 模板（路径/参数已按源码填好，未逐个实测）

用法:
    python3 27_playlet_comment_add.py 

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

PATH = "/novel/commentapi/comment/add/v1/"
METHOD = "POST"
DEFAULT_ARG = ""


def main(argv):
    arg = argv[1] if len(argv) > 1 else DEFAULT_ARG
    params = c.base724()
        # 参数：comment_type, data_type, mode, offset, score, series_id, text, vid
    js = c.request((c.HOST + PATH) if PATH.startswith("/") else PATH,
                   params, method=METHOD, verbose=True)
    code = js.get("code")
    print(f"\ncode={code}  message={js.get('message')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:2000])
    return 0 if code == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
