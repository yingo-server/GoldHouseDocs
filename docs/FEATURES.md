# 功能目录（85 个实测通过端点 · 每项 ~50 字说明）

> 数据来自 `docs/API.md` 的「功能一览」与 `scripts/endpoints/` 脚本（✅ 状态）。
> 每行格式：`编号 | 方法 路径 | 说明`。
> **2026-12-31 全量复跑：70 个中 68 个通过**（057 因 2026-12 正文改版失效；102 需先 101 取 token）。

## 搜索（10）

| # | 端点 | 说明 |
|---|---|---|
| 001 | GET `/api/novel/channel/homepage/search/search/v1/` | 频道首页搜索老接口，按关键词返回番茄书城书籍列表，带书名、作者、封面与简介。 |
| 022 | GET `/reading/bookapi/search/hot-search/v2/` | 搜索页热搜词榜，返回当前热门搜索词与对应热度值，供热搜展示。 |
| 023 | GET `/reading/bookapi/search/suggest/v2/` | 搜索联想词 v2，输入关键词前缀返回候选词与关联书籍，用于输入框下拉。 |
| 037 | GET `/reading/bookapi/search/tab/v` | 搜索主接口（tab 版），按关键词分页返回书籍列表、total 与 has_more。 |
| 038 | GET `/api/novel/channel/homepage/search/search/v1/` | 与 001 同路径的另一 host 变体（老 fqapp 通道），同样返回频道搜索书籍。 |
| 039 | GET `/reading/bookapi/search/cue/v` | 搜索提示 cue 接口，返回与关键词相关的推荐搜索词列表。 |
| 040 | GET `/reading/bookapi/search/rank_list/v2/` | 搜索榜单 v2，按搜索热度排序返回热门搜索词与相关书籍。 |
| 095 | GET `/reading/bookapi/search/suggest/v` | 搜索联想词 v1，与 023 同功能，字段与参数略有差异。 |
| 098 | GET `/reading/bookapi/search/rank_list/v2/` | 搜索榜单 v2（c 域另一 host 的同一接口），返回搜索热榜数据。 |
| 107 | GET `/reading/bookapi/search/page/v/` | 搜索分页接口（cell 流结构），返回搜索结果 cell 列表，新版搜索页在用。 |

## 书籍详情 / 分享（6）

| # | 端点 | 说明 |
|---|---|---|
| 004 | GET `/reading/bookapi/detail/v2/` | 书籍详情主接口，返回书名、作者、封面、简介、字数、分类、评分与更新时间。 |
| 045 | GET `/reading/bookapi/detail/v` | 书籍详情 v 版（旧版），字段与 v2 相近，用于兼容旧版客户端。 |
| 051 | GET `/reading/user/share/info/v` | 书籍分享信息，返回分享页文案、标题与配图等分享素材。 |
| 052 | GET `/reading/bookapi/excerpt/list/v` | 书籍书摘列表，返回书中摘录段落；无摘录的示例书返回空数组。 |
| 053 | GET `/reading/user/share/short_url/` | 生成书籍分享短链，返回 short_url 短地址等分享结果。 |
| 099 | GET `/reading/bookapi/detail/v1/` | 书籍详情 v1（sinfonlinec 域），返回书籍基础与统计信息。 |

## 目录（5）

| # | 端点 | 说明 |
|---|---|---|
| 002 | GET `/reading/bookapi/directory/all_items/v` | 目录主接口（App 域），返回按卷分组的全部章节 id、标题、字数与锁定标记。 |
| 003 | GET `/api/reader/directory/detail` | 网页版目录（免签名），返回书籍全部章节 id 列表，适合快速取目录。 |
| 046 | GET `/api/novel/book/directory/list/v1/` | novel.snssdk.com 的目录 list 接口，返回章节列表数据。 |
| 050 | GET `/api/novel/book/directory/detail/v/` | novel.snssdk.com 的目录 detail 接口（aid=1319），返回卷章结构。 |
| 100 | GET `/reading/bookapi/directory/all_items/v1/` | 目录 all_items v1（c 域），返回按卷分组的章节列表。 |

## 正文与章节摘要（3）

| # | 端点 | 说明 |
|---|---|---|
| 057 | POST `/novelfm/playerapi/full/mget/v1/` | 旧版正文批量 mget：CM 握手 + AES 解密多章正文；⚠️ 2026-12 上游改版后只回 HTTP 200 空包（已失效）。 |
| 106 | GET `/reading/reader/full/v` | 2026-12 新版正文：appsign 签名 + 新画像设备（7.3.9.32），AES secret_key 解密后 gzip 还原 HTML。 |
| 065 | GET `/reading/reader/item_summary/mget/v` | 章节摘要批量接口，一次取多章的摘要文本，用于目录页预览。 |
| 104 | GET `/api/novel/book/reader/content/v1` | DH 解密单章正文接口，返回章节正文 HTML 明文（约 8KB）。 |

## 书评 / 段评 / 楼中楼（9）

| # | 端点 | 说明 |
|---|---|---|
| 010 | GET `/reading/ugc/novel_comment/book/v2/` | 书籍书评列表 v2，返回评论正文、点赞数、回复数与用户信息。 |
| 011 | GET `/reading/ugc/novel_comment/item/v2/` | 章节/段评列表 v2，按章节 id 返回段评内容。 |
| 049 | POST `/reading/ugc/item/mix_data/get/v` | 书/章混合数据接口，聚合评论与书籍信息，供详情页混排展示。 |
| 061 | POST `/novel/commentapi/idea/list/{item_id}/v1/` | 段评计数接口：按段落号返回每段评论数，供段评气泡显示数字。 |
| 062 | POST `/novel/commentapi/reply/list/{comment_id}/v1/` | 楼中楼回复列表，按评论 id 分页返回该评论的回复内容与用户。 |
| 064 | GET `/reading/ugc/novel_comment/book/v/` | 书评列表 v 版（另一版接口），返回书籍评论数组与计数。 |
| 066 | GET `/reading/ugc/novel_comment/topic/v1/` | 书评话题接口，返回书籍相关话题列表。 |
| 067 | GET `/reading/ugc/topic/content/v1/` | 话题内容接口，返回指定话题下的内容与互动信息。 |
| 097 | GET `/reading/ugc/idea/comment_list/v/` | 段评正文列表（2.4.2 新端点）：按段落号返回该段全部评论正文。 |
| 140 | POST `/novel/commentapi/comment/list/{item_id}/v1/` | 段评列表（comment_source=2/group_type=15），JSON body 带 book_id 与 para_index。 |

## 书城 / 分类 / 推荐（10）

| # | 端点 | 说明 |
|---|---|---|
| 007 | GET `/reading/bookapi/bookmall/homepage/v2/` | 书城首页接口，返回频道导航、推荐位与各榜单入口。 |
| 008 | GET `/reading/bookapi/bookmall/tab/v2/` | 书城 tab 内容 v2，按 tab 返回 cell 列表与书籍数据。 |
| 009 | GET `/reading/bookapi/category/list/v2/` | 分类树接口，返回全部分类（约 194 个）的层级结构。 |
| 034 | GET `/reading/bookapi/bookmall/tab/v` | 书城 tab 内容 v 版，返回该 tab 的 cell 数据。 |
| 035 | GET `/reading/bookapi/bookmall/cell/change/v` | 换一换接口，返回指定 cell 替换后的新书籍列表。 |
| 041 | GET `/reading/bookapi/new_category/front/v` | 新分类页前端接口，返回分类页的推荐数据。 |
| 044 | GET `/reading/bookapi/bookmall/cell/change/v1/` | 换一换 v1 接口，返回 cell 换一换后的书目数据。 |
| 048 | GET `/reading/reader/book/recommend_data_plan/v` | 推荐数据计划接口，返回书籍推荐 cell 与相关作品数据。 |
| 096 | GET `/reading/ugc/feed/cell_data/v` | UGC 信息流 cell 数据，返回社区流式内容。 |
| 108 | GET `/reading/bookapi/bookmall/tab/v1/` | 书城 tab v1 接口，返回 tab 的 cell 数据（2026-12-31 两次实测通过）。 |
| 109 | GET `/reading/bookapi/ranklist/random/v1/` | 随机榜单换一批：按 rank_name（如 popular）+limit 返回随机书目，需 appsign 签名。 |

## 有声 / 视频（8）

| # | 端点 | 说明 |
|---|---|---|
| 030 | GET `/reading/bookapi/audio/detail/` | 听书详情接口，返回书籍的音频专辑信息。 |
| 032 | GET `/reading/bookapi/audio/toneinfo/` | 音色信息接口，返回可用 AI 朗读音色列表。 |
| 033 | GET `/reading/reader/audio/playinfo/` | 听书播放信息，返回音频播放地址与时长。 |
| 068 | POST `/novelfm/playerapi/video_model/mget/v1` | 短剧视频模型批量接口，返回视频播放模型数据。 |
| 069 | GET `/api/novel/audio/speech/text/v1/` | 语音合成接口，把文本转成朗读音频。 |
| 070 | GET `/reading/reader/audio/timepoint/` | 听书时间点接口，返回音频与文本的时间对齐信息。 |
| 072 | POST `/novel/player/video_detail/v1/` | 短剧视频详情接口，返回剧集视频信息。 |
| 074 | GET `/reading/reader/video/timepoint/` | 短视频时间点接口，返回视频与文本的时间对应。 |

## 用户（3）

| # | 端点 | 说明 |
|---|---|---|
| 042 | GET `/reading/user/basic_info/get/v` | 用户基本信息接口，返回用户名、头像与 UID。 |
| 043 | GET `/reading/ugc/person/bookshelf/v` | 按 UID 返回公开的作者书架/作品列表（免登录）。 |
| 077 | POST `/reading/user/privilege/add/v/` | 领取用户权益接口；未过期时返回“权益尚未过期”。 |

## 书架 / 阅读进度 / 历史（9）

| # | 端点 | 说明 |
|---|---|---|
| 024 | GET `/reading/bookapi/bookshelf/list/v2/` | 书架列表 v2（需登录 Cookie），返回书架书籍与分组。 |
| 084 | GET `/reading/bookapi/read_history/list/v1/` | 阅读历史列表（需登录），返回最近阅读记录。 |
| 085 | GET `/reading/bookapi/bookshelf/list/v1/` | 书架列表 v1（需登录），返回书架书目数据。 |
| 086 | GET `/reading/bookapi/bookshelf/info/v1/` | 书架信息接口（需登录），返回书架上架信息与统计。 |
| 087 | GET `/reading/bookapi/read_progress/list/v1/` | 阅读进度列表（需登录），返回各书阅读进度。 |
| 088 | POST `/reading/bookapi/read_progress/get/v1/` | 获取指定书阅读进度（需登录）。 |
| 089 | POST `/reading/distribution/bookshelf_folder/list/v1/` | 书架分组列表（需登录），返回用户书架分组。 |
| 091 | GET `/reading/bookapi/bookshelf/topping/get/v1/` | 书架置顶接口（需登录），返回置顶书籍。 |
| 092 | GET `/reading/bookapi/bookshelf/tab/v1/` | 书架 tab 接口（需登录），返回书架页 tab 数据。 |

## 设备 / 风控（3）

| # | 端点 | 说明 |
|---|---|---|
| 075 | POST `/service/2/device_register/` | 设备注册接口（tt_encrypt 加密体），返回 device_id 与 install_id。 |
| 076 | GET `/service/2/app_alert_check/` | 应用告警检查接口，默认只返回 message: success。 |
| 105 | POST `/reading/crypt/registerkey` | 设备注册链第二步（registerkey），返回正文 secret_key。 |

## 社区 / 帖子（1）

| # | 端点 | 说明 |
|---|---|---|
| 094 | GET `/reading/ugc/postdata/detail/v` | 帖子详情接口，返回帖子正文、作者、互动数与关联书卡。 |
| 116 | GET `/reading/ugc/forum/square/v1/` | 圈子发现页（全部圈子）：返回 tab_info 分类与圈子列表。 |
| 117 | POST `/reading/ugc/forum/square_cell/v1/` | 圈子广场分类 cell 的更多圈子列表（JSON body：tab_type + cell_id）。 |
| 118 | GET `/reading/ugc/forum/detail/v1/` | 圈子详情：按 forum_id 返回圈子标题、封面、人数与话题信息。 |
| 119 | POST `/reading/ugc/forum/get_mixed/v1/` | 圈子混合内容流（推荐/最热/最新 + 翻页偏移对象，JSON body）。 |
| 128 | GET `/reading/ugc/rank_book/get/v1/` | 书友热读榜：按话题 group_id 返回 book_rank_list 与推荐书单。 |
| 129 | POST `/reading/ugc/search/v1/` | 社区（UGC）搜索：按关键词返回帖子 data_list 与高亮片段。 |
| 130 | GET `/reading/ugc/topic/desc/v1/` | 话题简介：按 topic_id 返回话题标题、简介、评论数与帖子数。 |
| 132 | POST `/reading/distribution/book_pack_fields/inner_feed_detail/v1/` | 短剧合集字段包：按 series_id 取 album_series_ids、季数等（req_ids 须数字数组）。 |
| 133 | POST `/novel/articleapi/post_data/multi_get/v1/` | 帖子批量详情：group_ids + group_type=3 返回帖子 mix_data。 |

## 消息 / 通知（3）

| # | 端点 | 说明 |
|---|---|---|
| 123 | GET `/reading/msgapi/getnewmsggroupcount/v` | 未读消息分组计数：返回评论/点赞/@我等计数（未登录时全 0）。 |
| 124 | GET `/reading/msgapi/msg_group_list/v1/` | 消息分组列表：返回 @我的、评论、赞 等分组入口与图标。 |
| 126 | GET `/reading/msgapi/getnotification/v2/` | 系统通知列表：返回 MsgId、MsgType、CreateTime 等通知条目。 |

## 登录（网页扫码）/ Cookie（3）

| # | 端点 | 说明 |
|---|---|---|
| 101 | GET `/passport/web/get_qrcode/` | 网页扫码登录第一步：取二维码 token 与二维码图片。 |
| 102 | GET `/passport/web/check_qrconnect/` | 扫码登录轮询接口：需先跑 101 取 token，返回状态，成功后拿到 sessionid Cookie。 |
| 103 | GET `/api/user/info/v2` | 查询当前登录账号信息（id、昵称、头像、是否 VIP）。 |
