# 全端点参考（48 条路由，2026-12-13 实测）


> 📂 **每端点一个 md 的超级文档**：见 [endpoints/README.md](endpoints/README.md)
> （2026-12-20 更新：只收录番茄官方端点，来源 = 上传的 API 逆向文档 29 篇 + GodBook/fanqie-pure-reader 52 篇，共 81 篇）。


> 由 `src/endpoints/*.rs` 自动抽取；`scripts/api/NN_<route>.py` 可独立运行。
> 签名（x-argus / x-ladon / x-ss-stub）与 CM 解密全部内置于 `scripts/fqsign.py`。

**实测通过 22 / 48**，其余为「需额外 id / 需登录 / 已废弃」，逐条注明原因。

## 一、已实测通过（可放心使用）

| # | 路由 | 方法 | 路径 | 实测结果 | 脚本 |
|---|---|---|---|---|---|
| 1 | `audio_book_detail` | GET | `/reading/bookapi/audio/detail/` | 22KB 音频详情 | `scripts/api/01_audio_book_detail.py` |
| 4 | `author_bookshelf` | GET | `/reading/ugc/person/bookshelf/v` | 39 本，分页正常 | `scripts/api/04_author_bookshelf.py` |
| 5 | `author_info` | GET | `/reading/user/basic_info/get/v` | 昵称/头像/阅读统计 | `scripts/api/05_author_info.py` |
| 6 | `book` | GET | `https://fanqienovel.com/api/reader/directory/detail?` | web 目录 654 章（无需签名） | `scripts/api/06_book.py` |
| 7 | `book_comments_legacy` | GET | `/reading/ugc/novel_comment/book/v/` | 110KB 书评 | `scripts/api/07_book_comments_legacy.py` |
| 8 | `book_detail_legacy` | GET | `/reading/bookapi/detail/v` | 25KB 书籍详情 | `scripts/api/08_book_detail_legacy.py` |
| 9 | `book_full` | GET | `—` | 整本 654 章 / 144 万字 / 12 秒（脚本 09） | `scripts/api/09_book_full.py` |
| 10 | `book_reviews` | POST | `/novel/commentapi/comment/list/` | 总数 2285，cursor 翻页 | `scripts/api/10_book_reviews.py` |
| 11 | `book_share` | GET | `/reading/bookapi/excerpt/list/v?limit=0&book_id=` | 分享信息（部分字段） | `scripts/api/11_book_share.py` |
| 12 | `category_front` | GET | `—` | 分类树 | `scripts/api/12_category_front.py` |
| 13 | `channel_tabs` | GET | `/reading/bookapi/bookmall/tab/v` | 760KB 频道数据 | `scripts/api/13_channel_tabs.py` |
| 14 | `chapter_summary` | GET | `/reading/reader/item_summary/mget/v` | 章节摘要 | `scripts/api/14_chapter_summary.py` |
| 18 | `directory` | GET | `/api/novel/book/directory/list/v1/` | 654 章 + book_info | `scripts/api/18_directory.py` |
| 20 | `full` | GET | `—` | 单章 2167 字（CM 解密） | `scripts/api/20_full.py` |
| 21 | `homepage_recommend` | GET | `/reading/bookapi/bookmall/tab/v` | 737KB 推荐流 | `scripts/api/21_homepage_recommend.py` |
| 22 | `hot_search` | GET | `—` | 热搜榜 | `scripts/api/22_hot_search.py` |
| 23 | `idea_list` | POST | `/novel/commentapi/idea/list/` | 段评气泡 + 评论 | `scripts/api/23_idea_list.py` |
| 24 | `item_info` | GET | `/api/novel/book/directory/detail/v/` | 章节元数据（novel.snssdk） | `scripts/api/24_item_info.py` |
| 38 | `related` | GET | `/reading/reader/book/recommend_data_plan/v` | 相关推荐 | `scripts/api/38_related.py` |
| 39 | `search` | GET | `—` | 搜索结果 | `scripts/api/39_search.py` |
| 40 | `search_cue` | GET | `—` | 联想词 | `scripts/api/40_search_cue.py` |
| 44 | `tones` | GET | `/reading/bookapi/audio/toneinfo/` | 9KB 音色列表 | `scripts/api/44_tones.py` |

## 二、未通过（含具体原因）

| # | 路由 | 方法 | 路径 | 原因 |
|---|---|---|---|---|
| 2 | `audio_chapter_info` | GET | `/reading/reader/audio/playinfo/` | 101003：需该书有有声版（chapter_id/tone_id 组合） |
| 3 | `audio_play` | GET | `/novelfm/playerapi/video_model/mget/v1` | 需有声版 + tone_id |
| 15 | `comment_replies` | GET | `/novel/commentapi/reply/list/` | 103001：需与 group_id 同源的 comment_id（脚本会自动取一条书评再查） |
| 16 | `community_topic` | GET | `—` | 需真实 topic_id（先调话题列表） |
| 17 | `content` | GET | `—` | 旧 batch_full 通道已废弃（code 110），用 full/mget 替代 |
| 19 | `forum_id` | GET | `/reading/ugc/item/mix_data/get/v` | 需 author_user_id + book_id + item_id 三件套且该书有书圈 |
| 25 | `manga` | GET | `—` | 需漫画章节 item_id（漫画书目路由缺失） |
| 26 | `novel_detail` | GET | `/reading/ugc/postdata/detail/v` | 101003：post_id 是 UGC 帖子 id，不是 book_id |
| 27 | `playlet_comment_add` | POST | `/novel/commentapi/comment/add/v1/` | 103008：需登录态 |
| 28 | `playlet_comment_digg` | POST | `/reading/ugc/novel_comment/digg/v` | 101030：需登录态 |
| 29 | `playlet_comment_replies` | POST | `/novel/commentapi/reply/list/` | 需短剧评论 comment_id |
| 30 | `playlet_comment_reply` | POST | `/novel/commentapi/reply/add/v1/` | 103008：需登录态 |
| 31 | `playlet_comments` | POST | `/novel/commentapi/comment/list/` | 需 series_id（短剧内部 id） |
| 32 | `playlet_danmaku` | POST | `/novel/commentapi/comment/list/` | 需 vid（剧集 id） |
| 33 | `playlet_hot_comments` | POST | `/novel/commentapi/comment/list/` | 需 vid |
| 34 | `playlet_share` | GET | `/reading/user/share/info/v` | 100109：需 album_id 等短剧元数据 |
| 35 | `pseries` | GET | `—` | 需 pseries_id |
| 36 | `rank_data` | GET | `/reading/bookapi/bookmall/cell/change/v1/` | 100103：需有效 rank_id（榜单 id 从首页 cell 取） |
| 37 | `reader_video_match` | GET | `—` | 需 book_id + 视频匹配数据 |
| 41 | `series_feed` | GET | `/reading/bookapi/bookmall/cell/change/v` | 100103：需 cell_id（从首页 recommend 取） |
| 42 | `series_related` | GET | `/reading/bookapi/plan/v` | 100103：需有效 series_id |
| 43 | `share_short_url` | GET | `/reading/user/share/short_url/` | 100103：target 需为可分享的作品页 URL |
| 45 | `toutiao` | GET | `—` | 需头条号 item_ids |
| 46 | `video` | GET | `—` | 需 video_id（短剧内部 id） |
| 47 | `video_detail` | POST | `—` | 需 series_id + video_platform |
| 48 | `wkcontent` | GET | `—` | 1301008：该书无可朗读文本 |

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
