# 08 · Linmord/fanqie-go（2026-12-29 · 番茄 App/Web API 的 Go 实现）

- 仓库：https://github.com/Linmord/fanqie-go（`master` `3ba1494`，2026-12-29；本地镜像 `/tmp/fqgo_full/fanqie-go-master`）
- 定位：番茄 App 接口（`reading.snssdk.com` / `api5-normal-*.fqnovel.com`）的 Go 客户端 + 本地服务
  （`cmd/fanqie-server`、`cmd/fanqie-reader`、`cmd/fanqie-app`、`cmd/fanqie-mcp`、`cmd/fanqie-smoke`）。
  逐函数移植自 `MoYiC6/fanqie-desktop` 的 `appapi.rs`（Rust）。
- 为什么重要：**2026-12 正文上游改版的权威出处** —— 新版 `appsign` 签名（x-gorgon/x-helios/x-medusa）
  与新画像设备（7.3.9.32）都在这里。

## 1. 2026-12 正文改版（最关键）

`internal/appapi/appapi.go:34-40` 注释原文：

> 2026-12 起正文接口只认新版签名（appsign），设备也要按新版画像注册，旧画像注册的设备拿到的是空包。

- 新正文接口：`GET https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/full/v?book_id=&item_id=`
  （`appapi.go:371`，`v2Send(CONTENT_HOST+"/reading", "/reader/full/v", …)`）。
- 旧通道（`novelfm-hl` `/novelfm/playerapi/full/mget/v1/`，CM 握手）→ HTTP 200 空 body（即 `errEmptyBody`）。
- 返回：`data.content` = base64(IV(16) ‖ AES-CBC(secret_key, html))，`compress_status=1` → gzip；
  `data.title` 为章节标题；`data.novel_data` 带书信息。
- 空 body / `code=110` → 设备被作废：`recoverDevice()` 重新注册设备再试（`appapi.go:298-330`）；
  `content == "Invalid"` → 密钥失效：`resetKey()` 重走 registerkey（`appapi.go:444-515`）。

## 2. 新版签名 appsign（`internal/appsign/appsign.go`）

- 头：`x-gorgon`（8404 + `xGorgon(query, body, khronos, r)`，`appsign.go:328`）、
  `x-helios`（`xHelios(khronos, r)`，`appsign.go:373`）、
  `x-medusa`（`xMedusa(...)`，`appsign.go:848`）、
  `x-argus = base64(khronos LE)`、`x-ladon = base64(khronos BE)`、`x-khronos`、`x-ss-stub`（body MD5 大写）。
- 常量：`appID=1967`、`channelID=1588093228`、`gorgonSDKVer=67503104`、
  medusa signKey `8ebdfa38…a2f5` / AES key `f1593376…5be4` / iv `1fe109a4…9e12`（`appsign.go:21-33`）。
- 版本画像：`V2VersionName="7.3.9.32"`、`V2VersionCode=73932`、`V2Channel="xiaomi_1967_64"`
  （`device.go:31-35`）；UA `com.dragon.read/73932 (Linux; U; Android …; Cronet/TTNetVersion:8d40f833 2026-03-03 …)`。
- `contentPairs`（29 个 query 参数，顺序参与签名）：`device.go:332-380`。
- 签名选择：`ts/_rticket` 从当前毫秒起试 0..31，直到 `branchOf(sm3(query), md5(body), le32(khronos)) != 1`（`appsign.go:982-1026`）。
- 测试向量：`internal/appsign/testdata/appsign_vectors.json`（8 条，含 3 个 branch），`appsign_test.go` 对拍。
- 本仓库 Python 移植：`fanqie_api/app/upstream/appsign.py`（8 条向量逐字节通过，2026-12-31）。

## 3. 设备注册 / 正文密钥

- `registerDeviceWithProfile`（`device.go:226-274`）：`POST https://log5-applog-lq.fqnovel.com/service/2/device_register/?req_id=…&tt_data=a`，
  body = TTEncrypt V5（`fcrypto.TTEncrypt`，`internal/fcrypto/crypto.go:466`）加密的注册 JSON（`buildRegisterBody`，`device.go:104-139`）。
  返回 `device_id_str` / `install_id_str`。
- `registerKey`（`device.go:277-330`）：`POST https://reading.snssdk.com/reading/crypt/registerkey`，走 v2Send（appsign），
  body `{"content": base64(iv(16 hex chars)+AES-CBC(sharedKey, plain=device_id LE8+8*0)), "keyver": 0}`，
  返回 `data.key` = base64(iv + AES-CBC(sharedKey, secret_key))。

## 4. 新端点清单（fanqie-go 有、本仓库 68 个脚本里没有的）

> Host 简写：`A`=api5-normal-sinfonlinea、`B`=api5-normal-sinfonlineb、`C`=api5-normal-sinfonlinec、
> `LQ`=api5-normal-lq、`LF`=api5-normal-lf、`R`=reading.snssdk.com（均 `.fqnovel.com` / `reading.snssdk.com`）。

| 方法 | Host | Path | 出处 | 说明 |
|---|---|---|---|---|
| GET | A | `/reading/reader/full/v` | appapi.go:371 | **2026-12 新版正文**（appsign；AES secret_key；gzip） |
| GET | B | `/reading/bookapi/search/page/v/` | appapi.go:680 | 搜索（cell 版） |
| GET | B | `/reading/bookapi/bookmall/tab/v1/` | bookmall.go:14 | 书城 tab v1 |
| GET | B | `/reading/bookapi/ranklist/random/v1/` | — | 随机榜单 |
| GET | LQ | `/reading/bookapi/bookshelf/video/list/v1/` | video_shelf.go | 书架短剧列表 |
| GET | LQ | `/reading/bookapi/bookshelf/video/info/v1/` | video_shelf.go | 书架短剧信息 |
| POST | LQ | `/reading/bookapi/bookshelf/video/update/v1/` | video_shelf.go | 书架短剧更新 |
| POST | B | `/reading/bookapi/bookshelf/add/v` | — | 加书架 |
| POST | B | `/reading/bookapi/bookshelf/delete/v` | — | 删书架 |
| POST | B | `/reading/bookapi/read_progress/upload/v1/` | — | 上传阅读进度 |
| GET | C | `/reading/ugc/forum/square/v:version/` | circle.go:21 | 论坛广场 |
| POST | C | `/reading/ugc/forum/square_cell/v:version/` | circle.go:51 | 广场 cell |
| GET | C | `/reading/ugc/forum/detail/v:version/` | circle.go:60 | 论坛详情 |
| POST | C | `/reading/ugc/forum/get_mixed/v:version/` | circle.go:97 | 论坛混合流 |
| GET | C | `/reading/ugc/im/conversation_info/get/v:version/` | im.go | IM 会话信息 |
| GET | C | `/reading/ugc/im/user_info/get/v` | im.go:1499 | IM 用户信息 |
| POST | LF | `/passport/token/beat/v2/` | im.go:304 | 登录 token 续期心跳 |
| GET | C | `/reading/msgapi/getnewmsggroupcount/v` | messages.go:158 | 新消息分组计数 |
| GET | C | `/reading/msgapi/msg_group_list/v:version/` | messages.go:174 | 消息分组列表 |
| GET | C | `/reading/msgapi/get_ugc_message/v:version/` | messages.go:192 | UGC 消息 |
| GET | C | `/reading/msgapi/getnotification/v2/` | messages.go:210 | 通知 |
| POST | B | `/reading/ugc/action/set/v1/` | — | 互动动作（点赞/收藏等） |
| GET | C | `/reading/ugc/rank_book/get/v:version/` | community.go:362 | 榜单书单 |
| POST | C | `/reading/ugc/search/v:version/` | community.go:544 | UGC 搜索 |
| GET | C | `/reading/ugc/topic/desc/v:version/` | community.go:345 | 话题简介 |
| POST | C | `/reading/ugc/novel_comment/digg/v` | appapi.go:1162 | 书评/段评点赞 |
| GET | B | `/reading/distribution/book_pack_fields/inner_feed_detail/v1/` | drama_pack.go:15 | 短剧/信息流字段包 |
| GET | B | `/novel/articleapi/post_data/multi_get/v1/` | — | 帖子批量取 |
| GET | B | `/novel/player/video_model/v1/` | video.go（PLAYER_HOST） | 短剧视频模型 v1 |
| GET | B | `/novel/player/multi_video_model/player/v1` | video.go | 短剧多视频模型（新） |
| GET | B | `/ugc/comment/emoticon/v` | dramaextra.go:81 | 评论表情 |
| POST | C | `/novel/commentapi/comment/add/v1/` | appapi.go:1106 | 发评论（需登录 Cookie） |
| POST | C | `/novel/commentapi/comment/del/v1/` | dramaextra.go:265 | 删评论（需登录） |
| POST | C | `/novel/commentapi/reply/add/v1/` | appapi.go:1131 | 发回复（需登录） |
| POST | C | `/novel/commentapi/comment/list/{item_id}/v1/` | appapi.go:1051 | 段评/弹幕评论列表（`comment_source`/`group_type`） |
| GET | fanqie web | `/api/bookshelf/multidetail` | webapi | 书架批量详情（web） |
| POST | fanqie web | `/api/reader/book/progress` | webapi | 阅读进度（web） |
| POST | fanqie web | `/api/reader/book/update_progress` | webapi | 更新进度（web） |

## 5. 其它

- 听书：`/bookapi/audio/toneinfo/`、`/reader/audio/playinfo/`、`/reader/audio/timepoint/`（已有脚本覆盖）。
- 弹幕：`DANMAKU_COMMENT_HOST = api5-normal-sinfonlineb.fqnovel.com` + `/novel/commentapi/comment/list/{id}/v1/`（`danmaku.go`）。
- 短剧 CENC/spade：`internal/dramavid/*`（与 maicy 同族）。
- 客户端节流：`INTERVAL` 默认 1s（`appapi.go:52`，env `FANQIE_INTERVAL_MS`）。
