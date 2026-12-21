#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""对 scripts/endpoints 下的脚本逐个 fetch()，抽取真实响应结构写入 tools/schemas.json。"""
from __future__ import annotations

import glob
import importlib.util
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
EP = os.path.join(ROOT, "scripts", "endpoints")
sys.path.insert(0, os.path.join(ROOT, "scripts"))

SCHEMA_KEYS_MAX = 40


def schema(v, depth=0):
    if depth > 2:
        return type(v).__name__
    if isinstance(v, dict):
        return {k: schema(vv, depth + 1) for k, v in list(v.items())[:SCHEMA_KEYS_MAX]}
    if isinstance(v, list):
        if not v:
            return []
        return [schema(v[0], depth + 1)]
    if isinstance(v, str):
        return "str"
    if isinstance(v, bool):
        return "bool"
    if isinstance(v, (int, float)):
        return "num"
    return type(v).__name__


def summary(js):
    """把响应压缩为可读的字段结构图（只看 data 部分）。"""
    out = {}
    if "_status" in js:
        out["_status"] = js["_status"]
    code = js.get("code")
    if code is not None:
        out["code"] = code
    d = js.get("data")
    if d is None and "data" in js:
        out["data"] = None
    def walk(obj, depth=0):
        if depth > 3:
            return "..."
        if isinstance(obj, dict):
            r = {}
            for k, v in list(obj.items())[:60]:
                if isinstance(v, list):
                    r[k] = [walk(v[0], depth + 1)] if v else []
                elif isinstance(v, dict):
                    r[k] = walk(v, depth + 1)
                else:
                    r[k] = type(v).__name__
            return r
        return type(obj).__name__

    if isinstance(d, dict):
        out["data"] = walk(d)
    elif isinstance(d, list):
        out["data"] = [walk(d[0])] if d else []
    return out


def main():
    res = {}
    files = sorted(glob.glob(os.path.join(EP, "[0-9][0-9][0-9]_*.py")))
    for f in files:
        num = os.path.basename(f)[:3]
        spec = importlib.util.spec_from_file_location("ep_" + num, f)
        mod = importlib.util.module_from_spec(spec)
        try:
            spec.loader.exec_module(mod)
            kw = {}
            if "verbose" in mod.fetch.__code__.co_varnames[: mod.fetch.__code__.co_argcount]:
                kw["verbose"] = False
            js = mod.fetch(**kw) if not kw else mod.fetch(None, None, False)
        except Exception as e:  # noqa: BLE001
            res[num] = {"_error": f"{type(e).__name__}: {e}"}
            print(num, "ERR", e)
            continue
        if not isinstance(js, dict):
            res[num] = {"_raw_type": type(js).__name__}
            continue
        res[num] = summary(js)
        print(num, "ok", "code=" + str(js.get("code")))
    json.dump(res, open(os.path.join(TOOLS, "schemas.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("schemas:", len(res))


if __name__ == "__main__":
    main()
