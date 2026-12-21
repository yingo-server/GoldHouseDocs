# 数据源 4：ch6vip/novel-sound（原 ch6vip/fqapp，什锦铺）

- 来源仓库：`ch6vip/fqapp` → 301 重定向 → `ch6vip/novel-sound`（2026-12-19 仍有 push，活着）
- 本地：/tmp/ns（blob:none 浅克隆，未完全 checkout）
- 规模：234 MB、2213 文件（Flutter UI + Rust 核心）
- 重要事实：**Rust 核心（签名/解密/设备池/上游端点表 rust/src/endpoints/*）在私仓**，
  公开仓只分发 `prebuilt/core/` 成品（libfqapi_core.so）。公开仓可得的是：
  Dart 侧 `/api/v1/*` 桥接路由表 + 数据模型注释里记录的上游端点/字段。

## 一、公开仓里的两层 API

A. **Rust 核心的 loopback HTTP 适配器**（`127.0.0.1:18921`，`/api/v1/*` + `/src/*`）——
   客户端（`lib/services/api_client.dart`）与外部（Legado 书源、本机工具）都调这个；
   Rust 核心再去打番茄上游。
B. **旧版 Web 桥接**（`/api/search?source=番茄&...`、`/api/detail`、`/api/directory`、`/api/content` 等，
   部分已弃用："The old `/api/directory` Web bridge is gone"）。

## 二、/api/v1/* 路由（DEVELOPMENT.md 表格 + api_client.dart 路径，原文照抄）

| 方法 | 路径 | 参数/说明 |
|---|---|---|
| GET | `/api/v1/recommend/homepage` | `tab_type`、`offset`、`session_id`；首页分类推荐及游标分页 |
| GET | `/api/v1/recommend/ugc-stories` | `offset`、`session_id`；首页短篇专栏 |
| GET | `/api/v1/novels/{postId}` | 短篇可读状态、关联书籍与章节、截断信息 |
| GET | `/api/v1/search` | `query`、`tab_type`（综合 1、小说 3、听书 2、漫画 8、短剧/漫剧 11）、`offset`、`count=10` |
| GET | `/api/v1/books/{id}/detail` | 作品详情（名称/封面/类型/分类/完结/字数/在读/评分/标签/作者等级/榜单） |
| GET | `/api/v1/books/{id}/directory` | 目录（旧 `/api/directory` 桥已移除） |
| GET | `/api/v1/series/{id}` | 短剧/漫剧系列详情（含 `data.video_data.celebrities` 演员表） |
| GET | `/api/v1/books/{id}/comments` | 书评列表 + 页级计数（`comment_cnt`、`score_cnt`、`context`） |
| GET | `/api/v1/books/{id}/related` | 关联作品（`book_data` 原著小说 / `video_data` 改编短剧） |
| GET | `/api/v1/books/{id}/tones` | 智能朗读音色（小写键 `id/title/description/badge/is_multi_tone`）+ 真人讲书 `audio_tones` |
| GET | `/api/v1/chapters/{id}/reviews` | 章评/段评：按段号索引的数量与评论 ID（`comment_source=3` 取段评） |
| GET | `/api/v1/chapters/{id}/paragraphs/{n}/reviews` | 同上并带 `para_index` |
| GET | `/api/v1/books/{id}/reviews` | 评论列表：`book_id`、`group_id`、`insert_comment_ids`（按 ID 回填正文） |
| GET | `/api/v1/chapters/{id}/timeline` | 边听边读字幕（`data.speech_text`，格式 `[起始毫秒,0]<...>文本`）；必须显式传 `genre` 与 `tone_id`（默认 4/99 恒返 1301008） |
| GET | `/api/v1/audio/play` | `book_id`、`item_ids`、`tone_id=0` 听书播放模型和时长 |
| GET | `/api/v1/chapters/{id}/novel` | 小说图文正文（`data.content` 已解密 HTML，要求 `data.content_decrypted=true`） |
| GET | `/api/v1/chapters/{id}` | 正文（`tone_id`），漫画 `/api/v1/manga/{id}`，短剧/漫剧 `/api/v1/videos/{id}` |
| GET | `/api/v1/books/{id}/chapters/summary` | 章节摘要 |
| GET | `/api/v1/search/suggest` | `q` |
| GET | `/api/v1/search/hot` | 热搜 |
| GET | `/api/v1/search/cue` | 搜索引导词 |
| GET | `/api/v1/category` | `category_tab` |
| GET | `/api/v1/authors/{authorId}` | 作者主页 |
| GET | `/api/v1/rank/{rankId}` | 榜单 |
| GET | `/api/v1/comments/{commentId}/replies` | 楼中楼 |
| GET | `/api/v1/comments/config` / `/api/v1/comments/config/set` | 评论配置读/写 |
| GET | `/api/v1/series/{seriesId}/comments` | 短剧评论列表 |
| GET | `/api/v1/series/{seriesId}/hot-comments` | 短剧热评 |
| GET | `/api/v1/series/{seriesId}/related` | 短剧关联 |
| GET | `/api/v1/series/batch` | `series_ids`（逗号分隔）→ 上游 `POST /novel/player/multi_video_detail/v1/` 转发 |
| GET | `/api/v1/videos/{vid}/danmaku` | 弹幕 |
| GET | `/api/v1/books/{id}/strategy` | 阅读器策略（上游 `GET /reading/reader/strategy/v`，字段 `data.book_end_strategy.enable_recommend`） |
| GET | `/api/v1/recommend/read-progress` | 阅读进度 |
| GET | `/api/v1/books/batch` | `ids`（逗号分隔）批量详情 |
| GET | `/api/v1/chapters/infos` | `ids`（逗号分隔）章节信息 |
| GET | `/api/v1/audio/books/{bookId}` | 听书书信息 |
| GET | `/api/v1/account/fanqie/library` | 番茄书架（需 WebView 登录 cookie） |
| GET | `/api/v1/shuqi/...`（search/book/toc/chapter，另有 key 参数） | 书旗源（另一数据源，非番茄） |
| GET | `/health` | 健康检查（返回设备池数量） |

响应信封：`code=200`（Web 桥接）或 `code=0`（上游兼容）都算成功。

## 三、公开代码/注释里出现的**番茄上游端点**（照抄，源文件:行号）

| 上游端点 | 出处 | 备注/字段 |
|---|---|---|
| `GET /reading/ugc/novel_comment/book/v/`（v2） | lib/models/book_comment.dart:1-2 | `data.comment[]` 项：`text`（不是 content）、`score`(0-10)、`digg_count`、`reply_count`、`read_duration`(秒)、`create_timestamp`、`user_info{user_name,user_id,user_avatar,is_author}`、`image_url`、`date_suffix_text`、`comment_expand_status`、`permission_executed_by`、`has_author_digg` / `user_action.author_digg_time`；页级：`comment_cnt`、`context` |
| `POST /novel/commentapi/comment/list/:group_id/v1/` | lib/models/playlet_comment.dart:3-8 | 短剧评论/热评/弹幕同一个上游；`group_id` 剧集 id 或弹幕 vid；响应 `data_list[i].comment.common.content.text` + `common_list_info`；`comment_source/comment_type/group_type[/server_channel]` 四元组（api_client.dart:1194,1227）；包 `UgcRelativeType`(book=1,comment=4,reply=9,seriesVideo=30)、`UgcSortEnum`(smartHot=1,timeAsc=2,timeDesc=3)；`mixData.dataType` 4=Comment 9=Reply |
| `GET /reading/reader/strategy/v` | lib/models/reader_strategy.dart:1-3 | `data.book_end_strategy.enable_recommend` |
| `GET /reading/reader/audio/playinfo` | lib/models/chapter_media.dart:63 | 官方 playinfo |
| `POST /novel/player/multi_video_detail/v1/` | lib/services/api_client.dart:1554 | 短剧批量详情，响应 `data.<series_id>.video_data` |
| `GET /reading/bookapi/bookmall/tab` | lib/services/api_client.dart:1754-1756 | 短剧 feed 两段之一 |
| `GET /reading/bookapi/bookmall/cell/change` | 同上 | 返回 cell 数据（`tab_index` 决定回哪个 tab 的 `cell_data`，api_client.dart:2050） |
| （书籍详情/目录/正文）| DEVELOPMENT.md | 通过 Rust 核心打上游 `/reading/bookapi/detail`、`/reading/bookapi/directory/all_items/v`、`/reading/reader/full/v`（与上传文档一致处）|
| 其它 | api_client.dart:1754-1767 等 | `tab` 的 session 不能带到 `cell/change`（会被上游拒，客户端表现 SERVICE_ERROR）；数字型 `cell_id` 在 JSON 是 double 会被精度截断；部分参数需与 HAR 对齐（core 补齐后直达上游） |

## 四、设备/签名相关（公开仓里能看到的）

- `signedRequestHosts: ['api5-normal-sinfonlineb.fqnovel.com']`（test/plugin_novel_chain_test.dart:58）——上游主机正是这一台。
- 核心文档：**签名（Argus551）、设备池管理、请求上游、解密**都在 Rust 核心（libfqapi_core.so，私仓），
  对应 README/DEVELOPMENT.md：`/api/v1/*` response 归一化。
- 插件（WASM）规则：`permissions.signedRequestHosts` 允许第三方插件借核心代签（核心注入签名头与设备参数，
  不暴露签名算法/密钥/设备标识），有独立限频令牌桶。
- 图片 CDN/解密：`/src/*` 开放漫画图；小说插图正文密文在 `data.content`。

## 五、其它文档/结构

- `docs/book-source-plugin-spec.md`：WASM 书源插件 zip 规格（manifest.json 字段、能力枚举
  discover/search/detail/chapters/content、permissions.httpHosts/signedRequestHosts/storage、Ed25519 签名）。
- `NOVEL_PLUGINS.md`、`docs/reader-auto-read.md`、`docs/reader-port/*`。
- 目录：lib/models（book_comment / playlet_comment / reader_strategy / chapter_media / book_detail / ...）、
  lib/services（api_client.dart 约 2300+ 行，集中列出所有 /api/v1 调用）。
