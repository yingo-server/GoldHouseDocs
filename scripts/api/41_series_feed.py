#!/usr/bin/env python3
"""series_feed

端点: GET /reading/bookapi/bookmall/cell/change/v
参数: cell_id, cell_name, cell_sub_id, client_req_type, client_template, filter_ids, offset, screen_width_px, selected_items, session_id, sub_selected_items, tab_type, unlimited_selector_change_type
状态: ⚠️ 模板（路径/参数已按源码填好，未逐个实测）

用法:
    python3 41_series_feed.py 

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

PATH = "/reading/bookapi/bookmall/cell/change/v"
METHOD = "GET"
DEFAULT_ARG = ""


def main(argv):
    arg = argv[1] if len(argv) > 1 else DEFAULT_ARG
    params = c.base724()
        # 参数：cell_id, cell_name, cell_sub_id, client_req_type, client_template, filter_ids, offset, screen_width_px, selected_items, session_id, sub_selected_items, tab_type, unlimited_selector_change_type
    js = c.request((c.HOST + PATH) if PATH.startswith("/") else PATH,
                   params, method=METHOD, verbose=True)
    code = js.get("code")
    print(f"\ncode={code}  message={js.get('message')}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:2000])
    return 0 if code == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
