# 番茄小说 纯净版 (GodBook/fanqie-pure-reader) — 番茄 API 调用点归纳

仓库：`/tmp/pure`（Flutter UI + 嵌入式 Rust 本地代理；番茄上游调用**全部**在 `rust/src/`，`lib/` 下只有 `https://p3-novel.byteimg.com/...` 封面常量）。只读扫描，未改动仓库、未发网络请求。

总览：共 **57 个端点点节**、约 **62 个不同的上游 `host+path`**（含 4 个设备注册链端点、6 个书旗端点、2 个账号路由端点（其内 9 个 bookshelf 资源）、3 个正文端点、1 个漫画复用小节），覆盖文件：`rust/src/endpoints/*.rs`（base/home/search/author/book/content/dhcontent/toutiao/wkcontent/comments/community/audio/audio_text/reader_video/full/video/manga/account_history/account_library/shuqi/*）、`rust/src/device/register.rs`、`rust/src/sign/*.rs`、`rust/src/upstream/{client,cm,dh,http}.rs`、`rust/src/crypto.rs`、`rust/src/upstream/shuqi/*.rs`。

---

## 通用

### 1. 全部 host（代码中出现，照抄）
| host / 常量 | 值 | 位置 |
|---|---|---|
| `HOST_FQNOVEL` / `HOST_FQNOVELB` | `https://api5-normal-sinfonlineb.fqnovel.com` | rust/src/endpoints/base.rs:11,13 |
| `HOST_FQNOVELA` | `https://api5-normal-sinfonlinea.fqnovel.com` | base.rs:12；device/register.rs:404 |
| `HOST_FQNOVELC` | `https://api5-normal-sinfonlinec.fqnovel.com` | base.rs:15（7.0.9.32 抓包搜索页） |
| `HOST_NOVEL_SNSSDK` | `https://novel.snssdk.com` | base.rs:16 |
| `HOST_READING_SNSSDK` | `https://reading.snssdk.com` | base.rs:17 |
| `HOST_FANQIENOVEL` | `https://fanqienovel.com` | base.rs:18（实际未直接使用，另有 `BOOK_DIRECTORY_DETAIL_URL` 字符串） |
| 旧详情 host | `https://api3-normal-sinfonlinea.fqnovel.com` | book.rs:185 `NOVEL_DETAIL_HOST`；video.rs:36 |
| 旧评论 host | `https://api3-normal-sinfonlineb.fqnovel.com` | comments.rs:24 `BOOK_COMMENTS_LEGACY_HOST` |
| 音频播放 host | `https://api5-sinfonlineb.novelfm.com` | audio.rs:194 `AUDIO_PLAY_HOST` |
| 书旗加密口 | `https://ocean.shuqireader.com` | upstream/shuqi/url.rs:4 `HOST` |
| 书旗 H5 目录 | `https://www.shuqi.com/chapter?bid={book_id}` | upstream/shuqi/url.rs:16 `toc_h5_url` |
| 书旗正文 CDN | `{scheme}://{host}/...`，host 候选 `c1.shuqireader.com`、`c2.shuqireader.com` | endpoints/shuqi/content.rs:17 `CDN_HOSTS`；url.rs:21 `content_cdn_url` |
| 设备注册 | `https://log.snssdk.com/service/2/device_register/` | device/register.rs:288 |
| 渠道检查 | `https://ichannel.snssdk.com/service/2/app_alert_check/` | device/register.rs:339 |
| 其它（读图/封面/测试） | `https://p3-novel.byteimg.com`（漫画原图 `https://p3-novel.byteimg.com/origin/{uri}`，manga.rs:271-282；lib/novel/starter_books.dart 封面）；`https://v26-reading-video.fqnovelvod.com`（仅 testdata spade_vectors.rs:89 示例） | — |

### 2. 请求模式 `UpstreamMode`（base.rs:24-28）
- `DeviceSigned`：走设备池，把 URL 中 `{device_id}` `{install_id}` `{openudid}` `{cdid}` 等占位符替换成设备值，**并**注入签名头。
- `Signed`：不占设备、不替换占位符，只注入签名头（如 `api_type=full` 正文、novelfm 播放、DH 内容）。
- `NoSign`：完全不签名（书旗、fanqienovel.com 目录、host 直出的图片/视频 CDN、`novel.snssdk.com` item_info）。
- `build_upstream_url(host, path, params)`：`rust/src/endpoints/util.rs:40`；参数编码 `encode_query`（util.rs:28，Go `url.Values.Encode` 风格，排序并 `+` 转义空格），`restore_placeholders` 还原 `%7B...%7D`。

### 3. 公共 header 构造
- `UpstreamClient::do_resp`（rust/src/upstream/client.rs:196）：默认 `User-Agent: com.dragon.read/66732 (Linux; U; Android 10; zh_CN; Pixel 4 XL; Build/QD1A.190821.007;tt-ok/3.12.13.4-tiktok)`（`DEFAULT_USER_AGENT`，client.rs:13），随后被 spec.headers 同名覆盖（大小写不敏感），签名头再覆盖。
- `dragon_read_headers()`（base.rs:149）→ `user_agent_headers("com.dragon.read")`（util.rs:145），即**仅** `User-Agent: com.dragon.read`。绝大多数端点用这个。
- `dragon_read_json_headers()`（base.rs:153）：`User-Agent: com.dragon.read` + `Content-Type: application/json; charset=utf-8`（`CONTENT_TYPE_JSON`）。POST JSON 用。
- `phoenix_player_headers()`（base.rs:158）：`User-Agent: com.phoenix.read/71332 (Linux; U; Android 16; zh_CN; 25053RT47C; Build/BP2A.250605.031.A3; Cronet/TTNetVersion:04657795 2026-01-23 QuicVersion:c67e9834 2025-09-08)`，`Accept: application/json; charset=utf-8,application/x-protobuf`，`Content-Type: application/json`，`x-xs-from-web: 0`，`sdk-version: 2`。
- `novel_reader_content_headers(y)`（dhcontent.rs:22）：`User-Agent: com.ss.android.article.news/13400 (Linux; U; Android 10; zh_CN; tb8788p1_64_bsp; Build/QQ3A.200805.001; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)`，`Accept-Encoding: gzip, deflate`，`y: <DH y>`。
- `wkcontent_headers()`（wkcontent.rs:15）：UA `com.cat.readall/15800 (Linux; U; Android 9; zh_CN; FRD-AL10; Build/HUAWEIFRD-AL10; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)`，`sdk-version: 2`，`passport-sdk-version: 505317`，`x-vc-bdturing-sdk-version: 4.0.3.cn`，`x-tt-request-tag: n=0;s=1;p=0`，`x-ss-dp: 6589`。
- `book_headers()`（book.rs:73）：UA `Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/136.0.0.0 Mobile Safari/537.36`（`BOOK_USER_AGENT`），`Accept: application/json`。
- `dragon_read_json_headers` 之外的 UA 常量：`UA_DRAGON="com.dragon.read"`，`UA_ANDROID_BROWSER="Mozilla/5.0 (Linux; Android 13)"`，`UA_WINDOWS_BROWSER="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"`（base.rs:19-22）。
- `item_info_headers()`（book.rs:358）：含 `Referer: https://novel.snssdk.com/`。
- `novel_detail_headers()`（book.rs:190 附近）：7.0.9.32 固定 UA/头。
- 书旗加密口固定 9 头（upstream/shuqi/request.rs:105-128）：`content-type: application/x-www-form-urlencoded`、`user-agent: okhttp/3.12.13`、`x-sq-req-platform: an`、`x-sq-s-key: 23011413`、`x-sq-sv: 3.0`、`x-sq-public: <xor_base64(public)>`、`x-sq-req-encrypt: sdk`、`x-sq-req-encrypt-param: x-sq-public`、`x-sq-api-encrypt: 1`。

### 4. 签名 / 加密算法所在文件与函数
- 签名总入口：`rust/src/sign/mod.rs` — `Manager::generate_headers(query_string, post_data)`（:47）→ `generate_headers_at`（:78）。默认 `aid=1967`（可被 query 里的 `aid` 覆盖，:45）、`license_id=1611921764`、`enable_gorgon=false`、`argus_style=ArgusBean551`。
  - 输出头：`x-ss-req-ticket`（ts*1000）、`x-khronos`（ts 秒）、`x-ladon`（`ladon::ladon_encrypt(ts, license_id, aid, 4字节随机)`）、`x-argus`（`argus::argus_get_sign`，含 query hash、stub_hex、timestamp、aid、license_id、device_id、install_id(bean field16)、rand）、POST 体非空时 `x-ss-stub`（body MD5 hex）、可选 `x-gorgon`（默认关闭）。
- `rust/src/sign/argus.rs`：`ARGUS_SIGN_KEY_HEX="fc78e0a9657a0c748ce51559903ccf03510e51d3cff232d71343e88a321c5304"`、`ARGUS_AES_KEY_HEX="d31e3718288a1027baab59f146a09a9c"`、`ARGUS_AES_IV_HEX="ea180a0336ed352fcd24e4d50018ae54"`、`ARGUS_551_PREFIX=[0xf2,0x81]`；`argus_get_sign` / `argus_query_hash` / `argus_body_hash` / `argus_encrypt_enc_pb`（protobuf）。
- `rust/src/sign/ladon.rs`：`ladon_encrypt` / `ladon_encrypt_raw` / `ladon_expand_hash_table`。
- `rust/src/sign/simon.rs`：`simon_enc` / `simon_dec`（argus 用的 SIMON 分组加密）。
- `rust/src/sign/sm3.rs`、`rust/src/sign/abogus.rs`（`generate_a_bogus(url_search_params, user_agent)`，fanqienovel.com 目录用）、`rust/src/sign/gorgon.rs`（`generate_x_gorgon`，默认不启用）、`rust/src/sign/protobuf.rs`。
- 正文解密：`rust/src/crypto.rs:196 decrypt_upstream(encrypted_b64, secret_key_hex)`（AES-CBC + PKCS7，密钥来自设备 `secret_key`）；`gzip/gunzip/gunzip_capped`（:165-187）。
- 设备注册链加密：`rust/src/device/crypto.rs` — `tt_encrypt(data, random_bytes32)`（:18，TTEncrypt，`TT_MAGIC=[0x74,0x63,0x05,0x10,0x00,0x00]`、`TT_FIXED_STRING_B64`）、`encrypt_register_key_request(device_id, iv)`（:84）、`decrypt_register_key(encrypted_key_b64)`（:58）、`REGISTER_KEY_MASTER_HEX="ac25c67ddd8f38c1b37a2348828e222e"`、`REGISTER_KEY_REQ_KEY_B64="rCXGfd2POMGzeiNIgo4iLg=="`、`reverse_hex`、`uuid_v4`、`rand_mac`。
- DH 加密正文：`rust/src/upstream/dh.rs` — `generate_y()`（:69，3071 位素数 `DH_PRIME_DEC`，:10 照抄见源码）、`decrypt_dh_content(y, c, state)`（:98）、`DHState`、`dh_req_key`。
- 协议级密钥握手（full mget）：`rust/src/upstream/cm.rs` — `CM::new`（:74）、`CM::client_handshake()`（:92，返回 base64 key 放入 body）、`CM::decrypt(server_key_b64, content_b64)`（:108）；素数 `CM_PRIME_HEX`（:17）。
- 传输：`rust/src/upstream/http.rs`（`HttpTransport`，`API_BODY_LIMIT_BYTES=64*1024*1024`，`request_with_limit`/`request_bounded`/`request_body_bounded`，`account_transport()` 不跟随重定向），超时 15s（client.rs:124），`max_retries=3`，401/403 视为设备失效，429/5xx 同设备重试 2 次。
- 设备池：`rust/src/device/mod.rs`（`MIN_POOL_SIZE=5`、`MAX_POOL_SIZE=20`，池内设备经 `register.rs` 注册得到 `device_id`/`install_id`/`secret_key`），持久化加密 `device/pool_crypto.rs`。

### 5. 设备参数常量
- `reading724_params()`（base.rs:194-223，28 项，注册表见 `reading724_tests`）：`iid={install_id}`, `device_id={device_id}`, `ac=wifi`, `channel=xiaomi_1967_64`, `aid=1967`, `app_name=novelapp`, `version_code=72432`, `version_name=7.2.4.32`, `device_platform=android`, `os=android`, `ssmix=a`, `device_type=25053RT47C`, `device_brand=Redmi`, `language=zh`, `os_api=36`, `os_version=16`, `manifest_version_code=72432`, `resolution=1280*2620`, `dpi=520`, `update_version_code=72432`, `host_abi=arm64-v8a`, `dragon_device_type=phone`, `pv_player=72432`, `compliance_status=0`, `need_personal_recommend=1`, `player_so_load=1`, `is_android_pad_screen=0`, `rom_version=miui_V816_OS3.0.9.0.WOLCNXM`。
- 另一套 6.5.1.32 常量包（book.rs:40/123/405/406、search.rs:15、video.rs:42，值一致）：`aid=1967&app_name=novelapp&version_code=65132&version_name=6.5.1.32&channel=xiaomi_1967_64&os_api=28&os_version=9&device_type=FRD-AL10&device_brand=honor&resolution=1080*1920&dpi=480&manifest_version_code=65132&update_version_code=65132&pv_player=65132&rom_version=FRD-AL10%2B8.0.0.556%28C00%29&compliance_status=0`（`resolution` 等）。
- 8.x 新闻端常量（dhcontent.rs:14、book.rs:127、search.rs:12）：`aid=13&app_name=novelapp/news_article&version_code=66.9 / 708 / 7.0.8&device_type=25053RT47C&os_version=10/15&openudid={openudid}&manifest_version_code=708&update_version_code=70899`。
- `DevInfo::new_dev_info()`（device/register.rs:63-93）：`device_type="MI 12"`, `os_api="29"`, `os_version="10"`, `resolution="1440*2392"`, `dpi="560"`, `device_brand="Xiaomi"`, `channel="xiaomi_1967_64"`, `version_code="65132"`, `version_name="6.5.1.32"`, `manifest_version_code="65132"`, `update_version_code="65132"`, `rom="EMUI-<13位随机字母数字>"`, `rom_version=<2位随机>`，`user_agent="com.dragon.read/{manifest} (Linux; U; Android {os_version}; zh_CN; {device_type}; Build/MMB29M; Cronet/TTNetVersion:9ac8d95c 2024-11-25 QuicVersion:3f326df4 2024-11-14)"`；`openudid=random_hex_lower(16)`，`cdid/uuid/clientudid=uuid_v4()`。
- `register.rs:12-13`：`PKG_NAME="com.dragon.read"`、`SDK_VERSION="v04.04.05-ov-android"`。
- 书旗设备身份（upstream/shuqi/params.rs）：`APP_USER_ID="8158804976"`（游客 user_id），`CI_UID="8000000"`（章节接口旧 uid），`sqUniqDeviceId` 22 位随机字母数字、`utdid` 28 位、`sn` 16 hex、`umidtoken` 40 hex、`otdd` 22 位；公共参数 35 键：`soft_id=1, ver=261013, subVer=sqrelease, appVer=12.7.0.268, theme=day, platform=an, placeid=1069, sdk=32, cpu=x86_64, pkg_cpu=arm64-v8a, wh=900x1600, msv=3, vc=5d73, mod=BVL-AN16, manufacturer=HONOR, brand=HONOR, net_type=wifi, first_placeid=src1069, aak=a3a840, utype=pre_vip, net=4, net_env=4, permissionType=0, personalized=1, contentRecom=1, rom=12`；`x-sq-public` 36 键顺序 `PUB_ORDER`（多 `enc`，不含 `timestamp`）；`GATEWAY_KEY="sq_app_gateway"`、`SG_APP_KEY="23011413"`、`SV="3.0"`、`sign(row, SKEY)`、`SQ_SV`、`enc18(uid, ts)`。
- 本地代理路由表（`endpoints/mod.rs:174-190` 及各文件 `register`；HTTP 前缀由 `dispatch.rs` 处理）：`search`, `search_cue`, `hot_search`, `category_front`, `homepage_recommend`, `series_feed`, `series_related`, `book`, `book_detail_legacy`, `directory`, `novel_detail`, `related`, `forum_id`, `book_comments_legacy`, `book_share`, `share_short_url`, `playlet_share`, `content`, `full`, `toutiao`, `wkcontent`, `comments_*`, `community_topic`, `author_info`, `author_bookshelf`, `rank_data`, `tones`, `audio_book_detail`, `audio_chapter_info`, `audio_play`, `audio_timeline`, `video`, `video_detail`, `pseries`, `reader_video_match`, `manga`, 书旗 `shuqi_*` 等 50 个；`dispatch.rs:151-152` 另有本地 `POST /api/v1/account/fanqie/history`、`/api/v1/account/fanqie/library`（在这两个路由内部再发番茄上游，见下文）。

---

## 首页 / 搜索 / 作者

### GET /reading/bookapi/bookmall/tab/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVEL`）
- path: `/reading/bookapi/bookmall/tab/v`
- 位置：rust/src/endpoints/home.rs:123（`homepage_recommend`，route `homepage_recommend`）；home.rs:315（同端点，另一条 tab 分支）
- 请求参数：`reading724_params()` 全量 28 项 + 约 60 个 UI 场景参数，代码默认值：`need_personal_recommend`（由 `personalized` 决定，"0"/"false"→0 否则 1）、`last_search_query_from_rec=false`、`ClickedContent=""`、`client_template=0`、`last_tab_index`（默认=tab_index）、`screen_width_px=1281`、`classic_tab_style=v3`、`tab_type=2`、`first_use_category_select=false`、`last_session_video_tab_type=0`、`current_name=""`、`disable_digg_stat=false`、`ecom_refresh_type=0`、`pad_column_cover=0`、`last_tab_type=0`、`req_rank_category_id=0`、`video_tab_cold_start=0`、`offset=0`、`session_id`（透传）、`video_type_preferences_str=[]`、`auth_aweme=false`、`cold_start_is_double_gd=false`、`page_entry_time=0`、`cold_start_session=1`、`tab_index=0`、`lore_tab_style=v5`、`device_level=3`、`unlimited_short_series_change_type=0`、`book_id=0`、`ecom_impression_start_time=0`、`enable_search_box_collapse=false`、`landing_bottom_tab_type=0`、`bottom_tab_type=0`、`top_tab_extra=""`、`migration_top_tab_enable=false`、`auth_backward=true`、`pad_column_detail=0`、`after_genre_preference_popup=0`、`client_req_type=1`、`req_rank_algo=101`、`unlimited_short_series_next_offset=0`、`normal_session_cnt_in_day=6`、`cold_start_session_cnt_in_day=2`、`sys_mini_window=1`、`app_mini_window=0`、`har_status=0`、`cold_start_session_cnt_in_life=2`、`charging=0`、`normal_session_cnt_in_life=6`、`is_power_save_mode=0`、`app_dark_mode=0`、`screen_brightness=36`、`battery_pct=10`、`down_speed=51430`、`sys_dark_mode=0`、`font_scale=100`、`network_type=4`、`current_volume=0`
- header：`dragon_read_headers()`（`User-Agent: com.dragon.read`）；签名 `DeviceSigned`（x-ladon/x-argus/x-khronos/x-ss-req-ticket）
- 响应解析：`raw_json` 原样透传（不重命名字段）；`session_id_from_response` 递归找 `session_id` 字段（session.rs:107）并 `record_device_session` 绑定设备
- 备注：支持内部 `pin_device`（`INTERNAL_DEVICE_PIN_KEY`）固定设备；第二处调用会 `enable_search_box_collapse=false`、`top_tab_extra=""` 等。

### GET /reading/bookapi/bookmall/cell/change/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/bookmall/cell/change/v`
- 位置：rust/src/endpoints/home.rs:246（`series_feed`，route `series_feed`）
- 请求参数：`cell_id`（必填）、`tab_type` 默认 `16`、`client_template` 默认 `2`、`client_req_type` 默认 `2`、`unlimited_selector_change_type` 默认 `2`、`screen_width_px` 默认 `1281`、`offset` 默认 `0`、可选 `cell_name`/`cell_sub_id`/`selected_items`/`sub_selected_items`/`session_id`/`filter_ids`，另加 `last_search_query_from_rec=false`、`ClickedContent=""`、`last_tab_index=0`、`classic_tab_style=v3`、`first_use_category_select=false`、`disable_digg_stat=false`、`ecom_refresh_type=0`、`pad_column_cover=0`、`last_tab_type=0`、`req_rank_category_id=0`、`video_tab_cold_start=0`、`last_session_video_tab_type=0`、`current_name=""`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：原样透传 JSON（`raw_json`）
- 备注：另有 `/v1/` 变体见 `### GET /reading/bookapi/bookmall/cell/change/v1/`（rank_data）。

### GET /reading/bookapi/plan/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/plan/v`
- 位置：rust/src/endpoints/home.rs:349（`series_related`）
- 请求参数：`book_id`、`filter_ids`（=book_id，去重过滤），其余来自 `reading724_params()`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/search/tab/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- URL 模板（search.rs:13,82）：`https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/tab/v?bookshelf_search_plan=4&offset={offset}&user_is_login=1&bookstore_tab=2&passback={passback}&query={query}&count={count}&search_source=1&clicked_content=search_history&use_lynx=false&use_correct=true&tab_type={tab_type}` + `READING_SEARCH_QUERY_SUFFIX`（`&tab_name=store&pad_column_cover=0&is_first_enter_search=false&iid={install_id}&device_id={device_id}&ac=wifi&channel=xiaomi_1967_64&aid=1967&app_name=novelapp&version_code=65132&version_name=6.5.1.32&device_platform=android&os=android&ssmix=a&device_type=FRD-AL10&device_brand=honor&language=zh&os_api=28&os_version=9&manifest_version_code=65132&resolution=1080%2A1920&dpi=480&update_version_code=65132&pv_player=65132&gender=2&need_personal_recommend=1&player_so_load=1&is_android_pad_screen=0&host_abi=arm64-v8a&dragon_device_type=phone&rom_version=FRD-AL10%2B8.0.0.556%28C00%29&compliance_status=0`）
- 位置：rust/src/endpoints/search.rs:13,15,82,93-115（`search_reading`，route `search` 默认路径）
- 请求参数：`query`/`q`（必填）、`offset` 默认 `0`、`count` 默认 `0`、`tab_type` 默认 `1`、`passback` 默认 =offset；`need_personal_recommend` 会被替换为 `personal_recommendation_flag`（0/1）
- header：`dragon_read_headers()`；`DeviceSigned`（因为 suffix 含 `{install_id}`/`{device_id}` 占位符）
- 响应解析：`Upstream::json` → `raw_json` 透传
- 备注：`search_type=fanqie` 时改走下面的 `api.fanqiesdk.com` 搜索。

### GET /api/novel/channel/homepage/search/search/v1/
- host: `https://api.fanqiesdk.com`
- path: `/api/novel/channel/homepage/search/search/v1/?`
- 位置：rust/src/endpoints/search.rs:10-12,36-60（`search_fanqie`，route `search` + `search_type=fanqie`）
- 请求参数：`q`、`offset` + `FANQIE_SEARCH_QUERY_SUFFIX`：`&enterfrom_aid=&enter_from=inner_search&app_name=news_article&version_name=7.0.8&app_version=7.0.8&channel=tt_huawei2019_yz&version_code=708&device_platform=android&parent_enterfrom=novel_list&novel_host=&aid=13&scm_version=1.0.0.4112&device_type=25053RT47C&device_brand=Redmi&language=zh&os_api=35&os_version=15&openudid={openudid}&update_version_code=70899&plugin=0&tma_jssdk_version=1.10.0.0&rom_version=miui__os2.0.209.0.volcnxm`
- header：`user_agent_headers("com.ss.android.article.news/13400")`；`DeviceSigned`
- 响应解析：先 `strip_control_chars` 去除 ≤0x08/0x0B/0x0C/0x0E–0x1F/0x7F 控制字符再 `serde_json::from_slice`，透传
- 备注：代码注释说明只因 suffix 带 `openudid={openudid}` 才必须用 DeviceSigned。

### GET /reading/bookapi/search/cue/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/search/cue/v`
- 位置：rust/src/endpoints/search.rs:141（`search_cue`，route `search_cue`）
- 请求参数：`reading724_params()` + `cue_type` 默认 `0`、`bookstore_tab`（取 `tab_type`）默认 `2`、`user_is_login=0`、`search_source=1`、可选 `tab_name`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（注释：`data_v1[]` 由 `rotate_interval_ms` 轮播）

### GET /reading/bookapi/search/rank_list/v:version/
- host: `https://api5-normal-sinfonlinec.fqnovel.com`（`HOST_FQNOVELC`）
- path: `/reading/bookapi/search/rank_list/v:version/`（`:version` 是字面路径段，非占位符）
- 位置：rust/src/endpoints/search.rs:168（`hot_search`，route `hot_search`）
- 请求参数：`reading724_params()` + `show_type` 默认 `472`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传；注释称返回一个 cell 含 50 个 tag：`tag_title`、`tag_attached`、`display_tag`

### GET /reading/bookapi/new_category/front/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/new_category/front/v`
- 位置：rust/src/endpoints/search.rs:205（`category_front`，route `category_front`）
- 请求参数：`reading724_params()` + `category_tab` 默认 `1`（1=男频）、`need_hot=0`、`last_chose_tab=1`、`source=0`、`distinct_style=0`、`new_category_tab=1`、`sub_category_tab=0`、`req_scene=0`、`category_tab_v2=1`、`last_choose_tab_v2=1`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传；注释读取 `data.category_tab_config.tab_list[].category_tab/tab_name`、`cell_data[].atom_data[].category_data{name,pic_url,category_id}`，`sub_tabs`

### GET /reading/user/basic_info/get/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/user/basic_info/get/v`
- 位置：rust/src/endpoints/author.rs:46（`author_info`）
- 请求参数：`reading724_params()` 覆盖 `user_id={author_id}`（必填）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/ugc/person/bookshelf/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/ugc/person/bookshelf/v`
- 位置：rust/src/endpoints/author.rs:77（`author_bookshelf`）
- 请求参数：`reading724_params()` + `user_id={author_id}`、`count` 默认 `30`、`offset` 默认 `0`、`tab_name=""`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/bookmall/cell/change/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/bookmall/cell/change/v1/`
- 位置：rust/src/endpoints/author.rs:157（`rank_data`）
- 请求参数：`reading724_params()` + `cell_id={rank_id}`、`offset` 默认 0、`genre_tab` 默认 `2`、`rank_sub_info_id` 默认 `2`、`algo_type` 默认 `101`、`cell_gender=2`、`main_algo_type=101,100,108,207,109,102,200,208,188,111,205`、`gender_list_type=1`、`change_type=1`、`rank_list_sub_tab_type_list=1,2`、`web_page_version_code=1`、`tab_type=2`、`list_gender=1`、`limit=12`、`genre_tab_name_list=小说,出版,短剧,漫剧,听书,短篇`、`support_gender_list=true`、`rank_sub_info_type=0`、`book_type=0`、`genre_tab_list=2,3,4,5,6,7`、`web_page_key=common-rank-list-v1`、`main_algo_name=推荐榜,完本榜,新书榜,书友榜,追更榜,黑马榜,巅峰榜,书荒榜,礼物榜,阅读榜,作者榜`、`list_type=daily`、`rank_list_style_type=1`、`client_req_type=1`、`normal_session_cnt_in_day=65`、`gender=2`、`cold_start_session_cnt_in_day=3`、`sys_mini_window=1`、`app_mini_window=0`、`har_status=0`、`cold_start_session_cnt_in_life=3`、`charging=0`、`normal_session_cnt_in_life=65`、`is_power_save_mode=0`、`app_dark_mode=0`、`screen_brightness=40`、`battery_pct=5`、`down_speed=51412`、`sys_dark_mode=0`、`font_scale=100`、`network_type=4`、`current_volume=0`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/audio/toneinfo/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/audio/toneinfo/`
- 位置：rust/src/endpoints/author.rs:177（`tones`）
- 请求参数：`reading724_params()` + `book_id`（必填）、`is_exempt=false`、`is_local_book=false`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 书籍详情 / 目录 / 分享

### GET /reading/bookapi/detail/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVEL`）
- URL 模板（book.rs:50）：`{HOST_FQNOVEL}/reading/bookapi/detail/v?book_id={book_id}&aid=1967&app_name=novelapp&channel=xiaomi_1967_64&version_code=65132&version_name=6.5.1.32&device_platform=android&os=android&device_id={device_id}&iid={install_id}&ssmix=a&device_type=FRD-AL10&device_brand=honor&language=zh&os_api=28&os_version=9&manifest_version_code=65132&resolution=1080*1920&dpi=480&update_version_code=65132&pv_player=65132&ac=wifi&host_abi=arm64-v8a&dragon_device_type=phone&rom_version=FRD-AL10%2B8.0.0.556%28C00%29&compliance_status=0`
- 位置：rust/src/endpoints/book.rs:39-40,42-64（`book_detail_legacy`）
- 请求参数：`book_id`（必填，go_query_escape）+ `BOOK_DETAIL_LEGACY_QUERY_SUFFIX`（6.5.1.32 常量包）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET https://fanqienovel.com/api/reader/directory/detail
- host: `https://fanqienovel.com`
- URL 模板（book.rs:97-107）：`https://fanqienovel.com/api/reader/directory/detail?bookId={book_id}&msToken={ms_token}&a_bogus={a_bogus}`
- 位置：rust/src/endpoints/book.rs:69-118（`book`，route `book`）
- 请求参数：`bookId`（必填）、`msToken`（`generate_ms_token(182)`，字符集 `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_`）、`a_bogus`（`sign::abogus::generate_a_bogus("bookId={book_id}", BOOK_USER_AGENT)`）
- header：`book_headers()`：`User-Agent: Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/136.0.0.0 Mobile Safari/537.36`，`Accept: application/json`；模式 **NoSign**（无 x-argus 等）
- 响应解析：透传
- 备注：这是唯一走 `fanqienovel.com` 的正式端点：`abogus.rs` 生成 a_bogus。

### GET /reading/bookapi/directory/all_items/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- URL 模板（book.rs:167）：`{HOST_FQNOVEL}/reading/bookapi/directory/all_items/v?book_type=0&item_data_list_md5=&catalog_data_md5=&book_id={book_id}&book_info_md5=&need_version=true&device_id={device_id}&ac=wifi&channel=xiaomi_1967_64&aid=1967&app_name=novelapp&version_code=65132&version_name=6.5.1.32&device_platform=android&os=android&ssmix=a&device_type=FRD-AL10&device_brand=honor&language=zh&os_api=28&os_version=9&manifest_version_code=65132&resolution=1080*1920&dpi=480&update_version_code=65132&pv_player=65132&=&need_personal_recommend=1&player_so_load=1&is_android_pad_screen=0&host_abi=arm64-v8a&dragon_device_type=phone&rom_version=FRD-AL10+8.0.0.556%28C00%29&compliance_status=0`
- 位置：rust/src/endpoints/book.rs:122-123,166-180（`directory`，`api_type != novel` 分支）；video.rs:40-42 同模板
- 请求参数：`book_id`（必填）+ 上述 6.5.1.32 query（注意源码里有个空键 `&=&`）
- header：`user_agent_headers(UA_ANDROID_BROWSER)`（`Mozilla/5.0 (Linux; Android 13)`）；`DeviceSigned`
- 响应解析：透传

### GET /api/novel/book/directory/list/v1/
- host: `https://novel.snssdk.com`（`HOST_NOVEL_SNSSDK`）
- URL 模板（book.rs:150）：`{HOST_NOVEL_SNSSDK}/api/novel/book/directory/list/v1/?app_name=news_article&version_name=7.0.8&app_version=7.0.8&device_id={device_id}&aid=13&device_id={book_id? 见常量}&...`——常量 `DIRECTORY_NOVEL_BOOK_ID_PREFIX` 与 `DIRECTORY_NOVEL_QUERY_SUFFIX`（`&aid=13&device_type=25053RT47C&os_version=15&openudid={openudid}&manifest_version_code=708&update_version_code=70899`），其中 `device_id` 为 `random_numeric_id(16)`（不是设备池 id）
- 位置：rust/src/endpoints/book.rs:124-127,139-164（`directory`，`api_type=novel`）
- 请求参数：`book_id` + 上述新闻端常量
- header：`user_agent_headers("com.ss.android.article.news")`；`DeviceSigned`
- 响应解析：透传

### GET /reading/ugc/postdata/detail/v
- host: `https://api3-normal-sinfonlinea.fqnovel.com`（`NOVEL_DETAIL_HOST`）
- path: `/reading/ugc/postdata/detail/v`
- 位置：rust/src/endpoints/book.rs:185-186,246-252（`novel_detail`）
- 请求参数（book.rs:211-240 全量固定）：`post_id`（必填）、`relative_id=0`、`source_type=16`、`relative_type=5`、`ac=wifi`、`channel=43536133a`、`aid=1967`、`app_name=novelapp`、`version_code=70932`、`version_name=7.0.9.32`、`device_platform=android`、`os=android`、`ssmix=a`、`device_type=2112123AC`、`device_brand=Xiaomi`、`language=zh`、`os_api=33`、`os_version=13`、`manifest_version_code=70932`、`resolution=1080*2313`、`dpi=440`、`update_version_code=70932`、`host_abi=armeabi-v7a`、`dragon_device_type=phone`、`pv_player=70932`、`compliance_status=0`、`need_personal_recommend=1`、`player_so_load=1`、`is_android_pad_screen=0`、`rom_version=miui_V816_V816.0.10.0.TLDCNXM`
- header：`novel_detail_headers()`（book.rs:186 附近，7.0.9.32 UA）；模式 **Signed**（非 DeviceSigned）
- 响应解析：透传

### GET /reading/reader/book/recommend_data_plan/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/book/recommend_data_plan/v`
- 位置：rust/src/endpoints/book.rs:259,280-286（`related`）
- 请求参数：`reading_724_params` 风格 + `book_id`、`source=5`、`cdid={cdid}`
- header：`user_agent_headers(UA_ANDROID_BROWSER)`；`DeviceSigned`
- 响应解析：透传

### GET /reading/ugc/item/mix_data/get/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/ugc/item/mix_data/get/v`
- 位置：rust/src/endpoints/book.rs:294,339-346（`forum_id`）
- 请求参数：`reading724_large_screen_params()`（`resolution` 覆盖为 `1280*2772`，见 comments.rs:56-60）；POST body 为 JSON
- header：`dragon_read_json_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /api/novel/book/directory/detail/v/
- host: `https://novel.snssdk.com`
- path: `/api/novel/book/directory/detail/v/`
- 位置：rust/src/endpoints/book.rs:354,389-396（`item_info`）
- 请求参数：`aid=1319`、`item_ids`（必填）等
- header：`item_info_headers()`（含 `Referer: https://novel.snssdk.com/`）；模式 **NoSign**
- 响应解析：透传

### GET /reading/user/share/info/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path/模板：`/reading/user/share/info/v`（book.rs:449-455，`share_short_url` 系 param 形式）；模板（book.rs:403）：`/reading/user/share/info/v?tone_id=0&share_type=0&group_id={book_id}` + `BOOK_SHARE_INFO_URL_SUFFIX`（`&only_share_status=false&status=0&...&gender=2&need_personal_recommend=1...&compliance_status=0`，完整见 book.rs:404）
- 位置：rust/src/endpoints/book.rs:403-404,449-455（`playlet_share`）；book.rs:515,538-542（`book_share`，`mode=share|both`）
- 请求参数：`group_id`={book_id}（必填）、suffix 中 6.5.1.32 常量包
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/excerpt/list/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path/模板：`/reading/bookapi/excerpt/list/v?limit=0&book_id={book_id}` + `BOOK_SHARE_EXCERPT_URL_SUFFIX`（book.rs:406）
- 位置：rust/src/endpoints/book.rs:405-406,541（`book_share`，`mode=excerpt|both`）
- 请求参数：`book_id`、`limit=0`、suffix
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传；`book_share` 的 `mode` 非法时本地返回 `{"excerpts":null,"share_info":null}`

### GET /reading/user/share/short_url/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/user/share/short_url/`
- 位置：rust/src/endpoints/book.rs:516,472-479（`share_short_url`）
- 请求参数：`target`（必填）+ `share_info_device_params()`（book.rs:498-513：`ac=wifi, channel=xiaomi_1967_64, aid=1967, app_name=novelapp, version_code=65132, version_name=6.5.1.32, device_platform=android, os=android, ssmix=a, device_type=FRD-AL10, device_brand=honor, language=zh, os_api=28, os_version=9, manifest_version_code=65132, resolution=1080*1920, dpi=480, update_version_code=65132, pv_player=65132, need_personal_recommend=1, player_so_load=1, is_android_pad_screen=0, host_abi=arm64-v8a, dragon_device_type=phone, compliance_status=0`）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 正文

### GET /reading/reader/full/v/
- host: `https://reading.snssdk.com`（`CONTENT_FULL_URL`）
- URL 模板：`https://reading.snssdk.com/reading/reader/full/v/?aid=1967&app_name=novelapp&channel=0&device_platform=android&device_id={device_id}&device_type=Honor10&item_id={item_id}&os_version=0&version_code=66.9`
- 位置：rust/src/endpoints/content.rs:12,17-20,38（`content`，`api_type=full` 默认）；manga.rs:33,41
- 请求参数：`item_id`（单个 item，逗号列表时切 batch）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：读取 `data.content`（base64 加密串）→ `crypto::decrypt_upstream(content, dev.secret_key)` 解密后写回 `data.content`；失败时兜底读 `data.novel_data.book_id` 再走 full mget；`full_item_content` 读 `data.item_infos.{item_id}.content`、`.title`
- 备注：加密内容解密；`decrypt_upstream` 见 crypto.rs:196。

### GET /reading/reader/batch_full/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`CONTENT_BATCH_URL`）
- URL 模板：`https://api5-normal-sinfonlineb.fqnovel.com/reading/reader/batch_full/v?aid=1967&app_name=novelapp&channel=0&device_platform=android&device_id={device_id}&device_type=Honor10&os_version=0&version_code=66.9&book_id=0&item_ids={item_id}&novel_text_type=1&req_type=1`
- 位置：rust/src/endpoints/content.rs:13-14,22-24,141（`handle_batch`，`item_ids` 含逗号或 `api_type=batch`）；manga.rs:34
- 请求参数：`item_ids`（逗号分隔）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：遍历 `data` 下每个 `{item_id}` 对象的 `content` 字段→`decrypt_upstream` 明文回写；空 data 原样返回

### GET /api/novel/book/reader/content/v1
- host: `https://novel.snssdk.com`（`HOST_NOVEL_SNSSDK`）
- URL 模板：`https://novel.snssdk.com/api/novel/book/reader/content/v1?aid=13&app_name=novelapp&channel=0&device_platform=android&device_type=25053RT47C&item_id={item_id}&os_version=10&support_image=1&version_code=66.9`
- 位置：rust/src/endpoints/dhcontent.rs:13-17,96-105（`fetch_novel_reader_content`，被 content.rs `api_type=novel` 与 toutiao.rs:11-19 route `toutiao` 调用）
- 请求参数：`item_id`（必填，`item_ids` 别名）
- header：`novel_reader_content_headers(y)`：`User-Agent: com.ss.android.article.news/13400 (Linux; U; Android 10; zh_CN; tb8788p1_64_bsp; Build/QQ3A.200805.001; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)`，`Accept-Encoding: gzip, deflate`，`y: {DH y}`；模式 **Signed**
- 响应解析：读响应头 `y`、`c`；读 body `data.content`；`c=1` 时把 content 当 c；再 `dh::decrypt_dh_content(y, c, state)` 解密，写回 `data.content` 并加 `data.content_decrypted = true`
- 备注：DH 密钥交换 `upstream/dh.rs::generate_y`（素数 `DH_PRIME_DEC`），`DHState`。

### POST /novelfm/playerapi/full/mget/v1/
- host: `https://novelfm-hl.snssdk.com`（`FULL_MGET_URL`）
- URL 模板：`https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/?aid=3040&app_name=novelapp&channel=0&device_id={device_id}&device_platform=android&device_type=UGFFI55&iid={install_id}&os_version=0&version_code=58932&version_name=5.8.9.32`
- 位置：rust/src/endpoints/full.rs:17,50-64（`get_chapters`，route `full`）
- 请求参数（body JSON）：`{"book_id": book_id, "item_ids": item_ids, "key": <CM::client_handshake() 结果>}`；query 见 URL
- header：`dragon_read_json_headers()`；`DeviceSigned`
- 响应解析：`data.item_infos` 每个 item 的 `content` 用 `CM::decrypt(server_key_b64, content_b64)` 解密（`decrypt_full_item_content`，full.rs:154）；另有 `key` 相关处理
- 备注：`upstream/cm.rs::CM` 自定义大素数 DH 握手，素数 `CM_PRIME_HEX`（cm.rs:17）。

## 评论 / 社区（全部 `dragon_read_json_headers()`，除 legacy / summary / topic）

### POST /novel/commentapi/comment/list/{group_id}/v1
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path 模板：`{BOOK_REVIEWS_PATH}{group_id}/v1`，`BOOK_REVIEWS_PATH="/novel/commentapi/comment/list/"`，`group_id` 经 `go_path_escape`
- 位置：rust/src/endpoints/comments.rs:15,267-275（后半段同端点，path 带尾斜杠：`format!("{BOOK_REVIEWS_PATH}{}/v1/", ...)`，comments.rs:649、694 用于 playlet_hot_comments/danmaku、comments.rs:314 用于 playlet_comments）
- 请求参数（query）：`reading724_params()`；POST body 来自 `book_review_body`（comments.rs:100-134）：`business_param` 内 `book_id`、`count`、`cursor`（可选，仅当非空）、`need_count`（`cursor.is_empty()`）、`insert_comment_ids`（可选）、`group_id`、`sort`（默认 1）、`offset`（可选）等；playlet 版 `playlet_comment_body`（:157-182）多 `book_id=series_id`、`tag`（可选）、`insert_comment_ids`；playlet danmaku（:201-219）`count=90`、`group_id=vid`、`sort=1`
- header：`dragon_read_json_headers()`；`DeviceSigned`，method 显式 `POST`
- 响应解析：透传；参数默认：`count=20`（book）、`sort=1`、`group_id` 缺省 = `book_id`

### POST /novel/commentapi/comment/add/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/novel/commentapi/comment/add/v1/`
- 位置：rust/src/endpoints/comments.rs:19,611-617（`playlet_comment_add`）
- 请求参数：query = `reading724_params()` 并 `aid=1967`（comments.rs:604）；body = `playlet_comment_add_body`（:353-376）：`business_param{book_id, offset(offset_ms, 可选), shark_param{type}(shark_type 可选)}`、`group_id`、`text`、`vid`（可选）
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### POST /novel/commentapi/reply/add/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/novel/commentapi/reply/add/v1/`
- 位置：rust/src/endpoints/comments.rs:20,521-531（`playlet_comment_reply`）
- 请求参数：query `reading724_params()`；body（comments.rs:497-512）：`business_param{book_id=series_id, ref_reply_id(可选), insert_reply_ids(可选)}`、`group_id=series_id`、`text`（必填）及可选透传键
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### POST /novel/commentapi/idea/list/{item_id}/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path 模板：`{IDEA_LIST_PATH}{item_id}/v1/`，`IDEA_LIST_PATH="/novel/commentapi/idea/list/"`
- 位置：rust/src/endpoints/comments.rs:16,721-727（`idea_list`）
- 请求参数：query `reading724_params()`；body `idea_list_body`（:223-231）：`item_id`、`item_version`、`comment_source`（默认 0）
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### POST /novel/commentapi/reply/list/{comment_id}/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path 模板：`{COMMENT_REPLIES_PATH}{comment_id}/v1/`，`COMMENT_REPLIES_PATH="/novel/commentapi/reply/list/"`
- 位置：rust/src/endpoints/comments.rs:17,824-830（`comment_replies`）；comments.rs:867-873（`playlet_comment_replies`，query 换成 `reading724_large_screen_params()`，body 含 `business_param{book_id=series_id, ref_reply_id, insert_reply_ids}`、`group_id`、`comment_id`、`count`）
- 请求参数：query `reading724_params()`；body 含 `business_param.book_id`、`group_id`、`count`、`cursor`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### POST /reading/ugc/novel_comment/digg/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/ugc/novel_comment/digg/v`
- 位置：rust/src/endpoints/comments.rs:22,461-472（`playlet_comment_digg`）
- 请求参数：query `reading724_params()`；body（:447-454）：`comment_id`（必填）、`digg_type`（`liked ? 1 : 3`）、可选 `book_id`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST（虽然路径是 GET 风格的 `/v`，代码固定用 POST）
- 响应解析：透传

### GET /reading/ugc/novel_comment/book/v/
- host: `https://api3-normal-sinfonlineb.fqnovel.com`（`BOOK_COMMENTS_LEGACY_HOST`）
- path: `/reading/ugc/novel_comment/book/v/`
- 位置：rust/src/endpoints/comments.rs:24-25,763-769（`book_comments_legacy`）
- 请求参数（query）：`book_id`（必填）、`count` 默认 `10`、`offset` 默认 `0` 等（:747-756）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/reader/item_summary/mget/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/item_summary/mget/v`
- 位置：rust/src/endpoints/comments.rs:18,898-904（`chapter_summary`）
- 请求参数：`item_ids`、`book_id`（:891-892）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（章节摘要）

### GET /reading/ugc/novel_comment/topic/v1/  与  /reading/ugc/topic/content/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path：`community_part=comments` 时 `/reading/ugc/novel_comment/topic/v1/`，否则 `/reading/ugc/topic/content/v1/`
- 位置：rust/src/endpoints/community.rs:44-54（`community_topic`）
- 请求参数：`reading724_params()` + `topic_id`（必填，10–20 位纯数字校验）、`book_id=11111`；comments 模式追加 `service_id=6`、`source=bookstore`、`has_book=true`、`count=20`、`offset`（默认 0，clamp 0..1_000_000）、`sort`（`create_time` 或默认 `smart_hot`）、`session_id`（可选）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 音频 / 听书

### GET /reading/bookapi/audio/detail/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/audio/detail/`
- 位置：rust/src/endpoints/audio.rs:28,45-52（`audio_book_detail`）
- 请求参数：`reading_724_params()` + `version=v3`、`book_id`（必填）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/reader/audio/playinfo/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/audio/playinfo/`
- 位置：rust/src/endpoints/audio.rs:55,79-88（`audio_chapter_info`）
- 请求参数：`reading_724_params()` + `book_id`（必填）、`item_ids`=chapter_id（必填）、`tone_id` 默认 `0`、`req_type=0`、`is_local_book=false`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：`patch_playinfo_keys` → 遍历 `video_model`（JSON 字符串）内 `video_list[].encrypt_info` 的 `encrypt`（bool）、`spade_a`、`kid`，用 `video::derive_spade_content_key(spade_a)` 补 `key_hex`（`patch_playinfo_keys`，audio.rs:131-190）；另读 `code`

### POST /novelfm/playerapi/video_model/mget/v1
- host: `https://api5-sinfonlineb.novelfm.com`（`AUDIO_PLAY_HOST`）
- path: `/novelfm/playerapi/video_model/mget/v1`
- 位置：rust/src/endpoints/audio.rs:194-195,248-256（`audio_play`）
- 请求参数（query 固定，audio.rs:210-228）：`os=android, aid=3040, ssmix=a, manifest_version_code=632, dpi=440, device_brand=Redmi, language=zh, os_api=35, comment_tag_c=5, vip_state=0, host_abi=arm64-v8a, category_style=1, need_personal_recommend=1, rom_version=miui_V816_OS3.0.1.0.VMRCNXM`
- 请求 body（JSON，:231-241）：`{"audio_type":0,"bgm_used":0,"book_id":book_id,"device_score":0,"item_ids":[ids...],"multi_shift":false,"source":"default","tone_id":int_default(...,0),"user_select_start_para":0,"user_select_start_para_off":0}`
- header：`dragon_read_json_headers()`；模式 **Signed**（不走设备池）；失败重试到 4 次（`AUDIO_PLAY_ATTEMPTS`）
- 响应解析：`code`（0 成功）、`video_info`、`video_model_datas[].video_model`（JSON 字符串，`encrypt/spade_a` 同上派生 key）

### GET /api/novel/audio/speech/text/v1/
- host: `https://api-sinfonlinea.fanqiesdk.com`
- path: `/api/novel/audio/speech/text/v1/`
- 位置：rust/src/endpoints/audio_text.rs:22-23,83-90（`audio_timeline`）；wkcontent.rs:10-11,39-47（`wkcontent`，raw_url 拼接）
- 请求参数：`item_id`（缺省取 `item_ids`）、`genre` 默认 `4`、`tone_id` 默认 `99`；其余固定为浏览器端（aid=6589）常量：`device_platform=android, os=android, ssmix=a, aid=6589, app_name=gold_browser, version_code=150800, version_name=15.8.0, manifest_version_code=15800, update_version_code=158004(wkcontent 为 15800), ab_group=94569,102754, ab_feature=94563,102749, resolution=1080*1920, dpi=480, device_type=FRD-AL10, device_brand=honor, language=zh, os_api=28, os_version=9, ac=wifi, current_launch_mode=enter_launch, pass_through=update64, recommend_switch=true, current_launch_mode_hot=enter_launch, is_db=0, today_first_launch_mode=enter_launch, dq_param=1, isTTWebViewHeifSupport=0, plugin=0, openlive_plugin_status=0, client_vid=13599182,15697199,13812938, rom_version=28, iid={install_id}, device_id={device_id}`
- header：audio_text 用 `dragon_read_headers()`；wkcontent 用 `wkcontent_headers()`（`com.cat.readall/15800` UA、`sdk-version:2`、`passport-sdk-version:505317`、`x-vc-bdturing-sdk-version:4.0.3.cn`、`x-tt-request-tag:n=0;s=1;p=0`、`x-ss-dp:6589`）；均 `DeviceSigned`
- 响应解析：透传（语音时间轴文本）

### GET /reading/reader/audio/timepoint/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/audio/timepoint/`
- 位置：rust/src/endpoints/audio_text.rs:110,137-144（`audio_timeline` 或独立 route）
- 请求参数：`book_id`、`item_id`、`tone_id`、`req_type` 等（audio_text.rs:128-131）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 视频 / 短剧

### POST /novel/player/multi_video_model/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVELB`）
- URL 模板（base.rs:179-181 `phoenix_player_url()`）：`{HOST_FQNOVELB}/novel/player/multi_video_model/v1/?iid={install_id}&device_id={device_id}&ac=wifi&channel=update_64&aid=8662&app_name=novelread&version_code=71332&version_name=7.1.3.32&device_platform=android&os=android&ssmix=a&device_type=25053RT47C&device_brand=Redmi&language=zh&os_api=36&os_version=16&manifest_version_code=71332&resolution=1280*2772&dpi=520&update_version_code=71332&host_abi=arm64-v8a&dragon_device_type=phone&pv_player=71332&compliance_status=0&need_personal_recommend=1&player_so_load=1&is_android_pad_screen=0`
- 位置：rust/src/endpoints/base.rs:178-182；video.rs:220-243（`fetch_phoenix_video_model`，短剧多清晰度）；video.rs:1155（`pseries`）
- 请求参数（body JSON，video.rs:220-232）：`{"biz_param":{"detail_page_version":0,"device_level":3,"disable_digg_stat":false,"need_all_video_definition":true,"need_mp4_align":false,"use_os_player":false,"use_server_dns":false,"video_platform":1024},"mixed_video_id_map":{"1004":[video_id]}}`；pseries 版（video.rs:1127-1146）：`biz_param` 追加 `pseries_type`（默认 5）、`offset`（默认 1）、`count`（默认 30）、`total`（默认 80）、`from_category:"search"`、`category_name:"related"`、`mode:"range"`、`continue_play:0`，`mixed_video_id_map:{"1004":[pseries_id]}`
- header：`phoenix_player_headers()`（`com.phoenix.read/71332` 长 Cronet UA、`x-xs-from-web:0`、`sdk-version:2`）；`DeviceSigned` POST
- 响应解析：video.rs 内解析 `video_list[]`、`main_url`/`backup_url`、`encrypt_info{encrypt,kid,spade_a,encryption_method:"cenc-aes-ctr"}`、`status`、`media_type`（:331、358 测试向量），下载后做 CENC 解密（`mp4_needs_cenc_decrypt`、`cenc_index_for_file`）

### POST /novel/player/video_detail/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path/模板：`VIDEO_DETAIL_PATH = "/novel/player/video_detail/v1/"`；`video_detail_url()`（video.rs:1072-1074）＝ `phoenix_player_url()` 把 `/novel/player/multi_video_model/v1/` 替换为该 path（即带全部 phoenix query）
- 位置：rust/src/endpoints/video.rs:44,1048-1054,1072-1074（`video_detail`）
- 请求参数：body 由 `video_detail_body`（:1084-1114）构造：`biz_param{device_level:3, need_all_video_definition:true, need_mp4_align:false, source(默认 5), use_os_player:false, video_id_type(默认 1), video_platform(可选), ...}`；`series_id` 来自 `series_id`/`book_id` 参数
- header：`phoenix_player_headers()`；`DeviceSigned` POST
- 响应解析：透传（含 `main_url` 等）

### POST /novel/player/video_model/v1/
- host: `https://api3-normal-sinfonlinea.fqnovel.com`（`SHORTPLAY_VIDEO_MODEL_URL`）
- URL 模板（video.rs:36）：`https://api3-normal-sinfonlinea.fqnovel.com/novel/player/video_model/v1/?iid={install_id}&device_id={device_id}&aid=1967&app_name=novelapp&version_code=72132&version_name=7.2.1.32&device_platform=android&device_brand=Xiaomi&os_version=13&cdid={cdid}`
- 位置：rust/src/endpoints/video.rs:36,250-273（`fetch_shortplay_video_model`）
- 请求参数（body JSON）：`{"video_id":video_id,"content_type":1004,"biz_param":{detail_page_version:0,device_level:3,disable_digg_stat:false,disable_video_relate_book:false,from_video_id:"",need_all_video_definition:true,need_mp4_align:false,source:4,use_os_player:false,use_server_dns:false,video_platform:3}}`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：与 phoenix 同一套 video_list 解析

### GET /reading/reader/video/timepoint/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/video/timepoint/`
- 位置：rust/src/endpoints/reader_video.rs:27-35（`reader_video_match`）
- 请求参数：`reading_724_params()` + `book_id`（必填）、`req_type=2`（注释：`MatchMotionComic (2)`）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 漫画

### （复用）GET /reading/reader/full/v/ 与 /reading/reader/batch_full/v
- host: `https://reading.snssdk.com` 与 `https://api5-normal-sinfonlineb.fqnovel.com`（manga.rs:33-45 两个常量与 content.rs 相同）
- 位置：rust/src/endpoints/manga.rs:85、151（取章节正文取 picInfos）、manga.rs:41-45
- 请求参数：`build_content_url(item_id, api_type)`（api_type 默认 `full`，batch 分支）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：在正文中查找 `picInfos` → `parse_and_download` → `download_image`（`NoSign`、`UA_WINDOWS_BROWSER`、`raw_url` = 图片 URL，manga.rs:403-410）→ `decrypt_manga_image(enc, key)`（AES-256-GCM，12 字节 nonce 前缀 + 16 字节 tag，manga.rs:416）→ 落盘 `/src/{sha256}.{ext}`
- 备注：原图相对 uri 经 `manga_origin_image_url` 补 `https://p3-novel.byteimg.com/origin/{uri}`（manga.rs:271-282）。

## 设备注册链（`rust/src/device/register.rs`，不走 `Upstream`，直接用 `HttpTransport`）

### POST https://log.snssdk.com/service/2/device_register/
- host: `https://log.snssdk.com`
- path: `/service/2/device_register/`
- 位置：rust/src/device/register.rs:286-323（`device_register`）
- 请求参数（query）：`DevInfo::url_params`（:96-140）：`tt_data=a, os_api=29, device_type=MI 12, ssmix=a, manifest_version_code=65132, dpi=560, version_name=6.5.1.32, ts=<now_secs>, cpu_support64=true, app_type=normal, appTheme=light, ac=wifi, host_abi=arm64-v8a, update_version_code=65132, channel=xiaomi_1967_64, _rticket=<now_millis>, device_platform=android, version_code=65132, cdid=<uuid>, os=android, is_android_pad=0, openudid=<hex16>, package=com.dragon.read, resolution=1440*2392, os_version=10, language=zh, device_brand=Xiaomi, need_personal_recommend=1, aid=1967, minor_status=0, app_name=novel, mcc_mnc=46007`（按 key 排序后拼接）
- 请求体：`gzip(json)` 再 `tt_encrypt` 加密：`{"magic_tag":"ss_app_log","header":{...},"_gen_time":<ms>}`；header 内含 `display_name:"番茄小说"`, `update_version_code`, `manifest_version_code`, `aid:1967`, `channel`, `package:"com.dragon.read"`, `app_version:"6.5.1.32"`, `version_code:"65132"`, `sdk_version:"v04.04.05-ov-android"`, `sdk_target_version:29`, `os:"Android"`, `device_model:"MI 12"`, `device_brand:"Xiaomi"`, `device_manufacturer:"Google"`, `device_category:"phone"`, `cpu_abi:"arm64-v8a"`, `release_build:<uuid>`, `density_dpi`, `display_density:"mdpi"`, `resolution:<x 代 *>`, `language:"zh"`, `mac:<rand_mac>`, `timezone:8`, `access:"wifi"`, `not_request_sender:0`, `carrier:"CHINA MOBILE"`, `mcc_mnc:"46007"`, `rom:"EMUI-<13随机>"`, `rom_version`, `sig_hash:<md5(uuid)>`, `openudid`, `clientudid`, `sim_serial_number:[]`, `region:"CN"`, `tz_name:"Asia/Shanghai"`, `tz_offset:28800`, `sim_region:"cn"`
- header：`content-type: application/octet-stream;tt-data=a`、`accept-encoding: gzip`、`user-agent: com.dragon.read/65132 (Linux; U; Android 10; zh_CN; MI 12; Build/MMB29M; Cronet/TTNetVersion:9ac8d95c 2024-11-25 QuicVersion:3f326df4 2024-11-14)`、`host: log.snssdk.com`、`connection: Keep-Alive`
- 响应解析：`device_id_str`/`device_id`、`install_id_str`/`install_id`（`pick_str`）
- 备注：`tt_encrypt`（device/crypto.rs:18，固定 magic `74 63 05 10 00 00`、固定 key blob `TT_FIXED_STRING_B64`）

### GET https://ichannel.snssdk.com/service/2/app_alert_check/
- host: `https://ichannel.snssdk.com`
- path: `/service/2/app_alert_check/`
- 位置：rust/src/device/register.rs:326-377（`app_alert_check`）
- 请求参数：`DevInfo::url_params` + `device_id` + `iid`
- header：`content-type: application/octet-stream;tt-data=a`、`accept-encoding: gzip`、`log-encode-type: gzip`、`x-tt-request-tag: t=0;n=1`、`x-ss-req-ticket:<ms>`、`sdk-version: 2`、`passport-sdk-version:<version_code>`、`x-vc-bdturing-sdk-version: 3.7.4.cn`、`user-agent`、`host: ichannel.snssdk.com`、`connection: Keep-Alive` + `Manager::generate_headers`（x-argus/x-ladon/x-khronos）
- 响应解析：忽略

### POST https://api5-normal-sinfonlinea.fqnovel.com/reading/user/privilege/add/v/
- host: `https://api5-normal-sinfonlinea.fqnovel.com`
- path: `/reading/user/privilege/add/v/`
- 位置：rust/src/device/register.rs:379-426（`activate_premium`）
- 请求参数（query，排序）：`aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android, device_type, iid, os_version=0, version_code=61532, version_name=6.1.5.32, manifest_version_code=61532, update_version_code=61532`
- 请求体 JSON：`{"add_count_daily":0,"amount":2592000,"privilege_id":7210376203117531962,"from":8,"unique_key":"<ms>"}`
- header：无（`&[]`），不签名
- 响应解析：忽略（失败静默）

### POST https://reading.snssdk.com/reading/crypt/registerkey
- host: `https://reading.snssdk.com`
- path: `/reading/crypt/registerkey`
- 位置：rust/src/device/register.rs:428-538（`register_key`）
- 请求参数（query，排序）：`aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android, iid, os_version=0, version_code=6.1.5.32, version_name=6.1.5.32`
- 请求体：`gzip(json({"content": encrypt_register_key_request(device_id, None)}))`
- header：`User-Agent: com.dragon.read`、`Content-Encoding: gzip` + `Manager::generate_headers(query, Some(compressed))` 签名头；POST
- 响应解析：`data.key`（base64）→ `decrypt_register_key` → 大写 hex 作为设备 `secret_key`；重试 3 次（每次 sleep 1s）
- 备注：解密后的 `secret_key` 用于正文 `decrypt_upstream`（AES-CBC）。

## 书旗（`rust/src/endpoints/shuqi/*` + `upstream/shuqi/*`，全部 `UpstreamMode::NoSign`）

### POST /sqan/render/render/search/native_v3
- host: `https://ocean.shuqireader.com`（`proto::HOST`）
- path: `/sqan/render/render/search/native_v3`（`proto::path::SEARCH`）
- 位置：rust/src/upstream/shuqi/url.rs:10；rust/src/endpoints/shuqi/search.rs:111-125（`shuqi_search`）
- 请求参数：body 为 `data=<uri_encode(xor_base64(json))>`（`proto::app_body`），biz 项：`page=searchResultV3`、`query=<key>`、`timestamp=<now_ms>`；公共参数 35 键（见「通用」）+ 设备 5 键 + `enc=enc18(uid,ts)`、`timestamp`、`isTeenMode=0`、`sqSv`、`sign`、`key=sq_app_gateway`
- header：书旗固定 9 头（见「通用」）
- 响应解析：`data` 下 JSON（`raw_json` 透传）；`handle_search` 读取键见 search.rs
- 备注：书旗搜索不支持分页（注释：`page` 是模块名常量）。

### POST /sqan/sqapi/bff/api/v1/reader/titlepage
- host: `https://ocean.shuqireader.com`
- path: `/sqan/sqapi/bff/api/v1/reader/titlepage`（`TITLEPAGE`）
- 位置：url.rs:11；shuqi/book.rs:62-75（`handle_book`）、shuqi/toc.rs:139（取总章数）
- 请求参数：biz `bookId=<bid>`；`uid` 缺省 `APP_USER_ID=8158804976`（toc.rs 传 `None`）
- header：同上
- 响应解析：`data.bookInfo`（book.rs:74）、`data.bookInfo.chapterTotalNum`（toc.rs:146-153）

### POST /sqan/sqapi/bff/api/v1/reader/chapterinfo
- host: `https://ocean.shuqireader.com`
- path: `/sqan/sqapi/bff/api/v1/reader/chapterinfo`（`CHAPTERINFO`）
- 位置：url.rs:12；shuqi/content.rs:102-112、shuqi/toc.rs:121-130
- 请求参数：biz `bookId`、`chapterId`（toc 只传 `bookId`），`uid=Some("8000000")`（`proto::CI_UID`）
- header：同上
- 响应解析：`data.chapter.chapterId`（基准章 id）、`data.chapter.name`

### GET https://www.shuqi.com/chapter?bid={book_id}
- host: `https://www.shuqi.com`
- path/模板：`https://www.shuqi.com/chapter?bid={book_id}`（`toc_h5_url`）
- 位置：rust/src/upstream/shuqi/url.rs:16-18；调用见 shuqi/toc.rs（H5 全量目录主路）
- 请求参数：`bid`
- header：`browser_headers()` = `User-Agent: okhttp/3.12.13`（`proto::UA`）
- 响应解析：HTML 解析整本目录 + 真章名
- 备注：`get_text` → `raw_json` 不适用，直接文本。

### GET {scheme}://{c1|c2}.shuqireader.com/httpserver/filecache/get_book_content_{book_id}_{chapter_id}_{flag}_0_0.html
- host: `c1.shuqireader.com` / `c2.shuqireader.com`（`endpoints/shuqi/content.rs:17 CDN_HOSTS`）
- 模板：`{scheme}://{host}/httpserver/filecache/get_book_content_{book_id}_{chapter_id}_{flag}_0_0.html`（`content_cdn_url`，url.rs:21-35）
- 位置：rust/src/upstream/shuqi/url.rs:21；shuqi/content.rs:90-110 区域
- 请求参数：路径内 `book_id`、`chapter_id`、`flag`；`flag`/`host` 由调用方枚举
- header：`browser_headers()`（`okhttp/3.12.13`）
- 响应解析：正文 HTML 文本，经 `shuqi/crypto.rs` 解码（`xor_base64` 等）

## 账号历史 / 书架（本地路由内部再请求上游；`HttpTransport::account_transport()` 不跟随重定向，带用户 Cookie，无设备池）

### GET /reading/bookapi/read_history/list/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/read_history/list/v1/`
- 位置：rust/src/endpoints/account_history.rs:68-112（本地路由 `POST /api/v1/account/fanqie/history`，dispatch.rs:151）
- 请求参数：`aid=1967&app_name=novelapp&device_platform=android&version_code=73932&version_name=7.3.9.32&device_id={device_id}&iid={install_id}&book_type=0&limit=0&offset={offset}&last_min_read_timestamp_ms=0&full_field=false&is_first_load={true|false}&query_soft_deleted=false`
- header：`Manager::new().generate_headers(query, None)` 签名头 + `Cookie: <用户cookie>` + `User-Agent: com.dragon.read/66732 (...Pixel 4 XL...)`（`DEFAULT_USER_AGENT`）
- 响应解析：透传给本地调用方（8MB 上限）
- 备注：本地入参 `HistoryRequest{cookie, offset, last_min_read_timestamp_ms, is_first_load, device_id}`，仅 POST、禁 query、body 上限 `ACCOUNT_REQUEST_BODY_LIMIT`。

### GET/POST /reading/bookapi/read_history/list/v1/ 等 9 个资源
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`ORIGIN`，account_library.rs:13）
- 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 `POST /api/v1/account/fanqie/library`，dispatch.rs:152）
- 资源 → method + path（account_library.rs:139-147）：
  - `history` GET `/reading/bookapi/read_history/list/v1/`
  - `shelf_list` GET `/reading/bookapi/bookshelf/list/v1/`
  - `shelf_info` GET `/reading/bookapi/bookshelf/info/v1/`
  - `progress_list` GET `/reading/bookapi/read_progress/list/v1/`
  - `progress_batch` POST `/reading/bookapi/read_progress/get/v1/`
  - `folder_list` POST `/reading/distribution/bookshelf_folder/list/v1/`
  - `folder_detail` POST `/reading/distribution/bookshelf_folder/detail/v1/`
  - `topping` GET `/reading/bookapi/bookshelf/topping/get/v1/`
  - `tabs` GET `/reading/bookapi/bookshelf/tab/v1/`
- 请求参数：公共 `aid=1967&app_name=novelapp&device_platform=android&version_code=73932&version_name=7.3.9.32&device_id&iid`；history 附加 `book_type, limit=0, offset, last_min_read_timestamp_ms=0, full_field=true, is_first_load=true, query_soft_deleted=false`；shelf_list `server_time=0`；progress_list `limit=0`；topping `min_data_version=0`；tabs `session_data=""`；POST body：progress_batch `{"book_ids":{<book_type>:[ids]}}`、folder_list `{"offset":..,"count":50,"preview_items_limit":50,"target_id":"","has_detail":true}`、folder_detail `{"folder_id":..,"offset":..,"limit":50,"target_id":"","has_detail":true}`
- header：签名头 `Manager::new().generate_headers(query, body)` + `Cookie` + `DEFAULT_USER_AGENT` +（POST 时）`Content-Type: application/json; charset=utf-8`
- 响应解析：透传

## 统计与覆盖

- 本文档共写 **57 个**以 `### METHOD path` 标记的端点点节（其中 1 个为漫画复用小节、2 个账号路由小节各含多个资源：account_library 一节内列出 9 个 `host+path`，书旗 CDN 一节为模板）；对应上游不同 `host+path` 约 **62 个**。
- 覆盖文件（均已读取）：`rust/src/endpoints/{base,home,search,author,book,content,dhcontent,toutiao,wkcontent,comments,community,audio,audio_text,reader_video,full,video,manga,account_history,account_library,util,session,router,mod}.rs`、`rust/src/endpoints/shuqi/{common,book,search,toc,content,mod}.rs`、`rust/src/device/{register,mod,crypto}.rs`、`rust/src/sign/{mod,argus,ladon,simon,sm3,abogus,gorgon,protobuf}.rs`、`rust/src/upstream/{client,cm,dh,http}.rs`、`rust/src/upstream/shuqi/{url,params,request}.rs`、`rust/src/crypto.rs`、`rust/src/config.rs`、`rust/src/dispatch.rs`、`lib/novel/starter_books.dart`。
- `lib/`（Flutter 侧）没有任何番茄 API 调用；所有请求由 Rust 本地服务（默认端口 18921，`config.rs:41`）代理。
- 未修改仓库任何文件。
