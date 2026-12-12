#!/usr/bin/env python3
"""全端点实测探测器：对 fqapi_core 的每个注册路由跑两次调用，产出详尽记录。

用法: python3 probe_all.py <fqcli 路径> <设备池目录> <输出目录>
输出:
  <输出目录>/raw/<route>.json    原始响应（成功时）
  <输出目录>/probe.md            逐端点详述（Markdown）
  <输出目录>/result.json         结构化汇总
"""
import json
import os
import subprocess
import sys
import time

FQCLI = sys.argv[1]
POOL = sys.argv[2]
OUT = sys.argv[3]
RAW = os.path.join(OUT, "raw")
os.makedirs(RAW, exist_ok=True)
LOG = os.path.join(OUT, "probe.log")

B = "7143038691944959011"        # 十日终焉
ITEM = "7173216089122439711"     # 第1章
ITEM2 = "7173217408294453791"
SERIES = "7387309822351264830"   # 我不是戏神(短剧, book_type=1)
VID = "7387309822351264830"

# (route, 入参, 备注)
CASES = [
    ("search", {"q": "诡舍"}, "书城搜索"),
    ("search", {"q": "诡舍", "offset": "20"}, "搜索翻页"),
    ("search", {"q": "诡舍", "search_type": "fanqie"}, "老番茄搜索通道"),
    ("search_cue", {"tab_name": "store"}, "搜索联想"),
    ("hot_search", {}, "热搜榜"),
    ("category_front", {}, "分类频道"),
    ("book", {"book_id": B}, "web 通道书籍(卷目录)"),
    ("book_detail_legacy", {"book_id": B}, "书籍详情(legacy)"),
    ("directory", {"book_id": B}, "目录+书籍详情"),
    ("directory", {"book_id": B, "api_type": "novel"}, "目录(novel通道)"),
    ("novel_detail", {"book_id": B}, "详情(ugc)"),
    ("related", {"book_id": B}, "相关推荐"),
    ("forum_id", {"item_id": ITEM}, "书圈id"),
    ("item_info", {"item_id": ITEM}, "章节信息"),
    ("book_share", {"book_id": B}, "分享信息"),
    ("share_short_url", {"book_id": B}, "分享短链"),
    ("full", {"book_id": B, "item_ids": ITEM}, "正文(单章, DH+AES)"),
    ("full", {"book_id": B, "item_ids": f"{ITEM},{ITEM2}"}, "正文(两章批量)"),
    ("content", {"item_ids": ITEM, "api_type": "batch"}, "正文(老batch路由)"),
    ("content", {"item_ids": ITEM, "api_type": "full"}, "正文(老full路由)"),
    ("manga", {"item_ids": ITEM}, "漫画管线(用小说item探)"),
    ("book_reviews", {"book_id": B, "count": "2"}, "书评"),
    ("book_reviews", {"book_id": B, "count": "2", "sort": "2"}, "书评(按热度)"),
    ("idea_list", {"item_id": ITEM}, "段评/想法"),
    ("comment_replies", {"comment_id": "7669423995826684734"}, "评论回复"),
    ("chapter_summary", {"item_ids": ITEM}, "章节摘要"),
    ("book_comments_legacy", {"book_id": B}, "书评(legacy)"),
    ("playlet_comments", {"series_id": SERIES, "count": "2"}, "短剧评论"),
    ("playlet_hot_comments", {"series_id": SERIES}, "短剧热评"),
    ("playlet_danmaku", {"vid": VID, "series_id": SERIES}, "短剧弹幕"),
    ("playlet_comment_replies", {"comment_id": "0"}, "短剧回复"),
    ("playlet_comment_digg", {"comment_id": "0"}, "短剧点赞"),
    ("playlet_share", {"series_id": SERIES}, "短剧分享"),
    ("video", {"series_id": SERIES}, "短剧视频模型"),
    ("video_detail", {"series_id": SERIES}, "短剧详情"),
    ("pseries", {"series_id": SERIES}, "短剧剧集"),
    ("reader_video_match", {"item_id": ITEM}, "视频匹配"),
    ("homepage_recommend", {}, "首页推荐"),
    ("channel_tabs", {}, "频道tab"),
    ("series_feed", {}, "feed流"),
    ("series_related", {"book_id": B}, "系列相关"),
    ("author_info", {"author_id": "66292947550"}, "作者信息"),
    ("author_bookshelf", {"user_id": "66292947550"}, "作者书架"),
    ("rank_data", {}, "榜单"),
    ("tones", {"book_id": B}, "音色列表"),
    ("audio_book_detail", {"book_id": B}, "有声书详情"),
    ("audio_chapter_info", {"item_id": ITEM}, "有声章节"),
    ("audio_play", {"item_id": ITEM}, "音频播放"),
    ("audio_timepoint", {"item_id": ITEM}, "音频时间点"),
    ("audio_timeline", {"item_id": ITEM}, "音频时间轴"),
    ("wkcontent", {"item_ids": ITEM}, "语音文本(wk)"),
    ("community_topic", {"topic_type": "1"}, "社区话题"),
    ("toutiao", {"book_id": B}, "头条号"),
    ("shuqi_search", {"query": "诡舍"}, "书旗搜索"),
    ("shuqi_book", {"book_id": B}, "书旗书籍"),
    ("shuqi_toc", {"book_id": B}, "书旗目录"),
    ("shuqi_chapter", {"book_id": B, "item_id": ITEM}, "书旗章节"),
    ("book_full", {"book_id": "7276384138653862966", "out_dir": "/tmp/probe_out"}, "全书(单次调用)"),
]


def run(params, timeout=180):
    t0 = time.time()
    try:
        p = subprocess.run(
            [FQCLI, "EMPTYROUTE", json.dumps(params, ensure_ascii=False), POOL],
            capture_output=True, timeout=timeout,
        )
        return None, p.stdout.decode("utf-8", "replace"), p.stderr.decode("utf-8", "replace"), time.time() - t0
    except subprocess.TimeoutExpired:
        return "timeout", "", "", time.time() - t0


def call(route, params):
    t0 = time.time()
    try:
        p = subprocess.run(
            [FQCLI, route, json.dumps(params, ensure_ascii=False), POOL],
            capture_output=True, timeout=180,
        )
        return p.returncode, p.stdout.decode("utf-8", "replace"), p.stderr.decode("utf-8", "replace"), time.time() - t0
    except subprocess.TimeoutExpired:
        return -9, "", "TIMEOUT(180s)", time.time() - t0


def summarize(v, depth=0):
    """结构摘要：{..} / [n] / 标量类型"""
    if isinstance(v, dict):
        if depth >= 2:
            return "{...%d keys}" % len(v)
        parts = []
        for k in list(v)[:14]:
            parts.append(f"{k}: {summarize(v[k], depth + 1)}")
        more = "" if len(v) <= 14 else f", ...(+{len(v)-14})"
        return "{" + ", ".join(parts) + more + "}"
    if isinstance(v, list):
        if not v:
            return "[]"
        return f"[{len(v)}] 首元素: {summarize(v[0], depth + 1)}"
    if isinstance(v, str):
        return f"str({len(v)})" + ("" if len(v) > 40 else f"={v!r}")
    if isinstance(v, bool):
        return "bool"
    if v is None:
        return "null"
    return type(v).__name__


def truncate_json(d, lines=45):
    s = json.dumps(d, ensure_ascii=False, indent=1)
    ln = s.split("\n")
    if len(ln) <= lines:
        return s, 0
    return "\n".join(ln[:lines]), len(ln) - lines


def main():
    md = []
    results = []
    f = open(LOG, "w", encoding="utf-8")

    def log(m):
        f.write(m + "\n")
        f.flush()

    for route, params, note in CASES:
        log(f"=== {route}  {note}")
        # 1) 空参（记录参数校验报错）
        rc0, o0, e0, t0 = call(route, {})
        empty_err = ""
        try:
            j0 = json.loads(o0[o0.find("{"):])
            empty_err = f"code={j0.get('code')} message={j0.get('message')}"
        except Exception:
            empty_err = (e0.strip() or o0.strip() or "(无输出)")[:200]
        # 2) 合法入参
        rc, out, err, secs = call(route, params)
        raw_path = os.path.join(RAW, route.replace("/", "_") + ".json")
        status = "ok"
        code = msg = None
        size = len(out)
        summary = ""
        sample = ""
        extra = ""
        if rc == -9:
            status, extra = "timeout", err
        else:
            try:
                j = json.loads(out[out.find("{"):])
                code = j.get("code")
                msg = j.get("message") or (j.get("BaseResp") or {}).get("StatusMessage")
                if code in (0, "0") or (isinstance(code, int) and code == 0):
                    status = "ok"
                    with open(raw_path, "w", encoding="utf-8") as rf:
                        rf.write(out[out.find("{"):])
                    summary = summarize(j.get("data") if "data" in j else j)
                else:
                    status = "api-error"
                    summary = summarize(j)
                sample, cut = truncate_json(j)
                if cut:
                    sample += f"\n  ... (再 {cut} 行，完整见 raw/{os.path.basename(raw_path)})"
            except Exception:
                status = "fail"
                extra = (err or out).strip()[:300]
                code = msg = None

        log(f"    empty -> {empty_err} | real -> [{status}] code={code} {msg} {secs:.1f}s")
        results.append(dict(route=route, note=note, params=params, status=status,
                            code=code, message=msg, secs=round(secs, 2), size=size,
                            empty_error=empty_err, extra=extra))

        md.append(f"### `{route}` — {note}")
        md.append("")
        md.append(f"- 入参：`{json.dumps(params, ensure_ascii=False)}`")
        md.append(f"- 空参校验：`{empty_err}`")
        md.append(f"- 结果：**{status}** | code=`{code}` | message=`{msg}` | 耗时 {secs:.2f}s | 响应 {size} B")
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

    with open(os.path.join(OUT, "probe.md"), "w", encoding="utf-8") as mf:
        mf.write("\n".join(md))
    with open(os.path.join(OUT, "result.json"), "w", encoding="utf-8") as rj:
        json.dump(results, rj, ensure_ascii=False, indent=1)
    log("ALL DONE")
    f.close()
    ok = sum(1 for r in results if r["status"] == "ok")
    print(f"done: {len(results)} cases, ok={ok}")


if __name__ == "__main__":
    main()
