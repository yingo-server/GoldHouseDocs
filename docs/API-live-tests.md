# 全端点实测记录（2026-12-12）

> 本文件是 `docs/API.md` 的实测附录：对 `fqapi_core` 引擎注册的**全部 52 个路由**逐个调用，
> 记录入参、参数校验报错、返回 code/message、耗时、结构摘要与响应样例（原始 JSON 见 `docs/samples/raw/`）。

## 0. 测试方法

- 引擎：`fqapi_core`（Rust，`fanqie-pure-reader` 参考实现的本地构建，`fqcli <route> '<json>' <设备池>`）
- 设备：`device_register` 自动注册的安卓设备池（`device_id`/`install_id`/`secret_key`/`cdid`/`openudid`）
- 签名：`x-argus`(ArgusBean551) + `x-ladon` + `x-khronos` + `x-ss-req-ticket`，POST 附 `x-ss-stub`
- 每个路由跑**两遍**：
  1. **空参调用** —— 用于逼出真实参数名（引擎的校验错误会直接说"缺少 xxx 参数"）
  2. **合法入参调用** —— 记录真实业务返回
- 采样样本：《十日终焉》`7143038691944959011`（1496 章）、《我不是戏神》`7276384138653862966`（1928 章）、
  短剧 `7387309822351264830`、章节 `7173216089122439711`

## 1. 汇总表（52 路由，成功 35）

| # | 路由 | 结果 | code | 关键入参 | 说明 |
|---|---|---|---|---|---|
| 1 | `search` | ok | `0` | `{"q": "诡舍"}` | 书城搜索 |
| 2 | `search_cue` | ok | `0` | `{"tab_name": "store"}` | 搜索联想 |
| 3 | `hot_search` | ok | `0` | `{}` | 热搜榜 |
| 4 | `category_front` | ok | `0` | `{}` | 分类频道 |
| 5 | `book` | ok | `0` | `{"book_id": "7143038691944959011"}` | web 通道书籍(卷目录) |
| 6 | `book_detail_legacy` | ok | `0` | `{"book_id": "7143038691944959011"}` | 书籍详情(legacy) |
| 7 | `directory` | ok | `0` | `{"book_id": "7143038691944959011"}` | 目录+书籍详情 |
| 8 | `novel_detail` | api-error | `101031` | `{"post_id": "7143038691944959011"}` | 详情(ugc, post_id 通道) |
| 9 | `related` | ok | `0` | `{"book_id": "7143038691944959011"}` | 相关推荐 |
| 10 | `forum_id` | fail | `None` | `{"item_id": "7173216089122439711"}` | 书圈id |
| 11 | `item_info` | ok | `0` | `{"item_ids": "7173216089122439711"}` | 章节信息(item_ids) |
| 12 | `book_share` | ok | `0` | `{"book_id": "7143038691944959011"}` | 分享信息 |
| 13 | `share_short_url` | api-error | `100103` | `{"target": "https://fanqienovel.com/page/71430386919…` | 分享短链(target) |
| 14 | `full` | ok | `0` | `{"book_id": "7143038691944959011", "item_ids": "7173…` | 正文(单章, DH+AES) |
| 15 | `content` | ok | `0` | `{"item_ids": "7173216089122439711", "api_type": "ful…` | 正文(老full路由) |
| 16 | `manga` | fail | `None` | `{"item_ids": "7173216089122439711"}` | 漫画管线(用小说item探) |
| 17 | `book_reviews` | ok | `0` | `{"book_id": "7143038691944959011", "count": "2"}` | 书评 |
| 18 | `idea_list` | ok | `0` | `{"item_id": "7173216089122439711"}` | 段评/想法 |
| 19 | `comment_replies` | fail | `None` | `{"comment_id": "7669423995826684734"}` | 评论回复 |
| 20 | `chapter_summary` | ok | `0` | `{"item_ids": "7173216089122439711"}` | 章节摘要 |
| 21 | `book_comments_legacy` | ok | `0` | `{"book_id": "7143038691944959011"}` | 书评(legacy) |
| 22 | `playlet_comments` | ok | `0` | `{"series_id": "7387309822351264830", "count": "2"}` | 短剧评论 |
| 23 | `playlet_hot_comments` | ok | `0` | `{"series_id": "7387309822351264830"}` | 短剧热评 |
| 24 | `playlet_danmaku` | ok | `0` | `{"vid": "7387309822351264830", "series_id": "7387309…` | 短剧弹幕 |
| 25 | `playlet_comment_replies` | ok | `0` | `{"comment_id": "7402061325025135641", "series_id": "…` | 短剧回复 |
| 26 | `playlet_comment_digg` | api-error | `101030` | `{"comment_id": "0"}` | 短剧点赞 |
| 27 | `playlet_share` | ok | `0` | `{"group_id": "7387309822351264830"}` | 短剧分享(group_id) |
| 28 | `video` | fail | `None` | `{"series_id": "7387309822351264830"}` | 短剧视频模型 |
| 29 | `video_detail` | ok | `0` | `{"series_id": "7387309822351264830"}` | 短剧详情 |
| 30 | `pseries` | fail | `None` | `{"series_id": "7387309822351264830"}` | 短剧剧集 |
| 31 | `reader_video_match` | ok | `0` | `{"book_id": "7143038691944959011", "item_id": "71732…` | 视频匹配(book_id) |
| 32 | `homepage_recommend` | ok | `0` | `{}` | 首页推荐 |
| 33 | `channel_tabs` | ok | `0` | `{}` | 频道tab |
| 34 | `series_feed` | fail | `None` | `{}` | feed流 |
| 35 | `series_related` | ok | `0` | `{"series_id": "7387309822351264830"}` | 系列相关(series_id) |
| 36 | `author_info` | ok | `0` | `{"author_id": "66292947550"}` | 作者信息 |
| 37 | `author_bookshelf` | ok | `0` | `{"author_id": "66292947550"}` | 作者书架(author_id) |
| 38 | `rank_data` | ok | `0` | `{"rank_id": "1"}` | 榜单(rank_id=1) |
| 39 | `tones` | ok | `0` | `{"book_id": "7143038691944959011"}` | 音色列表 |
| 40 | `audio_book_detail` | ok | `0` | `{"book_id": "7143038691944959011"}` | 有声书详情 |
| 41 | `audio_chapter_info` | api-error | `101019` | `{"book_id": "7143038691944959011", "chapter_id": "71…` | 有声章节(book_id+chapter_id) |
| 42 | `audio_play` | ok | `0` | `{"book_id": "7143038691944959011", "item_ids": "7173…` | 音频播放(book_id+item_ids) |
| 43 | `audio_timepoint` | ok | `0` | `{"book_id": "7143038691944959011", "item_id": "71732…` | 音频时间点(book_id+item_id) |
| 44 | `audio_timeline` | api-error | `1301008` | `{"item_id": "7173216089122439711"}` | 音频时间轴 |
| 45 | `wkcontent` | api-error | `1301008` | `{"item_ids": "7173216089122439711"}` | 语音文本(wk) |
| 46 | `community_topic` | fail | `None` | `{"topic_type": "1"}` | 社区话题 |
| 47 | `toutiao` | ok | `0` | `{"item_ids": "7173216089122439711"}` | 头条号(item_ids) |
| 48 | `shuqi_search` | api-error | `None` | `{"query": "诡舍"}` | 书旗搜索 |
| 49 | `shuqi_book` | fail | `None` | `{"book_id": "7143038691944959011"}` | 书旗书籍 |
| 50 | `shuqi_toc` | fail | `None` | `{"book_id": "7143038691944959011"}` | 书旗目录 |
| 51 | `shuqi_chapter` | fail | `None` | `{"book_id": "7143038691944959011", "item_id": "71732…` | 书旗章节 |
| 52 | `book_full` | ok | `0` | `{"book_id": "7276384138653862966", "out_dir": "/tmp/…` | 全书(单次调用) |

> 判定：`ok` = code 0 且拿到业务数据；`api-error` = 上游返回非 0 code（参数/登录/风控）；`fail` = 本地参数校验未过或响应非 JSON。

## 2. 逐端点详述（第一轮）

### `search` — 书城搜索

- 入参：`{"q": "诡舍"}`
- 空参校验：`ERROR: missing query parameter`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 2.78s | 响应 287085 B
- 结构：`{code: int, log_id: str(34)='202612122310501EE8245BD3F98FEBBCED', message: str(7)='SUCCESS', search_tabs: [9] 首元素: {...12 keys}, selected_tab_idx: int, server_ab_params: str(153)}`
- 响应样例：

```json
{
 "code": 0,
 "log_id": "202612122310501EE8245BD3F98FEBBCED",
 "message": "SUCCESS",
 "search_tabs": [
  {
   "data": [
    {
     "ai_search_placeholder": null,
     "book_data": [
      {
       "abstract": "【无限流+微惊悚+求生+单女主】\n一辆没有司机的大巴，载着一群被诅咒的人，去往了一间黑色的诡舍……\n诡舍里，有一扇被鲜血染红的门。\n被诅咒的人，每过一段时间，就要强行被拉入血门之后的可怕世界完成恐怖事件……\n当宁秋水在诡舍之中经历了一个又一个恐怖猎奇的故事，九死一生终于活下来，他却发现，这一切跟他想的大不一样……\n诡舍，原来并不是诅咒，而是……\n——\n『夜深了朋友，来诡舍里坐坐，这里有火盆，顺便听我给您唠唠这儿的故事……』",
       "all_bookshelf_count": "350840",
       "audio_thumb_uri": "https://p3-novel.byteimg.com/origin/novel-static/067d73d58fec1d6ab1ffa386bc17f00f",
       "audio_thumb_url_hd": "https://p3-reading-sign.fqnovelpic.com/novel-static/067d73d58fec1d6ab1ffa386bc17f00f~tplv-tt-cs0:620:620.image?lk3s=ae45642e&x-expires=1804864252&x-signature=st5hTJsedBDzvLN9XpVTSKo%2FEDM%3D",
       "author": "夜来风雨声丶",
       "authorize_type": "1",
       "book_abstract_v2": "【无限流+微惊悚+求生+单女主】\n一辆没有司机的大巴，载着一群被诅咒的人，去往了一间黑色的诡舍……\n诡舍里，有一扇被鲜血染红的门。\n被诅咒的人，每过一段时间，就要强行被拉入血门之后的可怕世界完成恐怖事件……\n当宁秋水在诡舍之中经历了一个又一个恐怖猎奇的故事，九死一生终于活下来，他却发现，这一切跟他想的大不一样……\n诡舍，原来并不是诅咒，而是……\n——\n『夜深了朋友，来诡舍里坐坐，这里有火盆，顺便听我给您唠唠这儿的故事……』",
       "book_id": "7256784068786785336",
       "book_name": "诡舍",
       "book_short_name": "诡舍",
       "book_type": "0",
       "category": "悬疑脑洞",
       "category_schema": "[{\"category_id\":539,\"name\":\"悬疑脑洞\",\"schema\":\"dragon1967://newCategoryDetail?id=539&name=悬疑脑洞&genre_type=0&gender=1&source=detail\"},{\"category_id\":10,\"name\":\"悬疑\",\"schema\":\"dragon1967://newCategoryDetail?id=10&name=悬疑&genre_type=0&gender=1&source=detail\"},{\"category_id\":100,\"name\":\"灵异\",\"schema\":\"dragon1967://newCategoryDetail?id=100&name=灵异&genre_type=0&gender=1&source=detail\"},{\"category_id\":70,\"name\":\"无限流\",\"schema\":\"dragon1967://newCategoryDetail?id=70&name=无限流&genre_type=0&gender=1&source=detail\"},{\"category_id\":389,\"name\":\"单女主\",\"schema\":\"dragon1967://newCategoryDetail?id=389&name=单女主&genre_type=0&gender=1&source=detail\"},{\"category_id\":834,\"name\":\"1v1\",\"schema\":\"dragon1967://newCategoryDetail?id=834&name=1v1&genre_type=0&gender=1&source=detail\"},{\"category_id\":838,\"name\":\"无后宫\",\"schema\":\"dragon1967://newCategoryDetail?id=838&name=无后宫&genre_type=0&gender=1&source=detail\"},{\"category_id\":851,\"name\":\"规则怪谈\",\"schema\":\"dragon1967://newCategoryDetail?id=851&name=规则怪谈&genre_type=0&gender=1&source=detail\"},{\"category_id\":1079,\"name\":\"衍生\",\"schema\":\"dragon1967://newCategoryDetail?id=1079&name=衍生&genre_type=0&gender=1&source=detail\"}]",
       "category_v2_map": {
        "10": true,
        "100": true,
        "1079": true,
        "389": true,
        "539": true,
        "70": true,
        "834": true,
        "838": true,
        "851": true
       },
       "coin_price": 0,
       "color_audio_dominate": "#16181A",
       "color_dominate": "#081010",
       "copyright_info": "版权信息：本书的数字版权由 番茄小说 提供并授权发行，如有任何疑问，请通过“我的-意见反馈”告知我们",
       "create_time": "2023-07-17T21:48:25+08:00",
       "creation_status": "0",
       "data_rate": "",
       "detail_page_thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/p2ob67b9e86ddf3a2d6293a37e7895331a6~tplv-snk2bdmkp8-superreso-double-rz:1080:0.image?lk3s=ae45642e&x-expires=1802272252&x-signature=5LhTAaGV6VjcsJydKf%2BmD2Y%2FVJ0%3D",
       "exclusive": "1",
       "expand_thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/p2ob67b9e86ddf3a2d6293a37e7895331a6~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=ae45642e&x-expires=1804864252&x-signature=GaM9%2BdszpfnrBb0GI8fyqkPM2oE%3D",
  ... (再 5117 行，完整见 raw/search.json)
```

### `search` — 搜索翻页

- 入参：`{"q": "诡舍", "offset": "20"}`
- 空参校验：`ERROR: missing query parameter`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.90s | 响应 122664 B
- 结构：`{code: int, log_id: str(34)='20261212231053ECBA86B2E2F56CB4FB18', message: str(7)='SUCCESS', search_tabs: [9] 首元素: {...12 keys}, selected_tab_idx: int, server_ab_params: str(153)}`
- 响应样例：

```json
{
 "code": 0,
 "log_id": "20261212231053ECBA86B2E2F56CB4FB18",
 "message": "SUCCESS",
 "search_tabs": [
  {
   "data": [
    {
     "ai_search_placeholder": null,
     "book_data": [
      {
       "abstract": "欢迎来到规则怪谈。\n这是一场血与火的战斗，这是一场智与勇的考验。\n文字的力量不可抗拒，诡异的规则不可违背。\n在看似无解的局面中，找到唯一的正解，冲破桎梏、寻求生机。",
       "all_bookshelf_count": "16532",
       "audio_thumb_uri": "https://p3-novel.byteimg.com/origin/novel-static/03acab859fc97d1e612616629234f7be",
       "audio_thumb_url_hd": "https://p3-reading-sign.fqnovelpic.com/novel-static/03acab859fc97d1e612616629234f7be~tplv-tt-cs0:620:620.image?lk3s=ae45642e&x-expires=1804864254&x-signature=ZxSHCCMR5sbFf9uAeMCIi6tMgow%3D",
       "author": "石头巨怪",
       "authorize_type": "1",
       "book_abstract_v2": "欢迎来到规则怪谈。\n这是一场血与火的战斗，这是一场智与勇的考验。\n文字的力量不可抗拒，诡异的规则不可违背。\n在看似无解的局面中，找到唯一的正解，冲破桎梏、寻求生机。",
       "book_id": "7113743406903331881",
       "book_name": "怪谈直播间！",
       "book_short_name": "诡异直播：我能无限推演",
       "book_type": "0",
       "category": "悬疑脑洞",
       "category_schema": "[{\"category_id\":539,\"name\":\"悬疑脑洞\",\"schema\":\"dragon1967://newCategoryDetail?id=539&name=悬疑脑洞&genre_type=0&gender=1&source=detail\"},{\"category_id\":37,\"name\":\"穿越\",\"schema\":\"dragon1967://newCategoryDetail?id=37&name=穿越&genre_type=0&gender=1&source=detail\"},{\"category_id\":10,\"name\":\"悬疑\",\"schema\":\"dragon1967://newCategoryDetail?id=10&name=悬疑&genre_type=0&gender=1&source=detail\"},{\"category_id\":100,\"name\":\"灵异\",\"schema\":\"dragon1967://newCategoryDetail?id=100&name=灵异&genre_type=0&gender=1&source=detail\"},{\"category_id\":69,\"name\":\"直播\",\"schema\":\"dragon1967://newCategoryDetail?id=69&name=直播&genre_type=0&gender=1&source=detail\"},{\"category_id\":864,\"name\":\"副本\",\"schema\":\"dragon1967://newCategoryDetail?id=864&name=副本&genre_type=0&gender=1&source=detail\"},{\"category_id\":537,\"name\":\"惊悚游戏\",\"schema\":\"dragon1967://newCategoryDetail?id=537&name=惊悚游戏&genre_type=0&gender=1&source=detail\"},{\"category_id\":851,\"name\":\"规则怪谈\",\"schema\":\"dragon1967://newCategoryDetail?id=851&name=规则怪谈&genre_type=0&gender=1&source=detail\"}]",
       "category_v2_map": {
        "10": true,
        "100": true,
        "37": true,
        "537": true,
        "539": true,
        "69": true,
        "851": true,
        "864": true
       },
       "coin_price": 0,
       "color_audio_dominate": "#2B2028",
       "color_dominate": "#081018",
       "copyright_info": "版权信息：本书的数字版权由 番茄小说 提供并授权发行，如有任何疑问，请通过“我的-意见反馈”告知我们",
       "create_time": "2022-06-27T10:37:36+08:00",
       "creation_status": "0",
       "data_rate": "",
       "detail_page_thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/730442c754780911454d03ce11590f0b~tplv-snk2bdmkp8-superreso-double-rz:1080:0.image?lk3s=ae45642e&x-expires=1802272254&x-signature=Z2z8AQp4cs5Zz1rtwboeN%2F8yMPc%3D",
       "exclusive": "1",
       "expand_thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/730442c754780911454d03ce11590f0b~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=ae45642e&x-expires=1804864254&x-signature=FqxL4BX6hCjdf%2Bbm6Yp36VYrdQY%3D",
       "extra": {
  ... (再 2395 行，完整见 raw/search.json)
```

### `search` — 老番茄搜索通道

- 入参：`{"q": "诡舍", "search_type": "fanqie"}`
- 空参校验：`ERROR: missing query parameter`
- 结果：**ok** | code=`0` | message=`success` | 耗时 1.45s | 响应 18542 B
- 结构：`{exactly_match: bool, has_more: bool, offset: int, ret_data: [10] 首元素: {...14 keys}, search_id: str(34)='2026121223105589BC2AFAC8D61E06D0F8'}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "exactly_match": true,
  "has_more": true,
  "offset": 10,
  "ret_data": [
   {
    "abstract": "【无限流+微惊悚+求生+单女主】\n一辆没有司机的大巴，载着一群被诅咒的人，去往了一间黑色的诡舍……\n诡舍里，有一扇被鲜血染红的门。\n被诅咒的人，每过一段时间，就要强行被拉入血门之后的可怕世界完成恐怖事件……\n当宁秋水在诡舍之中经历了一个又一个恐怖猎奇的故事，九死一生终于活下来，他却发现，这一切跟他想的大不一样……\n诡舍，原来并不是诅咒，而是……\n——\n『夜深了朋友，来诡舍里坐坐，这里有火盆，顺便听我给您唠唠这儿的故事……』",
    "add_bookshelf_count": "122935",
    "audio_thumb_uri": "",
    "author": "夜来风雨声丶",
    "book_id": "7256784068786785336",
    "category": "无限流",
    "creation_status": "0",
    "genre": "0",
    "item_schema_url": "sslocal://novel?url=https%3A%2F%2Fnovel.snssdk.com%2Ffeoffline%2Fnovel_reader%2Fnovel%2Fbook%2Freader%2Fv2%2Fpage%2Findex.html%3Fbook_id%3D7256784068786785336%26category_name%3D%26enter_from%3Dinner_search%26group_id%3D7257740371885556224%26groupid%3D7257740371885556224%26item_id%3D7257740371885556224%26parent_enterfrom%3Dnovel_list&should_append_common_param=1&bounce_disable=1&hide_more=1&hide_bar=1&hide_status_bar=1&hide_back_buttonView=1&style_canvas=1&status_bar_color=black&use_offline=1&use_wk=1&novel_page_type=novel_reader&genre=0&sub_genre=1",
    "page_url": "sslocal://webview?url=https%3A%2F%2Fapi.fanqiesdk.com%2Ffeoffline%2Fnovel_phoenix%2Fnews%2Foffline-book-info.html%3Fbook_id%3D7256784068786785336%26group_id%3D7256784068786785336%26enter_from%3Dinner_search%26parent_enterfrom%3Dnovel_list%26category_name%3D%26novel_id%3D7256784068786785336%26log_pb%3D%257B%2522impr_id%2522%253A%2522%2522%257D&hide_more=1&hide_bar=1&disable_web_progressView=1&should_append_common_param=1&bounce_disable=1&use_offline=1&enable_font_scale=0&novel_page_type=novel_webview",
    "score": "",
    "thumb_url": "https://p6-fanqiesdk-sign.fanqiesdkpic.com/novel-pic/p2ob67b9e86ddf3a2d6293a37e7895331a6~tplv-resize:225:0.webp?lk3s=8d0def8a&x-expires=1799680256&x-signature=AOwokZDwmkESNmHcrhrEhT2LY4w%3D",
    "title": "<em>诡舍</em>",
    "toutiao_click_rate": "648326"
   },
   {
    "abstract": "【真人配音已完结，谢谢支持】 一辆没有司机的大巴，载着一群被诅咒的人，去往了一间黑色的诡舍…… 诡舍里，有一扇被鲜血染红的门。 被诅咒的人，每过一段时间，就要强行被拉入血门之后的可怕世界完成恐怖事件…… 当宁秋水在诡舍之中经历了一个又一个恐怖猎奇的故事，九死一生终于活下来，他却发现，这一切跟他想的大不一样…… 诡舍，原来并不是诅咒，而是…… —— 『夜深了朋友，来诡舍里坐坐，这里有火盆，顺便听我给您唠唠这儿的故事……』",
    "add_bookshelf_count": "23140",
    "audio_thumb_uri": "",
    "author": "番茄畅听",
    "book_id": "7306023056395390014",
    "category": "民俗秘闻",
    "creation_status": "0",
    "genre": "4",
    "item_schema_url": "sslocal://detail/audio?item_id=7319413832366443582&groupid=7319413832366443582&audio_extra={\"content_id\":\"7319413832366443582\",\"content_type\":\"album\",\"enter_from\":\"inner_search\",\"from_album_list\":1}&group_source=14",
    "page_url": "sslocal://webview?url=https%3A%2F%2Fapi.fanqiesdk.com%2Ffeoffline%2Fnovel_phoenix%2Fnews%2Foffline-book-info.html%3Fbook_id%3D7306023056395390014%26group_id%3D7306023056395390014%26enter_from%3Dinner_search%26parent_enterfrom%3Dnovel_list%26category_name%3D%26novel_id%3D7306023056395390014%26log_pb%3D%257B%2522impr_id%2522%253A%2522%2522%257D&hide_more=1&hide_bar=1&disable_web_progressView=1&should_append_common_param=1&bounce_disable=1&use_offline=1&enable_font_scale=0&novel_page_type=novel_webview",
    "score": "",
    "thumb_url": "https://p6-fanqiesdk-sign.fanqiesdkpic.com/novel-pic/86537314172220eda8f5113c23fbfb2e~tplv-resize:225:0.webp?lk3s=8d0def8a&x-expires=1799680256&x-signature=qCZdtGXcYX7yujkK%2Bh3KOjf7uxo%3D",
    "title": "<em>诡舍</em>",
    "toutiao_click_rate": "209358"
   },
   {
    "abstract": "【多人精品剧，大咖声优云惟一、万舒心、孔喆倾情演绎】一辆无人驾驶的失控大巴，将一群被诅咒者载往了一间黑色的诡舍。那里有一扇被鲜血染红的门，被诅咒的人每隔一段时间，就会被强行拉入门后的世界经历恐怖事件，九死一生。宁秋水在诡舍之中经历了一个又一个恐怖猎奇的故事，最后却发现，这里的一切都与他想象的背道而驰……\n【制作团队】\n出品：边江工作室\n原著：夜来风雨声丶\n监制：文靖渊\n配音导演：黄嘉炜\n编剧：熊呗、鹤栖棠\n后期：Leon\n【主播阵容】\n旁白：孔喆\n宁秋水：云惟一\n白潇潇：万舒心\n刘承峰：青琳昊\n田勋：DK\n良言：唐子晰\n孟军、赵二：黄嘉炜\n栀子、李悦：张惠霖Lilith\n岳茹、苏小小、乐闻：钱琛\n君迢迢、红豆、小主人：朔小兔\n葛凯：刘思岑\n温倾雅、牧云婴：大星\n黑衣夫人、庆婉婉：叶知秋\n丰鱼、杨阳：肖璟\n李真、安鸿：李翰林\n阮神婆：祝敏\n鼹鼠、广修、徐武、光勇：辰朔\n宗芳：张雨濛\n北岛、候空：李冠辰\n冯宛铭：江先\n抬头鬼、王振：胡里奥\n薛规泽、阮开黄、吕霆：阿熊\n高潘、断头男人：张家辉\n安石、李飞赧：薛羽峰\n楚梁、王蓬：麻雀\n云薇：徐徐\n温良：刘浏\n东雀、郑超：蔡二狗\n洗衣机、君鹭远、陈邛：黄玮\n杨老师：浩然\n廖健、剪刀鬼、庚扈、唐仁：王子涵\n云杜、尼尔：白雨松\n顾东成：沈危",
    "add_bookshelf_count": "765",
    "audio_thumb_uri": "",
    "author": "边江工作室",
    "book_id": "7553560321781156926",
  ... (再 128 行，完整见 raw/search.json)
```

### `search_cue` — 搜索联想

- 入参：`{"tab_name": "store"}`
- 空参校验：`code=0 message=SUCCESS`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.10s | 响应 1945 B
- 结构：`{book_id: str(19)='7690058118293621785', default_search_info: str(31)='default#1797088258EC701026#29##', display_text: str(0)='', is_default: bool, query_types: [1] 首元素: str(12)='motion_comic', recommend_group_id: str(19)='7690058118293621785', search_source_id: str(31)='default#1797088258EC701026#29##', text: str(2)='龙族', word_type: int}`
- 响应样例：

```json
{
 "cand_type": "common",
 "code": 0,
 "cue_context": "",
 "data": {
  "book_id": "7690058118293621785",
  "default_search_info": "default#1797088258EC701026#29##",
  "display_text": "",
  "is_default": false,
  "query_types": [
   "motion_comic"
  ],
  "recommend_group_id": "7690058118293621785",
  "search_source_id": "default#1797088258EC701026#29##",
  "text": "龙族",
  "word_type": 12
 },
 "data_v1": [
  {
   "book_id": "7690058118293621785",
   "default_search_info": "default#1797088258EC701026#29##",
   "display_text": "",
   "is_default": false,
   "query_types": [
    "motion_comic"
   ],
   "recommend_group_id": "7690058118293621785",
   "search_source_id": "default#1797088258EC701026#29##",
   "text": "龙族",
   "word_type": 12
  },
  {
   "book_id": "7581388176980184089",
   "default_search_info": "default#1797088258EC701026#26#MQ#7339120889914123982",
   "display_text": "",
   "is_default": false,
   "query_types": [
    "book_name"
   ],
   "recommend_group_id": "7581388176980184089",
   "search_source_id": "default#1797088258EC701026#26#MQ#7339120889914123982",
   "text": "一本书读懂《丰乳肥臀》",
   "word_type": 1
  },
  {
  ... (再 19 行，完整见 raw/search_cue.json)
```

### `hot_search` — 热搜榜

- 入参：`{}`
- 空参校验：`code=0 message=`
- 结果：**ok** | code=`0` | message=`None` | 耗时 1.29s | 响应 35011 B
- 结构：`[1] 首元素: {ai_search_placeholder: null, book_hot_content_data: null, category_tag_ids: null, cell_alias: str(17)='榜单更新于 2026年12月12日', cell_id: int, cell_name: str(5)='番茄热搜榜', cell_operation_type: int, push_start_info: null, search_tag_data: [50] 首元素: {...11 keys}, show_type: int, use_recommend: bool}`
- 响应样例：

```json
{
 "code": 0,
 "data": [
  {
   "ai_search_placeholder": null,
   "book_hot_content_data": null,
   "category_tag_ids": null,
   "cell_alias": "榜单更新于 2026年12月12日",
   "cell_id": 0,
   "cell_name": "番茄热搜榜",
   "cell_operation_type": 0,
   "push_start_info": null,
   "search_tag_data": [
    {
     "display_tag": [
      {
       "bg_gradient_color": {
        "dark": [
         "#CC561F33"
        ],
        "light": [
         "#FA67251A"
        ]
       },
       "text": "热聊",
       "text_gradient_color": {
        "dark": [
         "#CC561F"
        ],
        "light": [
         "#FA6725"
        ]
       }
      }
     ],
     "is_hot": false,
     "pic_url": "",
     "query_types": null,
     "recommend_info": "热门讨论",
     "search_source_id": "rank_list#17970882608F1B31F5#0##",
     "tag_attached": "热门讨论·3073549热搜值",
     "tag_id": "",
     "tag_title": "9.9高分的小说！！！！",
     "tag_type": 0,
     "tag_url": "dragon1967://search?directQueryWord=9.9高分的小说！！！！"
  ... (再 1186 行，完整见 raw/hot_search.json)
```

### `category_front` — 分类频道

- 入参：`{}`
- 空参校验：`code=0 message=SUCCESS`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.44s | 响应 124976 B
- 结构：`{down_category: [194] 首元素: {...13 keys}, hot_category: null, rule: {categoy_tab_dic: {...4 keys}, choose: int, choose_v2: int, dim: [4] 首元素: {...2 keys}, en_tab: [4] 首元素: {...2 keys}, tab: [4] 首元素: {...2 keys}}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "down_category": [
   {
    "book_num": 1,
    "book_type": 0,
    "cover": "http://p3-novel.byteimg.com/novel-static/d44dd6db24ed84a64bfee68ae90c29bf~tplv-noop.image",
    "description": "",
    "dim": "2097152",
    "genre_type": 0,
    "id": 19,
    "name": "系统",
    "recommend_group_id": "7109678422195966733",
    "recommend_info": "{\"channel_id\":\"94349554322\",\"request_id\":\"2026121223110270C6FFAB8420685E3647\",\"rank\":\"1\",\"gid\":\"7109678422195966733\",\"plan_id\":\"1\",\"is_show_ad_flag\":\"0\"}",
    "tag": 1,
    "top": [
     {}
    ],
    "top_mark": ""
   },
   {
    "book_num": 1,
    "book_type": 0,
    "cover": "http://p3-novel.byteimg.com/novel-static/5eaacb7ca3774afe3e0bf1d82b67c78c~tplv-noop.image",
    "description": "",
    "dim": "1048576",
    "genre_type": 0,
    "id": 7,
    "name": "玄幻",
    "recommend_group_id": "7109678415866762020",
    "recommend_info": "{\"channel_id\":\"94349554322\",\"request_id\":\"2026121223110270C6FFAB8420685E3647\",\"rank\":\"2\",\"gid\":\"7109678415866762020\",\"plan_id\":\"1\",\"is_show_ad_flag\":\"0\"}",
    "tag": 1,
    "top": [
     {}
    ],
    "top_mark": ""
   },
   {
    "book_num": 1,
    "book_type": 0,
    "cover": "http://p3-novel.byteimg.com/novel-static/0b588d2c83795a2f3c23469a531c5f3c~tplv-noop.image",
    "description": "",
    "dim": "1048576",
    "genre_type": 0,
  ... (再 3339 行，完整见 raw/category_front.json)
```

### `book` — web 通道书籍(卷目录)

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少book_id参数`
- 结果：**ok** | code=`0` | message=`success` | 耗时 1.34s | 响应 551937 B
- 结构：`{allItemIds: [1496] 首元素: str(19)='7173216089122439711', chapterListWithVolume: [10] 首元素: [91] 首元素: {...9 keys}, volumeNameList: [10] 首元素: str(10)='第一卷：我听到了你们'}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "allItemIds": [
   "7173216089122439711",
   "7173217408294453791",
   "7173615024101917184",
   "7173615518858150414",
   "7174036345160106536",
   "7174036649100182048",
   "7174384733579641383",
   "7174384955785478686",
   "7174727955141427752",
   "7174728215427514938",
   "7175147347041911356",
   "7175147697563927099",
   "7175520908897944079",
   "7175521407520997888",
   "7175887957453668901",
   "7175888546631418380",
   "7176259067000652320",
   "7176259295829623296",
   "7176601374652793396",
   "7176601650042241568",
   "7177005107865715215",
   "7177005316209377850",
   "7177386477654180387",
   "7177386691639345720",
   "7177771974037340707",
   "7177772137724248610",
   "7178114585374196280",
   "7178115529260040762",
   "7178515264781156897",
   "7178515502145208869",
   "7178851502831141431",
   "7178854673225351717",
   "7179235334029476392",
   "7179235508386529827",
   "7179597681915134464",
   "7179598415683944975",
   "7179989118384865829",
   "7179989337487245880",
   "7180305803138564664",
   "7180306214759170593",
   "7180528145358520869",
  ... (再 17951 行，完整见 raw/book.json)
```

### `book_detail_legacy` — 书籍详情(legacy)

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少book_id参数`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.90s | 响应 34122 B
- 结构：`{abstract: str(196), ad_free_show: str(1)='0', add_bookshelf_count: str(1)='0', add_shelf_count_14d: str(6)='201958', ai_character_cards: [10] 首元素: {...8 keys}, all_bookshelf_count: str(6)='201958', audio_thumb_uri: str(185), audio_thumb_url_hd: str(191), author: str(5)='杀虫队队员', author_id: str(21)='2_6914903776998462727', author_info: {author_role: str(0)='', can_follow: bool, description: str(12)='关注我，掌握书籍最新动态', encode_user_id: str(51), expand_user_avatar: str(199), fans_schema: str(290), follow_schema: str(292), gender: int, has_medal: bool, is_author: bool, is_cancelled: bool, is_official_cert: bool, is_vip: bool, profile_gender: int, ...(+7)}, author_modify_chapter_switch: str(1)='1', authorize_type: str(1)='1', avatar_url: str(0)='', ...(+198)}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
  "ad_free_show": "0",
  "add_bookshelf_count": "0",
  "add_shelf_count_14d": "201958",
  "ai_character_cards": [
   {
    "character_id": 7361266049221792574,
    "color": "#472A4C",
    "gender": "1",
    "intro": "齐夏，男，山东出身的职业骗子，被卷入一场神秘的死亡游戏——十日终焉。他以聪明、坚毅和冷静的个性在危机四伏的终焉之地中求生，外表清秀冷峻，身负烧伤痕迹，眼神深邃。在不断揭露死亡游戏真相的过程中，齐夏展现出狡猾的智慧，他的目标是揭开造神之地的真相，寻找逃离之路，回到现实与妻子余念安团聚。在生死边缘的挣扎中，他不仅要保全自己，还要引导他人，展现出说谎者的独特洞察力。",
    "mini_url": "",
    "name": "齐夏",
    "role": "主角",
    "url": "https://p3-reading-sign.fqnovelpic.com/novel-pic-r/ai/6f31a144d009be39a91d5c74884101cb~tplv-shrink:320:0.image?lk3s=45961287&x-expires=1802272266&x-signature=D2RCWH22O90XuNAT45TeGAmyXkc%3D"
   },
   {
    "character_id": 7372226708453872409,
    "color": "#313659",
    "gender": "1",
    "intro": "地虎，雄性，生肖虎的游戏组织者，他以懒散冲动的个性在终焉之地领导死亡游戏。地虎身形高大，白毛虎头人身，脸部伤痕累累，虎牙断裂，行动不便。他与齐夏相遇，目标是协助或寻找天羊，这可能与造神之地的存亡或湮灭的命运紧密相连。作为生肖世界的成员，他在生死游戏中扮演着引导者的角色，同时也是羊哥的学生，他的经历和目标围绕着拯救与未知的造神计划展开。",
    "mini_url": "",
    "name": "地虎",
    "role": "主角阵营",
    "url": "https://p3-reading-sign.fqnovelpic.com/novel-pic-r/ai/f6ad4603d11e1b783a147883bfd73830~tplv-shrink:320:0.image?lk3s=45961287&x-expires=1802272266&x-signature=71aMR%2FPA%2FGEEqjEnhKVnheqh1tc%3D"
   },
   {
    "character_id": 7361266049221825342,
    "color": "#662D28",
    "gender": "1",
    "intro": "乔家劲，男，硬朗且热血的花臂男，曾因放贷与荣爷结缘，蹲苦窑四年。他满身纹身，肌肉健壮，展现出坚韧的外貌。被困于终焉之地后，乔家劲与齐夏等人一同参与死亡游戏，他们不仅要生存，还试图揭开超自然力量的秘密，寻找逃离这个造神与毁灭并存的地方。作为团队中的格斗强者，乔家劲肩负责任，与伙伴们并肩作战，目标是联手逃离这诡异的终焉之地。",
    "mini_url": "",
    "name": "乔家劲",
    "role": "主角阵营",
    "url": "https://p3-reading-sign.fqnovelpic.com/novel-pic-r/ai/1119b3b02b78e5d92df6bd433d4facbc~tplv-shrink:320:0.image?lk3s=45961287&x-expires=1802272266&x-signature=OaY0%2FeXoULBEnG3h%2Fj0%2BHtytuYM%3D"
   },
   {
    "character_id": 7364422979528856345,
    "color": "#662D28",
    "gender": "0",
    "intro": "甜甜她是一位面白皙、身材轻盈的姑娘，微卷长发，大眼睛。在地震中死里逃生后，她投身于一系列死亡游戏中，寻找生存的出路。作为终焉之地的临时队伍成员，甜甜与齐夏保持着合作关系，她的目标是揭开终焉之地的秘密并找到逃离的方法，她的自卑与忍耐性格也让她在艰难环境中保持坚韧。在生死挑战中，甜甜不断成长，与同伴们共同面对终焉之地的未知威胁。",
    "mini_url": "",
    "name": "甜甜",
  ... (再 329 行，完整见 raw/book_detail_legacy.json)
```

### `directory` — 目录+书籍详情

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: missing book_id parameter`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.09s | 响应 820041 B
- 结构：`{additional_item_data_list: null, book_info: {abstract: str(196), ad_free_show: str(1)='0', add_bookshelf_count: str(1)='0', add_shelf_count_14d: str(6)='201958', ai_video_aspect_ratio: float, all_bookshelf_count: str(6)='201958', audio_enable_random_play: bool, audio_thumb_uri: str(183), audio_thumb_url_hd: str(185), author: str(5)='杀虫队队员', author_id: str(21)='2_6914903776998462727', author_info: {...19 keys}, author_modify_chapter_switch: str(1)='1', authorize_type: str(1)='1', ...(+196)}, catalog_data: [1496] 首元素: {...3 keys}, disable_author_ad: bool, field_cache_status: {book_info: {...2 keys}, catalog_data: {...2 keys}, item_data_list: {...2 keys}}, item_data_list: [1496] 首元素: {...9 keys}, item_list: [], origin_chapter_ad_status: int}`
- 响应样例：

```json
{
 "ban_recover": false,
 "code": 0,
 "data": {
  "additional_item_data_list": null,
  "book_info": {
   "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
   "ad_free_show": "0",
   "add_bookshelf_count": "0",
   "add_shelf_count_14d": "201958",
   "ai_video_aspect_ratio": 1.3333333333333333,
   "all_bookshelf_count": "201958",
   "audio_enable_random_play": false,
   "audio_thumb_uri": "https://p3-reading-sign.fqnovelpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-shrink:620:0.image?lk3s=45961287&x-expires=1804864266&x-signature=gxE3779Xo2jCPrMA3UJk00lyMQI%3D",
   "audio_thumb_url_hd": "https://p3-reading-sign.fqnovelpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-tt-cs0:620:620.image?lk3s=45961287&x-expires=1804864266&x-signature=eIHeTRTBGLHA6apG9rSKU01ftYs%3D",
   "author": "杀虫队队员",
   "author_id": "2_6914903776998462727",
   "author_info": {
    "can_follow": true,
    "description": "心中有个世界，想带你们去看看。",
    "encode_user_id": "#c1967_MTk2NzE5NjcxOTY3MTk2Nw0mQU93XPThd4mLsdjxJ7k=",
    "expand_user_avatar": "https://p3-reading-sign.fqnovelpic.com/tos-cn-i-1yzifmftcy/68ee73e83ae84b3d90e7110d422a9874~tplv-s85hriknmn-jpeg.jpeg?lk3s=45961287&x-expires=1799598898&x-signature=4X%2FiSJppdM5sfQieeM6CH8av%2FYY%3D",
    "fans_schema": "dragon1967://webview?loadingButHideByFront=1&hideNavigationBar=1&bounceDisable=1&hideStatusBar=1&url=https%3A%2F%2Freading.snssdk.com%2Freading_offline%2Fdrweb_community%2Fpage%2Fuser-social.html%3Ftab%3Dfans%26user_id%3D%252523c1967_N21re15CmX0veFDk9Ta2havJAObgpFUKMRFlnS0IDk4%25253D",
    "follow_schema": "dragon1967://webview?loadingButHideByFront=1&hideNavigationBar=1&bounceDisable=1&hideStatusBar=1&url=https%3A%2F%2Freading.snssdk.com%2Freading_offline%2Fdrweb_community%2Fpage%2Fuser-social.html%3Ftab%3Dfollow%26user_id%3D%252523c1967_N21re15CmX0veFDk9Ta2havJAObgpFUKMRFlnS0IDk4%25253D",
    "gender": 1,
    "has_medal": false,
    "is_author": true,
    "is_cancelled": false,
    "is_official_cert": false,
    "is_vip": false,
    "profile_gender": 1,
    "relation_type": 1,
    "ugc_read_book_count": 56,
    "user_avatar": "https://p3-reading-sign.fqnovelpic.com/tos-cn-i-1yzifmftcy/68ee73e83ae84b3d90e7110d422a9874~tplv-s85hriknmn-jpeg-v1:144:0.jpeg?lk3s=45961287&x-expires=1799598898&x-signature=%2FtnwmYJgLcsSVtb6jYjP1DJwnzU%3D",
    "user_id": "66292947550",
    "user_name": "杀虫队队员",
    "user_type": 12
   },
   "author_modify_chapter_switch": "1",
   "authorize_type": "1",
   "avatar_url": "",
   "base_price": "0",
   "benefit_time": "0",
   "bind_author_ids": "6914903776998462727",
   "bind_reputation_book_id": "7686464139262168126",
  ... (再 24186 行，完整见 raw/directory.json)
```

### `directory` — 目录(novel通道)

- 入参：`{"book_id": "7143038691944959011", "api_type": "novel"}`
- 空参校验：`ERROR: missing book_id parameter`
- 结果：**ok** | code=`0` | message=`success` | 耗时 1.29s | 响应 61010 B
- 结构：`{ab_config: {audio_tts_optimize: bool}, book_info: {abstract: str(196), ad_free_show: str(1)='0', add_shelf_count_14d: str(1)='0', audio_thumb_uri: str(199), author: str(5)='杀虫队队员', author_id: str(19)='6914903776998462727', author_url: str(560), authorize_type: str(1)='1', book_id: str(19)='7143038691944959011', book_name: str(4)='十日终焉', book_pay_info: str(0)='', book_type: str(1)='0', category: str(2)='求生', category_id: int, ...(+42)}, has_tones: bool, hot_comment: {comment_list: [2] 首元素: {...20 keys}}, item_list: [1496] 首元素: str(19)='7173216089122439711', retain_strategy: {active_guidance: bool, add_shelf: {...11 keys}, add_shelf_suc: null, add_shelf_suc_vip: null, add_shelf_with_guidance: null, channel_force_forward: bool, channel_forward: null, revisit: {...11 keys}, revisit_add_bookshelf: null, un_target: bool}, tts_tones: [8] 首元素: {...6 keys}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "ab_config": {
   "audio_tts_optimize": false
  },
  "book_info": {
   "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
   "ad_free_show": "0",
   "add_shelf_count_14d": "0",
   "audio_thumb_uri": "https://p3-fanqiesdk-sign.fanqiesdkpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-1xznqmx1iv-resize:225:225.webp?lk3s=0942ef47&x-expires=1799680268&x-signature=OjMmTGadTyLRjYDBRWfJBzEZHBo%3D",
   "author": "杀虫队队员",
   "author_id": "6914903776998462727",
   "author_url": "sslocal://lynx_page?author_id=6914903776998462727&author_name=%E6%9D%80%E8%99%AB%E9%98%9F%E9%98%9F%E5%91%98&book_id=7143038691944959011&enable_prefetch=1&enter_from=&hide_back_close=1&hide_bar=1&hide_nav_bar=1&parent_enterfrom=&trans_status_bar=1&url=https%3A%2F%2Flf-tt-sourcecdn-tos.bytegecko.com%2Fobj%2Fbyte-gurd-source%2Ftoutiao%2Ffeoffline%2Flynx%2Ftt_novel%2Fauthor%2Ftemplate.js%3Flog_pb%3D%257B%2522book_id%2522%253A%25227143038691944959011%2522%252C%2522module_name%2522%253A%2522%25E4%25BD%259C%25E8%2580%2585%25E4%25B8%25BB%25E9%25A1%25B5%2522%257D",
   "authorize_type": "1",
   "book_id": "7143038691944959011",
   "book_name": "十日终焉",
   "book_pay_info": "",
   "book_type": "0",
   "category": "求生",
   "category_id": 379,
   "category_tags": [
    {
     "category_id": 379,
     "category_name": "求生",
     "category_url": "sslocal://novel_business?url=https%3A%2F%2Fapi.fanqiesdk.com%2Ffeoffline%2Fnovel_phoenix%2Fnews%2Fsecondary-bookroom-list.html%3Fcategory%3D%25E6%25B1%2582%25E7%2594%259F%26category_id%3D379%26enter_from%3Dreader_cover%26list_type%3Dmale%26parent_enterfrom%3D&hide_more=1&hide_bar=1&disable_web_progressView=1&bounce_disable=1&should_append_common_param=1&use_offline=1&add_common=1&hide_nav_bar=1&loading_bgcolor=FFFFFF&novel_page_type=novel_webview",
     "dim": "10",
     "gender": 1
    },
    {
     "category_id": 61,
     "category_name": "推理",
     "category_url": "sslocal://novel_business?url=https%3A%2F%2Fapi.fanqiesdk.com%2Ffeoffline%2Fnovel_phoenix%2Fnews%2Fsecondary-bookroom-list.html%3Fcategory%3D%25E6%258E%25A8%25E7%2590%2586%26category_id%3D61%26enter_from%3Dreader_cover%26list_type%3Dfemale%26parent_enterfrom%3D&hide_more=1&hide_bar=1&disable_web_progressView=1&bounce_disable=1&should_append_common_param=1&use_offline=1&add_common=1&hide_nav_bar=1&loading_bgcolor=FFFFFF&novel_page_type=novel_webview",
     "dim": "3",
     "gender": 0
    },
    {
     "category_id": 515,
     "category_name": "末日求生",
     "category_url": "sslocal://novel_business?url=https%3A%2F%2Fapi.fanqiesdk.com%2Ffeoffline%2Fnovel_phoenix%2Fnews%2Fsecondary-bookroom-list.html%3Fcategory%3D%25E6%259C%25AB%25E6%2597%25A5%25E6%25B1%2582%25E7%2594%259F%26category_id%3D515%26enter_from%3Dreader_cover%26list_type%3Dmale%26parent_enterfrom%3D&hide_more=1&hide_bar=1&disable_web_progressView=1&bounce_disable=1&should_append_common_param=1&use_offline=1&add_common=1&hide_nav_bar=1&loading_bgcolor=FFFFFF&novel_page_type=novel_webview",
     "dim": "10",
     "gender": 1
    }
   ],
   "category_v2": "[{\"ObjectId\":539,\"Dim\":10,\"Name\":\"悬疑脑洞\",\"ExternalDesc\":\"环环相扣挑战心理极限\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p6-novel.byteimg.com/novel-static/d14cd3808abd23dffdfad0c4a2eef714~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":true,\"OpUser\":\"ciry.wong\",\"CreateTime\":1652181351},{\"ObjectId\":61,\"Dim\":3,\"Name\":\"推理\",\"ExternalDesc\":\"真相只有一个\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/2558598f0c33850c2bdee82815b7d282~tplv-noop.image\\\",\\\"for_publication\\\":0}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"ciry.wong\",\"CreateTime\":1590395959},{\"ObjectId\":70,\"Dim\":3,\"Name\":\"无限流\",\"ExternalDesc\":\"无限闯关，下个任务是什么？\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"book_number\\\":12,\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/74f8f665d4a6bb45137369c3635ceb85~tplv-noop.image\\\",\\\"for_publication\\\":0}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"panghewen\",\"CreateTime\":1592808576},{\"ObjectId\":379,\"Dim\":10,\"Name\":\"求生\",\"ExternalDesc\":\"为了生存能做些什么？\",\"Gender\":1,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/ba0ffa205c6e37c151fc84fea7bf4deb~tplv-noop.image\\\"}\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"\",\"CreateTime\":1631763841},{\"ObjectId\":515,\"Dim\":10,\"Name\":\"末日求生\",\"ExternalDesc\":\"在恶劣环境中奋力崛起\",\"Gender\":1,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/9b857be2a15cb10a66c23979ff6b7474~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"ciry.wong\",\"CreateTime\":1642597892},{\"ObjectId\":841,\"Dim\":10,\"Name\":\"群像\",\"ExternalDesc\":\"刻画每个有血有肉的灵魂\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p6-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\",\\\"icon_male\\\":\\\"http://p3-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"liuyunqi.lyq\",\"CreateTime\":1686645841},{\"ObjectId\":537,\"Dim\":10,\"Name\":\"惊悚游戏\",\"ExternalDesc\":\"莫名进入惊悚游戏，还好我是主角\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":1,\\\"icon\\\":\\\"http://p6-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\",\\\"icon_male\\\":\\\"http://p6-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"ciry.wong\",\"CreateTime\":1650973411}]",
  ... (再 1714 行，完整见 raw/directory.json)
```

### `novel_detail` — 详情(ugc)

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少post_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.04s | 响应 114 B
- 说明：`ERROR: 缺少post_id参数`

### `related` — 相关推荐

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: missing book_id parameter`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.12s | 响应 24709 B
- 结构：`{cell_data: [1] 首元素: {...13 keys}, has_more: bool, next_offset: int, use_new_style: bool, wish_list: {sub_title: str(21)='达到许愿门槛有机会推进改编，上架后将提醒你', title: str(6)='本书改编许愿', wish_data_list: [2] 首元素: {...8 keys}}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "cell_data": [
   {
    "ai_search_placeholder": null,
    "book_data": [
     {
      "abstract": "当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。 当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。 当我以为这里是「造神之地」时，一切却又奔着湮灭走去。（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）",
      "all_bookshelf_count": "494",
      "audio_thumb_uri": "https://p3-reading-sign.fqnovelpic.com/novel-pic/56d1bc58a72314211198250d80238826~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=64477e16&x-expires=1802272269&x-signature=X094sxgg5E7EyOXeh3YKFNGBFnA%3D",
      "audio_thumb_url_hd": "https://p3-reading-sign.fqnovelpic.com/novel-pic/0f568b225aa28321001cc5fb0c260e2b~tplv-tt-cs0:620:620.image?lk3s=64477e16&x-expires=1802272269&x-signature=q1iyCxise6WwxBXGiCTriYRIvro%3D",
      "author": "杀虫队队员（主播：辰羽、猛虎刘、抛耳酱、小k、倾夏、朔小踹、猫不易、犸塔塔、朝阳、巴赫、蔡二狗、带轮儿、梦婷、一千、福根摩里曼、清殇）",
      "authorize_type": "0",
      "book_abstract_v2": "当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。 当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。 当我以为这里是「造神之地」时，一切却又奔着湮灭走去。（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）",
      "book_id": "7281195245084691518",
      "book_name": "十日终焉",
      "book_type": "1",
      "category": "悬疑脑洞",
      "category_schema": "[{\"category_id\":539,\"name\":\"悬疑脑洞\",\"schema\":\"dragon1967://newCategoryDetail?id=539&name=悬疑脑洞&genre_type=1&gender=1&source=detail\"},{\"category_id\":10,\"name\":\"悬疑\",\"schema\":\"dragon1967://newCategoryDetail?id=10&name=悬疑&genre_type=1&gender=1&source=detail\"},{\"category_id\":100,\"name\":\"灵异\",\"schema\":\"dragon1967://newCategoryDetail?id=100&name=灵异&genre_type=1&gender=1&source=detail\"}]",
      "category_v2_map": {
       "10": true,
       "100": true,
       "539": true
      },
      "chapter_number": "1497",
      "color_audio_dominate": "#441710",
      "color_dominate": "#281010",
      "copyright_info": "版权信息：本书的数字版权由 番茄畅听工作室 提供并授权发行，如有任何疑问，请通过“我的-意见反馈”告知我们",
      "create_time": "2023-09-21T17:54:22+08:00",
      "creation_status": "0",
      "data_rate": "",
      "detail_page_thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/56d1bc58a72314211198250d80238826~tplv-snk2bdmkp8-superreso-double-rz:1080:0.image?lk3s=64477e16&x-expires=1802272269&x-signature=1DPLVjM33RBD2HOIxqVjOpJQIHI%3D",
      "expand_thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/56d1bc58a72314211198250d80238826~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=64477e16&x-expires=1802272269&x-signature=X094sxgg5E7EyOXeh3YKFNGBFnA%3D",
      "first_chapter_group_id": "7317594417890708542",
      "first_chapter_item_id": "7317594417890708542",
      "first_chapter_title": "十日终焉纪念曲音频",
      "first_online_time": "{\"1967\":1698743776,\"507386\":1698743821,\"596084\":1724341682,\"3040\":1698743776,\"507427\":1698743821,\"35\":1698743776,\"510893\":1698743776,\"8661\":1698743776,\"8662\":1742299682,\"8703\":1744708710,\"6589\":1736924301,\"13\":1698743776,\"2329\":1698743776}",
      "flight_user_selected": "0",
      "gender": "1",
      "genre": "4",
      "genre_type": "1",
      "horiz_thumb_url": "https://p6-tt.bytecdn.cn/~tplv-shrink:640:0.image",
      "in_bookshelf": "0",
      "is_ebook": "0",
  ... (再 474 行，完整见 raw/related.json)
```

### `forum_id` — 书圈id

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少参数: author_user_id / book_id / item_id 均为必填`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: 缺少参数: author_user_id / book_id / item_id 均为必填`

### `item_info` — 章节信息

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: missing item_ids parameter`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: missing item_ids parameter`

### `book_share` — 分享信息

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少book_id参数`
- 结果：**ok** | code=`0` | message=`success` | 耗时 0.74s | 响应 3136 B
- 结构：`{book_info: {abstract: str(196), author: str(5)='杀虫队队员', book_id: str(19)='7143038691944959011', book_name: str(4)='十日终焉', book_short_name: str(4)='十日终焉', book_type: str(1)='0', category: str(4)='悬疑脑洞', creation_status: str(1)='0', duration: str(10)='699407.286', first_online_time: str(371), genre: str(1)='0', op_tag: str(134), read_count: str(7)='1721190', read_count_show_strategy: {...1 keys}, ...(+7)}, copy_link_text: str(12)='推荐一部好书《十日终焉》', detail_opt_share_url: str(346), schema: str(50), share_url: str(413), sub_text: str(196), text: str(4)='十日终焉', unique_share_id: str(44)}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "book_info": {
   "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
   "author": "杀虫队队员",
   "book_id": "7143038691944959011",
   "book_name": "十日终焉",
   "book_short_name": "十日终焉",
   "book_type": "0",
   "category": "悬疑脑洞",
   "creation_status": "0",
   "duration": "699407.286",
   "first_online_time": "{\"507386\":1741789248,\"507427\":1741789248,\"3040\":1681192343,\"1112\":1693464339,\"8661\":1681192343,\"8662\":1663118444,\"35\":1663118444,\"426946\":1736164446,\"8704\":1747218008,\"13\":1663118444,\"2503\":1663118444,\"638505\":1724762153,\"6589\":1677067300,\"1128\":1663118444,\"8703\":1744967406,\"596084\":1714101113,\"1967\":1663118444,\"482431\":1796019656,\"2329\":1663118444,\"510893\":1689659587}",
   "genre": "0",
   "op_tag": "2863,1608,234,1114,502,933,962,535,883,1403,536,1118,968,245,303,871,235,346,2686,190,1582,2876,2448,984,1416,2885,900,418,218,861,873",
   "read_count": "1721190",
   "read_count_show_strategy": {
    "fallback_data": {
     "read_cnt_fallback_sub_text": "在读人数不足",
     "read_cnt_fallback_text": "潜力好书",
     "read_cnt_fallback_threshold": 1000
    }
   },
   "score": "9.9",
   "score_cnt": 0,
   "serial_count": 1496,
   "sub_genre": "1",
   "tags": "悬疑脑洞,推理",
   "thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=8ed66eb1&x-expires=1802272270&x-signature=oGiJKXV5sRQ0pOjZt7sJJLJdr6k%3D",
   "word_number": "3201288"
  },
  "copy_link_text": "推荐一部好书《十日终焉》",
  "detail_opt_share_url": "https://changdunovel.com/ug/pages/book-share?share_type=11&aid=1967&book_id=7143038691944959011&encrypt_did=MCMEDBceWdJTGg2ALX9k%2BAQBWAQQewXUeYYR4eknnQ9%2B%2FmnPPA%3D%3D&ver=v2&share_genre=read&user_id=&did=cfcd208495d565ef66e7dff9f98764da&entrance=&zlink=https%3A%2F%2Fzlink.fqnovel.com%2FdhVGe&gd_label=click_schema_lhft_share_novelapp_android",
  "schema": "dragon1967://bookDetail?bookId=7143038691944959011",
  "share_url": "https://changdunovel.com/wap/share-v2.html?aid=1967&book_id=7143038691944959011&share_type=0&share_code=lSqTDN0JVaTgvhRcMhDRII24DhP9eHRpFD6A-PRpLPA=&uid=cfcd208495d565ef66e7dff9f98764da&share_id=_xre5N83Ffl5z_5fOorPQDfxcGtHfFbxePlkCfVFLl8=&use_open_launch_app=1&user_id=&did=cfcd208495d565ef66e7dff9f98764da&entrance=&zlink=https%3A%2F%2Fzlink.fqnovel.com%2FdhVGe&gd_label=click_schema_lhft_share_novelapp_android",
  "sub_text": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
  "text": "十日终焉",
  "unique_share_id": "_xre5N83Ffl5z_5fOorPQDfxcGtHfFbxePlkCfVFLl8="
 },
 "message": "success"
}
```

### `share_short_url` — 分享短链

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少target参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.04s | 响应 114 B
- 说明：`ERROR: 缺少target参数`

### `full` — 正文(单章, DH+AES)

- 入参：`{"book_id": "7143038691944959011", "item_ids": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少必要参数: book_id`
- 结果：**ok** | code=`0` | message=`None` | 耗时 1.50s | 响应 6435 B
- 结构：`{item_infos: {7173216089122439711: {...10 keys}}, time_point_infos: {}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "item_infos": {
   "7173216089122439711": {
    "can_jump_reader": false,
    "code": 0,
    "content": "一个老旧的钨丝灯被黑色的电线悬在屋子中央，闪烁着昏暗的光芒。\n静谧的气氛犹如墨汁滴入清水，正在房间内晕染蔓延。\n房间的正中央放着一张大圆桌，看起来已经斑驳不堪，桌子中央立着一尊小小的座钟，花纹十分繁复，此刻正滴答作响。\n而围绕桌子一周，坐着十个衣着各异的人，他们的衣服看起来有些破旧，面庞也沾染了不少灰尘。\n他们有的趴在桌面上，有的仰坐在椅子上，都沉沉地睡着。\n在这十人的身边，静静地站着一个戴着山羊头面具、身穿黑色西服的男人。\n他的目光从破旧的山羊头面具里穿出，饶有兴趣地盯着十个人。\n桌上的座钟响了起来，分针与时针同时指向了「十二」。\n房间之外很遥远的地方，传来了低沉的钟声。\n同一时刻，围坐在圆桌旁边的十个男男女女慢慢苏醒了。\n他们逐渐清醒之后，先是迷惘地看了看四周，又疑惑地看了看对方。\n看来谁都不记得自己为何出现在此处。\n“早安，九位。”山羊头率先说话了，“很高兴能在此与你们见面，你们已经在我面前沉睡了十二个小时了。”\n眼前这个男人的装扮实在是诡异，在昏暗的灯光下吓了众人一跳。\n他的面具仿佛是用真正的山羊头做成的，很多毛发已经发黄变黑，打结粘在了一起。\n山羊面具的眼睛处挖了两个空洞，露出了他那狡黠的双眼。\n他的举手投足之间不仅散发着山羊身上独有的膻腥味，更有一股隐隐的腐烂气息。\n一个纹着花臂的男人愣了几秒，才终于发现这件事情的不合理之处，带着犹豫开口问道山羊头：“你……是谁？”\n“相信你们都有这个疑问，那我就跟九位介绍一下。”山羊头高兴的挥舞起双手，看起来他早就准备好答案了。\n一位名叫齐夏的年轻人坐在距离山羊头最远的地方，他迅速打量了一下屋内的情况，片刻之后，神色就凝重了起来。\n奇怪，这个房间真是太奇怪了。\n这里没有门，四面都是墙。\n换句话说，这个屋子四周、屋顶和地板都是封闭的，偏偏在屋中央放着一张桌子。\n既然如此，他们是怎么来到这里的？\n难不成是先把人送过来，而后再砌成的墙吗？\n齐夏又看了看四周，这里不管是地板、墙面还是天花板，通通都有横竖交错的线条，这些线条将墙体和地面分成了许多大方格。\n另外让齐夏在意的一点，是那个山羊头口中所说的「九位」。\n坐在圆桌四周的无论怎么数都是十个人，加上山羊头自己，这屋里一共有十一个人。\n「九位」是什么意思？\n他伸手摸了摸自己的口袋，不出所料，手机早就被收走了。\n“不必跟我们介绍了。”一个清冷的女人开口对山羊头说道，“我劝你早点停止自己的行为，我怀疑你拘禁我们已经超过了二十四个小时，构成了「非法拘禁罪」，你现在所说的每一句话都会被记录下来，会形成对你不利的证词。”\n她一边说着话，一边嫌弃的搓弄着手臂上的灰尘，仿佛对于被囚禁来说，她更讨厌被弄脏。\n清冷女人的一番话确实让众人清醒不少，无论对方是谁，居然敢一个人绑架十个人，不论如何都已经触犯法律的底线了。\n“等等……”一个穿着白大褂的中年男人打断了众人的思路，他缓缓的看向那个清冷女人，开口问道，“我们都刚刚才醒过来，你怎么知道我们被囚禁了「二十四个小时」？”\n他的语气平稳而有力，但却一针见血。\n清冷女人不慌不忙地指了指桌面上的座钟，回答道：“这里的钟表指向十二点，可我有晚睡的习惯，我上一次在家中看表就已经十二点了，这说明我们被囚禁了至少十二小时。”\n她说完之后又用手指了指四周的墙面，继续说道：“你们也该发现了，这屋子里没有门，说明这个人为了让我们进到这个屋内费了一番功夫，他说我们已经沉睡了十二个小时，如今时钟再次指向十二点，说明至少转了两圈，所以我怀疑「超过二十四个小时」，有问题吗？”\n白大褂听完这个回答，冷冷的看了女人一眼，目光之中依然带着怀疑。\n毕竟在这种环境内，这个女人过于冷静了。\n正常人面对这种绑架行为，会冷静的说出她这番话吗？\n此时一个穿着黑色T恤的健壮年轻人开口问道：“山羊头，为什么这里有十个人，你却说有九个？”\n山羊头沉默着，并没有立刻回答。\n“冚家铲，我不管这里有几个人……”花臂男人骂了一声，一撑桌子想要站起身来，却发现自己的双腿瘫软使不上力气，于是只能继续指着山羊头说，“粉肠，我劝你识相点，你可能不知道惹了我有多么严重的后果，我真的会要了你的命。”\n此言一出，在座的男人们的表情都渐渐严肃了起来，这个时候确实需要有一个牵头人，如果能一起将这个山羊头制服，那情况还在控制中。\n可是众人却发现自己的双腿不知是被人注射了什么东西一样，此时完全使不上力。\n于是花臂男只能用语言威胁着山羊头，大声的叫骂着。\n齐夏没有开口，伸手微微抚摸着下巴，他盯着桌子上的座钟，若有所思。\n事情似乎没有想象中的那么简单。\n他知道山羊头所说的是「九个参与者」，如果这里有十个人的话，只能证明其中一人并不是参与者。\n那他是谁？\n这屋子里坐着六男四女，难道有一人是「绑架者」吗？\n山羊头不再言语，缓缓的来到齐夏身边，站到了一个年轻人身后。\n众人也跟着他的目光看去，才发现眼前的年轻人与在座的所有人都不同，他的脸上虽然也很脏，但却洋溢着一股幸福的微笑。\n山羊头将手掌缓缓的举起，放在了年轻人的后脑勺上。\n年轻人的笑容越发诡异，他神色激动看了众人一眼，看起来他早就知道了什么。\n只听一声闷响，羊头人把年轻人的头狠狠的撞在了桌面上。\n粉白色的东西如倾洒的颜料，霎时间在桌面上横向铺开，每个人的脸庞都溅到了血点。\n这个年轻人的头颅居然在桌面上被撞了个粉碎。\n房间外，再次响起了一阵遥远的钟声。\n齐夏离死者很近，他感觉到有一块不明物体粘到了自己的脸上，温热，黏腻。\n他自问自己的心理素质已经足够强大了，却没想到此刻也发起抖来。\n坐在死者右边的女生愣了三秒之后终于面容扭曲，放声尖叫。\n这声尖叫撕破了众人的心理防线。\n能够将人类最坚硬的头骨用手在桌面上撞碎，那个山羊头还是「人」吗？\n他瘦弱的身体为何可以爆发如此强大的力量？\n山羊头缓缓的开口说道：“之所以准备了十个人，是因为要用其中一人让你们安静下来。”",
    "content_md5": "77d54344725b89fd1e3856929610d753",
    "crypt_status": 1,
    "item_status": 0,
    "key": "Pd/mQ3nmzYpPURZSYjkodgWz+nycswrTP5wyR/3gjsyiRwlD0B4pGV4E49seq1nET2YQca1fsddBL+/b3vJLPlcRB5F6+89xZhZiSd0emIqLWsICTSMZD68LYPJwl/HxlqYNMJpaks8mVAzA33xto/Emk4gfG2jwXPzzeCKCkw1w/tySflHZ0xxX6rhL/ROwlG/2gV3Fbpl3INtgNGgnjT2rDabrevCb4XTdimHWgaL6AaNbdNA5SEVOPOPaEllH",
    "key_version": 0,
    "novel_data": {
     "abstract": "",
     "ad_free_show": "",
     "author": "",
     "ban_city": "",
     "book_id": "7143038691944959011",
     "book_name": "十日终焉",
     "category": "",
     "complete_category": "",
     "copyright_info": "",
     "create_time": "",
     "creation_status": "",
     "custom_total_price": "",
     "data_rate": "",
     "discount_custom_total_price": "",
     "free_status": "",
     "genre": "0",
     "genre_type": "0",
     "group_id": "7173216089122439711",
     "item_id": "7173216089122439711",
     "next_group_id": "",
     "next_item_id": "",
     "origin_chapter_title": "",
     "platform": "2",
     "pre_group_id": "",
     "pre_item_id": "",
     "read_count": "",
     "sale_status": "",
     "serial_count": "",
     "source": "番茄小说",
     "sub_abstract": "",
     "tags": "",
  ... (再 15 行，完整见 raw/full.json)
```

### `full` — 正文(两章批量)

- 入参：`{"book_id": "7143038691944959011", "item_ids": "7173216089122439711,7173217408294453791"}`
- 空参校验：`ERROR: 缺少必要参数: book_id`
- 结果：**ok** | code=`0` | message=`None` | 耗时 1.04s | 响应 12565 B
- 结构：`{item_infos: {7173216089122439711: {...10 keys}, 7173217408294453791: {...10 keys}}, time_point_infos: {}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "item_infos": {
   "7173216089122439711": {
    "can_jump_reader": false,
    "code": 0,
    "content": "一个老旧的钨丝灯被黑色的电线悬在屋子中央，闪烁着昏暗的光芒。\n静谧的气氛犹如墨汁滴入清水，正在房间内晕染蔓延。\n房间的正中央放着一张大圆桌，看起来已经斑驳不堪，桌子中央立着一尊小小的座钟，花纹十分繁复，此刻正滴答作响。\n而围绕桌子一周，坐着十个衣着各异的人，他们的衣服看起来有些破旧，面庞也沾染了不少灰尘。\n他们有的趴在桌面上，有的仰坐在椅子上，都沉沉地睡着。\n在这十人的身边，静静地站着一个戴着山羊头面具、身穿黑色西服的男人。\n他的目光从破旧的山羊头面具里穿出，饶有兴趣地盯着十个人。\n桌上的座钟响了起来，分针与时针同时指向了「十二」。\n房间之外很遥远的地方，传来了低沉的钟声。\n同一时刻，围坐在圆桌旁边的十个男男女女慢慢苏醒了。\n他们逐渐清醒之后，先是迷惘地看了看四周，又疑惑地看了看对方。\n看来谁都不记得自己为何出现在此处。\n“早安，九位。”山羊头率先说话了，“很高兴能在此与你们见面，你们已经在我面前沉睡了十二个小时了。”\n眼前这个男人的装扮实在是诡异，在昏暗的灯光下吓了众人一跳。\n他的面具仿佛是用真正的山羊头做成的，很多毛发已经发黄变黑，打结粘在了一起。\n山羊面具的眼睛处挖了两个空洞，露出了他那狡黠的双眼。\n他的举手投足之间不仅散发着山羊身上独有的膻腥味，更有一股隐隐的腐烂气息。\n一个纹着花臂的男人愣了几秒，才终于发现这件事情的不合理之处，带着犹豫开口问道山羊头：“你……是谁？”\n“相信你们都有这个疑问，那我就跟九位介绍一下。”山羊头高兴的挥舞起双手，看起来他早就准备好答案了。\n一位名叫齐夏的年轻人坐在距离山羊头最远的地方，他迅速打量了一下屋内的情况，片刻之后，神色就凝重了起来。\n奇怪，这个房间真是太奇怪了。\n这里没有门，四面都是墙。\n换句话说，这个屋子四周、屋顶和地板都是封闭的，偏偏在屋中央放着一张桌子。\n既然如此，他们是怎么来到这里的？\n难不成是先把人送过来，而后再砌成的墙吗？\n齐夏又看了看四周，这里不管是地板、墙面还是天花板，通通都有横竖交错的线条，这些线条将墙体和地面分成了许多大方格。\n另外让齐夏在意的一点，是那个山羊头口中所说的「九位」。\n坐在圆桌四周的无论怎么数都是十个人，加上山羊头自己，这屋里一共有十一个人。\n「九位」是什么意思？\n他伸手摸了摸自己的口袋，不出所料，手机早就被收走了。\n“不必跟我们介绍了。”一个清冷的女人开口对山羊头说道，“我劝你早点停止自己的行为，我怀疑你拘禁我们已经超过了二十四个小时，构成了「非法拘禁罪」，你现在所说的每一句话都会被记录下来，会形成对你不利的证词。”\n她一边说着话，一边嫌弃的搓弄着手臂上的灰尘，仿佛对于被囚禁来说，她更讨厌被弄脏。\n清冷女人的一番话确实让众人清醒不少，无论对方是谁，居然敢一个人绑架十个人，不论如何都已经触犯法律的底线了。\n“等等……”一个穿着白大褂的中年男人打断了众人的思路，他缓缓的看向那个清冷女人，开口问道，“我们都刚刚才醒过来，你怎么知道我们被囚禁了「二十四个小时」？”\n他的语气平稳而有力，但却一针见血。\n清冷女人不慌不忙地指了指桌面上的座钟，回答道：“这里的钟表指向十二点，可我有晚睡的习惯，我上一次在家中看表就已经十二点了，这说明我们被囚禁了至少十二小时。”\n她说完之后又用手指了指四周的墙面，继续说道：“你们也该发现了，这屋子里没有门，说明这个人为了让我们进到这个屋内费了一番功夫，他说我们已经沉睡了十二个小时，如今时钟再次指向十二点，说明至少转了两圈，所以我怀疑「超过二十四个小时」，有问题吗？”\n白大褂听完这个回答，冷冷的看了女人一眼，目光之中依然带着怀疑。\n毕竟在这种环境内，这个女人过于冷静了。\n正常人面对这种绑架行为，会冷静的说出她这番话吗？\n此时一个穿着黑色T恤的健壮年轻人开口问道：“山羊头，为什么这里有十个人，你却说有九个？”\n山羊头沉默着，并没有立刻回答。\n“冚家铲，我不管这里有几个人……”花臂男人骂了一声，一撑桌子想要站起身来，却发现自己的双腿瘫软使不上力气，于是只能继续指着山羊头说，“粉肠，我劝你识相点，你可能不知道惹了我有多么严重的后果，我真的会要了你的命。”\n此言一出，在座的男人们的表情都渐渐严肃了起来，这个时候确实需要有一个牵头人，如果能一起将这个山羊头制服，那情况还在控制中。\n可是众人却发现自己的双腿不知是被人注射了什么东西一样，此时完全使不上力。\n于是花臂男只能用语言威胁着山羊头，大声的叫骂着。\n齐夏没有开口，伸手微微抚摸着下巴，他盯着桌子上的座钟，若有所思。\n事情似乎没有想象中的那么简单。\n他知道山羊头所说的是「九个参与者」，如果这里有十个人的话，只能证明其中一人并不是参与者。\n那他是谁？\n这屋子里坐着六男四女，难道有一人是「绑架者」吗？\n山羊头不再言语，缓缓的来到齐夏身边，站到了一个年轻人身后。\n众人也跟着他的目光看去，才发现眼前的年轻人与在座的所有人都不同，他的脸上虽然也很脏，但却洋溢着一股幸福的微笑。\n山羊头将手掌缓缓的举起，放在了年轻人的后脑勺上。\n年轻人的笑容越发诡异，他神色激动看了众人一眼，看起来他早就知道了什么。\n只听一声闷响，羊头人把年轻人的头狠狠的撞在了桌面上。\n粉白色的东西如倾洒的颜料，霎时间在桌面上横向铺开，每个人的脸庞都溅到了血点。\n这个年轻人的头颅居然在桌面上被撞了个粉碎。\n房间外，再次响起了一阵遥远的钟声。\n齐夏离死者很近，他感觉到有一块不明物体粘到了自己的脸上，温热，黏腻。\n他自问自己的心理素质已经足够强大了，却没想到此刻也发起抖来。\n坐在死者右边的女生愣了三秒之后终于面容扭曲，放声尖叫。\n这声尖叫撕破了众人的心理防线。\n能够将人类最坚硬的头骨用手在桌面上撞碎，那个山羊头还是「人」吗？\n他瘦弱的身体为何可以爆发如此强大的力量？\n山羊头缓缓的开口说道：“之所以准备了十个人，是因为要用其中一人让你们安静下来。”",
    "content_md5": "77d54344725b89fd1e3856929610d753",
    "crypt_status": 1,
    "item_status": 0,
    "key": "sWFcgbsibvSZUvgyZ3Ux/TwwKrN0+YY6w8Lqnf9BUY7H8sD121BFyxRe6+DIP6lh9JQw7/sIEtw2eWy36T13A300WdDtDRp//cO2+uka6YsXMHuGxFpxaFbV10kaNG9NJxngOJZDK9qWbia0+gZ5yNIXj8OsEfJwQ2Ozt0ZE0rlUjZYUc2yFcJduOqG3sIpvN5w1fs6EbYFzBDWQe8qsrScCtRk0BmAXJna8hnbZYt8/VcUu9cP/8woaXpetMvHZ",
    "key_version": 0,
    "novel_data": {
     "abstract": "",
     "ad_free_show": "",
     "author": "",
     "ban_city": "",
     "book_id": "7143038691944959011",
     "book_name": "十日终焉",
     "category": "",
     "complete_category": "",
     "copyright_info": "",
     "create_time": "",
     "creation_status": "",
     "custom_total_price": "",
     "data_rate": "",
     "discount_custom_total_price": "",
     "free_status": "",
     "genre": "0",
     "genre_type": "0",
     "group_id": "7173216089122439711",
     "item_id": "7173216089122439711",
     "next_group_id": "",
     "next_item_id": "",
     "origin_chapter_title": "",
     "platform": "2",
     "pre_group_id": "",
     "pre_item_id": "",
     "read_count": "",
     "sale_status": "",
     "serial_count": "",
     "source": "番茄小说",
     "sub_abstract": "",
     "tags": "",
  ... (再 65 行，完整见 raw/full.json)
```

### `content` — 正文(老batch路由)

- 入参：`{"item_ids": "7173216089122439711", "api_type": "batch"}`
- 空参校验：`ERROR: missing item_ids parameter`
- 结果：**api-error** | code=`110` | message=`ERROR` | 耗时 0.72s | 响应 168 B
- 结构：`{code: int, data: {}, message: str(5)='ERROR'}`
- 响应样例：

```json
{
 "code": 110,
 "data": {},
 "message": "ERROR"
}
```

### `content` — 正文(老full路由)

- 入参：`{"item_ids": "7173216089122439711", "api_type": "full"}`
- 空参校验：`ERROR: missing item_ids parameter`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.91s | 响应 27185 B
- 结构：`{author_speak: str(0)='', compress_status: int, content: str(3649), crypt_status: int, free_para_nums: int, key_version: int, novel_data: {abstract: str(196), ad_free_show: str(1)='0', add_bookshelf_count: str(1)='0', audio_thumb_uri: str(101), author: str(5)='杀虫队队员', author_modify_chapter_switch: str(1)='1', authorize_type: str(1)='1', ban_city: str(0)='', base_price: str(1)='0', benefit_time: str(1)='0', bind_author_ids: str(19)='6914903776998462727', bind_reputation_book_id: str(19)='7686464139262168126', book_flight_alias_name: str(4)='十日终焉', book_flight_alias_thumb: str(42), ...(+161)}, paragraphs_num: int, text_type: int, title: str(6)='第1章 空屋'}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "author_speak": "",
  "compress_status": 0,
  "content": "<?xml version=\"1.0\" encoding=\"utf-8\" standalone=\"no\"?> <!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.1//EN\" \"http://www.w3.org/TR/xhtml11/DTD/xhtml11.dtd\"><html><head></head><body><h1 class=\"chapterTitle1\" id=\"heading_id_2\" idx=\"10000\">第1章 空屋</h1><p idx=\"0\">一个老旧的钨丝灯被黑色的电线悬在屋子中央，闪烁着昏暗的光芒。</p><p idx=\"1\">静谧的气氛犹如墨汁滴入清水，正在房间内晕染蔓延。</p><p idx=\"2\">房间的正中央放着一张大圆桌，看起来已经斑驳不堪，桌子中央立着一尊小小的座钟，花纹十分繁复，此刻正滴答作响。</p><p idx=\"3\">而围绕桌子一周，坐着十个衣着各异的人，他们的衣服看起来有些破旧，面庞也沾染了不少灰尘。</p><p idx=\"4\">他们有的趴在桌面上，有的仰坐在椅子上，都沉沉地睡着。</p><p idx=\"5\">在这十人的身边，静静地站着一个戴着山羊头面具、身穿黑色西服的男人。</p><p idx=\"6\">他的目光从破旧的山羊头面具里穿出，饶有兴趣地盯着十个人。</p><p idx=\"7\">桌上的座钟响了起来，分针与时针同时指向了「十二」。</p><p idx=\"8\">房间之外很遥远的地方，传来了低沉的钟声。</p><p idx=\"9\">同一时刻，围坐在圆桌旁边的十个男男女女慢慢苏醒了。</p><p idx=\"10\">他们逐渐清醒之后，先是迷惘地看了看四周，又疑惑地看了看对方。</p><p idx=\"11\">看来谁都不记得自己为何出现在此处。</p><p idx=\"12\">“早安，九位。”山羊头率先说话了，“很高兴能在此与你们见面，你们已经在我面前沉睡了十二个小时了。”</p><p idx=\"13\">眼前这个男人的装扮实在是诡异，在昏暗的灯光下吓了众人一跳。</p><p idx=\"14\">他的面具仿佛是用真正的山羊头做成的，很多毛发已经发黄变黑，打结粘在了一起。</p><p idx=\"15\">山羊面具的眼睛处挖了两个空洞，露出了他那狡黠的双眼。</p><p idx=\"16\">他的举手投足之间不仅散发着山羊身上独有的膻腥味，更有一股隐隐的腐烂气息。</p><p idx=\"17\">一个纹着花臂的男人愣了几秒，才终于发现这件事情的不合理之处，带着犹豫开口问道山羊头：“你……是谁？”</p><p idx=\"18\">“相信你们都有这个疑问，那我就跟九位介绍一下。”山羊头高兴的挥舞起双手，看起来他早就准备好答案了。</p><p idx=\"19\">一位名叫齐夏的年轻人坐在距离山羊头最远的地方，他迅速打量了一下屋内的情况，片刻之后，神色就凝重了起来。</p><p idx=\"20\">奇怪，这个房间真是太奇怪了。</p><p idx=\"21\">这里没有门，四面都是墙。</p><p idx=\"22\">换句话说，这个屋子四周、屋顶和地板都是封闭的，偏偏在屋中央放着一张桌子。</p><p idx=\"23\">既然如此，他们是怎么来到这里的？</p><p idx=\"24\">难不成是先把人送过来，而后再砌成的墙吗？</p><p idx=\"25\">齐夏又看了看四周，这里不管是地板、墙面还是天花板，通通都有横竖交错的线条，这些线条将墙体和地面分成了许多大方格。</p><p idx=\"26\">另外让齐夏在意的一点，是那个山羊头口中所说的「九位」。</p><p idx=\"27\">坐在圆桌四周的无论怎么数都是十个人，加上山羊头自己，这屋里一共有十一个人。</p><p idx=\"28\">「九位」是什么意思？</p><p idx=\"29\">他伸手摸了摸自己的口袋，不出所料，手机早就被收走了。</p><p idx=\"30\">“不必跟我们介绍了。”一个清冷的女人开口对山羊头说道，“我劝你早点停止自己的行为，我怀疑你拘禁我们已经超过了二十四个小时，构成了「非法拘禁罪」，你现在所说的每一句话都会被记录下来，会形成对你不利的证词。”</p><p idx=\"31\">她一边说着话，一边嫌弃的搓弄着手臂上的灰尘，仿佛对于被囚禁来说，她更讨厌被弄脏。</p><p idx=\"32\">清冷女人的一番话确实让众人清醒不少，无论对方是谁，居然敢一个人绑架十个人，不论如何都已经触犯法律的底线了。</p><p idx=\"33\">“等等……”一个穿着白大褂的中年男人打断了众人的思路，他缓缓的看向那个清冷女人，开口问道，“我们都刚刚才醒过来，你怎么知道我们被囚禁了「二十四个小时」？”</p><p idx=\"34\">他的语气平稳而有力，但却一针见血。</p><p idx=\"35\">清冷女人不慌不忙地指了指桌面上的座钟，回答道：“这里的钟表指向十二点，可我有晚睡的习惯，我上一次在家中看表就已经十二点了，这说明我们被囚禁了至少十二小时。”</p><p idx=\"36\">她说完之后又用手指了指四周的墙面，继续说道：“你们也该发现了，这屋子里没有门，说明这个人为了让我们进到这个屋内费了一番功夫，他说我们已经沉睡了十二个小时，如今时钟再次指向十二点，说明至少转了两圈，所以我怀疑「超过二十四个小时」，有问题吗？”</p><p idx=\"37\">白大褂听完这个回答，冷冷的看了女人一眼，目光之中依然带着怀疑。</p><p idx=\"38\">毕竟在这种环境内，这个女人过于冷静了。</p><p idx=\"39\">正常人面对这种绑架行为，会冷静的说出她这番话吗？</p><p idx=\"40\">此时一个穿着黑色T恤的健壮年轻人开口问道：“山羊头，为什么这里有十个人，你却说有九个？”</p><p idx=\"41\">山羊头沉默着，并没有立刻回答。</p><p idx=\"42\">“冚家铲，我不管这里有几个人……”花臂男人骂了一声，一撑桌子想要站起身来，却发现自己的双腿瘫软使不上力气，于是只能继续指着山羊头说，“粉肠，我劝你识相点，你可能不知道惹了我有多么严重的后果，我真的会要了你的命。”</p><p idx=\"43\">此言一出，在座的男人们的表情都渐渐严肃了起来，这个时候确实需要有一个牵头人，如果能一起将这个山羊头制服，那情况还在控制中。</p><p idx=\"44\">可是众人却发现自己的双腿不知是被人注射了什么东西一样，此时完全使不上力。</p><p idx=\"45\">于是花臂男只能用语言威胁着山羊头，大声的叫骂着。</p><p idx=\"46\">齐夏没有开口，伸手微微抚摸着下巴，他盯着桌子上的座钟，若有所思。</p><p idx=\"47\">事情似乎没有想象中的那么简单。</p><p idx=\"48\">他知道山羊头所说的是「九个参与者」，如果这里有十个人的话，只能证明其中一人并不是参与者。</p><p idx=\"49\">那他是谁？</p><p idx=\"50\">这屋子里坐着六男四女，难道有一人是「绑架者」吗？</p><p idx=\"51\">山羊头不再言语，缓缓的来到齐夏身边，站到了一个年轻人身后。</p><p idx=\"52\">众人也跟着他的目光看去，才发现眼前的年轻人与在座的所有人都不同，他的脸上虽然也很脏，但却洋溢着一股幸福的微笑。</p><p idx=\"53\">山羊头将手掌缓缓的举起，放在了年轻人的后脑勺上。</p><p idx=\"54\">年轻人的笑容越发诡异，他神色激动看了众人一眼，看起来他早就知道了什么。</p><p idx=\"55\">只听一声闷响，羊头人把年轻人的头狠狠的撞在了桌面上。</p><p idx=\"56\">粉白色的东西如倾洒的颜料，霎时间在桌面上横向铺开，每个人的脸庞都溅到了血点。</p><p idx=\"57\">这个年轻人的头颅居然在桌面上被撞了个粉碎。</p><p idx=\"58\">房间外，再次响起了一阵遥远的钟声。</p><p idx=\"59\">齐夏离死者很近，他感觉到有一块不明物体粘到了自己的脸上，温热，黏腻。</p><p idx=\"60\">他自问自己的心理素质已经足够强大了，却没想到此刻也发起抖来。</p><p idx=\"61\">坐在死者右边的女生愣了三秒之后终于面容扭曲，放声尖叫。</p><p idx=\"62\">这声尖叫撕破了众人的心理防线。</p><p idx=\"63\">能够将人类最坚硬的头骨用手在桌面上撞碎，那个山羊头还是「人」吗？</p><p idx=\"64\">他瘦弱的身体为何可以爆发如此强大的力量？</p><p idx=\"65\">山羊头缓缓的开口说道：“之所以准备了十个人，是因为要用其中一人让你们安静下来。”</p></body></html>",
  "crypt_status": 0,
  "free_para_nums": 66,
  "key_version": 1306131447,
  "novel_data": {
   "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
   "ad_free_show": "0",
   "add_bookshelf_count": "0",
   "audio_thumb_uri": "https://p6-novel.byteimg.com/img/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-tt-cs0:440:440.image",
   "author": "杀虫队队员",
   "author_modify_chapter_switch": "1",
   "authorize_type": "1",
   "ban_city": "",
   "base_price": "0",
   "benefit_time": "0",
   "bind_author_ids": "6914903776998462727",
   "bind_reputation_book_id": "7686464139262168126",
   "book_flight_alias_name": "十日终焉",
   "book_flight_alias_thumb": "novel-pic/d1a75d07fc21307d13e3a993cacee019",
   "book_flight_version_id": "",
   "book_id": "7143038691944959011",
   "book_name": "十日终焉",
   "book_search_visible": "true",
   "book_short_name": "十日终焉",
   "book_type": "0",
   "category": "",
   "category_fm": "539,537,61",
   "category_v2": "[{\"ObjectId\":539,\"Dim\":10,\"Name\":\"悬疑脑洞\",\"ExternalDesc\":\"环环相扣挑战心理极限\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p6-novel.byteimg.com/novel-static/d14cd3808abd23dffdfad0c4a2eef714~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":true,\"OpUser\":\"ciry.wong\",\"CreateTime\":1652181351},{\"ObjectId\":61,\"Dim\":3,\"Name\":\"推理\",\"ExternalDesc\":\"真相只有一个\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/2558598f0c33850c2bdee82815b7d282~tplv-noop.image\\\",\\\"for_publication\\\":0}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"ciry.wong\",\"CreateTime\":1590395959},{\"ObjectId\":70,\"Dim\":3,\"Name\":\"无限流\",\"ExternalDesc\":\"无限闯关，下个任务是什么？\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"book_number\\\":12,\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/74f8f665d4a6bb45137369c3635ceb85~tplv-noop.image\\\",\\\"for_publication\\\":0}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"panghewen\",\"CreateTime\":1592808576},{\"ObjectId\":379,\"Dim\":10,\"Name\":\"求生\",\"ExternalDesc\":\"为了生存能做些什么？\",\"Gender\":1,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/ba0ffa205c6e37c151fc84fea7bf4deb~tplv-noop.image\\\"}\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"\",\"CreateTime\":1631763841},{\"ObjectId\":515,\"Dim\":10,\"Name\":\"末日求生\",\"ExternalDesc\":\"在恶劣环境中奋力崛起\",\"Gender\":1,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p3-novel.byteimg.com/novel-static/9b857be2a15cb10a66c23979ff6b7474~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"ciry.wong\",\"CreateTime\":1642597892},{\"ObjectId\":841,\"Dim\":10,\"Name\":\"群像\",\"ExternalDesc\":\"刻画每个有血有肉的灵魂\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":0,\\\"icon\\\":\\\"http://p6-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\",\\\"icon_male\\\":\\\"http://p3-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"liuyunqi.lyq\",\"CreateTime\":1686645841},{\"ObjectId\":537,\"Dim\":10,\"Name\":\"惊悚游戏\",\"ExternalDesc\":\"莫名进入惊悚游戏，还好我是主角\",\"Gender\":2,\"Status\":1,\"AppId\":1967,\"Extra\":\"{\\\"for_publication\\\":1,\\\"icon\\\":\\\"http://p6-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\",\\\"icon_male\\\":\\\"http://p6-novel.byteimg.com/novel-static/aa22096d37de265d87270e6bb13c8c82~tplv-noop.image\\\"}\",\"NameStarlingKey\":\"\",\"InExperiment\":false,\"MainCategory\":false,\"OpUser\":\"ciry.wong\",\"CreateTime\":1650973411}]",
   "category_v2_ids": "539,61,70,379,515,841,537",
   "chapter_audio_thumb_url": "https://p3-novel.byteimg.com/img/~tplv-tt-cs0:440:440.image",
   "chapter_thumb_uri": "",
   "chapter_thumb_url": "https://p6-novel.byteimg.com/origin/",
   "chapter_type": "0",
   "chapter_word_number": "2345",
   "color_audio_dominate": "#291914",
   "color_dominate": "",
   "color_most_popular": "",
   "commercial_operation_right": "0",
   "complete_category": "",
   "concern_id": "0",
  ... (再 147 行，完整见 raw/content.json)
```

### `manga` — 漫画管线(用小说item探)

- 入参：`{"item_ids": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少item_ids参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.80s | 响应 114 B
- 说明：`ERROR: parse upstream json: EOF while parsing a value at line 1 column 0`

### `book_reviews` — 书评

- 入参：`{"book_id": "7143038691944959011", "count": "2"}`
- 空参校验：`ERROR: 缺少参数: book_id 或 group_id 至少需要一个`
- 结果：**ok** | code=`0` | message=`请求成功` | 耗时 1.29s | 响应 15417 B
- 结构：`{common_list_info: {cursor: str(62), has_more: bool, log_extra: {...1 keys}, total: int}, data_list: [2] 首元素: {...2 keys}, extra: {book_info: {...21 keys}, filter_tag: [10] 首元素: {...2 keys}, score_cnt: int, score_text: str(9)='190.8万人点评'}}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "common_list_info": {
   "cursor": "{\"session_id\":\"20261212231116B5CB8C4C6F4FC2F7C156\",\"offset\":2}",
   "has_more": true,
   "log_extra": {
    "recommend_info": "{\"channel_id\":\"\",\"request_id\":\"20261212231116B5CB8C4C6F4FC2F7C156\"}"
   },
   "total": 443851
  },
  "data_list": [
   {
    "comment": {
     "comment_id": "7669423995826684734",
     "common": {
      "comment_type": 31,
      "content": {
       "image_data_list": {},
       "text": "我嘞个冯冯呀，牛逼克拉斯呀好吧，作者知不知道自己写的多好看，看完我家抑郁症孩子也不od了，也不割猪蹄了。。每天就想看200张这玩意牛逼克拉斯呀，豆包帮我生成作者比基尼照片，豆包告诉作者明天的体彩号码。作者超牛逼，os终于让我吃到好吃的了。必须狠狠好评，支持一波好吧，写的超牛逼都牛逼克拉斯，直接终结了比赛。牛而逼之好吧，ok呀我直接祝作者那个一一得一，二二得四，四四十六，七七四十九好吧。"
      },
      "content_type": 0,
      "create_timestamp": 1785678735,
      "group_id": "7143038691944959011",
      "service_id": 2,
      "status": 1,
      "user_info": {
       "base_info": {
        "couple_avatar": "",
        "description": "我喜欢你这句话很重要吗？我对路边的小猫也会讲",
        "encode_user_id": "#c1967_MTk2NzE5NjcxOTY3MTk2NzNCzW/Y4AHVxGdqzpR4tXiFjMhvgucYhuGpHdt7lrO3",
        "gender": 2,
        "is_ai_bot": false,
        "is_cancelled": false,
        "profile_gender": 2,
        "user_avatar": "http://p3-reading-sign.fqnovelpic.com/tos-cn-i-1yzifmftcy/c104d493a2174fe9a973c6853f37c9b9~tplv-s85hriknmn-jpeg-v1:144:0.heic?lk3s=9b9bd2b1&x-expires=1799606792&x-signature=2OIfucMauhqNBzu3hM9lWqcbGTA%3D",
        "user_id": "4312717219334151",
        "user_name": "就你一只猫"
       },
       "expand_extra": {},
       "user_id": "4312717219334151",
  ... (再 288 行，完整见 raw/book_reviews.json)
```

### `book_reviews` — 书评(按热度)

- 入参：`{"book_id": "7143038691944959011", "count": "2", "sort": "2"}`
- 空参校验：`ERROR: 缺少参数: book_id 或 group_id 至少需要一个`
- 结果：**api-error** | code=`103001` | message=`参数错误` | 耗时 0.72s | 响应 345 B
- 结构：`{BaseResp: {StatusCode: int, StatusMessage: str(13)='invalid param'}, code: int, data: {}, debug_info: str(21)='sort is not time_desc', log_id: str(34)='202612122311180FEB81CBF0E5F817D7F1', message: str(4)='参数错误'}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 103001,
  "StatusMessage": "invalid param"
 },
 "code": 103001,
 "data": {},
 "debug_info": "sort is not time_desc",
 "log_id": "202612122311180FEB81CBF0E5F817D7F1",
 "message": "参数错误"
}
```

### `idea_list` — 段评/想法

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少item_id参数`
- 结果：**ok** | code=`0` | message=`请求成功` | 耗时 0.77s | 响应 28795 B
- 结构：`{data: {0: {...6 keys}, 1: {...6 keys}, 10: {...6 keys}, 10000: {...6 keys}, 11: {...6 keys}, 12: {...6 keys}, 13: {...6 keys}, 14: {...6 keys}, 15: {...6 keys}, 16: {...6 keys}, 17: {...6 keys}, 18: {...6 keys}, 19: {...6 keys}, 2: {...6 keys}, ...(+53)}, item_version: str(0)=''}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "data": {
   "0": {
    "bubble_data": {
     "0": {
      "channel": 43,
      "count": 0
     },
     "1": {
      "channel": 0,
      "count": 108425
     },
     "3": {
      "channel": 0,
      "count": 108425
     }
    },
    "count": 108425,
    "hot": "0",
    "infos": [],
    "is_author_comment": true,
    "user_count": 0
   },
   "1": {
    "bubble_data": {
     "0": {
      "channel": 43,
      "count": 0
     },
     "1": {
      "channel": 0,
      "count": 5649
     },
     "3": {
      "channel": 0,
      "count": 5649
     }
    },
    "count": 5649,
  ... (再 1377 行，完整见 raw/idea_list.json)
```

### `comment_replies` — 评论回复

- 入参：`{"comment_id": "7669423995826684734"}`
- 空参校验：`ERROR: 缺少参数: comment_id / group_id / book_id 均为必填`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: 缺少参数: comment_id / group_id / book_id 均为必填`

### `chapter_summary` — 章节摘要

- 入参：`{"item_ids": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少item_ids参数`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.74s | 响应 619 B
- 结构：`{summary_item_data: [1] 首元素: {...3 keys}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "summary_item_data": [
   {
    "is_review": false,
    "item_id": "7173216089122439711",
    "summary": "一个老旧的钨丝灯被黑色的电线悬在屋子中央，闪烁着昏暗的光芒。静谧的气氛犹如墨汁滴入清水，正在房间内晕染蔓延。房间的正中央放着一张大圆桌，看起来已经斑驳不堪，桌子中央立着一尊小小的座钟，花纹十分繁复，此刻正滴答作响。而围绕桌子一周，坐着十个衣着各异的人，他们的衣服看起来有些破旧，面庞也沾染了不少灰尘。他们有的趴在桌面上，有的仰坐在椅子上，都沉沉地睡着。在这十人的身边，静静地站着一个戴着山羊头面具、身穿黑色西服的男人。他的目光从破旧的山羊头面具里穿出，饶有兴趣地盯着十个人。桌上的座钟响了起来，分针与时针同时指向了「十二」。房间之外很遥远的地方，传来了低沉的钟声。同一时刻，围坐在圆桌旁边的十个男男女女慢慢苏醒了。"
   }
  ]
 },
 "message": "SUCCESS"
}
```

### `book_comments_legacy` — 书评(legacy)

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少book_id参数`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.26s | 响应 173927 B
- 结构：`{book_info: null, book_name_limit_width: null, comment: [10] 首元素: {...42 keys}, comment_cnt: int, context: str(9)='190.8万人点评', filter_count: int, has_more: bool, highlight_tags: null, ignore_reader_info: null, next_offset: int, next_page_type: int, novel_topics: [], score_cnt: int, second_highlight_tags: null, ...(+4)}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "book_info": null,
  "book_name_limit_width": null,
  "comment": [
   {
    "addition_comment": null,
    "book_id": "7143038691944959011",
    "can_other_user_del": false,
    "can_share": true,
    "can_user_del": false,
    "cell_url": null,
    "comment_id": "7669423995826684734",
    "comment_schema": null,
    "comment_type": 0,
    "content_type": 0,
    "create_timestamp": 1785678735,
    "creator_id": "66292947550",
    "digg_count": 5048,
    "disagree_count": 0,
    "dislike_reason_list": [
     "与书无关",
     "复制粘贴",
     "骗赞灌水",
     "引战吐槽"
    ],
    "forwarded_count": 1,
    "from_douban": null,
    "group_id": "7143038691944959011",
    "has_author_digg": false,
    "has_reply": true,
    "item_clock_in_rank": null,
    "item_id": null,
    "level": 1,
    "listen_duration": 414388,
    "mark_id": "7487465064006434878",
    "novel_ab_status": null,
    "novel_not_out_show": null,
    "num_lines": null,
    "read_duration": 747287,
    "reply_count": 147,
    "reply_list": [
     {
      "book_id": "7143038691944959011",
  ... (再 3290 行，完整见 raw/book_comments_legacy.json)
```

### `playlet_comments` — 短剧评论

- 入参：`{"series_id": "7387309822351264830", "count": "2"}`
- 空参校验：`ERROR: 缺少series_id参数`
- 结果：**ok** | code=`0` | message=`请求成功` | 耗时 1.00s | 响应 13420 B
- 结构：`{common_list_info: {cursor: str(62), has_more: bool, log_extra: {...1 keys}, total: int}, data_list: [2] 首元素: {...2 keys}, extra: {book_info: {...21 keys}, can_comment_threshold: int, credibility_score: int, credibility_score_count: int, score_cnt: int}}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "common_list_info": {
   "cursor": "{\"session_id\":\"202612122311212F7E2A8DF252FB008F04\",\"offset\":2}",
   "has_more": true,
   "log_extra": {
    "recommend_info": "{\"channel_id\":\"\",\"request_id\":\"202612122311212F7E2A8DF252FB008F04\"}"
   },
   "total": 3929
  },
  "data_list": [
   {
    "comment": {
     "comment_id": "7565040502751281944",
     "common": {
      "comment_type": 20,
      "content": {
       "image_data_list": {},
       "text": "真的两个礼拜追了500多集, 睡觉前听, 开车时听, 吃饭时听, 反正没事就听。本来书就写得非常好, 配音做的非常入味。\n角色塑造很立体, 情节设计破朔迷离时而感动人心, 时而激情万丈。期待前期铺垫的角色后面再度出现, 比如韩蒙长官。\n顺便为简长生默哀三秒钟🤣"
      },
      "content_type": 0,
      "create_timestamp": 1761376771,
      "group_id": "7387309822351264830",
      "service_id": 2,
      "status": 1,
      "user_info": {
       "base_info": {
        "couple_avatar": "",
        "description": "",
        "encode_user_id": "#c1967_MTk2NzE5NjcxOTY3MTk2N2UPt0pcyY1S375v4ssQtDQkFYIi5tcq2P/9Aigi9wm9",
        "gender": 0,
        "is_ai_bot": false,
        "is_cancelled": false,
        "profile_gender": 0,
        "user_avatar": "https://p3-novel.byteimg.com/img/novel-static/7b92beed15144f519898bfe689051d51~tplv-1yzifmftcy-expand:200:0:0.heic",
        "user_id": "4022427994564253",
        "user_name": "Gordonljp"
       },
       "expand_extra": {},
       "user_id": "4022427994564253",
  ... (再 254 行，完整见 raw/playlet_comments.json)
```

### `playlet_hot_comments` — 短剧热评

- 入参：`{"series_id": "7387309822351264830"}`
- 空参校验：`ERROR: 缺少series_id参数`
- 结果：**ok** | code=`0` | message=`请求成功` | 耗时 0.77s | 响应 2068 B
- 结构：`{common_list_info: {cursor: str(0)='', has_more: bool, log_extra: {...1 keys}, total: int}, data_list: [1] 首元素: {...2 keys}, extra: {exposed_pos: int, hot_comment_show_offset_time: int, preset_text_map: {...0 keys}, user_preset_text_map: {...0 keys}}}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "common_list_info": {
   "cursor": "",
   "has_more": false,
   "log_extra": {
    "recommend_info": "{\"channel_id\":\"\",\"request_id\":\"2026121223112252D50F486CF72B12C277\"}"
   },
   "total": 0
  },
  "data_list": [
   {
    "comment": {
     "comment_id": "7548224501391819545",
     "common": {
      "comment_type": 0,
      "content": {
       "image_data_list": {},
       "text": "嘲\n鬼嘲深渊的猩红主宰，戏谑命运的无相之王。\n［息］\n叹咏毁灭的旷野歌者，拂散文明的尘埃巨龙。\n［忌\n求存相面的静谧猎手，拖拽生命的深海巨触。\n［无］\n无限因果的永恒终焉，同化存在的不灭无序。\n［愚］\n生灵进化的暗礁险滩，执掌感性的不朽意识。\n［寂］\n垂怜亡者的永续长风，安葬灵魂的幽碣石碑。\n［络］\n奇络泽地的控偶之神，牵丝断线的彼因此果。\n［思］\n长眠风暴的孤岛梦魇，思绪尽头的诡谲"
      },
      "content_type": 0,
      "create_timestamp": 1757464031,
      "group_id": "7387309822351264830",
      "service_id": 2,
      "status": 1,
      "user_info": {
       "base_info": {},
       "expand_extra": {},
       "user_id": "3305550480683443"
      }
     },
     "expand": {
      "book_id": "0",
      "common_stat": {},
      "creator_id": "0",
      "extra": {
       "comment_jump_schema": ""
      },
      "reply_show_count": 0,
      "reply_show_row": 0,
  ... (再 26 行，完整见 raw/playlet_hot_comments.json)
```

### `playlet_danmaku` — 短剧弹幕

- 入参：`{"vid": "7387309822351264830", "series_id": "7387309822351264830"}`
- 空参校验：`ERROR: 缺少vid参数`
- 结果：**ok** | code=`0` | message=`请求成功` | 耗时 0.73s | 响应 663 B
- 结构：`{common_list_info: {cursor: str(65), has_more: bool, log_extra: {...1 keys}, total: int}, data_list: [], extra: {next_query_danmaku_list_time: int}}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "common_list_info": {
   "cursor": "{\"start_offset_time\":0,\"end_offset_time\":30000,\"danmaku_count\":0}",
   "has_more": false,
   "log_extra": {
    "recommend_info": "{\"channel_id\":\"\",\"request_id\":\"\"}"
   },
   "total": 0
  },
  "data_list": [],
  "extra": {
   "next_query_danmaku_list_time": 30000
  }
 },
 "debug_info": "",
 "log_id": "20261212231123B3742A01E4C221039E3B",
 "message": "请求成功"
}
```

### `playlet_comment_replies` — 短剧回复

- 入参：`{"comment_id": "0"}`
- 空参校验：`ERROR: 缺少参数: comment_id / series_id 均为必填`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.02s | 响应 114 B
- 说明：`ERROR: 缺少参数: comment_id / series_id 均为必填`

### `playlet_comment_digg` — 短剧点赞

- 入参：`{"comment_id": "0"}`
- 空参校验：`ERROR: 缺少comment_id参数`
- 结果：**api-error** | code=`101030` | message=`发表失败，请登录后重新发表` | 耗时 0.72s | 响应 181 B
- 结构：`{code: int, data: null, message: str(13)='发表失败，请登录后重新发表'}`
- 响应样例：

```json
{
 "code": 101030,
 "data": null,
 "message": "发表失败，请登录后重新发表"
}
```

### `playlet_share` — 短剧分享

- 入参：`{"series_id": "7387309822351264830"}`
- 空参校验：`ERROR: 缺少group_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: 缺少group_id参数`

### `video` — 短剧视频模型

- 入参：`{"series_id": "7387309822351264830"}`
- 空参校验：`ERROR: 缺少video_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.02s | 响应 114 B
- 说明：`ERROR: 缺少video_id参数`

### `video_detail` — 短剧详情

- 入参：`{"series_id": "7387309822351264830"}`
- 空参校验：`ERROR: 缺少series_id参数`
- 结果：**ok** | code=`0` | message=`请求成功` | 耗时 1.82s | 响应 1137167 B
- 结构：`{video_data: {abstract_tags: [], age_gate_info: {...2 keys}, ai_usage_type: int, audit_status: int, category_schema: str(499), content_type: int, create_time: int, digg_cnt: int, disable_insert_ad: bool, download_config: {...1 keys}, duration: int, enable_vision_product: bool, episode: bool, episode_cnt: int, ...(+25)}, video_relate_book: {ShowInEpisodeIndex: [1] 首元素: int, book_info: {...9 keys}}}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "video_data": {
   "abstract_tags": [],
   "age_gate_info": {
    "age_gate": 0,
    "age_gate_map": ""
   },
   "ai_usage_type": 0,
   "audit_status": 1,
   "category_schema": "[{\"category_id\":1014,\"name\":\"都市高武\",\"schema\":\"dragon8662://search?source=2&directQueryWord=%E9%83%BD%E5%B8%82%E9%AB%98%E6%AD%A6&directSearchSourceId=clks_tag%2317970882852FBA5BD8%231014%23%23&client_extra=%7B%22last_feed_bookid%22%3A%227387309822351264830%22%7D\"},{\"category_id\":1,\"name\":\"都市\",\"schema\":\"dragon8662://search?source=2&directQueryWord=%E9%83%BD%E5%B8%82&directSearchSourceId=clks_tag%2317970882852FBA5BD8%231%23%23&client_extra=%7B%22last_feed_bookid%22%3A%227387309822351264830%22%7D\"}]",
   "content_type": 1,
   "create_time": 1719996097,
   "digg_cnt": 0,
   "disable_insert_ad": true,
   "download_config": {
    "can_download": false
   },
   "duration": 882155,
   "enable_vision_product": true,
   "episode": true,
   "episode_cnt": 1734,
   "episode_right_text": "更新至1734集",
   "episode_total_cnt": 1734,
   "followed": false,
   "followed_cnt": 461,
   "has_digg": false,
   "insert_ad_rit_type": 0,
   "rec_tags": [],
   "record_info": {
    "record_number": "",
    "show": true
   },
   "related_novel_book_id": 7276384138653862966,
   "secondary_infos": [],
   "series_color_hex": "#201018",
   "series_cover": "https://p3-reading-sign.fqnovelpic.com/novel-pic/71d279495c3aa82f7c17e7aff07179c8~tplv-81nmtwyey9-superreso-aifit:400:0.heic?lk3s=253f70db&x-expires=1802272285&x-signature=TTnbrazT8KR3J%2FTG%2FnhWDp2UYnc%3D",
   "series_id": 7387309822351264830,
   "series_id_str": "7387309822351264830",
   "series_intro": "【超精品有声剧】【每天6:00准时更新】赤色流星划过天际后，人类文明陷入停滞。 从那天起，人们再也无法制造一枚火箭，一颗核弹，一架飞机，一台汽车……近代科学堆砌而成的文明金字塔轰然坍塌，而灾难，远不止此。 灰色的世界随着赤色流星降临，像是镜面后的鬼魅倒影，将文明世界一点点拖入无序的深渊。 在这个时代，人命渺如尘埃； 在这个时代，人类灿若星辰。 大厦将倾，有人见一戏子屹立文明废墟之上，红帔似血，时笑时哭， 时代的帘幕在他身后缓缓打开，他张开双臂，对着累累众生轻声低语—— “好戏……开场。”",
  ... (再 27786 行，完整见 raw/video_detail.json)
```

### `pseries` — 短剧剧集

- 入参：`{"series_id": "7387309822351264830"}`
- 空参校验：`ERROR: 缺少pseries_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.02s | 响应 114 B
- 说明：`ERROR: 缺少pseries_id参数`

### `reader_video_match` — 视频匹配

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: book_id is required`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.02s | 响应 114 B
- 说明：`ERROR: book_id is required`

### `homepage_recommend` — 首页推荐

- 入参：`{}`
- 空参校验：`code=0 message=SUCCESS`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 2.42s | 响应 961856 B
- 结构：`{cold_start_info: {book_id: str(0)='', cold_start_attributes_user_tag: [1] 首元素: str(9)='kol_words', cold_start_strategy: str(0)='', kol_words_info: str(0)='', operation: str(0)='', start_type: str(0)=''}, order_data: {enable_self_sort: bool}, tab_index: int, tab_item: [11] 首元素: {...14 keys}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "cold_start_info": {
   "book_id": "",
   "cold_start_attributes_user_tag": [
    "kol_words"
   ],
   "cold_start_strategy": "",
   "kol_words_info": "",
   "operation": "",
   "start_type": ""
  },
  "order_data": {
   "enable_self_sort": false
  },
  "tab_index": 0,
  "tab_item": [
   {
    "biz_config_ctx_infos": "eyJtIjp7IjAiOiIzIiwiMSI6IjgyOTg3MjI3MzQwOGI4Y2YiLCIyIjoiMDA1NjJjYTA1NGU0MTJhNiIsIjMiOiJjMGI1Yjg5ODE4NWFkNjM3IiwiNCI6IjEyYWJlODAzMmViMDNmOWIiLCI1IjoiYjZiMTg0MDdmOTBkNjlmOCIsIjYiOiJhMWZhNTQ0NDI0NmVmMGQ4IiwiNyI6IjciLCI4IjoiMjEiLCI5IjoiMTgiLCJBIjoiNDIiLCJCIjoiMjIiLCJDIjoiMTMiLCJEIjoiMzYiLCJFIjoiMTMiLCJGIjoiMjMiLCJHIjoiMjMiLCJIIjoiMzIiLCJJIjoiOCIsImEiOiIxMiIsImIiOiIyMSIsImMiOiIyNyIsImQiOiI4OCIsImUiOiIzMiIsImYiOiIxMTkiLCJnIjoiNTEiLCJoIjoiOSIsImkiOiIxMiIsImoiOiIzNSIsImsiOiIyOCIsImwiOiIxOSIsIm0iOiIxNCIsIm4iOiIxMyIsIm8iOiIxMCIsInAiOiIyMSIsInEiOiI4MyIsInIiOiIxMTYiLCJzIjoiMTgiLCJ0IjoiMTI1IiwidSI6IjU0IiwidiI6Ijk4IiwidyI6IjEzIiwieCI6IjM0IiwieSI6IjEwOCIsInoiOiIyNyJ9fQ==",
    "bookstore_id": 6885253654144614408,
    "bottom_unlimited": true,
    "cell_data": [
     {
      "ai_search_placeholder": null,
      "algo": 101,
      "book_hot_content_data": null,
      "category_tag_ids": null,
      "cell_abstract": "",
      "cell_alias": "根据实时阅读热度排行",
      "cell_data": [
       {
        "ai_search_placeholder": null,
        "book_data": [
         {
          "abstract": "番茄小说进站必读爆款 | 爆款动漫《斩神》原著 | 中国网络文学影响力榜IP影响力 | 2023年度中国好小说\n你是否想过，在霓虹璀璨的都市之下，潜藏着来自古老神话的怪物？\n你是否想过，在那高悬于世人头顶的月亮之上，伫立着守望人间的神明？\n你是否想过，在人潮汹涌的现代城市之中，存在代替神明行走人间的超凡之人？\n人类统治的社会中，潜伏着无数诡异；\n在那些无人问津的生命禁区，居住着古老的神明。\n而属于大夏的神明，究竟去了何处？\n在这属于“人”的世界，“神秘”需要被肃清！",
          "all_bookshelf_count": "212769",
          "audio_thumb_uri": "https://p3-novel.byteimg.com/origin/novel-images/a8335ae24c76bef2cd356c7593b73dd0",
          "audio_thumb_url_hd": "https://p3-reading-sign.fqnovelpic.com/novel-images/a8335ae24c76bef2cd356c7593b73dd0~tplv-tt-cs0:620:620.image?lk3s=64477e16&x-expires=1802272290&x-signature=fqvwxRUcb4gZbiNfOsUDwVHHNhc%3D",
          "author": "三九音域",
          "authorize_type": "1",
          "book_abstract_v2": "番茄小说进站必读爆款 | 爆款动漫《斩神》原著 | 中国网络文学影响力榜IP影响力 | 2023年度中国好小说\n你是否想过，在霓虹璀璨的都市之下，潜藏着来自古老神话的怪物？\n你是否想过，在那高悬于世人头顶的月亮之上，伫立着守望人间的神明？\n你是否想过，在人潮汹涌的现代城市之中，存在代替神明行走人间的超凡之人？\n人类统治的社会中，潜伏着无数诡异；\n在那些无人问津的生命禁区，居住着古老的神明。\n而属于大夏的神明，究竟去了何处？\n在这属于“人”的世界，“神秘”需要被肃清！",
          "book_id": "6982529841564224526",
          "book_name": "我在精神病院学斩神",
          "book_short_name": "我在精神病院学斩神",
  ... (再 7136 行，完整见 raw/homepage_recommend.json)
```

### `channel_tabs` — 频道tab

- 入参：`{}`
- 空参校验：`code=0 message=SUCCESS`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 2.98s | 响应 1154765 B
- 结构：`{cold_start_info: {book_id: str(0)='', cold_start_attributes_user_tag: [1] 首元素: str(9)='kol_words', cold_start_strategy: str(0)='', kol_words_info: str(0)='', operation: str(0)='', start_type: str(0)=''}, tab_index: int, tab_item: [6] 首元素: {...11 keys}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "cold_start_info": {
   "book_id": "",
   "cold_start_attributes_user_tag": [
    "kol_words"
   ],
   "cold_start_strategy": "",
   "kol_words_info": "",
   "operation": "",
   "start_type": ""
  },
  "tab_index": 0,
  "tab_item": [
   {
    "bookstore_id": 7294257258253254693,
    "bottom_unlimited": true,
    "cell_data": [
     {
      "ai_search_placeholder": null,
      "book_hot_content_data": null,
      "category_tag_ids": null,
      "cell_data": [
       {
        "ai_search_placeholder": null,
        "book_hot_content_data": null,
        "category_tag_ids": null,
        "cell_extra_data": {
         "rec_filter_info": {
          "content_type": "VideoSeries",
          "filter_id_map": {
           "item_id": "7715133853794323480",
           "series_id": "7715133848593386521"
          },
          "rec_group_id": 7715133848593386521
         }
        },
        "cell_id": 0,
        "cell_item_source_info": {
         "item_source": 1
        },
        "cell_long_press_action": {
         "dislike_object_type": 10,
         "long_press_action_card_v2_type": 10,
  ... (再 18532 行，完整见 raw/channel_tabs.json)
```

### `series_feed` — feed流

- 入参：`{}`
- 空参校验：`ERROR: 缺少cell_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.04s | 响应 114 B
- 说明：`ERROR: 缺少cell_id参数`

### `series_related` — 系列相关

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少有效的series_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: 缺少有效的series_id参数`

### `author_info` — 作者信息

- 入参：`{"author_id": "66292947550"}`
- 空参校验：`ERROR: 缺少author_id参数`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.87s | 响应 6754 B
- 结构：`{author_book_info: [2] 首元素: {...32 keys}, author_book_num: int, author_desc: str(0)='', author_type: int, can_follow: bool, description: str(15)='心中有个世界，想带你们去看看。', encode_user_id: str(51), expand_user_avatar: str(198), fans_num: int, fans_schema: str(296), follow_schema: str(298), follow_user_num: int, gender: int, has_medal: bool, ...(+22)}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "author_book_info": [
   {
    "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
    "audio_thumb_uri": "https://p6-novel.byteimg.com/img/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-tt-cs0:440:440.image",
    "author": "杀虫队队员",
    "author_id": "6914903776998462727",
    "authorize_type": "1",
    "avatar_url": "",
    "book_id": "7143038691944959011",
    "book_name": "十日终焉",
    "book_short_name": "十日终焉",
    "book_type": "0",
    "category": "悬疑脑洞,推理",
    "category_schema": "",
    "color_dominate": "#580808",
    "creation_status": "0",
    "first_chapter_item_id": "7173216089122439711",
    "genre": "0",
    "genre_type": "0",
    "last_chapter_item_id": "7567314951392461374",
    "media_id": "1595739618619399",
    "platform": "2",
    "pure_category_tags": "",
    "read_cnt_text": "172.1万人在读",
    "read_count": "1721190",
    "score": "9.9",
    "show_vip_tag": null,
    "sub_title_extra_list": null,
    "tags": "悬疑脑洞,推理",
    "thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/d1a75d07fc21307d13e3a993cacee019~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=8ed66eb1&x-expires=1802272298&x-signature=QK3nr3J1hcQOACg3QRttPlag%2F2Q%3D",
    "tomato_book_status": "1",
    "top_right_icon": null,
    "visibility_info": "{\"1967\":{\"op_platform_visibility\":9223372036854775807,\"op_status\":1,\"copyright_status\":2,\"final_platform_visibility\":129151}}",
    "word_number": "3201288"
   },
   {
    "abstract": "（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n故事一登场就死于非命的杜羽，为了争取更好的投胎位置而替传说管理局打工，他的职责是回到各个偏离的传说中将剧情拉回正轨。\n没想到身为一个凡人的杜羽，第一次接到的任务就是超甲级难度的“羿射九日”。\n这一次的传说中大羿只是一介凡人，而杜羽身为一个凡人，要怎么帮另一个凡人射下九个太阳呢……",
    "audio_thumb_uri": "https://p6-novel.byteimg.com/origin/novel-static/618513c6125a45832242467c061eafd8",
    "author": "杀虫队队员",
    "author_id": "6914903776998462727",
    "authorize_type": "1",
    "avatar_url": "",
  ... (再 90 行，完整见 raw/author_info.json)
```

### `author_bookshelf` — 作者书架

- 入参：`{"user_id": "66292947550"}`
- 空参校验：`ERROR: 缺少author_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.05s | 响应 114 B
- 说明：`ERROR: 缺少author_id参数`

### `rank_data` — 榜单

- 入参：`{}`
- 空参校验：`ERROR: 缺少rank_id参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.04s | 响应 114 B
- 说明：`ERROR: 缺少rank_id参数`

### `tones` — 音色列表

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少book_id参数`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.98s | 响应 14228 B
- 结构：`{audio_tones: [2] 首元素: {...3 keys}, book_infos: [3] 首元素: {...70 keys}, ignore_audio_guide: bool, novel_book_status: int, offline_tts_tones: [4] 首元素: {...4 keys}, recommend_tone: int, relate_novel_bookid: int, relate_novel_bookid_str: str(19)='7143038691944959011', req_book_genre_type: int, tone_decision_info: {force_tones: null, global_tone_id: int, multi_tone_default_tones: null, multi_tone_force_tones: null, parent_global_tone_id: int, single_tone_default_tones: null, single_tone_force_tones: null}, tts_tones: [11] 首元素: {...8 keys}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "audio_tones": [
   {
    "abook_id": 7281195245084691518,
    "icon_url": "https://lf3-reading.fqnovelstatic.com/obj/novel-common/img_5%E7%9C%9F%E4%BA%BA%E9%9F%B3.png",
    "title": "主播：辰羽、猛虎刘、抛耳酱、小k、倾夏、朔小踹、猫不易、犸塔塔、朝阳、巴赫、蔡二狗、带轮儿、梦婷、一千、福根摩里曼、清殇"
   },
   {
    "abook_id": 7650508400509340734,
    "icon_url": "https://lf3-reading.fqnovelstatic.com/obj/novel-common/img_5%E7%9C%9F%E4%BA%BA%E9%9F%B3.png",
    "title": "主播：声娱视界"
   }
  ],
  "book_infos": [
   {
    "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
    "ai_video_aspect_ratio": 1.3333333333333333,
    "audio_thumb_uri": "https://p6-novel.byteimg.com/img/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-tt-cs0:440:440.image",
    "author": "杀虫队队员",
    "authorize_type": "1",
    "book_id": "7143038691944959011",
    "book_name": "十日终焉",
    "book_short_name": "十日终焉",
    "book_type": "0",
    "color_audio_dominate": "#291914",
    "color_dominate": "#580808",
    "copyright_info": "版权信息：本书的数字版权由 番茄小说 提供并授权发行，如有任何疑问，请通过“我的-意见反馈”告知我们",
    "create_time": "2022-09-14T09:18:16+08:00",
    "creation_status": "0",
    "data_rate": "",
    "exclusive": "1",
    "first_chapter_group_id": "7173216089122439711",
    "first_chapter_item_id": "7173216089122439711",
    "first_chapter_title": "第1章 空屋",
    "first_online_time": "{\"507386\":1741789248,\"507427\":1741789248,\"3040\":1681192343,\"1112\":1693464339,\"8661\":1681192343,\"8662\":1663118444,\"35\":1663118444,\"426946\":1736164446,\"8704\":1747218008,\"13\":1663118444,\"2503\":1663118444,\"638505\":1724762153,\"6589\":1677067300,\"1128\":1663118444,\"8703\":1744967406,\"596084\":1714101113,\"1967\":1663118444,\"482431\":1796019656,\"2329\":1663118444,\"510893\":1689659587}",
    "flight_user_selected": "0",
    "gender": "1",
    "genre": "0",
    "genre_type": "0",
    "horiz_thumb_url": "https://p6-tt.bytecdn.cn/~tplv-shrink:640:0.image",
    "is_ebook": "1",
    "keep_publish_days": "1",
    "last_chapter_group_id": "7567314951392461374",
  ... (再 297 行，完整见 raw/tones.json)
```

### `audio_book_detail` — 有声书详情

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 缺少book_id参数`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.92s | 响应 22900 B
- 结构：`{abstract: str(196), ad_free_show: str(1)='0', add_bookshelf_count: str(1)='0', add_shelf_count_14d: str(6)='201958', all_bookshelf_count: str(6)='201958', audio_thumb_uri: str(185), audio_thumb_url_hd: str(189), author: str(5)='杀虫队队员', author_id: str(21)='2_6914903776998462727', author_info: {author_role: str(0)='', can_follow: bool, description: str(12)='关注我，掌握书籍最新动态', encode_user_id: str(51), expand_user_avatar: str(199), fans_schema: str(284), follow_schema: str(286), gender: int, has_medal: bool, is_author: bool, is_cancelled: bool, is_official_cert: bool, is_vip: bool, profile_gender: int, ...(+6)}, author_modify_chapter_switch: str(1)='1', authorize_type: str(1)='1', avatar_url: str(0)='', base_price: str(1)='0', ...(+186)}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
  "ad_free_show": "0",
  "add_bookshelf_count": "0",
  "add_shelf_count_14d": "201958",
  "all_bookshelf_count": "201958",
  "audio_thumb_uri": "https://p3-reading-sign.fqnovelpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-tt-cs0:440:440.image?lk3s=45961287&x-expires=1804864300&x-signature=g0SggTJQonkAxQrzHgkZGjLHxyY%3D",
  "audio_thumb_url_hd": "https://p3-reading-sign.fqnovelpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-tt-cs0:620:620.image?lk3s=45961287&x-expires=1804864300&x-signature=0wGUVxe%2FBv2G1TPYa2%2BtlajBmh8%3D",
  "author": "杀虫队队员",
  "author_id": "2_6914903776998462727",
  "author_info": {
   "author_role": "",
   "can_follow": true,
   "description": "关注我，掌握书籍最新动态",
   "encode_user_id": "#c1967_MTk2NzE5NjcxOTY3MTk2Nw0mQU93XPThd4mLsdjxJ7k=",
   "expand_user_avatar": "https://p3-reading-sign.fqnovelpic.com/tos-cn-i-1yzifmftcy/68ee73e83ae84b3d90e7110d422a9874~tplv-s85hriknmn-jpeg.jpeg?lk3s=45961287&x-expires=1799598898&x-signature=4X%2FiSJppdM5sfQieeM6CH8av%2FYY%3D",
   "fans_schema": "dragon1967://webview?loadingButHideByFront=1&hideNavigationBar=1&bounceDisable=1&hideStatusBar=1&url=https%3A%2F%2Freading.snssdk.com%2Freading_offline%2Fdrweb_community%2Fpage%2Fuser-social.html%3Ftab%3Dfans%26user_id%3D%252523c1967_jLXCl8xId1htYRIcbYzu8aKSNKfk8TJn243cVLojurI%25253D",
   "follow_schema": "dragon1967://webview?loadingButHideByFront=1&hideNavigationBar=1&bounceDisable=1&hideStatusBar=1&url=https%3A%2F%2Freading.snssdk.com%2Freading_offline%2Fdrweb_community%2Fpage%2Fuser-social.html%3Ftab%3Dfollow%26user_id%3D%252523c1967_jLXCl8xId1htYRIcbYzu8aKSNKfk8TJn243cVLojurI%25253D",
   "gender": 1,
   "has_medal": false,
   "is_author": true,
   "is_cancelled": false,
   "is_official_cert": false,
   "is_vip": false,
   "profile_gender": 1,
   "relation_type": 1,
   "ugc_read_book_count": 56,
   "user_avatar": "https://p3-reading-sign.fqnovelpic.com/tos-cn-i-1yzifmftcy/68ee73e83ae84b3d90e7110d422a9874~tplv-s85hriknmn-jpeg-v1:144:0.jpeg?lk3s=45961287&x-expires=1799598898&x-signature=%2FtnwmYJgLcsSVtb6jYjP1DJwnzU%3D",
   "user_id": "66292947550",
   "user_name": "杀虫队队员",
   "user_type": 12
  },
  "author_modify_chapter_switch": "1",
  "authorize_type": "1",
  "avatar_url": "",
  "base_price": "0",
  "benefit_time": "0",
  "bind_author_ids": "6914903776998462727",
  "bind_reputation_book_id": "7686464139262168126",
  "book_abstract_v2": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
  "book_flight_alias_name": "十日终焉",
  "book_flight_alias_thumb": "novel-pic/d1a75d07fc21307d13e3a993cacee019",
  "book_flight_version_id": "",
  ... (再 202 行，完整见 raw/audio_book_detail.json)
```

### `audio_chapter_info` — 有声章节

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少参数: book_id / chapter_id 均为必填`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: 缺少参数: book_id / chapter_id 均为必填`

### `audio_play` — 音频播放

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少参数: item_ids / book_id 均为必填`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: 缺少参数: item_ids / book_id 均为必填`

### `audio_timepoint` — 音频时间点

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少参数: book_id / item_id 均为必填`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: 缺少参数: book_id / item_id 均为必填`

### `audio_timeline` — 音频时间轴

- 入参：`{"item_id": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少item_id参数`
- 结果：**api-error** | code=`1301008` | message=`no available speech text` | 耗时 1.13s | 响应 266 B
- 结构：`{code: int, data: {speech_text: str(0)=''}, log_id: str(34)='20261212231142F3F2A7110483E9EEA876', message: str(24)='no available speech text'}`
- 响应样例：

```json
{
 "code": 1301008,
 "data": {
  "speech_text": ""
 },
 "log_id": "20261212231142F3F2A7110483E9EEA876",
 "message": "no available speech text"
}
```

### `wkcontent` — 语音文本(wk)

- 入参：`{"item_ids": "7173216089122439711"}`
- 空参校验：`ERROR: 缺少item_ids参数`
- 结果：**api-error** | code=`1301008` | message=`no available speech text` | 耗时 0.80s | 响应 266 B
- 结构：`{code: int, data: {speech_text: str(0)=''}, log_id: str(34)='202612122311437A6F2B3D688DA03A866B', message: str(24)='no available speech text'}`
- 响应样例：

```json
{
 "code": 1301008,
 "data": {
  "speech_text": ""
 },
 "log_id": "202612122311437A6F2B3D688DA03A866B",
 "message": "no available speech text"
}
```

### `community_topic` — 社区话题

- 入参：`{"topic_type": "1"}`
- 空参校验：`ERROR: 无效话题编号`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.04s | 响应 114 B
- 说明：`ERROR: 无效话题编号`

### `toutiao` — 头条号

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: 请提供 item_ids 参数`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.04s | 响应 114 B
- 说明：`ERROR: 请提供 item_ids 参数`

### `shuqi_search` — 书旗搜索

- 入参：`{"query": "诡舍"}`
- 空参校验：`ERROR: missing key parameter`
- 结果：**api-error** | code=`None` | message=`None` | 耗时 2.04s | 响应 15118 B
- 结构：`{data: [30] 首元素: {...11 keys}, source: str(5)='shuqi'}`
- 响应样例：

```json
{
 "data": [
  {
   "author": "华语音乐",
   "bookId": "9416032",
   "bookUrl": "/sqbook/9416032",
   "coverUrl": "http://img-tailor.11222.cn/bcv/big/202608250257409202.jpg",
   "intro": "遇到一个喜欢的不容易，经营一段感情更是不易。所以，很多人即便在错的时间，遇到了错的人，也不愿意放手。喜欢一个人需要勇气，离开一个人更需要勇气。相爱不难，相守不易。不合适的两个人，需要懂得“断舍离”。",
   "kind": "",
   "lastChapter": "",
   "name": "舍",
   "source": "shuqi",
   "status": "连载",
   "wordCount": ""
  },
  {
   "author": "江南道长",
   "bookId": "8366490",
   "bookUrl": "/sqbook/8366490",
   "coverUrl": "http://img-tailor.11222.cn/bcv/big/1139468366490_sa.jpg",
   "intro": "我爷爷是个纹身师，但他纹的东西很邪门……",
   "kind": "道术,异士奇人",
   "lastChapter": "",
   "name": "诡纹",
   "source": "shuqi",
   "status": "完结",
   "wordCount": "391.9万字"
  },
  {
   "author": "玻璃咸鱼",
   "bookId": "8649950",
   "bookUrl": "/sqbook/8649950",
   "coverUrl": "http://img-tailor.11222.cn/bcv/big/1120888649950_sa.jpg",
   "intro": "许意成为璇玑门大师姐的前一晚做了一个梦，梦里自己因为嫉妒新来的小师妹，恶事做尽，最后落了一个挫骨扬灰的下场。 眼看着即将就是小师妹入门的日子，她眼一闭，牙一咬，带着所有家当出门避难，只是没想到她刚出宗门就掉进了一个秘境，被困在其中两百年。 两百年后，她终于从秘境中逃脱后，她震惊地发现外界已经过了两千年，而小师妹早已飞升，她摇身一变成了璇玑门师祖......",
   "kind": "",
   "lastChapter": "",
   "name": "女配修仙：从当宗门师祖做起！",
   "source": "shuqi",
   "status": "",
   "wordCount": ""
  },
  {
   "author": "33度",
   "bookId": "8962958",
   "bookUrl": "/sqbook/8962958",
  ... (再 350 行，完整见 raw/shuqi_search.json)
```

### `shuqi_book` — 书旗书籍

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: missing book_id parameter`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.79s | 响应 114 B
- 说明：`ERROR: shuqi titlepage empty for book 7143038691944959011: internal error`

### `shuqi_toc` — 书旗目录

- 入参：`{"book_id": "7143038691944959011"}`
- 空参校验：`ERROR: missing book_id parameter`
- 结果：**fail** | code=`None` | message=`None` | 耗时 1.84s | 响应 114 B
- 说明：`ERROR: shuqi toc probe found no first chapter for book 7143038691944959011`

### `shuqi_chapter` — 书旗章节

- 入参：`{"book_id": "7143038691944959011", "item_id": "7173216089122439711"}`
- 空参校验：`ERROR: missing book_id parameter`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s | 响应 114 B
- 说明：`ERROR: missing chapter_id parameter`

### `book_full` — 全书(单次调用)

- 入参：`{"book_id": "7276384138653862966", "out_dir": "/tmp/probe_out"}`
- 空参校验：`ERROR: 缺少 book_id 参数`
- 结果：**ok** | code=`0` | message=`None` | 耗时 3.40s | 响应 377 B
- 结构：`{book_id: str(19)='7276384138653862966', book_name: str(5)='我不是戏神', code: int, json_path: null, max_per_call: int, mget_calls: int, total_chapters: int, total_chars: int, txt_path: str(38)='/tmp/probe_out/7276384138653862966.txt', with_content: int}`
- 响应样例：

```json
{
 "book_id": "7276384138653862966",
 "book_name": "我不是戏神",
 "code": 0,
 "json_path": null,
 "max_per_call": 3000,
 "mget_calls": 1,
 "total_chapters": 1928,
 "total_chars": 0,
 "txt_path": "/tmp/probe_out/7276384138653862966.txt",
 "with_content": 0
}
```


## 3. 逐端点详述（第二轮：按第一轮暴露的真实参数名补齐）

### `novel_detail` — 详情(ugc, post_id 通道)

- 入参：`{"post_id": "7143038691944959011"}`
- 结果：**api-error** | code=`101031` | message=`该帖子已被删除` | 耗时 1.26s
- 结构：`null`
- 响应样例：

```json
{
 "code": 101031,
 "data": null,
 "message": "该帖子已被删除"
}
```

### `forum_id` — 书圈id(book_id+item_id)

- 入参：`{"book_id": "7143038691944959011", "item_id": "7173216089122439711"}`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.03s
- 说明：`ERROR: 缺少参数: author_user_id / book_id / item_id 均为必填`

### `item_info` — 章节信息(item_ids)

- 入参：`{"item_ids": "7173216089122439711"}`
- 结果：**ok** | code=`0` | message=`success` | 耗时 1.10s
- 结构：`[1] 首元素: {abstract: str(196), ad_free_show: str(1)='0', add_bookshelf_count: str(1)='0', audit_status: str(1)='1', author: str(5)='杀虫队队员', author_modify_chapter_switch: str(1)='1', authorize_type: str(1)='1', ban_city: str(0)='', base_price: str(1)='0', benefit_time: str(1)='0', bind_author_ids: str(19)='6914903776998462727', bind_reputation_book_id: str(19)='7686464139262168126', book_flight_alias_name: str(4)='十日终焉', book_flight_alias_thumb: str(42), ...(+151)}`
- 响应样例：

```json
{
 "code": 0,
 "data": [
  {
   "abstract": "24年番茄年度巅峰榜TOP1 | 2024 年度“中国网络文学影响力榜” | 2024 年度“中国好小说”奖 | 出版销售量超200万册\n（不后宫，不套路，不无敌，不系统，不无脑，不爽文，介意者慎入。）\n当我以为这只是寻常的一天时，却发现自己被捉到了终焉之地。\n当我以为只需要不断的参加死亡游戏就可以逃脱时，却发现众人开始觉醒超自然之力。\n当我以为这里是「造神之地」时，一切却又奔着湮灭走去。",
   "ad_free_show": "0",
   "add_bookshelf_count": "0",
   "audit_status": "1",
   "author": "杀虫队队员",
   "author_modify_chapter_switch": "1",
   "authorize_type": "1",
   "ban_city": "",
   "base_price": "0",
   "benefit_time": "0",
   "bind_author_ids": "6914903776998462727",
   "bind_reputation_book_id": "7686464139262168126",
   "book_flight_alias_name": "十日终焉",
   "book_flight_alias_thumb": "novel-pic/d1a75d07fc21307d13e3a993cacee019",
   "book_flight_version_id": "",
   "book_id": "7143038691944959011",
   "book_name": "十日终焉",
   "book_short_name": "十日终焉",
   "category": "",
   "category_fm": "539,537,61",
   "category_v2": "",
   "category_v2_ids": "539,61,70,379,515,841,537",
   "chapter_audio_thumb_url": "",
   "chapter_thumb_uri": "",
   "chapter_thumb_url": "",
   "chapter_type": "0",
   "chapter_word_number": "2345",
   "color_audio_dominate": "#291914",
   "color_dominate": "#181010",
   "color_most_popular": "#100808",
   "commercial_operation_right": "0",
   "complete_category": "",
   "concern_id": "0",
   "content_chapter_number": "940",
   "content_source": "1",
   "contract_authorize": "{\"3040\":{\"tts_authorize\":1,\"tts_distribution\":1},\"8661\":{\"tts_authorize\":1,\"tts_distribution\":1}}",
   "copyright_info": "版权信息：本书的数字版权由 番茄小说 提供并授权发行，如有任何疑问，请通过“我的-意见反馈”告知我们",
   "cot_value_crc": "2279991409,3760528573,3473118619,310022437,3468102397,568536160,4122349776,150933450,3229976168,987066470,1400888979,3842222846,2083228120,903004910,226622074,3863594123,4215374922,1469099791,4200442820,2926519410,1658482881,512730312,2960515861,2499433199,441272061,3526578361,837772367,1114073206,2066153257,1915382907,1274663102,2681923145,1938037440,705876721,1163983932,3443680693,3454549984,509401943,2735651437,941896424,2113600412,3686853442,784514804,3619707588,2813908807",
   "cover_primary_color": "#453C3B",
   "create_time": "2022-09-14T09:18:16+08:00",
   "creation_latest_finish_time": "1731048626",
  ... (再 129 行，完整见 raw/item_info.json)
```

### `share_short_url` — 分享短链(target)

- 入参：`{"target": "https://fanqienovel.com/page/7143038691944959011"}`
- 结果：**api-error** | code=`100103` | message=`参数无效` | 耗时 0.80s
- 结构：`null`
- 响应样例：

```json
{
 "code": 100103,
 "data": null,
 "message": "参数无效"
}
```

### `comment_replies` — 评论回复(comment_id+group_id)

- 入参：`{"comment_id": "7669423995826684734", "group_id": "7143038691944959011"}`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.05s
- 说明：`ERROR: 缺少参数: comment_id / group_id / book_id 均为必填`

### `playlet_comment_replies` — 短剧回复

- 入参：`{"comment_id": "7402061325025135641", "series_id": "7387309822351264830"}`
- 结果：**ok** | code=`0` | message=`请求成功` | 耗时 0.78s
- 结构：`{comment_list_info: {cursor: str(0)='', has_more: bool, total: int}, extra: {}, reply_list: []}`
- 响应样例：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "comment_list_info": {
   "cursor": "",
   "has_more": false,
   "total": 0
  },
  "extra": {},
  "reply_list": []
 },
 "debug_info": "",
 "log_id": "2026121223152663B59847148728CDAC62",
 "message": "请求成功"
}
```

### `playlet_share` — 短剧分享(group_id)

- 入参：`{"group_id": "7387309822351264830"}`
- 结果：**ok** | code=`0` | message=`success` | 耗时 0.80s
- 结构：`{book_info: {abstract: str(246), author: str(55), book_id: str(19)='7387309822351264830', book_name: str(5)='我不是戏神', book_short_name: str(0)='', book_type: str(1)='1', category: str(4)='都市高武', creation_status: str(1)='1', duration: str(9)='882155.25', first_online_time: str(239), genre: str(1)='4', op_tag: str(31)='2589,1582,967,2491,1131,418,534', read_count: str(6)='278070', read_count_show_strategy: {...1 keys}, ...(+7)}, extra: str(56), hongguo_has_landing_page: bool, poster_cover_url: str(213), schema: str(82), share_url: str(331), sub_text: str(10)='听说你书荒？戳这本！', text: str(5)='我不是戏神', unique_share_id: str(0)=''}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "book_info": {
   "abstract": "【超精品有声剧】【每天6:00准时更新】赤色流星划过天际后，人类文明陷入停滞。 从那天起，人们再也无法制造一枚火箭，一颗核弹，一架飞机，一台汽车……近代科学堆砌而成的文明金字塔轰然坍塌，而灾难，远不止此。 灰色的世界随着赤色流星降临，像是镜面后的鬼魅倒影，将文明世界一点点拖入无序的深渊。 在这个时代，人命渺如尘埃； 在这个时代，人类灿若星辰。 大厦将倾，有人见一戏子屹立文明废墟之上，红帔似血，时笑时哭， 时代的帘幕在他身后缓缓打开，他张开双臂，对着累累众生轻声低语—— “好戏……开场。”",
   "author": "三九音域（主播：导演：辰羽，旁白：孔天畅，主播：抛耳酱，萧翟，倾夏，子平，朝阳，李杨，蔡二狗，带轮儿，王草草）",
   "book_id": "7387309822351264830",
   "book_name": "我不是戏神",
   "book_short_name": "",
   "book_type": "1",
   "category": "都市高武",
   "creation_status": "1",
   "duration": "882155.25",
   "first_online_time": "{\"507427\":1723628655,\"6589\":1736924250,\"510893\":1723628594,\"35\":1723628594,\"596084\":1723628594,\"8662\":1742303394,\"8703\":1744708609,\"8661\":1723628594,\"3040\":1723628594,\"1967\":1723628594,\"2329\":1723628594,\"13\":1723628594,\"507386\":1723628655}",
   "genre": "4",
   "op_tag": "2589,1582,967,2491,1131,418,534",
   "read_count": "278070",
   "read_count_show_strategy": {
    "fallback_data": {
     "read_cnt_fallback_sub_text": "在读人数不足",
     "read_cnt_fallback_text": "潜力好书",
     "read_cnt_fallback_threshold": 1000
    }
   },
   "score": "9.5",
   "score_cnt": 0,
   "serial_count": 1734,
   "sub_genre": "",
   "tags": "都市高武,都市",
   "thumb_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/p2o99ffbfd13492eb9953715959db26ed9b~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=8ed66eb1&x-expires=1802272526&x-signature=%2BOQFepoMYU966L3khVNMY5C9QBs%3D",
   "word_number": "0"
  },
  "extra": "{\"category\":\"都市高武\",\"serialCount\":1734,\"duration\":882155}",
  "hongguo_has_landing_page": false,
  "poster_cover_url": "https://p3-reading-sign.fqnovelpic.com/novel-pic/p2o99ffbfd13492eb9953715959db26ed9b~tplv-snk2bdmkp8-superreso-double-rz:1200:0.image?lk3s=8ed66eb1&x-expires=1802272526&x-signature=%2BOQFepoMYU966L3khVNMY5C9QBs%3D",
  "schema": "dragon1967://videoDetail?video_series_id=7387309822351264830&vs_id_type=1&source=8",
  "share_url": "https://zlink.fqnovel.com/dhVGe?scheme=dragon1967%3A%2F%2FvideoDetail%3Fgd_label%3Dclick_schema_lhft_share_novelapp_android%26module_name%3Dshare%26needLaunchLog%3D1%26source%3D8%26video_series_id%3D7387309822351264830%26vs_id_type%3D1&use_open_launch_app_novel=1&use_open_launch_app=1&user_id=&did=cfcd208495d565ef66e7dff9f98764da",
  "sub_text": "听说你书荒？戳这本！",
  "text": "我不是戏神",
  "unique_share_id": ""
 },
 "message": "success"
}
```

### `video` — 短剧视频模型(video_id)

- 入参：`{"video_id": "7402061325025135641"}`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.78s
- 说明：`ERROR: parse upstream json: EOF while parsing a value at line 1 column 0`

### `pseries` — 短剧剧集(pseries_id)

- 入参：`{"pseries_id": "7387309822351264830"}`
- 结果：**fail** | code=`None` | message=`None` | 耗时 0.76s
- 说明：`ERROR: parse upstream json: EOF while parsing a value at line 1 column 0`

### `reader_video_match` — 视频匹配(book_id)

- 入参：`{"book_id": "7143038691944959011", "item_id": "7173216089122439711"}`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.84s
- 结构：`null`
- 响应样例：

```json
{
 "code": 0,
 "data": null,
 "message": "SUCCESS"
}
```

### `series_related` — 系列相关(series_id)

- 入参：`{"series_id": "7387309822351264830"}`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.90s
- 结构：`[]`
- 响应样例：

```json
{
 "code": 0,
 "data": [],
 "log_id": "20261212231530C8C75409B9CADAFEE004",
 "message": "SUCCESS"
}
```

### `author_bookshelf` — 作者书架(author_id)

- 入参：`{"author_id": "66292947550"}`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.22s
- 结构：`{bookshelf_tab: [5] 首元素: {...2 keys}, has_more: bool, items: [30] 首元素: {...3 keys}, style: int, total: int}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "bookshelf_tab": [
   {
    "count": 12,
    "tab_name": "精品小说"
   },
   {
    "count": 11,
    "tab_name": "文学经典"
   },
   {
    "count": 5,
    "tab_name": "都市高武"
   },
   {
    "count": 3,
    "tab_name": "科幻末世"
   },
   {
    "count": 3,
    "tab_name": "都市日常"
   }
  ],
  "has_more": true,
  "items": [
   {
    "book": {
     "abstract": "100场不同惊天骗局，揭示相似赤裸人性。\n从街头小骗到跨国巨坑，从亲情绑架到资本收割，贪、嗔、痴、妒，人性里的每一个弱点，都是骗子的狩猎场。\n你以为自己足够聪明？你以为骗局离你很远？\n翻开这本书，看清骗子的套路，读懂人性的深渊——因为你离上当，只差一次心动。",
     "audio_thumb_uri": "https://p6-novel.byteimg.com/origin/novel-static/3a76e14fbd642aaf4daeb99336287615",
     "author": "月有晴",
     "author_id": "7182843194772559160",
     "authorize_type": "1",
     "avatar_url": "",
     "book_id": "7622303219925928984",
     "book_name": "从百场骗局看懂人性",
     "book_type": "0",
     "category": "其他",
     "category_schema": "[{\"category_id\":31,\"name\":\"其他\",\"schema\":\"dragon1967://newCategoryDetail?id=31&name=其他&genre_type=0&gender=1&source=detail\"}]",
     "color_dominate": "#181010",
     "creation_status": "0",
     "first_chapter_item_id": "7622303419587379736",
     "genre": "0",
     "genre_type": "0",
  ... (再 2167 行，完整见 raw/author_bookshelf.json)
```

### `rank_data` — 榜单(rank_id=1)

- 入参：`{"rank_id": "1"}`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 1.09s
- 结构：`{biz_config_ctx_infos: str(664), cell_view: {ai_search_placeholder: null, book_hot_content_data: null, category_tag_ids: null, cell_id: int, cell_id_str: str(1)='1', cell_name: str(0)='', cell_operation_type: int, more_button_position: int, push_start_info: null, show_type: int, use_recommend: bool}, has_more: bool, next_offset: int, rank_version: str(0)='', session_id: str(34)='20261212231532B15D7D8C96DDC6163312', static_configs: {book_comment_group_0: {...1 keys}, book_comment_style_1: {...1 keys}, book_comment_style_1_to_detail: {...1 keys}, book_comment_style_2: {...1 keys}, double_row_short_play_v1: {...1 keys}, outbook_forum: {...1 keys}, outbook_forum_v3: {...1 keys}, paragraph_card_v667: {...1 keys}, publish_book_v0.0.1: {...1 keys}, publish_book_v0.0.2: {...1 keys}, publish_book_v0.0.3: {...1 keys}, publish_book_v0.0.4: {...1 keys}, publish_book_v0.0.5: {...1 keys}, publish_chapter_card: {...1 keys}, ...(+31)}}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "biz_config_ctx_infos": "eyJtIjp7IjAiOiIzIiwiMSI6IjgyOTg3MjI3MzQwOGI4Y2YiLCIyIjoiMDA1NjJjYTA1NGU0MTJhNiIsIjMiOiJjMGI1Yjg5ODE4NWFkNjM3IiwiNCI6IjEyYWJlODAzMmViMDNmOWIiLCI1IjoiYjZiMTg0MDdmOTBkNjlmOCIsIjYiOiJhMWZhNTQ0NDI0NmVmMGQ4IiwiNyI6IjciLCI4IjoiMjEiLCI5IjoiMTgiLCJBIjoiNDIiLCJCIjoiMjIiLCJDIjoiMTMiLCJEIjoiMzYiLCJFIjoiMTMiLCJGIjoiMjMiLCJHIjoiMjMiLCJIIjoiMzIiLCJJIjoiOCIsImEiOiIxMiIsImIiOiIyMSIsImMiOiIyNyIsImQiOiI4OCIsImUiOiIzMiIsImYiOiIxMTkiLCJnIjoiNTEiLCJoIjoiOSIsImkiOiIxMiIsImoiOiIzNSIsImsiOiIyOCIsImwiOiIxOSIsIm0iOiIxNCIsIm4iOiIxMyIsIm8iOiIxMCIsInAiOiIyMSIsInEiOiI4MyIsInIiOiIxMTYiLCJzIjoiMTgiLCJ0IjoiMTI1IiwidSI6IjU0IiwidiI6Ijk4IiwidyI6IjEzIiwieCI6IjM0IiwieSI6IjEwOCIsInoiOiIyNyJ9fQ==",
  "cell_view": {
   "ai_search_placeholder": null,
   "book_hot_content_data": null,
   "category_tag_ids": null,
   "cell_id": 1,
   "cell_id_str": "1",
   "cell_name": "",
   "cell_operation_type": 0,
   "more_button_position": 0,
   "push_start_info": null,
   "show_type": 0,
   "use_recommend": true
  },
  "has_more": false,
  "next_offset": 0,
  "rank_version": "",
  "session_id": "20261212231532B15D7D8C96DDC6163312",
  "static_configs": {
   "book_comment_group_0": {
    "ConfigValue": "{\"rootElement\":{\"debug_description\":\"这是整个卡片，背景图+LinearLayout组成FrameLayout\",\"elementType\":101,\"layoutConfig\":{\"width\":-1,\"height\":-2,\"cornerRadius\":8},\"displayEvent\":{\"type\":1,\"reportEvents\":[{\"eventName\":\"show_unlimited_content\",\"once\":true,\"paramsMapper\":{\"recommend_info\":{\"key\":\"#card_recommend_info\"},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"comment_id_list\":{\"key\":\"#comment_id_list\"},\"unlimited_content_type\":{\"source\":2,\"value\":\"book_comment\"}}},{\"eventName\":\"impr_book_comment_entrance\",\"once\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"type\":{\"source\":2,\"value\":\"book_comment\"},\"status\":{\"key\":\"#status\"}}}],\"reportMapper\":{}},\"tapEvent\":{\"type\":2,\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true,\"paramsMapper\":{\"is_dynamic_card\":{\"source\":2,\"value\":\"1\"},\"comment_id_list\":{\"key\":\"#comment_id_list\"},\"unlimited_content_type\":{\"source\":2,\"value\":\"book_comment\"},\"recommend_info\":{\"key\":\"#card_recommend_info\"},\"click_to\":{\"source\":2,\"value\":\"book_comment_list\"}}},{\"eventName\":\"enter_book_comment_list\",\"needPushPageInfo\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"value\":\"recommend_for_you\",\"source\":2},\"recommend_position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"type\":{\"source\":2,\"value\":\"book_comment\"}}}],\"reportMapper\":{\"recommend_info\":{\"key\":\"#card_recommend_info\"}},\"response\":{\"schemaParamMapper\":{\"bookId\":{\"key\":\"#book_id\"},\"bookName\":{\"key\":\"#book_name\"},\"bookScore\":{\"key\":\"#book_score\"},\"authorId\":{\"key\":\"#author_id\"}},\"schemaProvider\":{\"key\":\"#tap_event_schema\"}}},\"children\":[{\"elementType\":1,\"layoutConfig\":{\"width\":-1,\"height\":-1},\"imageConfig\":{\"source\":1,\"url\":{\"value\":\"https://p3-novel.byteimg.com/origin/novel-static/00aa3ce430a40acb5bcd0bc21bff9e16\",\"source\":2},\"darkUrl\":{\"value\":\"https://p6-novel.byteimg.com/origin/novel-static/452edaa71f0acc58032ad0091915b52a\",\"source\":2}},\"debug_description\":\"这是背景图\"},{\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"padding\":{\"top\":12.0,\"left\":10.0,\"bottom\":20.0,\"right\":10.0}},\"children\":[{\"displayEvent\":{\"type\":1,\"reportEvents\":[{\"once\":true,\"paramsMapper\":{\"recommend_info\":{\"key\":\"#item_recommend_info_1\"},\"recommend_position\":{\"value\":\"recommend_for_you\",\"source\":2},\"comment_id\":{\"key\":\"#comment_id_1\"}},\"eventName\":\"impr_book_comment\"},{\"eventName\":\"impr_book_comment_entrance\",\"once\":true,\"paramsMapper\":{\"status\":{\"key\":\"#status\"},\"type\":{\"source\":2,\"value\":\"book_comment\"}}}],\"reportMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"value\":\"recommend_for_you\",\"source\":2},\"type\":{\"value\":\"book_comment\",\"source\":2}}},\"tapEvent\":{\"type\":2,\"reportEvents\":[{\"needPushPageInfo\":true,\"paramsMapper\":{\"comment_id_list\":{\"key\":\"#comment_id_list\"},\"unlimited_content_type\":{\"source\":2,\"value\":\"book_comment\"},\"recommend_info\":{\"key\":\"#card_recommend_info\"},\"click_to\":{\"value\":\"book_comment_list\",\"source\":2},\"is_dynamic_card\":{\"source\":2,\"value\":\"1\"}},\"eventName\":\"click_unlimited_content\"},{\"eventName\":\"enter_book_comment_list\",\"needPushPageInfo\":true,\"paramsMapper\":{\"recommend_position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"type\":{\"source\":2,\"value\":\"book_comment\"},\"book_id\":{\"key\":\"#book_id\"},\"comment_id\":{\"key\":\"#comment_id_1\"},\"recommend_info\":{\"key\":\"#item_recommend_info_1\"},\"position\":{\"source\":2,\"value\":\"recommend_for_you\"}}}],\"response\":{\"schemaParamMapper\":{\"bookId\":{\"key\":\"#book_id\"},\"bookName\":{\"key\":\"#book_name\"},\"bookScore\":{\"key\":\"#book_score\"},\"authorId\":{\"key\":\"#author_id\"},\"hotCommentId\":{\"key\":\"#comment_id_1\"}},\"schemaProvider\":{\"key\":\"#tap_event_schema\"}}},\"children\":[{\"debug_description\":\"这是标题，最多2行\",\"elementType\":2,\"labelConfig\":{\"paragraphStyle\":{\"lineSpace\":4.0},\"textColor\":{\"hex\":[\"#000000FF\"],\"darkHex\":[\"#FFFFFFCC\"]},\"textProvider\":{\"key\":\"title_0\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12}},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"layoutConfig\":{\"contentGravity\":\"1\",\"width\":-1,\"height\":14,\"margin\":{\"top\":6}},\"children\":[{\"layoutConfig\":{\"width\":12,\"height\":12,\"cornerRadius\":6},\"borderLayer\":{\"width\":0.5,\"color\":{\"hex\":[\"#0000000F\"],\"darkHex\":[\"#FFFFFF0F\"]}},\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"avatar_url_0\"},\"placeholder\":\"dynamic_default_header_image\"},\"debug_description\":\"这是头像\",\"elementType\":1},{\"layoutConfig\":{\"width\":0,\"height\":14,\"weight\":1,\"margin\":{\"left\":4}},\"componentConfig\":{\"type\":2,\"componentSpecialConfig\":\"{\\\"tagDataList\\\":[{\\\"key\\\":\\\"user_name_0\\\"},{\\\"key\\\":\\\"digg_cnt_0\\\"}],\\\"ellipsisIndex\\\":1,\\\"itemLabelConfig\\\":{\\\"font\\\":{\\\"pointSize\\\":10},\\\"textColor\\\":{\\\"hex\\\":[\\\"#00000066\\\"],\\\"darkHex\\\":[\\\"#FFFFFF66\\\"]}}}\"},\"debug_description\":\"自定义组件\",\"elementType\":3}],\"debug_description\":\"这是头像+标签\",\"elementType\":100},{\"debug_description\":\"这就是分割线\",\"elementType\":1,\"layoutConfig\":{\"margin\":{\"top\":10},\"width\":-1,\"height\":1},\"imageConfig\":{\"name\":\"dynamic_double_row_dash_line\",\"tintColor\":{\"hex\":[\"#00000021\"],\"darkHex\":[\"#FFFFFF21\"]},\"disableDarkMask\":true}}],\"debug_description\":\"第1条评论,带分割线\",\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"padding\":{\"top\":8.0}}},{\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"padding\":{\"top\":8.0}},\"displayEvent\":{\"type\":1,\"reportEvents\":[{\"once\":true,\"paramsMapper\":{\"recommend_info\":{\"key\":\"#item_recommend_info_2\"},\"recommend_position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"comment_id\":{\"key\":\"#comment_id_2\"}},\"eventName\":\"impr_book_comment\"},{\"eventName\":\"impr_book_comment_entrance\",\"once\":true,\"paramsMapper\":{\"type\":{\"source\":2,\"value\":\"book_comment\"},\"status\":{\"key\":\"#status\"}}}],\"reportMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"value\":\"recommend_for_you\",\"source\":2},\"type\":{\"value\":\"book_comment\",\"source\":2}}},\"tapEvent\":{\"response\":{\"schemaParamMapper\":{\"bookId\":{\"key\":\"#book_id\"},\"bookName\":{\"key\":\"#book_name\"},\"bookScore\":{\"key\":\"#book_score\"},\"authorId\":{\"key\":\"#author_id\"},\"hotCommentId\":{\"key\":\"#comment_id_2\"}},\"schemaProvider\":{\"key\":\"#tap_event_schema\"}},\"type\":2,\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true,\"paramsMapper\":{\"recommend_info\":{\"key\":\"#card_recommend_info\"},\"click_to\":{\"source\":2,\"value\":\"book_comment_list\"},\"is_dynamic_card\":{\"source\":2,\"value\":\"1\"},\"comment_id_list\":{\"key\":\"#comment_id_list\"},\"unlimited_content_type\":{\"source\":2,\"value\":\"book_comment\"}}},{\"eventName\":\"enter_book_comment_list\",\"needPushPageInfo\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"comment_id\":{\"key\":\"#comment_id_2\"},\"recommend_info\":{\"key\":\"#item_recommend_info_2\"},\"position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"recommend_position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"type\":{\"source\":2,\"value\":\"book_comment\"}}}]},\"children\":[{\"labelConfig\":{\"numberOfLines\":2,\"font\":{\"pointSize\":12},\"paragraphStyle\":{\"lineSpace\":4.0},\"textColor\":{\"hex\":[\"#000000FF\"],\"darkHex\":[\"#FFFFFFCC\"]},\"textProvider\":{\"key\":\"title_1\"}},\"layoutConfig\":{\"width\":-1,\"height\":-2},\"debug_description\":\"这是标题，最多2行\",\"elementType\":2},{\"debug_description\":\"这是头像+标签\",\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":14,\"margin\":{\"top\":6},\"contentGravity\":\"1\"},\"children\":[{\"debug_description\":\"这是头像\",\"elementType\":1,\"layoutConfig\":{\"width\":12,\"height\":12,\"cornerRadius\":6},\"borderLayer\":{\"width\":0.5,\"color\":{\"hex\":[\"#0000000F\"],\"darkHex\":[\"#FFFFFF0F\"]}},\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"avatar_url_1\"},\"placeholder\":\"dynamic_default_header_image\"}},{\"debug_description\":\"自定义组件\",\"elementType\":3,\"layoutConfig\":{\"width\":0,\"height\":14,\"weight\":1,\"margin\":{\"left\":4}},\"componentConfig\":{\"type\":2,\"componentSpecialConfig\":\"{\\\"tagDataList\\\":[{\\\"key\\\":\\\"user_name_1\\\"},{\\\"key\\\":\\\"digg_cnt_1\\\"}],\\\"ellipsisIndex\\\":1,\\\"itemLabelConfig\\\":{\\\"font\\\":{\\\"pointSize\\\":10},\\\"textColor\\\":{\\\"hex\\\":[\\\"#00000066\\\"],\\\"darkHex\\\":[\\\"#FFFFFF66\\\"]}}}\"}}]},{\"imageConfig\":{\"name\":\"dynamic_double_row_dash_line\",\"tintColor\":{\"hex\":[\"#00000021\"],\"darkHex\":[\"#FFFFFF21\"]},\"disableDarkMask\":true},\"debug_description\":\"这就是分割线\",\"elementType\":1,\"layoutConfig\":{\"width\":-1,\"height\":1,\"margin\":{\"top\":10}}}],\"debug_description\":\"第2条评论,带分割线\"},{\"debug_description\":\"第3条评论\",\"elementType\":100,\"layoutConfig\":{\"padding\":{\"top\":8.0},\"width\":-1,\"height\":-2,\"orientation\":1},\"displayEvent\":{\"type\":1,\"reportEvents\":[{\"eventName\":\"impr_book_comment\",\"once\":true,\"paramsMapper\":{\"recommend_info\":{\"key\":\"#item_recommend_info_3\"},\"recommend_position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"comment_id\":{\"key\":\"#comment_id_3\"}}},{\"eventName\":\"impr_book_comment_entrance\",\"once\":true,\"paramsMapper\":{\"type\":{\"source\":2,\"value\":\"book_comment\"},\"status\":{\"key\":\"#status\"}}}],\"reportMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"type\":{\"source\":2,\"value\":\"book_comment\"}}},\"tapEvent\":{\"type\":2,\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true,\"paramsMapper\":{\"comment_id_list\":{\"key\":\"#comment_id_list\"},\"unlimited_content_type\":{\"source\":2,\"value\":\"book_comment\"},\"recommend_info\":{\"key\":\"#card_recommend_info\"},\"click_to\":{\"source\":2,\"value\":\"book_comment_list\"},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2}}},{\"needPushPageInfo\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"comment_id\":{\"key\":\"#comment_id_3\"},\"recommend_info\":{\"key\":\"#item_recommend_info_3\"},\"position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"recommend_position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"type\":{\"source\":2,\"value\":\"book_comment\"}},\"eventName\":\"enter_book_comment_list\"}],\"response\":{\"schemaParamMapper\":{\"hotCommentId\":{\"key\":\"#comment_id_3\"},\"bookId\":{\"key\":\"#book_id\"},\"bookName\":{\"key\":\"#book_name\"},\"bookScore\":{\"key\":\"#book_score\"},\"authorId\":{\"key\":\"#author_id\"}},\"schemaProvider\":{\"key\":\"#tap_event_schema\"}}},\"children\":[{\"labelConfig\":{\"textColor\":{\"darkHex\":[\"#FFFFFFCC\"],\"hex\":[\"#000000FF\"]},\"textProvider\":{\"key\":\"title_2\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12},\"paragraphStyle\":{\"lineSpace\":4.0}},\"layoutConfig\":{\"width\":-1,\"height\":-2},\"debug_description\":\"这是标题，最多2行\",\"elementType\":2},{\"debug_description\":\"这是头像+标签\",\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":14,\"margin\":{\"top\":6},\"contentGravity\":\"1\"},\"children\":[{\"debug_description\":\"这是头像\",\"elementType\":1,\"layoutConfig\":{\"cornerRadius\":6,\"width\":12,\"height\":12},\"borderLayer\":{\"width\":0.5,\"color\":{\"hex\":[\"#0000000F\"],\"darkHex\":[\"#FFFFFF0F\"]}},\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"avatar_url_2\"},\"placeholder\":\"dynamic_default_header_image\"}},{\"debug_description\":\"自定义组件\",\"elementType\":3,\"layoutConfig\":{\"margin\":{\"left\":4},\"width\":0,\"height\":14,\"weight\":1},\"componentConfig\":{\"type\":2,\"componentSpecialConfig\":\"{\\\"tagDataList\\\":[{\\\"key\\\":\\\"user_name_2\\\"},{\\\"key\\\":\\\"digg_cnt_2\\\"}],\\\"ellipsisIndex\\\":1,\\\"itemLabelConfig\\\":{\\\"font\\\":{\\\"pointSize\\\":10},\\\"textColor\\\":{\\\"hex\\\":[\\\"#00000066\\\"],\\\"darkHex\\\":[\\\"#FFFFFF66\\\"]}}}\"}}]}]},{\"children\":[{\"elementType\":2,\"labelConfig\":{\"textProvider\":{\"source\":2,\"value\":\"本书精彩评论\"},\"numberOfLines\":1,\"font\":{\"pointSize\":12,\"fontStyle\":1},\"textColor\":{\"hex\":[\"#FA6725\"],\"darkHex\":[\"#CC561F\"]}},\"layoutConfig\":{\"width\":-2,\"height\":-2,\"margin\":{\"left\":12},\"layoutGravity\":1,\"disableAdapt\":true}},{\"elementType\":1,\"imageConfig\":{\"disableDarkMask\":true,\"source\":0,\"name\":\"dynamic_global_next10\",\"tintColor\":{\"hex\":[\"#FA6725\"],\"darkHex\":[\"#CC561F\"]}},\"layoutConfig\":{\"width\":10,\"height\":10,\"margin\":{\"right\":10},\"layoutGravity\":2}}],\"debug_description\":\"这是评论按钮，文字+图\",\"elementType\":101,\"layoutConfig\":{\"height\":28,\"cornerRadius\":14,\"margin\":{\"top\":20},\"layoutGravity\":\"16\",\"width\":106},\"backgroundColor\":{\"hex\":[\"#FA67251A\"],\"darkHex\":[\"#CC561F33\"]}}]}]}}"
   },
   "book_comment_style_1": {
    "ConfigValue": "{\"rootElement\":{\"displayEvent\":{\"reportEvents\":[{\"once\":true,\"paramsMapper\":{\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"cover_id\":{\"key\":\"#cover_id\"}},\"eventName\":\"show_unlimited_content\"},{\"eventName\":\"show_book\",\"once\":true,\"paramsMapper\":{\"cover_id\":{\"key\":\"#cover_id\"},\"type\":{\"value\":\"book_comment\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"comment_book_position\":{\"value\":\"unlimited\",\"source\":2},\"book_id\":{\"key\":\"#book_id\"}}},{\"eventName\":\"impr_book_comment\",\"once\":true,\"paramsMapper\":{\"type\":{\"source\":2,\"value\":\"book_comment\"},\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"value\":\"recommend_for_you\",\"source\":2},\"recommend_position\":{\"value\":\"recommend_for_you\",\"source\":2}}}],\"type\":1,\"reportMapper\":{\"comment_id\":{\"key\":\"#comment_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}},\"tapEvent\":{\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"#tap_event_schema\"}},\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"comment_id\":{\"key\":\"#comment_id\"}},\"reportEvents\":[{\"paramsMapper\":{\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"cover_id\":{\"key\":\"#cover_id\"},\"click_to\":{\"key\":\"#click_to\"},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2}},\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true},{\"eventName\":\"click_book\",\"needPushPageInfo\":true,\"paramsMapper\":{\"type\":{\"value\":\"book_comment\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"comment_book_position\":{\"value\":\"unlimited\",\"source\":2},\"book_id\":{\"key\":\"#book_id\"},\"cover_id\":{\"key\":\"#cover_id\"}}}]},\"longPressEvent\":{\"type\":3,\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"if_outside_show_book\":{\"source\":2,\"value\":\"0\"},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"comment_id\":{\"key\":\"#comment_id\"}}},\"elementType\":100,\"backgroundColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#1C1C1CFF\"]},\"layoutConfig\":{\"orientation\":1,\"cornerRadius\":8,\"width\":-1,\"height\":-2},\"children\":[{\"elementType\":3,\"componentConfig\":{\"type\":6,\"componentSpecialConfig\":\"{\\\"configId\\\":{\\\"key\\\":\\\"#cover_template_config_id\\\",\\\"source\\\":0},\\\"ratio\\\":1.4,\\\"useDefault\\\":true,\\\"params\\\":{\\\"key\\\":\\\"#cover_template_params\\\",\\\"source\\\":0,\\\"resultType\\\":2}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"elementType\":100,\"layoutConfig\":{\"padding\":{\"top\":8,\"left\":8,\"bottom\":10,\"right\":8},\"width\":-1,\"height\":-2,\"orientation\":1},\"children\":[{\"elementType\":3,\"componentConfig\":{\"type\":3,\"componentSpecialConfig\":\"{\\\"text\\\":{\\\"key\\\":\\\"#book_name\\\"},\\\"format\\\":\\\"点评了《%s》\\\"}\"},\"labelConfig\":{\"textProvider\":{\"key\":\"#book_name\"},\"numberOfLines\":2,\"font\":{\"fontStyle\":1,\"pointSize\":14},\"paragraphStyle\":{\"lineMultiPly\":1.6,\"lineSpace\":4},\"textColor\":{\"darkHex\":[\"#FFFFFFCC\"],\"hex\":[\"#000000FF\"]}},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":-2,\"contentGravity\":1,\"margin\":{\"top\":4}},\"children\":[{\"imageConfig\":{\"placeholder\":\"dynamic_default_header_image\",\"source\":1,\"url\":{\"key\":\"#avatar_url\"}},\"layoutConfig\":{\"width\":12,\"cornerRadius\":6,\"height\":12},\"borderLayer\":{\"width\":0.5,\"color\":{\"darkHex\":[\"#FFFFFF0F\"],\"hex\":[\"#0000000F\"]}},\"elementType\":1},{\"elementType\":2,\"labelConfig\":{\"textColor\":{\"hex\":[\"#00000066\"],\"darkHex\":[\"#FFFFFF66\"]},\"textProvider\":{\"key\":\"#user_name\"},\"numberOfLines\":1,\"font\":{\"pointSize\":12}},\"layoutConfig\":{\"height\":-2,\"width\":0,\"weight\":1,\"margin\":{\"left\":4}}}]}]}]}}"
   },
   "book_comment_style_1_to_detail": {
    "ConfigValue": "{\"rootElement\":{\"tapEvent\":{\"response\":{\"schemaProvider\":{\"key\":\"#tap_event_schema\"}},\"reportMapper\":{\"comment_id\":{\"key\":\"#comment_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}},\"reportEvents\":[{\"paramsMapper\":{\"cover_id\":{\"key\":\"#cover_id\"},\"click_to\":{\"key\":\"#click_to\"},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2}},\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true},{\"needPushPageInfo\":true,\"paramsMapper\":{\"type\":{\"value\":\"book_comment\",\"source\":2},\"comment_book_position\":{\"value\":\"comment_detail\",\"source\":2},\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"source\":2,\"value\":\"recommend_for_you\"},\"recommend_position\":{\"value\":\"recommend_for_you\",\"source\":2}}}],\"type\":2},\"longPressEvent\":{\"type\":3,\"reportMapper\":{\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"comment_id\":{\"key\":\"#comment_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2}}},\"elementType\":100,\"backgroundColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#1C1C1CFF\"]},\"layoutConfig\":{\"cornerRadius\":8,\"width\":-1,\"height\":-2,\"orientation\":1},\"children\":[{\"elementType\":3,\"componentConfig\":{\"type\":6,\"componentSpecialConfig\":\"{\\\"configId\\\":{\\\"key\\\":\\\"#cover_template_config_id\\\",\\\"source\\\":0},\\\"ratio\\\":1.4,\\\"useDefault\\\":true,\\\"params\\\":{\\\"key\\\":\\\"#cover_template_params\\\",\\\"source\\\":0,\\\"resultType\\\":2}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"padding\":{\"left\":8,\"bottom\":10,\"right\":8,\"top\":8}},\"children\":[{\"elementType\":3,\"componentConfig\":{\"type\":3,\"componentSpecialConfig\":\"{\\\"text\\\":{\\\"key\\\":\\\"#book_name\\\"},\\\"format\\\":\\\"点评了《%s》\\\"}\"},\"labelConfig\":{\"textColor\":{\"hex\":[\"#000000FF\"],\"darkHex\":[\"#FFFFFFCC\"]},\"textProvider\":{\"key\":\"#book_name\"},\"numberOfLines\":2,\"font\":{\"fontStyle\":1,\"pointSize\":14},\"paragraphStyle\":{\"lineMultiPly\":1.6,\"lineSpace\":4}},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"children\":[{\"borderLayer\":{\"color\":{\"darkHex\":[\"#FFFFFF0F\"],\"hex\":[\"#0000000F\"]},\"width\":0.5},\"elementType\":1,\"imageConfig\":{\"placeholder\":\"dynamic_default_header_image\",\"source\":1,\"url\":{\"key\":\"#avatar_url\"}},\"layoutConfig\":{\"cornerRadius\":6,\"height\":12,\"width\":12}},{\"layoutConfig\":{\"width\":0,\"weight\":1,\"margin\":{\"left\":4},\"height\":-2},\"elementType\":2,\"labelConfig\":{\"textProvider\":{\"key\":\"#user_name\"},\"numberOfLines\":1,\"font\":{\"pointSize\":12},\"textColor\":{\"darkHex\":[\"#FFFFFF66\"],\"hex\":[\"#00000066\"]}}}],\"elementType\":100,\"layoutConfig\":{\"height\":-2,\"contentGravity\":1,\"margin\":{\"top\":4},\"width\":-1}}]}],\"displayEvent\":{\"reportEvents\":[{\"once\":true,\"paramsMapper\":{\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"cover_id\":{\"key\":\"#cover_id\"},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2}},\"eventName\":\"show_unlimited_content\"},{\"eventName\":\"impr_book_comment\",\"once\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"value\":\"recommend_for_you\",\"source\":2},\"recommend_position\":{\"value\":\"recommend_for_you\",\"source\":2},\"type\":{\"value\":\"book_comment\",\"source\":2}}}],\"type\":1,\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"comment_id\":{\"key\":\"#comment_id\"}}}}}"
   },
   "book_comment_style_2": {
    "ConfigValue": "{\"rootElement\":{\"displayEvent\":{\"reportEvents\":[{\"eventName\":\"show_unlimited_content\",\"once\":true,\"paramsMapper\":{\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"unlimited_content_type\":{\"source\":2,\"value\":\"book_comment\"},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"cover_id\":{\"key\":\"#cover_id\"}}},{\"paramsMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"cover_id\":{\"key\":\"#cover_id\"},\"type\":{\"value\":\"book_comment\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2},\"comment_book_position\":{\"source\":2,\"value\":\"unlimited\"}},\"eventName\":\"show_book\",\"once\":true},{\"eventName\":\"impr_book_comment\",\"once\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#book_id\"},\"position\":{\"value\":\"recommend_for_you\",\"source\":2},\"recommend_position\":{\"value\":\"recommend_for_you\",\"source\":2},\"type\":{\"value\":\"book_comment\",\"source\":2}}}],\"type\":1,\"reportMapper\":{\"comment_id\":{\"key\":\"#comment_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}},\"tapEvent\":{\"reportEvents\":[{\"needPushPageInfo\":true,\"paramsMapper\":{\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"cover_id\":{\"key\":\"#cover_id\"},\"click_to\":{\"key\":\"#click_to\"},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2}},\"eventName\":\"click_unlimited_content\"},{\"needPushPageInfo\":true,\"paramsMapper\":{\"comment_book_position\":{\"source\":2,\"value\":\"unlimited\"},\"book_id\":{\"key\":\"#book_id\"},\"cover_id\":{\"key\":\"#cover_id\"},\"type\":{\"value\":\"book_comment\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_comment\",\"source\":2}},\"eventName\":\"click_book\"}],\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"#tap_event_schema\"}},\"reportMapper\":{\"comment_id\":{\"key\":\"#comment_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}},\"longPressEvent\":{\"type\":3,\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"unlimited_content_type\":{\"source\":2,\"value\":\"book_comment\"},\"comment_id\":{\"key\":\"#comment_id\"}}},\"elementType\":100,\"backgroundColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#1C1C1CFF\"]},\"layoutConfig\":{\"orientation\":1,\"cornerRadius\":8,\"width\":-1,\"height\":-2},\"children\":[{\"layoutConfig\":{\"width\":-1,\"height\":-2},\"elementType\":3,\"componentConfig\":{\"type\":6,\"componentSpecialConfig\":\"{\\\"configId\\\":{\\\"key\\\":\\\"#cover_template_config_id\\\",\\\"source\\\":0},\\\"ratio\\\":1.4,\\\"useDefault\\\":true,\\\"params\\\":{\\\"key\\\":\\\"#cover_template_params\\\",\\\"source\\\":0,\\\"resultType\\\":2}}\"}},{\"children\":[{\"elementType\":3,\"componentConfig\":{\"type\":3,\"componentSpecialConfig\":\"{\\\"text\\\":{\\\"key\\\":\\\"#book_comment\\\"},\\\"format\\\":\\\"“%s”\\\"}\"},\"labelConfig\":{\"textColor\":{\"hex\":[\"#000000FF\"],\"darkHex\":[\"#FFFFFFCC\"]},\"textProvider\":{\"key\":\"#book_comment\"},\"numberOfLines\":3,\"font\":{\"fontStyle\":1,\"pointSize\":14},\"paragraphStyle\":{\"lineMultiPly\":1.6,\"lineSpace\":4}},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"children\":[{\"layoutConfig\":{\"cornerRadius\":6,\"height\":12,\"width\":12},\"borderLayer\":{\"width\":0.5,\"color\":{\"darkHex\":[\"#FFFFFF0F\"],\"hex\":[\"#0000000F\"]}},\"elementType\":1,\"imageConfig\":{\"placeholder\":\"dynamic_default_header_image\",\"source\":1,\"url\":{\"key\":\"#avatar_url\"}}},{\"labelConfig\":{\"textProvider\":{\"key\":\"#user_name\"},\"numberOfLines\":1,\"font\":{\"pointSize\":12},\"textColor\":{\"hex\":[\"#00000066\"],\"darkHex\":[\"#FFFFFF66\"]}},\"layoutConfig\":{\"margin\":{\"left\":2},\"height\":-2,\"width\":0,\"weight\":1},\"elementType\":2},{\"elementType\":3,\"componentConfig\":{\"type\":4,\"componentSpecialConfig\":\"{\\\"maxCount\\\":{\\\"key\\\":\\\"#maxCount\\\"},\\\"selectedCount\\\":{\\\"key\\\":\\\"#selectedCount\\\"},\\\"selectedStar\\\":{\\\"elementType\\\":1,\\\"imageConfig\\\":{\\\"name\\\":\\\"dynamic_icon_full_star\\\",\\\"tintColor\\\":{\\\"hex\\\":[\\\"#00000066\\\"],\\\"darkHex\\\":[\\\"#FFFFFF66\\\"]}},\\\"layoutConfig\\\":{\\\"width\\\":12,\\\"height\\\":12}},\\\"unselectedStar\\\":{\\\"elementType\\\":1,\\\"imageConfig\\\":{\\\"name\\\":\\\"dynamic_icon_empty_star\\\",\\\"tintColor\\\":{\\\"hex\\\":[\\\"#00000066\\\"],\\\"darkHex\\\":[\\\"#FFFFFF66\\\"]}},\\\"layoutConfig\\\":{\\\"width\\\":12,\\\"height\\\":12}}}\"},\"layoutConfig\":{\"width\":-2,\"height\":-2}}],\"elementType\":100,\"layoutConfig\":{\"margin\":{\"top\":4},\"width\":-1,\"height\":-2,\"contentGravity\":1}}],\"elementType\":100,\"layoutConfig\":{\"height\":-2,\"orientation\":1,\"padding\":{\"top\":10,\"left\":10,\"bottom\":10,\"right\":10},\"width\":-1}}]}}"
   },
   "double_row_short_play_v1": {
    "ConfigValue": "{\"rootElement\":{\"elementType\":100,\"layoutConfig\":{\"orientation\":1,\"cornerRadius\":8,\"width\":-1,\"height\":-2},\"backgroundColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#1C1C1CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#card_bg_color\"}},\"children\":[{\"elementType\":101,\"layoutConfig\":{\"height\":-2,\"width\":-1},\"children\":[{\"elementType\":1,\"layoutConfig\":{\"width\":-1,\"height\":-2},\"imageConfig\":{\"url\":{\"key\":\"#cover_0\"},\"placeholder\":\"dynamic_double_row_image_placeholder\",\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\",\"ratio\":1.4,\"disableDarkMask\":true,\"source\":1}},{\"layoutConfig\":{\"width\":-1,\"height\":60,\"layoutGravity\":9},\"elementType\":0,\"backgroundColor\":{\"orientation\":1,\"darkHex\":[\"#00000000\",\"#00000033\"],\"hex\":[\"#00000000\",\"#00000033\"],\"colorStyle\":1}},{\"layoutConfig\":{\"width\":-2,\"height\":-2,\"contentGravity\":1,\"layoutGravity\":9,\"margin\":{\"bottom\":8,\"left\":10}},\"children\":[{\"elementType\":1,\"visible\":{\"resultType\":5,\"key\":\"#show_cover_bottom_info_icon\"},\"layoutConfig\":{\"width\":12,\"height\":12},\"imageConfig\":{\"nameValueFinder\":{\"key\":\"#cover_bottom_icon_light\"},\"darkNameValueFinder\":{\"key\":\"#cover_bottom_icon_dark\"},\"disableDarkMask\":true}},{\"layoutConfig\":{\"width\":-2,\"height\":-2},\"elementType\":2,\"labelConfig\":{\"numberOfLines\":1,\"font\":{\"pointSize\":12,\"fontStyle\":1},\"textColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#FFFFFFFF\"]},\"shadowLayer\":{\"radius\":0.3,\"color\":{\"hex\":[\"#000000CC\"],\"darkHex\":[\"#000000CC\"]}},\"textProvider\":{\"key\":\"#legacy_cover_info_text\"}}}],\"visible\":{\"key\":\"#legacy_cover_info_visible\",\"source\":1,\"resultType\":5},\"elementType\":100},{\"elementType\":1,\"visible\":{\"key\":\"#legacy_play_icon_visible\",\"source\":1,\"resultType\":5},\"layoutConfig\":{\"width\":24,\"height\":24,\"layoutGravity\":16},\"imageConfig\":{\"name\":\"dynamic_player_play_circle_24\",\"darkName\":\"dynamic_player_play_circle_24_dark\",\"disableDarkMask\":true}},{\"name\":\"cover_play_icon\",\"visible\":{\"key\":\"#standalone_play_icon_visible\",\"source\":1,\"resultType\":5},\"children\":[{\"elementType\":1,\"layoutConfig\":{\"cornerRadiusValueFinder\":{\"value\":\"0.5\",\"source\":2,\"resultType\":4},\"width\":-1,\"height\":-1},\"visible\":{\"key\":\"#standalone_cover_blur_visible\",\"source\":1,\"resultType\":5},\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"#cover_0\"},\"gaussianBlur\":{\"value\":\"true\",\"source\":2,\"resultType\":5}}},{\"elementType\":1,\"layoutConfig\":{\"width\":-1,\"height\":-1,\"cornerRadiusValueFinder\":{\"value\":\"0.5\",\"source\":2,\"resultType\":4}},\"imageConfig\":{\"gaussianBlur\":{\"source\":2,\"resultType\":5,\"value\":\"true\"},\"source\":0,\"name\":\"dynamic_icon_audio_bg\",\"tintColor\":{\"darkHex\":[\"#707070B3\"],\"hex\":[\"#C2C2C2B3\"]}},\"visible\":{\"key\":\"#play_image_bg_visible\",\"source\":1,\"resultType\":5}},{\"visible\":{\"source\":1,\"resultType\":5,\"key\":\"#show_play_icon_v1_bg\"},\"layoutConfig\":{\"width\":-1,\"height\":-1,\"cornerRadiusValueFinder\":{\"source\":2,\"resultType\":4,\"value\":\"0.5\"}},\"backgroundColor\":{\"darkHex\":[\"#707070B3\"],\"hex\":[\"#C2C2C2B3\"]},\"name\":\"play_android_v1_bg\",\"elementType\":0},{\"visible\":{\"resultType\":5,\"key\":\"#cover_background_enabled\",\"source\":1},\"layoutConfig\":{\"width\":12,\"height\":12,\"layoutGravity\":16},\"imageConfig\":{\"source\":0,\"name\":\"dynamic_icon_global_745_video_icon_v1\",\"darkName\":\"dynamic_icon_global_745_video_icon_v1\",\"disableDarkMask\":true},\"elementType\":1},{\"layoutConfig\":{\"width\":-1,\"height\":-1},\"visible\":{\"resultType\":5,\"key\":\"#standalone_plain_icon_visible\",\"source\":1},\"imageConfig\":{\"source\":0,\"disableDarkMask\":true,\"nameValueFinder\":{\"key\":\"#cover_play_resource\",\"source\":1},\"darkNameValueFinder\":{\"key\":\"#cover_play_resource\",\"source\":1}},\"elementType\":1}],\"elementType\":101,\"layoutConfig\":{\"width\":16,\"height\":16,\"widthValueFinder\":{\"key\":\"#cover_play_icon_size\",\"source\":1,\"resultType\":3},\"heightValueFinder\":{\"source\":1,\"resultType\":3,\"key\":\"#cover_play_icon_size\"},\"layoutGravity\":10,\"margin\":{\"right\":10,\"bottom\":8,\"bottomValueFinder\":{\"key\":\"#cover_play_icon_bottom_margin\",\"source\":1,\"resultType\":3}}}},{\"name\":\"cover_play_count\",\"elementType\":100,\"visible\":{\"key\":\"#cover_count_grouped\",\"source\":1,\"resultType\":5},\"layoutConfig\":{\"layoutGravity\":10,\"margin\":{\"left\":10,\"right\":10,\"bottom\":9},\"width\":-2,\"height\":-2,\"orientation\":0,\"contentGravity\":1},\"children\":[{\"elementType\":1,\"layoutConfig\":{\"width\":14,\"height\":14,\"layoutGravity\":16},\"imageConfig\":{\"source\":0,\"disableDarkMask\":true,\"name\":\"dynamic_icon_global_745_video_icon_v2\",\"darkName\":\"dynamic_icon_global_745_video_icon_v2\"}},{\"elementType\":2,\"layoutConfig\":{\"margin\":{\"left\":2},\"width\":0,\"height\":-2,\"weight\":1,\"fit\":true},\"labelConfig\":{\"textProvider\":{\"key\":\"#cover_info_text\"},\"numberOfLines\":1,\"font\":{\"pointSize\":12,\"fontStyle\":1},\"textColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#FFFFFFCC\"]},\"shadowLayer\":{\"radius\":0.3,\"color\":{\"hex\":[\"#000000CC\"],\"darkHex\":[\"#000000CC\"]}}}}]},{\"name\":\"cover_ai_icon\",\"elementType\":1,\"visible\":{\"resultType\":5,\"key\":\"#cover_ai_icon_visible\",\"source\":1},\"layoutConfig\":{\"width\":16,\"height\":16,\"layoutGravity\":6,\"margin\":{\"top\":10,\"right\":10,\"topValueFinder\":{\"key\":\"#cover_ai_icon_margin\",\"source\":1,\"resultType\":3},\"rightValueFinder\":{\"key\":\"#cover_ai_icon_margin\",\"source\":1,\"resultType\":3}}},\"imageConfig\":{\"darkUrl\":{\"key\":\"#cover_ai_dark_icon_url\"},\"disableDarkMask\":true,\"source\":1,\"url\":{\"key\":\"#cover_ai_icon_url\"}}}]},{\"elementType\":100,\"layoutConfig\":{\"height\":-2,\"padding\":{\"left\":10,\"right\":10,\"bottom\":12},\"margin\":{\"topValueFinder\":{\"key\":\"#text_top_margin\",\"source\":1},\"top\":8},\"orientation\":1,\"width\":-1},\"children\":[{\"elementType\":2,\"labelConfig\":{\"textProvider\":{\"key\":\"#title_0\"},\"numberOfLines\":2,\"font\":{\"pointSize\":14,\"fontStyle\":1},\"paragraphStyle\":{\"lineSpace\":3,\"lineMultiply\":1.4,\"lineMultiplyValueFinder\":{\"key\":\"#title_line_multiply\",\"source\":1}},\"textColor\":{\"hex\":[\"#000000FF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}}},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"elementType\":2,\"visible\":{\"key\":\"#show_abstract\",\"resultType\":5},\"labelConfig\":{\"textProvider\":{\"key\":\"#abstract_0\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12,\"fontStyle\":0},\"paragraphStyle\":{\"lineSpace\":3,\"lineMultiply\":1.5,\"lineMultiplyValueFinder\":{\"key\":\"#title_line_multiply\",\"source\":1}},\"textColor\":{\"hex\":[\"#00000066\"],\"darkHex\":[\"#FFFFFF66\"],\"customValueFinder\":{\"source\":1,\"key\":\"#sub_info_color\"}}},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"margin\":{\"top\":4}}},{\"elementType\":3,\"visible\":{\"key\":\"#show_segment_tag_view\",\"resultType\":5},\"layoutConfig\":{\"height\":-2,\"margin\":{\"top\":4},\"width\":-1},\"labelConfig\":{\"highlightTextColor\":{\"hex\":[\"#00000066\"],\"darkHex\":[\"#FFFFFF66\"],\"customValueFinder\":{\"source\":1,\"key\":\"#highlight_color\"}},\"font\":{\"pointSize\":12,\"fontStyle\":0},\"textColor\":{\"hex\":[\"#00000066\"],\"darkHex\":[\"#FFFFFF66\"],\"customValueFinder\":{\"source\":1,\"key\":\"#sub_info_color\"}}},\"componentConfig\":{\"type\":12,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#sub_title_list_json\\\"}}\"}},{\"layoutConfig\":{\"width\":-1,\"height\":-2,\"margin\":{\"top\":4}},\"componentConfig\":{\"type\":10,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#common_tag_list_json\\\"}}\"},\"displayEvent\":{\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"display_card\":{\"value\":\"dual_column_card\",\"source\":2},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"recommend_reason_list\":{\"key\":\"#recommend_reason_list\"},\"video_cover_side_tag_name\":{\"key\":\"#tag_0_content\"},\"unlimited_content_type\":{\"key\":\"#unlimited_content_type\"},\"material_id\":{\"key\":\"#material_id\"},\"category_tab_type\":{\"source\":1,\"key\":\"#category_tab_type\"},\"recommend_group_id\":{\"key\":\"#recommend_group_id\"},\"gid\":{\"key\":\"#recommend_group_id\"},\"if_autoplay\":{\"value\":\"0\",\"source\":2},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"genre_tag\":{\"key\":\"#genre_tag\"},\"src_material_id\":{\"key\":\"#group_id\"},\"interactive_player\":{\"key\":\"#interactive_player\"},\"data_sub_type\":{\"key\":\"#data_sub_type\"},\"tag_0_report_dict\":{\"key\":\"#tag_0_report_dict\",\"resultType\":2},\"position\":{\"key\":\"#tab_name\",\"source\":1},\"data_type\":{\"key\":\"#tag_0_data_type\"},\"material_type\":{\"key\":\"#material_type\"},\"direction\":{\"value\":\"vertical\",\"source\":2}},\"reportEvents\":[{\"eventName\":\"video_cover_side_tag_show\",\"once\":true},{\"once\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#tag_0_book_id\"},\"book_type\":{\"value\":\"novel\",\"source\":2}},\"eventNameValueFinder\":{\"key\":\"#original_entry_show_event_name_0\"}},{\"eventNameValueFinder\":{\"key\":\"#show_book_event_name_0\"},\"once\":true,\"paramsMapper\":{\"from_position\":{\"value\":\"unlimited_original_entry\",\"source\":2},\"book_id\":{\"key\":\"#tag_0_book_id\"},\"book_type\":{\"key\":\"#tag_0_book_type\"}}}],\"type\":1},\"tapEvent\":{\"reportEvents\":[{\"eventName\":\"video_cover_side_tag_click\",\"needPushPageInfo\":true},{\"eventName\":\"click_rec_tag\",\"needPushPageInfo\":true},{\"eventNameValueFinder\":{\"key\":\"#click_tag_event_name_0\"},\"needPushPageInfo\":true,\"paramsMapper\":{\"position\":{\"value\":\"cover_guide_bar\",\"source\":2},\"book_id\":{\"key\":\"#tag_0_book_id\"},\"from_position\":{\"value\":\"unlimited_original_entry\",\"source\":2}}},{\"eventNameValueFinder\":{\"key\":\"#original_entry_click_event_name_0\"},\"needPushPageInfo\":true,\"paramsMapper\":{\"book_id\":{\"key\":\"#tag_0_book_id\"},\"book_type\":{\"value\":\"novel\",\"source\":2},\"click_to\":{\"value\":\"reader\",\"source\":2}}}],\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"#tag_0_schema\"}},\"reportMapper\":{\"unlimited_content_type\":{\"key\":\"#unlimited_content_type\"},\"material_id\":{\"key\":\"#material_id\"},\"direction\":{\"value\":\"vertical\",\"source\":2},\"interactive_player\":{\"key\":\"#interactive_player\"},\"position\":{\"key\":\"#tab_name\",\"source\":1},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"data_sub_type\":{\"key\":\"#data_sub_type\"},\"tag_0_report_dict\":{\"key\":\"#tag_0_report_dict\",\"resultType\":2},\"material_type\":{\"key\":\"#material_type\"},\"recommend_group_id\":{\"key\":\"#recommend_group_id\"},\"display_card\":{\"value\":\"dual_column_card\",\"source\":2},\"is_dynamic_card\":{\"source\":2,\"value\":\"1\"},\"video_cover_side_tag_name\":{\"key\":\"#tag_0_content\"},\"if_autoplay\":{\"value\":\"0\",\"source\":2},\"genre_tag\":{\"key\":\"#genre_tag\"},\"recommend_reason_list\":{\"key\":\"#recommend_reason_list\"},\"src_material_id\":{\"key\":\"#group_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"},\"category_tab_type\":{\"source\":1,\"key\":\"#category_tab_type\"},\"gid\":{\"key\":\"#recommend_group_id\"},\"data_type\":{\"key\":\"#tag_0_data_type\"}}},\"elementType\":3,\"visible\":{\"key\":\"#show_common_tag_view\",\"resultType\":5}}]}],\"displayEvent\":{\"actionType\":2,\"reportEvents\":[{\"eventName\":\"show_unlimited_content\",\"once\":true},{\"eventName\":\"show_video\",\"once\":true}],\"reportMapper\":{\"src_material_id\":{\"key\":\"#group_id\"},\"recommend_reason_list\":{\"key\":\"#recommend_reason_list\"},\"unlimited_content_type\":{\"key\":\"#unlimited_content_type\"},\"recommend_info\":{\"key\":\"#recommend_info\"},\"recommend_group_id\":{\"key\":\"#recommend_group_id\"},\"if_autoplay\":{\"value\":\"0\",\"source\":2},\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"genre_tag\":{\"key\":\"#genre_tag\"},\"material_id\":{\"key\":\"#material_id\"},\"material_type\":{\"key\":\"#material_type\"},\"direction\":{\"source\":2,\"value\":\"vertical\"},\"gid\":{\"key\":\"#recommend_group_id\"},\"display_card\":{\"value\":\"dual_column_card\",\"source\":2},\"interactive_player\":{\"key\":\"#interactive_player\"},\"position\":{\"key\":\"#tab_name\",\"source\":1},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2}}},\"tapEvent\":{\"actionType\":1,\"actionList\":[{\"actionType\":2,\"reportEvents\":[{\"paramsMapper\":{\"click_to\":{\"key\":\"#unlimited_content_type\"}},\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true},{\"needPushPageInfo\":true,\"eventName\":\"click_video\"}],\"reportMapper\":{\"is_dynamic_card\":{\"value\":\"1\",\"source\":2},\"src_material_id\":{\"key\":\"#group_id\"},\"material_type\":{\"key\":\"#material_type\"},\"recommend_group_id\":{\"key\":\"#recommend_group_id\"},\"display_card\":{\"value\":\"dual_column_card\",\"source\":2},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"genre_tag\":{\"key\":\"#genre_tag\"},\"recommend_reason_list\":{\"key\":\"#recommend_reason_list\"},\"unlimited_content_type\":{\"key\":\"#unlimited_content_type\"},\"material_id\":{\"key\":\"#material_id\"},\"interactive_player\":{\"key\":\"#interactive_player\"},\"position\":{\"key\":\"#tab_name\",\"source\":1},\"direction\":{\"value\":\"vertical\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"gid\":{\"key\":\"#recommend_group_id\"},\"if_autoplay\":{\"value\":\"0\",\"source\":2}}},{\"nativeMethod\":{\"methodName\":\"short_video_play_from_distribution\"},\"actionType\":10}]},\"longPressEvent\":{\"type\":2,\"reportMapper\":{\"genre_tag\":{\"key\":\"#genre_tag\"},\"recommend_reason_list\":{\"key\":\"#recommend_reason_list\"},\"src_material_id\":{\"key\":\"#group_id\"},\"material_id\":{\"key\":\"#material_id\"},\"material_type\":{\"key\":\"#material_type\"},\"recommend_group_id\":{\"key\":\"#recommend_group_id\"},\"gid\":{\"key\":\"#recommend_group_id\"},\"display_card\":{\"source\":2,\"value\":\"dual_column_card\"},\"if_autoplay\":{\"value\":\"0\",\"source\":2},\"unlimited_content_type\":{\"key\":\"#unlimited_content_type\"},\"direction\":{\"value\":\"vertical\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"if_outside_show_book\":{\"value\":\"0\",\"source\":2},\"is_dynamic_card\":{\"source\":2,\"value\":\"1\"}},\"response\":{\"extraParamsMapper\":{\"group_id\":{\"key\":\"#group_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}}}}}"
   },
   "outbook_forum": {
    "ConfigValue": "{\"rootElement\":{\"layoutConfig\":{\"width\":-1,\"height\":-2,\"cornerRadius\":8},\"children\":[{\"imageConfig\":{\"darkUrl\":{\"value\":\"https://p3-novel.byteimg.com/origin/novel-static/452edaa71f0acc58032ad0091915b52a\",\"source\":2},\"disableDarkMask\":true,\"source\":1,\"url\":{\"value\":\"https://p3-novel.byteimg.com/origin/novel-static/00aa3ce430a40acb5bcd0bc21bff9e16\",\"source\":2}},\"layoutConfig\":{\"width\":-1,\"height\":-1},\"elementType\":1,\"visible\":{\"key\":\"#show_default_bg_image\",\"source\":1,\"resultType\":5}},{\"children\":[{\"displayEvent\":{\"reportMapper\":{\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"post_id\":{\"key\":\"#post_id_0\"},\"second_tab_name\":{\"source\":2,\"value\":\"guess_you_like\"},\"recommend_info\":{\"key\":\"#post_recommend_info_0\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_book_id\"},\"post_type\":{\"key\":\"#post_report_type_0\"},\"cover_url\":{\"key\":\"#post_cover_url_0\"},\"cover_type\":{\"key\":\"#cover_report_type_0\"},\"cover_id\":{\"key\":\"#post_cover_id_0\",\"resultType\":3}},\"reportEvents\":[{\"eventName\":\"impr_post\",\"once\":true}],\"type\":1},\"tapEvent\":{\"type\":2,\"actionType\":1,\"actionList\":[{\"reportMapper\":{\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"post_id\":{\"key\":\"#post_id_0\"},\"cover_url\":{\"key\":\"#post_cover_url_0\"},\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"recommend_info\":{\"key\":\"#post_recommend_info_0\"},\"book_id\":{\"key\":\"#forum_book_id\"},\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"post_type\":{\"key\":\"#post_report_type_0\"},\"cover_type\":{\"key\":\"#cover_report_type_0\"},\"cover_id\":{\"key\":\"#post_cover_id_0\",\"resultType\":3}},\"reportEvents\":[{\"needPushPageInfo\":true,\"paramsMapper\":{\"click_to\":{\"value\":\"book_forum_post\",\"source\":2}},\"eventName\":\"click_unlimited_content\"}],\"type\":2,\"actionType\":2},{\"actionType\":3,\"response\":{\"schemaProvider\":{\"key\":\"#post_schema_0\"}},\"type\":2}]},\"longPressEvent\":{\"type\":3},\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":55,\"heightValueFinder\":{\"source\":1,\"key\":\"#post_cover_height\",\"resultType\":4},\"orientation\":0},\"children\":[{\"elementType\":101,\"layoutConfig\":{\"cornerRadius\":4,\"width\":40,\"widthValueFinder\":{\"source\":1,\"key\":\"#post_cover_width\",\"resultType\":4},\"height\":55,\"heightValueFinder\":{\"source\":1,\"key\":\"#post_cover_height\",\"resultType\":4}},\"children\":[{\"visible\":{\"key\":\"#show_cover_image_0\",\"resultType\":5},\"imageConfig\":{\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\",\"disableDarkMask\":true,\"source\":1,\"url\":{\"key\":\"#post_cover_url_0\"},\"placeholder\":\"dynamic_double_row_image_placeholder\"},\"layoutConfig\":{\"width\":-1,\"height\":-1,\"degradeAdapt\":true},\"elementType\":1},{\"elementType\":3,\"visible\":{\"resultType\":5,\"key\":\"#show_cover_template_0\"},\"componentConfig\":{\"type\":6,\"componentSpecialConfig\":\"{\\\"configId\\\":{\\\"key\\\":\\\"#cover_template_config_id_0\\\",\\\"source\\\":0},\\\"ratio\\\":1.4,\\\"useDefault\\\":true,\\\"params\\\":{\\\"key\\\":\\\"#cover_template_params_0\\\",\\\"source\\\":0,\\\"resultType\\\":2}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2}}]},{\"elementType\":101,\"layoutConfig\":{\"weight\":1,\"margin\":{\"left\":8},\"width\":0,\"height\":55,\"heightValueFinder\":{\"source\":1,\"key\":\"#post_cover_height\",\"resultType\":4}},\"children\":[{\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"layoutGravity\":16},\"children\":[{\"elementType\":2,\"labelConfig\":{\"textProvider\":{\"key\":\"#post_title_0\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12},\"paragraphStyle\":{\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}}},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"elementType\":3,\"componentConfig\":{\"type\":2,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#post_reason_list_0\\\"},\\\"ellipsisIndex\\\":2,\\\"itemLabelConfig\\\":{\\\"font\\\":{\\\"pointSize\\\":10},\\\"textColor\\\":{\\\"hex\\\":[\\\"#D7A461FF\\\"],\\\"darkHex\\\":[\\\"#A8804CFF\\\"],\\\"customValueFinder\\\":{\\\"source\\\":1,\\\"key\\\":\\\"#sub_info_color_2\\\"}}}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"margin\":{\"top\":4}}}],\"elementType\":100,\"visible\":{\"key\":\"#show_post_reason_0\",\"resultType\":5}},{\"visible\":{\"key\":\"#show_post_reason_0_invert\",\"resultType\":5},\"labelConfig\":{\"paragraphStyle\":{\"lineSpace\":3},\"textColor\":{\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"},\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"]},\"textProvider\":{\"key\":\"#post_title_0\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12}},\"layoutConfig\":{\"height\":-2,\"layoutGravity\":16,\"width\":-1},\"elementType\":2}]}]},{\"elementType\":100,\"layoutConfig\":{\"orientation\":0,\"margin\":{\"top\":14},\"width\":-1,\"height\":55,\"heightValueFinder\":{\"source\":1,\"key\":\"#post_cover_height\",\"resultType\":4}},\"children\":[{\"children\":[{\"elementType\":1,\"visible\":{\"key\":\"#show_cover_image_1\",\"resultType\":5},\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"#post_cover_url_1\"},\"placeholder\":\"dynamic_double_row_image_placeholder\",\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\",\"disableDarkMask\":true},\"layoutConfig\":{\"width\":-1,\"height\":-1,\"degradeAdapt\":true}},{\"elementType\":3,\"visible\":{\"key\":\"#show_cover_template_1\",\"resultType\":5},\"componentConfig\":{\"type\":6,\"componentSpecialConfig\":\"{\\\"configId\\\":{\\\"key\\\":\\\"#cover_template_config_id_1\\\",\\\"source\\\":0},\\\"ratio\\\":1.4,\\\"useDefault\\\":true,\\\"params\\\":{\\\"key\\\":\\\"#cover_template_params_1\\\",\\\"source\\\":0,\\\"resultType\\\":2}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2}}],\"elementType\":101,\"layoutConfig\":{\"width\":40,\"widthValueFinder\":{\"source\":1,\"key\":\"#post_cover_width\",\"resultType\":4},\"height\":55,\"heightValueFinder\":{\"resultType\":4,\"source\":1,\"key\":\"#post_cover_height\"},\"cornerRadius\":4}},{\"elementType\":101,\"layoutConfig\":{\"width\":0,\"height\":55,\"heightValueFinder\":{\"source\":1,\"key\":\"#post_cover_height\",\"resultType\":4},\"weight\":1,\"margin\":{\"left\":8}},\"children\":[{\"elementType\":100,\"visible\":{\"key\":\"#show_post_reason_1\",\"resultType\":5},\"layoutConfig\":{\"orientation\":1,\"layoutGravity\":16,\"width\":-1,\"height\":-2},\"children\":[{\"elementType\":2,\"labelConfig\":{\"textProvider\":{\"key\":\"#post_title_1\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12},\"paragraphStyle\":{\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}}},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"elementType\":3,\"componentConfig\":{\"type\":2,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#post_reason_list_1\\\"},\\\"ellipsisIndex\\\":2,\\\"itemLabelConfig\\\":{\\\"font\\\":{\\\"pointSize\\\":10},\\\"textColor\\\":{\\\"hex\\\":[\\\"#D7A461FF\\\"],\\\"darkHex\\\":[\\\"#A8804CFF\\\"],\\\"customValueFinder\\\":{\\\"source\\\":1,\\\"key\\\":\\\"#sub_info_color_2\\\"}}}}\"},\"layoutConfig\":{\"height\":-2,\"margin\":{\"top\":4},\"width\":-1}}]},{\"elementType\":2,\"visible\":{\"key\":\"#show_post_reason_1_invert\",\"resultType\":5},\"labelConfig\":{\"paragraphStyle\":{\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}},\"textProvider\":{\"key\":\"#post_title_1\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12}},\"layoutConfig\":{\"height\":-2,\"layoutGravity\":16,\"width\":-1}}]}],\"displayEvent\":{\"type\":1,\"reportMapper\":{\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"post_id\":{\"key\":\"#post_id_1\"},\"cover_url\":{\"key\":\"#post_cover_url_1\"},\"cover_type\":{\"key\":\"#cover_report_type_1\"},\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"recommend_info\":{\"key\":\"#post_recommend_info_1\"},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_book_id\"},\"forum_position\":{\"source\":2,\"value\":\"unlimited\"},\"post_type\":{\"key\":\"#post_report_type_1\"},\"cover_id\":{\"key\":\"#post_cover_id_1\",\"resultType\":3},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2}},\"reportEvents\":[{\"eventName\":\"impr_post\",\"once\":true}]},\"tapEvent\":{\"type\":2,\"actionType\":1,\"actionList\":[{\"type\":2,\"actionType\":2,\"reportMapper\":{\"book_id\":{\"key\":\"#forum_book_id\"},\"cover_url\":{\"key\":\"#post_cover_url_1\"},\"cover_type\":{\"key\":\"#cover_report_type_1\"},\"cover_id\":{\"key\":\"#post_cover_id_1\",\"resultType\":3},\"recommend_info\":{\"key\":\"#post_recommend_info_1\"},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"post_id\":{\"key\":\"#post_id_1\"},\"post_type\":{\"key\":\"#post_report_type_1\"},\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2}},\"reportEvents\":[{\"needPushPageInfo\":true,\"paramsMapper\":{\"click_to\":{\"value\":\"book_forum_post\",\"source\":2}},\"eventName\":\"click_unlimited_content\"}]},{\"actionType\":3,\"response\":{\"schemaProvider\":{\"key\":\"#post_schema_1\"}},\"type\":2}]},\"longPressEvent\":{\"type\":3}},{\"layoutConfig\":{\"width\":-1,\"height\":55,\"heightValueFinder\":{\"source\":1,\"key\":\"#post_cover_height\",\"resultType\":4},\"orientation\":0,\"margin\":{\"top\":14}},\"children\":[{\"children\":[{\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"#post_cover_url_2\"},\"placeholder\":\"dynamic_double_row_image_placeholder\",\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\",\"disableDarkMask\":true},\"layoutConfig\":{\"width\":-1,\"height\":-1,\"degradeAdapt\":true},\"elementType\":1,\"visible\":{\"resultType\":5,\"key\":\"#show_cover_image_2\"}},{\"visible\":{\"key\":\"#show_cover_template_2\",\"resultType\":5},\"componentConfig\":{\"type\":6,\"componentSpecialConfig\":\"{\\\"configId\\\":{\\\"key\\\":\\\"#cover_template_config_id_2\\\",\\\"source\\\":0},\\\"ratio\\\":1.4,\\\"useDefault\\\":true,\\\"params\\\":{\\\"key\\\":\\\"#cover_template_params_2\\\",\\\"source\\\":0,\\\"resultType\\\":2}}\"},\"layoutConfig\":{\"height\":-2,\"width\":-1},\"elementType\":3}],\"elementType\":101,\"layoutConfig\":{\"height\":55,\"heightValueFinder\":{\"source\":1,\"key\":\"#post_cover_height\",\"resultType\":4},\"cornerRadius\":4,\"width\":40,\"widthValueFinder\":{\"source\":1,\"key\":\"#post_cover_width\",\"resultType\":4}}},{\"elementType\":101,\"layoutConfig\":{\"height\":55,\"heightValueFinder\":{\"key\":\"#post_cover_height\",\"resultType\":4,\"source\":1},\"weight\":1,\"margin\":{\"left\":8},\"width\":0},\"children\":[{\"visible\":{\"key\":\"#show_post_reason_2\",\"resultType\":5},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"layoutGravity\":16},\"children\":[{\"labelConfig\":{\"textProvider\":{\"key\":\"#post_title_2\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12},\"paragraphStyle\":{\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}}},\"layoutConfig\":{\"width\":-1,\"height\":-2},\"elementType\":2},{\"elementType\":3,\"componentConfig\":{\"type\":2,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#post_reason_list_2\\\"},\\\"ellipsisIndex\\\":2,\\\"itemLabelConfig\\\":{\\\"font\\\":{\\\"pointSize\\\":10},\\\"textColor\\\":{\\\"hex\\\":[\\\"#D7A461FF\\\"],\\\"darkHex\\\":[\\\"#A8804CFF\\\"],\\\"customValueFinder\\\":{\\\"source\\\":1,\\\"key\\\":\\\"#sub_info_color_2\\\"}}}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"margin\":{\"top\":4}}}],\"elementType\":100},{\"labelConfig\":{\"paragraphStyle\":{\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}},\"textProvider\":{\"key\":\"#post_title_2\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12}},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"layoutGravity\":16},\"elementType\":2,\"visible\":{\"key\":\"#show_post_reason_2_invert\",\"resultType\":5}}]}],\"displayEvent\":{\"reportEvents\":[{\"eventName\":\"impr_post\",\"once\":true}],\"type\":1,\"reportMapper\":{\"book_id\":{\"key\":\"#forum_book_id\"},\"post_id\":{\"key\":\"#post_id_2\"},\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"post_type\":{\"key\":\"#post_report_type_2\"},\"cover_url\":{\"key\":\"#post_cover_url_2\"},\"cover_type\":{\"key\":\"#cover_report_type_2\"},\"cover_id\":{\"key\":\"#post_cover_id_2\",\"resultType\":3},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"recommend_info\":{\"key\":\"#post_recommend_info_2\"},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"consume_forum_id\":{\"key\":\"#forum_id\"}}},\"tapEvent\":{\"actionType\":1,\"actionList\":[{\"type\":2,\"actionType\":2,\"reportMapper\":{\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"recommend_info\":{\"key\":\"#post_recommend_info_2\"},\"forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_book_id\"},\"post_id\":{\"key\":\"#post_id_2\"},\"post_type\":{\"key\":\"#post_report_type_2\"},\"cover_url\":{\"key\":\"#post_cover_url_2\"},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"status\":{\"source\":2,\"value\":\"outside_forum\"},\"cover_type\":{\"key\":\"#cover_report_type_2\"},\"cover_id\":{\"key\":\"#post_cover_id_2\",\"resultType\":3}},\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true,\"paramsMapper\":{\"click_to\":{\"source\":2,\"value\":\"book_forum_post\"}}}]},{\"response\":{\"schemaProvider\":{\"key\":\"#post_schema_2\"}},\"type\":2,\"actionType\":3}],\"type\":2},\"longPressEvent\":{\"type\":3},\"elementType\":100},{\"elementType\":100,\"backgroundColor\":{\"hex\":[\"#FFF1EBFF\"],\"darkHex\":[\"#4A2D21FF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#tag_bg_color\"}},\"layoutConfig\":{\"height\":28,\"orientation\":0,\"layoutGravity\":16,\"contentGravity\":16,\"margin\":{\"top\":14},\"padding\":{\"top\":6,\"left\":12,\"bottom\":6,\"right\":10},\"cornerRadius\":14,\"width\":-2},\"children\":[{\"elementType\":3,\"labelConfig\":{\"font\":{\"pointSize\":12,\"fontStyle\":1},\"textColor\":{\"customValueFinder\":{\"source\":1,\"key\":\"#text_highlight_color\"},\"hex\":[\"#FA6725FF\"],\"darkHex\":[\"#CC561FFF\"]},\"numberOfLines\":1},\"componentConfig\":{\"type\":3,\"componentSpecialConfig\":\"{\\\"text\\\":{\\\"key\\\":\\\"#forum_title\\\"},\\\"format\\\":\\\"%s书圈\\\"}\"},\"layoutConfig\":{\"width\":0,\"height\":-2,\"weight\":1,\"fit\":true,\"layoutGravity\":16}},{\"elementType\":1,\"imageConfig\":{\"name\":\"dynamic_global_next10\",\"tintColor\":{\"darkHex\":[\"#CC561FFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#text_highlight_color\"},\"hex\":[\"#FA6725FF\"]}},\"layoutConfig\":{\"width\":10,\"height\":10,\"layoutGravity\":16,\"margin\":{\"left\":2}}}],\"tapEvent\":{\"type\":2,\"reportMapper\":{\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"book_id\":{\"key\":\"#forum_book_id\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"}},\"reportEvents\":[{\"paramsMapper\":{\"click_to\":{\"value\":\"book_forum_page\",\"source\":2},\"post_id\":{\"key\":\"#all_post_ids\"}},\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true}],\"response\":{\"schemaProvider\":{\"key\":\"#forum_jump_schema\"}}}}],\"elementType\":100,\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"padding\":{\"top\":16,\"left\":10,\"bottom\":16,\"right\":10}}}],\"displayEvent\":{\"type\":1,\"actionType\":1,\"actionList\":[{\"actionType\":2,\"reportMapper\":{\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"book_id\":{\"key\":\"#forum_book_id\"},\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"}},\"reportEvents\":[{\"eventName\":\"show_unlimited_content\",\"once\":true,\"paramsMapper\":{\"post_id\":{\"key\":\"#all_post_ids\"}}}]},{\"reportEvents\":[{\"once\":true,\"eventName\":\"impr_forum_entrance\"}],\"actionType\":2,\"reportMapper\":{\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"second_tab_name\":{\"value\":\"guess_you_like\",\"source\":2},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_book_id\"}}}]},\"tapEvent\":{\"type\":2,\"reportMapper\":{\"forum_position\":{\"value\":\"unlimited\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"second_tab_name\":{\"source\":2,\"value\":\"guess_you_like\"},\"enter_from\":{\"value\":\"guess_you_like\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_book_id\"}},\"reportEvents\":[{\"paramsMapper\":{\"click_to\":{\"value\":\"book_forum_page\",\"source\":2},\"post_id\":{\"key\":\"#all_post_ids\"}},\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true}],\"response\":{\"schemaProvider\":{\"key\":\"#forum_jump_schema\"}}},\"longPressEvent\":{\"type\":3},\"name\":\"book_forum_root\",\"elementType\":101,\"backgroundColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#1C1C1CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#card_bg_color\"}}}}"
   },
   "outbook_forum_v3": {
    "ConfigValue": "{\"rootElement\":{\"elementType\":101,\"backgroundColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#1C1C1CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#card_bg_color\"}},\"layoutConfig\":{\"height\":-2,\"cornerRadius\":8,\"width\":-1},\"children\":[{\"name\":\"header_background\",\"elementType\":1,\"visible\":{\"key\":\"#is_header_bg_visible\",\"source\":1,\"resultType\":5},\"imageConfig\":{\"source\":1,\"url\":{\"value\":\"https://lf3-reading.fqnovelstatic.com/obj/novel-common/img_611_staggered_topic_card_bg_feeling.png\",\"source\":2},\"ratio\":0.58,\"disableDarkMask\":true},\"layoutConfig\":{\"width\":-1,\"height\":-2}},{\"name\":\"header_background_theme_cover\",\"elementType\":0,\"backgroundColor\":{\"hex\":[\"#00000000\"],\"darkHex\":[\"#1C1C1CFF\"],\"customValueFinder\":{\"key\":\"#card_bg_color\",\"source\":1}},\"layoutConfig\":{\"width\":-1,\"height\":120,\"disableAdapt\":true,\"layoutGravity\":5}},{\"children\":[{\"name\":\"forum_header\",\"elementType\":101,\"layoutConfig\":{\"width\":-1,\"height\":-2},\"children\":[{\"layoutConfig\":{\"width\":-1,\"height\":-2,\"layoutGravity\":5},\"name\":\"forum_title\",\"elementType\":3,\"labelConfig\":{\"paragraphStyle\":{\"lineMultiply\":1.4,\"lineSpace\":4},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}},\"numberOfLines\":2,\"font\":{\"fontStyle\":1,\"pointSize\":14}},\"componentConfig\":{\"componentSpecialConfig\":\"{\\\"text\\\":{\\\"key\\\":\\\"#forum_title_without_suffix\\\"},\\\"format\\\":\\\"%s圈\\\",\\\"tagSpacing\\\":6,\\\"tagElement\\\":{\\\"name\\\":\\\"forum_badge\\\",\\\"elementType\\\":100,\\\"backgroundColor\\\":{\\\"hex\\\":[\\\"#FA67251A\\\"],\\\"darkHex\\\":[\\\"#CC561F33\\\"],\\\"customValueFinder\\\":{\\\"source\\\":1,\\\"key\\\":\\\"#tag_bg_color\\\"}},\\\"layoutConfig\\\":{\\\"width\\\":-2,\\\"height\\\":-2,\\\"orientation\\\":0,\\\"padding\\\":{\\\"top\\\":2,\\\"left\\\":4,\\\"bottom\\\":2,\\\"right\\\":4},\\\"margin\\\":{\\\"top\\\":2},\\\"cornerRadius\\\":2,\\\"layoutGravity\\\":5},\\\"children\\\":[{\\\"name\\\":\\\"forum_badge_text\\\",\\\"elementType\\\":2,\\\"labelConfig\\\":{\\\"textProvider\\\":{\\\"value\\\":\\\"书圈\\\",\\\"source\\\":2},\\\"numberOfLines\\\":1,\\\"font\\\":{\\\"pointSize\\\":9,\\\"fontStyle\\\":1},\\\"paragraphStyle\\\":{\\\"lineMultiply\\\":1.333},\\\"textColor\\\":{\\\"hex\\\":[\\\"#FA6725FF\\\"],\\\"darkHex\\\":[\\\"#CC561FFF\\\"],\\\"customValueFinder\\\":{\\\"source\\\":1,\\\"key\\\":\\\"#text_highlight_color\\\"}}},\\\"layoutConfig\\\":{\\\"width\\\":-2,\\\"height\\\":-2}}]}}\",\"type\":13}}]},{\"name\":\"post_list\",\"elementType\":100,\"layoutConfig\":{\"orientation\":1,\"margin\":{\"top\":12},\"width\":-1,\"height\":-2},\"children\":[{\"tapEvent\":{\"reportMapper\":{\"click_to\":{\"source\":2,\"value\":\"book_forum_post\"},\"post_type\":{\"key\":\"#post_report_type_0\"},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"},\"recommend_info\":{\"key\":\"#post_recommend_info_0\"},\"cover_url\":{\"key\":\"#post_cover_url_0\"},\"cover_id\":{\"key\":\"#post_cover_id_0\",\"resultType\":3},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_post\",\"source\":2},\"post_id\":{\"key\":\"#post_id_0\"},\"cover_type\":{\"key\":\"#cover_report_type_0\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"recommend_group_id\":{\"key\":\"#group_id\"},\"status\":{\"value\":\"outside_forum\",\"source\":2}},\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true}],\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"#post_schema_0\"}}},\"longPressEvent\":{\"type\":3,\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"book_id\":{\"key\":\"#forum_relative_id\"},\"post_id\":{\"key\":\"#all_post_ids\"},\"forum_position_secondary\":{\"source\":2,\"value\":\"book_forum_card_button\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"status\":{\"value\":\"outside_forum\",\"source\":2}},\"response\":{\"extraParamsMapper\":{\"group_id\":{\"key\":\"#group_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}}},\"name\":\"post_row_0\",\"elementType\":100,\"visible\":{\"key\":\"#show_post_0\",\"resultType\":5},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":0},\"children\":[{\"elementType\":1,\"imageConfig\":{\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\",\"disableDarkMask\":true,\"source\":1,\"url\":{\"key\":\"#post_cover_url_0\"},\"placeholder\":\"dynamic_double_row_image_placeholder\"},\"borderLayer\":{\"color\":{\"hex\":[\"#0000000F\"],\"darkHex\":[\"#FFFFFF1F\"]},\"width\":0.5},\"layoutConfig\":{\"cornerRadius\":4,\"layoutGravity\":1,\"degradeAdapt\":true,\"width\":40,\"height\":56},\"name\":\"post_cover_0\"},{\"layoutConfig\":{\"height\":-2,\"weight\":1,\"orientation\":1,\"margin\":{\"left\":8},\"layoutGravity\":1,\"width\":0},\"children\":[{\"layoutConfig\":{\"width\":-1,\"height\":-2},\"name\":\"post_title_0\",\"elementType\":2,\"labelConfig\":{\"textProvider\":{\"key\":\"#post_title_0\"},\"numberOfLines\":2,\"font\":{\"fontStyle\":0,\"pointSize\":12},\"paragraphStyle\":{\"lineMultiply\":1.667,\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}}}},{\"visible\":{\"key\":\"#show_post_reason_0\",\"resultType\":5},\"labelConfig\":{\"font\":{\"pointSize\":10,\"fontStyle\":0},\"textColor\":{\"hex\":[\"#D7A461FF\"],\"darkHex\":[\"#A8804CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#sub_info_color_2\"}},\"highlightTextColor\":{\"hex\":[\"#D7A461FF\"],\"darkHex\":[\"#A8804CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#sub_info_color_2\"}}},\"componentConfig\":{\"type\":12,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#post_reason_list_0\\\"}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"margin\":{\"top\":4}},\"name\":\"post_reason_0\",\"elementType\":3}],\"name\":\"post_text_column_0\",\"elementType\":100}],\"displayEvent\":{\"type\":1,\"reportMapper\":{\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"post_type\":{\"key\":\"#post_report_type_0\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"cover_url\":{\"key\":\"#post_cover_url_0\"},\"cover_type\":{\"key\":\"#cover_report_type_0\"},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_post\",\"source\":2},\"book_id\":{\"key\":\"#forum_relative_id\"},\"post_id\":{\"key\":\"#post_id_0\"},\"recommend_info\":{\"key\":\"#post_recommend_info_0\"},\"cover_id\":{\"resultType\":3,\"key\":\"#post_cover_id_0\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2}},\"reportEvents\":[{\"eventName\":\"impr_post\",\"once\":true}]}},{\"elementType\":100,\"visible\":{\"key\":\"#show_post_1\",\"resultType\":5},\"layoutConfig\":{\"margin\":{\"top\":14},\"width\":-1,\"height\":-2,\"orientation\":0},\"children\":[{\"layoutConfig\":{\"width\":40,\"height\":56,\"cornerRadius\":4,\"layoutGravity\":1,\"degradeAdapt\":true},\"name\":\"post_cover_1\",\"elementType\":1,\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"#post_cover_url_1\"},\"placeholder\":\"dynamic_double_row_image_placeholder\",\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\",\"disableDarkMask\":true},\"borderLayer\":{\"width\":0.5,\"color\":{\"hex\":[\"#0000000F\"],\"darkHex\":[\"#FFFFFF1F\"]}}},{\"children\":[{\"labelConfig\":{\"textProvider\":{\"key\":\"#post_title_1\"},\"numberOfLines\":2,\"font\":{\"pointSize\":12,\"fontStyle\":0},\"paragraphStyle\":{\"lineMultiply\":1.667,\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"key\":\"#main_text_color\",\"source\":1}}},\"layoutConfig\":{\"width\":-1,\"height\":-2},\"name\":\"post_title_1\",\"elementType\":2},{\"name\":\"post_reason_1\",\"elementType\":3,\"visible\":{\"key\":\"#show_post_reason_1\",\"resultType\":5},\"labelConfig\":{\"highlightTextColor\":{\"hex\":[\"#D7A461FF\"],\"darkHex\":[\"#A8804CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#sub_info_color_2\"}},\"font\":{\"pointSize\":10,\"fontStyle\":0},\"textColor\":{\"hex\":[\"#D7A461FF\"],\"darkHex\":[\"#A8804CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#sub_info_color_2\"}}},\"componentConfig\":{\"type\":12,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#post_reason_list_1\\\"}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"margin\":{\"top\":4}}}],\"name\":\"post_text_column_1\",\"elementType\":100,\"layoutConfig\":{\"margin\":{\"left\":8},\"layoutGravity\":1,\"width\":0,\"height\":-2,\"weight\":1,\"orientation\":1}}],\"displayEvent\":{\"type\":1,\"reportMapper\":{\"status\":{\"value\":\"outside_forum\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"},\"post_type\":{\"key\":\"#post_report_type_1\"},\"recommend_info\":{\"key\":\"#post_recommend_info_1\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"cover_url\":{\"key\":\"#post_cover_url_1\"},\"cover_id\":{\"key\":\"#post_cover_id_1\",\"resultType\":3},\"unlimited_content_type\":{\"value\":\"book_forum_post\",\"source\":2},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"post_id\":{\"key\":\"#post_id_1\"},\"cover_type\":{\"key\":\"#cover_report_type_1\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2}},\"reportEvents\":[{\"eventName\":\"impr_post\",\"once\":true}]},\"tapEvent\":{\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true}],\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"#post_schema_1\"}},\"reportMapper\":{\"consume_forum_id\":{\"key\":\"#forum_id\"},\"post_id\":{\"key\":\"#post_id_1\"},\"recommend_info\":{\"key\":\"#post_recommend_info_1\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"book_id\":{\"key\":\"#forum_relative_id\"},\"unlimited_content_type\":{\"value\":\"book_forum_post\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"cover_url\":{\"key\":\"#post_cover_url_1\"},\"cover_id\":{\"key\":\"#post_cover_id_1\",\"resultType\":3},\"post_type\":{\"key\":\"#post_report_type_1\"},\"cover_type\":{\"key\":\"#cover_report_type_1\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"click_to\":{\"value\":\"book_forum_post\",\"source\":2}}},\"longPressEvent\":{\"type\":3,\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"post_id\":{\"key\":\"#all_post_ids\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"}},\"response\":{\"extraParamsMapper\":{\"group_id\":{\"key\":\"#group_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}}},\"name\":\"post_row_1\"},{\"elementType\":100,\"visible\":{\"key\":\"#show_post_2\",\"resultType\":5},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":0,\"margin\":{\"top\":14}},\"children\":[{\"name\":\"post_cover_2\",\"elementType\":1,\"imageConfig\":{\"disableDarkMask\":true,\"source\":1,\"url\":{\"key\":\"#post_cover_url_2\"},\"placeholder\":\"dynamic_double_row_image_placeholder\",\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\"},\"borderLayer\":{\"width\":0.5,\"color\":{\"hex\":[\"#0000000F\"],\"darkHex\":[\"#FFFFFF1F\"]}},\"layoutConfig\":{\"cornerRadius\":4,\"layoutGravity\":1,\"degradeAdapt\":true,\"width\":40,\"height\":56}},{\"layoutConfig\":{\"weight\":1,\"orientation\":1,\"margin\":{\"left\":8},\"layoutGravity\":1,\"width\":0,\"height\":-2},\"children\":[{\"labelConfig\":{\"numberOfLines\":2,\"font\":{\"pointSize\":12,\"fontStyle\":0},\"paragraphStyle\":{\"lineMultiply\":1.667,\"lineSpace\":3},\"textColor\":{\"hex\":[\"#1B1B1BFF\"],\"darkHex\":[\"#FFFFFFCC\"],\"customValueFinder\":{\"source\":1,\"key\":\"#main_text_color\"}},\"textProvider\":{\"key\":\"#post_title_2\"}},\"layoutConfig\":{\"width\":-1,\"height\":-2},\"name\":\"post_title_2\",\"elementType\":2},{\"visible\":{\"key\":\"#show_post_reason_2\",\"resultType\":5},\"labelConfig\":{\"highlightTextColor\":{\"darkHex\":[\"#A8804CFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#sub_info_color_2\"},\"hex\":[\"#D7A461FF\"]},\"font\":{\"pointSize\":10,\"fontStyle\":0},\"textColor\":{\"hex\":[\"#D7A461FF\"],\"darkHex\":[\"#A8804CFF\"],\"customValueFinder\":{\"key\":\"#sub_info_color_2\",\"source\":1}}},\"componentConfig\":{\"type\":12,\"componentSpecialConfig\":\"{\\\"tagDataMapper\\\":{\\\"key\\\":\\\"#post_reason_list_2\\\"}}\"},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"margin\":{\"top\":4}},\"name\":\"post_reason_2\",\"elementType\":3}],\"name\":\"post_text_column_2\",\"elementType\":100}],\"displayEvent\":{\"type\":1,\"reportMapper\":{\"forum_id\":{\"key\":\"#forum_id\"},\"recommend_info\":{\"key\":\"#post_recommend_info_2\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"cover_type\":{\"key\":\"#cover_report_type_2\"},\"cover_id\":{\"resultType\":3,\"key\":\"#post_cover_id_2\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_post\",\"source\":2},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"post_id\":{\"key\":\"#post_id_2\"},\"post_type\":{\"key\":\"#post_report_type_2\"},\"cover_url\":{\"key\":\"#post_cover_url_2\"}},\"reportEvents\":[{\"eventName\":\"impr_post\",\"once\":true}]},\"tapEvent\":{\"response\":{\"schemaProvider\":{\"key\":\"#post_schema_2\"}},\"reportMapper\":{\"forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"},\"recommend_info\":{\"key\":\"#post_recommend_info_2\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"cover_id\":{\"key\":\"#post_cover_id_2\",\"resultType\":3},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"post_type\":{\"key\":\"#post_report_type_2\"},\"cover_type\":{\"key\":\"#cover_report_type_2\"},\"unlimited_content_type\":{\"value\":\"book_forum_post\",\"source\":2},\"cover_url\":{\"key\":\"#post_cover_url_2\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"click_to\":{\"value\":\"book_forum_post\",\"source\":2},\"post_id\":{\"key\":\"#post_id_2\"},\"status\":{\"value\":\"outside_forum\",\"source\":2}},\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true}],\"type\":2},\"longPressEvent\":{\"response\":{\"extraParamsMapper\":{\"group_id\":{\"key\":\"#group_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}},\"type\":3,\"reportMapper\":{\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"book_id\":{\"key\":\"#forum_relative_id\"},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"post_id\":{\"key\":\"#all_post_ids\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2}}},\"name\":\"post_row_2\"}]},{\"elementType\":100,\"backgroundColor\":{\"hex\":[\"#FA67251A\"],\"darkHex\":[\"#CC561F33\"],\"customValueFinder\":{\"source\":1,\"key\":\"#tag_bg_color\"}},\"layoutConfig\":{\"width\":-2,\"padding\":{\"left\":16,\"bottom\":6,\"right\":8,\"top\":6},\"cornerRadius\":14,\"cornerRadiusValueFinder\":{\"source\":2,\"value\":\"0.5\",\"resultType\":4},\"height\":28,\"orientation\":0,\"margin\":{\"top\":12},\"layoutGravity\":16,\"heightValueFinder\":{\"key\":\"#forum_cta_height\",\"source\":1,\"resultType\":4}},\"children\":[{\"name\":\"forum_cta_text\",\"elementType\":2,\"labelConfig\":{\"numberOfLines\":1,\"font\":{\"pointSize\":12,\"fontStyle\":1},\"paragraphStyle\":{\"lineMultiply\":1.333},\"textColor\":{\"hex\":[\"#FA6725FF\"],\"darkHex\":[\"#CC561FFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#text_highlight_color\"}},\"textProvider\":{\"value\":\"去书圈\",\"source\":2}},\"layoutConfig\":{\"height\":-2,\"layoutGravity\":1,\"width\":-2}},{\"elementType\":1,\"imageConfig\":{\"tintColor\":{\"darkHex\":[\"#CC561FFF\"],\"customValueFinder\":{\"source\":1,\"key\":\"#text_highlight_color\"},\"hex\":[\"#FA6725FF\"]},\"disableDarkMask\":true,\"source\":0,\"name\":\"dynamic_global_next10\"},\"layoutConfig\":{\"width\":10,\"height\":10,\"margin\":{\"left\":2},\"layoutGravity\":16},\"name\":\"forum_cta_arrow\"}],\"tapEvent\":{\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"#forum_jump_schema\"}},\"reportMapper\":{\"recommend_group_id\":{\"key\":\"#group_id\"},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"post_id\":{\"key\":\"#all_post_ids\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"book_id\":{\"key\":\"#forum_relative_id\"},\"click_to\":{\"value\":\"book_forum_page\",\"source\":2}},\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true}]},\"longPressEvent\":{\"type\":3,\"reportMapper\":{\"status\":{\"value\":\"outside_forum\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"},\"post_id\":{\"key\":\"#all_post_ids\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"recommend_group_id\":{\"key\":\"#group_id\"},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"}},\"response\":{\"extraParamsMapper\":{\"group_id\":{\"key\":\"#group_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}}},\"name\":\"forum_cta\"}],\"name\":\"content\",\"elementType\":100,\"layoutConfig\":{\"orientation\":1,\"padding\":{\"top\":16,\"left\":10,\"bottom\":16,\"right\":10},\"width\":-1,\"height\":-2}}],\"displayEvent\":{\"type\":1,\"reportMapper\":{\"book_id\":{\"key\":\"#forum_relative_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"post_id\":{\"key\":\"#all_post_ids\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"}},\"reportEvents\":[{\"eventName\":\"show_unlimited_content\",\"once\":true},{\"eventName\":\"impr_forum_entrance\",\"once\":true}]},\"tapEvent\":{\"reportEvents\":[{\"eventName\":\"click_unlimited_content\",\"needPushPageInfo\":true}],\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"#forum_jump_schema\"}},\"reportMapper\":{\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"forum_id\":{\"key\":\"#forum_id\"},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"},\"post_id\":{\"key\":\"#all_post_ids\"},\"status\":{\"value\":\"outside_forum\",\"source\":2},\"click_to\":{\"value\":\"book_forum_page\",\"source\":2},\"recommend_info\":{\"key\":\"#recommend_info\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"forum_position\":{\"key\":\"#forum_position\",\"source\":1},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2}}},\"longPressEvent\":{\"type\":3,\"reportMapper\":{\"recommend_info\":{\"key\":\"#recommend_info\"},\"recommend_group_id\":{\"key\":\"#group_id\"},\"forum_id\":{\"key\":\"#forum_id\"},\"post_id\":{\"key\":\"#all_post_ids\"},\"forum_position_secondary\":{\"value\":\"book_forum_card_button\",\"source\":2},\"unlimited_content_type\":{\"value\":\"book_forum_card\",\"source\":2},\"consume_forum_id\":{\"key\":\"#forum_id\"},\"book_id\":{\"key\":\"#forum_relative_id\"},\"status\":{\"value\":\"outside_forum\",\"source\":2}},\"response\":{\"extraParamsMapper\":{\"group_id\":{\"key\":\"#group_id\"},\"recommend_info\":{\"key\":\"#recommend_info\"}}}},\"name\":\"outbook_forum_v2_root\"}}"
   },
   "paragraph_card_v667": {
    "ConfigValue": "{\"rootElement\":{\"tapEvent\":{\"reportMapper\":{\"unlimited_content_type\":{\"value\":\"paragraph_comment\",\"source\":2},\"recommend_info\":{\"key\":\"recommend_info\"},\"book_id\":{\"key\":\"book_id\"},\"comment_id\":{\"key\":\"comment_id\"}},\"reportEvents\":[{\"needPushPageInfo\":true,\"paramsMapper\":{\"is_dynamic_card\":{\"source\":2,\"value\":\"1\"},\"click_to\":{\"value\":\"paragraph_comment_detail\",\"source\":2},\"position\":{\"value\":\"unlimited\",\"source\":2}},\"eventName\":\"click_unlimited_content\"}],\"type\":2,\"response\":{\"schemaProvider\":{\"key\":\"tap_event_schema\"},\"schemaParamMapper\":{\"groupId\":{\"key\":\"group_id\"},\"commentId\":{\"key\":\"comment_id\"},\"bookId\":{\"key\":\"book_id\"}}}},\"elementType\":100,\"backgroundColor\":{\"hex\":[\"#FFFFFFFF\"],\"darkHex\":[\"#1C1C1CFF\"]},\"layoutConfig\":{\"width\":-1,\"height\":-2,\"orientation\":1,\"cornerRadius\":8},\"children\":[{\"imageConfig\":{\"placeholder\":\"dynamic_double_row_image_placeholder\",\"darkPlaceholder\":\"dynamic_double_row_image_placeholder_dark\",\"ratio\":1.4,\"source\":1,\"url\":{\"key\":\"dsl_image_preload_single_cover\"}},\"layoutConfig\":{\"height\":-2,\"width\":-1},\"elementType\":1},{\"layoutConfig\":{\"margin\":{\"top\":8},\"padding\":{\"left\":10,\"right\":10},\"width\":-1,\"height\":-2},\"elementType\":2,\"labelConfig\":{\"textColor\":{\"hex\":[\"#000000FF\"],\"darkHex\":[\"#FFFFFFCC\"]},\"textProvider\":{\"key\":\"title\"},\"numberOfLines\":2,\"font\":{\"pointSize\":14,\"fontStyle\":1},\"paragraphStyle\":{\"lineSpace\":4}}},{\"elementType\":100,\"layoutConfig\":{\"height\":20,\"margin\":{\"bottom\":12,\"top\":4},\"padding\":{\"left\":10,\"right\":10},\"contentGravity\":\"1\",\"width\":-1},\"children\":[{\"layoutConfig\":{\"width\":12,\"height\":12,\"cornerRadius\":6},\"borderLayer\":{\"width\":0.5,\"color\":{\"hex\":[\"#0000000F\"],\"darkHex\":[\"#FFFFFF0F\"]}},\"imageConfig\":{\"source\":1,\"url\":{\"key\":\"avatar\"},\"placeholder\":\"dynamic_default_header_image\"},\"elementType\":1},{\"elementType\":3,\"layoutConfig\":{\"width\":0,\"height\":-2,\"weight\":1,\"margin\":{\"left\":4}},\"componentConfig\":{\"type\":2,\"componentSpecialConfig\":\"{\\\"tagDataList\\\":[{\\\"key\\\":\\\"user_name\\\"},{\\\"key\\\":\\\"sub_info\\\"}],\\\"ellipsisIndex\\\":1,\\\"itemLabelConfig\\\":{\\\"font\\\":{\\\"pointSize\\\":12},\\\"textColor\\\":{\\\"hex\\\":[\\\"#00000066\\\"],\\\"darkHex\\\":[\\\"#FFFFFF66\\\"]}}}\"}}]}],\"displayEvent\":{\"reportMapper\":{\"book_id\":{\"key\":\"book_id\"},\"comment_id\":{\"key\":\"comment_id\"},\"unlimited_content_type\":{\"value\":\"paragraph_comment\",\"source\":2},\"recommend_info\":{\"key\":\"recommend_info\"}},\"reportEvents\":[{\"paramsMapper\":{\"if_picture\":{\"value\":\"1\",\"source\":2},\"group_id\":{\"key\":\"group_id\"},\"paragraph_id\":{\"key\":\"paragraph_id\"},\"type\":{\"source\":2,\"value\":\"paragraph_comment\"},\"position\":{\"source\":2,\"value\":\"unlimited\"}},\"eventName\":\"impr_comment\",\"once\":true},{\"eventName\":\"show_unlimited_content\",\"once\":true,\"paramsMapper\":{\"is_dynamic_card\":{\"value\":\"1\",\"source\":2}}}],\"type\":1}}}"
  ... (再 117 行，完整见 raw/rank_data.json)
```

### `audio_chapter_info` — 有声章节(book_id+chapter_id)

- 入参：`{"book_id": "7143038691944959011", "chapter_id": "7173216089122439711"}`
- 结果：**api-error** | code=`101019` | message=`NO_THIS_TONE` | 耗时 0.78s
- 结构：`[]`
- 响应样例：

```json
{
 "code": 101019,
 "data": [],
 "message": "NO_THIS_TONE"
}
```

### `audio_play` — 音频播放(book_id+item_ids)

- 入参：`{"book_id": "7143038691944959011", "item_ids": "7173216089122439711"}`
- 结果：**ok** | code=`0` | message=`success` | 耗时 1.11s
- 结构：`{code: int, message: str(7)='success', video_info: {code: int, message: str(11)='invalid aid'}}`
- 响应样例：

```json
{
 "code": 0,
 "message": "success",
 "video_info": {
  "code": 403,
  "message": "invalid aid"
 }
}
```

### `audio_timepoint` — 音频时间点(book_id+item_id)

- 入参：`{"book_id": "7143038691944959011", "item_id": "7173216089122439711"}`
- 结果：**ok** | code=`0` | message=`SUCCESS` | 耗时 0.83s
- 结构：`{code: int, message: str(7)='SUCCESS', para_match_data: {audio_para_match_data: null, item_ids: {...1 keys}, text_para_match_data: {...1 keys}}}`
- 响应样例：

```json
{
 "code": 0,
 "message": "SUCCESS",
 "para_match_data": {
  "audio_para_match_data": null,
  "item_ids": {
   "7281195245084691518": {
    "2": 7295592952154328116
   }
  },
  "text_para_match_data": {
   "7281195245084691518": [
    {
     "container_index": 0,
     "element_index": 0,
     "element_order": 1,
     "item_id": 7295592952154328116,
     "item_idx": 2,
     "para": 0,
     "start_time": 0
    },
    {
     "container_index": 1,
     "element_index": 0,
     "element_order": 2,
     "item_id": 7295592952154328116,
     "item_idx": 2,
     "para": 1,
     "start_time": 26500
    },
    {
     "container_index": 2,
     "element_index": 0,
     "element_order": 3,
     "item_id": 7295592952154328116,
     "item_idx": 2,
     "para": 2,
     "start_time": 33520
    },
    {
     "container_index": 3,
     "element_index": 0,
     "element_order": 4,
     "item_id": 7295592952154328116,
     "item_idx": 2,
  ... (再 565 行，完整见 raw/audio_timepoint.json)
```

### `toutiao` — 头条号(item_ids)

- 入参：`{"item_ids": "7173216089122439711"}`
- 结果：**ok** | code=`0` | message=`success` | 耗时 1.05s
- 结构：`{audit_status: str(1)='1', chapter_type: str(1)='0', content: str(3478), content_decrypted: bool, group_id: str(19)='7173216089122439711', item_id: str(19)='7173216089122439711', novel_data: {ad_free_show: str(1)='0', ad_show_num: str(1)='3', author: str(5)='杀虫队队员', author_schema_url: str(453), author_thumb_url: str(79), auto_pay: str(1)='0', benefit_time: str(1)='0', book_id: str(19)='7143038691944959011', book_name: str(4)='十日终焉', category: str(4)='悬疑脑洞', category_id: int, chapter_title: str(6)='第1章 空屋', chapter_type: str(1)='0', column_schema_url: str(482), ...(+33)}, pay_status: {status: str(1)='2'}, play_schema_url: str(203), sub_genre: str(1)='1', title: str(6)='第1章 空屋'}`
- 响应样例：

```json
{
 "code": 0,
 "data": {
  "audit_status": "1",
  "chapter_type": "0",
  "content": "<header><div class=\"tt-title\">第1章 空屋</div></header><article><p idx=\"0\">一个老旧的钨丝灯被黑色的电线悬在屋子中央，闪烁着昏暗的光芒。</p><p idx=\"1\">静谧的气氛犹如墨汁滴入清水，正在房间内晕染蔓延。</p><p idx=\"2\">房间的正中央放着一张大圆桌，看起来已经斑驳不堪，桌子中央立着一尊小小的座钟，花纹十分繁复，此刻正滴答作响。</p><p idx=\"3\">而围绕桌子一周，坐着十个衣着各异的人，他们的衣服看起来有些破旧，面庞也沾染了不少灰尘。</p><p idx=\"4\">他们有的趴在桌面上，有的仰坐在椅子上，都沉沉地睡着。</p><p idx=\"5\">在这十人的身边，静静地站着一个戴着山羊头面具、身穿黑色西服的男人。</p><p idx=\"6\">他的目光从破旧的山羊头面具里穿出，饶有兴趣地盯着十个人。</p><p idx=\"7\">桌上的座钟响了起来，分针与时针同时指向了「十二」。</p><p idx=\"8\">房间之外很遥远的地方，传来了低沉的钟声。</p><p idx=\"9\">同一时刻，围坐在圆桌旁边的十个男男女女慢慢苏醒了。</p><p idx=\"10\">他们逐渐清醒之后，先是迷惘地看了看四周，又疑惑地看了看对方。</p><p idx=\"11\">看来谁都不记得自己为何出现在此处。</p><p idx=\"12\">“早安，九位。”山羊头率先说话了，“很高兴能在此与你们见面，你们已经在我面前沉睡了十二个小时了。”</p><p idx=\"13\">眼前这个男人的装扮实在是诡异，在昏暗的灯光下吓了众人一跳。</p><p idx=\"14\">他的面具仿佛是用真正的山羊头做成的，很多毛发已经发黄变黑，打结粘在了一起。</p><p idx=\"15\">山羊面具的眼睛处挖了两个空洞，露出了他那狡黠的双眼。</p><p idx=\"16\">他的举手投足之间不仅散发着山羊身上独有的膻腥味，更有一股隐隐的腐烂气息。</p><p idx=\"17\">一个纹着花臂的男人愣了几秒，才终于发现这件事情的不合理之处，带着犹豫开口问道山羊头：“你……是谁？”</p><p idx=\"18\">“相信你们都有这个疑问，那我就跟九位介绍一下。”山羊头高兴的挥舞起双手，看起来他早就准备好答案了。</p><p idx=\"19\">一位名叫齐夏的年轻人坐在距离山羊头最远的地方，他迅速打量了一下屋内的情况，片刻之后，神色就凝重了起来。</p><p idx=\"20\">奇怪，这个房间真是太奇怪了。</p><p idx=\"21\">这里没有门，四面都是墙。</p><p idx=\"22\">换句话说，这个屋子四周、屋顶和地板都是封闭的，偏偏在屋中央放着一张桌子。</p><p idx=\"23\">既然如此，他们是怎么来到这里的？</p><p idx=\"24\">难不成是先把人送过来，而后再砌成的墙吗？</p><p idx=\"25\">齐夏又看了看四周，这里不管是地板、墙面还是天花板，通通都有横竖交错的线条，这些线条将墙体和地面分成了许多大方格。</p><p idx=\"26\">另外让齐夏在意的一点，是那个山羊头口中所说的「九位」。</p><p idx=\"27\">坐在圆桌四周的无论怎么数都是十个人，加上山羊头自己，这屋里一共有十一个人。</p><p idx=\"28\">「九位」是什么意思？</p><p idx=\"29\">他伸手摸了摸自己的口袋，不出所料，手机早就被收走了。</p><p idx=\"30\">“不必跟我们介绍了。”一个清冷的女人开口对山羊头说道，“我劝你早点停止自己的行为，我怀疑你拘禁我们已经超过了二十四个小时，构成了「非法拘禁罪」，你现在所说的每一句话都会被记录下来，会形成对你不利的证词。”</p><p idx=\"31\">她一边说着话，一边嫌弃的搓弄着手臂上的灰尘，仿佛对于被囚禁来说，她更讨厌被弄脏。</p><p idx=\"32\">清冷女人的一番话确实让众人清醒不少，无论对方是谁，居然敢一个人绑架十个人，不论如何都已经触犯法律的底线了。</p><p idx=\"33\">“等等……”一个穿着白大褂的中年男人打断了众人的思路，他缓缓的看向那个清冷女人，开口问道，“我们都刚刚才醒过来，你怎么知道我们被囚禁了「二十四个小时」？”</p><p idx=\"34\">他的语气平稳而有力，但却一针见血。</p><p idx=\"35\">清冷女人不慌不忙地指了指桌面上的座钟，回答道：“这里的钟表指向十二点，可我有晚睡的习惯，我上一次在家中看表就已经十二点了，这说明我们被囚禁了至少十二小时。”</p><p idx=\"36\">她说完之后又用手指了指四周的墙面，继续说道：“你们也该发现了，这屋子里没有门，说明这个人为了让我们进到这个屋内费了一番功夫，他说我们已经沉睡了十二个小时，如今时钟再次指向十二点，说明至少转了两圈，所以我怀疑「超过二十四个小时」，有问题吗？”</p><p idx=\"37\">白大褂听完这个回答，冷冷的看了女人一眼，目光之中依然带着怀疑。</p><p idx=\"38\">毕竟在这种环境内，这个女人过于冷静了。</p><p idx=\"39\">正常人面对这种绑架行为，会冷静的说出她这番话吗？</p><p idx=\"40\">此时一个穿着黑色T恤的健壮年轻人开口问道：“山羊头，为什么这里有十个人，你却说有九个？”</p><p idx=\"41\">山羊头沉默着，并没有立刻回答。</p><p idx=\"42\">“冚家铲，我不管这里有几个人……”花臂男人骂了一声，一撑桌子想要站起身来，却发现自己的双腿瘫软使不上力气，于是只能继续指着山羊头说，“粉肠，我劝你识相点，你可能不知道惹了我有多么严重的后果，我真的会要了你的命。”</p><p idx=\"43\">此言一出，在座的男人们的表情都渐渐严肃了起来，这个时候确实需要有一个牵头人，如果能一起将这个山羊头制服，那情况还在控制中。</p><p idx=\"44\">可是众人却发现自己的双腿不知是被人注射了什么东西一样，此时完全使不上力。</p><p idx=\"45\">于是花臂男只能用语言威胁着山羊头，大声的叫骂着。</p><p idx=\"46\">齐夏没有开口，伸手微微抚摸着下巴，他盯着桌子上的座钟，若有所思。</p><p idx=\"47\">事情似乎没有想象中的那么简单。</p><p idx=\"48\">他知道山羊头所说的是「九个参与者」，如果这里有十个人的话，只能证明其中一人并不是参与者。</p><p idx=\"49\">那他是谁？</p><p idx=\"50\">这屋子里坐着六男四女，难道有一人是「绑架者」吗？</p><p idx=\"51\">山羊头不再言语，缓缓的来到齐夏身边，站到了一个年轻人身后。</p><p idx=\"52\">众人也跟着他的目光看去，才发现眼前的年轻人与在座的所有人都不同，他的脸上虽然也很脏，但却洋溢着一股幸福的微笑。</p><p idx=\"53\">山羊头将手掌缓缓的举起，放在了年轻人的后脑勺上。</p><p idx=\"54\">年轻人的笑容越发诡异，他神色激动看了众人一眼，看起来他早就知道了什么。</p><p idx=\"55\">只听一声闷响，羊头人把年轻人的头狠狠的撞在了桌面上。</p><p idx=\"56\">粉白色的东西如倾洒的颜料，霎时间在桌面上横向铺开，每个人的脸庞都溅到了血点。</p><p idx=\"57\">这个年轻人的头颅居然在桌面上被撞了个粉碎。</p><p idx=\"58\">房间外，再次响起了一阵遥远的钟声。</p><p idx=\"59\">齐夏离死者很近，他感觉到有一块不明物体粘到了自己的脸上，温热，黏腻。</p><p idx=\"60\">他自问自己的心理素质已经足够强大了，却没想到此刻也发起抖来。</p><p idx=\"61\">坐在死者右边的女生愣了三秒之后终于面容扭曲，放声尖叫。</p><p idx=\"62\">这声尖叫撕破了众人的心理防线。</p><p idx=\"63\">能够将人类最坚硬的头骨用手在桌面上撞碎，那个山羊头还是「人」吗？</p><p idx=\"64\">他瘦弱的身体为何可以爆发如此强大的力量？</p><p idx=\"65\">山羊头缓缓的开口说道：“之所以准备了十个人，是因为要用其中一人让你们安静下来。”</p></article><footer></footer>",
  "content_decrypted": true,
  "group_id": "7173216089122439711",
  "item_id": "7173216089122439711",
  "novel_data": {
   "ad_free_show": "0",
   "ad_show_num": "3",
   "author": "杀虫队队员",
   "author_schema_url": "sslocal://novel_business?url=https%3A%2F%2Fapi.fanqiesdk.com%2Ffeoffline%2Fnovel_phoenix%2Fnews%2Fsecondary-author-works.html%3Fauthor_id%3D6914903776998462727%26enter_from%3D%26parent_enterfrom%3D&hide_more=1&hide_bar=1&disable_web_progressView=1&bounce_disable=1&should_append_common_param=1&use_offline=1&add_common=1&hide_nav_bar=1&loading_bgcolor=FFFFFF&hide_status_bar=1&back_button_color=white&status_bar_color=white&novel_page_type=novel_webview",
   "author_thumb_url": "https://p26-tt.byteimg.com/origin/novel-images/6b6c139f304def126700b66ebef4fc66",
   "auto_pay": "0",
   "benefit_time": "0",
   "book_id": "7143038691944959011",
   "book_name": "十日终焉",
   "category": "悬疑脑洞",
   "category_id": 539,
   "chapter_title": "第1章 空屋",
   "chapter_type": "0",
   "column_schema_url": "sslocal://webview?url=https%3A%2F%2Fapi.fanqiesdk.com%2Ffeoffline%2Fnovel_phoenix%2Fnews%2Foffline-book-info.html%3Fbook_id%3D7143038691944959011%26group_id%3D7143038691944959011%26enter_from%3D%26parent_enterfrom%3D%26category_name%3D%26novel_id%3D7143038691944959011%26log_pb%3D%257B%2522impr_id%2522%253A%2522%2522%257D&hide_more=1&hide_bar=1&disable_web_progressView=1&should_append_common_param=1&bounce_disable=1&use_offline=1&enable_font_scale=0&novel_page_type=novel_webview",
   "copyright_info": "版权信息：本书的数字版权由 番茄小说 提供并授权发行，如有任何疑问，请通过“我的-意见反馈”告知我们",
   "create_time": "2022-09-14T09:18:16+08:00",
   "creation_status": "0",
   "feed_recommend_text": "",
   "genre": "0",
   "group_id": "7173216089122439711",
   "in_bookshelf": "0",
   "is_ad_book": "2",
   "is_praise_book": "0",
   "isbn": "",
   "item_id": "7173216089122439711",
   "item_status": "1",
   "length_type": "0",
   "lite_ad_show_num": "3",
   "need_pay": "0",
   "next_group_id": "7173217408294453791",
   "next_item_id": "7173217408294453791",
   "novel_free_status": "0",
   "order": "1",
   "origin_chapter_title": "",
   "original_author_name": "杀虫队队员",
  ... (再 27 行，完整见 raw/toutiao.json)
```

### `shuqi_search` — 书旗搜索(key)

- 入参：`{"key": "诡舍"}`
- 结果：**api-error** | code=`None` | message=`None` | 耗时 1.23s
- 结构：`[30] 首元素: {author: str(4)='华语音乐', bookId: str(7)='9416032', bookUrl: str(15)='/sqbook/9416032', coverUrl: str(57), intro: str(99), kind: str(0)='', lastChapter: str(0)='', name: str(1)='舍', source: str(5)='shuqi', status: str(2)='连载', wordCount: str(0)=''}`
- 响应样例：

```json
{
 "data": [
  {
   "author": "华语音乐",
   "bookId": "9416032",
   "bookUrl": "/sqbook/9416032",
   "coverUrl": "http://img-tailor.11222.cn/bcv/big/202608250257409202.jpg",
   "intro": "遇到一个喜欢的不容易，经营一段感情更是不易。所以，很多人即便在错的时间，遇到了错的人，也不愿意放手。喜欢一个人需要勇气，离开一个人更需要勇气。相爱不难，相守不易。不合适的两个人，需要懂得“断舍离”。",
   "kind": "",
   "lastChapter": "",
   "name": "舍",
   "source": "shuqi",
   "status": "连载",
   "wordCount": ""
  },
  {
   "author": "江南道长",
   "bookId": "8366490",
   "bookUrl": "/sqbook/8366490",
   "coverUrl": "http://img-tailor.11222.cn/bcv/big/1139468366490_sa.jpg",
   "intro": "我爷爷是个纹身师，但他纹的东西很邪门……",
   "kind": "道术,异士奇人",
   "lastChapter": "",
   "name": "诡纹",
   "source": "shuqi",
   "status": "完结",
   "wordCount": "391.9万字"
  },
  {
   "author": "潭子",
   "bookId": "9111372",
   "bookUrl": "/sqbook/9111372",
   "coverUrl": "http://img-tailor.11222.cn/bcv/big/202611051200304890_sa.jpg",
   "intro": "沈柠误入红楼，却发现自己身怀六甲——原来她穿成了惜春因难产死去的娘。此时的贾府鲜花着锦，烈火烹油，只要平安生产，就有十几年好日子可享。可大厦将颓，乱世将至，身为局中人，沈柠要改变的不只贾府的命运。于是，一个雌鹰般的女人，从后宅悄然伸出翅膀。红楼大当家，搅动天下风浪。",
   "kind": "",
   "lastChapter": "",
   "name": "红楼大当家",
   "source": "shuqi",
   "status": "",
   "wordCount": ""
  },
  {
   "author": "寻青藤",
   "bookId": "8854749",
   "bookUrl": "/sqbook/8854749",
  ... (再 350 行，完整见 raw/shuqi_search.json)
```


## 4. 未完全打通的端点与原因

| 路由 | 原因 | 需要什么 |
|---|---|---|
| `novel_detail` | code 101031，post_id 通道需"帖子/ugc 内容" id，不是 book_id | 有效 post_id |
| `forum_id` | 需 author_user_id + book_id + item_id 三件套同时给 | 作者 id |
| `share_short_url` | code 100103，target 需为可分享的作品页 URL | 合法分享 URL |
| `manga` | 需要**漫画章节** item_id（小说 item 不适用） | comic 书目路由（待补）+ 漫画 item |
| `comment_replies` | 需 comment_id + group_id/upload 上下文一致 | 有效评论 id（book_reviews 内的 comment_id 与 group_id 需同源） |
| `playlet_comment_digg` | code 101030「请登录后重新发表」 | 登录态 |
| `video` / `pseries` | 需 video_id / pseries_id（短剧内部 id，series_id 不等价） | 从 video_detail->episodes 里取 |
| `series_feed` | 需 cell_id（推荐流单元格 id） | 首页 recommend 返回的 cell_id |
| `community_topic` | 「无效话题编号」需真实 topic id | 话题列表路由 |
| `audio_chapter_info` | code 101019，需 book_id + chapter_id 且章节须有有声版 | 有音频的书 |
| `audio_timeline` / `wkcontent` | code 1301008「no available speech text」——该书无 TTS 文本 | 支持 TTS 的书 |
| `shuqi_*`（4） | 书旗(ocean.shuqireader.com) 是**另一套体系**，需书旗 key/书籍 id | 书旗账号/搜索前置 |

## 5. 复现

```bash
# 单端点
fqcli <route> '<json 入参>' ./fqdata
# 全量探测
python3 tool/probe_all.py <fqcli> ./fqdata ./tool/tests
```
