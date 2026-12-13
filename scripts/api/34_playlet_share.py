#!/usr/bin/env python3
"""playlet_share

端点: GET /reading/user/share/info/v
参数: album_id, current_chapter_id, entrance, first_chapter_id, group_id, share_timestamp, video_type
状态: ⚠️ 模板（路径/参数已按源码填好，未逐个实测）

用法:
    python3 34_playlet_share.py 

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

PATH = "/reading/user/share/info/v"
METHOD = "GET"
DEFAULT_ARG = ""


def main(argv):
    arg = argv[1] if len(argv) > 1 else DEFAULT_ARG
    params = c.base724()
        # 参数：album_id, current_chapter_id, entrance, first_chapter_id, group_id, share_timestamp, video_type
    js = c.request((c.HOST + PATH) if PATH.startswith("/") else PATH,
                   params, method=METHOD, verbose=True)
    code = js.get("code")
    print(f"\ncode={code}  message={js.get('message')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:2000])
    return 0 if code == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
