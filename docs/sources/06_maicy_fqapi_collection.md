# 番茄小说 API 服务 (Maicy0609/fanqie-api-collection) — 番茄 API 调用点归纳

仓库：`/tmp/src_maicy`，origin `https://github.com/Maicy0609/fanqie-api-collection.git`，commit `692fea56f1b687b2cefee2abedf572f41cae7c0b`（2026-12-20，`merge: 合入 release/v0.6.0（cdp-poll/admin/terminal 栈）`）。Rust 核心在 `crates/fqapi-core/src/`，移植自 fqapp（现 novel-sound），上游冻结基线 `11f463a9`。只读扫描，未改仓库、未发网络请求。

总览：共 **64 个 `### METHOD /path` 端点小节**（其中 1 个漫画复用小节、1 个书旗 CDN 模板、2 个账号路由小节各含多资源、1 个账号写小节含 8 条本地路由），约 **80+ 个不同上游 `host+path`**。这是从 fqapp 移植来的独立 HTTP 服务，本地路由统一为 `http://127.0.0.1:18921/api/v1/...`（README:8、config.rs:263），Bearer token 鉴权；README 称 78 条文档路径 / 56 个已注册 API（README:10,293）。所有番茄上游调用都在 `crates/fqapi-core/src/endpoints/*.rs` 与 `device/register.rs`、`endpoints/shuqi/*`。

> 本文对照「纯净版 GodBook/fanqie-pure-reader」笔记（source2_pure_reader.md），凡新增/差异处以 **【与纯净阅读不同】** 标注。

---

## 通用

### 1. 全部 host（代码中出现，照抄）
| host / 常量 | 值 | 位置 |
|---|---|---|
| `HOST_FQNOVEL` | `https://api5-normal-sinfonlineb.fqnovel.com` | endpoints/base.rs:11 |
| `HOST_FQNOVELA` | `https://api5-normal-sinfonlinea.fqnovel.com` | base.rs:12；home.rs:155（ugc_stories）；device/register.rs:492（activate_premium）|
| `HOST_FQNOVELC` | `https://api5-normal-sinfonlinec.fqnovel.com` | base.rs:14（7.0.9.32 搜索页/rank_list；content.rs 正文 c 域）|
| `HOST_NOVEL_SNSSDK` | `https://novel.snssdk.com` | base.rs:15 |
| `UA_DRAGON` / `UA_ANDROID_BROWSER` / `UA_WINDOWS_BROWSER` | `com.dragon.read` / `Mozilla/5.0 (Linux; Android 13)` / `Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36` | base.rs:16-18 |
| `CONTENT_TYPE_JSON` | `application/json; charset=utf-8` | base.rs:19 |
| fanqiesdk 搜索 | `https://api.fanqiesdk.com` | search.rs:10（FANQIE_SEARCH_URL）|
| 语音文本 /  wkcontent | `https://api-sinfonlinea.fanqiesdk.com` | audio_text.rs:22、wkcontent.rs:10 |
| 旧详情 host | `https://api3-normal-sinfonlinea.fqnovel.com` | book.rs:189 `NOVEL_DETAIL_HOST` |
| 旧评论 host | `https://api3-normal-sinfonlineb.fqnovel.com` | comments.rs:27 `BOOK_COMMENTS_LEGACY_HOST` |
| 正文 full/batch（c 域） | `https://api5-normal-sinfonlinec.fqnovel.com` | content.rs:12-14 `CONTENT_FULL_URL`/`CONTENT_BATCH_URL` |
| full/mget | `https://novelfm-hl.snssdk.com` | full.rs:17 `FULL_MGET_URL` |
| 音频播放 host | `https://api5-sinfonlineb.novelfm.com` | audio.rs:194 `AUDIO_PLAY_HOST` |
| 短剧播放 host（V5/匿名） | `https://api5-normal-sinfonlinea.fqnovel.com` | video.rs:45-49；playback_routes.rs:36 `V5_PLAYER_HOST` |
| 短剧播放 host（VideoModel） | `api5-normal-sinfonlinec.fqnovel.com` / `api5-normal-sinfonlinea.fqnovel.com` | playback_routes.rs:38-41 `VIDEO_MODEL_HOSTS` |
| 短剧播放 host（video_tab） | `https://api5-normal-sinfonlineb.fqnovel.com` | playback_routes.rs:44 `VIDEO_TAB_HOSTS` |
| 漫画正文 | `https://reading.snssdk.com`（full）/ `https://api5-normal-sinfonlineb.fqnovel.com`（batch） | manga.rs:33-34 |
| 封面/漫画原图 | `https://p3-novel.byteimg.com/origin/{uri}` | manga.rs:280 |
| fanqienovel.com 目录 | `https://fanqienovel.com/api/reader/directory/detail?` | book.rs:69 `BOOK_DIRECTORY_DETAIL_URL` |
| fanqienovel.com 账号写 | `https://fanqienovel.com` | account_write.rs:15 `WEB_ORIGIN` |
| 书旗加密口 | `https://ocean.shuqireader.com` | upstream/shuqi/url.rs:4 `HOST` |
| 书旗 H5 目录 | `https://www.shuqi.com/chapter?bid={book_id}` | shuqi/url.rs:16 `toc_h5_url` |
| 书旗正文 CDN | `c1.shuqireader.com` / `c2.shuqireader.com` | endpoints/shuqi/content.rs:17 `CDN_HOSTS` |
| 设备注册 | `https://log.snssdk.com/service/2/device_register/` | device/register.rs:376 |
| 渠道检查 | `https://ichannel.snssdk.com/service/2/app_alert_check/` | device/register.rs:427 |
| 注册密钥 | `https://reading.snssdk.com/reading/crypt/registerkey` | device/register.rs:536 |

【与纯净阅读不同】新增 fanqiesdk 搜索/语音文本 host、c 域正文 host、v5 短剧多 host 表（playback_routes.rs:36-44）；host 常量集中在 base.rs（无 `HOST_FANQIENOVEL`/`HOST_READING_SNSSDK` 常量，直接写字面量）。

### 2. 请求模式 `UpstreamMode`（base.rs:22（enum UpstreamMode））
- `DeviceSigned`：走设备池，替换 URL 中 `{device_id}`/`{install_id}`/`{openudid}`/`{cdid}`/`{secret_key}` 占位符（`client.rs:786 substitute_device`），并注入签名头。
- `Signed`：不占设备、不替换占位符，只注入签名头（DH 正文、audio_play、novel_detail 等）。
- `NoSign`：不签名（书旗、fanqienovel.com 目录、item_info、图片 CDN、ugc_stories）。
- `Upstream::build`（base.rs:68-90）：有 body 自动 POST、否则 GET；`raw_url` 优先于 `host+path`；`no_sign = mode==NoSign`；`chapter_envelope` 触发 v5 正文信封（`client.rs:422` → `sign::v5::chapter_envelope_url`，v5.rs:1100）。
- `build_upstream_url(host,path,params)`：util.rs:40；参数编码 `encode_query`（util.rs:28，排序 + Go `url.Values.Encode` 风格 + 还原 `%7B...%7D` 占位符）；`go_query_escape`（util.rs:8）。

### 3. 公共 header 构造
- `UpstreamClient::do_resp`（client.rs:216-230）：默认 `User-Agent: com.dragon.read/66732 (Linux; U; Android 10; zh_CN; Pixel 4 XL; Build/QD1A.190821.007;tt-ok/3.12.13.4-tiktok)`（`DEFAULT_USER_AGENT`，client.rs:13），spec.headers 同名覆盖（大小写不敏感），签名头再覆盖。
- `dragon_read_headers()`（base.rs:171）→ `user_agent_headers("com.dragon.read")`（util.rs:145）：仅 `User-Agent: com.dragon.read`。绝大多数端点用。
- `dragon_read_json_headers()`（base.rs:175）：`User-Agent: com.dragon.read` + `Content-Type: application/json; charset=utf-8`。POST JSON 用。
- `video_detail_headers()`（base.rs:182-196）：`User-Agent: com.phoenix.read/71332 (Linux; U; Android 16; zh_CN; 25053RT47C; Build/BP2A.250605.031.A3; Cronet/TTNetVersion:04657795 2026-01-23 QuicVersion:c67e9834 2025-09-08)`、`Accept: application/json; charset=utf-8,application/x-protobuf`、`Content-Type: application/json`、`x-xs-from-web: 0`、`sdk-version: 2`。（纯净版叫 `phoenix_player_headers`，此处改名。）
- `novel_reader_content_headers(y)`（dhcontent.rs:21-30）：`User-Agent: com.ss.android.article.news/13400 (Linux; U; Android 10; zh_CN; tb8788p1_64_bsp; Build/QQ3A.200805.001; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)`、`Accept-Encoding: gzip, deflate`、`y: <DH y>`。
- `wkcontent_headers()`（wkcontent.rs:17-25）：UA `com.cat.readall/15800 (Linux; U; Android 9; zh_CN; FRD-AL10; Build/HUAWEIFRD-AL10; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)`、`sdk-version:2`、`passport-sdk-version:505317`、`x-vc-bdturing-sdk-version:4.0.3.cn`、`x-tt-request-tag:n=0;s=1;p=0`、`x-ss-dp:6589`。
- `book_headers()`（book.rs:71-77）：UA `Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/136.0.0.0 Mobile Safari/537.36`（`BOOK_USER_AGENT`，book.rs:70）+ `Accept: application/json`。
- `item_info_headers()`（book.rs:364-371）：iPhone Safari UA + `Accept: application/json` + `Referer: https://novel.snssdk.com/` + `Accept-Language: zh-CN,zh;q=0.9,en;q=0.8`。
- `novel_detail_headers()`（book.rs:192-205）：`com.dragon.read/70932` 长 UA，10 个头（含 `x-tt-store-region:cn-sc`、`x-ss-dp:1967` 等）。
- 书旗加密口固定 9 头（upstream/shuqi/request.rs:91-101）：`content-type: application/x-www-form-urlencoded`、`user-agent: okhttp/3.12.13`、`x-sq-req-platform: an`、`x-sq-s-key: 23011413`、`x-sq-sv: 3.0`、`x-sq-public: <xor_base64(public)>`、`x-sq-req-encrypt: sdk`、`x-sq-req-encrypt-param: x-sq-public`、`x-sq-api-encrypt: 1`。

### 4. 签名 / 加密算法所在文件与函数
- 签名总入口：`sign/mod.rs` — `Manager::generate_headers(query_string, post_data)`(mod.rs:61) → `generate_headers_with_opts`(:69) → `generate_headers_at`(:87)。默认 `aid=1967`（可被 query 的 `aid` 覆盖，mod.rs:50）、`license_id=1611921764`、`enable_gorgon=false`、`argus_style=ArgusBean551`（`Manager::new`，mod.rs:41-47）。
  - 输出头：`x-ss-req-ticket`（ts*1000）、`x-khronos`（ts 秒）、`x-ladon`（`ladon::ladon_encrypt(ts, license_id, aid, 4字节随机)`）、`x-argus`（`argus::argus_get_sign`，含 query hash、stub_hex、timestamp、aid、license_id、device_id、install_id(bean field16)、rand）、POST 体非空时 `x-ss-stub`（body MD5 hex）、可选 `x-gorgon`（默认关闭）。（mod.rs:87-125）
- `sign/argus.rs`：`ARGUS_SIGN_KEY_HEX="fc78e0a9657a0c748ce51559903ccf03510e51d3cff232d71343e88a321c5304"`(:13)、`ARGUS_AES_KEY_HEX="d31e3718288a1027baab59f146a09a9c"`(:14)、`ARGUS_AES_IV_HEX="ea180a0336ed352fcd24e4d50018ae54"`(:15)、`ARGUS_551_PREFIX=[0xf2,0x81]`(:118)、`ARGUS_551_MAGIC8`(:119)、`ARGUS_551_TAIL9`(:120)；`argus_get_sign`/`argus_query_hash`(:49)/`argus_body_hash`(:40)/`argus_encrypt_enc_pb`(:57)/`argus_encrypt_551`(:123)。
- `sign/ladon.rs`：`ladon_encrypt`(:95)、`ladon_encrypt_raw`(:78)、`ladon_encrypt_block`(:49)、`ladon_expand_hash_table`(:7)。
- `sign/simon.rs`：`SIMON_Z=0x3DC94C3A046D678B`(:3)、`simon_key_expansion`/`simon_enc`(:28)/`simon_dec`(:48)。
- `sign/sm3.rs`：`sm3_hash`(:117)；`sign/protobuf.rs` protobuf 编码。
- `sign/abogus.rs`：`generate_a_bogus(url_search_params,user_agent)`(:398)/`generate_a_bogus_at`(:408)，fanqienovel.com 目录用；`ABOGUS_TABLES`(:5)、`ab_generate_rc4_bb_str`(:260)、`rc4`(:182)。
- `sign/gorgon.rs`：`generate_x_gorgon`(:72)/`generate_x_gorgon_at`(:81)，默认不启用。
- 【与纯净阅读不同】`sign/v5.rs`（1433 行，移植自 N3urda/hongguoTV）：短剧 v5 播放签名。`APP_ID=8662`、`VERSION_CODE=74332`、`VERSION_NAME=7.4.3.32`、`CHANNEL=vivo_8662_64`、`DEVICE_TYPE=PGT-AN10`、`LICENSE=646637794`、`ARGUS_LICENSE=1611921764`、UA `com.phoenix.read/74332 (...)`(:19-36)；`MAGIC[16]`(:39)、`SIGN_KEY[32]`(:42)；公开函数 `sign_playback_v5`(:810)、`sign_playback_v5_get`(:853)、`sign_anonymous_playback_v5`(:925)、`chapter_envelope_url`(:1100)；查表 `v5_tables::{HASH_TABLE,SBOX}`。
- 正文解密：`crypto.rs:197 decrypt_upstream(encrypted_b64, secret_key_hex)` = base64 → AES-128-CBC（前 16 字节 IV，密钥 16 字节 hex）→ PKCS7 去填充 → 若有 gzip magic 则 `gunzip_capped`（`MAX_GUNZIP_BYTES=64MiB`，crypto.rs:139）；`pkcs7_pad/unpad`(:32/:47)、`aes_cbc_encrypt/decrypt`(:87/:112)、`gzip/gunzip`(:188/:183)。
- 设备注册链加密：`device/crypto.rs` — `tt_encrypt(data, random_bytes32)`(:18，TTEncrypt；`TT_MAGIC=[0x74,0x63,0x05,0x10,0x00,0x00]` :9、`TT_FIXED_STRING_B64` :7)、`tt_decrypt_response`(:78)、`decrypt_register_key`(:120)、`encrypt_register_key_request(device_id, iv)`(:146)、`REGISTER_KEY_MASTER_HEX="ac25c67ddd8f38c1b37a2348828e222e"`(:11)、`REGISTER_KEY_REQ_KEY_B64="rCXGfd2POMGzeiNIgo4iLg=="`(:12)、`reverse_hex`(:176)、`random_alnum/random_hex_lower/uuid_v4/rand_mac`(:193/:204/:212/:225)。
- DH 加密正文：`upstream/dh.rs` — `DH_PRIME_DEC`（3071 位素数，:10 照抄源码）、`generate_y()`(:69) 返回 `(y, DHState)`、`decrypt_dh_content`(:98)、`dh_req_key()`(:62，即 `rCXGfd2POMGzeiNIgo4iLg==`)、`pkcs7_pad_to`(:57)；`decrypt_dh_content_off_thread` 由 dhcontent.rs 调用。
- 协议级密钥握手（full mget）：`upstream/cm.rs` — `CM_PRIME_HEX`（:17，2048 位 MODP 素数）、`CM::new`(:74)/`new_off_thread`(:60)、`CM::client_handshake()`(:92，返回 `base64(iv+AES-128-CBC(pkcs7(pubKey)))`，key=`dh_req_key()`)、`CM::decrypt(server_key_b64, content_b64)`(:108，校验 peer pubkey 后取 shared 前 32 字节作 AES key、`decoded[..16]` 作 IV)、`gmp_to_bytes`(:37)。
- 【与纯净阅读不同】短剧 URL/内容密钥：`endpoints/video.rs` — `SPADE_CONSTANTS[64]`(:28)、`decrypt_spade_url(value,key_seed)`(:2846)、`derive_spade_content_key(value)`(:2880)、`decode_video_model_str`(:2311)、`extract_stream_variants`(:1827)；CENC MP4 解密 `mp4_needs_cenc_decrypt`(:4098)、`build_cenc_index`(:4151)、`apply_cenc_index`、`cenc_index_for_file`(:3684)、key sidecar `write_key_sidecar/read_key_sidecar`(:3590/:3597)。
- 漫画图片解密：`manga.rs:416 decrypt_manga_image(data,key)` — AES-256-GCM（12 字节 nonce 前缀 + 16 字节 tag 后缀，手写 GHASH `ghash`:491/`gf_mul`:505 + `aes256_encrypt_block`:472）；`encrypt_key` 为 32 字节 hex（manga.rs:337）。
- 传输：`upstream/http.rs`（`HttpTransport`，`API_BODY_LIMIT_BYTES=64MiB` :24，超时默认 15s，`account_transport()` :623 不跟随重定向）；`upstream/client.rs`（`max_retries=3` :150、`TRANSIENT_RETRIES=2` :31、401/403 视为设备失效 `is_auth_fail_status`:20、429/5xx 同设备重试 `is_retryable_status`:26）。设备池 `device/mod.rs`（`MIN_POOL_SIZE=5`、`MAX_POOL_SIZE=20`，:21-22）。

### 5. 设备参数常量
- `reading724_params()`（base.rs:217-246，28 项，`reading724_tests`:254 校验长度与关键值）：`iid={install_id}`, `device_id={device_id}`, `ac=wifi`, `channel=xiaomi_1967_64`, `aid=1967`, `app_name=novelapp`, `version_code=72432`, `version_name=7.2.4.32`, `device_platform=android`, `os=android`, `ssmix=a`, `device_type=25053RT47C`, `device_brand=Redmi`, `language=zh`, `os_api=36`, `os_version=16`, `manifest_version_code=72432`, `resolution=1280*2620`, `dpi=520`, `update_version_code=72432`, `host_abi=arm64-v8a`, `dragon_device_type=phone`, `pv_player=72432`, `compliance_status=0`, `need_personal_recommend=1`, `player_so_load=1`, `is_android_pad_screen=0`, `rom_version=miui_V816_OS3.0.9.0.WOLCNXM`。`reading724_large_screen_params()` 把 `resolution` 改 `1280*2772`（book.rs:29-33；comments.rs:105-110）。
- 6.5.1.32 常量包（book.rs:40/122/411/413、search.rs:23、video.rs:114，值一致）：`aid=1967&app_name=novelapp&version_code=65132&version_name=6.5.1.32&channel=xiaomi_1967_64&os_api=28&os_version=9&device_type=FRD-AL10&device_brand=honor&resolution=1080*1920&dpi=480&manifest_version_code=65132&update_version_code=65132&pv_player=65132&rom_version=FRD-AL10+8.0.0.556%28C00%29&compliance_status=0`；body 常量里含空键 `&=&`（book.rs:123、413）。
- 新闻端常量（search.rs:11-16、book.rs:125-130、dhcontent.rs:16）：`aid=13`、`app_name=news_article`/`novelapp`、`version_name=7.0.8`、`version_code=708`、`device_type=25053RT47C`、`os_version=15`、`openudid={openudid}`、`update_version_code=70899`。
- 【与纯净阅读不同】正文 7.4.5.32/aid=8662 包（content.rs:17 `CHAPTER_BAG`）：`iid={install_id}&device_id={device_id}&ac=wifi&channel=vivo_8662_64&aid=8662&app_name=novelread&version_code=74532&version_name=7.4.5.32&device_platform=android&os=android&ssmix=a&device_type=P30&device_brand=Huawei&language=zh&os_api=30&os_version=12&manifest_version_code=74532&resolution=1280*720&dpi=240&update_version_code=74532&host_abi=armeabi-v7a&cdid={cdid}&openudid={openudid}`（2026-12-19 实测；旧 aid=1967 包回空/110）。
- 【与纯净阅读不同】v5 短剧常量包（sign/v5.rs:19-36，见上）。
- `DevInfo::new_dev_info()`（device/register.rs:122-176，`dev_info_with`:130）：`device_type="MI 12"`、`os_api="29"`、`os_version="10"`、`resolution="1440*2392"`、`dpi="560"`、`device_brand="Xiaomi"`、`channel="xiaomi_1967_64"`、`openudid=random_hex_lower(16)`、`cdid/uuid/clientudid=uuid_v4()`、`rom="EMUI-<13位随机>"`、`rom_version=<2位随机>`；版本取 `config::UpstreamIdentity`（缺省 6.5.1.32/65132，可经 config.json 的 `upstream` 段覆盖，config.rs:153-154）；UA 模板 `com.dragon.read/{manifest} (Linux; U; Android {os_version}; zh_CN; {device_type}; Build/MMB29M; Cronet/TTNetVersion:9ac8d95c 2024-11-25 QuicVersion:3f326df4 2024-11-14)`。`DevInfo::url_params`(:179) 共 32 项：`tt_data=a, os_api=29, device_type=MI 12, ssmix=a, manifest_version_code=65132, dpi=560, version_name=6.5.1.32, ts=<now>, cpu_support64=true, app_type=normal, appTheme=light, ac=wifi, host_abi=arm64-v8a, update_version_code, channel, _rticket=<ms>, device_platform=android, version_code, cdid, os=android, is_android_pad=0, openudid, package=com.dragon.read, resolution, os_version, language=zh, device_brand, need_personal_recommend=1, aid=1967, minor_status=0, app_name=novel, mcc_mnc=46007`（按 key 排序后拼接 `sorted_query`:31）。
- register.rs:12-13：`PKG_NAME="com.dragon.read"`、`SDK_VERSION="v04.04.05-ov-android"`。
- 书旗设备身份（upstream/shuqi/params.rs）：`APP_USER_ID="8158804976"`(:13)、`CI_UID="8000000"`(:15)；`PUB_PARAMS` 35 键(:18)：`soft_id=1, user_id=8158804976, userId=8158804976, ver=261013, subVer=sqrelease, appVer=12.7.0.268, theme=day, platform=an, placeid=1069, sdk=32, cpu=x86_64, pkg_cpu=arm64-v8a, wh=900x1600, msv=3, vc=5d73, mod=BVL-AN16, manufacturer=HONOR, brand=HONOR, net_type=wifi, net_type_str=wifi, first_placeid=src1069, aak=a3a840, utype=pre_vip, net=4, net_env=4, permissionType=0, personalized=1, contentRecom=1, scene_code="", rom=12` + 5 设备键；`PUB_ORDER` 36 键(:47，多 `enc`、不含 `timestamp`)；`Device::random`(:102)：`sqUniqDeviceId` 22 位字母数字、`utdid` 28 位、`sn` 16 hex、`umidtoken` 40 hex、`otdd` 22 位；`GATEWAY_KEY="sq_app_gateway"`、`SG_APP_KEY="23011413"`、`SV="3.0"`（request.rs:9-13）；`sign(row,SKEY)`(crypto.rs:78)、`enc18(uid,ts)`(:109)、`KS_B64` 长密钥表(:43)。
- 本地代理路由表：`endpoints/mod.rs:186 register_all` 注册 13 个模块；REST 路径匹配 `endpoints/router.rs:23 match_rest_path`（`/api/v1/...`）；`dispatch.rs:206 dispatch` 分发，`DEVICE_BOUND_WRITE_APIS`(:170)、账号路由 `POST /api/v1/account/fanqie/history`(:151)、`/library`(:152)、account_write 8 条(:155)。`session.rs` 会话绑定设备（`DEVICE_SESSION_TTL=10min` :13，`record_device_session`:49、`session_id_from_response`:107）。

---

## 首页 / 搜索 / 作者

### GET /reading/bookapi/bookmall/tab/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVEL`）
- path: `/reading/bookapi/bookmall/tab/v`（`HOMEPAGE_RECOMMEND_PATH`，home.rs:15）
- 位置：home.rs:39-105（`homepage_recommend`，register home.rs:380）；【与纯净阅读不同】home.rs:307-331（`channel_tabs`，route `/api/v1/recommend/channels`，router.rs:518）复用同一 path
- 请求参数：`reading724_params()` 28 项 + 约 60 场景参数，代码默认：`last_search_query_from_rec=false`、`ClickedContent=""`、`client_template=0`、`last_tab_index`（缺省=`tab_index`，`strip_indexes`:23）、`screen_width_px=1281`、`classic_tab_style=v3`、`tab_type` 默认 `2`、`first_use_category_select=false`、`last_session_video_tab_type=0`、`current_name=""`、`disable_digg_stat=false`、`ecom_refresh_type=0`、`pad_column_cover=0`、`last_tab_type=0`、`req_rank_category_id=0`、`video_tab_cold_start=0`、`offset=0`、`session_id`（可选透传）、`video_type_preferences_str=[]`、`auth_aweme=false`、`cold_start_is_double_gd=false`、`page_entry_time=0`、`cold_start_session=1`、`tab_index`（默认 0）、`lore_tab_style=v5`、`device_level=3`、`unlimited_short_series_change_type=0`、`book_id=0`、`enable_search_box_collapse=false`、`landing_bottom_tab_type=0`、`bottom_tab_type=0`、`top_tab_extra=""`、`migration_top_tab_enable=false`、`auth_backward=true`、`client_req_type=1`、`req_rank_algo=101`、`normal_session_cnt_in_day=6`、`cold_start_session_cnt_in_day=2`、`sys_mini_window=1`、`app_mini_window=0`、`har_status=0`、`cold_start_session_cnt_in_life=2`、`charging=0`、`normal_session_cnt_in_life=6`、`is_power_save_mode=0`、`app_dark_mode=0`、`screen_brightness=36`、`battery_pct=10`、`down_speed=51430`、`sys_dark_mode=0`、`font_scale=100`、`network_type=4`、`current_volume=0`（home.rs:43-104）。`channel_tabs` 版：`tab_type` 默认 16、`last_tab_type` 默认 -1、`bottom_tab_type=7`、`client_req_type=3`、`app_mode=0`（home.rs:290-319），注释指出 bottom_tab_type=7 才能拿到短剧频道条。
- header：`dragon_read_headers()`；`DeviceSigned`；spec.pin_device 取 `_pinned_device`（session 绑定）
- 响应解析：`raw_json` 透传；`session_id_from_response` 递归找 `session_id` 并 `record_device_session`（home.rs:96-103）；`channel_tabs` 返回整个 `data.tab_item`（不筛单 tab）

### GET /reading/ugc/feed/cell_data/v
- host: `https://api5-normal-sinfonlinea.fqnovel.com`（`HOST_FQNOVELA`）
- path: `/reading/ugc/feed/cell_data/v`（`UGC_STORY_FEED_PATH`，home.rs:18）
- 位置：home.rs:132-159（`ugc_stories`，route `/api/v1/recommend/ugc-stories`，router.rs:511）
- 请求参数：`offset`（必填非负整数，否则 400）、`tab_type_new=8`、`aid=1967`、`session_id`（可选）
- header：`dragon_read_headers()`；模式 **NoSign**（【与纯净阅读不同】新增端点）
- 响应解析：`Upstream::json` 透传

### GET /reading/bookapi/bookmall/cell/change/v
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/bookmall/cell/change/v`（`SERIES_FEED_PATH`，home.rs:16）
- 位置：home.rs:165-269（`series_feed`，route `/api/v1/recommend/series-feed`，router.rs:505）
- 请求参数：`cell_id`（必填）、`tab_type` 默认 16、`client_template` 默认 2、`client_req_type` 默认 2、`unlimited_selector_change_type` 默认 2、`screen_width_px` 默认 1281、`offset` 默认 0、可选 `cell_name`/`cell_sub_id`/`selected_items`/`sub_selected_items`/`session_id`/`filter_ids`，其余同 homepage 的 reading724 + 场景袋（home.rs:184-267）
- header：`dragon_read_headers()`；`DeviceSigned`，pin_device 同 session
- 响应解析：透传 + session_id 绑定（home.rs:255-264）

### GET /reading/bookapi/plan/v
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/plan/v`（`SERIES_RELATED_PATH`，home.rs:17）
- 位置：home.rs:355-375（`series_related`，route `/api/v1/series/:id/related`，router.rs:439）
- 请求参数：`series_id`（必填纯数字，否则 400）→ `book_id=series_id`、`filter_ids=series_id`、`scene=10`、`from=series_short_play_info`，其余 reading724
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/search/tab/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- URL 模板（search.rs:21-23,78）：`https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/tab/v?bookshelf_search_plan=4&offset={offset}&user_is_login=1&bookstore_tab=2&passback={passback}&query={query}&count={count}&search_source=1&clicked_content=search_history&use_lynx=false&use_correct=true&tab_type={tab_type}` + `READING_SEARCH_QUERY_SUFFIX`（search.rs:23：`&tab_name=store&pad_column_cover=0&is_first_enter_search=false&iid={install_id}&device_id={device_id}&ac=wifi&channel=xiaomi_1967_64&aid=1967&app_name=novelapp&version_code=65132&version_name=6.5.1.32&...&gender=2&need_personal_recommend=1&...&compliance_status=0`）
- 位置：search.rs:72-91（`search_reading`，route `search` 默认路径；router.rs:256）
- 请求参数：`query` 或 `q`（必填）、`offset` 默认 0、`count` 默认 0、`tab_type` 默认 1、`passback` 默认=offset
- header：`dragon_read_headers()`；`DeviceSigned`（suffix 带设备占位符）
- 响应解析：`Upstream::json` 透传

### GET /api/novel/channel/homepage/search/search/v1/
- host: `https://api.fanqiesdk.com`（`FANQIE_SEARCH_URL`，search.rs:10）
- path: `/api/novel/channel/homepage/search/search/v1/?`
- 位置：search.rs:42-57（`search_fanqie`，route `search` + `search_type=fanqie`，router.rs:265）
- 请求参数：`q`、`offset` + `FANQIE_SEARCH_QUERY_SUFFIX`（search.rs:11-16：`&enterfrom_aid=&enter_from=inner_search&app_name=news_article&version_name=7.0.8&app_version=7.0.8&channel=tt_huawei2019_yz&version_code=708&device_platform=android&parent_enterfrom=novel_list&novel_host=&aid=13&scm_version=1.0.0.4112&device_type=25053RT47C&device_brand=Redmi&language=zh&os_api=35&os_version=15&openudid={openudid}&update_version_code=70899&plugin=0&tma_jssdk_version=1.10.0.0&rom_version=miui__os2.0.209.0.volcnxm`）
- header：`user_agent_headers("com.ss.android.article.news/13400")`；`DeviceSigned`
- 响应解析：`strip_control_chars`（去 ≤0x08/0x0B/0x0C/0x0E–0x1F/0x7F，search.rs:26）后再 `serde_json::from_slice`，透传

### GET /reading/bookapi/search/cue/v
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/search/cue/v`（search.rs:138）
- 位置：search.rs:122-146（`search_cue`）
- 请求参数：reading724 + `cue_type` 默认 0、`bookstore_tab`（取 `tab_type`）默认 2、`user_is_login=0`、`search_source=1`、可选 `tab_name`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（`data_v1[]` 轮播）

### GET /reading/bookapi/search/rank_list/v:version/
- host: `https://api5-normal-sinfonlinec.fqnovel.com`（`HOST_FQNOVELC`）
- path: `/reading/bookapi/search/rank_list/v:version/`（`:version` 为字面路径段）
- 位置：search.rs:157-170（`hot_search`）
- 请求参数：reading724 + `show_type` 默认 472
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（一个 cell 含 50 tag）

### GET /reading/bookapi/new_category/front/v
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/new_category/front/v`（search.rs:202）
- 位置：search.rs:181-207（`category_front`）
- 请求参数：reading724 + `category_tab` 默认 1、`need_hot=0`、`last_chose_tab=1`、`source=0`、`distinct_style=0`、`new_category_tab=1`、`sub_category_tab=0`、`req_scene=0`、`category_tab_v2=1`、`last_choose_tab_v2=1`（【与纯净阅读不同】新增 v2 字段）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/search/suggest/v
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/search/suggest/v`（search.rs:235）
- 位置：search.rs:217-242（`search_predict`）；【与纯净阅读不同】新增端点，2026-12-13 真实验证；冻结基线只有路由名无 handler
- 请求参数：`q` 必填（别名 `keyword`，但 `keyword` 上游回 code=100103）、reading724
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（`data.query_result[]` + `query_result_v2[]`）

### GET /reading/user/basic_info/get/v
- host/path: `HOST_FQNOVEL` + `/reading/user/basic_info/get/v`（author.rs:15）
- 位置：author.rs:35-53（`author_info`）
- 请求参数：reading724 + `user_id={author_id}`（author_id 必填）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/ugc/person/bookshelf/v
- host/path: `HOST_FQNOVEL` + `/reading/ugc/person/bookshelf/v`（author.rs:16）
- 位置：author.rs:55-84（`author_bookshelf`）
- 请求参数：reading724 + `user_id={author_id}`、`count` 默认 30、`offset` 默认 0、`tab_name=""`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/bookmall/cell/change/v1/
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/bookmall/cell/change/v1/`（author.rs:17 `RANK_PATH`）
- 位置：author.rs:86-164（`rank_data`）
- 请求参数：reading724 + `cell_id={rank_id}`（必填）、`offset` 默认 0、`genre_tab` 默认 2、`rank_sub_info_id` 默认 2、`algo_type` 默认 101，固定 `cell_gender=2`、`main_algo_type=101,100,108,207,109,102,200,208,188,111,205`、`genre_tab_name_list=小说,出版,短剧,漫剧,听书,短篇`、`genre_tab_list=2,3,4,5,6,7`、`web_page_key=common-rank-list-v1`、`main_algo_name=推荐榜,完本榜,新书榜,书友榜,追更榜,黑马榜,巅峰榜,书荒榜,礼物榜,阅读榜,作者榜`、`list_type=daily`、`limit=12`、`normal_session_cnt_in_day=65` 等（author.rs:103-155）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/bookapi/audio/toneinfo/
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/audio/toneinfo/`（author.rs:18）
- 位置：author.rs:166-189（`tones`）
- 请求参数：reading724 + `book_id`（必填）、`is_exempt=false`、`is_local_book=false`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

---

## 书籍详情 / 目录 / 分享

### GET /reading/bookapi/detail/v
- host: `HOST_FQNOVEL`
- URL 模板（book.rs:48-51）：`{HOST_FQNOVEL}/reading/bookapi/detail/v?book_id={book_id}` + `BOOK_DETAIL_LEGACY_QUERY_SUFFIX`（book.rs:40，6.5.1.32 包）
- 位置：book.rs:43-62（`book_detail_legacy`）
- 请求参数：`book_id`（必填，go_query_escape）+ 6.5.1.32 常量包
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET https://fanqienovel.com/api/reader/directory/detail
- host: `https://fanqienovel.com`（`BOOK_DIRECTORY_DETAIL_URL`，book.rs:69）
- URL 模板（book.rs:100-103）：`https://fanqienovel.com/api/reader/directory/detail?bookId={book_id}&msToken={ms_token}&a_bogus={a_bogus}`
- 位置：book.rs:80-118（`book`）
- 请求参数：`bookId`（必填）、`msToken`（`generate_ms_token(182)`，字符集 `MS_TOKEN_CHARS`，book.rs:78）、`a_bogus`（`sign::abogus::generate_a_bogus("bookId={book_id}", BOOK_USER_AGENT)`，book.rs:97）
- header：`book_headers()`（Chrome UA + `Accept: application/json`）；`NoSign`
- 响应解析：透传

### GET /reading/bookapi/directory/all_items/v
- host: `HOST_FQNOVEL`（api_type != novel）
- URL 模板（book.rs:170）：`{HOST_FQNOVEL}/reading/bookapi/directory/all_items/v?book_type=0&item_data_list_md5=&catalog_data_md5=&book_id={book_id}` + `DIRECTORY_READING_QUERY_SUFFIX`（book.rs:123，含空键 `&=&`）
- 位置：book.rs:133-180（`directory`）；【与纯净阅读不同】video.rs:3170-3184（`directory_reading`，pseries 用）同模板
- 请求参数：`book_id` + 6.5.1.32 包
- header：`user_agent_headers(UA_ANDROID_BROWSER)`；`DeviceSigned`
- 响应解析：透传

### GET /api/novel/book/directory/list/v1/
- host: `https://novel.snssdk.com`（`HOST_NOVEL_SNSSDK`）
- URL 模板（book.rs:153-155）：`{HOST_NOVEL_SNSSDK}/api/novel/book/directory/list/v1/?app_name=news_article&version_name=7.0.8&app_version=7.0.8&device_id={random_numeric_id(16)}{DIRECTORY_NOVEL_BOOK_ID_PREFIX}{book_id}{DIRECTORY_NOVEL_QUERY_SUFFIX}`；`DIRECTORY_NOVEL_BOOK_ID_PREFIX="&channel=tt_huawei2019_yz&version_code=708&device_platform=android&parent_enterfrom=&book_id="`（book.rs:125）、`DIRECTORY_NOVEL_QUERY_SUFFIX="&aid=13&device_type=25053RT47C&os_version=15&openudid={openudid}&manifest_version_code=708&update_version_code=70899"`（book.rs:127）
- 位置：book.rs:139-164（`directory`，`api_type=novel`）
- 请求参数：`book_id` + 新闻端常量；`device_id` 为 16 位随机数字（非设备池 id）
- header：`user_agent_headers("com.ss.android.article.news")`；`DeviceSigned`（为替换 `openudid`）
- 响应解析：透传

### GET /reading/ugc/postdata/detail/v
- host: `https://api3-normal-sinfonlinea.fqnovel.com`（`NOVEL_DETAIL_HOST`，book.rs:189）
- path: `/reading/ugc/postdata/detail/v`（book.rs:190）
- 位置：book.rs:208-259（`novel_detail`）
- 请求参数（book.rs:216-245 全量固定）：`post_id`（必填）、`relative_id=0`、`source_type=16`、`relative_type=5`、`ac=wifi`、`channel=43536133a`、`aid=1967`、`app_name=novelapp`、`version_code=70932`、`version_name=7.0.9.32`、`device_platform=android`、`os=android`、`ssmix=a`、`device_type=2112123AC`、`device_brand=Xiaomi`、`language=zh`、`os_api=33`、`os_version=13`、`manifest_version_code=70932`、`resolution=1080*2313`、`dpi=440`、`update_version_code=70932`、`host_abi=armeabi-v7a`、`dragon_device_type=phone`、`pv_player=70932`、`compliance_status=0`、`need_personal_recommend=1`、`player_so_load=1`、`is_android_pad_screen=0`、`rom_version=miui_V816_V816.0.10.0.TLDCNXM`
- header：`novel_detail_headers()`（10 头，book.rs:192-205）；模式 **Signed**
- 响应解析：透传

### GET /reading/reader/book/recommend_data_plan/v
- host/path: `HOST_FQNOVEL` + `/reading/reader/book/recommend_data_plan/v`（book.rs:263）
- 位置：book.rs:274-298（`related`）
- 请求参数：reading724 + `book_id`（必填）、`source=5`、`cdid={cdid}`（保持插入顺序以匹配签名字节）
- header：`user_agent_headers(UA_ANDROID_BROWSER)`；`DeviceSigned`
- 响应解析：透传

### POST /reading/ugc/item/mix_data/get/v
- host/path: `HOST_FQNOVEL` + `/reading/ugc/item/mix_data/get/v`（book.rs:301）
- 位置：book.rs:330-357（`forum_id`）
- 请求参数：query = `reading724_large_screen_params()`；body（book.rs:336-347，经 `go_escape_json_html`:307 做 Go 风格 `<>&` 转义）：`{"author_user_id":..,"book_id":..,"count":0,"include_other_item_data":false,"item_id":..,"should_not_impr":false,"source_type":38}`（三参数必填）
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### GET /api/novel/book/directory/detail/v/
- host: `https://novel.snssdk.com`
- path: `/api/novel/book/directory/detail/v/`（book.rs:361）
- 位置：book.rs:376-405（`item_info`）
- 请求参数：`item_ids`（逗号分隔纯数字，正则 `ITEM_IDS_RE`:363 校验）→ `aid=1319`、`item_ids`
- header：`item_info_headers()`（book.rs:364-371，iPhone Safari + Referer）；模式 **NoSign**
- 响应解析：透传

### GET /reading/user/share/info/v  与  /reading/bookapi/excerpt/list/v
- host: `HOST_FQNOVEL`
- URL 模板（book.rs:544-550）：`{HOST_FQNOVEL}/reading/user/share/info/v?tone_id=0&share_type=0&group_id={book_id}` + `BOOK_SHARE_INFO_URL_SUFFIX`（book.rs:411，6.5.1.32 包 + `gender=2&only_share_status=false&status=0`）；另一条 `/reading/bookapi/excerpt/list/v?limit=0&book_id={book_id}` + `BOOK_SHARE_EXCERPT_URL_SUFFIX`（book.rs:413，含 `&=&`）
- 位置：book.rs:531-561（`book_share`，`mode=share|excerpt|both` 默认 both）
- 请求参数：`book_id`（必填）、`mode`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### POST /reading/user/share/info/v  (playlet_share)
- host/path: `HOST_FQNOVEL` + `/reading/user/share/info/v`（`SHARE_INFO_PATH`，book.rs:522）
- 位置：book.rs:425-468（`playlet_share`）
- 请求参数：`tone_id=0`、`share_type=7`、`group_id`（必填）、`only_share_status=false`、`status=0` + 可选 `album_id`/`current_chapter_id`/`first_chapter_id`/`share_timestamp`/`entrance`/`video_type` + `share_info_device_params()`（book.rs:491-518，25 键设备包）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/user/share/short_url/
- host/path: `HOST_FQNOVEL` + `/reading/user/share/short_url/`（book.rs:523）
- 位置：book.rs:471-489（`share_short_url`，route `/api/v1/comments/short-url`，router.rs:569）
- 请求参数：`target`（必填）+ `share_info_device_params()`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

---

## 正文

### GET /reading/reader/full/v/
- host: `https://api5-normal-sinfonlinec.fqnovel.com`（【与纯净阅读不同】纯净版是 reading.snssdk.com / api5-b；此处 c 域）
- URL 模板（content.rs:21）：`https://api5-normal-sinfonlinec.fqnovel.com/reading/reader/full/v/?{CHAPTER_BAG}&item_id={item_id}`
- 位置：content.rs:12,21,29-90（`handle_single`）
- 请求参数：`item_id`（来自 `item_ids`）、`CHAPTER_BAG`（aid=8662/7.4.5.32 包，content.rs:17）
- header：`dragon_read_headers()`；`DeviceSigned`，`chapter_envelope=true`（触发 v5 正文信封签名）
- 响应解析：读 `data.content` → `crypto::decrypt_upstream(content, dev.secret_key)` → 明文写回 `data.content`；【与纯净阅读不同】空 body/解析失败/`code!=0`/正文为空时自动回退 `fallback_single`（有 book_id 走 full/mget，否则 `fetch_novel_reader_content` DH 正文，content.rs:108-146）
- 备注：`chapter_envelope=true` 是新增机制（client.rs:422 → `sign::v5::chapter_envelope_url`）

### GET /reading/reader/batch_full/v
- host: `https://api5-normal-sinfonlinec.fqnovel.com`
- URL 模板（content.rs:24）：`https://api5-normal-sinfonlinec.fqnovel.com/reading/reader/batch_full/v?{CHAPTER_BAG}&item_ids={item_ids}&key_register_ts=0&book_id={book_id}&req_type=1`
- 位置：content.rs:13-14,24,171-227（`handle_batch`，`item_ids` 含逗号或 `api_type=batch`）
- 请求参数：`item_ids`（逗号分隔）、`book_id`、`CHAPTER_BAG`
- header：`dragon_read_headers()`；`DeviceSigned`，`chapter_envelope=true`
- 响应解析：遍历 `data` 每章 `{content,crypt_status}`，`crypt_status!=2` 且 content 非空非 `Invalid` 时 `decrypt_upstream` 明文回写；【与纯净阅读不同】`code!=0`（batch_full 整面 110）或 content 为 `Invalid` 且带 book_id 时回退 `full/mget` 多章并映射回 batch 形状（content.rs:198-209、`fallback_batch`:263-289）

### GET /api/novel/book/reader/content/v1
- host: `https://novel.snssdk.com`（`HOST_NOVEL_SNSSDK`）
- URL 模板（dhcontent.rs:13-18）：`https://novel.snssdk.com/api/novel/book/reader/content/v1?aid=13&app_name=novelapp&channel=0&device_platform=android&device_type=25053RT47C&item_id={item_id}&os_version=10&support_image=1&version_code=66.9`
- 位置：dhcontent.rs:84-105（`fetch_novel_reader_content`，被 content.rs `api_type=novel` 与 toutiao.rs:11-19 route 调用）
- 请求参数：`item_id`（必填）
- header：`novel_reader_content_headers(y)`；模式 **Signed**
- 响应解析：读响应头 `y`、`c`；`c=1` 或空时用 `data.content` 当 c；`decrypt_dh_content_off_thread(y,c,state)` 解密 → 写回 `data.content` 并置 `data.content_decrypted=true`（dhcontent.rs:31-82）

### POST /novelfm/playerapi/full/mget/v1/
- host: `https://novelfm-hl.snssdk.com`（`FULL_MGET_URL`，full.rs:17）
- URL 模板：`https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/?aid=3040&app_name=novelapp&channel=0&device_id={device_id}&device_platform=android&device_type=UGFFI55&iid={install_id}&os_version=0&version_code=58932&version_name=5.8.9.32`
- 位置：full.rs:41-82（`get_chapters`，route `full`）；`parse_item_ids`:20 支持 JSON 数组或逗号串，上限 3000（full.rs:206-227）
- 请求参数（body JSON）：`{"book_id":..,"item_ids":[..],"key":<CM::client_handshake()>}`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：`data.item_infos` 每章用 `CM::decrypt(item.key, item.content)` 解密（full.rs:154-201，`decrypt_full_item_content`），经 `FullContentProcessor::process`（content_util.rs:62，br/p 转换行、去标签、去strip patterns）并追加 `ctx.cfg.zwsm`；解密失败删 `content` 字段让上层回退
- 备注：`upstream/cm.rs::CM` 素数 DH 握手（`CM_PRIME_HEX` :17）

---

## 评论 / 社区（全部 `dragon_read_json_headers()` + `DeviceSigned` POST，除 legacy / summary / ugc 回退）

### POST /novel/commentapi/comment/list/{group_id}/v1
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVEL`）
- path 模板：`{BOOK_REVIEWS_PATH}{group_id}/v1`，`BOOK_REVIEWS_PATH="/novel/commentapi/comment/list/"`（comments.rs:15），`group_id` 经 `go_path_escape`（comments.rs:81）。带尾斜杠变体 `/v1/` 用于 playlet_comments(:375)、playlet_hot_comments(:720)、playlet_danmaku(:765)、paragraph_reviews(:1067)
- 位置：comments.rs:283-336（`handle_book_reviews`）；其余复用 handler 见 :339、:692、:734、:1024
- 请求参数（query）：`reading724_params()`；body 由 `book_review_body`（:149）构造：`business_param{book_id, comment_sort_debug:false, end_offset_time:0, fold_type, item_count, item_version, max_item_count:0, need_danmaku_occlusion_face_data:false, para_index, playlet_item_duration:0, read_item_count:0, req_type:0, start_offset_time:0, need_count, insert_comment_ids?}` + `comment_source`/`comment_type`/`count`/`group_id`/`group_type`/`server_channel`/`sort`/`cursor?`。默认 `count=20`（clamp 1..50）、`sort=1`、`group_id` 缺省=book_id。短剧剧评版 `playlet_comment_body`（:206，`comment_source=1,comment_type=2,group_type=1,server_channel=34,count 默认10`）；弹幕版 `playlet_danmaku_body`（:250，`comment_source=601,comment_type=20,group_type=30,server_channel=1000,count=90`，group_id=vid、book_id=series_id、时间毫秒）；热评版 `playlet_hot_comment_body`（:465，`comment_source=4,comment_type=4,group_type=30,count=20`）；段评正文版 `paragraph_review_params`（:995，`group_type=15,comment_source=2,comment_type=1,server_channel=38,para_index=正文 <p idx> ID`）
- header：`dragon_read_json_headers()`；`DeviceSigned`，method `POST`
- 响应解析：透传；【与纯净阅读不同】`comment_list_failed`（:31，大写 `Code=110001` 错误信封）时 `legacy_book_comments`（:44，`api3-normal-sinfonlineb` 旧 host + `/reading/ugc/novel_comment/book/v/`）、段评正文再回退 `idea/comment_list`（:1096）

### POST /novel/commentapi/comment/add/v1/
- host/path: `HOST_FQNOVEL` + `/novel/commentapi/comment/add/v1/`（comments.rs:22）
- 位置：comments.rs:609-689（`handle_playlet_comment_add`，剧评/弹幕共用）
- 请求参数：query = `reading724_params()` 且 `aid=1967`（:674-675）；body = `playlet_comment_add_body`（:424）：`business_param{book_id, score, offset?(ms), shark_param{type}?}` + `comment_type`/`commit_source`/`data_type`/`group_id`/`group_type`/`text`/`vid?`。剧评：`group_id=seriesId, group_type=1, commit_source=12, data_type 默认2`；弹幕：`group_id=vid, group_type=30, data_type=20, commit_source=1500, shark_type="short_play"`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### POST /novel/commentapi/reply/add/v1/
- host/path: `HOST_FQNOVEL` + `/novel/commentapi/reply/add/v1/`（comments.rs:23）
- 位置：comments.rs:548-606（`handle_playlet_comment_reply`）
- 请求参数：query `reading724_params()`；body：`business_param{book_id=series_id}`、`commit_source=13`、`data_type=2`、`group_id=series_id`、`group_type=1`、`reply_to_comment_id`（必填）、`text`（必填）、可选 `reply_to_replyid`/`reply_to_userid`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### POST /novel/commentapi/idea/list/{item_id}/v1/
- host/path: `HOST_FQNOVEL` + `/novel/commentapi/idea/list/`（comments.rs:19）
- 位置：comments.rs:775-800（`handle_idea_list`）
- 请求参数：query `reading724_params()`；body `idea_list_body`（:272）：`comment_source`（默认 3）、`compliance_status=0`、`item_id`、`item_version`、`server_channel=7`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传（按段号索引的计数 map，无正文）

### POST /novel/commentapi/reply/list/{comment_id}/v1/
- host/path: `HOST_FQNOVEL` + `/novel/commentapi/reply/list/`（comments.rs:20）
- 位置：comments.rs:820-878（`handle_playlet_comment_replies`，剧评回复）、comments.rs:881-956（`handle_comment_replies`，书评/段评回复）
- 请求参数：query `reading724_params()`（playlet）/ `reading724_large_screen_params()`（comment_replies，:946）；body 含 `business_param{book_id,need_count,real_level?,ref_reply_id?,insert_reply_ids?,item_id?,item_version?,para_index?}`、`comment_id`、`comment_source`（playlet 501/1002；book 默认 501）、`comment_type`（默认 2；playlet 2）、`count`（book clamp 1..50，playlet 默认 5）、`group_id`、`group_type`、`server_channel?`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传；注释记录实测四元组 `(comment_source,comment_type,group_type,server_channel)` 切分数据空间（:891-910）

### POST /reading/ugc/novel_comment/digg/v
- host/path: `HOST_FQNOVEL` + `/reading/ugc/novel_comment/digg/v`（comments.rs:25）
- 位置：comments.rs:508-545（`handle_playlet_comment_digg`）
- 请求参数：query `reading724_params()`；body：`comment_id`（必填）、`digg_type`（`liked!=false ? 1 : 3`）、`target_type` 默认 1、可选 `book_id`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传

### GET /reading/ugc/novel_comment/book/v/
- host: `https://api3-normal-sinfonlineb.fqnovel.com`（`BOOK_COMMENTS_LEGACY_HOST`，comments.rs:27）
- path: `/reading/ugc/novel_comment/book/v/`（comments.rs:28）
- 位置：comments.rs:44-79（`legacy_book_comments`）、:803-818（`handle_book_comments_legacy`）
- 请求参数：`book_id`（必填）、`count` 默认 10、`offset` 默认 0 + reading724
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/reader/item_summary/mget/v
- host/path: `HOST_FQNOVEL` + `/reading/reader/item_summary/mget/v`（comments.rs:21 `CHAPTER_SUMMARY_PATH`）
- 位置：comments.rs:958-988（`handle_chapter_summary`）
- 请求参数：reading724 + `item_ids`、`book_id`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/ugc/idea/comment_list/v/  (paragraph_reviews 回退)
- host/path: `HOST_FQNOVEL` + `/reading/ugc/idea/comment_list/v/`（comments.rs:18）
- 位置：comments.rs:1092-1105（段评正文 comment/list 失败时回退）
- 请求参数：reading724 + `book_id`、`item_id`、`para_index`、`item_version`、`count`、`offset`、`sort`
- header：`dragon_read_headers()`；`DeviceSigned` GET
- 响应解析：透传

---

## 音频 / 听书

### GET /reading/bookapi/audio/detail/
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/audio/detail/`（audio.rs:28）
- 位置：audio.rs:30-53（`audio_book_detail`）
- 请求参数：reading724 + `version=v3`、`book_id`（必填）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

### GET /reading/reader/audio/playinfo/
- host/path: `HOST_FQNOVEL` + `/reading/reader/audio/playinfo/`（audio.rs:55）
- 位置：audio.rs:57-88（`audio_chapter_info`）
- 请求参数：reading724 + `book_id`、`item_ids=chapter_id`（均必填）、`tone_id` 默认 0、`req_type=0`、`is_local_book=false`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：audio.rs:131-157（`patch_playinfo_keys`）遍历 `data[].video_model`（JSON 字符串）内 `video_list[].encrypt_info`，对 encrypt=true 的流用 `video::derive_spade_content_key(spade_a)` 补 `key_hex`（patch_model_stream_keys:92-129）

### POST /novelfm/playerapi/video_model/mget/v1
- host: `https://api5-sinfonlineb.novelfm.com`（`AUDIO_PLAY_HOST`，audio.rs:194）
- path: `/novelfm/playerapi/video_model/mget/v1`（audio.rs:195）
- 位置：audio.rs:200-299（`handle_play`）
- 请求参数：query 固定 14 项（audio.rs:211-226：`os=android,aid=3040,ssmix=a,manifest_version_code=632,dpi=440,device_brand=Redmi,language=zh,os_api=35,comment_tag_c=5,vip_state=0,host_abi=arm64-v8a,category_style=1,need_personal_recommend=1,rom_version=miui_V816_OS3.0.1.0.VMRCNXM`）；body JSON：`{"audio_type":0,"bgm_used":0,"book_id":..,"device_score":0,"item_ids":[..],"multi_shift":false,"source":"default","tone_id":int_default(...,0),"user_select_start_para":0,"user_select_start_para_off":0}`
- header：`dragon_read_json_headers()`；模式 **Signed**（不走设备池）；重试到 `AUDIO_PLAY_ATTEMPTS=4`（audio.rs:198）
- 响应解析：audio.rs:160-176（`patch_encrypted_audio_keys`），`data.video_model_datas[].video_model`）补 `key_hex`；桥接封套恒为 `{"code":0,"message":"success","video_info":<上游>}`；body 级 401/403/429 视为设备拒绝（audio.rs:302）

### GET /api/novel/audio/speech/text/v1/
- host: `https://api-sinfonlinea.fanqiesdk.com`
- path: `/api/novel/audio/speech/text/v1/`
- 位置：audio_text.rs:27-90（`handle_timeline`）；wkcontent.rs:10-11,28-48（`fetch_wkcontent`，raw_url 拼接）
- 请求参数：`item_id`（缺省取 `item_ids`）、`genre` 默认 4、`tone_id` 默认 99；固定浏览器端 33 项 aid=6589 参数（audio_text.rs:53-85：`device_platform=android,os=android,ssmix=a,aid=6589,app_name=gold_browser,version_code=150800,version_name=15.8.0,manifest_version_code=15800,update_version_code=158004,...client_vid=13599182,15697199,13812938,rom_version=28,iid={install_id},device_id={device_id}`）。【与纯净阅读不同】wkcontent 版 `update_version_code=15800`（wkcontent.rs:11）且 `genre` 默认 4、`tone_id` 默认 99
- header：audio_text 用 `dragon_read_headers()`；wkcontent 用 `wkcontent_headers()`；均 `DeviceSigned`
- 响应解析：透传

### GET /reading/reader/audio/timepoint/
- host/path: `HOST_FQNOVEL` + `/reading/reader/audio/timepoint/`（audio_text.rs:110）
- 位置：audio_text.rs:113-143（`handle_timepoint`）
- 请求参数：reading724 + `book_id`、`item_id`（缺省 chapter_id）、`tone_id` 默认 0、`req_type` 默认 **3**（【与纯净阅读不同】纯净版默认未知；注释说明实测 3=para_match_audio 才有可用偏移，:98-108）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（`start_para`/`start_para_off`/`end_para`/`end_para_off` + `start_time`/`end_time` 毫秒）

---

## 视频 / 短剧（【与纯净阅读不同】整个播放链重写为 4 道门 + 多 host 健康表）

### POST /novel/player/multi_video_model/player/v1  (V5 签名门)
- host: `https://api5-normal-sinfonlinea.fqnovel.com`（`V5_PLAYER_URL`，video.rs:45-46；`V5_PLAYER_HOST`，playback_routes.rs:36）
- path: `/novel/player/multi_video_model/player/v1`
- 位置：video.rs:690（`Door::V5Player` → `playback_post(ctx, V5_PLAYER_URL, &bodies.v5, ...)`）；body `v5_playback_body`（video.rs:373-399）
- 请求参数：body JSON 经 gzip：`biz_param{detail_page_version:0,device_level:1,disable_digg_stat:false,disable_video_relate_book:false,need_all_video_definition:true,need_mp4_align:false,use_os_player:false,use_server_dns:false,video_platform:1024}`、`mixed_video_id_map{"1004":[video_id]}`、`dr_scene:"player"`
- header：`sign::v5::sign_playback_v5`（v5.rs:810）生成的完整 x-argus/x-ladon/gorgon 等（匿名门另有 `sign_anonymous_playback_v5`:925）；`DeviceSigned` 语义
- 响应解析：`fetch_resolved_playback_model`（:893）→ `extract_video_url`/variants；解析 video_list 取 main_url/backup_url + `encrypt_info{encrypt,kid,spade_a,encryption_method:cenc-aes-ctr}`，`decrypt_spade_url`/`derive_spade_content_key` 派生 `key_hex`
- 备注：匿名门 `AnonymousV5` 同 host 同 path（`ANONYMOUS_PLAYER_URL`，video.rs:48-49），body 多 `video_id`/`content_type=1`（video.rs:401-429），匿名身份绝不成为 pool pin

### POST /novel/player/multi_video_model/v1/  (VideoModel 门)
- host: `api5-normal-sinfonlinec.fqnovel.com` 优先、`api5-normal-sinfonlinea.fqnovel.com`（`VIDEO_MODEL_HOSTS`，playback_routes.rs:38-41）
- path: `/novel/player/multi_video_model/v1/`（`VIDEO_MODEL_PLAYER_PATH`，video.rs:53）
- 位置：video.rs:691-692；body `video_model_body`（video.rs:431-460）
- 请求参数：body JSON 经 gzip：`biz_param{detail_page_version:0,device_level:3,disable_digg_stat:false,need_all_video_definition:true,need_mp4_align:false,use_os_player:false,use_server_dns:false,video_platform:1024}`、`mixed_video_id_map{"1004":[video_id]}`（【与纯净阅读不同】旧单集形状 `video_id/content_type:1004` 已弃用，注释 :432-436）
- header：v5 播放签名；`DeviceSigned`
- 响应解析：与 V5 门同一套解析

### GET /reading/bookapi/video_tab/multi_video_model/v1/  (video_tab 门)
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`VIDEO_TAB_HOSTS`，playback_routes.rs:44）
- path: `/reading/bookapi/video_tab/multi_video_model/v1/`（video.rs:51）
- 位置：video.rs:695-721；query `video_tab_query`（video.rs:540-551）
- 请求参数（query）：`video_id`、`video_id_type=0`、`device_level=1`、`need_all_video_definition=1`、`need_mp4_align=0`、`use_os_player=0`、`video_platform=1024`、`source=0`、`from_video_id=""`
- header：普通签名 `sign_playback_v5_get`（v5.rs:853）；`DeviceSigned`
- 响应解析：`video_tab_player_shape`（video.rs:561-596）校验 code/data 后重包 `{"data":...}` 交解析器

### （统一入口）GET /api/v1/videos/{id} 与 ?mode=stream
- 位置：video.rs:204-348（`handle_video`，route `/api/v1/videos/:id`，router.rs:418）
- 请求参数：`video_id`（缺省 `item_ids`）、`mode=stream`（只返回 URL+key，不下载）、`transcode=1`（允许 bytevc2）、`_playback_purpose`；门禁顺序见 `playback_routes::routes`（playback_routes.rs:96，anon→v5→model-c→model-a→tab-b），空 body 停门 30s（`EMPTY_COOLDOWN`，:17）
- header/响应解析：`stream` 返回 `{video_url,key_hex,video_id,source_trace_id,codec,vertical,variants[]}`；非 stream 则 `download_and_save`（:3300）缓存到 `/src/{id}.mp4|.m4s|.ts`，CENC 密文落盘 + `.key` sidecar，Range 时 `apply_cenc_index` 内存解密；`MAX_VIDEO_CACHE_BYTES=512MiB`（:3438）
- 备注：预算常量 video.rs:37-42（fetch 12s/work 18s/variant 4s）；`MAX_PLAYBACK_ATTEMPTS=8`(:57)

### POST /novel/player/video_detail/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`video_detail_url()`，base.rs:198-205）
- URL 模板：`{HOST_FQNOVEL}/novel/player/video_detail/v1/?iid={install_id}&device_id={device_id}&ac=wifi&channel=update_64&aid=8662&app_name=novelread&version_code=71332&version_name=7.1.3.32&...&pv_player=71332&compliance_status=0&need_personal_recommend=1&player_so_load=1&is_android_pad_screen=0`
- 位置：base.rs:198-205；video.rs:2926-2949（`handle_video_detail`）
- 请求参数：body `video_detail_body`（video.rs:2993）：`{"series_id":..,"biz_param":{device_level:3,need_all_video_definition:true,need_mp4_align:false,source:5,use_os_player:false,video_id_type:1,video_platform?}}`；series_id 来自 `series_id`/`video_id`/`item_ids`
- header：`video_detail_headers()`；`DeviceSigned` POST
- 响应解析：透传（含 main_url 等）

### POST /novel/player/multi_video_detail/v1/  (series_batch)
- host/path: 同 video_detail，path 由 `multi_video_detail_url()`（base.rs:207-211）替换得来
- 位置：video.rs:3025-3047（`handle_series_batch`，route `/api/v1/series/batch`，router.rs:431）
- 请求参数：`series_ids`（逗号分隔数字，去重启发，上限 5：`SERIES_BATCH_MAX`:3023）；body `series_batch_body`（video.rs:3078）：`{"series_id":"id1,id2"（注意字段名单数、逗号串）, "biz_param":{同上}}`
- header：`video_detail_headers()`；`DeviceSigned` POST
- 响应解析：透传

### GET /reading/bookapi/directory/all_items/v  (pseries)
- host/path: `HOST_FQNOVEL` + `/reading/bookapi/directory/all_items/v`（`DIRECTORY_READING_URL`，video.rs:112-114）
- 位置：video.rs:3159-3187（`handle_pseries` → `directory_reading`，route `/api/v1/manga/videos/{id}`，router.rs:375）
- 请求参数：`pseries_id` 作为 book_id + 6.5.1.32 包（video.rs:114）
- header：`user_agent_headers(UA_ANDROID_BROWSER)`；`DeviceSigned`
- 响应解析：透传

### GET /reading/reader/video/timepoint/
- host/path: `HOST_FQNOVEL` + `/reading/reader/video/timepoint/`（reader_video.rs:27）
- 位置：reader_video.rs:14-34（`video_match`，route `book/{id}/video-match`，router.rs:209）
- 请求参数：reading724 + `book_id`（必填）、`req_type=2`（`MatchMotionComic (2)`）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

---

## 漫画

### （复用）GET /reading/reader/full/v/ 与 /reading/reader/batch_full/v
- host: `https://reading.snssdk.com`（full，manga.rs:33）/ `https://api5-normal-sinfonlineb.fqnovel.com`（batch，manga.rs:34）——【与纯净阅读不同】纯净版 full 用 reading.snssdk.com，此处一致；content.rs 正文改用 c 域
- URL 模板（manga.rs:38-46）：full `.../reading/reader/full/v/?aid=1967&app_name=novelapp&channel=0&device_platform=android&device_id={device_id}&device_type=Honor10&item_id={item_id}&os_version=0&version_code=66.9`；batch `.../reading/reader/batch_full/v?...&book_id=0&item_ids={item_id}&novel_text_type=1&req_type=1`
- 位置：manga.rs:80-103（`get_content`）、:146-161（`fetch_manga_book_id`）、:105-144（full 兜底）；route `manga`（manga.rs:3026）
- 请求参数：`item_ids`（必填）、`api_type` 默认 full、`book_id` 可选、`show_html=1`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：`data.content` 经 `crypto::decrypt_upstream(content, dev.secret_key)`（manga.rs:94）→ 查找 `picInfos`+`encrypt_key` → `parse_and_download`（:317）：`encrypt_key` 32 字节 hex，`download::download_pictures`（download.rs:43，并发 4）→ `download_image`（manga.rs:402，NoSign + Windows UA）→ `decrypt_manga_image`（manga.rs:416，AES-256-GCM）→ 落盘 `/src/img_{sha256}.{ext}` → 返回 URLs/HTML
- 备注：原图相对 uri 经 `manga_origin_image_url` 补 `https://p3-novel.byteimg.com/origin/{uri}`（manga.rs:272-284）；【与纯净阅读不同】full 兜底走 `full::get_chapters` 拿本章 `materials`（HTML 转义），而非书籍级 book_detail；缓存淘汰复用视频 `schedule_prune_src_cache`（manga.rs:369）

---

## 设备注册链（`device/register.rs`，不走 `Upstream`，直接用 `HttpTransport`）

### POST https://log.snssdk.com/service/2/device_register/
- host: `https://log.snssdk.com`；path: `/service/2/device_register/`（register.rs:376）
- 位置：register.rs:322-402（`device_register`）
- 请求参数（query）：`DevInfo::url_params(&[])`（register.rs:180-218，32 项，见「设备参数常量」），`sorted_query` 排序
- 请求体：`gzip(json)` 再 `tt_encrypt`：`{"magic_tag":"ss_app_log","header":{display_name:"番茄小说",update_version_code,manifest_version_code,aid:1967,channel,package:"com.dragon.read",app_version:"6.5.1.32",version_code:"65132",sdk_version:"v04.04.05-ov-android",sdk_target_version:29,os:"Android",device_model:"MI 12",device_brand:"Xiaomi",device_manufacturer:"Google",device_category:"phone",cpu_abi:"arm64-v8a",release_build:<uuid>,density_dpi,display_density:"mdpi",resolution:<x 代 *>,language:"zh",mac:<rand_mac>,timezone:8,access:"wifi",not_request_sender:0,carrier:"CHINA MOBILE",mcc_mnc:"46007",rom:"EMUI-<13随机>",rom_version,sig_hash:<md5(uuid)>,openudid,clientudid,sim_serial_number:[],region:"CN",tz_name:"Asia/Shanghai",tz_offset:28800,sim_region:"cn"},"_gen_time":<ms>}`（register.rs:326-365）
- header：`content-type: application/octet-stream;tt-data=a`、`accept-encoding: gzip`、`user-agent:<di.user_agent>`、`host: log.snssdk.com`、`connection: Keep-Alive`（register.rs:381-389）
- 响应解析：`device_id_str`/`device_id`、`install_id_str`/`install_id`（`pick_str`:622）

### GET https://ichannel.snssdk.com/service/2/app_alert_check/
- host: `https://ichannel.snssdk.com`；path: `/service/2/app_alert_check/`（register.rs:427）
- 位置：register.rs:416-453（`app_alert_check`）
- 请求参数：`DevInfo::url_params` + `device_id` + `iid`
- header：`content-type: application/octet-stream;tt-data=a`、`accept-encoding: gzip`、`log-encode-type: gzip`、`x-tt-request-tag: t=0;n=1`、`x-ss-req-ticket:<ms>`、`sdk-version:2`、`passport-sdk-version:<version_code>`、`x-vc-bdturing-sdk-version:3.7.4.cn`、`user-agent`、`host: ichannel.snssdk.com`、`connection: Keep-Alive` + `Manager::generate_headers(query,None)`（签名头覆盖，:441-444）
- 响应解析：忽略

### POST https://api5-normal-sinfonlinea.fqnovel.com/reading/user/privilege/add/v/
- host: `https://api5-normal-sinfonlinea.fqnovel.com`；path: `/reading/user/privilege/add/v/`（register.rs:492）
- 位置：register.rs:470-514（`activate_premium`）
- 请求参数（query，排序）：`aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android, device_type, iid, os_version=0, version_code=61532, version_name=6.1.5.32, manifest_version_code=61532, update_version_code=61532`
- 请求体 JSON：`{"add_count_daily":0,"amount":2592000,"privilege_id":7210376203117531962,"from":8,"unique_key":"<ms>"}`（register.rs:496-502）
- header：无（`&[]`），不签名
- 响应解析：忽略（失败静默）

### POST https://reading.snssdk.com/reading/crypt/registerkey
- host: `https://reading.snssdk.com`；path: `/reading/crypt/registerkey`（register.rs:536）
- 位置：register.rs:519-614（`register_key`）
- 请求参数（query，排序）：`aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android, iid, os_version=0, version_code=6.1.5.32, version_name=6.1.5.32`（注意 version_code 写成版本名字符串）
- 请求体：`gzip(json({"content": encrypt_register_key_request(device_id, None)}))`
- header：`User-Agent: com.dragon.read`、`Content-Encoding: gzip` + `Manager::generate_headers(query, Some(compressed))` 签名头；POST
- 响应解析：`data.key`（base64）→ `decrypt_register_key` → `hex::encode_upper` 作设备 `secret_key`（register.rs:589-596）；重试 3 次每次 sleep 1s

---

## 书旗（`endpoints/shuqi/*` + `upstream/shuqi/*`，全部 `UpstreamMode::NoSign`）

### POST /sqan/render/render/search/native_v3
- host: `https://ocean.shuqireader.com`（`proto::HOST`，shuqi/url.rs:4）；path `proto::path::SEARCH`（url.rs:9）
- 位置：shuqi/search.rs:98-141（`shuqi_search`）；`post_enc`:77-95
- 请求参数：body 为 `data=<uri_encode(xor_base64(json))>`（`proto::app_body`，request.rs:36）；biz 项 `page=searchResultV3`（模块名常量，非页码）、`query=<key>`、`timestamp=<ms>`；公共 35 键 + 设备 5 键 + `user_id`/`userId`/`platform=an`/`enc=enc18(uid,ts)`/`timestamp`/`isTeenMode=0`/`sqSv`/`sign(row,SKEY)`/`key=sq_app_gateway`（request.rs:59-89）
- header：书旗固定 9 头（见「通用」）
- 响应解析：`data` 下 JSON → `walk` 递归取书 → 按 `name|author` 去重 → `{"source":"shuqi","data":[...]}`（search.rs:118-140）；无书是合法空结果
- 备注：搜索不支持分页

### POST /sqan/sqapi/bff/api/v1/reader/titlepage
- host: `https://ocean.shuqireader.com`；path `proto::path::TITLEPAGE`（url.rs:11）
- 位置：shuqi/book.rs:57-101（`handle_book`）；shuqi/toc.rs:139（取总章数 `data.bookInfo.chapterTotalNum`）
- 请求参数：biz `bookId=<bid>`；`uid` 缺省 `APP_USER_ID=8158804976`
- header：书旗固定 9 头
- 响应解析：`data.bookInfo` → 归一化为 `{bookId,name,author,intro,kind,coverUrl,wordCount,lastChapter,status,chapterTotalNum,bookUrl:/sqbook/{bid},tocUrl:/sqtoc/{bid}}`（book.rs:74-100）

### POST /sqan/sqapi/bff/api/v1/reader/chapterinfo
- host: `https://ocean.shuqireader.com`；path `proto::path::CHAPTERINFO`（url.rs:12）
- 位置：shuqi/content.rs:102-112（`chapterinfo_payload`）；shuqi/toc.rs:121-130（基准章 id `chapterId`+真章名）
- 请求参数：biz `bookId`、`chapterId`（toc 只传 `bookId`），`uid=Some("8000000")`（`proto::CI_UID`）
- header：书旗固定 9 头
- 响应解析：`data.chapter.chapterId`（基准章 id）、`data.chapter.name`、`data.chapter.content`（base64，ALG-5 解码 `shuqi/content.rs` 内 `decode_content`）

### GET https://www.shuqi.com/chapter?bid={book_id}
- host: `https://www.shuqi.com`；模板 `toc_h5_url`（url.rs:16-18）
- 位置：shuqi/toc.rs:53-113（`toc_from_h5`，主路）；`get_text`（shuqi/common.rs:87）
- 请求参数：`bid`
- header：`browser_headers()` = `User-Agent: okhttp/3.12.13`（shuqi/url.rs:7）
- 响应解析：HTML 解析整本目录 + 真章名（`{"path":"h5","total":..,"chapters":[...]}`）；失败回 `toc_by_index`（按基准 id 自增造章名，shuqi/toc.rs:115-191）

### GET {scheme}://{c1|c2}.shuqireader.com/httpserver/filecache/get_book_content_{book_id}_{chapter_id}_{flag}_0_0.html
- host: `c1.shuqireader.com` / `c2.shuqireader.com`（`CDN_HOSTS`，shuqi/content.rs:17）；flag `3111111111`/`2111111111`（:18）
- 模板：`content_cdn_url`（shuqi/url.rs:21-35）
- 位置：shuqi/content.rs:69-88（`cdn_round`，2 host × 2 flag 并发 4s 限时，`first_ok`:40）
- 请求参数：路径内 `book_id`、`chapter_id`、`flag`
- header：`browser_headers()`（`okhttp/3.12.13`）
- 响应解析：正文 HTML 文本经 `proto::parse_cdn_payload`（shuqi/content.rs:50-70，`decode_content`:25 ALG-5）解码；全失败回 `chapterinfo` 加密口；总预算 `CONTENT_BUDGET=15s`（shuqi/content.rs:29）

---

## 账号历史 / 书架（本地路由内部再请求上游；`HttpTransport::account_transport()` 不跟随重定向，带用户 Cookie，无设备池）

### GET /reading/bookapi/read_history/list/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`；path `/reading/bookapi/read_history/list/v1/`（account_history.rs:69）
- 位置：account_history.rs:30-143（本地路由 `POST /api/v1/account/fanqie/history`，dispatch.rs:151）
- 请求参数：`aid=1967&app_name=novelapp&device_platform=android&version_code=73932&version_name=7.3.9.32&device_id&iid&book_type=0&limit=0&offset&last_min_read_timestamp_ms=0&full_field=false&is_first_load={true|false}&query_soft_deleted=false`（account_history.rs:77-95）
- header：`Manager::new().generate_headers(query,None)` 签名头 + `Cookie: <用户cookie>` + `User-Agent: DEFAULT_USER_AGENT`（account_history.rs:104-107）
- 响应解析：`code==0` 且 `/data/data_list` 是数组才透传，附加 `_fqapp_device_id`；8MB 上限；仅 POST、禁 query、body 上限 16KB
- 备注：本地入参 `HistoryRequest{cookie,offset,last_min_read_timestamp_ms,is_first_load,device_id}`；cookie 须含 `sessionid`/`sessionid_ss`/`sid_tt`

### GET/POST /reading/bookapi/read_history/list/v1/ 等 9 个资源
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`ORIGIN`，account_library.rs:13）
- 位置：account_library.rs:84-284（本地路由 `POST /api/v1/account/fanqie/library`，dispatch.rs:152）
- 资源 → method + path（account_library.rs:139-147）：
  - `history` GET `/reading/bookapi/read_history/list/v1/`（附加 `book_type,limit=0,offset,last_min_read_timestamp_ms=0,full_field=true,is_first_load=true,query_soft_deleted=false`）
  - `shelf_list` GET `/reading/bookapi/bookshelf/list/v1/`（附加 `server_time=0`）
  - `shelf_info` GET `/reading/bookapi/bookshelf/info/v1/`
  - `progress_list` GET `/reading/bookapi/read_progress/list/v1/`（附加 `limit=0`）
  - `progress_batch` POST `/reading/bookapi/read_progress/get/v1/`（body `{"book_ids":{<book_type>:[ids]}}`）
  - `folder_list` POST `/reading/distribution/bookshelf_folder/list/v1/`（body `{"offset":..,"count":50,"preview_items_limit":50,"target_id":"","has_detail":true}`）
  - `folder_detail` POST `/reading/distribution/bookshelf_folder/detail/v1/`（body `{"folder_id":..,"offset":..,"limit":50,"target_id":"","has_detail":true}`）
  - `topping` GET `/reading/bookapi/bookshelf/topping/get/v1/`（附加 `min_data_version=0`）
  - `tabs` GET `/reading/bookapi/bookshelf/tab/v1/`（附加 `session_data=""`）
- 请求参数：公共 `aid=1967&app_name=novelapp&device_platform=android&version_code=73932&version_name=7.3.9.32&device_id&iid`（account_library.rs:149-157）
- header：签名头 `Manager::new().generate_headers(query, body)` + `Cookie` + `DEFAULT_USER_AGENT` +（POST 时）`Content-Type: application/json; charset=utf-8`（account_library.rs:222-231）
- 响应解析：连同错误 JSON 原样放入 `{"code":0,"resource":..,"device_id":..,"upstream_status":..,"payload":<原JSON>}`；8MB 上限

### 账号写（8 条本地路由，`account_write.rs`，默认关闭须 `--account-write`）
位置：`account_write.rs:23-56` `Action::from_path`；`build_call`:144-611；`handle`:621。WEB_ORIGIN=`https://fanqienovel.com`(:15)、APP_ORIGIN=`https://api5-normal-sinfonlineb.fqnovel.com`(:16)、BROWSER_UA=`Mozilla/5.0 (Windows NT 10.0; Win64; x64) ... Chrome/124.0.0.0 Safari/537.36`(:17)。Cookie 须含 `passport_csrf_token`，CSRF 头 `x-tt-passport-csrf-token`（实测唯一有效，`web_headers`:118-134）。逐条上游：
- `POST /api/v1/account/fanqie/shelf/add` → `POST https://fanqienovel.com/reading/bookapi/bookshelf/add/v:version/?aid=1967&iid=0&version_code=57700&update_version_code=57700`，body `{"identify_data":[{"book_id":..,"book_type":0,"asterisked":false,"modify_time":<ms>}],"add_book_source":0}`（account_write.rs:174-186）
- `POST /api/v1/account/fanqie/shelf/delete` → `POST https://fanqienovel.com/reading/bookapi/bookshelf/delete/v:version/?aid=1967&iid=0&version_code=57700&update_version_code=57700`，body `{"identify_data":[{"book_id":..,"book_type":0,"remove_type":1,"modify_time":<ms>}]}`（:178-195）
- `POST /api/v1/account/fanqie/shelf/update` → `POST https://fanqienovel.com/reading/bookapi/bookshelf/update/v:version/?aid=1967&iid=0&version_code=57700`，body `{"book_data":[{"book_id":..,"book_type":0,"modify_time":<ms>,"group_id"?:..,"group_name":..}]}`（group_name 必填，:197-230）
- `POST /api/v1/account/fanqie/progress/update` → `POST https://fanqienovel.com/api/reader/book/update_progress?book_id={id}&item_id={item}&read_progress={rp}&index={index}&read_timestamp={秒}&genre_type={gt}`（:232-259）
- `POST /api/v1/account/fanqie/comments/add` → `POST https://api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/comment/add/v1/?{query}`，query=`iid/device_id/ac=wifi/channel=43536163a/aid=1967/version_code=70132/version_name=7.0.1.32/.../compliance_status=0`，body `business_param` 段评形状含 `pos_v1{start_para_index,end_para_index,start_word_pos,end_word_pos,...}`（:261-353）
- `POST /api/v1/account/fanqie/recommend` → `GET APP_ORIGIN/reading/bookapi/bookmall/tab/v?{reading724+homepage fields+Cookie}`（:355-459）
- `POST /api/v1/account/fanqie/recommend/channels` → `GET APP_ORIGIN/reading/bookapi/bookmall/tab/v?{...bottom_tab_type=7,client_req_type=3...}`（:461-494）
- `POST /api/v1/account/fanqie/recommend/series-feed` → `GET APP_ORIGIN/reading/bookapi/bookmall/cell/change/v?{...cell_id...}`（:496-572）
- 响应解析：透传上游 JSON，附 `cache-control: no-store`（`response`:80）

---

## 统计与覆盖

- 本文档共写 **64 个**以 `### METHOD /path` 标记的端点点节（全篇 69 个 `###` 减去「通用」下 5 个编号小节；含 1 个漫画复用小节、1 个书旗 CDN 模板、2 个账号路由小节各含多资源、1 个账号写小节含 8 条本地路由、1 个视频统一入口小节）；对应不同上游 `host+path` 约 **80+ 个**。
- 覆盖文件（均已读取）：`crates/fqapi-core/src/endpoints/{mod,router,base,util,session,home,search,author,book,content,content_util,dhcontent,toutiao,wkcontent,comments,audio,audio_text,reader_video,full,video,manga,account_history,account_library,account_write}.rs`、`endpoints/shuqi/{mod,common,search,book,toc,content}.rs`、`endpoints/manga/download.rs`、`sign/{mod,argus,ladon,simon,sm3,abogus,gorgon,v5,v5_tables,protobuf}.rs`、`device/{mod,register,crypto,pool_crypto}.rs`、`upstream/{client,http,cm,dh,playback_routes,playback_trace,playback_identity,budget}.rs`、`upstream/shuqi/{url,params,request,crypto,content}.rs`、`crypto.rs`、`dispatch.rs`、`config.rs`、`README.md`。
- 【与纯净阅读不同】核心差异汇总：①正文主路径改 c 域 + `CHAPTER_BAG`(aid=8662/7.4.5.32) + `chapter_envelope` v5 签名，空/110 自动回退 full/mget 与 DH 正文；②短剧播放从单一 `multi_video_model` 改为 4 道门（匿名 V5 / V5 / VideoModel(c,a) / video_tab(b)）+ 健康表 + 多 host 轮换 + CENC 密文缓存/Range 解密；③新增 `series_batch`（multi_video_detail 批量详情）、`ugc_stories`、`search_predict`（suggest）、`channel_tabs`、`full` 独立路由、账号写 8 条路由、Cookie 个性化推荐；④`audio_timepoint` 默认 `req_type=3`；⑤新增 `sign/v5.rs` 短剧签名器；⑥漫画 full 兜底走章节级 full/mget 而非书籍级 book_detail；⑦路由改为 REST `/api/v1/...`（router.rs），不再用 `?api=<name>`。
- 未发现字体（font family）映射/替换逻辑；`font_scale=100` 仅是请求参数，`zwsm`（config.rs:248）是追加到 full 正文末尾的自定义字符串（full.rs:96,181），与字体无关。
- 未修改仓库任何文件；未执行任何网络请求。
