# 番茄 App 网关 API 文档（OriginalBook）


> 📂 **每端点一个 md 的超级文档**：见 [endpoints/README.md](endpoints/README.md)
> （2026-12-20 更新：只收录番茄官方端点，来源 = 上传的 API 逆向文档 29 篇 + GodBook/fanqie-pure-reader 52 篇，共 81 篇）。


> 整理自 `fanqie-pure-reader`（Rust 参考实现，56 个端点 + 完整签名栈）与
> `libfanqie_novel_downloader_tauri.so` 逆向分析。全部实测于 2026-12-12。
> 所有请求走 **App 网关**（api5-normal-\*.fqnovel.com 等），**免登录**，
> 需 **设备身份 + 签名头**；正文经 **DH 密钥交换 + AES-256 解密**后为明文。

---

## 1. 体系总览

两套完全独立的 API 系统，本项目只碰 App 侧：

| 体系 | 域名 | 风控 | 本项目 |
|---|---|---|---|
| Web（fanqienovel.com） | fanqienovel.com | `a_bogus` + `msToken` + bdturing | 仅作对照，不依赖 |
| **App 网关** | api5-normal-\*.fqnovel.com 等 | **`x-argus` + `x-ladon` + 设备身份** | ✅ 全部走这里 |

关键常量：

| 项 | 值 |
|---|---|
| aid | `1967` |
| license_id | `1611921764` |
| 默认 argus bean 风格 | `ArgusBean551`（新版；旧版 `Php55`/`SigMgr` 可切） |
| x-gorgon | legacy，默认**关闭**（上游已不校验） |
| 签名有效期 | 分版本可用，不随 App 频繁更新 |

三种请求模式（`UpstreamMode`）：

- `DeviceSigned`：URL 里 `{device_id}`/`{install_id}`/`{openudid}` 占位符由设备池替换 + 全套签名头。
- `Signed`：只签不替（设备占位符保留时仅 `DeviceSigned` 替换）。
- `NoSign`：web 域（fanqienovel.com）带 `a_bogus`+`msToken`，不走签名栈。

## 2. 域名清单

| 域名 | 用途 |
|---|---|
| `https://api5-normal-sinfonlineb.fqnovel.com` | 主网关（HOST_FQNOVEL）：搜索/评论/正文/目录/书籍 |
| `https://api5-normal-sinfonlinea.fqnovel.com` | 网关 A（备用/分片） |
| `https://api5-normal-sinfonlinec.fqnovel.com` | 网关 C（搜索 rank_list 官方 7.0.9.32 走 c 域） |
| `https://api5-normal-lf.fqnovel.com` / `api5-normal-hl.fqnovel.com` | 备用网关 |
| `https://api3-normal-sinfonlinea/b.fqnovel.com` | 详情（novel_detail）、评论 legacy（book_comments_legacy） |
| `https://log5-applog.fqnovel.com` / `log3-applog.fqnovel.com` | **设备注册** `/service/2/device_register/` |
| `https://log.snssdk.com` / `log.isnssdk.com` / `log.tiktokv.com` / `log.byteoversea.com` | 设备注册海外/备用 |
| `https://novelfm-hl.snssdk.com` | `full` 端点正文 mget（aid=3040） |
| `https://reading.snssdk.com` | `reader/full`（漫画管线，manga 端点） |
| `https://novel.snssdk.com` | 小说目录 list（novel 类型） |
| `https://api-sinfonlinea.fanqiesdk.com` | 语音文本（audio TTS / 老搜索） |
| `https://api5-sinfonlineb.novelfm.com` | 音频播放 |
| `https://fanqienovel.com` | Web 对照（NoSign + a_bogus） |
| `https://ocean.shuqireader.com` / `c1.shuqireader.com` | 书旗（shuqi）路由，独立体系 |

## 3. 设备注册与设备池

### 3.1 注册端点

```
GET https://log5-applog.fqnovel.com/service/2/device_register/?<query>
UA: okhttp/4.10.0
```

常用 query（参考实现注册时发的最小集）：

| 参数 | 示例 | 说明 |
|---|---|---|
| device_platform | android | |
| os_version / os_api | 15 / 35 | |
| device_brand / device_model | honor / NIC-AN00 | 设备指纹可随机化 |
| aid | 1967 | |
| app_name / version_code / version_name | com.dragon.read / 73932 / 6.0.0 | 与渠道匹配 |
| channel | AppStore | |
| install_id / device_id | 首次 `0` | 服务器回填 |
| carrier_region / ac | CN / wifi | |

实测首跑响应（`0/0` 表示该 IP 被拒，重试或换渠道参数可得真值；参考实现的设备池
`DevicePool::new()` 内置重试 + 轮换逻辑，首跑自动拿到可用身份）：

```json
{"server_time": 1797080332, "device_id": 0, "install_id": 0}
```

成功后的设备池记录（`fqdata/device.json`，secret_key 已打码）：

```json
{
  "android": [
    {
      "device_id": "507295038444056",
      "install_id": "507295038448152",
      "secret_key": "83338C67********",
      "platform": "android",
      "status": "active",
      "created_time": "2026-12-12 13:17:12",
      "use_count": 1,
      "cdid": "11419cca-2f24-44d1-b61f-72475c008b8d",
      "openudid": "eb14c4a8319ec729"
    }
  ]
}
```

- 正文明文解密依赖 `secret_key`（`decrypt_upstream(content, secret_key)`）。
- `cdid`/`openudid` 进 URL 占位符；池子支持多设备轮换（参考 `fanqie_device_rotation.json`）。

## 4. 签名栈

请求头组合（每个 DeviceSigned 请求）：

| 头 | 生成方式 |
|---|---|
| `x-khronos` | 当前 unix 秒 |
| `x-ss-req-ticket` | `ts * 1000`（毫秒） |
| `x-ladon` | `ladon_encrypt(ts, license_id, aid, 4随机字节)` |
| `x-argus` | `argus_get_sign(query, stub_hex, ts, aid, license_id, device_id, install_id, nonce)` |
| `x-ss-stub` | 仅 POST：`md5(body)` 的 hex |

### 4.1 x-argus（ArgusBean551，现役）

流水线：`protobuf bean → PKCS7 → Simon 分组加密 → 551 framing → PKCS7 → AES-CBC → base64`

固定密钥（分版本常量）：

```
sign_key = fc78e0a9657a0c748ce51559903ccf03510e51d3cff232d71343e88a321c5304
aes_key  = d31e3718288a1027baab59f146a09a9c
aes_iv   = ea180a0336ed352fcd24e4d50018ae54
magic8   = f2 f7 fc ff f2 f7 fc ff
tail9    = ea fb 2c fe 85 68 51 91 54
prefix   = f2 81
```

Bean 字段（有序 protobuf）：

| field | 值 | 说明 |
|---|---|---|
| 1 | 1077940818 | 魔数 |
| 2 | 2 | |
| 3 | 随机 i32 | nonce |
| 4 | "1967" | aid |
| 5 | device_id | |
| 6 | "1611921764" | license_id |
| 7 | version_name | 从 query 取 |
| 8 | "v04.04.05-ov-android" | 551 风格 |
| 9 | 134744640 | |
| 10 | 8×0 | 551 |
| 11 | 0 | 551 |
| 12 | ts << 1 | 时间 |
| 13 | SM3(body)[:6] | body hash（GET 时 body 空） |
| 14 | SM3(query)[:6] | query hash |
| 15 | 子 bean(1,2,3,7=0xC792ECCC) | |
| 16 | install_id | |
| 20 | "none" | |
| 21 | 738 | |
| 23 | 子 bean("NX551J",8196,0x80E0D800) | |
| 25 | 2 | |

### 4.2 x-ladon

34 轮 ARX 分组密码：输入 `md5(ts 相关 32 位小写 hex)` 扩展成 288 字节哈希表，
对 16 字节块（含 license_id/aid/ts/4 随机字节拼的 16B）做 34 轮轮转-加-异或，输出 base64。
参考实现 `sign/ladon.rs`（108 行，可直接移植）。

### 4.3 x-gorgon（legacy，默认关）

`md5(query)` 前 4 字节 + `[0,0,0,0,0,1,7,4]` + ts(4B BE) → RC4-like 双循环（key=[74,0,22,r2,71,108,0,r1]）
→ 逐字节位变换（W2=0xFFFFFFAA, W3=85, W4=51）→ 前缀 `[132,4,r0,r1,0,0]` → hex。
参考实现 `sign/gorgon.rs`（98 行）。

### 4.4 a_bogus + msToken（仅 web 域 fanqienovel.com）

`book` 路由（目录/书籍 web 通道）用 `generate_a_bogus(query, UA)` + `generate_ms_token(182)`；
`sign/abogus.rs`（416 行）+ `sign/v5*`（部分仓库）实现，含 6 张混淆表。

### 4.5 辅助原语

`sign/sm3.rs`（141 行，SM3 哈希）、`sign/simon.rs`（65 行，Simon 分组密码）、
`sign/protobuf.rs`（84 行，有序 protobuf 编码）。全部短小，直接可移植到 Dart。

## 5. 端点总览（56 路由）

| 组 | 路由 | 说明 |
|---|---|---|
| 搜索 | `search` `search_cue` `hot_search` `category_front` | 书城搜索/联想/热搜/分类 |
| 书籍/目录 | `book` `book_detail_legacy` `directory` `novel_detail` `related` `forum_id` `item_info` `book_share` `playlet_share` `share_short_url` | 封面详情/目录/相关/分享 |
| 正文 | `full`（DH+AES，现役） `content`（batch，code 110 已死） `dhcontent` `wkcontent` | 章节正文 |
| 评论 | `book_reviews` `idea_list` `comment_replies` `chapter_summary` `book_comments_legacy` + 短剧 `playlet_*`（7 个） | 书评/段评/回复 |
| 漫画 | `manga` | 章节图片 URL（picInfos 管线） |
| 短剧 | `video` `video_detail` `pseries` `reader_video_match` + `playlet_*` | |
| 音频 | `audio_book_detail` `audio_chapter_info` `audio_play` `audio_text` 等 5 个 | TTS/播放 |
| 作者 | `author_info` `author_bookshelf` `rank_data` `tones` | |
| 首页 | `homepage_recommend` `channel_tabs` `series_feed` `series_related` | |
| 其他 | `community_topic` `toutiao` `shuqi_*`（4 个） | |

各端点的 域名/路径/参数 明细见 §6，签名头组合见 §4。

## 6. 核心五大 API（实测样例）

通用 724 参数集（`reading724_params()`，DeviceSigned 请求的 query 基座，URL 中 `{device_id}`/`{install_id}` 占位符由设备池替换）：

```
iid={install_id}&device_id={device_id}&ac=wifi&channel=xiaomi_1967_64&aid=1967
&app_name=novelapp&version_code=72432&version_name=7.2.4.32&device_platform=android
&os=android&ssmix=a&device_type=25053RT47C&device_brand=Redmi&language=zh
&os_api=36&os_version=16&manifest_version_code=72432&resolution=1280*2620
&dpi=520&update_version_code=72432&host_abi=arm64-v8a
```

---

### 6.1 书籍搜索 `search`

- 域/路径：`POST/GET api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/tab/v`（search_type=fanqie 时走 `api.fanqiesdk.com/api/novel/channel/homepage/search/search/v1/`）
- 参数：`q`（或 `query`）、`offset`（默认 0）、`search_type`、`show_type`(默认 472)、`category_tab`(默认 1)
- 调用例（CLI 形式，本项目 Dart 化后等价）：

```bash
fqcli search '{\"q\":\"诡舍\"}'
```

真实返回（2026-12-12，节选）：

```json
{
 "code": 0,
 "log_id": "20261212215821FAED1BDAAEB601C6AA80",
 "message": "SUCCESS",
 "search_tabs": [
  {
   "data": [
    {
     "ai_search_placeholder": null,
     "book_hot_content_data": null,
     "book_id": "106",
     "bottom_search_divider_style": 1,
     "cache_page_key": "[search_data]1967.search_tolerance.3102513944827645845",
     "category_tag_ids": null,
     "cell_id": 1000,
     "cell_name": "番茄热剧",
     "cell_operation_type": 0,
     "cell_source": 1,
     "common_report_params": {
      "related_book_id": "{\"7588028254917774361\":\"7256784068786785336\",\"7659397224912145470\":\"7256784068786785336\"}"
     },
     "more_button_position": 0,
     "novel_aggregation_card_items": [
      {
       "item_type": 2,


```

书籍条目关键字段：`book_id` `book_name` `author_name` `cover`/`thumb` `book_type`（0=小说 1=短剧）。

---

### 6.2 封面 / 书籍详情 `directory`（含 book_info）

- 域/路径：`GET api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/directory/all_items/v`
  query = `book_type=0&item_data_list_md5=&catalog_data_md5=&book_id={book_id}` + 724 参数集
- 参数：`book_id`；`api_type=novel` 时切 `novel.snssdk.com/api/novel/book/directory/list/v1/`
- 调用例：

```bash
fqcli directory '{\"book_id\":\"7143038691944959011\"}'
```

真实返回（节选，**封面字段完整**）：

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
   "audio_thumb_uri": "https://p3-reading-sign.fqnovelpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-shrink:620:0.image?lk3s=45961287&x-expires=1804859904&x-signature=GTV%2FEU0Ovc3fURYj5f7qjOzpRpE%3D",
   "audio_thumb_url_hd": "https://p3-reading-sign.fqnovelpic.com/novel-pic/4900f950c7af7f82fdc14cf528e0e288~tplv-tt-cs0:620:620.image?lk3s=45961287&x-expires=1804859904&x-signature=Am0AEu8q0xAavN0bUfl6RIM3O%2Bg%3D",
   "author": "杀虫队队员",
   "author_id": "2_6914903776998462727",
   "author_info": {
    "can_follow": true,
    "description": "心中有个世界，想带你们去看看。",
    "encode_user_id": "#c1967_MTk2NzE5NjcxOTY3MTk2Nw0mQU93XPThd4mLsdjxJ7k=",
    "expand_user_avatar": "https://p3-reading-sign.fqnovelpic.com/tos-cn-i-1yzifmftcy/68ee73e83ae84b3d90e7110d422a9874~tplv-s85hriknmn-jpeg.jpeg?lk3s=45961287&x-expires=1799598898&x-signature=4X%2FiSJppdM5sfQieeM6CH8av%2FYY%3D",
    "fans_schema": "dragon1967://webview?loadingButHideByFront=1&hideNavigationBar=1&bounceDisable=1&hideStatusBar=1&url=https%3A%2F%2Freading.snssdk.com%2Freading_offline%2Fdrweb_community%2Fpage%2Fuser-social.html%3Ftab%3Dfans%26user_id%3D%252523c1967_NTySgKGFExqjBLeAqqmaC8kC0%25252Fb%25252Bpwd9jQL%25252FaVCuGgg%25253D",
    "follow_schema": "dragon1967://webview?loadingButHideByFront=1&hideNavigationBar=1&bounceDisable=1&hideStatusBar=1&url=https%3A%2F%2Freading.snssdk.com%2Freading_offline%2Fdrweb_community%2Fpage%2Fuser-social.html%3Ftab%3Dfollow%26user_id%3D%252523c1967_NTySgKGFExqjBLeAqqmaC8kC0%25252Fb%25252Bpwd9jQL%25252FaVCuGgg%25253D",
    "gender": 1,
    "has_medal": false,
    "is_author": true,
    "is_cancelled": false,
    "is_official_cert": false,
    "is_vip": false,
  ... (截断，完整 24231 行)

```

封面直链（带签名、可匿名下载）：
- `thumb_url` / `detail_page_thumb_url` / `audio_thumb_uri` → `p3-reading-sign.fqnovelpic.com/...`
- `horiz_thumb_url` → `p6-tt.bytecdn.cn`

书籍元信息：`book_name` `author` `word_number` `category` `status` `last_chapter_title`。

> web 对照通道 `book` 路由：`fanqienovel.com/api/reader/directory/detail?bookId={id}&msToken=..&a_bogus=..`
> （NoSign 模式 + a_bogus/msToken 自签，返回 `allItemIds` + `chapterListWithVolume` 卷目录结构）。

---

### 6.3 正文 `full`（DH 握手 + 逐章 AES-256 解密）

- 域/路径：`GET novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/`
  固定 query：`aid=3040&app_name=novelapp&channel=0&device_id={device_id}&device_platform=android&device_type=UGFFI55&iid={install_id}&os_version=0&version_code=58932&version_name=5.8.9.32`
- 参数：`book_id`、`item_ids`（逗号分隔，上限 3000 章/批）
- 流程：
  1. 取书级密钥材料 → **CM DH 曲线交换**（`upstream/dh.rs`）拿每章 `key`
  2. 上游 `content` 为 base64 密文，`key_version=0` 时用 **AES-256-CBC**（`cm.decrypt`）解密
  3. 解密失败 → 丢弃该密文（不吐给上层），`crypt_status` 标记
- 调用例：

```bash
fqcli full '{\"book_id\":\"7143038691944959011\",\"item_ids\":\"7173216089122439711\"}'
```

真实返回（《十日终焉》第 1 章明文，节选）：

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
    "key": "b8SF30kme2k9g8H++yiIzYxfHt7J6mIkX44TOdT+M1yBqsd9/XSQ6FU9aGGMCsbBFaCaudP+KbkEF5k3L0c8ry8H8lKIJJxSzw0IVIVzmAvouu3Tomvm4owcXywq6QC+WoAeXl+54dwc0FSLiS6M0wSx/fmuSwJQMW0Lknj/xVZv442BxLD71kans/iQdfD/gEe81PTDaTCtGB04hh3yPEeg5J+aqLZxNHNhU0dHJXvG4AYF0oFNxkkKKdTTetht",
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
  ... (截断，完整 60 行)

```

> 锁章不挡：带设备+签名即可取全文（`isChapterLock` 仅是前端标记）。
> 老路由 `content`（`reading/snssdk batch_full`，code 110）已失效，统一用 `full`。

---

### 6.4 评论 `book_reviews`

- 域/路径：`POST api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/comment/list/{group_id}/v1`
- query：724 参数集 + `aid=1967`；body：

```json
{
 "business_param": {
  "book_id": "7143038691944959011", "count": 2, "sort": 1,
  "fold_type": 1, "comment_source": 1, "comment_type": 2,
  "group_id": "7143038691944959011", "group_type": 1, "server_channel": 7,
  "need_count": true, "end_offset_time": 0, "start_offset_time": 0
 },
 "count": 2, "cursor": ""
}
```

- 参数：`book_id`（或 `group_id`）、`count`(默认 20)、`cursor`（翻页）、`sort`(默认 1)、
  `group_type`/`comment_source`/`comment_type`/`server_channel`（默认 1/1/2/7）
- 调用例：

```bash
fqcli book_reviews '{\"book_id\":\"7143038691944959011\",\"count\":\"2\"}'
```

真实返回（节选，《十日终焉》共 44 万+ 条）：

```json
{
 "BaseResp": {
  "StatusCode": 0,
  "StatusMessage": "success"
 },
 "code": 0,
 "data": {
  "common_list_info": {
   "cursor": "{\"session_id\":\"2026121221582795046ABAADF8EA0F767B\",\"offset\":2}",
   "has_more": true,
   "log_extra": {
    "recommend_info": "{\"channel_id\":\"\",\"request_id\":\"2026121221582795046ABAADF8EA0F767B\"}"
   },
   "total": 443829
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
  ... (截断，完整 333 行)

```

翻页：`data.common_list_info.cursor` 原样传回 `cursor`；`has_more` 控制继续。
短剧评论 7 个路由（`playlet_comments` `playlet_comment_replies` `playlet_danmaku`
`playlet_hot_comments` `playlet_comment_add` `playlet_comment_digg` `playlet_comment_reply`）
同族，`series_id`/`vid` 代替 `book_id`。

---

### 6.5 漫画 `manga`

- 管线：上游同 §6.3（`reading.snssdk.com/reading/reader/full/v/` + batch 变体），
  章节内容里带 `picInfos`/`materials` → 提取图片 URL → （可选）下载落盘 → 返回
  `{"images": [url, ...]}`；`show_html=1` 时返回排版好的 HTML。
- 参数：`item_ids`（漫画章节 item id，逗号分隔）、`book_id`（回退用）、`show_html`（"1"）
- 调用例：

```bash
fqcli manga '{\"item_ids\":\"<漫画章节item_id>\"}'
```

- 漫画书/章节 id 获取：App 侧有独立命令族（.so 内）：
  `comic_search` `comic_detail` `comic_chapter` `comic_page` `comic_comments` `comic_download`
  与专用路径（`/bookapi/comic_tab/comic_detail/v`、`/reader/comic/last_page/recommend/v`、
  `/reader/comic/item_tail/recommend/v`、`/ugc/comic/item/comment/v`）。
  参考实现暂未包 comic_search 路由 —— **待补**（约 1 个新端点 + 复用现有 manga 管线）。

## 7. 其余端点速查

| 路由 | 方法 | 域 | 路径 | 关键参数 |
|---|---|---|---|---|
| book_detail_legacy | GET | api5-normal-sinfonlineb | /reading/bookapi/detail/v | book_id |
| novel_detail | GET | api3-normal-sinfonlinea | /reading/ugc/postdata/detail/v | book_id |
| related | GET | api5-normal-sinfonlineb | /reading/reader/book/recommend_data_plan/v | book_id |
| forum_id | GET | api5-normal-sinfonlineb | /reading/ugc/item/mix_data/get/v | item_id |
| item_info | GET | novel.snssdk | /api/novel/book/directory/detail/v/ | item_id |
| book_share / share_short_url | GET | api5-normal | /reading/user/share/info/v 、/reading/user/share/short_url/ | group_id |
| idea_list | POST | api5-normal | /novel/commentapi/idea/list/{item_id}/v1/ | item_id |
| comment_replies | POST | api5-normal | /novel/commentapi/reply/list/{comment_id}/v1/ | comment_id |
| chapter_summary | POST | api5-normal | /reading/reader/item_summary/mget/v | item_ids |
| book_comments_legacy | POST | api3-normal-sinfonlineb | /reading/ugc/novel_comment/book/v/ | book_id |
| homepage_recommend | GET | api5-normal | /reading/bookapi/bookmall/tab/v | |
| channel_tabs | GET | api5-normal | （同族 bookmall） | |
| series_feed | GET | api5-normal | /reading/bookapi/bookmall/cell/change/v | |
| series_related | GET | api5-normal | /reading/bookapi/plan/v | |
| hot_search | GET | api5-normal | /reading/bookapi/search/rank_list/v:version/ | show_type=472 |
| search_cue | GET | api5-normal | /reading/bookapi/search/cue/v | cue_type, bookstore_tab |
| category_front | GET | api5-normal | /reading/bookapi/new_category/front/v | category_tab |
| author_info | GET | api5-normal | /reading/user/basic_info/get/v | author_id |
| author_bookshelf | GET | api5-normal | /reading/ugc/person/bookshelf/v | user_id |
| rank_data | GET | api5-normal | /reading/bookapi/bookmall/cell/change/v1/ | |
| tones | GET | api5-normal | /reading/bookapi/audio/toneinfo/ | |
| video / video_detail / pseries | GET | api3-normal-sinfonlinea | /novel/player/video_model/v1/ 、/novel/player/video_detail/v1/ | series_id |
| reader_video_match | GET | api5-normal | /reading/reader/video/timepoint/ | |
| audio_* | GET | api5-sinfonlineb.novelfm.com / api-sinfonlinea.fanqiesdk.com | /novelfm/playerapi/video_model/mget/v1 、/api/novel/audio/speech/text/v1/ 、/reading/bookapi/audio/detail/ 、/reading/reader/audio/playinfo/ | book_id / item_id |
| community_topic | GET | api5-normal | /ugc/topic/list/v:version/ | topic_type |
| toutiao | GET | api5-normal | （头条号族） | |
| shuqi_search / shuqi_book / shuqi_toc / shuqi_chapter | GET | ocean.shuqireader.com | 书旗体系 | |

## 8. 坑位备忘

1. **正文只有 `full` 活**：`content`(batch_full) code 110，别用它。
2. **x-gorgon 默认关**：上游已不校验；设备注册阶段仍会带。
3. **`reading724_params` 的 `resolution` 要写 `1280*2620`**（`*` 未编码，Go 端原样发）。
4. 评论翻页必须回传 `cursor` 原串（内含 session_id）。
5. 设备注册 `0/0` = 该 IP/参数组合被拒：换渠道参数或换设备指纹重试（池内置轮换）。
6. 锁章可取全文（设备+签名即可）；bdturing 滑块票据场景需 WebView（套壳路线才需要）。
7. 漫画章节 id 需先有 comic 书目路由（§6.5 待补），小说/短剧 item_id 通用。
8. 全部签名常量（key/iv/magic）是**版本绑定的**，上游升级 SDK 才需要重抓。

---

## 9. 实测索引（2026-12-12）

- **全端点实测记录**：见 [`docs/API-live-tests.md`](API-live-tests.md) —— 52 个路由逐个实测，
  含空参校验报错、真实 code/message、耗时、结构摘要、响应样例；原始响应 JSON 在 `docs/samples/raw/`。
- **覆盖情况**：52 路由中 **35 个直接打通**（code 0 + 业务数据），其余 17 个为
  "需特定 id / 需登录 / 独立体系（书旗）/ 需有声版 / 漫画书目缺失"，逐条原因见该文件 §4。
- **五大主链 100%**：搜索 → 封面详情 → 目录 → 正文（含锁章、单次调用取全书 1928/1496 章）→ 评论。
- **已知工程点**：首次调用偶发全空响应（设备池热身），需加一次重试；`book_full` 全链路单次调用已验证。

---

## 10. 书架 / 阅读进度 / 书签 / 本地书架搜索 / 登录

> 结论先行：**"作者作品书架"免登录可直接用；"用户个人书架 + 阅读进度 + 书签"需要 passport 登录态；
> "本地书架搜索"是纯端侧能力（不联网）。**

### 10.1 可用：作者作品书架 `author_bookshelf`（免登录）

- 域/路径：`GET api5-normal-sinfonlineb.fqnovel.com/reading/ugc/person/bookshelf/v`
- 参数：`author_id`（作者 id，可从 `search`/`directory.book_info.authorId` 拿到）
- 实测（`code 0`，2026-12-12）：

```bash
fqcli author_bookshelf '{"author_id":"66292947550"}'
```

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
  ... (共 2212 行，完整见 samples/raw/author_bookshelf.json)
```

返回结构：`total`（作品数）、`bookshelf_tab[]`（分类 tab + 每类数量）、`items[].book{...}`、`has_more`、`style`。

### 10.2 用户书架命令族（App 侧，均需登录态）

| App 命令 | 用途 | 上游路径 |
|---|---|---|
| `bookshelf_list` | 书架列表 | `/reading/bookapi/bookshelf/info/v` |
| `bookshelf_add` | 加入书架 | `/reading/bookapi/bookshelf/add/v` |
| `bookshelf_touch` | 触碰/置顶（更新排序） | `/reading/bookapi/bookshelf/update/v` |
| `bookshelf_check_updates` | 批量检查更新 | `/reading/bookapi/bookshelf/check/v` |
| `bookshelf_set_group` | 分组管理 | `/reading/bookapi/bookshelf/update/v` |
| `bookshelf_progress` | 书架内进度 | `/reading/bookapi/bookshelf/info/v` |
| `bookshelf_export_ids_file` | 导出书架 id 清单 | 端侧 |
| `bookshelf_video_list` | 书架短剧 | `/reading/bookapi/bookshelf/video/info/v` + `/video/update/v` |
| `official_bookshelf_check` / `official_bookshelf_update` | 官方书架同步 | `/reading/bookapi/bookshelf/info/v` |
| `official_progress_refresh` / `official_progress_items` / `official_progress_update` | 官方阅读进度 | `/reading/bookapi/read_progress/get/v` `/upload/v` |
| `reading_time_sync` | 阅读时长同步 | `/reading/bookapi/read_progress/upload/v` |

另有批量详情通道 `/api/bookshelf/multidetail`、批量进度 `/api/reader/book/batch_update_progress`、
阅读列表 `/api/reader/book/read_item_list`。

### 10.3 阅读进度 / 历史 / 书签

| 用途 | 路径 |
|---|---|
| 进度上传 | `/reading/bookapi/read_progress/upload/v`、`/bookapi/read_progress/upload/v` |
| 进度获取 | `/reading/bookapi/read_progress/get/v` |
| 阅读历史列表 | `/reading/bookapi/read_history/list/v` |
| 阅读历史更新 | `/reading/bookapi/read_history/update/v` |
| 书签列表 | `/reader/bookmark/list/`（带 `next_id` 翻页） |
| 书签新增 | `/reader/bookmark/add/` |
| 书签删除 | `/reader/bookmark/del/` |

### 10.4 本地书架搜索 `search_local_bookshelf`（端侧，不联网）

App 命令 `search_local_bookshelf`：在**本地已存书架/离线书**里做全文检索，返回命中位置
（字段 `paragraph_index`、`paragraph_fraction`，用于定位到段落/百分比）。不走上游 API，
纯端侧索引，所以**不需要登录、也没有服务端端点**。相关还有 `search_history`、`/search_history`（服务端搜索历史）。

### 10.5 登录（passport）路径族

| 功能 | 路径 |
|---|---|
| 短信登录 | `/passport/auth/login/`（验证码发送：App 命令 `passport.send_code`） |
| 一号通一键登录 | `/passport/auth/one_login/`、`one_login_only/`、`one_login_continue/` |
| 手机号可用性 | `/passport/auth/is_mobile_available/` |
| 账号绑定 | `/passport/auth/bind/`、`bind_login/`、`bind_with_mobile_login/`、`change_bind/`、`switch_bind/` |
| OAuth token | `/passport/auth/get_oauth_token/v` |
| 账号信息 | `/passport/account/info/v`、`/api/user/info/v2`、`/reading/user/basic_info/get/v` |
| 本地会话缓存 | `fanqie_passport_session.json`（含 `passport_csrf_token`） |
| 相关头 | `x-tt-passport-csrf-token`、`Cookie: sessionid/sid_tt/...` |

App 命令：`passport_status`、`passport_clear`、`passport.send_code`。
参考实现的 `session.rs` / `account_library.rs` / `account_history.rs` **未注册路由**，客户端暂无登录入口。

### 10.6 状态与建议

- 作者书架：✅ 可用（已实测）
- 用户书架 / 进度 / 书签：⚙ 端点已知，**阻塞在登录态**
- 登录：🔑 短信/一键登录风控重（bdturing + 设备指纹 + csrf），推荐"导出官方 App 会话"而不是自建登录
- 本地书架搜索：端侧能力，客户端需实现索引，无 API


---

## 11. 如何获取番茄 UID（登录用）

App 的「点击头像 → 输入番茄 ID」需要的是**番茄账号 UID**。官方入口藏得比较深：

1. 打开番茄小说 App → 右下角「我的」
2. 右上角「设置」（齿轮）
3. 滑到最底部 → 「关于番茄」/「关于我们」
4. 在**版本号**（如 `6.0.0`）上**连续快速点击 5～10 下**
5. 弹出 `UID：1234567890123456789`，长按复制

> 部分版本入口在「关于」页的「版本信息」一行，或需连点顶部 Logo；
> 该弹窗通常还会显示设备 ID、渠道、版本号 —— 排障时可直接用。

**UID 与 author_id 的区别**

| 概念 | 含义 | 用在哪 |
|---|---|---|
| UID | 账号 id | 登录态相关（个人书架、阅读进度） |
| author_id | 作者 id | `author_bookshelf` 作者作品书架（免登录） |

本项目当前登录走的是 `author_bookshelf`（公开接口），输入普通读者 UID 可能返回空书架；
账号本身是作者时才会返回作品列表。兜底方式是「粘贴 JSON 导入」。


---

## 12. Python 端点脚本（可直接运行，2026-12-13 实测全通）

`scripts/` 下提供了一套**零依赖**（除系统 curl）的 Python 实现，签名算法完整内置于
`scripts/fqsign.py`，与 Rust 参考实现逐字节一致（已用黄金向量校验）。

### 12.1 用法

```bash
cd scripts
python3 00_run_all.py            # 冒烟：9 个端点一次跑完
python3 02_bookshelf.py          # 书架
python3 03_catalog.py            # 目录 + book_info
python3 04_content.py            # 正文（CM 解密 → 纯文本）
python3 05_book_reviews.py       # 书评
python3 06_search.py 诡舍        # 搜索
```

环境变量（均有默认值）：`OB_DEVICE_ID` / `OB_INSTALL_ID` / `OB_UID`。

### 12.2 实测结果

| 端点 | 结果 |
|---|---|
| `basic_info` | code 0，`user_name`「用户21654079」+ 头像签名直链 |
| `bookshelf` | code 0，**total 39**，本页 30，`has_more=true` |
| `directory/all_items` | code 0，**654 章**，`book_info` 含封面/简介/字数 |
| `full/mget` + CM | code 0，单章 **2167 字**明文 |
| `comment/list` | code 0，**总数 2285**，`cursor` 可翻页 |
| `search/tab` | code 0，解析出书籍列表 |
| `new_category/front` | code 0 |
| `search/rank_list` | code 0 |
| `search/cue` | code 0 |

### 12.3 三个必须知道的坑（已修）

**① `aid` 必须从 query 取，不能写死**
正文 mget 的 query 是 `aid=3040`，其余是 `aid=1967`。
`x-ladon` 与 `x-argus` 都必须用 query 里的这个 aid；写死 1967 → 正文回 `code 6000 当前版本不安全`。

**② body 必须是紧凑 JSON（无空格）**
`x-ss-stub = md5(body)`。Python `json.dumps` 默认带 `", "` / `": "` 分隔符，
与 Dart `jsonEncode` 的字节不同 → stub 不匹配 → 网关拒绝。
必须 `json.dumps(obj, separators=(",", ":"), ensure_ascii=False)`。

**③ 传输必须走 curl / Dart / OkHttp，不能用 Python http.client**
`novelfm-hl.snssdk.com`（正文）会做客户端/TLS 指纹校验：
同一条已签名的请求，用 `curl` 重放返回 12KB 正常数据，用 Python `http.client`
（即使 ALPN、header 名大小写、Accept 全部对齐）一律 `code 6000`。
结论：签名可以在任何语言里算，但发送要用「像 App 的」HTTP 栈。

**④ 公共参数集必须完整**
`_base724()` 少 `device_brand` / `device_platform` / `device_type` 中任意一个，
`directory/all_items` 会返回 **200 + Content-Length: 0**（空 body），
而书架接口却仍然能返回 —— 这是「App 里 0 章」类问题的经典成因。

### 12.4 评论 body 的正确结构（文档旧版有误，以此为准）

`sort` / `count` / `group_id` / `group_type` / `comment_source` / `comment_type` /
`server_channel` 都在**顶层**；`business_param` 只放阅读定位相关字段：

```json
{
  "business_param": {
    "book_id": "7647823184720301118",
    "comment_sort_debug": false,
    "end_offset_time": 0,
    "fold_type": 1,
    "item_count": 0,
    "item_version": "",
    "max_item_count": 0,
    "need_danmaku_occlusion_face_data": false,
    "para_index": 0,
    "playlet_item_duration": 0,
    "read_item_count": 0,
    "req_type": 0,
    "start_offset_time": 0,
    "need_count": true
  },
  "comment_source": 1,
  "comment_type": 2,
  "count": 2,
  "group_id": "7647823184720301118",
  "group_type": 1,
  "server_channel": 7,
  "sort": 1
}
```

把 `sort`/`count` 塞进 `business_param` 会得到
`InvalidRequest … BusinessParam.Sort: expected string` 等类型错误。
