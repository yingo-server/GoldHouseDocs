#!/usr/bin/env python3
"""video_detail

端点: POST /（未解析出路径，见源码）
参数: source, video_id_type, video_platform
状态: ⚠️ 模板（路径/参数已按源码填好，未逐个实测）

用法:
    python3 47_video_detail.py 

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

PATH = "/（未解析出路径，见源码）"
METHOD = "POST"
DEFAULT_ARG = ""


def main(argv):
    arg = argv[1] if len(argv) > 1 else DEFAULT_ARG
    params = c.base724()
        # 参数：source, video_id_type, video_platform
    js = c.request((c.HOST + PATH) if PATH.startswith("/") else PATH,
                   params, method=METHOD, verbose=True)
    code = js.get("code")
    print(f"\ncode={code}  message={js.get('message')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:2000])
    return 0 if code == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
