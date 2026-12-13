#!/usr/bin/env python3
"""根据实测结果重写 docs/ENDPOINTS.md（含每端点状态与失败原因）。"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
API = os.path.join(ROOT, "scripts", "api")
ENDPOINTS = json.load(open("/tmp/endpoints.json", encoding="utf-8"))

# 实测通过
OK = {
    "audio_book_detail": "22KB 音频详情",
    "author_bookshelf": "39 本，分页正常",
    "author_info": "昵称/头像/阅读统计",
    "book": "web 目录 654 章（无需签名）",
    "book_comments_legacy": "110KB 书评",
    "book_detail_legacy": "25KB 书籍详情",
    "book_full": "整本 654 章 / 144 万字 / 12 秒（脚本 09）",
    "book_reviews": "总数 2285，cursor 翻页",
    "category_front": "分类树",
    "channel_tabs": "760KB 频道数据",
    "chapter_summary": "章节摘要",
    "directory": "654 章 + book_info",
    "full": "单章 2167 字（CM 解密）",
    "homepage_recommend": "737KB 推荐流",
    "hot_search": "热搜榜",
    "idea_list": "段评气泡 + 评论",
    "item_info": "章节元数据（novel.snssdk）",
    "related": "相关推荐",
    "search": "搜索结果",
    "search_cue": "联想词",
    "tones": "9KB 音色列表",
    "book_share": "分享信息（部分字段）",
}

# 失败原因（按端点）
WHY = {
    "audio_chapter_info": "101003：需该书有有声版（chapter_id/tone_id 组合）",
    "audio_play": "需有声版 + tone_id",
    "comment_replies": "103001：需与 group_id 同源的 comment_id（脚本会自动取一条书评再查）",
    "community_topic": "需真实 topic_id（先调话题列表）",
    "content": "旧 batch_full 通道已废弃（code 110），用 full/mget 替代",
    "forum_id": "需 author_user_id + book_id + item_id 三件套且该书有书圈",
    "manga": "需漫画章节 item_id（漫画书目路由缺失）",
    "novel_detail": "101003：post_id 是 UGC 帖子 id，不是 book_id",
    "playlet_comment_add": "103008：需登录态",
    "playlet_comment_digg": "101030：需登录态",
    "playlet_comment_replies": "需短剧评论 comment_id",
    "playlet_comment_reply": "103008：需登录态",
    "playlet_comments": "需 series_id（短剧内部 id）",
    "playlet_danmaku": "需 vid（剧集 id）",
    "playlet_hot_comments": "需 vid",
    "playlet_share": "100109：需 album_id 等短剧元数据",
    "pseries": "需 pseries_id",
    "rank_data": "100103：需有效 rank_id（榜单 id 从首页 cell 取）",
    "reader_video_match": "需 book_id + 视频匹配数据",
    "series_feed": "100103：需 cell_id（从首页 recommend 取）",
    "series_related": "100103：需有效 series_id",
    "share_short_url": "100103：target 需为可分享的作品页 URL",
    "toutiao": "需头条号 item_ids",
    "video": "需 video_id（短剧内部 id）",
    "video_detail": "需 series_id + video_platform",
    "wkcontent": "1301008：该书无可朗读文本",
}


def main() -> None:
    lines = ["# 全端点参考（48 条路由，2026-12-13 实测）\n"]
    lines.append("> 由 `src/endpoints/*.rs` 自动抽取；`scripts/api/NN_<route>.py` 可独立运行。")
    lines.append("> 签名（x-argus / x-ladon / x-ss-stub）与 CM 解密全部内置于 `scripts/fqsign.py`。\n")
    lines.append(f"**实测通过 {len(OK)} / 48**，其余为「需额外 id / 需登录 / 已废弃」，逐条注明原因。\n")
    lines.append("## 一、已实测通过（可放心使用）\n")
    lines.append("| # | 路由 | 方法 | 路径 | 实测结果 | 脚本 |")
    lines.append("|---|---|---|---|---|---|")
    for i, e in enumerate(ENDPOINTS, 1):
        r = e["route"]
        if r not in OK:
            continue
        path = e["paths"][0] if e["paths"] else "—"
        lines.append(f"| {i} | `{r}` | {e['method']} | `{path}` | {OK[r]} | "
                     f"`scripts/api/{i:02d}_{r}.py` |")

    lines.append("\n## 二、未通过（含具体原因）\n")
    lines.append("| # | 路由 | 方法 | 路径 | 原因 |")
    lines.append("|---|---|---|---|---|")
    for i, e in enumerate(ENDPOINTS, 1):
        r = e["route"]
        if r in OK:
            continue
        path = e["paths"][0] if e["paths"] else "—"
        lines.append(f"| {i} | `{r}` | {e['method']} | `{path}` | "
                     f"{WHY.get(r, '未逐个实测')} |")

    lines.append("""
## 三、通用约定（所有脚本共用）

`fqclient.request()` 负责三件事：

1. **query 规范化** —— Go `url.Values.Encode`（key 排序、空格→`+`、`*`→`%2A`）
2. **签名** —— `x-khronos` / `x-ss-req-ticket` / `x-ladon` / `x-argus`，
   POST 另加 `x-ss-stub = md5(body)`。**`aid` 从 query 读取**（正文 3040，其余 1967）
3. **传输走 curl** —— 正文网关校验客户端指纹，Python 原生 HTTP 栈会被拒（code 6000）

## 四、参数语义

| 参数 | 说明 |
|---|---|
| `book_id` | 书籍 ID（19 位） |
| `item_id` / `item_ids` | 章节 ID（单数 / 逗号分隔） |
| `group_id` | 评论容器 ID，书评场景 = `book_id` |
| `author_id` / `user_id` | 用户/作者 ID（本项目用同一 UID） |
| `count` / `offset` / `cursor` | 分页 |
| `tab_type` / `tab_name` | 频道 |
| `sort` | 1=时间，2=热度 |
| `show_type` | 常用 472 |
| `rank_id` / `cell_id` / `series_id` / `video_id` | 榜单 / 推荐单元 / 短剧 / 视频内部 id |

## 五、典型链路

```bash
python3 scripts/api/00_run_all.py --ok      # 22 个通过项冒烟
python3 scripts/api/04_author_bookshelf.py  # 书架 39 本
python3 scripts/api/18_directory.py         # 目录 654 章
python3 scripts/api/20_full.py              # 前 2 章正文
python3 scripts/api/09_book_full.py         # 整本下载 → out/<book>.txt
```
""")
    out = os.path.join(ROOT, "docs", "ENDPOINTS.md")
    with open(out, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("written", out, "OK:", len(OK))

    # 同步更新 run_all 的 VERIFIED
    ra = os.path.join(API, "00_run_all.py")
    src = open(ra, encoding="utf-8").read()
    names = []
    for i, e in enumerate(ENDPOINTS, 1):
        if e["route"] in OK:
            names.append(f'"{i:02d}_{e["route"]}.py"')
    block = "VERIFIED = {" + ", ".join(names) + "}"
    src = re.sub(r"VERIFIED = \{[^}]*\}", block, src, flags=re.S)
    open(ra, "w", encoding="utf-8").write(src)
    print("run_all VERIFIED updated:", len(names))


if __name__ == "__main__":
    main()
