# 附录：数据源算法、算法登记表与未实测端点

> 数据源（2026-12-21 重做）：`GodBook/fanqie-pure-reader` v2.4.2（commit `d9ed7d01`）、
> `Maicy0609/fanqie-api-collection`（`692fea5`）、`linzj/fanqie-dl`（`7c3c57f`）。
> 本文记录这三份源码里出现、但主文档 §1 签名栈之外的算法，以及未实测通过的端点清单。
> 标注「实测」表示本仓库脚本跑过 `code=0`；「源码」表示只从三个数据源源码读到，未实测。

## 0. 算法登记表（算法管理入口）

每个算法在 `scripts/fqalgos.py` 的 `ALGO_REGISTRY` 登记：上游源码出处 → 本仓库实现 → 自测状态。
`python3 scripts/fqalgos.py` 打印登记表；`python3 scripts/algos_selftest.py` 用固定向量校验实现没有漂移
（含与网关 `app/upstream/sign.py` 独立实现的 x-argus/x-ladon 交叉比对）。

| 算法 | 上游源码出处 | 本仓库实现 | 状态 / 自测 |
|---|---|---|---|
| x-argus（ArgusBean551） | pure `sign/argus.rs:13-120,177` | `fqsign.argus_sign` | ✅ 快照 + 网关交叉比对 |
| x-ladon | pure `sign/ladon.rs:7,49,78,95` | `fqsign.ladon_sign` | ✅ 快照 |
| SM3 | GB/T 32905；pure `sign/sm3.rs` | `fqsign.sm3` | ✅ 标准向量 |
| SIMON-128 | pure `sign/simon.rs` | `fqsign.simon_encrypt` | ✅ 经 argus 使用 |
| x-gorgon 8404 | maicy `sign/gorgon.rs:76-166` | `fqsign.x_gorgon` | ✅ 快照（registerkey 用） |
| CM 正文握手 | pure `upstream/cm.rs` | `fqsign.CM` | ✅ 057 实测 |
| **DH 正文握手** | pure `upstream/dh.rs:10-143` | `fqalgos.dh_generate_y / dh_decrypt_content` | ✅ 自测 + **104 实测解密正文** |
| tt_encrypt（注册体） | pure `device/crypto.rs:18-56` | `fqalgos.tt_encrypt` | ✅ 快照 + 回环（075 实测） |
| registerkey | pure `device/crypto.rs:58-126` | `fqalgos.encrypt_register_key_request / decrypt_register_key` | ✅ 自测 + **105 实测拿 secret_key** |
| decrypt_upstream | pure `crypto.rs:196-224` | `fqalgos.decrypt_upstream` | ✅ 回环（明文 / gzip） |
| 短剧 V5 签名 | maicy `sign/v5.rs` + `v5_tables.rs` | 未移植 | ⏳ 见 §A.6 |
| 书旗加密口 | maicy/pure `upstream/shuqi/*` | 未移植 | ⏳ 见 §A.8 |
| a_bogus | pure `sign/abogus.rs` | 未移植 | ⏳ 见 §A.2 |
| CENC / spade | maicy `endpoints/video.rs` | 未移植 | ⏳ 见 §A.7 |

管理约定：
1. 新算法先登记 `ALGO_REGISTRY`（含上游 `file:line`），再实现，再在 `algos_selftest.py` 加快照/向量；
2. 端点脚本只调用 `fqsign` / `fqalgos`，不内联算法（075 的设备注册加密已改回引用）；
3. 改算法必须同步改快照向量，并在提交信息里说明依据的上游文件。

## A. 请求签名（主文档 §1 之外）

### A.1 通用签名（已实测，见 API.md §1）

`x-argus` / `x-ladon` / `x-ss-stub` / `x-khronos` / `x-ss-req-ticket` 的完整实现与常量在
`docs/API.md` §1，`scripts/fqsign.py`。三份新数据源的核心常量与主文档一致：

- 纯净阅读 `rust/src/sign/argus.rs:13-15`：`ARGUS_SIGN_KEY_HEX=fc78e0a9…5304`、
  `ARGUS_AES_KEY_HEX=d31e3718288a1027baab59f146a09a9c`、`ARGUS_AES_IV_HEX=ea180a0336ed352fcd24e4d50018ae54`；
  `ARGUS_551_PREFIX=[f2,81]`、`MAGIC8=[f2,f7,fc,ff,f2,f7,fc,ff]`、`TAIL9=[ea,fb,2c,fe,85,68,51,91,54]`（:118-120）。
- `x-ladon`：`rust/src/sign/ladon.rs:7,49,78,95`（34 轮 ARX，与主文档一致）。
- `x-argus` 的 `aid` 从 query 读（`mod.rs:47` `aid_from_query`），`license_id=1611921764`。
- 纯净阅读默认**不启用** `x-gorgon`（`enable_gorgon=false`，`sign/mod.rs:38-44`）。

### A.2 `a_bogus`（fanqienovel.com 目录，源码）

`fanqienovel.com/api/reader/directory/detail` 的书源页（`bookSourceUrl` 站内）调用需要：
`bookId` + `msToken`（随机 182 字符）+ `a_bogus`（`abogus.rs::generate_a_bogus("bookId=…", UA)`），
纯净阅读 `book.rs:78,97`。`abogus.rs`：`ABOGUS_TABLES`(:5)、`ab_sm3`(:81)、`rc4`(:182)、
`ab_result_encrypt`(:205)、`ab_generate_random_str`(:248)、`ab_generate_rc4_bb_str`(:260)、
`generate_a_bogus`(:398)。本仓库未实现该算法，目录走签名型 `directory/all_items/v`（002）。

### A.3 正文加密（三种并存）

| 通道 | 端点 | 算法 | 源码位置 |
|---|---|---|---|
| CM（已实测，脚本 057） | `POST /novelfm/playerapi/full/mget/v1/` | 3072-bit MODP DH + AES-128-CBC + gzip | 主文档 §1.3；pure `upstream/cm.rs:74,92,108` |
| `full/v` / `batch_full/v`（c 域） | `GET /reading/reader/full/v/?…` | `decrypt_upstream(content, device.secret_key)`：AES-128-CBC/PKCS7 + gzip（`crypto.rs:196` `MAX_GUNZIP_BYTES=64MB`） | pure `content.rs:12-43,141`；maicy `content.rs:17-25` |
| DH（novel.snssdk.com）✅ **104 已实测** | `GET /api/novel/book/reader/content/v1` | 请求头 `y: <DH y>`、响应头 `y`/`c`；`data.content` 用 `dh_decrypt_content(y_resp, c_resp, a)`（AES-256-CBC，key=共享密钥前 32B）解密 | pure `dhcontent.rs:22-108`、`upstream/dh.rs:10-143`；实现 `fqalgos.py`，脚本 104 |

### A.4 DH 正文握手（已移植 `fqalgos.py`，104 实测通过）

- 素数 `DH_PRIME_DEC`（3071 位，`dh.rs:10` 整串）、`g`（`dh.rs:26`）、`DHState`（`dh.rs:36`）。
- `generate_y()`（`dh.rs:69`）：随机 32B 私钥 `a`，`Y = g^a mod p`，`AES-128-CBC(pkcs7(Y), dh_req_key())`
  → base64 作为请求头 `y`；`dh_req_key()` = base64 `rCXGfd2POMGzeiNIgo4iLg==`（`dh.rs:62`）。
- 响应头 `c`（c=1 时 content 为密文标记）与 `y`（服务端公钥）进 `decrypt_dh_content`（`dh.rs:98`）。
- 请求 header（`dhcontent.rs:22`）：
  `User-Agent: com.ss.android.article.news/13400 (Linux; U; Android 10; zh_CN; tb8788p1_64_bsp; Build/QQ3A.200805.001; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)`，
  `Accept-Encoding: gzip, deflate`，`y: <DH y>`。

### A.5 c 域正文 `CHAPTER_BAG` 与 `chapter_envelope`（Maicy，源码）

- `content.rs:17` `CHAPTER_BAG`：`iid=…&device_id=…&ac=wifi&channel=vivo_8662_64&aid=8662&app_name=novelread&version_code=74532&version_name=7.4.5.32&…`。
- 正文 URL：`https://api5-normal-sinfonlinec.fqnovel.com/reading/reader/full/v/?{CHAPTER_BAG}&item_id={item_id}`（`content.rs:21`）；
  批量：`…/batch_full/v?{CHAPTER_BAG}&item_ids={ids}&key_register_ts=0&book_id={book_id}&req_type=1`（:24）。
- `chapter_envelope=true` 触发 `sign::v5::chapter_envelope_url`（`client.rs:422`、`v5.rs:1100`）。
- 实测（maicy）旧 aid=1967 包回空/110，故改 aid=8662/7.4.5.32。

### A.6 短剧 V5 签名（Maicy `sign/v5.rs`，源码）

- 常量（`v5.rs:19-42`）：`APP_ID=8662`、`VERSION_CODE=74332`、`VERSION_NAME=7.4.3.32`、
  `CHANNEL=vivo_8662_64`、`DEVICE_TYPE=PGT-AN10`、`LICENSE=646637794`、`ARGUS_LICENSE=1611921764`、
  UA `com.phoenix.read/74332 (…)`；`MAGIC[16]`、`SIGN_KEY[32]`、`v5_tables::{HASH_TABLE,SBOX}`。
- 函数：`sign_playback_v5`(:810)、`sign_playback_v5_get`(:853)、`sign_anonymous_playback_v5`(:925)、
  `chapter_envelope_url`(:1100)。
- 四道门（`video.rs`）：`AnonymousV5` / `V5Player`（`api5-normal-sinfonlinea` `/novel/player/multi_video_model/player/v1`）/
  `VideoModel`（`api5-normal-sinfonlinec|b` `/novel/player/multi_video_model/v1/`）/
  `video_tab`（`GET /reading/bookapi/video_tab/multi_video_model/v1/`，`sign_playback_v5_get`）。
- 旧版：`POST /novel/player/video_model/v1/`（`api3-normal-sinfonlinea`，`video.rs:36,249-273`）、
  `POST /novel/player/multi_video_detail/v1/`（`series_batch`，`video.rs:3025`）。

### A.7 CENC 与 spade 密钥（Maicy `video.rs`，源码）

- `encrypt_info{encrypt,kid,spade_a,encryption_method:"cenc-aes-ctr"}`（`video.rs:2311`）。
- `SPADE_CONSTANTS[64]`（:28）、`decrypt_spade_url(value, key_seed)`（:2846）、`derive_spade_content_key(value)`（:2880）。
- MP4 CENC-AES-CTR 解密：`mp4_needs_cenc_decrypt`(:4098)、`build_cenc_index`(:4151)、`apply_cenc_index`、
  `cenc_index_for_file`(:3684)、key sidecar `write_key_sidecar/read_key_sidecar`(:3590/:3597)。

### A.8 书旗加密口（源码）

- host `https://ocean.shuqireader.com`；三端点：`POST /sqan/render/render/search/native_v3`、
  `POST /sqan/sqapi/bff/api/v1/reader/titlepage`、`POST /sqan/sqapi/bff/api/v1/reader/chapterinfo`。
- 固定 9 头（`upstream/shuqi/request.rs:91-101`）：`content-type: application/x-www-form-urlencoded`、
  `user-agent: okhttp/3.12.13`、`x-sq-req-platform: an`、`x-sq-s-key: 23011413`、`x-sq-sv: 3.0`、
  `x-sq-public: <xor_base64(public)>`、`x-sq-req-encrypt: sdk`、`x-sq-req-encrypt-param: x-sq-public`、`x-sq-api-encrypt: 1`。
- 密钥：`GATEWAY_KEY="sq_app_gateway"`、`SG_APP_KEY="23011413"`、`SV="3.0"`、`KS_B64`（`crypto.rs:43`）；
  `sign(row, SKEY)`（`crypto.rs:78`）、`enc18(uid, ts)`（:109）、`xor_base64`（:168）。
- 公共参数 35 键（`params.rs:18-53`，`user_id=8158804976`、`ver=261013`、`appVer=12.7.0.268` 等）。

### A.9 设备注册链加密（纯净阅读 `device/crypto.rs`，源码）

- `TT_FIXED_STRING_B64`(:7)、`TT_MAGIC=[0x74,0x63,0x05,0x10,0x00,0x00]`(:9)、
  `REGISTER_KEY_MASTER_HEX=ac25c67ddd8f38c1b37a2348828e222e`(:11)、
  `REGISTER_KEY_REQ_KEY_B64=rCXGfd2POMGzeiNIgo4iLg==`(:12)；
  `tt_encrypt(data, random32)`(:18)、`decrypt_register_key`(:58)、`encrypt_register_key_request`(:84)、
  `reverse_hex`(:114)、`random_alnum`(:131)、`uuid_v4`(:150)、`rand_mac`(:163)。
- 设备注册 `POST https://log.snssdk.com/service/2/device_register/`（`register.rs:288`），32 键 query（`register.rs:96-140`）。

### A.10 linzj 的 Helios/Medusa（源码，未被本仓库采用）

`linzj/fanqie-dl` 逆向 `libmetasec_ml.so`（v7.1.3.32）得到：服务端只校验 `X-Helios` + `X-Medusa`
（`ISSUE.md:5-29`），核心是 dynarmic ARM64 JIT 模拟 SO + 内嵌 VM（`signer/emulator.rs:1804-2080`）；
`X-Helios = base64(R(4) + vm_compute_helios(MD5(R+"1967"), "{ts}-1394812046-1967"))`；
`X-Medusa` 用 AES-128 key = `MD5("1967"+[ab,7c,fe,85]+"1967")` = `059874c397db2a6594024f0aa1c288c4` 等。
早期 `X-Argus` 的 SHA-256+AES 实现仅保留在 `signer/argus.rs`（`SIGN_KEY=ac1adaae…56c28c`），不在生产路径。
本仓库签名栈用的是主文档的 argus/ladon/sm3/simon + gorgon；84 个实测脚本里，需要 2026-12 新版签名的端点改走 `scripts/fqv2.py`（appsign：gorgon + helios + medusa + 新画像设备），见 §D。

---

## B. 源码确认但未实测的端点（不收录进 scripts/endpoints）

下列端点来自三份数据源源码，2026-12-21 用本仓库的签名客户端实测未通过（返回空响应 / PARAM_INVALID /
110001 / 需登录），因此**没有脚本**，仅作线索记录：

| 方法 | Host | Path | 说明 | 实测现象 |
|---|---|---|---|---|
| GET | reading.snssdk.com | `/reading/reader/full/v/` | 正文 single（c 域之外） | 200 空 body |
| GET | api5-normal-sinfonlineb | `/reading/reader/batch_full/v` | 正文批量 | `code 110` |
| GET | api5-normal-sinfonlinec | `/reading/reader/full/v/` | c 域正文（CHAPTER_BAG） | 200 空 body（需 v5 chapter_envelope） |
| GET | api5-normal-sinfonlinec | `/reading/reader/full/v1/` | linzj 正文 v1 | 200 空 body |
| POST | api5-normal-sinfonlineb | `/novel/commentapi/comment/list/{group_id}/v1/` | 旧通用评论/段评 | `Code 110001`（段评恒错，书评同） |
| POST | api5-normal-sinfonlineb | `/novel/commentapi/comment/add/v1/` | 发评论 | 需登录 |
| POST | api5-normal-sinfonlineb | `/novel/commentapi/reply/add/v1/` | 发回复 | 需登录 |
| POST | api5-normal-sinfonlineb | `/reading/ugc/novel_comment/digg/v` | 点赞 | 需登录 |
| POST | api5-normal-sinfonlineb | `/novel/player/multi_video_model/v1/` | 短剧视频模型 | 200 空 body（需 v5） |
| POST | api3-normal-sinfonlinea | `/novel/player/video_model/v1/` | 旧短剧视频模型 | — |
| POST | api5-normal-sinfonlinea | `/novel/player/multi_video_model/player/v1` | V5 播放门 | 需 v5 签名 |
| GET | api5-normal-sinfonlineb | `/reading/bookapi/video_tab/multi_video_model/v1/` | video_tab 门 | 需 v5 GET 签名 |
| POST | api5-normal-sinfonlineb | `/novel/player/multi_video_detail/v1/` | 短剧批量详情 | — |
| POST | ocean.shuqireader.com | `/sqan/render/render/search/native_v3` | 书旗搜索 | 需书旗加密头 |
| POST | ocean.shuqireader.com | `/sqan/sqapi/bff/api/v1/reader/titlepage` | 书旗详情 | 同上 |
| POST | ocean.shuqireader.com | `/sqan/sqapi/bff/api/v1/reader/chapterinfo` | 书旗章节 | 同上 |
| GET | api5-normal-sinfonlinec | `/reading/bookapi/search/page/v1/` | linzj 测试用搜索 | `PARAM_INVALID`（需 `_rticket` + `sdk-version:2`） |
| GET | novel.snssdk.com | `/api/novel/book/directory/list_v2/` | 仅 JNI 测试 URL | 404 |
| GET | api5-normal-sinfonlineb | `/reading/bookapi/plan/v` | 相关推荐 series_related | `PARAM_INVALID`（需 series_id 短剧 id） |

已实测通过并收录脚本的新端点 12 个：094 帖子详情、095 搜索联想词、096 UGC 信息流、
097 **段评正文 `idea/comment_list/v`**、098 rank_list、099 `detail/v1`（c 域）、100 `directory/all_items/v1`（c 域）、
101–103 网页扫码登录（get_qrcode / check_qrconnect / user info v2）、
104 **DH 正文** `novel/book/reader/content/v1`、105 **registerkey**（设备注册链第 2 步，返回 secret_key）。

---

## C. 登录：番茄网页扫码（2026-12-21 实测可用）

来源：`MoYiC6/fanqie-desktop` `src-tauri/src/account.rs`、`hesan1232/fanqie.koplugin` `fanqie/qrlogin.lua`（两者均为字节 passport web 扫码流程）。

1. `GET https://fanqienovel.com/main/writer/login` — 预热 `passport_csrf_token` cookie（浏览器 UA）。
2. `GET https://fanqienovel.com/passport/web/get_qrcode/?passport_jssdk_version=3.0.16&passport_jssdk_type=normal&aid=2503&language=zh&account_sdk_source=web&need_logo=true&next=https://fanqienovel.com/`
   → `data.token`、`data.qrcode`（base64 PNG，写 `/tmp/fanqie_qr.png`）、`data.expire_time`。脚本 **101**。
3. 用已登录的番茄 App 扫码并在手机上确认。
4. `GET https://fanqienovel.com/passport/web/check_qrconnect/?…&token=<token>&next=https://fanqienovel.com/` 轮询 → `data.status`：`new`（等待扫码）/ `scanned`（待确认）/ `expired`（过期）/ `success`（`data.redirect_url` 跟随重定向拿 `sessionid` / `sessionid_ss` / `sid_tt`）。脚本 **102**。
5. 登录后：`GET https://fanqienovel.com/api/user/info/v2`（带 Cookie）→ `data.id/name/avatar/isVip`，未登录 `code=-1 请先登录`。脚本 **103**。
6. 登出：`GET https://fanqienovel.com/passport/web/logout/?passport_jssdk_version=3.0.16&passport_jssdk_type=normal&aid=2503&language=zh&account_sdk_source=web`。

拿到 Cookie 后可用于：
- 8 个 `account_library` 端点（024 bookshelf/list/v2、084 read_history、085 bookshelf/list/v1、086 bookshelf/info、087/088 read_progress、089 bookshelf_folder/list、091 topping）——此前「无 Cookie 返回空」的 8 个。
- 写操作：发评论 `comment/add/v1/`、回复 `reply/add/v1/`、点赞 `digg/v`（此前实测 103008/101030 均因未登录）。
- `/api/user/info/v2` 与 `account/info/v2`（带 `sessionid` 的 passport 账号信息）。

---

## D. 2026-12 正文改版：appsign 新签名 + 新画像设备 + `reader/full/v`

来源：`Linmord/fanqie-go`（`internal/appsign/appsign.go`、`internal/appapi/device.go`，2026-12-29）、
`MoYiC6/fanqie-desktop`（`appsign.rs`、`appapi.rs`）。详见 `docs/sources/08_fanqie_go.md`。

**背景**：2026-12 起旧的 `novelfm-hl/novelfm/playerapi/full/mget/v1/`（CM 握手）只回 HTTP 200 空包；
正文接口只认新版签名 `appsign`，设备也必须按新画像（7.3.9.32 / channel `xiaomi_1967_64`）注册。

### D.1 头

| 头 | 算法 |
|---|---|
| `x-argus` | `base64(khronos LE u32)`（退化为时间戳） |
| `x-ladon` | `base64(khronos BE u32)` |
| `x-khronos` | 秒级时间戳（`ts/_rticket` 试 0..31 直到 `branchOf(sm3(query), md5(body), le32(khronos)) != 1`） |
| `x-gorgon` | `8404` + header(6B) + `xGorgon(query, body, khronos, r)`（MD5 + RC4 变体，`gorgonSDKVer=67503104`） |
| `x-helios` | `xHelios(khronos, r)`（MD5(le32(r)+"1967") → 4×u64 → 34 轮 diffuse → 逐块 34 轮，文本 `"{ts}-1588093228-1967"`） |
| `x-medusa` | `xMedusa(query, body, khronos, device_id, version_name)`（protobuf + f13 hash + AES 变体；signKey `8ebdfa38…a2f5`、AES key `f1593376…5be4`、iv `1fe109a4…9e12`） |
| `x-ss-stub` | body MD5 大写（有 body 时） |

### D.2 设备与正文

1. 设备注册：`POST https://log5-applog-lq.fqnovel.com/service/2/device_register/?req_id=…&tt_data=a`
   （TTEncrypt V5 包，`buildRegisterBody` 新画像）→ `device_id_str` / `install_id_str`。
2. 正文密钥：`POST https://reading.snssdk.com/reading/crypt/registerkey`（appsign 签）
   body `{"content": base64(iv + AES-CBC(sharedKey, device_id LE8+8*0)), "keyver": 0}` → `data.key`。
3. 正文：`GET https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/full/v?<contentPairs 29 参>&book_id=&item_id=`
   → `data.content` = base64(IV ‖ AES-CBC(secret_key))、`compress_status=1` → gzip；`data.title`。
4. 空 body / `code=110` → 设备作废，重新注册设备；`content=="Invalid"` → 重注册密钥。
5. 参考实现（Python 移植）：`fanqie_api/app/upstream/appsign.py`、`appv2.py`（8 条 Go 黄金向量逐字节通过）。

### D.3 新端点

fanqie-go 里另有 38 个新端点（论坛/IM/消息/短剧/评论写/书架写等），已收进 106–143 号脚本（其中 16 个已实测转 ✅，22 个仍 🟡/已失效），
见 `docs/sources/08_fanqie_go.md` §4 与 `docs/API.md` 文末附录；对应脚本编号 **106–143**（状态 🟡 源码确认未实测）。

### D.4 网关实践中的坑（来自 `fanqie_api` 生产事故，2026-12-31 ~ 2027-01-01）

把上面这套流程写成常驻服务时，这几个坑每个都真实炸过一次，照抄实现时先看这里：

1. **HTTP 客户端会记住响应 Cookie，重新注册设备时反而「换不掉」**。
   `device_register` 的响应会下发 `install_id` / `ttreq`；如果复用同一个连接池（httpx / OkHttp）
   且不清 cookie jar，下一次注册请求会被带上旧 `install_id`，上游**原样返回旧设备**。
   表现：日志里「注册新设备」的 `device_id` 永远是同一个，正文接口一路 `empty response`。
   修法：注册前后各 `cookies.clear()` 一次（`fanqie_api/app/upstream/appv2.py` 的 `_register_device`）。
2. **设备要按池管理，单台迟早失效**。设备会被上游批量淘汰：code 110、HTTP 200 空包、
   `content="Invalid"` 都是作废信号。做法：池里 2 台可用（上限 4），LRU 轮用；
   连续失败 2 次或 code 110 就隔离 10 分钟并注册新设备补池；隔离后密钥也要清掉重注册。
   本仓库 `scripts/fqv2.py` 的 `fetch_content` 现在也是「失败 → `reset_device()` → 新设备重试」。
3. **换设备的防死循环要有冷却**。连续注册 N 次仍失败就 `recovery limit` 永久 500 过一次；
   正确做法是达上限后进 20s 冷却，冷却结束清零重来（不是永久锁死）。
4. **上游报错/半截结果不能进缓存**。空 body / 缺章时写缓存 = 把临时故障固化 6 小时；
   批量正文接口只在「整批齐全」时才落缓存。
5. **加一个主动探针**。每 10 分钟取固定一章真正文（绕过缓存），连续失败 2 次打 ERROR 日志、
   健康端点标 degraded——否则改版只能等用户报障。
6. **不要用 `code == 0` 当成功**。`data` 缺失 / `content` 为空 / 解密失败都要当错误抛，
   否则「200 + 空数据」会被当成正常结果静默返回。
7. **段评别走 `comment/list`**（对段评恒 110001）；走 `GET /reading/ugc/idea/comment_list/v/`，
   空段落的 `comments: null` 是正常空结果，不是错误。
