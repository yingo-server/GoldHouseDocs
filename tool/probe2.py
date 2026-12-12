#!/usr/bin/env python3
"""第二轮：按第一轮空参报错暴露出的真实参数名重跑失败用例。"""
import json
import os
import re
import subprocess
import sys
import time

FQCLI, POOL, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
RAW = os.path.join(OUT, "raw")
os.makedirs(RAW, exist_ok=True)
B = "7143038691944959011"
ITEM = "7173216089122439711"
SERIES = "7387309822351264830"
VID = "7402061325025135641"
AUTHOR = "66292947550"

CASES = [
    ("novel_detail", {"post_id": B}, "详情(ugc, post_id 通道)"),
    ("forum_id", {"book_id": B, "item_id": ITEM}, "书圈id(book_id+item_id)"),
    ("item_info", {"item_ids": ITEM}, "章节信息(item_ids)"),
    ("share_short_url", {"target": "https://fanqienovel.com/page/" + B}, "分享短链(target)"),
    ("comment_replies", {"comment_id": "7669423995826684734", "group_id": B}, "评论回复(comment_id+group_id)"),
    ("playlet_comment_replies", {"comment_id": "7402061325025135641", "series_id": SERIES}, "短剧回复"),
    ("playlet_share", {"group_id": SERIES}, "短剧分享(group_id)"),
    ("video", {"video_id": VID}, "短剧视频模型(video_id)"),
    ("pseries", {"pseries_id": SERIES}, "短剧剧集(pseries_id)"),
    ("reader_video_match", {"book_id": B, "item_id": ITEM}, "视频匹配(book_id)"),
    ("series_related", {"series_id": SERIES}, "系列相关(series_id)"),
    ("author_bookshelf", {"author_id": AUTHOR}, "作者书架(author_id)"),
    ("rank_data", {"rank_id": "1"}, "榜单(rank_id=1)"),
    ("audio_chapter_info", {"book_id": B, "chapter_id": ITEM}, "有声章节(book_id+chapter_id)"),
    ("audio_play", {"book_id": B, "item_ids": ITEM}, "音频播放(book_id+item_ids)"),
    ("audio_timepoint", {"book_id": B, "item_id": ITEM}, "音频时间点(book_id+item_id)"),
    ("toutiao", {"item_ids": ITEM}, "头条号(item_ids)"),
    ("shuqi_search", {"key": "诡舍"}, "书旗搜索(key)"),
]


def call(route, params, timeout=120):
    t0 = time.time()
    try:
        p = subprocess.run([FQCLI, route, json.dumps(params, ensure_ascii=False), POOL],
                           capture_output=True, timeout=timeout)
        return p.returncode, p.stdout.decode("utf-8", "replace"), p.stderr.decode("utf-8", "replace"), time.time() - t0
    except subprocess.TimeoutExpired:
        return -9, "", "TIMEOUT", time.time() - t0


def summarize(v, depth=0):
    if isinstance(v, dict):
        if depth >= 2:
            return "{...%d keys}" % len(v)
        return "{" + ", ".join(f"{k}: {summarize(v[k], depth+1)}" for k in list(v)[:14]) + \
               ("" if len(v) <= 14 else f", ...(+{len(v)-14})") + "}"
    if isinstance(v, list):
        return "[]" if not v else f"[{len(v)}] 首元素: {summarize(v[0], depth+1)}"
    if isinstance(v, str):
        return f"str({len(v)})" + ("" if len(v) > 40 else f"={v!r}")
    if isinstance(v, bool):
        return "bool"
    if v is None:
        return "null"
    return type(v).__name__


def trunc(d, lines=45):
    s = json.dumps(d, ensure_ascii=False, indent=1)
    ln = s.split("\n")
    return ("\n".join(ln[:lines]), len(ln) - lines) if len(ln) > lines else (s, 0)


md, results = [], []
for route, params, note in CASES:
    rc, out, err, secs = call(route, params)
    raw_path = os.path.join(RAW, route + ".json")
    status, code, msg, summary, sample, extra = "fail", None, None, "", "", ""
    if rc == -9:
        status, extra = "timeout", err
    else:
        try:
            j = json.loads(out[out.find("{"):])
            code = j.get("code")
            msg = j.get("message") or (j.get("BaseResp") or {}).get("StatusMessage")
            status = "ok" if code in (0, "0") else "api-error"
            if status == "ok":
                open(raw_path, "w", encoding="utf-8").write(out[out.find("{"):])
            summary = summarize(j.get("data") if "data" in j else j)
            sample, cut = trunc(j)
            if cut:
                sample += f"\n  ... (再 {cut} 行，完整见 raw/{os.path.basename(raw_path)})"
        except Exception:
            extra = (err or out).strip()[:300]
    results.append(dict(route=route, note=note, params=params, status=status,
                        code=code, message=msg, secs=round(secs, 2), extra=extra))
    md.append(f"### `{route}` — {note}")
    md.append("")
    md.append(f"- 入参：`{json.dumps(params, ensure_ascii=False)}`")
    md.append(f"- 结果：**{status}** | code=`{code}` | message=`{msg}` | 耗时 {secs:.2f}s")
    if extra:
        md.append(f"- 说明：`{extra}`")
    if summary:
        md.append(f"- 结构：`{summary}`")
    if sample:
        md.append("- 响应样例：")
        md.append("")
        md.append("```json")
        md.append(sample)
        md.append("```")
    md.append("")
    print(f"{route}: {status} code={code}")

open(os.path.join(OUT, "probe2.md"), "w", encoding="utf-8").write("\n".join(md))
json.dump(results, open(os.path.join(OUT, "result2.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("pass2 done")
