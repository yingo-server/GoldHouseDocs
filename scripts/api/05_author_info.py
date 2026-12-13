#!/usr/bin/env python3
"""用户资料（昵称 / 头像 / 阅读统计）

用法: python3 05_author_info.py [UID]
端点: GET /reading/user/basic_info/get/v
参数: author_id（= 番茄 UID）
状态: ✅ 已实测 code=0

返回模板:
    data.user_id / user_name / user_avatar / user_type
    data.read_book_time / ugc_read_book_count / recv_digg_num
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def main(argv):
    uid = argv[1] if len(argv) > 1 else f.UID
    js = c.user_info(uid)
    d = js.get("data") or {}
    print(f"code={js.get('code')}  昵称={d.get('user_name')}  "
          f"阅读={d.get('read_book_time')}分钟")
    print(f"头像: {str(d.get('user_avatar'))[:110]}")
    print(json.dumps(js, ensure_ascii=False, indent=2)[:1200])
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
