#!/usr/bin/env python3
"""用户资料（昵称/头像/阅读统计）

用法:
    python3 01_user_info.py [参数...]
    python3 01_user_info.py --help

  UID 默认取环境变量 OB_UID 或内置的示例 UID。
返回模板（真实响应字段，节选）:
  data.user_id / user_name / user_avatar / user_type
  data.read_book_time / ugc_read_book_count / recv_digg_num
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import fqclient as c
import fqsign as f


def show(obj, title="响应"):
    print(f"\n== 用户资料（昵称/头像/阅读统计） ==")
    print(json.dumps(obj, ensure_ascii=False, indent=2)[:2400])

def main():
    uid = sys.argv[1] if len(sys.argv) > 1 else f.UID
    js = c.user_info(uid)
    show(js, f"用户资料（UID={uid}）")
    d = js.get("data") or {}
    print(f"\n昵称: {d.get('user_name')}")
    print(f"头像: {d.get('user_avatar')}")
    return 0 if js.get("code") == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
