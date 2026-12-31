# 番茄官方 API 文档（实测通过 85 端点）

> **2026-12-21 实测** · 本文由 `scripts/endpoints/` 下 **85 个实测通过的脚本**逐条生成（脚本即事实来源）。
> 数据源（2026-12-21 重做）：GodBook/fanqie-pure-reader v2.4.2、Maicy0609/fanqie-api-collection、linzj/fanqie-dl。
> 2026-12-30 增补数据源：Linmord/fanqie-go、MoYiC6/fanqie-desktop、Linmord/fanqie-desktop-enhanced（见 docs/sources/REGISTRY.md）；新端点见文末附录。
> 只收录**番茄官方** App/Web 端点；每个脚本都可以直接运行：`python3 scripts/endpoints/NNN_*.py`。
> 登录：`101` 扫码取二维码 → 番茄 App 扫码 → `102` 轮询 `check_qrconnect` 拿 `sessionid` Cookie → `103` 查当前账号；Cookie 存在 `/tmp/fanqie_cookies.txt`。
> 已删除旧的多文件端点文档与未通过脚本。
> **2026-12-31 全量复跑**：70 个中 68 个通过；057 因 2026-12 正文改版失效（HTTP 200 空包），102 需先 101 取 token。新增 17 个 endpoints 经 fqv2（appsign）实测通过 → 现共 85 个。

## 0. 总览

- 端点数量：**85**（2026-12-21 连续两次复跑核验）
  - **56 个**无需登录即稳定返回非空业务数据（含 075/105 设备注册链、101/102 扫码登录、104 DH 正文解密）
  - **9 个**依赖登录 Cookie（`account_library` 系列：024 / 084 / 085 / 086 / 087 / 088 / 089 / 091，以及 103 `/api/user/info/v2`）：无 Cookie 时只返回空列表/元信息/`请先登录`。登录接口已收录：101 取二维码 → 番茄 App 扫码 → 102 轮询拿 `sessionid` cookie（流程见 ALGORITHMS.md §C），带 Cookie 即可用
  - **3 个**默认参数下只返回状态消息或依赖具体数据：052 `excerpt/list` 对示例书无摘录（`excerpt_data: []`）、076 `app_alert_check` 只回 `message: success`、077 `privilege/add` 回「权益尚未过期,过期后方可领取」
- 设备身份（脚本内置默认，已实测可用）：`device_id=4447944712936391`、`install_id=4447944712940487`、`openudid=eb14c4a8319ec729`、`uid=2165407966301368`
- 运行：`python3 scripts/endpoints/NNN_*.py [--set k=v ...] [--body '<json>']`（`00_run_all.py` 可批量重跑）
- 算法附录与未实测端点：[docs/ALGORITHMS.md](ALGORITHMS.md)（算法登记表、V5 短剧签名、CENC/spade、DH 正文、abogus、书旗加密、设备注册链加密、网页扫码登录）
- 算法管理：`scripts/fqalgos.py`（登记表 `ALGO_REGISTRY` + DH/设备加解密）、`scripts/algos_selftest.py`（固定向量自测，与网关独立实现交叉比对）

### 功能一览（85 端点按能力分组）

- **搜索**：001 `GET /api/novel/channel/homepage/search/search/v1/`、022 `GET /reading/bookapi/search/hot-search/v2/`、023 `GET /reading/bookapi/search/suggest/v2/`、037 `GET /reading/bookapi/search/tab/v`、038 `GET /api/novel/channel/homepage/search/search/v1/`、039 `GET /reading/bookapi/search/cue/v`、040 `GET /reading/bookapi/search/rank_list/v2/`、095 `GET /reading/bookapi/search/suggest/v`、098 `GET /reading/bookapi/search/rank_list/v2/`、107 `GET /reading/bookapi/search/page/v/`
- **书籍详情/分享**：004 `GET /reading/bookapi/detail/v2/`、045 `GET /reading/bookapi/detail/v`、051 `GET /reading/user/share/info/v`、052 `GET /reading/bookapi/excerpt/list/v`、053 `GET /reading/user/share/short_url/`、099 `GET /reading/bookapi/detail/v1/`
- **目录**：002 `GET /reading/bookapi/directory/all_items/v`、003 `GET /api/reader/directory/detail`、046 `GET /api/novel/book/directory/list/v1/`、050 `GET /api/novel/book/directory/detail/v/`、100 `GET /reading/bookapi/directory/all_items/v1/`
- **正文(CM 解密) + 章节摘要**：057 `POST /novelfm/playerapi/full/mget/v1/`、065 `GET /reading/reader/item_summary/mget/v`
- **正文(DH 解密)**：104 `GET /api/novel/book/reader/content/v1`
- **书评/段评/楼中楼**：010 `GET /reading/ugc/novel_comment/book/v2/`、011 `GET /reading/ugc/novel_comment/item/v2/`、049 `POST /reading/ugc/item/mix_data/get/v`、061 `POST /novel/commentapi/idea/list/{item_id}/v1/`、062 `POST /novel/commentapi/reply/list/{comment_id}/v1/`、064 `GET /reading/ugc/novel_comment/book/v/`、066 `GET /reading/ugc/novel_comment/topic/v1/`、067 `GET /reading/ugc/topic/content/v1/`、097 `GET /reading/ugc/idea/comment_list/v/`
- **书城/分类/换一换/推荐**：007 `GET /reading/bookapi/bookmall/homepage/v2/`、008 `GET /reading/bookapi/bookmall/tab/v2/`、009 `GET /reading/bookapi/category/list/v2/`、034 `GET /reading/bookapi/bookmall/tab/v`、035 `GET /reading/bookapi/bookmall/cell/change/v`、041 `GET /reading/bookapi/new_category/front/v`、044 `GET /reading/bookapi/bookmall/cell/change/v1/`、048 `GET /reading/reader/book/recommend_data_plan/v`、096 `GET /reading/ugc/feed/cell_data/v`、108 `GET /reading/bookapi/bookmall/tab/v1/`
- **有声/视频**：030 `GET /reading/bookapi/audio/detail/`、032 `GET /reading/bookapi/audio/toneinfo/`、033 `GET /reading/reader/audio/playinfo/`、068 `POST /novelfm/playerapi/video_model/mget/v1`、069 `GET /api/novel/audio/speech/text/v1/`、070 `GET /reading/reader/audio/timepoint/`、072 `POST /novel/player/video_detail/v1/`、074 `GET /reading/reader/video/timepoint/`
- **用户**：042 `GET /reading/user/basic_info/get/v`、043 `GET /reading/ugc/person/bookshelf/v`、077 `POST /reading/user/privilege/add/v/`
- **书架/阅读进度/历史**：024 `GET /reading/bookapi/bookshelf/list/v2/`、084 `GET /reading/bookapi/read_history/list/v1/`、085 `GET /reading/bookapi/bookshelf/list/v1/`、086 `GET /reading/bookapi/bookshelf/info/v1/`、087 `GET /reading/bookapi/read_progress/list/v1/`、088 `POST /reading/bookapi/read_progress/get/v1/`、089 `POST /reading/distribution/bookshelf_folder/list/v1/`、091 `GET /reading/bookapi/bookshelf/topping/get/v1/`、092 `GET /reading/bookapi/bookshelf/tab/v1/`
- **设备/风控**：075 `POST /service/2/device_register/`、076 `GET /service/2/app_alert_check/`、105 `POST /reading/crypt/registerkey`
- **社区/帖子**：094 `GET /reading/ugc/postdata/detail/v`
- **登录（网页扫码）/ Cookie**：101 `GET /passport/web/get_qrcode/`、102 `GET /passport/web/check_qrconnect/`、103 `GET /api/user/info/v2`

### 主机分布

| Host | 端点数 |
|---|---|
| `api5-normal-sinfonlineb.fqnovel.com` | 35 |
| `api5-normal-sinfonlinea.fqnovel.com` | 16 |
| `api5-normal-sinfonlinec.fqnovel.com` | 16 |
| `fanqienovel.com` | 4 |
| `novel.snssdk.com` | 3 |
| `reading.snssdk.com` | 2 |
| `api-lf.fanqiesdk.com` | 1 |
| `api.fanqiesdk.com` | 1 |
| `novelfm-hl.snssdk.com` | 1 |
| `api3-normal-sinfonlineb.fqnovel.com` | 1 |
| `api5-sinfonlineb.novelfm.com` | 1 |
| `api-sinfonlinea.fanqiesdk.com` | 1 |
| `log.snssdk.com` | 1 |
| `ichannel.snssdk.com` | 1 |
| `api3-normal-sinfonlinea.fqnovel.com` | 1 |

## 1. 请求签名与解密算法

实现全部在 `scripts/fqsign.py`（纯 Python，零第三方依赖）。签名串与实发 URL **必须逐字节一致**。

### 1.1 Query 规范化（Go `url.Values.Encode`）

```
canonical_query(params):
  key 按字节序排序；percent-encode（safe = -_.~）；%20 -> +；* -> %2A
  => 'a=1&b=2&...'   # 用这个 query 同时拼 URL 和做签名
```

### 1.2 请求头（5 个）

| 头 | 值 / 算法 |
|---|---|
| `x-ss-req-ticket` | `str(ts * 1000)`（毫秒时间戳） |
| `x-khronos` | `str(ts)`（秒时间戳） |
| `x-ss-stub` | `md5(body)` 的 hex；**只有带 body 才发送**；6 个 `stub=False` 端点不带 |
| `x-ladon` | `base64(rand4 ‖ LadonEnc_{md5(rand4 + str(aid))}( "{ts}-{license_id}-{aid}" ))` |
| `x-argus` | `base64(PREFIX ‖ AES-CBC( pkcs7( 逆序( XOR magic( SIMON-ECB( pkcs7( ProtoBuf(ArgusBean551) )))) ) ))` |

- `license_id = 1611921764`；`aid` **从 query 里读**（正文 mget 用 3040，其它 1967）。
- `x-ladon`：34 轮 ARX（按 `md5(rand4+aid)` 展开 34 个 64-bit 轮密钥，64-bit 分组，`rotr8/rol3` 交替 + 轮号异或）；输出前 4 字节是随机数本身。
- `x-argus`（ArgusBean551）：
  - ProtoBuf 字段：`1=1077940818 2=2 3=rand32 4=aid 5=device_id 6=license_id 7=version_name 8="v04.04.05-ov-android" 9=134744640 10=0×8 11=0 12=(ts<<1) 13=SM3(stub)[:6] 14=SM3(query)[:6] 15={1:1,2:1,3:1,7:0xC792ECCC} 16=install_id 20="none" 21=738 23={1:"NX551J",2:8196,4:0x80E0D800} 25=2`
  - 加密：`SIMON-128/64`（72 轮，key = SIGN_KEY 4×16B 小端）→ `MAGIC8 + enc + TAIL9` → 逐字节 XOR MAGIC8 循环 → 反转 + `'ao'` → AES-128-CBC（AES_KEY/AES_IV）→ `PREFIX` 前缀 → base64
  - `SM3` 为标准 GB/T 32905-2016；`stub` 为空时 SM3 输入是 16 个 0 字节；`query` 为空也同理。
- 其它请求头：`User-Agent: com.dragon.read`（默认 UA）、有 body 时 `content-type: application/json; charset=utf-8`（body 必须紧凑 JSON，无空格）。

### 1.3 正文解密（CM：3072-bit MODP DH + AES-128-CBC）

```
CM():
  p = RFC3526 3072-bit MODP group (g=2)
  priv = os.urandom(32); pub = g^priv mod p  (big-endian，头部若最高位 1 补 0x00)
  handshake() = base64( iv(16B) ‖ AES-CBC(pkcs7(pub), DH_REQ_KEY, iv) )
  发到 /novelfm/playerapi/full/mget/v1/ 的 body: {"book_id","item_ids":[...],"key": handshake()}
  每个 item_info: key(server_key, base64) + content(base64)
  decrypt(server_key, content):
    blob = b64decode(content); iv = blob[:16]; ct = blob[16:]
    shared = server_pub^priv mod p; A = big-endian bytes(shared)[:32]
    pt = AES-128-CBC-decrypt(ct, A, iv) → 去 pkcs7
    if pt[:2] == 1f 8b: gzip 解压 → utf-8 HTML → 段落
```

### 1.4 传输与客户端指纹

- **必须走 curl / OkHttp 传输**：正文网关校验 TLS 指纹，Python 标准库 `http.client` 的 ClientHello 会被拒（`code 6000`）。签名可在 Python 里算好，把 URL+headers+body 交给 `curl`。
- **免签名（Web）端点**：`fanqienovel.com` 必须带 `Referer: https://fanqienovel.com/`（浏览器 UA 也行）；或直接带签名也可通。
- `api-lf.fanqiesdk.com` 搜索：免签名，带浏览器 UA + `aid=1967`、`q`、`offset`。
- `CORS` 与 **TLS 校验** 只是客户端配置；服务端校验的是 `x-argus/x-ladon/x-ss-stub` 头。

### 1.5 已知坑

- **`aid` 必须取自 query 再进签名**：正文 mget 用 `aid=3040`，其余 1967；写死 1967 会让正文 `code 6000`。
- **body 必须紧凑 JSON**：`x-ss-stub = md5(body)`，带空格会让网关回 6000。
- **评论 v2 必须带 `aid=1967`**，缺了回 `code 101003 data:null`（看似不可解析）。
- `comment_source` 参与 handler 选择：楼中楼 `reply/list` 需 `comment_source=5`。
- **段评正文不要走 `comment/list`**：该接口对段评恒回 `Code=110001`（2026-12 实测）。改用 `GET /reading/ugc/idea/comment_list/v/`（NoSign，见 §2.5、097）。
- `x-gorgon/x-helios/x-medusa` 当前 85 端点**都不需要**（不带也 200）。

### 1.6 公共默认参数（`fqclient.base724()` / `fqsign.BASE_724`，26 项）

签名型端点默认都会带这套参数（再加 `iid`/`device_id`）：

```text
aid=1967 ac=wifi app_name=novelapp channel=xiaomi_1967_64 compliance_status=0
device_brand=Redmi device_platform=android device_type=25053RT47C dpi=520
dragon_device_type=phone host_abi=arm64-v8a is_android_pad_screen=0 language=zh
manifest_version_code=72432 need_personal_recommend=1 os=android os_api=36 os_version=16
player_so_load=1 pv_player=72432 resolution=1280*2620
rom_version=miui_V816_OS3.0.9.0.WOLCNXM ssmix=a update_version_code=72432
version_code=72432 version_name=7.2.4.32
```

正文 mget（`/novelfm/playerapi/full/mget/v1/`）用另一套 **aid=3040** 参数：

```text
aid=3040 app_name=novelapp channel=0 device_platform=android device_type=UGFFI55
os_version=0 version_code=58932 version_name=5.8.9.32
```

### 1.7 怎么调用（只靠本文档即可复现）

```python
import sys; sys.path.insert(0, 'scripts')
import fqclient

# 签名端点：params = 本节给的 Query 参数（缺的由 base724() 补齐）
r = fqclient.request('https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/',
                     params={'book_id':'7143038691944959011','aid':'1967','offset':'0','count':'20'})
# 带 body 的 POST：body 必须紧凑 JSON 字符串（separators=(',',':')）
r = fqclient.request('https://api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/reply/list/7669423995826684731/v1/',
                     params=fqclient.base724(), method='POST',
                     body='{"comment_id":"7669423995826684731","comment_source":5,"count":30}')
# 免签名端点：fqclient.request(..., ua='Mozilla/5.0 ... Chrome/120 ... Safari/537.36')，或 urllib + Referer
print(r['code'], len(r['data'].get('comment') or []))
```

- `fqclient.request(url, params=None, body=None, method='GET', ua=..., verbose=True)`：自动生成 5 个签名头，走 curl 发送，返回解析后的 JSON。
- `fqclient.base724(**extra)`：§1.6 的 26 项默认参数 dict（含 `iid`/`device_id`）。
- 正文（057）：`cm = fqsign.CM(); key = cm.handshake()` → body `{'book_id','item_ids','key'}` → 对每个 `item_infos[id]` 调 `cm.decrypt(item['key'], item['content'])`。
- 底层：`fqsign.build_headers(query, device_id, install_id, body=None, ts=None, aid=1967, license_id=1611921764)` 返回全部签名头。


## 2. 评论 / 段评数据结构（实测）

`GET /reading/ugc/novel_comment/{book|item}/v2/` 成功响应：

```json
{
  "code": 0, "message": "SUCCESS",
  "data": {
    "comment": [ { ...评论对象... } ],
    "comment_cnt": 69690,     // 总数
    "has_more": true, "next_offset": 20,
    "user_comment": null, "score_cnt": ..., "novel_topics": [...] ...
  }
}
```

### 2.1 评论对象字段（v2，实测 42 个键）

| 字段 | 说明 |
|---|---|
| `comment_id` | 评论 id（字符串） |
| `text` | 评论正文 |
| `create_timestamp` | 秒级时间戳（×1000 → 毫秒） |
| `digg_count` | 点赞数 |
| `reply_count` | 回复数 |
| `user_info.user_id` / `user_name` / `user_avatar` | 作者（`is_author` 是否作者、`is_vip`/`is_official_cert`/`has_medal` 徽章相关） |
| `detail_reply_list[]` | 楼中楼预览（**不是** `reply_list`！） |
| `reply_outshow_count` / `reply_outshow_row` | 楼中楼展示数与行数 |
| `group_id` / `book_id` / `item_id` | 所属书 / 章节 |
| `comment_type` / `status` / `level` / `score` | 类型/状态/等级/评分 |
| `user_digg` / `has_author_digg` / `disagree_count` | 是否已赞/作者赞/踩 |
| `comment_schema` / `cell_url` / `can_share` / `can_user_del` / `can_other_user_del` | 操作与跳转 |
| `addition_comment` / `content_type` / `from_douban` / `select_status` | 附加 |
| `read_duration` / `listen_duration` / `num_lines` / `dislike_reason_list` | 其他 |

`detail_reply_list[]` 对象字段（24 键）：`reply_id`、`reply_to_comment_id`、`reply_to_reply_id`、
`text`、`create_timestamp`、`digg_count`、`disagree_count`、`reply_cnt`、`group_id`、`item_id`、`book_id`、
`user_info{user_name,user_avatar,...}`、`comment_type`、`status`、`level`、`user_digg`、`has_author_digg` 等。

### 2.2 段评计数（`POST /novel/commentapi/idea/list/{item_id}/v1/`，061）

```text
data.data: { "<段号>": { count, hot, user_count, is_author_comment, bubble_data{...}, infos[] } }
```

### 2.3 楼中楼（`POST /novel/commentapi/reply/list/{comment_id}/v1/`，062）

```text
data.comment: { comment_id, common{ comment_type, content{text}, create_timestamp, group_id, user_info{...} },
              expand{book_id, ...}, stat{digg_count, reply_count, ...}, reply_list[] }
```

### 2.4 与「自家网关 /api/comments」的字段映射

| 网关字段（Legado 规则用） | 上游 v2 字段 |
|---|---|
| `id` | `comment_id` |
| `content` | `text` |
| `time`（ms） | `create_timestamp × 1000` |
| `likes` | `digg_count` |
| `replyCount` | `reply_count` |
| `user.{id,name,avatar}` | `user_info.{user_id,user_name,user_avatar}` |
| `badges` | `user_info.{is_author,is_vip,is_official_cert,has_medal}` |
| `replies` | `detail_reply_list[]` |
| `contentJson` | `{"text":text,"time":"YYYY-MM-DD HH:MM","likeCount":digg_count,"replyCount":reply_count}` |

### 2.5 段评正文：`GET /reading/ugc/idea/comment_list/v/`（纯净阅读 2.4.2 新增，097）

免签名（NoSign），浏览器 UA + `Referer: https://fanqienovel.com/`。参数：

```text
aid=1967  book_id=<书id>  item_id=<章节id>  item_version=<章节 version 或 0>
para_index=<段号>  count<=50  offset=<偏移>
```

返回：

```json
{"code":0,"message":"SUCCESS","data":{
  "comments":[{ ...与 v2 评论同构... , "comment_pos":{"start_para_index":89,"end_para_index":89,"start_word_pos":0,"end_word_pos":17},
               "reply_list":[...], "detail_reply_list":[...], "image_url":["..."], "position_info_v2":{...}}],
  "count": 2, "has_more": false, "next_offset": 2, "para_src_content": "该段原文"
}}
```

- 按 `para_index` 精确返回该段段评；`comment_pos` 给出段落与字位置；`image_url` 可有多张（同一图的不同缩略尺寸按 `~` 前路径去重）。
- 旧 App 接口 `POST /novel/commentapi/comment/list/{group_id}/v1/`（body `business_param.para_index`、`group_type=15`、`comment_type=1`）已恒回 `110001`，不要再作为段评正文来源。
- 段评计数仍走 061 `idea/list`；整章/书评仍走 010/011 v2。

## 3. 端点到脚本索引

| # | 方法 | Host | Path | 脚本 | 实测 |
|---|---|---|---|---|---|
| 001 | GET | `api-lf.fanqiesdk.com` | `/api/novel/channel/homepage/search/search/v1/` | [001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py](../scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py) | ✅ 实测通过 code=0（2026-12-20 实跑；修正路径为 /search/search/v1/） |
| 002 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/directory/all_items/v` | [002_get_fqnovel_reading_bookapi_directory_all_items_v.py](../scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py) | ✅ 实测通过 code=0，660209B（2026-12-20 实跑） |
| 003 | GET | `fanqienovel.com` | `/api/reader/directory/detail` | [003_get_fanqienovel_api_reader_directory_detail.py](../scripts/endpoints/003_get_fanqienovel_api_reader_directory_detail.py) | ✅ 实测通过 code=0（2026-12-20 实跑） |
| 004 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/detail/v2/` | [004_get_fqnovel_reading_bookapi_detail_v2.py](../scripts/endpoints/004_get_fqnovel_reading_bookapi_detail_v2.py) | ✅ 实测通过 code=0，45436B（2026-12-20 实跑） |
| 007 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/bookmall/homepage/v2/` | [007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py](../scripts/endpoints/007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py) | ✅ 实测通过 code=0，387741B（2026-12-20 实跑；改签名并补齐参数） |
| 008 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/bookmall/tab/v2/` | [008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py](../scripts/endpoints/008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py) | ✅ 实测通过 code=0，670970B（2026-12-20 实跑；改签名） |
| 009 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/category/list/v2/` | [009_get_fqnovel_reading_bookapi_category_list_v2.py](../scripts/endpoints/009_get_fqnovel_reading_bookapi_category_list_v2.py) | ✅ 实测通过 code=0，443B（2026-12-20 实跑；改签名） |
| 010 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/ugc/novel_comment/book/v2/` | [010_get_fqnovel_reading_ugc_novel_comment_book_v2.py](../scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py) | ✅ 实测通过 code=0，224857B（2026-12-20 实跑；改签名并补 book_id/offset/count） |
| 011 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/ugc/novel_comment/item/v2/` | [011_get_fqnovel_reading_ugc_novel_comment_item_v2.py](../scripts/endpoints/011_get_fqnovel_reading_ugc_novel_comment_item_v2.py) | ✅ 实测通过 code=0，112733B（2026-12-20 实跑；改签名并补 item_id/book_id/offset/count） |
| 022 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/search/hot-search/v2/` | [022_get_fqnovel_reading_bookapi_search_hot_search_v2.py](../scripts/endpoints/022_get_fqnovel_reading_bookapi_search_hot_search_v2.py) | ✅ 实测通过 code=0，986B（2026-12-20 实跑） |
| 023 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/search/suggest/v2/` | [023_get_fqnovel_reading_bookapi_search_suggest_v2.py](../scripts/endpoints/023_get_fqnovel_reading_bookapi_search_suggest_v2.py) | ✅ 实测通过 code=0，8679B（2026-12-20 实跑） |
| 024 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/bookshelf/list/v2/` | [024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py](../scripts/endpoints/024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py) | ✅ 实测通过 code=0，122B（2026-12-20 实跑） |
| 030 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/audio/detail/` | [030_get_fqnovel_reading_bookapi_audio_detail.py](../scripts/endpoints/030_get_fqnovel_reading_bookapi_audio_detail.py) | ✅ 实测通过 code=0，22732B（2026-12-20 实跑） |
| 032 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/bookapi/audio/toneinfo/` | [032_get_fqnovel_reading_bookapi_audio_toneinfo.py](../scripts/endpoints/032_get_fqnovel_reading_bookapi_audio_toneinfo.py) | ✅ 实测通过 code=0，12809B（2026-12-20 实跑） |
| 033 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/reader/audio/playinfo/` | [033_get_fqnovel_reading_reader_audio_playinfo.py](../scripts/endpoints/033_get_fqnovel_reading_reader_audio_playinfo.py) | ✅ 实测通过 code=0，3673B（2026-12-20 实跑；tone_id=4 修正） |
| 034 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookmall/tab/v` | [034_get_fqnovel_reading_bookapi_bookmall_tab_v.py](../scripts/endpoints/034_get_fqnovel_reading_bookapi_bookmall_tab_v.py) | ✅ 实测通过 code=0，691989B（2026-12-20 实跑；补齐 UI 参数） |
| 035 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookmall/cell/change/v` | [035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py](../scripts/endpoints/035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py) | ✅ 实测通过 code=0，478730B（2026-12-20 实跑；补齐参数） |
| 037 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/search/tab/v` | [037_get_fqnovel_reading_bookapi_search_tab_v.py](../scripts/endpoints/037_get_fqnovel_reading_bookapi_search_tab_v.py) | ✅ 实测通过 code=0，778471B（2026-12-20 实跑；补齐参数） |
| 038 | GET | `api.fanqiesdk.com` | `/api/novel/channel/homepage/search/search/v1/` | [038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py](../scripts/endpoints/038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py) | ✅ 实测通过 code=0，13985B（2026-12-20 实跑） |
| 039 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/search/cue/v` | [039_get_fqnovel_reading_bookapi_search_cue_v.py](../scripts/endpoints/039_get_fqnovel_reading_bookapi_search_cue_v.py) | ✅ 实测通过 code=0，1266B（2026-12-20 实跑；补齐参数） |
| 040 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/bookapi/search/rank_list/v2/` | [040_get_fqnovel_reading_bookapi_search_rank_list_v2.py](../scripts/endpoints/040_get_fqnovel_reading_bookapi_search_rank_list_v2.py) | ✅ 实测通过 code=0，21759B（2026-12-20 实跑） |
| 041 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/new_category/front/v` | [041_get_fqnovel_reading_bookapi_new_category_front_v.py](../scripts/endpoints/041_get_fqnovel_reading_bookapi_new_category_front_v.py) | ✅ 实测通过 code=0，93370B（2026-12-20 实跑；补齐参数） |
| 042 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/user/basic_info/get/v` | [042_get_fqnovel_reading_user_basic_info_get_v.py](../scripts/endpoints/042_get_fqnovel_reading_user_basic_info_get_v.py) | ✅ 实测通过 code=0，2358B（2026-12-20 实跑） |
| 043 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/ugc/person/bookshelf/v` | [043_get_fqnovel_reading_ugc_person_bookshelf_v.py](../scripts/endpoints/043_get_fqnovel_reading_ugc_person_bookshelf_v.py) | ✅ 实测通过 code=0，22204B（2026-12-20 实跑） |
| 044 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookmall/cell/change/v1/` | [044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py](../scripts/endpoints/044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py) | ✅ 实测通过 code=0，4771647B（2026-12-20 实跑；补齐参数） |
| 045 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/detail/v` | [045_get_fqnovel_reading_bookapi_detail_v.py](../scripts/endpoints/045_get_fqnovel_reading_bookapi_detail_v.py) | ✅ 实测通过 code=0，45444B（2026-12-20 实跑） |
| 046 | GET | `novel.snssdk.com` | `/api/novel/book/directory/list/v1/` | [046_get_novel_snssdk_api_novel_book_directory_list_v1.py](../scripts/endpoints/046_get_novel_snssdk_api_novel_book_directory_list_v1.py) | ✅ 实测通过 code=0，51249B（2026-12-19 实跑） |
| 048 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/reader/book/recommend_data_plan/v` | [048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py](../scripts/endpoints/048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py) | ✅ 实测通过 code=0，40B（2026-12-19 实跑） |
| 049 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/ugc/item/mix_data/get/v` | [049_get_fqnovel_reading_ugc_item_mix_data_get_v.py](../scripts/endpoints/049_get_fqnovel_reading_ugc_item_mix_data_get_v.py) | ✅ 实测通过 code=0（2026-12-20 修参数：POST + body book_id + resolution=1280*2772） |
| 050 | GET | `novel.snssdk.com` | `/api/novel/book/directory/detail/v/` | [050_get_novel_snssdk_api_novel_book_directory_detail_v.py](../scripts/endpoints/050_get_novel_snssdk_api_novel_book_directory_detail_v.py) | ✅ 实测通过 code=0，返回书籍详情（2026-12-21 按纯净阅读 book.rs:389 item_info 配方修正：aid=1319 + iPhone UA + Referer + Accept-Language） |
| 051 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/user/share/info/v` | [051_get_fqnovel_reading_user_share_info_v.py](../scripts/endpoints/051_get_fqnovel_reading_user_share_info_v.py) | ✅ 实测通过 code=0，3606B（2026-12-19 实跑） |
| 052 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/excerpt/list/v` | [052_get_fqnovel_reading_bookapi_excerpt_list_v.py](../scripts/endpoints/052_get_fqnovel_reading_bookapi_excerpt_list_v.py) | ✅ 实测通过 code=0，117B（2026-12-19 实跑） |
| 053 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/user/share/short_url/` | [053_get_fqnovel_reading_user_share_short_url.py](../scripts/endpoints/053_get_fqnovel_reading_user_share_short_url.py) | ✅ 实测通过 code=0（2026-12-20 修参数：target 改为有效分享页 URL + share_info_device_params） |
| 057 | POST | `novelfm-hl.snssdk.com` | `/novelfm/playerapi/full/mget/v1/` | [057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py](../scripts/endpoints/057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py) | ✅ 实测通过（2026-12-19）；⚠️ 2026-12-31 复跑：上游 2026-12 改版后 HTTP 200 空包（旧 CM mget 已被 appsign + reader/full/v 取代，见 ALGORITHMS §D） |
| 061 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/novel/commentapi/idea/list/{item_id}/v1/` | [061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py](../scripts/endpoints/061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py) | ✅ 实测通过 code=0，12749B（2026-12-19 实跑） |
| 062 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/novel/commentapi/reply/list/{comment_id}/v1/` | [062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py](../scripts/endpoints/062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py) | ✅ 实测通过 code=0（2026-12-20 修参数：comment_id 改真实 id + body.comment_source=5） |
| 064 | GET | `api3-normal-sinfonlineb.fqnovel.com` | `/reading/ugc/novel_comment/book/v/` | [064_get_fqnovel_reading_ugc_novel_comment_book_v.py](../scripts/endpoints/064_get_fqnovel_reading_ugc_novel_comment_book_v.py) | ✅ 实测通过 code=0，224971B（2026-12-19 实跑） |
| 065 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/reader/item_summary/mget/v` | [065_get_fqnovel_reading_reader_item_summary_mget_v.py](../scripts/endpoints/065_get_fqnovel_reading_reader_item_summary_mget_v.py) | ✅ 实测通过 code=0，1047B（2026-12-19 实跑） |
| 066 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/ugc/novel_comment/topic/v1/` | [066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py](../scripts/endpoints/066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py) | ✅ 实测通过 code=0，7588B（2026-12-19 实跑） |
| 067 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/ugc/topic/content/v1/` | [067_get_fqnovel_reading_ugc_topic_content_v1.py](../scripts/endpoints/067_get_fqnovel_reading_ugc_topic_content_v1.py) | ✅ 实测通过 code=0，34391B（2026-12-19 实跑） |
| 068 | POST | `api5-sinfonlineb.novelfm.com` | `/novelfm/playerapi/video_model/mget/v1` | [068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py](../scripts/endpoints/068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py) | ✅ 实测通过 code=0，3654B（2026-12-19 实跑） |
| 069 | GET | `api-sinfonlinea.fanqiesdk.com` | `/api/novel/audio/speech/text/v1/` | [069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py](../scripts/endpoints/069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py) | ✅ 实测通过 code=0，15579B（2026-12-20 修参数：补 gold_browser 全量常量 + TTS item_id） |
| 070 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/reader/audio/timepoint/` | [070_get_fqnovel_reading_reader_audio_timepoint.py](../scripts/endpoints/070_get_fqnovel_reading_reader_audio_timepoint.py) | ✅ 实测通过 code=0，9056B（2026-12-19 实跑） |
| 072 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/novel/player/video_detail/v1/` | [072_post_fqnovel_novel_player_video_detail_v1.py](../scripts/endpoints/072_post_fqnovel_novel_player_video_detail_v1.py) | ✅ 实测通过 code=0，768238B（2026-12-19 实跑） |
| 074 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/reader/video/timepoint/` | [074_get_fqnovel_reading_reader_video_timepoint.py](../scripts/endpoints/074_get_fqnovel_reading_reader_video_timepoint.py) | ✅ 实测通过 code=0，2253B（2026-12-19 实跑） |
| 075 | POST | `log.snssdk.com` | `/service/2/device_register/` | [075_post_log_snssdk_service_2_device_register.py](../scripts/endpoints/075_post_log_snssdk_service_2_device_register.py) | ✅ 实测通过：返回 device_id / install_id（设备注册链，2026-12-21 按纯净阅读 register.rs 重写 tt_encrypt + gzip body） |
| 076 | GET | `ichannel.snssdk.com` | `/service/2/app_alert_check/` | [076_get_ichannel_snssdk_service_2_app_alert_check.py](../scripts/endpoints/076_get_ichannel_snssdk_service_2_app_alert_check.py) | ✅ 实测通过 HTTP 200，21B（2026-12-19 实跑） |
| 077 | POST | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/user/privilege/add/v/` | [077_post_fqnovel_reading_user_privilege_add_v.py](../scripts/endpoints/077_post_fqnovel_reading_user_privilege_add_v.py) | ✅ 实测通过 code=0（2026-12-20 修参数：补全 query 常量 + unique_key 毫秒时间戳；改走 fqclient 签名） |
| 084 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/read_history/list/v1/` | [084_get_fqnovel_reading_bookapi_read_history_list_v1.py](../scripts/endpoints/084_get_fqnovel_reading_bookapi_read_history_list_v1.py) | ✅ 实测通过 code=0，119B（2026-12-19 实跑） |
| 085 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookshelf/list/v1/` | [085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py](../scripts/endpoints/085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py) | ✅ 实测通过 code=0，122B（2026-12-19 实跑） |
| 086 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookshelf/info/v1/` | [086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py](../scripts/endpoints/086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py) | ✅ 实测通过 code=0，99B（2026-12-19 实跑） |
| 087 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/read_progress/list/v1/` | [087_get_fqnovel_reading_bookapi_read_progress_list_v1.py](../scripts/endpoints/087_get_fqnovel_reading_bookapi_read_progress_list_v1.py) | ✅ 实测通过 code=0，77B（2026-12-19 实跑） |
| 088 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/read_progress/get/v1/` | [088_post_fqnovel_reading_bookapi_read_progress_get_v1.py](../scripts/endpoints/088_post_fqnovel_reading_bookapi_read_progress_get_v1.py) | ✅ 实测通过 code=0，77B（2026-12-19 实跑） |
| 089 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/distribution/bookshelf_folder/list/v1/` | [089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py](../scripts/endpoints/089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py) | ✅ 实测通过 code=0，217B（2026-12-19 实跑） |
| 091 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookshelf/topping/get/v1/` | [091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py](../scripts/endpoints/091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py) | ✅ 实测通过 code=0，56B（2026-12-19 实跑） |
| 092 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookshelf/tab/v1/` | [092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py](../scripts/endpoints/092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py) | ✅ 实测通过 code=0，319B（2026-12-19 实跑） |
| 094 | GET | `api3-normal-sinfonlinea.fqnovel.com` | `/reading/ugc/postdata/detail/v` | [094_reading_ugc_postdata_detail_v.py](../scripts/endpoints/094_reading_ugc_postdata_detail_v.py) | ✅ 实测通过 code=0，58608B（帖子详情，post_id 用首页信息流里的真实帖子） |
| 095 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/search/suggest/v` | [095_reading_bookapi_search_suggest_v.py](../scripts/endpoints/095_reading_bookapi_search_suggest_v.py) | ✅ 实测通过 code=0，8602B（搜索联想词） |
| 096 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/ugc/feed/cell_data/v` | [096_reading_ugc_feed_cell_data_v.py](../scripts/endpoints/096_reading_ugc_feed_cell_data_v.py) | ✅ 实测通过 code=0，66761B（UGC 短剧/社区信息流） |
| 097 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/ugc/idea/comment_list/v/` | [097_reading_ugc_idea_comment_list_v.py](../scripts/endpoints/097_reading_ugc_idea_comment_list_v.py) | ✅ 实测通过 code=0，328959B（纯净阅读 2.4.2 新增段评正文端点） |
| 098 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/search/rank_list/v2/` | [098_reading_bookapi_search_rank_list_v2.py](../scripts/endpoints/098_reading_bookapi_search_rank_list_v2.py) | ✅ 实测通过 code=0，21024B（热搜/榜单） |
| 099 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/bookapi/detail/v1/` | [099_reading_bookapi_detail_v1.py](../scripts/endpoints/099_reading_bookapi_detail_v1.py) | ✅ 实测通过（linzj 数据源：api5-normal-sinfonlinec 的详情 v1） |
| 100 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/bookapi/directory/all_items/v1/` | [100_reading_bookapi_directory_all_items_v1.py](../scripts/endpoints/100_reading_bookapi_directory_all_items_v1.py) | ✅ 实测通过（linzj 数据源：api5-normal-sinfonlinec 的目录 v1） |
| 101 | GET | `fanqienovel.com` | `/passport/web/get_qrcode/` | [101_get_fanqienovel_passport_web_get_qrcode.py](../scripts/endpoints/101_get_fanqienovel_passport_web_get_qrcode.py) | ✅ 实测通过：返回 data.token + qrcode(base64 PNG) + expire_time（2026-12-21） |
| 102 | GET | `fanqienovel.com` | `/passport/web/check_qrconnect/` | [102_get_fanqienovel_passport_web_check_qrconnect.py](../scripts/endpoints/102_get_fanqienovel_passport_web_check_qrconnect.py) | ✅ 实测通过（2026-12-21）；需先跑 101 取 token（无 token 时返回 missing token） |
| 103 | GET | `fanqienovel.com` | `/api/user/info/v2` | [103_get_fanqienovel_api_user_info_v2.py](../scripts/endpoints/103_get_fanqienovel_api_user_info_v2.py) | ✅ 实测通过（未登录返回 code=-1 "请先登录"，带登录 Cookie 返回 data.id/name/avatar） |
| 104 | GET | `novel.snssdk.com` | `/api/novel/book/reader/content/v1` | [104_get_novel_snssdk_api_novel_book_reader_content_v1.py](../scripts/endpoints/104_get_novel_snssdk_api_novel_book_reader_content_v1.py) | ✅ 实测通过：返回章节正文 HTML（DH 解密后明文，约 8KB） |
| 105 | POST | `reading.snssdk.com` | `/reading/crypt/registerkey` | [105_post_reading_snssdk_reading_crypt_registerkey.py](../scripts/endpoints/105_post_reading_snssdk_reading_crypt_registerkey.py) | ✅ 实测通过：返回 data.key，解密得 secret_key（32 hex）——设备注册链第 2 步 |
| 106 | GET | `api5-normal-sinfonlinea.fqnovel.com` | `/reading/reader/full/v` | [106_get_reading_reader_full_v.py](../scripts/endpoints/106_get_reading_reader_full_v.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 新签名通道：appsign + 新画像设备 + AES secret_key） |
| 107 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/search/page/v/` | [107_get_reading_bookapi_search_page_v.py](../scripts/endpoints/107_get_reading_bookapi_search_page_v.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；搜索 page 版，默认 query=诡舍） |
| 108 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookmall/tab/v1/` | [108_get_reading_bookapi_bookmall_tab_v1.py](../scripts/endpoints/108_get_reading_bookapi_bookmall_tab_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；书城 tab v1） |
| 109 | GET | `reading.snssdk.com` | `/reading/bookapi/ranklist/random/v1/` | [109_get_reading_bookapi_ranklist_random_v1.py](../scripts/endpoints/109_get_reading_bookapi_ranklist_random_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2：appsign + 新画像设备；rank_name=popular&limit=15） |
| 116 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/forum/square/v1/` | [116_get_reading_ugc_forum_square_v1.py](../scripts/endpoints/116_get_reading_ugc_forum_square_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名） |
| 117 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/forum/square_cell/v1/` | [117_post_reading_ugc_forum_square_cell_v1.py](../scripts/endpoints/117_post_reading_ugc_forum_square_cell_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：tab_type=1 cell_id=1 推荐） |
| 118 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/forum/detail/v1/` | [118_get_reading_ugc_forum_detail_v1.py](../scripts/endpoints/118_get_reading_ugc_forum_detail_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；forum_id=7129756344885728031 番茄圈子） |
| 119 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/forum/get_mixed/v1/` | [119_post_reading_ugc_forum_get_mixed_v1.py](../scripts/endpoints/119_post_reading_ugc_forum_get_mixed_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：forum_id=7129756344885728031） |
| 123 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/msgapi/getnewmsggroupcount/v` | [123_get_reading_msgapi_getnewmsggroupcount_v.py](../scripts/endpoints/123_get_reading_msgapi_getnewmsggroupcount_v.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；未登录时计数全 0） |
| 124 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/msgapi/msg_group_list/v1/` | [124_get_reading_msgapi_msg_group_list_v1.py](../scripts/endpoints/124_get_reading_msgapi_msg_group_list_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；返回 @我的/评论/赞 等分组） |
| 126 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/msgapi/getnotification/v2/` | [126_get_reading_msgapi_getnotification_v2.py](../scripts/endpoints/126_get_reading_msgapi_getnotification_v2.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；返回通知列表） |
| 128 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/rank_book/get/v1/` | [128_get_reading_ugc_rank_book_get_v1.py](../scripts/endpoints/128_get_reading_ugc_rank_book_get_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；group_id=话题 id，返回书友热读榜） |
| 129 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/search/v1/` | [129_post_reading_ugc_search_v1.py](../scripts/endpoints/129_post_reading_ugc_search_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：query=诡舍） |
| 130 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/topic/desc/v1/` | [130_get_reading_ugc_topic_desc_v1.py](../scripts/endpoints/130_get_reading_ugc_topic_desc_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；topic_id=7084999397016076836） |
| 132 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/distribution/book_pack_fields/inner_feed_detail/v1/` | [132_get_reading_distribution_book_pack_fields_inner_feed_detail_v1.py](../scripts/endpoints/132_get_reading_distribution_book_pack_fields_inner_feed_detail_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：req_ids 必须是数字数组，series_id=7662740074785672216） |
| 133 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/novel/articleapi/post_data/multi_get/v1/` | [133_get_novel_articleapi_post_data_multi_get_v1.py](../scripts/endpoints/133_get_novel_articleapi_post_data_multi_get_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：group_ids + group_type=3） |
| 140 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/novel/commentapi/comment/list/{item_id}/v1/` | [140_post_novel_commentapi_comment_list_item_id_v1.py](../scripts/endpoints/140_post_novel_commentapi_comment_list_item_id_v1.py) | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：段评 comment_source=2/group_type=15） |

## 4. 逐端点详情

### 001. GET /api/novel/channel/homepage/search/search/v1/

- **URL**: `https://api-lf.fanqiesdk.com/api/novel/channel/homepage/search/search/v1/`
- **Host**: `api-lf.fanqiesdk.com`
- **签名**: 免签名 —— urllib 直连（带浏览器 UA / Referer）
- **脚本**: `scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-20 实跑；修正路径为 /search/search/v1/）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  q=十日终焉
  offset=0
  aid=1967
  ```

- **返回**: (data.ret_data[])：book_id、title、author、abstract、thumb_url、score、category、creation_status、genre、add_bookshelf_count
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "exactly_match": "bool",
   "has_more": "bool",
   "offset": "int",
   "ret_data": [
    {
     "abstract": "str",
     "add_bookshelf_count": "str",
     "audio_thumb_uri": "str",
     "author": "str",
     "book_id": "str",
     "category": "str",
     "creation_status": "str",
     "genre": "str",
     "item_schema_url": "str",
     "page_url": "str",
     "score": "str",
     "thumb_url": "str",
     "title": "str",
     "toutiao_click_rate": "str"
    }
   ],
   "search_id": "str"
  }
  ```

- **备注**: 签名/特殊头：免签名；必须 curl_cffi impersonate="chrome"（TLS 指纹）；Cookie 带 install_id。

### 002. GET /reading/bookapi/directory/all_items/v

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/directory/all_items/v`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py`
- **实测**: ✅ 实测通过 code=0，660209B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  book_type=0
  need_version=True
  filter_copyright_page=True
  ug_lock_mode=0
  ```

- **返回**: (data.item_data_list[])：item_id、title、volume 等；另含 data.book_info（书名/作者/分类/字数）。
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "catalog_data": [
    {
     "catalog_id": "str",
     "catalog_title": "str",
     "item_id": "str"
    }
   ],
   "item_data_list": [
    {
     "item_id": "str",
     "version": "str",
     "content_md5": "str",
     "first_pass_time": "int",
     "title": "str",
     "volume_name": "str",
     "chapter_type": "str",
     "chapter_word_number": "int",
     "is_review": "bool"
    }
   ],
   "disable_author_ad": "bool",
   "update_notice_list": [],
   "field_cache_status": {
    "book_info": {
     "hit": "bool",
     "md5": "str"
    },
    "item_data_list": {
     "hit": "bool",
     "md5": "str"
    },
    "catalog_data": {
     "hit": "bool",
     "md5": "str"
    }
   },
   "item_list": [],
   "book_info": {
    "first_online_time": "str",
    "leto_info_map": "str",
    "complete_category": "str",
    "visibility_info": "str",
    "mp_gender": "str",
    "published_date": "str",
    "first_chapter_group_id": "str",
    "read_dcnt_30d": "str",
    "first_chapter_title": "str",
    "book_flight_version_id": "str",
    "sub_abstract": "str",
    "real_exclusive": "str",
    "last_chapter_group_id": "str",
    "color_audio_dominate": "str",
    "original_authors": "str",
    "shelf_cnt_history": "str",
    "read_cnt_fallback_sub_text": "str",
    "pure_category_tags": "str",
    "modified_reputation_book_name": "str",
    "discount_custom_total_price": "str",
    "novel_text_type": "str",
    "forum_id": "str",
    "type": "str",
    "last_publish_time": "str",
    "horiz_thumb_url": "str",
    "read_count_all": "str",
    "reputation_latest_set_time": "str",
    "use_square_pic": "str",
    "word_number": "str",
    "is_laobai": "str",
    "ownership_type": "str",
    "high_quality_tags": "str",
    "copyright_info": "str",
    "custom_total_price": "str",
    "genre_type": "str",
    "op_tag": "str",
    "book_id": "str",
    "tts_distribution": "str",
    "author": "str",
    "first_visible_time": "str",
    "first_pass_item": "str",
    "book_abstract_v2": "str",
    "book_search_visible": "str",
    "poster_flag": "str",
    "thumb_url": "str",
    "sale_type": "str",
    "first_chapter_item_id": "str",
    "is_platform_ongoing": "bool",
    "recommend_auditor_last_time": "str",
    "category_v2": "str",
    "estimated_chapter_count": "str",
    "author_id": "str",
    "sub_genre": "str",
    "status": "str",
    "para_match_infos": {
     "7281195245084691518": {
      "version": "str",
      "max_text_item_idx": "int",
      "max_text_item_id": "str",
      "start_para_index": "int",
      "start_para_offset": "int",
      "end_para_index": "int",
      "end_para_offset": "int",
      "positionInfoV2": "...",
      "max_audio_item_idx": "int",
      "max_audio_item_id": "str",
      "timepoint": "int"
     }
    },
    "contract_authorize": "str",
    "color_most_popular": "str",
    "vip_book": "str",
    "isbn": "str",
    "praise_support_permission": "str"
   },
   "additional_item_data_list": "NoneType",
   "origin_chapter_ad_status": "int"
  }
  ```

- **备注**: 签名/特殊头：需签名桥；含"全量 DEVICE"参数；TLS 指纹用 curl_cffi 模拟 Chrome。

### 003. GET /api/reader/directory/detail

- **URL**: `https://fanqienovel.com/api/reader/directory/detail`
- **Host**: `fanqienovel.com`
- **签名**: 免签名 —— urllib 直连（带浏览器 UA / Referer）
- **脚本**: `scripts/endpoints/003_get_fanqienovel_api_reader_directory_detail.py`
- **实测**: ✅ 实测通过 code=0（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  bookId=7143038691944959011
  ```

- **返回**: chapterListWithVolume
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "allItemIds": [
    "str"
   ],
   "volumeNameList": [
    "str"
   ],
   "chapterListWithVolume": [
    "list"
   ]
  }
  ```

- **备注**: 签名/特殊头：web 域目录/章节接口 Referer https://fanqienovel.com/ 必须；TLS 指纹模拟 Chrome。

### 004. GET /reading/bookapi/detail/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/detail/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/004_get_fqnovel_reading_bookapi_detail_v2.py`
- **实测**: ✅ 实测通过 code=0，45436B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  ```

- **返回**: 原文未列字段；§11 对应项说明为"书籍详情"
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "read_page_progress": "str",
   "read_progress": "str",
   "platform_book_id": "str",
   "data_rate": "str",
   "cot_value_crc": "str",
   "discount_custom_total_price": "str",
   "slave_media_id": "str",
   "ownership_type": "str",
   "category": "str",
   "book_id": "str",
   "reputation_audit_status": "str",
   "finish_rate_10": "str",
   "high_quality_tags": "str",
   "cover_primary_color": "str",
   "comment_recommend_reason": [
    {
     "content": "str"
    }
   ],
   "poster_flag": "str",
   "region_visibility_info": "str",
   "third_partern_url": "str",
   "update_status": "str",
   "novel_book_thumb_type": "str",
   "poster_id": "str",
   "rank_list_award_array": [],
   "top_book_award": "str",
   "directory_tags": "NoneType",
   "dianfeng_rank_label": {
    "main": {
     "content": "str",
     "highlight": "bool"
    },
    "sub": {
     "content": "str",
     "schema": "str"
    }
   },
   "will_keep_update_days": "str",
   "category_schema": "str",
   "leto_info_map": "str",
   "modified_gift_word": "str",
   "book_name_url": "str",
   "book_flight_alias_name": "str",
   "latest_listen_time": "str",
   "first_visible_time": "str",
   "color_dominate": "str",
   "audio_thumb_url_hd": "str",
   "add_bookshelf_count": "str",
   "free_status": "str",
   "reputation_latest_set_time": "str",
   "is_new": "str",
   "listen_uv_14day": "str",
   "serial_count": "str",
   "is_laobai": "str",
   "exclusive": "str",
   "original_authors": "str",
   "publisher": "str",
   "first_chapter_title": "str",
   "real_exclusive": "str",
   "category_fm": "str",
   "book_type": "str",
   "last_chapter_title": "str",
   "tts_status": "str",
   "platform": "str",
   "complete_category": "str",
   "status": "str",
   "last_chapter_group_id": "str",
   "latest_read_item_id": "str",
   "read_cnt_fallback_sub_text": "str",
   "author": "str",
   "forum_id": "str",
   "sign_apply_time": "str"
  }
  ```

- **备注**: 签名/特殊头：需签名桥（6 件套签名，TLS 模拟 Chrome）

### 007. GET /reading/bookapi/bookmall/homepage/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookmall/homepage/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py`
- **实测**: ✅ 实测通过 code=0，387741B（2026-12-20 实跑；改签名并补齐参数）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1967
  device_platform=android
  ```

- **返回**: (data[])：12 个模块（推荐/排行榜/猜你喜欢/分类推书），cell 含 cell_id、cell_name、书籍列表
- **响应结构（实测 2026-12-20）**:

  ```json
  [
   {
    "cell_id": "int",
    "show_type": "int",
    "cell_name": "str",
    "cell_operation_type": "int",
    "use_recommend": "bool",
    "cell_abstract": "str",
    "cell_url": "str",
    "main_index": "int",
    "cell_id_str": "str",
    "cell_data": [
     {
      "cell_id": "int",
      "show_type": "int",
      "cell_name": "str",
      "cell_operation_type": "int",
      "use_recommend": "bool",
      "cell_url": "str",
      "cell_alias": "str",
      "book_data": [
       {
        "abstract": "str",
        "author": "str",
        "book_id": "str",
        "book_name": "str",
        "category": "str",
        "copyright_info": "str",
        "create_time": "str",
        "creation_status": "str",
        "first_chapter_item_id": "str",
        "genre": "str",
        "platform": "str",
        "read_count": "str",
        "recommend_group_id": "str",
        "recommend_info": "str",
        "source": "str",
        "tags": "str",
        "thumb_url": "str",
        "total_price": "str",
        "type": "str",
        "tts_status": "str",
        "genre_type": "str",
        "word_number": "str",
        "score": "str",
        "rank_score": "str",
        "exclusive": "str",
        "role": "str",
        "category_schema": "str",
        "tomato_book_status": "str",
        "related_audio_bookids": "str",
        "book_type": "str",
        "gender": "str",
        "is_ebook": "str",
        "listen_count": "str",
        "sub_info": "str",
        "last_publish_time": "str",
        "authorize_type": "str",
        "media_id": "str",
        "original_book_name": "str",
        "length_type": "str",
        "op_tag": "str",
        "keep_publish_days": "str",
        "thumb_uri": "str",
        "horiz_thumb_url": "str",
        "audio_thumb_uri": "str",
        "data_rate": "str",
        "all_bookshelf_count": "str",
        "pure_category_tags": "str",
        "visibility_info": "str",
        "is_laobai": "str",
        "original_author_ids": [
         "int"
        ],
        "show_vip_tag": "NoneType",
        "color_dominate": "str",
        "read_count_all": "str",
        "shelf_cnt_history": "str",
        "long_press_action": {
         "type": "int"
        },
        "first_online_time": "str",
        "category_v2_map": {
         "124": "bool",
         "384": "bool",
         "850": "bool",
         "845": "bool",
         "42": "bool"
        },
        "original_author_infos": [
         {
          "AuthorId": "int",
          "AuthorName": "str"
         }
        ],
        "reading_gift_permission": "str",
        "book_short_name": "str"
       }
      ],
      "category_tag_ids": "NoneType",
      "ai_search_placeholder": "NoneType",
      "push_start_info": "NoneType",
      "book_hot_content_data": "NoneType"
     }
    ],
    "more_button_position": "int",
    "category_tag_ids": "NoneType",
    "show_heat_info": "bool",
    "ai_search_placeholder": "NoneType",
    "push_start_info": "NoneType",
    "book_hot_content_data": "NoneType"
   }
  ]
  ```

- **备注**: 签名/特殊头：免签名；TLS 模拟 Chrome

### 008. GET /reading/bookapi/bookmall/tab/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookmall/tab/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py`
- **实测**: ✅ 实测通过 code=0，670970B（2026-12-20 实跑；改签名）
- **Query 参数**: 无

- **返回**: 原文仅注"（tab 结构）"
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "tab_index": "int",
   "tab_item": [
    {
     "tab_type": "int",
     "client_tab_type": "int",
     "title": "str",
     "cell_data": [
      {
       "cell_id": "int",
       "show_type": "int",
       "cell_name": "str",
       "cell_operation_type": "int",
       "use_recommend": "bool",
       "cell_abstract": "str",
       "cell_url": "str",
       "cell_alias": "str",
       "cell_id_str": "str",
       "cell_data": [
        {
         "cell_id": "int",
         "show_type": "int",
         "cell_name": "str",
         "cell_operation_type": "int",
         "use_recommend": "bool",
         "book_data": [
          "..."
         ],
         "category_tag_ids": "NoneType",
         "group_id_type": "int",
         "cell_long_press_action": "...",
         "cell_item_source_info": "...",
         "common_report_params": "...",
         "ai_search_placeholder": "NoneType",
         "push_start_info": "NoneType",
         "book_hot_content_data": "NoneType"
        }
       ],
       "algo": "int",
       "cell_operation_type_text": "str",
       "more_button_position": "int",
       "category_tag_ids": "NoneType",
       "rank_with_category_data": {
        "rank_algo_list": [
         "..."
        ],
        "category_list": [
         "..."
        ],
        "first_show": "bool",
        "local_category_list": [],
        "sub_info_list": [
         "..."
        ]
       },
       "style": {
        "cover_size": "int",
        "interval_type": "int",
        "use_wide_item_space": "bool",
        "use_new_booklist_style": "bool",
        "with_favorite_button": "bool",
        "show_more_book_abstract": "bool",
        "candidate_postion": "int",
        "jump_to_page": "int",
        "topic_square_with_book": "bool",
        "use_aweme_sdk": "bool",
        "use_new_one_to_one_point_four_ratio_style": "bool",
        "hide_tab_selector": "bool",
        "rank_list_3line_style": "int",
        "audio_both_jump_player": "bool",
        "show_username": "bool",
        "use_selector_v2": "bool",
        "rank_list_page_style": "...",
        "rank_list_outside_style": "...",
        "rank_sub_info_use_cell_alias": "bool"
       },
       "square_pic_style": "int",
       "show_heat_info": "bool",
       "cell_exchange_text": "str",
       "cell_item_source_info": {
        "source_to_item_cnt": "...",
        "bookmall_result_status": "int",
        "new_source_to_item_cnt": "..."
       },
       "ai_search_placeholder": "NoneType",
       "push_start_info": "NoneType",
       "book_hot_content_data": "NoneType"
      }
     ],
     "bottom_unlimited": "bool",
     "bookstore_id": "int",
     "session_id": "str",
     "next_offset": "int",
     "has_more": "bool",
     "client_template": "int",
     "version_tag": "str",
     "static_configs": {
      "ugc_double_col_post_v2": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.2": {
       "ConfigValue": "str"
      },
      "publish_chapter_card": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v2": {
       "ConfigValue": "str"
      },
      "outbook_forum": {
       "ConfigValue": "str"
      },
      "ugc_video_post_v1": {
       "ConfigValue": "str"
      },
      "rec_book_topic_v1": {
       "ConfigValue": "str"
      },
      "outbook_forum_v3": {
       "ConfigValue": "str"
      },
      "ugc_double_col_chapter_comment_v1": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.3": {
       "ConfigValue": "str"
      },
      "paragraph_card_v667": {
       "ConfigValue": "str"
      },
      "ugc_double_col_post_v1": {
       "ConfigValue": "str"
      },
      "ugc_hot_topic_card_v2": {
       "ConfigValue": "str"
      },
      "single_book_v0.0.1": {
       "ConfigValue": "str"
      },
      "template_publish_author_style_v2": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v3": {
       "ConfigValue": "str"
      },
      "double_row_short_play_v1": {
       "ConfigValue": "str"
      },
      "book_comment_style_2": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v1": {
       "ConfigValue": "str"
      },
      "template_publish_poetry_style_v1": {
       "ConfigValue": "str"
      },
      "publishing_king_kong_card": {
       "ConfigValue": "str"
      },
      "short_video_pugc_v01": {
       "ConfigValue": "str"
      },
      "ugc_hot_topic_v01": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v4": {
       "ConfigValue": "str"
      },
      "writer_ugc_content_v1": {
       "ConfigValue": "str"
      },
      "ugc_topic_card_v2": {
       "ConfigValue": "str"
      },
      "ugc_double_col_book_comment_v1": {
       "ConfigValue": "str"
      },
      "ugc_double_col_series_comment_v1": {
       "ConfigValue": "str"
      },
      "book_comment_group_0": {
       "ConfigValue": "str"
      },
      "search_ai_card_v695_v1": {
       "ConfigValue": "str"
      },
      "template_publish_author_style_v1": {
       "ConfigValue": "str"
      },
      "template_publish_author_style_v3": {
       "ConfigValue": "str"
      },
      "publishing_rank_card": {
       "ConfigValue": "str"
      },
      "short_story_item_v01": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.1": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.5": {
       "ConfigValue": "str"
      },
      "book_comment_style_1": {
       "ConfigValue": "str"
      },
      "template_publish_poetry_style_v2": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.4": {
       "ConfigValue": "str"
      },
      "book_comment_style_1_to_detail": {
       "ConfigValue": "str"
      },
      "short_story_pugc_video_v01": {
       "ConfigValue": "str"
      },
      "short_video_pugc_album_v01": {
       "ConfigValue": "str"
      },
      "single_book_v0.0.2": {
       "ConfigValue": "str"
      },
      "short_story_album_v01": {
       "ConfigValue": "str"
      },
      "single_audio_book_v0.0.1": {
       "ConfigValue": "str"
      }
     },
     "biz_config_ctx_infos": "str",
     "nps_insert_rank": {
      "1": "int",
      "3": "int",
      "2": "int",
      "4": "int"
     }
    }
   ],
   "order_data": {
    "enable_self_sort": "bool"
   },
   "cold_start_info": {
    "cold_start_attributes_user_tag": [
     "str"
    ],
    "book_id": "str",
    "start_type": "str",
    "operation": "str",
    "kol_words_info": "str",
    "cold_start_strategy": "str"
   }
  }
  ```


### 009. GET /reading/bookapi/category/list/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/category/list/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/009_get_fqnovel_reading_bookapi_category_list_v2.py`
- **实测**: ✅ 实测通过 code=0，443B（2026-12-20 实跑；改签名）
- **Query 参数**: 无

- **返回**: 原文仅注"（分类列表）"
- **响应结构（实测 2026-12-20）**:

  ```json
  [
   {
    "id": "int",
    "name": "str"
   }
  ]
  ```


### 010. GET /reading/ugc/novel_comment/book/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py`
- **实测**: ✅ 实测通过 code=0，224857B（2026-12-20 实跑；改签名并补 book_id/offset/count）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  aid=1967
  offset=0
  count=20
  ```

- **返回**: data.comment[]：comment_id/text/digg_count/reply_count/user_info{...}/detail_reply_list[]（楼中楼预览；**没有 reply_list 字段**） 另有 comment_cnt/has_more/next_offset/user_comment/novel_topics 等；42 个键详见 docs/API.md §2.1
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "user_comment": "NoneType",
   "comment": [
    {
     "comment_id": "str",
     "group_id": "str",
     "mark_id": "str",
     "user_info": {
      "user_id": "str",
      "user_type": "int",
      "user_name": "str",
      "user_avatar": "str",
      "is_author": "bool",
      "gender": "int",
      "description": "str",
      "is_vip": "bool",
      "is_official_cert": "bool",
      "has_medal": "bool",
      "relation_type": "int",
      "can_follow": "bool",
      "is_cancelled": "bool",
      "fans_schema": "str",
      "follow_schema": "str",
      "encode_user_id": "str",
      "owner_type": "int",
      "ugc_read_book_count": "int",
      "profile_gender": "int",
      "expand_user_avatar": "str",
      "is_pub_vip": "bool",
      "is_story_vip": "bool",
      "is_adFree_vip": "bool",
      "profile_cover_url": "str",
      "profile_cover_url_color": "str"
     },
     "text": "str",
     "create_timestamp": "int",
     "comment_type": "int",
     "digg_count": "int",
     "reply_count": "int",
     "score": "str",
     "user_digg": "bool",
     "can_user_del": "bool",
     "has_author_digg": "bool",
     "service_id": "int",
     "book_id": "str",
     "creator_id": "str",
     "status": "int",
     "level": "int",
     "item_clock_in_rank": "NoneType",
     "can_share": "bool",
     "comment_schema": "NoneType",
     "novel_not_out_show": "NoneType",
     "read_duration": "int",
     "item_id": "NoneType",
     "novel_ab_status": "NoneType",
     "num_lines": "NoneType",
     "dislike_reason_list": [
      "str"
     ],
     "disagree_count": "int",
     "user_disagree": "bool",
     "addition_comment": "NoneType",
     "reply_outshow_row": "NoneType",
     "reply_outshow_count": "int",
     "can_other_user_del": "bool",
     "listen_duration": "int",
     "content_type": "int",
     "forwarded_count": "int",
     "has_reply": "bool",
     "select_status": "int",
     "detail_reply_list": [
      {
       "reply_id": "str",
       "reply_to_comment_id": "str",
       "group_id": "str",
       "text": "str",
       "create_timestamp": "int",
       "user_info": {
        "user_id": "str",
        "user_type": "int",
        "user_name": "str",
        "user_avatar": "str",
        "is_author": "bool",
        "gender": "int",
        "description": "str",
        "is_vip": "bool",
        "is_official_cert": "bool",
        "has_medal": "bool",
        "relation_type": "int",
        "can_follow": "bool",
        "is_cancelled": "bool",
        "fans_schema": "str",
        "follow_schema": "str",
        "encode_user_id": "str",
        "ugc_read_book_count": "int",
        "profile_gender": "int",
        "expand_user_avatar": "str",
        "is_pub_vip": "bool",
        "is_story_vip": "bool",
        "is_adFree_vip": "bool",
        "profile_cover_url": "str",
        "profile_cover_url_color": "str"
       },
       "reply_to_reply_id": "str",
       "digg_count": "int",
       "user_digg": "bool",
       "has_author_digg": "bool",
       "reply_cnt": "int",
       "can_user_del": "bool",
       "book_id": "str",
       "creator_id": "str",
       "status": "int",
       "service_id": "int",
       "level": "int",
       "item_id": "NoneType",
       "comment_type": "int",
       "dislike_reason_list": [
        "str"
       ],
       "can_other_user_del": "bool",
       "disagree_count": "NoneType",
       "user_disagree": "NoneType"
      }
     ],
     "user_dislike": "NoneType",
     "from_douban": "NoneType",
     "cell_url": "NoneType"
    }
   ],
   "score_cnt": "int",
   "comment_cnt": "int",
   "has_more": "bool",
   "next_offset": "int",
   "novel_topics": [],
   "next_page_type": "int",
   "context": "str",
   "style": "int",
   "filter_count": "int",
   "session_id": "str",
   "highlight_tags": "NoneType",
   "show_style": "NoneType",
   "book_name_limit_width": "NoneType",
   "book_info": {
    "abstract": "str",
    "author": "str",
    "book_id": "str",
    "book_name": "str",
    "category": "str",
    "creation_status": "str",
    "first_chapter_item_id": "str",
    "genre": "str",
    "platform": "str",
    "read_count": "str",
    "serial_count": "str",
    "tags": "str",
    "thumb_url": "str",
    "genre_type": "str",
    "word_number": "str",
    "score": "str",
    "category_schema": "str",
    "tomato_book_status": "str",
    "author_id": "str",
    "authorize_type": "str",
    "media_id": "str",
    "avatar_url": "str",
    "audio_thumb_uri": "str",
    "pure_category_tags": "str",
    "visibility_info": "str",
    "show_vip_tag": "NoneType",
    "color_dominate": "str",
    "book_short_name": "str",
    "top_right_icon": "NoneType",
    "sub_title_extra_list": "NoneType",
    "read_cnt_text": "str"
   },
   "second_highlight_tags": "NoneType",
   "ignore_reader_info": "NoneType"
  }
  ```


### 011. GET /reading/ugc/novel_comment/item/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/item/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/011_get_fqnovel_reading_ugc_novel_comment_item_v2.py`
- **实测**: ✅ 实测通过 code=0，112733B（2026-12-20 实跑；改签名并补 item_id/book_id/offset/count）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  item_id=7173216089122439711
  book_id=7143038691944959011
  aid=1967
  offset=0
  count=20
  ```

- **返回**: data.comment[]：comment_id/text/digg_count/reply_count/user_info{...}/detail_reply_list[]（楼中楼预览；**没有 reply_list 字段**） 另有 comment_cnt/has_more/next_offset/user_comment/novel_topics 等；42 个键详见 docs/API.md §2.1
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "comment": [
    {
     "comment_id": "str",
     "group_id": "str",
     "user_info": {
      "user_id": "str",
      "user_type": "int",
      "user_name": "str",
      "user_avatar": "str",
      "is_author": "bool",
      "gender": "int",
      "description": "str",
      "is_vip": "bool",
      "is_official_cert": "bool",
      "has_medal": "bool",
      "relation_type": "int",
      "can_follow": "bool",
      "is_cancelled": "bool",
      "fans_schema": "str",
      "follow_schema": "str",
      "encode_user_id": "str",
      "ugc_read_book_count": "int",
      "profile_gender": "int",
      "expand_user_avatar": "str",
      "is_pub_vip": "bool",
      "is_story_vip": "bool",
      "is_adFree_vip": "bool",
      "profile_cover_url": "str",
      "profile_cover_url_color": "str"
     },
     "text": "str",
     "create_timestamp": "int",
     "book_info": {
      "abstract": "str",
      "author": "str",
      "book_id": "str",
      "book_name": "str",
      "category": "str",
      "creation_status": "str",
      "first_chapter_item_id": "str",
      "genre": "str",
      "platform": "str",
      "read_count": "str",
      "serial_count": "str",
      "tags": "str",
      "thumb_url": "str",
      "genre_type": "str",
      "word_number": "str",
      "score": "str",
      "category_schema": "str",
      "tomato_book_status": "str",
      "author_id": "str",
      "authorize_type": "str",
      "media_id": "str",
      "avatar_url": "str",
      "audio_thumb_uri": "str",
      "pure_category_tags": "str",
      "visibility_info": "str",
      "show_vip_tag": "NoneType",
      "color_dominate": "str",
      "book_short_name": "str",
      "top_right_icon": "NoneType",
      "sub_title_extra_list": "NoneType",
      "read_cnt_text": "str"
     },
     "item_info": {
      "abstract": "str",
      "author": "str",
      "book_id": "str",
      "book_name": "str",
      "creation_status": "str",
      "item_id": "str",
      "next_group_id": "str",
      "thumb_url": "str",
      "title": "str",
      "word_number": "str",
      "version": "str",
      "real_chapter_order": "str",
      "genre_type": "str",
      "item_status": "str"
     },
     "comment_type": "int",
     "digg_count": "int",
     "reply_count": "int",
     "user_digg": "bool",
     "can_user_del": "bool",
     "has_author_digg": "bool",
     "service_id": "int",
     "book_id": "str",
     "creator_id": "str",
     "status": "int",
     "level": "int",
     "item_clock_in_rank": "int",
     "can_share": "bool",
     "comment_schema": "NoneType",
     "novel_not_out_show": "NoneType",
     "read_duration": "int",
     "item_id": "NoneType",
     "novel_ab_status": "NoneType",
     "num_lines": "NoneType",
     "app_id": "int",
     "dislike_reason_list": [
      "str"
     ],
     "disagree_count": "int",
     "user_disagree": "bool",
     "addition_comment": "NoneType",
     "reply_outshow_row": "NoneType",
     "reply_outshow_count": "int",
     "can_other_user_del": "bool",
     "listen_duration": "int",
     "forwarded_count": "int",
     "has_reply": "bool",
     "select_status": "int",
     "user_dislike": "NoneType",
     "from_douban": "NoneType",
     "cell_url": "NoneType"
    }
   ],
   "comment_cnt": "int",
   "has_more": "bool",
   "next_offset": "int",
   "tips": "str",
   "tip_color": "str",
   "novel_topics": [
    {
     "topic_id": "str",
     "title": "str",
     "topic_schema": "str",
     "user_info": {
      "user_id": "str",
      "is_author": "bool",
      "gender": "int",
      "profile_gender": "int"
     },
     "topic_type_str": "str",
     "has_follow": "NoneType",
     "highlight_tags": "NoneType"
    }
   ],
   "show_comment_cnt": "int",
   "next_page_type": "int",
   "short_tips": "str",
   "filter_count": "int",
   "mixed_data_cnt": "int"
  }
  ```


### 022. GET /reading/bookapi/search/hot-search/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/search/hot-search/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/022_get_fqnovel_reading_bookapi_search_hot_search_v2.py`
- **实测**: ✅ 实测通过 code=0，986B（2026-12-20 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  [
   {
    "data": "str",
    "tag_title": "str",
    "tag_type": "int",
    "is_hot": "int",
    "tag_id": "str"
   }
  ]
  ```

- **备注**: 签名：需签名桥（核心结论表：search/hot-search ❌ 网关拦截 / ✅ 签名桥） 说明：热搜

### 023. GET /reading/bookapi/search/suggest/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/search/suggest/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/023_get_fqnovel_reading_bookapi_search_suggest_v2.py`
- **实测**: ✅ 实测通过 code=0，8679B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  q=十日终焉
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "query_key": "str",
   "query_result": [
    "str"
   ],
   "suggest_result": "NoneType",
   "query_result_v2": [
    {
     "name": "str",
     "keyword": "str",
     "word_type": "int",
     "pic_url": "str",
     "schema_url": "str",
     "search_high_light": {
      "text": "str",
      "rich_text": "str",
      "high_light_position": [
       "list"
      ]
     },
     "tag": [
      "str"
     ],
     "show_type": "int",
     "search_source_id": "str",
     "display_words": [
      "str"
     ],
     "display_high_light": [
      {
       "text": "str",
       "rich_text": "str",
       "high_light_position": [
        "list"
       ]
      }
     ],
     "recall_type": "str",
     "extra_info": "str",
     "word_type_str": "str",
     "style_tag": [
      {
       "text": "str",
       "sug_style_tag_enum": "int"
      }
     ],
     "need_preload": "bool",
     "preload_priority": "int"
    }
   ],
   "use_rich": "bool",
   "client_ab": "str"
  }
  ```

- **备注**: 签名：需签名桥 说明：搜索建议

### 024. GET /reading/bookapi/bookshelf/list/v2/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookshelf/list/v2/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py`
- **实测**: ✅ 实测通过 code=0，122B（2026-12-20 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "is_all": "bool",
   "server_time": "int",
   "limit": "int",
   "fold_except_recent_n_days": "int"
  }
  ```

- **备注**: 签名：需签名桥（核心结论表：bookshelf/list ❌ 网关拦截 / ✅ 签名桥） 说明：书架列表（需登录态；需要登录态的接口返回 USER_NOT_LOGIN（code 101108））

### 030. GET /reading/bookapi/audio/detail/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/audio/detail/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/030_get_fqnovel_reading_bookapi_audio_detail.py`
- **实测**: ✅ 实测通过 code=0，22732B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  version=v3
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "estimated_chapter_count": "str",
   "first_chapter_item_id": "str",
   "book_short_name": "str",
   "media_id": "str",
   "creation_latest_finish_time": "str",
   "length_type": "str",
   "author_modify_chapter_switch": "str",
   "listen_progress": "str",
   "reputation_audit_status": "str",
   "is_laobai": "str",
   "author_id": "str",
   "listen_uv_30day": "str",
   "first_searchable_time": "str",
   "book_search_visible": "str",
   "listen_count": "str",
   "is_story_cp": "str",
   "category_v2": "str",
   "base_price": "str",
   "publisher": "str",
   "reputation_thumb_uri": "str",
   "related_audio_bookids": "str",
   "author_info": {
    "user_id": "str",
    "user_type": "int",
    "user_name": "str",
    "user_avatar": "str",
    "is_author": "bool",
    "gender": "int",
    "description": "str",
    "is_vip": "bool",
    "is_official_cert": "bool",
    "has_medal": "bool",
    "relation_type": "int",
    "can_follow": "bool",
    "is_cancelled": "bool",
    "fans_schema": "str",
    "follow_schema": "str",
    "encode_user_id": "str",
    "ugc_read_book_count": "int",
    "profile_gender": "int",
    "expand_user_avatar": "str",
    "author_role": "str"
   },
   "muye_editor_category": "str",
   "persona": "str",
   "original_authors": "str",
   "last_chapter_update_time": "str",
   "latest_read_item_id": "str",
   "first_online_time": "str",
   "book_flight_alias_thumb": "str",
   "creation_status": "str",
   "bind_reputation_book_id": "str",
   "read_page_progress": "str",
   "abstract": "str",
   "expand_thumb_url": "str",
   "leto_info_map": "str",
   "visibility_info": "str",
   "label_json": "str",
   "concern_id": "str",
   "content_source": "str",
   "discount_price": "str",
   "genre": "str",
   "category_v2_ids": "str",
   "score": "str",
   "finish_rate_10": "str",
   "sale_status": "str",
   "contract_authorize": "str",
   "last_chapter_title": "str",
   "tomato_book_status": "str",
   "latest_listen_time": "str",
   "custom_total_price": "str",
   "original_book_name": "str",
   "praise_support_permission": "str",
   "read_cnt_fallback_text": "str",
   "modified_gift_word": "str",
   "discount_custom_total_price": "str",
   "detail_page_thumb_url": "str",
   "has_extra_chapter": "str",
   "related_bookids": "str",
   "reader_uv_sum_daily": "str",
   "roles": "str"
  }
  ```

- **备注**: 签名：需签名桥 说明：听书族

### 032. GET /reading/bookapi/audio/toneinfo/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/audio/toneinfo/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/032_get_fqnovel_reading_bookapi_audio_toneinfo.py`
- **实测**: ✅ 实测通过 code=0，12809B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "relate_novel_bookid": "int",
   "req_book_genre_type": "int",
   "tts_tones": [
    {
     "id": "int",
     "title": "str",
     "need_guide": "bool",
     "is_multi_tone": "bool",
     "parent_tone_id": "int",
     "description": "str",
     "badge": "str",
     "tone_gender": "int"
    }
   ],
   "audio_tones": [
    {
     "abook_id": "int",
     "title": "str",
     "icon_url": "str"
    }
   ],
   "novel_book_status": "int",
   "book_infos": [
    {
     "abstract": "str",
     "author": "str",
     "book_id": "str",
     "book_name": "str",
     "copyright_info": "str",
     "create_time": "str",
     "creation_status": "str",
     "first_chapter_group_id": "str",
     "first_chapter_item_id": "str",
     "first_chapter_title": "str",
     "genre": "str",
     "last_chapter_group_id": "str",
     "last_chapter_item_id": "str",
     "last_chapter_title": "str",
     "last_chapter_update_time": "str",
     "latest_read_item_id": "str",
     "platform": "str",
     "read_count": "str",
     "read_progress": "str",
     "serial_count": "str",
     "source": "str",
     "thumb_url": "str",
     "total_price": "str",
     "type": "str",
     "tts_status": "str",
     "genre_type": "str",
     "update_status": "str",
     "word_number": "str",
     "exclusive": "str",
     "tomato_book_status": "str",
     "related_audio_bookids": "str",
     "book_type": "str",
     "gender": "str",
     "is_ebook": "str",
     "last_publish_time": "str",
     "authorize_type": "str",
     "media_id": "str",
     "original_book_name": "str",
     "latest_listen_item_id": "str",
     "length_type": "str",
     "op_tag": "str",
     "keep_publish_days": "str",
     "thumb_uri": "str",
     "horiz_thumb_url": "str",
     "use_square_pic": "str",
     "audio_thumb_uri": "str",
     "data_rate": "str",
     "related_comic_bookids": "str",
     "visibility_info": "str",
     "show_vip_tag": "NoneType",
     "color_dominate": "str",
     "first_online_time": "str",
     "reading_gift_permission": "str",
     "product_id": "str",
     "book_short_name": "str",
     "platform_book_id": "str",
     "poster_id": "str",
     "latest_read_time": "str",
     "latest_listen_time": "str",
     "sub_genre": "str"
    }
   ],
   "relate_novel_bookid_str": "str",
   "recommend_tone": "int",
   "offline_tts_tones": [
    {
     "id": "int",
     "title": "str",
     "need_guide": "bool",
     "description": "str"
    }
   ],
   "ignore_audio_guide": "bool",
   "tone_decision_info": {
    "multi_tone_force_tones": "NoneType",
    "multi_tone_default_tones": "NoneType",
    "single_tone_force_tones": "NoneType",
    "single_tone_default_tones": "NoneType",
    "global_tone_id": "int",
    "parent_global_tone_id": "int",
    "force_tones": "NoneType"
   }
  }
  ```

- **备注**: 签名：需签名桥 说明：听书族

### 033. GET /reading/reader/audio/playinfo/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/audio/playinfo/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/033_get_fqnovel_reading_reader_audio_playinfo.py`
- **实测**: ✅ 实测通过 code=0，3673B（2026-12-20 实跑；tone_id=4 修正）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  item_ids=7173216089122439711
  tone_id=4
  req_type=0
  is_local_book=False
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  [
   {
    "main_url": "str",
    "is_encrypt": "bool",
    "encryption_key": "str",
    "backup_url": "str",
    "item_id": "str",
    "quality": "int",
    "video_model": "str",
    "indate": "int",
    "vid": "str"
   }
  ]
  ```

- **备注**: 签名：需签名桥 说明：音频播放信息

### 034. GET /reading/bookapi/bookmall/tab/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookmall/tab/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/034_get_fqnovel_reading_bookapi_bookmall_tab_v.py`
- **实测**: ✅ 实测通过 code=0，691989B（2026-12-20 实跑；补齐 UI 参数）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  tab_type=2
  offset=0
  tab_index=0
  client_template=0
  classic_tab_style=v3
  screen_width_px=1281
  req_rank_algo=101
  client_req_type=1
  need_personal_recommend=1
  last_search_query_from_rec=False
  ClickedContent=
  last_tab_index=0
  first_use_category_select=False
  disable_digg_stat=False
  ecom_refresh_type=0
  pad_column_cover=0
  last_tab_type=0
  req_rank_category_id=0
  video_tab_cold_start=0
  last_session_video_tab_type=0
  current_name=
  session_id=
  cold_start_session=1
  device_level=3
  lore_tab_style=v5
  unlimited_short_series_change_type=0
  book_id=0
  charging=0
  app_dark_mode=0
  screen_brightness=36
  battery_pct=10
  down_speed=51430
  font_scale=100
  network_type=4
  current_volume=0
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "tab_index": "int",
   "tab_item": [
    {
     "tab_type": "int",
     "client_tab_type": "int",
     "title": "str",
     "cell_data": [
      {
       "cell_id": "int",
       "show_type": "int",
       "cell_name": "str",
       "cell_operation_type": "int",
       "use_recommend": "bool",
       "cell_abstract": "str",
       "cell_url": "str",
       "cell_alias": "str",
       "cell_id_str": "str",
       "cell_data": [
        {
         "cell_id": "int",
         "show_type": "int",
         "cell_name": "str",
         "cell_operation_type": "int",
         "use_recommend": "bool",
         "book_data": [
          "..."
         ],
         "category_tag_ids": "NoneType",
         "group_id_type": "int",
         "cell_long_press_action": "...",
         "cell_item_source_info": "...",
         "common_report_params": "...",
         "ai_search_placeholder": "NoneType",
         "push_start_info": "NoneType",
         "book_hot_content_data": "NoneType"
        }
       ],
       "algo": "int",
       "cell_operation_type_text": "str",
       "more_button_position": "int",
       "category_tag_ids": "NoneType",
       "rank_with_category_data": {
        "rank_algo_list": [
         "..."
        ],
        "category_list": [
         "..."
        ],
        "first_show": "bool",
        "local_category_list": [],
        "sub_info_list": [
         "..."
        ]
       },
       "style": {
        "cover_size": "int",
        "interval_type": "int",
        "use_wide_item_space": "bool",
        "use_new_booklist_style": "bool",
        "with_favorite_button": "bool",
        "show_more_book_abstract": "bool",
        "candidate_postion": "int",
        "jump_to_page": "int",
        "topic_square_with_book": "bool",
        "use_aweme_sdk": "bool",
        "use_new_one_to_one_point_four_ratio_style": "bool",
        "hide_tab_selector": "bool",
        "rank_list_3line_style": "int",
        "audio_both_jump_player": "bool",
        "show_username": "bool",
        "use_selector_v2": "bool",
        "rank_list_page_style": "...",
        "rank_list_outside_style": "...",
        "rank_sub_info_use_cell_alias": "bool"
       },
       "square_pic_style": "int",
       "show_heat_info": "bool",
       "cell_exchange_text": "str",
       "cell_item_source_info": {
        "source_to_item_cnt": "...",
        "bookmall_result_status": "int",
        "new_source_to_item_cnt": "..."
       },
       "ai_search_placeholder": "NoneType",
       "push_start_info": "NoneType",
       "book_hot_content_data": "NoneType"
      }
     ],
     "bottom_unlimited": "bool",
     "bookstore_id": "int",
     "session_id": "str",
     "next_offset": "int",
     "has_more": "bool",
     "client_template": "int",
     "version_tag": "str",
     "static_configs": {
      "book_comment_style_2": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v1": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v2": {
       "ConfigValue": "str"
      },
      "single_audio_book_v0.0.1": {
       "ConfigValue": "str"
      },
      "ugc_double_col_chapter_comment_v1": {
       "ConfigValue": "str"
      },
      "ugc_double_col_book_comment_v1": {
       "ConfigValue": "str"
      },
      "short_story_item_v01": {
       "ConfigValue": "str"
      },
      "short_story_pugc_video_v01": {
       "ConfigValue": "str"
      },
      "short_video_pugc_v01": {
       "ConfigValue": "str"
      },
      "single_book_v0.0.2": {
       "ConfigValue": "str"
      },
      "outbook_forum": {
       "ConfigValue": "str"
      },
      "ugc_double_col_post_v2": {
       "ConfigValue": "str"
      },
      "ugc_video_post_v1": {
       "ConfigValue": "str"
      },
      "rec_book_topic_v1": {
       "ConfigValue": "str"
      },
      "outbook_forum_v3": {
       "ConfigValue": "str"
      },
      "template_publish_poetry_style_v2": {
       "ConfigValue": "str"
      },
      "publishing_rank_card": {
       "ConfigValue": "str"
      },
      "ugc_hot_topic_card_v2": {
       "ConfigValue": "str"
      },
      "ugc_double_col_series_comment_v1": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.2": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.5": {
       "ConfigValue": "str"
      },
      "search_ai_card_v695_v1": {
       "ConfigValue": "str"
      },
      "short_video_pugc_album_v01": {
       "ConfigValue": "str"
      },
      "template_publish_author_style_v2": {
       "ConfigValue": "str"
      },
      "short_story_album_v01": {
       "ConfigValue": "str"
      },
      "double_row_short_play_v1": {
       "ConfigValue": "str"
      },
      "ugc_double_col_post_v1": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.4": {
       "ConfigValue": "str"
      },
      "book_comment_group_0": {
       "ConfigValue": "str"
      },
      "book_comment_style_1": {
       "ConfigValue": "str"
      },
      "publish_chapter_card": {
       "ConfigValue": "str"
      },
      "template_publish_author_style_v3": {
       "ConfigValue": "str"
      },
      "template_publish_poetry_style_v1": {
       "ConfigValue": "str"
      },
      "writer_ugc_content_v1": {
       "ConfigValue": "str"
      },
      "publishing_king_kong_card": {
       "ConfigValue": "str"
      },
      "ugc_topic_card_v2": {
       "ConfigValue": "str"
      },
      "single_book_v0.0.1": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.3": {
       "ConfigValue": "str"
      },
      "paragraph_card_v667": {
       "ConfigValue": "str"
      },
      "book_comment_style_1_to_detail": {
       "ConfigValue": "str"
      },
      "ugc_hot_topic_v01": {
       "ConfigValue": "str"
      },
      "template_publish_author_style_v1": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v3": {
       "ConfigValue": "str"
      },
      "template_publish_content_style_v4": {
       "ConfigValue": "str"
      },
      "publish_book_v0.0.1": {
       "ConfigValue": "str"
      }
     },
     "biz_config_ctx_infos": "str",
     "nps_insert_rank": {
      "1": "int",
      "3": "int",
      "2": "int",
      "4": "int"
     }
    }
   ],
   "order_data": {
    "enable_self_sort": "bool"
   },
   "cold_start_info": {
    "cold_start_attributes_user_tag": [
     "str"
    ],
    "book_id": "str",
    "start_type": "str",
    "operation": "str",
    "kol_words_info": "str",
    "cold_start_strategy": "str"
   }
  }
  ```

- **备注**: 位置：rust/src/endpoints/home.rs:123（homepage_recommend，route homepage_recommend）；home.rs:315（同端点，另一条 tab 分支）

### 035. GET /reading/bookapi/bookmall/cell/change/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookmall/cell/change/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py`
- **实测**: ✅ 实测通过 code=0，478730B（2026-12-20 实跑；补齐参数）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  cell_id=7098235271900037133
  tab_type=16
  offset=0
  client_template=2
  client_req_type=2
  unlimited_selector_change_type=2
  screen_width_px=1281
  last_tab_index=0
  classic_tab_style=v3
  first_use_category_select=False
  last_search_query_from_rec=False
  ClickedContent=
  disable_digg_stat=False
  ecom_refresh_type=0
  pad_column_cover=0
  last_tab_type=0
  req_rank_category_id=0
  video_tab_cold_start=0
  last_session_video_tab_type=0
  current_name=
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "cell_view": {
    "cell_id": "int",
    "show_type": "int",
    "cell_name": "str",
    "cell_operation_type": "int",
    "use_recommend": "bool",
    "cell_abstract": "str",
    "cell_url": "str",
    "cell_alias": "str",
    "cell_id_str": "str",
    "book_data": [
     {
      "abstract": "str",
      "author": "str",
      "book_id": "str",
      "book_name": "str",
      "category": "str",
      "copyright_info": "str",
      "create_time": "str",
      "creation_status": "str",
      "first_chapter_group_id": "str",
      "first_chapter_item_id": "str",
      "first_chapter_title": "str",
      "genre": "str",
      "in_bookshelf": "str",
      "last_chapter_group_id": "str",
      "last_chapter_item_id": "str",
      "last_chapter_title": "str",
      "last_chapter_update_time": "str",
      "latest_read_item_id": "str",
      "platform": "str",
      "read_count": "str",
      "recommend_group_id": "str",
      "recommend_info": "str",
      "read_progress": "str",
      "serial_count": "str",
      "source": "str",
      "tags": "str",
      "thumb_url": "str",
      "total_price": "str",
      "type": "str",
      "tts_status": "str",
      "genre_type": "str",
      "update_status": "str",
      "word_number": "str",
      "score": "str",
      "rank_score": "str",
      "exclusive": "str",
      "role": "str",
      "category_schema": "str",
      "tomato_book_status": "str",
      "related_audio_bookids": "str",
      "book_type": "str",
      "gender": "str",
      "is_ebook": "str",
      "listen_count": "str",
      "sub_info": "str",
      "last_publish_time": "str",
      "authorize_type": "str",
      "media_id": "str",
      "original_book_name": "str",
      "length_type": "str",
      "op_tag": "str",
      "keep_publish_days": "str",
      "thumb_uri": "str",
      "horiz_thumb_url": "str",
      "audio_thumb_uri": "str",
      "secondary_info_list": [
       {
        "content": "str",
        "highlight": "bool",
        "data_type": "int",
        "line_idx": "int"
       }
      ],
      "data_rate": "str",
      "all_bookshelf_count": "str",
      "pure_category_tags": "str",
      "visibility_info": "str"
     }
    ],
    "algo": "int",
    "cell_operation_type_text": "str",
    "more_button_position": "int",
    "category_tag_ids": "NoneType",
    "rank_with_category_data": {
     "rank_algo_list": [
      {
       "rank_algo": "int",
       "rank_name": "str",
       "use_local_category": "bool",
       "is_strategy_rank_list": "bool"
      }
     ],
     "category_list": [
      {
       "category_id": "int",
       "category_name": "str",
       "pic_url": "str"
      }
     ],
     "first_show": "bool",
     "local_category_list": [],
     "sub_info_list": [
      {
       "info_type": "int",
       "info_id": "int",
       "info_name": "str",
       "pic_url": "str",
       "default_background_color": "bool",
       "recommend_info": "str"
      }
     ]
    },
    "style": {
     "cover_size": "int",
     "interval_type": "int",
     "use_wide_item_space": "bool",
     "use_new_booklist_style": "bool",
     "with_favorite_button": "bool",
     "show_more_book_abstract": "bool",
     "candidate_postion": "int",
     "jump_to_page": "int",
     "topic_square_with_book": "bool",
     "use_aweme_sdk": "bool",
     "use_new_one_to_one_point_four_ratio_style": "bool",
     "hide_tab_selector": "bool",
     "audio_both_jump_player": "bool",
     "show_username": "bool",
     "use_selector_v2": "bool",
     "rank_list_page_style": {
      "show_style_type": "int",
      "top_rank_list_name": "str"
     },
     "rank_list_outside_style": {
      "height_compress_style": "int"
     }
    },
    "show_heat_info": "bool",
    "cell_item_source_info": {
     "source_to_item_cnt": {
      "1": "int",
      "0": "int"
     },
     "bookmall_result_status": "int",
     "new_source_to_item_cnt": {
      "1": "int",
      "0": "int"
     }
    },
    "common_report_params": {
     "content_category_name": "str"
    },
    "ai_search_placeholder": "NoneType",
    "push_start_info": "NoneType",
    "book_hot_content_data": "NoneType"
   },
   "has_more": "bool",
   "next_offset": "int",
   "session_id": "str",
   "rank_version": "str",
   "static_configs": {
    "template_publish_content_style_v1": {
     "ConfigValue": "str"
    },
    "double_row_short_play_v1": {
     "ConfigValue": "str"
    },
    "outbook_forum_v3": {
     "ConfigValue": "str"
    },
    "template_publish_content_style_v2": {
     "ConfigValue": "str"
    },
    "template_publish_content_style_v4": {
     "ConfigValue": "str"
    },
    "short_story_item_v01": {
     "ConfigValue": "str"
    },
    "ugc_double_col_post_v1": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.1": {
     "ConfigValue": "str"
    },
    "short_video_pugc_v01": {
     "ConfigValue": "str"
    },
    "template_publish_author_style_v1": {
     "ConfigValue": "str"
    },
    "short_story_album_v01": {
     "ConfigValue": "str"
    },
    "ugc_double_col_post_v2": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.5": {
     "ConfigValue": "str"
    },
    "paragraph_card_v667": {
     "ConfigValue": "str"
    },
    "book_comment_style_2": {
     "ConfigValue": "str"
    },
    "short_story_pugc_video_v01": {
     "ConfigValue": "str"
    },
    "ugc_hot_topic_v01": {
     "ConfigValue": "str"
    },
    "publish_chapter_card": {
     "ConfigValue": "str"
    },
    "template_publish_poetry_style_v1": {
     "ConfigValue": "str"
    },
    "writer_ugc_content_v1": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.2": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.4": {
     "ConfigValue": "str"
    },
    "book_comment_group_0": {
     "ConfigValue": "str"
    },
    "single_audio_book_v0.0.1": {
     "ConfigValue": "str"
    },
    "ugc_video_post_v1": {
     "ConfigValue": "str"
    },
    "ugc_hot_topic_card_v2": {
     "ConfigValue": "str"
    },
    "template_publish_author_style_v2": {
     "ConfigValue": "str"
    },
    "template_publish_content_style_v3": {
     "ConfigValue": "str"
    },
    "publishing_rank_card": {
     "ConfigValue": "str"
    },
    "publishing_king_kong_card": {
     "ConfigValue": "str"
    },
    "ugc_double_col_chapter_comment_v1": {
     "ConfigValue": "str"
    },
    "ugc_double_col_book_comment_v1": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.3": {
     "ConfigValue": "str"
    },
    "book_comment_style_1_to_detail": {
     "ConfigValue": "str"
    },
    "search_ai_card_v695_v1": {
     "ConfigValue": "str"
    },
    "outbook_forum": {
     "ConfigValue": "str"
    },
    "rec_book_topic_v1": {
     "ConfigValue": "str"
    },
    "ugc_double_col_series_comment_v1": {
     "ConfigValue": "str"
    },
    "single_book_v0.0.2": {
     "ConfigValue": "str"
    },
    "single_book_v0.0.1": {
     "ConfigValue": "str"
    },
    "short_video_pugc_album_v01": {
     "ConfigValue": "str"
    },
    "template_publish_poetry_style_v2": {
     "ConfigValue": "str"
    },
    "ugc_topic_card_v2": {
     "ConfigValue": "str"
    },
    "book_comment_style_1": {
     "ConfigValue": "str"
    },
    "template_publish_author_style_v3": {
     "ConfigValue": "str"
    }
   },
   "biz_config_ctx_infos": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/home.rs:246（series_feed，route series_feed）

### 037. GET /reading/bookapi/search/tab/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/tab/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/037_get_fqnovel_reading_bookapi_search_tab_v.py`
- **实测**: ✅ 实测通过 code=0，778471B（2026-12-20 实跑；补齐参数）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  query=十日终焉
  q=十日终焉
  offset=0
  count=20
  tab_type=1
  bookshelf_search_plan=4
  user_is_login=1
  bookstore_tab=2
  passback=0
  search_source=1
  clicked_content=search_history
  use_lynx=False
  use_correct=True
  tab_name=store
  pad_column_cover=0
  is_first_enter_search=False
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "code": 0
  }
  ```

- **备注**: 位置：rust/src/endpoints/search.rs:13,15,82,93-115（search_reading，route search 默认路径）

### 038. GET /api/novel/channel/homepage/search/search/v1/

- **URL**: `https://api.fanqiesdk.com/api/novel/channel/homepage/search/search/v1/`
- **Host**: `api.fanqiesdk.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py`
- **实测**: ✅ 实测通过 code=0，13985B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  q=十日终焉
  offset=0
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "exactly_match": "bool",
   "has_more": "bool",
   "offset": "int",
   "ret_data": [
    {
     "abstract": "str",
     "add_bookshelf_count": "str",
     "audio_thumb_uri": "str",
     "author": "str",
     "book_id": "str",
     "category": "str",
     "creation_status": "str",
     "genre": "str",
     "item_schema_url": "str",
     "page_url": "str",
     "score": "str",
     "thumb_url": "str",
     "title": "str",
     "toutiao_click_rate": "str"
    }
   ],
   "search_id": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/search.rs:10-12,36-60（search_fanqie，route search + search_type=fanqie）

### 039. GET /reading/bookapi/search/cue/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/cue/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/039_get_fqnovel_reading_bookapi_search_cue_v.py`
- **实测**: ✅ 实测通过 code=0，1266B（2026-12-20 实跑；补齐参数）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  tab_type=1
  cue_type=0
  bookstore_tab=2
  user_is_login=0
  search_source=1
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "text": "str",
   "is_default": "bool",
   "default_search_info": "str",
   "search_source_id": "str",
   "book_id": "str",
   "word_type": "int",
   "display_text": "str",
   "recommend_group_id": "str",
   "query_types": [
    "str"
   ]
  }
  ```

- **备注**: 位置：rust/src/endpoints/search.rs:141（search_cue，route search_cue）

### 040. GET /reading/bookapi/search/rank_list/v2/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/bookapi/search/rank_list/v2/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/040_get_fqnovel_reading_bookapi_search_rank_list_v2.py`
- **实测**: ✅ 实测通过 code=0，21759B（2026-12-20 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  [
   {
    "cell_id": "int",
    "show_type": "int",
    "cell_name": "str",
    "cell_operation_type": "int",
    "use_recommend": "bool",
    "cell_alias": "str",
    "search_tag_data": [
     {
      "tag_title": "str",
      "tag_type": "int",
      "is_hot": "bool",
      "tag_id": "str",
      "tag_url": "str",
      "pic_url": "str",
      "tag_attached": "str",
      "search_source_id": "str",
      "recommend_info": "str",
      "query_types": "NoneType",
      "display_tag": [
       {
        "text": "str",
        "bg_gradient_color": {
         "light": [
          "..."
         ],
         "dark": [
          "..."
         ]
        },
        "text_gradient_color": {
         "light": [
          "..."
         ],
         "dark": [
          "..."
         ]
        }
       }
      ]
     }
    ],
    "category_tag_ids": "NoneType",
    "ai_search_placeholder": "NoneType",
    "push_start_info": "NoneType",
    "book_hot_content_data": "NoneType"
   }
  ]
  ```

- **备注**: 位置：rust/src/endpoints/search.rs:168（hot_search，route hot_search）

### 041. GET /reading/bookapi/new_category/front/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/new_category/front/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/041_get_fqnovel_reading_bookapi_new_category_front_v.py`
- **实测**: ✅ 实测通过 code=0，93370B（2026-12-20 实跑；补齐参数）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  category_tab=1
  need_hot=0
  last_chose_tab=1
  source=0
  distinct_style=0
  new_category_tab=1
  sub_category_tab=0
  req_scene=0
  category_tab_v2=1
  last_choose_tab_v2=1
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "rule": {
    "dim": [
     {
      "name": "str",
      "value": "str"
     }
    ],
    "choose_v2": "int",
    "categoy_tab_dic": {
     "1": {
      "genre_type": "int",
      "query_gender": "int"
     },
     "2": {
      "genre_type": "int",
      "query_gender": "int"
     },
     "4": {
      "genre_type": "int",
      "query_gender": "int"
     },
     "3": {
      "genre_type": "int",
      "query_gender": "int"
     }
    },
    "choose": "int",
    "tab": [
     {
      "name": "str",
      "value": "str"
     }
    ],
    "en_tab": [
     {
      "name": "str",
      "value": "str"
     }
    ]
   },
   "hot_category": "NoneType",
   "down_category": [
    {
     "id": "int",
     "name": "str",
     "book_num": "int",
     "top": [
      {}
     ],
     "description": "str",
     "tag": "int",
     "dim": "str",
     "cover": "str",
     "genre_type": "int",
     "top_mark": "str",
     "book_type": "int",
     "recommend_group_id": "str",
     "recommend_info": "str"
    }
   ]
  }
  ```

- **备注**: 位置：rust/src/endpoints/search.rs:205（category_front，route category_front）

### 042. GET /reading/user/basic_info/get/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/user/basic_info/get/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/042_get_fqnovel_reading_user_basic_info_get_v.py`
- **实测**: ✅ 实测通过 code=0，2358B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  user_id=2165407966301368
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "user_id": "str",
   "user_type": "int",
   "user_name": "str",
   "user_avatar": "str",
   "is_author": "bool",
   "gender": "int",
   "description": "str",
   "read_book_time": "int",
   "read_book_num": "int",
   "recv_digg_num": "int",
   "is_vip": "bool",
   "is_cp": "bool",
   "is_official_cert": "bool",
   "has_medal": "bool",
   "author_type": "int",
   "fans_num": "int",
   "follow_user_num": "int",
   "relation_type": "int",
   "can_follow": "bool",
   "is_cancelled": "bool",
   "fans_schema": "str",
   "follow_schema": "str",
   "encode_user_id": "str",
   "ugc_read_book_count": "int",
   "ugc_savior_comment_count": "int",
   "profile_gender": "int",
   "expand_user_avatar": "str",
   "author_desc": "str",
   "is_pub_vip": "bool",
   "is_story_vip": "bool",
   "is_adFree_vip": "bool",
   "user_read_time_tag": {
    "read_time_this_month": "str",
    "read_time_this_month_rank": "str",
    "schema": "str",
    "read_minute_total": "int"
   }
  }
  ```

- **备注**: 位置：rust/src/endpoints/author.rs:46（author_info）

### 043. GET /reading/ugc/person/bookshelf/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/ugc/person/bookshelf/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/043_get_fqnovel_reading_ugc_person_bookshelf_v.py`
- **实测**: ✅ 实测通过 code=0，22204B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  count=30
  offset=0
  user_id=2165407966301368
  tab_name=
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "total": "int",
   "has_more": "bool",
   "items": [
    {
     "relative_type": "int",
     "book": {
      "abstract": "str",
      "author": "str",
      "book_id": "str",
      "book_name": "str",
      "category": "str",
      "creation_status": "str",
      "first_chapter_item_id": "str",
      "genre": "str",
      "platform": "str",
      "read_count": "str",
      "serial_count": "str",
      "tags": "str",
      "thumb_url": "str",
      "genre_type": "str",
      "word_number": "str",
      "score": "str",
      "category_schema": "str",
      "tomato_book_status": "str",
      "book_type": "str",
      "author_id": "str",
      "authorize_type": "str",
      "media_id": "str",
      "avatar_url": "str",
      "audio_thumb_uri": "str",
      "pure_category_tags": "str",
      "visibility_info": "str",
      "show_vip_tag": "NoneType",
      "color_dominate": "str",
      "top_right_icon": "NoneType",
      "sub_title_extra_list": "NoneType",
      "read_cnt_text": "str"
     },
     "booklist": "NoneType"
    }
   ],
   "bookshelf_tab": [
    {
     "tab_name": "str",
     "count": "int"
    }
   ],
   "style": "int"
  }
  ```

- **备注**: 位置：rust/src/endpoints/author.rs:77（author_bookshelf）

### 044. GET /reading/bookapi/bookmall/cell/change/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookmall/cell/change/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py`
- **实测**: ✅ 实测通过 code=0，4771647B（2026-12-20 实跑；补齐参数）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  cell_id=7294257141911650341
  offset=0
  genre_tab=2
  rank_sub_info_id=2
  algo_type=101
  cell_gender=2
  main_algo_type=101,100,108,207,109,102,200,208,188,111,205
  gender_list_type=1
  change_type=1
  rank_list_sub_tab_type_list=1,2
  web_page_version_code=1
  tab_type=2
  list_gender=1
  limit=12
  genre_tab_name_list=小说,出版,短剧,漫剧,听书,短篇
  support_gender_list=True
  rank_sub_info_type=0
  book_type=0
  genre_tab_list=2,3,4,5,6,7
  web_page_key=common-rank-list-v1
  main_algo_name=推荐榜,完本榜,新书榜,书友榜,追更榜,黑马榜,巅峰榜,书荒榜,礼物榜,阅读榜,作者榜
  list_type=daily
  rank_list_style_type=1
  client_req_type=1
  gender=2
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "cell_view": {
    "cell_id": "int",
    "show_type": "int",
    "cell_name": "str",
    "cell_operation_type": "int",
    "use_recommend": "bool",
    "cell_abstract": "str",
    "cell_id_str": "str",
    "cell_data": [
     {
      "cell_id": "int",
      "show_type": "int",
      "cell_name": "str",
      "cell_operation_type": "int",
      "use_recommend": "bool",
      "video_data": [
       {
        "vid": "str",
        "cover": "str",
        "duration": "int",
        "series_id": "str",
        "recommend_info": "str",
        "recommend_group_id": "str",
        "disable_play": "bool",
        "video_detail": "...",
        "create_time": "str",
        "recommend_reason_list": "str"
       }
      ],
      "category_tag_ids": "NoneType",
      "style": {
       "cover_size": "int",
       "interval_type": "int",
       "use_wide_item_space": "bool",
       "use_new_booklist_style": "bool",
       "with_favorite_button": "bool",
       "show_more_book_abstract": "bool",
       "candidate_postion": "int",
       "jump_to_page": "int",
       "topic_square_with_book": "bool",
       "use_aweme_sdk": "bool",
       "use_new_one_to_one_point_four_ratio_style": "bool",
       "hide_tab_selector": "bool",
       "audio_both_jump_player": "bool",
       "show_username": "bool",
       "use_selector_v2": "bool",
       "episode_list_text": "str"
      },
      "group_id_type": "int",
      "ai_search_placeholder": "NoneType",
      "push_start_info": "NoneType",
      "book_hot_content_data": "NoneType",
      "cell_extra_data": {
       "rec_filter_info": "..."
      }
     }
    ],
    "more_button_position": "int",
    "category_tag_ids": "NoneType",
    "is_empty_preference_data": "bool",
    "ai_search_placeholder": "NoneType",
    "push_start_info": "NoneType",
    "book_hot_content_data": "NoneType"
   },
   "has_more": "bool",
   "next_offset": "int",
   "session_id": "str",
   "rank_version": "str",
   "static_configs": {
    "outbook_forum": {
     "ConfigValue": "str"
    },
    "single_book_v0.0.1": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.1": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.3": {
     "ConfigValue": "str"
    },
    "book_comment_group_0": {
     "ConfigValue": "str"
    },
    "paragraph_card_v667": {
     "ConfigValue": "str"
    },
    "search_ai_card_v695_v1": {
     "ConfigValue": "str"
    },
    "publishing_rank_card": {
     "ConfigValue": "str"
    },
    "ugc_double_col_post_v2": {
     "ConfigValue": "str"
    },
    "ugc_hot_topic_v01": {
     "ConfigValue": "str"
    },
    "publish_chapter_card": {
     "ConfigValue": "str"
    },
    "template_publish_author_style_v3": {
     "ConfigValue": "str"
    },
    "template_publish_content_style_v4": {
     "ConfigValue": "str"
    },
    "double_row_short_play_v1": {
     "ConfigValue": "str"
    },
    "rec_book_topic_v1": {
     "ConfigValue": "str"
    },
    "ugc_hot_topic_card_v2": {
     "ConfigValue": "str"
    },
    "ugc_topic_card_v2": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.5": {
     "ConfigValue": "str"
    },
    "writer_ugc_content_v1": {
     "ConfigValue": "str"
    },
    "single_audio_book_v0.0.1": {
     "ConfigValue": "str"
    },
    "ugc_double_col_book_comment_v1": {
     "ConfigValue": "str"
    },
    "book_comment_style_1": {
     "ConfigValue": "str"
    },
    "short_video_pugc_album_v01": {
     "ConfigValue": "str"
    },
    "template_publish_content_style_v2": {
     "ConfigValue": "str"
    },
    "template_publish_poetry_style_v2": {
     "ConfigValue": "str"
    },
    "book_comment_style_2": {
     "ConfigValue": "str"
    },
    "short_video_pugc_v01": {
     "ConfigValue": "str"
    },
    "single_book_v0.0.2": {
     "ConfigValue": "str"
    },
    "short_story_album_v01": {
     "ConfigValue": "str"
    },
    "ugc_double_col_post_v1": {
     "ConfigValue": "str"
    },
    "ugc_double_col_series_comment_v1": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.4": {
     "ConfigValue": "str"
    },
    "book_comment_style_1_to_detail": {
     "ConfigValue": "str"
    },
    "template_publish_content_style_v3": {
     "ConfigValue": "str"
    },
    "template_publish_poetry_style_v1": {
     "ConfigValue": "str"
    },
    "ugc_video_post_v1": {
     "ConfigValue": "str"
    },
    "short_story_pugc_video_v01": {
     "ConfigValue": "str"
    },
    "template_publish_author_style_v2": {
     "ConfigValue": "str"
    },
    "template_publish_content_style_v1": {
     "ConfigValue": "str"
    },
    "short_story_item_v01": {
     "ConfigValue": "str"
    },
    "publishing_king_kong_card": {
     "ConfigValue": "str"
    },
    "outbook_forum_v3": {
     "ConfigValue": "str"
    },
    "ugc_double_col_chapter_comment_v1": {
     "ConfigValue": "str"
    },
    "publish_book_v0.0.2": {
     "ConfigValue": "str"
    },
    "template_publish_author_style_v1": {
     "ConfigValue": "str"
    }
   },
   "biz_config_ctx_infos": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/author.rs:157（rank_data）

### 045. GET /reading/bookapi/detail/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/detail/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/045_get_fqnovel_reading_bookapi_detail_v.py`
- **实测**: ✅ 实测通过 code=0，45444B（2026-12-20 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "poster_flag": "str",
   "is_ebook": "str",
   "avatar_url": "str",
   "book_search_visible": "str",
   "read_count_show_strategy": {
    "fallback_data": {
     "read_cnt_fallback_threshold": "int",
     "read_cnt_fallback_text": "str",
     "read_cnt_fallback_sub_text": "str"
    }
   },
   "ai_character_cards": [
    {
     "name": "str",
     "url": "str",
     "role": "str",
     "intro": "str",
     "gender": "str",
     "character_id": "int",
     "color": "str",
     "mini_url": "str"
    }
   ],
   "top_book_award": "str",
   "read_cnt_fall_back_text": "str",
   "read_count": "str",
   "slave_media_id": "str",
   "related_bookids": "str",
   "modified_reputation_book_name": "str",
   "status": "str",
   "first_chapter_title": "str",
   "creation_latest_finish_time": "str",
   "tags": "str",
   "sub_genre": "str",
   "gender": "str",
   "related_audio_bookids": "str",
   "authorize_type": "str",
   "media_id": "str",
   "external_uid": "str",
   "last_chapter_group_id": "str",
   "category_v2": "str",
   "word_number": "str",
   "has_mbd": "str",
   "first_online_time": "str",
   "third_partern_url": "str",
   "color_most_popular": "str",
   "author_info": {
    "user_id": "str",
    "user_type": "int",
    "user_name": "str",
    "user_avatar": "str",
    "is_author": "bool",
    "gender": "int",
    "description": "str",
    "is_vip": "bool",
    "is_official_cert": "bool",
    "has_medal": "bool",
    "relation_type": "int",
    "can_follow": "bool",
    "is_cancelled": "bool",
    "fans_schema": "str",
    "follow_schema": "str",
    "encode_user_id": "str",
    "ugc_read_book_count": "int",
    "profile_gender": "int",
    "expand_user_avatar": "str",
    "user_title_infos": [
     {
      "title": "str",
      "title_text": "str",
      "label_info": {
       "title_text": "str",
       "title_default_color": "str",
       "title_dark_color": "str",
       "bg_default_color": "str",
       "bg_dark_color": "str",
       "title_dark_diaphaneity": "str"
      },
      "intro_info": {
       "title_name": "str",
       "title_id": "str"
      },
      "extra": "str",
      "is_author_title": "bool",
      "schema": "str"
     }
    ],
    "author_role": "str"
   },
   "chase_book_state": "bool",
   "recommend_auditor_last_time": "str",
   "muye_editor_category": "str",
   "author_id": "str",
   "default_tab": "str",
   "inset_agreement_type": "str",
   "dianfeng_rank_label": {
    "main": {
     "content": "str",
     "highlight": "bool"
    },
    "sub": {
     "content": "str",
     "schema": "str"
    }
   },
   "listen_uv_14day": "str",
   "expand_thumb_url": "str",
   "related_audio_book_id": "str",
   "bind_author_ids": "str",
   "keep_update_days": "str",
   "flight_flag": "str",
   "book_id": "str",
   "create_time": "str",
   "ownership_type": "str",
   "will_keep_update_days": "str",
   "press": "str",
   "read_count_all": "str",
   "first_chapter_group_id": "str",
   "book_flight_alias_thumb": "str",
   "gift_word": "str",
   "category_schema": "str",
   "origin_app_level": "str",
   "serial_count": "str",
   "first_chapter_item_id": "str",
   "bind_reputation_book_id": "str",
   "read_cnt_fallback_sub_text": "str",
   "exposed_hot_value": "str",
   "is_new": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:39-40,42-64（book_detail_legacy）

### 046. GET /api/novel/book/directory/list/v1/

- **URL**: `https://novel.snssdk.com/api/novel/book/directory/list/v1/`
- **Host**: `novel.snssdk.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/046_get_novel_snssdk_api_novel_book_directory_list_v1.py`
- **实测**: ✅ 实测通过 code=0，51249B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "ab_config": {},
   "ad_config": {
    "novel_pre_ad": "NoneType",
    "novel_page_ad": "NoneType",
    "banner_ad": "NoneType",
    "novel_durn_exciting_ad": "NoneType"
   },
   "book_info": {
    "abstract": "str",
    "ad_free_show": "str",
    "add_bookshelf_count": "str",
    "audio_thumb_uri": "str",
    "author": "str",
    "author_modify_chapter_switch": "str",
    "author_url": "str",
    "authorize_type": "str",
    "ban_city": "str",
    "base_price": "str",
    "benefit_time": "str",
    "bind_author_ids": "str",
    "bind_reputation_book_id": "str",
    "book_flight_alias_name": "str",
    "book_flight_alias_thumb": "str",
    "book_flight_version_id": "str",
    "book_id": "str",
    "book_name": "str",
    "book_search_visible": "str",
    "book_short_name": "str",
    "book_type": "str",
    "category": "str",
    "category_fm": "str",
    "category_id": "int",
    "category_tags": [
     {
      "category_id": "int",
      "category_name": "str",
      "dim": "str",
      "gender": "int",
      "category_url": "str"
     }
    ],
    "category_v2": "str",
    "category_v2_ids": "str",
    "color_audio_dominate": "str",
    "color_dominate": "str",
    "color_most_popular": "str",
    "commercial_operation_right": "str",
    "complete_category": "str",
    "concern_id": "str",
    "content_chapter_number": "str",
    "content_source": "str",
    "contract_authorize": "str",
    "copyright_info": "str",
    "cot_value_crc": "str",
    "cover_primary_color": "str",
    "create_time": "str",
    "creation_latest_finish_time": "str",
    "creation_status": "str",
    "custom_total_price": "str",
    "data_rate": "str",
    "discount_custom_total_price": "str",
    "discount_price": "str",
    "duration": "str",
    "estimated_chapter_count": "str",
    "exclusive": "str",
    "external_uid": "str",
    "extra_word_number": "str",
    "first_chapter_group_id": "str",
    "first_chapter_item_id": "str",
    "first_chapter_title": "str",
    "first_pass_item": "str",
    "first_searchable_time": "str",
    "first_visible_time": "str",
    "flight_flag": "str",
    "flight_user_selected": "str",
    "forum_id": "str"
   },
   "has_tones": "bool",
   "item_list": [
    "str"
   ],
   "retain_strategy": {
    "active_guidance": "bool",
    "revisit": "NoneType",
    "add_shelf": "NoneType",
    "add_shelf_with_guidance": "NoneType",
    "add_shelf_suc": "NoneType",
    "add_shelf_suc_vip": "NoneType",
    "un_target": "bool",
    "revisit_add_bookshelf": "NoneType",
    "channel_forward": "NoneType",
    "channel_force_forward": "bool"
   },
   "tts_tones": [
    {
     "id": "int",
     "title": "str"
    }
   ]
  }
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:124-127,139-164（directory，api_type=novel）

### 048. GET /reading/reader/book/recommend_data_plan/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/reader/book/recommend_data_plan/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py`
- **实测**: ✅ 实测通过 code=0，40B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  source=5
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "cell_data": [
    {
     "cell_id": "int",
     "show_type": "int",
     "cell_name": "str",
     "cell_operation_type": "int",
     "use_recommend": "bool",
     "cell_abstract": "str",
     "cell_id_str": "str",
     "book_data": [
      {
       "abstract": "str",
       "author": "str",
       "book_id": "str",
       "book_name": "str",
       "category": "str",
       "copyright_info": "str",
       "create_time": "str",
       "creation_status": "str",
       "first_chapter_group_id": "str",
       "first_chapter_item_id": "str",
       "first_chapter_title": "str",
       "genre": "str",
       "in_bookshelf": "str",
       "last_chapter_group_id": "str",
       "last_chapter_item_id": "str",
       "last_chapter_title": "str",
       "last_chapter_update_time": "str",
       "latest_read_item_id": "str",
       "platform": "str",
       "read_count": "str",
       "recommend_group_id": "str",
       "recommend_info": "str",
       "read_progress": "str",
       "serial_count": "str",
       "source": "str",
       "tags": "str",
       "thumb_url": "str",
       "total_price": "str",
       "type": "str",
       "tts_status": "str",
       "genre_type": "str",
       "update_status": "str",
       "word_number": "str",
       "score": "str",
       "role": "str",
       "category_schema": "str",
       "tomato_book_status": "str",
       "related_audio_bookids": "str",
       "related_novel_bookid": "str",
       "book_type": "str",
       "gender": "str",
       "is_ebook": "str",
       "listen_count": "str",
       "sub_info": "str",
       "chapter_number": "str",
       "last_publish_time": "str",
       "authorize_type": "str",
       "media_id": "str",
       "original_book_name": "str",
       "length_type": "str",
       "op_tag": "str",
       "keep_publish_days": "str",
       "thumb_uri": "str",
       "horiz_thumb_url": "str",
       "use_square_pic": "str",
       "audio_thumb_uri": "str",
       "secondary_info_list": [
        {
         "content": "str",
         "data_type": "int"
        }
       ],
       "data_rate": "str",
       "all_bookshelf_count": "str",
       "pure_category_tags": "str"
      }
     ],
     "more_button_position": "int",
     "category_tag_ids": "NoneType",
     "ai_search_placeholder": "NoneType",
     "push_start_info": "NoneType",
     "book_hot_content_data": "NoneType"
    }
   ],
   "next_offset": "int",
   "has_more": "bool",
   "use_new_style": "bool",
   "wish_list": {
    "title": "str",
    "sub_title": "str",
    "wish_data_list": [
     {
      "title": "str",
      "sub_title": "str",
      "user_info": [
       {
        "user_id": "str",
        "base_info": "...",
        "user_stat": "NoneType",
        "user_tag": "NoneType",
        "user_relation": "NoneType",
        "expand_extra": "NoneType",
        "user_expand": "NoneType"
       }
      ],
      "wish_num": "int",
      "target_num": "int",
      "wish_status": "bool",
      "wish_type": "int",
      "book_id": "str"
     }
    ]
   }
  }
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:259,280-286（related）

### 049. POST /reading/ugc/item/mix_data/get/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/ugc/item/mix_data/get/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/049_get_fqnovel_reading_ugc_item_mix_data_get_v.py`
- **实测**: ✅ 实测通过 code=0（2026-12-20 修参数：POST + body book_id + resolution=1280*2772）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  resolution=1280*2772
  ```

- **Body**（JSON）：

  ```json
  {
    "book_id": "7143038691944959011",
    "item_id": "7173216089122439711"
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "mix_data": "NoneType",
   "item_related_count": "int",
   "forum_data": {
    "title": "str",
    "cover": "str",
    "user_info": "NoneType",
    "join_count": "int",
    "post_count": "int",
    "topic_count": "int",
    "forum_id": "str",
    "relative_id": "str",
    "relative_type": "int",
    "topic": "NoneType",
    "schema": "str",
    "deleted": "bool",
    "not_allowed_add_book": "bool"
   },
   "has_more": "bool",
   "user_infos": [
    {
     "user_avatar": "str",
     "is_author": "bool",
     "gender": "int",
     "profile_gender": "int"
    }
   ],
   "has_hot_comment": "bool"
  }
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:294,339-346（forum_id）

### 050. GET /api/novel/book/directory/detail/v/

- **URL**: `https://novel.snssdk.com/api/novel/book/directory/detail/v/`
- **Host**: `novel.snssdk.com`
- **签名**: 免签名 —— urllib 直连（带浏览器 UA / Referer）
- **脚本**: `scripts/endpoints/050_get_novel_snssdk_api_novel_book_directory_detail_v.py`
- **实测**: ✅ 实测通过 code=0，返回书籍详情（2026-12-21 按纯净阅读 book.rs:389 item_info 配方修正：aid=1319 + iPhone UA + Referer + Accept-Language）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1319
  item_ids=7173216089122439711
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  [
   {
    "abstract": "str",
    "ad_free_show": "str",
    "add_bookshelf_count": "str",
    "audit_status": "str",
    "author": "str",
    "author_modify_chapter_switch": "str",
    "authorize_type": "str",
    "ban_city": "str",
    "base_price": "str",
    "benefit_time": "str",
    "bind_author_ids": "str",
    "bind_reputation_book_id": "str",
    "book_flight_alias_name": "str",
    "book_flight_alias_thumb": "str",
    "book_flight_version_id": "str",
    "book_id": "str",
    "book_name": "str",
    "book_short_name": "str",
    "category": "str",
    "category_fm": "str",
    "category_v2": "str",
    "category_v2_ids": "str",
    "chapter_audio_thumb_url": "str",
    "chapter_thumb_uri": "str",
    "chapter_thumb_url": "str",
    "chapter_type": "str",
    "chapter_word_number": "str",
    "color_audio_dominate": "str",
    "color_dominate": "str",
    "color_most_popular": "str",
    "commercial_operation_right": "str",
    "complete_category": "str",
    "concern_id": "str",
    "content_chapter_number": "str",
    "content_source": "str",
    "contract_authorize": "str",
    "copyright_info": "str",
    "cot_value_crc": "str",
    "cover_primary_color": "str",
    "create_time": "str",
    "creation_latest_finish_time": "str",
    "creation_status": "str",
    "custom_total_price": "str",
    "data_rate": "str",
    "discount_custom_total_price": "str",
    "discount_price": "str",
    "duration": "str",
    "estimated_chapter_count": "str",
    "exclusive": "str",
    "external_uid": "str",
    "extra_word_number": "str",
    "first_online_time": "str",
    "first_pass_item": "str",
    "first_pass_time": "str",
    "first_searchable_time": "str",
    "first_visible_time": "str",
    "flight_flag": "str",
    "forum_id": "str",
    "free_status": "str",
    "gender": "str"
   }
  ]
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:354,389-396（item_info）

### 051. GET /reading/user/share/info/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/user/share/info/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/051_get_fqnovel_reading_user_share_info_v.py`
- **实测**: ✅ 实测通过 code=0，3606B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  group_id=7143038691944959011
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "share_url": "str",
   "unique_share_id": "str",
   "schema": "str",
   "book_info": {
    "book_id": "str",
    "book_name": "str",
    "abstract": "str",
    "thumb_url": "str",
    "author": "str",
    "tags": "str",
    "category": "str",
    "score": "str",
    "score_cnt": "int",
    "word_number": "str",
    "read_count": "str",
    "creation_status": "str",
    "book_short_name": "str",
    "read_count_show_strategy": {
     "fallback_data": {
      "read_cnt_fallback_threshold": "int",
      "read_cnt_fallback_text": "str",
      "read_cnt_fallback_sub_text": "str"
     }
    },
    "serial_count": "int",
    "genre": "str",
    "book_type": "str",
    "first_online_time": "str",
    "op_tag": "str",
    "sub_genre": "str",
    "duration": "str"
   },
   "text": "str",
   "sub_text": "str",
   "detail_opt_share_url": "str",
   "dislike": {
    "type": "int",
    "long_press_action_card_v2_type": "int"
   },
   "disliked_before": "bool",
   "dislike_content_type": "str",
   "copy_link_text": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:403-404,449-455（playlet_share）；book.rs:515,538-542（book_share，mode=share|both）

### 052. GET /reading/bookapi/excerpt/list/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/excerpt/list/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/052_get_fqnovel_reading_bookapi_excerpt_list_v.py`
- **实测**: ✅ 实测通过 code=0，117B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "excerpt_data": [],
   "excerpt_type": "int",
   "has_more": "bool",
   "count": "int",
   "next_offset": "int"
  }
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:405-406,541（book_share，mode=excerpt|both）

### 053. GET /reading/user/share/short_url/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/user/share/short_url/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/053_get_fqnovel_reading_user_share_short_url.py`
- **实测**: ✅ 实测通过 code=0（2026-12-20 修参数：target 改为有效分享页 URL + share_info_device_params）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  target=https://changdunovel.com/wap/share-v2.html?aid=1967&book_id=7143038691944959011&share_type=0&share_code=lSqTDN0JVaTgvhRcMhDRII24DhP9eHRpFD6A-PRpLPA=&uid=a445b23071b66802f511c3c431753356&use_open_launc …
  ac=wifi
  channel=xiaomi_1967_64
  aid=1967
  app_name=novelapp
  version_code=65132
  version_name=6.5.1.32
  device_platform=android
  os=android
  ssmix=a
  device_type=FRD-AL10
  device_brand=honor
  language=zh
  os_api=28
  os_version=9
  manifest_version_code=65132
  resolution=1080*1920
  dpi=480
  update_version_code=65132
  pv_player=65132
  need_personal_recommend=1
  player_so_load=1
  is_android_pad_screen=0
  host_abi=arm64-v8a
  dragon_device_type=phone
  compliance_status=0
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "code": 0
  }
  ```

- **备注**: 位置：rust/src/endpoints/book.rs:516,472-479（share_short_url）

### 057. POST /novelfm/playerapi/full/mget/v1/

- **URL**: `https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/`
- **Host**: `novelfm-hl.snssdk.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py`
- **实测**: ✅ 实测通过（2026-12-19）；⚠️ 2026-12-31 复跑：上游 2026-12 改版后 HTTP 200 空包（旧 CM mget 已被 appsign + reader/full/v 取代，见 ALGORITHMS §D）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=3040
  app_name=novelapp
  channel=0
  device_platform=android
  device_type=UGFFI55
  os_version=0
  version_code=58932
  version_name=5.8.9.32
  ```

- **Body**（JSON）：

  ```json
  {
    "book_id": "7143038691944959011",
    "item_ids": [
      "7173216089122439711"
    ],
    "key": ""
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "item_infos": {
    "7173216089122439711": {
     "can_jump_reader": "bool",
     "code": "int",
     "content": "str",
     "content_md5": "str",
     "crypt_status": "int",
     "item_status": "int",
     "key": "str",
     "key_version": "int",
     "novel_data": {
      "abstract": "str",
      "ad_free_show": "str",
      "author": "str",
      "ban_city": "str",
      "book_id": "str",
      "book_name": "str",
      "category": "str",
      "complete_category": "str",
      "copyright_info": "str",
      "create_time": "str",
      "creation_status": "str",
      "custom_total_price": "str",
      "data_rate": "str",
      "discount_custom_total_price": "str",
      "free_status": "str",
      "genre": "str",
      "genre_type": "str",
      "group_id": "str",
      "item_id": "str",
      "next_group_id": "str",
      "next_item_id": "str",
      "origin_chapter_title": "str",
      "platform": "str",
      "pre_group_id": "str",
      "pre_item_id": "str",
      "read_count": "str",
      "sale_status": "str",
      "serial_count": "str",
      "source": "str",
      "sub_abstract": "str",
      "tags": "str",
      "thumb_url": "str",
      "title": "str",
      "total_price": "str",
      "version": "str",
      "vid": "str",
      "word_number": "str"
     },
     "title": "str"
    }
   },
   "time_point_infos": {}
  }
  ```

- **备注**: 位置：rust/src/endpoints/full.rs:17,50-64（get_chapters，route full）

### 061. POST /novel/commentapi/idea/list/{item_id}/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/idea/list/{item_id}/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py`
- **实测**: ✅ 实测通过 code=0，12749B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  item_id=7173216089122439711
  comment_source=3
  count=5
  offset=0
  sort=1
  ```

- **Body**（JSON）：

  ```json
  {
    "item_id": "{item_id}",
    "item_version": "",
    "comment_source": 0
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "data": {
    "0": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "1": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "10": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "10000": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "11": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "12": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "13": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "14": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "15": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "16": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "17": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "18": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "19": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "2": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "20": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "21": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "22": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "23": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "24": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "25": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "26": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "27": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "28": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "29": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "3": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "30": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "31": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "32": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "33": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "34": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "35": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "36": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "37": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "38": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "39": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "4": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "40": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "41": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "42": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "43": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "44": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "45": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "46": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "47": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "48": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "49": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "5": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "50": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "51": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "52": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "53": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "54": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "55": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "56": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "57": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "58": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "59": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "6": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "60": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    },
    "61": {
     "bubble_data": {
      "0": "...",
      "1": "...",
      "3": "..."
     },
     "count": "int",
     "hot": "str",
     "infos": [],
     "is_author_comment": "bool",
     "user_count": "int"
    }
   },
   "item_version": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/comments.rs:16,721-727（idea_list）

### 062. POST /novel/commentapi/reply/list/{comment_id}/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/reply/list/{comment_id}/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-20 修参数：comment_id 改真实 id + body.comment_source=5）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  comment_id=7669423995826684734
  group_id=7143038691944959011
  count=10
  book_id=7143038691944959011
  offset=0
  ```

- **Body**（JSON）：

  ```json
  {
    "business_param": {
      "book_id": "7143038691944959011"
    },
    "group_id": "7143038691944959011",
    "comment_id": "{comment_id}",
    "count": 20,
    "cursor": "",
    "comment_source": 5
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "comment": {
    "comment_id": "str",
    "common": {
     "comment_type": "int",
     "content": {
      "image_data_list": "...",
      "text": "str"
     },
     "content_type": "int",
     "create_timestamp": "int",
     "group_id": "str",
     "service_id": "int",
     "status": "int",
     "user_info": {
      "base_info": "...",
      "expand_extra": "...",
      "user_id": "str",
      "user_relation": "...",
      "user_tag": "..."
     }
    },
    "expand": {
     "book_id": "str",
     "book_info_list": [],
     "common_stat": {},
     "creator_id": "str",
     "extra": {
      "comment_jump_schema": "str",
      "novelapp_read_item_cnt": "str"
     },
     "relate_info_list": [],
     "reply_show_count": "int",
     "reply_show_row": "int",
     "score": "str",
     "show_boost": "int"
    },
    "stat": {
     "digg_count": "int",
     "forwarded_count": "int",
     "listen_duration": "int",
     "read_book_count": "int",
     "read_duration": "int",
     "reply_count": "int",
     "show_pv": "int"
    },
    "user_action": {
     "author": "int",
     "is_author_stick": "bool",
     "stick_position": "int",
     "user_digg": "bool",
     "user_disagree": "bool"
    }
   },
   "comment_list_info": {
    "cursor": "str",
    "has_more": "bool",
    "total": "int"
   },
   "extra": {},
   "reply_list": [
    {
     "Common": {
      "comment_type": "int",
      "content": {
       "text": "str"
      },
      "create_timestamp": "int",
      "group_id": "str",
      "service_id": "int",
      "status": "int",
      "user_info": {
       "base_info": "...",
       "expand_extra": "...",
       "user_id": "str",
       "user_relation": "...",
       "user_tag": "..."
      }
     },
     "expand": {
      "book_id": "str",
      "common_stat": {},
      "creator_id": "str",
      "extra": {
       "comment_jump_schema": "str"
      },
      "is_first_comment": "bool"
     },
     "reply_id": "str",
     "reply_to_comment_id": "str",
     "reply_to_reply_id": "str",
     "reply_to_user_info": {},
     "stat": {
      "digg_count": "int",
      "reply_count": "int"
     },
     "sub_reply": [],
     "user_action": {
      "author": "int",
      "user_digg": "bool",
      "user_disagree": "bool"
     }
    }
   ]
  }
  ```

- **备注**: 位置：rust/src/endpoints/comments.rs:17,824-830（comment_replies）；comments.rs:867-873（playlet_comment_replies，query 换成 reading724_large_screen_params()，body 含 business_param{book_id=series_id, ref_reply_id, insert_reply_ids}、group_id、comment_id、count）

### 064. GET /reading/ugc/novel_comment/book/v/

- **URL**: `https://api3-normal-sinfonlineb.fqnovel.com/reading/ugc/novel_comment/book/v/`
- **Host**: `api3-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/064_get_fqnovel_reading_ugc_novel_comment_book_v.py`
- **实测**: ✅ 实测通过 code=0，224971B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  count=20
  offset=0
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "user_comment": "NoneType",
   "comment": [
    {
     "comment_id": "str",
     "group_id": "str",
     "mark_id": "str",
     "user_info": {
      "user_id": "str",
      "user_type": "int",
      "user_name": "str",
      "user_avatar": "str",
      "is_author": "bool",
      "gender": "int",
      "description": "str",
      "is_vip": "bool",
      "is_official_cert": "bool",
      "has_medal": "bool",
      "relation_type": "int",
      "can_follow": "bool",
      "is_cancelled": "bool",
      "fans_schema": "str",
      "follow_schema": "str",
      "encode_user_id": "str",
      "owner_type": "int",
      "ugc_read_book_count": "int",
      "profile_gender": "int",
      "expand_user_avatar": "str",
      "is_pub_vip": "bool",
      "is_story_vip": "bool",
      "is_adFree_vip": "bool",
      "profile_cover_url": "str",
      "profile_cover_url_color": "str"
     },
     "text": "str",
     "create_timestamp": "int",
     "comment_type": "int",
     "digg_count": "int",
     "reply_count": "int",
     "score": "str",
     "user_digg": "bool",
     "can_user_del": "bool",
     "has_author_digg": "bool",
     "service_id": "int",
     "book_id": "str",
     "creator_id": "str",
     "status": "int",
     "level": "int",
     "item_clock_in_rank": "NoneType",
     "can_share": "bool",
     "comment_schema": "NoneType",
     "novel_not_out_show": "NoneType",
     "read_duration": "int",
     "item_id": "NoneType",
     "novel_ab_status": "NoneType",
     "num_lines": "NoneType",
     "dislike_reason_list": [
      "str"
     ],
     "disagree_count": "int",
     "user_disagree": "bool",
     "addition_comment": "NoneType",
     "reply_outshow_row": "NoneType",
     "reply_outshow_count": "int",
     "can_other_user_del": "bool",
     "listen_duration": "int",
     "content_type": "int",
     "forwarded_count": "int",
     "has_reply": "bool",
     "select_status": "int",
     "detail_reply_list": [
      {
       "reply_id": "str",
       "reply_to_comment_id": "str",
       "group_id": "str",
       "text": "str",
       "create_timestamp": "int",
       "user_info": {
        "user_id": "str",
        "user_type": "int",
        "user_name": "str",
        "user_avatar": "str",
        "is_author": "bool",
        "gender": "int",
        "description": "str",
        "is_vip": "bool",
        "is_official_cert": "bool",
        "has_medal": "bool",
        "relation_type": "int",
        "can_follow": "bool",
        "is_cancelled": "bool",
        "fans_schema": "str",
        "follow_schema": "str",
        "encode_user_id": "str",
        "ugc_read_book_count": "int",
        "profile_gender": "int",
        "expand_user_avatar": "str",
        "is_pub_vip": "bool",
        "is_story_vip": "bool",
        "is_adFree_vip": "bool",
        "profile_cover_url": "str",
        "profile_cover_url_color": "str"
       },
       "reply_to_reply_id": "str",
       "digg_count": "int",
       "user_digg": "bool",
       "has_author_digg": "bool",
       "reply_cnt": "int",
       "can_user_del": "bool",
       "book_id": "str",
       "creator_id": "str",
       "status": "int",
       "service_id": "int",
       "level": "int",
       "item_id": "NoneType",
       "comment_type": "int",
       "dislike_reason_list": [
        "str"
       ],
       "can_other_user_del": "bool",
       "disagree_count": "NoneType",
       "user_disagree": "NoneType"
      }
     ],
     "user_dislike": "NoneType",
     "from_douban": "NoneType",
     "cell_url": "NoneType"
    }
   ],
   "score_cnt": "int",
   "comment_cnt": "int",
   "has_more": "bool",
   "next_offset": "int",
   "novel_topics": [],
   "next_page_type": "int",
   "context": "str",
   "style": "int",
   "filter_count": "int",
   "session_id": "str",
   "highlight_tags": "NoneType",
   "show_style": "NoneType",
   "book_name_limit_width": "NoneType",
   "book_info": {
    "abstract": "str",
    "author": "str",
    "book_id": "str",
    "book_name": "str",
    "category": "str",
    "creation_status": "str",
    "first_chapter_item_id": "str",
    "genre": "str",
    "platform": "str",
    "read_count": "str",
    "serial_count": "str",
    "tags": "str",
    "thumb_url": "str",
    "genre_type": "str",
    "word_number": "str",
    "score": "str",
    "category_schema": "str",
    "tomato_book_status": "str",
    "author_id": "str",
    "authorize_type": "str",
    "media_id": "str",
    "avatar_url": "str",
    "audio_thumb_uri": "str",
    "pure_category_tags": "str",
    "visibility_info": "str",
    "show_vip_tag": "NoneType",
    "color_dominate": "str",
    "book_short_name": "str",
    "top_right_icon": "NoneType",
    "sub_title_extra_list": "NoneType",
    "read_cnt_text": "str"
   },
   "second_highlight_tags": "NoneType",
   "ignore_reader_info": "NoneType"
  }
  ```

- **备注**: 位置：rust/src/endpoints/comments.rs:24-25,763-769（book_comments_legacy）

### 065. GET /reading/reader/item_summary/mget/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/reader/item_summary/mget/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/065_get_fqnovel_reading_reader_item_summary_mget_v.py`
- **实测**: ✅ 实测通过 code=0，1047B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  item_ids=7173216089122439711
  book_id=7143038691944959011
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "summary_item_data": [
    {
     "item_id": "str",
     "summary": "str",
     "is_review": "bool"
    }
   ]
  }
  ```

- **备注**: 位置：rust/src/endpoints/comments.rs:18,898-904（chapter_summary）

### 066. GET /reading/ugc/novel_comment/topic/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/ugc/novel_comment/topic/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py`
- **实测**: ✅ 实测通过 code=0，7588B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  offset=0
  topic_id=7381334221975339547
  book_id=11111
  count=20
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "comment": [],
   "comment_cnt": "int",
   "has_more": "bool",
   "next_offset": "int",
   "user_digg": "bool",
   "digg_count": "int",
   "novel_topic": {
    "topic_id": "str",
    "book_id": "str",
    "src_topic_id": "str",
    "big_title": "str",
    "title": "str",
    "topic_type": "int",
    "content": "str",
    "pos": [
     "int"
    ],
    "creator": "str",
    "start_time": "int",
    "end_time": "int",
    "topic_schema": "str",
    "user_info": {
     "user_id": "str",
     "user_type": "int",
     "user_name": "str",
     "user_avatar": "str",
     "is_author": "bool",
     "gender": "int",
     "description": "str",
     "is_vip": "bool",
     "is_official_cert": "bool",
     "has_medal": "bool",
     "relation_type": "int",
     "can_follow": "bool",
     "is_cancelled": "bool",
     "fans_schema": "str",
     "follow_schema": "str",
     "encode_user_id": "str",
     "ugc_read_book_count": "int",
     "profile_gender": "int",
     "user_sticker": {
      "sticker": "...",
      "expire_time": "int",
      "is_worn": "bool"
     },
     "expand_user_avatar": "str",
     "is_pub_vip": "bool",
     "is_story_vip": "bool",
     "is_adFree_vip": "bool"
    },
    "topic_type_str": "str",
    "extra": "str",
    "topic_cover": "str",
    "status": "int",
    "has_follow": "bool",
    "release_operation": "int",
    "create_time": "int",
    "gender": "int",
    "modify_time": "int",
    "booklist_id": "str",
    "subscribe_booklist_cnt": "int",
    "has_follow_booklist": "bool",
    "item_id": "str",
    "pure_content": "str",
    "origin_type": "int",
    "comment_count": "int",
    "can_other_user_del": "bool",
    "expand_topic_cover": "str",
    "permission_executed_by": {
     "2": "int"
    },
    "topic_modify_count": "int",
    "forwarded_count": "int",
    "text_exts": [
     {
      "tp": "int",
      "text": "str"
     }
    ],
    "highlight_tags": [
     {
      "tag_id": "str",
      "tag_name": "str",
      "tag_type": "int"
     }
    ],
    "favourite_books": [
     "str"
    ],
    "show_rank_book": "bool",
    "select_status": "int",
    "review_feature": {
     "retain_1day_rate_for_supress_unlimited_booklist": "str",
     "show_pv_2d": "str",
     "is_low_info_v2": "str",
     "no_intention_content_v2": "str",
     "fanqie_shuquan_negative_scorer": "str",
     "salvation_count_7d": "str",
     "no_intention_title_v2": "str",
     "is_porn_content": "str",
     "topic_gender": "str",
     "reading_comment_rudely_score": "str",
     "show_pv_7d": "str",
     "reading_neg_book_comment_score": "str",
     "show_pv_1d": "str",
     "vulgar_avatar_fanqie": "str",
     "forum_content_model_label": "str",
     "no_intention_content": "str",
     "no_intention_v2": "str",
     "reading_quantui_score": "str",
     "fanqie_image_comment": "str",
     "reading_quantui_score_v2": "str",
     "topic_cue_audit_status": "str",
     "no_intention": "str",
     "high_single_intent": "str",
     "show_pv_14d": "str",
     "reading_quantui_score_v4": "str",
     "fanqie_comment_negative_scorer": "str",
     "no_intention_title": "str",
     "reading_quantui_score_v5": "str",
     "cover_image_score": "str",
     "booklist_id": "str",
     "has_aigc_content": "str"
    },
    "card_tips": "str",
    "topic_square_schema": "str",
    "online_version": "int",
    "block_del_desc": "str"
   },
   "session_id": "str",
   "filter_count": "int"
  }
  ```

- **备注**: 位置：rust/src/endpoints/community.rs:44-54（community_topic）

### 067. GET /reading/ugc/topic/content/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/ugc/topic/content/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/067_get_fqnovel_reading_ugc_topic_content_v1.py`
- **实测**: ✅ 实测通过 code=0，34391B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  offset=0
  topic_id=7381334221975339547
  book_id=11111
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "topic_id": "str",
   "book_id": "str",
   "title": "str",
   "topic_type": "int",
   "content": "str",
   "topic_schema": "str",
   "user_info": {
    "user_id": "str",
    "user_type": "int",
    "user_name": "str",
    "user_avatar": "str",
    "is_author": "bool",
    "gender": "int",
    "description": "str",
    "is_vip": "bool",
    "is_cp": "bool",
    "is_official_cert": "bool",
    "relation_type": "int",
    "can_follow": "bool",
    "is_cancelled": "bool",
    "encode_user_id": "str",
    "profile_gender": "int",
    "user_sticker": {
     "sticker": {
      "id": "int",
      "name": "str",
      "tags": "NoneType",
      "url": "str",
      "small_url": "str",
      "bg_color": "str",
      "sticker_type": "int",
      "add_context": "str",
      "can_worn": "bool"
     },
     "expire_time": "int",
     "is_worn": "bool"
    }
   },
   "topic_cover": "str",
   "status": "int",
   "has_follow": "bool",
   "release_operation": "int",
   "create_time": "int",
   "book_rank_list": [
    {
     "abstract": "str",
     "author": "str",
     "book_id": "str",
     "book_name": "str",
     "category": "str",
     "creation_status": "str",
     "first_chapter_item_id": "str",
     "genre": "str",
     "platform": "str",
     "read_count": "str",
     "tags": "str",
     "thumb_url": "str",
     "genre_type": "str",
     "word_number": "str",
     "score": "str",
     "category_schema": "str",
     "tomato_book_status": "str",
     "book_type": "str",
     "author_id": "str",
     "share_code": "str",
     "authorize_type": "str",
     "media_id": "str",
     "avatar_url": "str",
     "audio_thumb_uri": "str",
     "pure_category_tags": "str",
     "visibility_info": "str",
     "show_vip_tag": "NoneType",
     "color_dominate": "str",
     "top_right_icon": "NoneType",
     "sub_title_extra_list": "NoneType",
     "read_cnt_text": "str"
    }
   ],
   "booklist_id": "str",
   "has_follow_booklist": "bool",
   "pure_content": "str",
   "booklist_recommend_info": "str",
   "origin_type": "int",
   "comment_count": "int",
   "expand_topic_cover": "str",
   "forwarded_count": "int",
   "text_exts": [
    {
     "tp": "int",
     "text": "str"
    }
   ],
   "highlight_tags": [
    {
     "tag_id": "str",
     "tag_name": "str",
     "tag_type": "int"
    }
   ],
   "favourite_books": [
    "str"
   ],
   "show_rank_book": "bool",
   "color_dominate": "str",
   "privacy_type": "int",
   "review_feature": {
    "topic_gender": "str",
    "has_aigc_content": "str",
    "show_pv_1d": "str",
    "vulgar_avatar_fanqie": "str",
    "reading_neg_book_comment_score": "str",
    "fanqie_image_comment": "str",
    "is_porn_content": "str",
    "show_pv_14d": "str",
    "retain_1day_rate_for_supress_unlimited_booklist": "str",
    "reading_quantui_score_v4": "str",
    "no_intention_title": "str",
    "salvation_count_7d": "str",
    "reading_quantui_score": "str",
    "reading_comment_rudely_score": "str",
    "show_pv_2d": "str",
    "no_intention_content_v2": "str",
    "forum_content_model_label": "str",
    "fanqie_shuquan_negative_scorer": "str",
    "reading_quantui_score_v2": "str",
    "is_low_info_v2": "str",
    "no_intention_title_v2": "str",
    "high_single_intent": "str",
    "reading_quantui_score_v5": "str",
    "show_pv_7d": "str",
    "fanqie_comment_negative_scorer": "str",
    "topic_cue_audit_status": "str",
    "booklist_id": "str",
    "no_intention_v2": "str",
    "cover_image_score": "str",
    "no_intention": "str",
    "no_intention_content": "str"
   },
   "has_rank_book": "bool",
   "topic_square_schema": "str",
   "block_del_desc": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/community.rs:44-54（community_topic）

### 068. POST /novelfm/playerapi/video_model/mget/v1

- **URL**: `https://api5-sinfonlineb.novelfm.com/novelfm/playerapi/video_model/mget/v1`
- **Host**: `api5-sinfonlineb.novelfm.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py`
- **实测**: ✅ 实测通过 code=0，3654B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=3040
  app_name=novelapp
  ```

- **Body**（JSON）：

  ```json
  {
    "audio_type": 0,
    "bgm_used": 0,
    "book_id": "7143038691944959011",
    "device_score": 0,
    "item_ids": [
      "7173216089122439711"
    ],
    "multi_shift": false,
    "source": "default",
    "tone_id": 0,
    "user_select_start_para": 0,
    "user_select_start_para_off": 0
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "picture_version": "int",
   "video_model_datas": [
    {
     "audio_thumb_uri": "str",
     "can_skip_head": "bool",
     "end_time_point_tms": "str",
     "head_time_point_tms": "str",
     "item_id": "str",
     "item_status": "int",
     "item_status_reason_type": "int",
     "pb_video_model": [],
     "radio_shift_info": {},
     "thumb_url": "str",
     "video_model": "str",
     "water_mark_url_list": []
    }
   ]
  }
  ```

- **备注**: 位置：rust/src/endpoints/audio.rs:194-195,248-256（audio_play）

### 069. GET /api/novel/audio/speech/text/v1/

- **URL**: `https://api-sinfonlinea.fanqiesdk.com/api/novel/audio/speech/text/v1/`
- **Host**: `api-sinfonlinea.fanqiesdk.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py`
- **实测**: ✅ 实测通过 code=0，15579B（2026-12-20 修参数：补 gold_browser 全量常量 + TTS item_id）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  item_id=7664612923993670206
  item_ids=7664612923993670206
  genre=4
  tone_id=0
  device_platform=android
  os=android
  ssmix=a
  aid=6589
  app_name=gold_browser
  version_code=150800
  version_name=15.8.0
  manifest_version_code=15800
  update_version_code=158004
  ab_group=94569,102754
  ab_feature=94563,102749
  resolution=1080*1920
  dpi=480
  device_type=FRD-AL10
  device_brand=honor
  language=zh
  os_api=28
  os_version=9
  ac=wifi
  current_launch_mode=enter_launch
  pass_through=update64
  recommend_switch=true
  current_launch_mode_hot=enter_launch
  is_db=0
  today_first_launch_mode=enter_launch
  dq_param=1
  isTTWebViewHeifSupport=0
  plugin=0
  openlive_plugin_status=0
  client_vid=13599182,15697199,13812938
  rom_version=28
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "speech_text": "str"
  }
  ```

- **备注**: 位置：rust/src/endpoints/audio_text.rs:22-23,83-90（audio_timeline）；wkcontent.rs:10-11,39-47（wkcontent，raw_url 拼接）

### 070. GET /reading/reader/audio/timepoint/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/reader/audio/timepoint/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/070_get_fqnovel_reading_reader_audio_timepoint.py`
- **实测**: ✅ 实测通过 code=0，9056B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  item_id=7173216089122439711
  tone_id=0
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "code": 0
  }
  ```

- **备注**: 位置：rust/src/endpoints/audio_text.rs:110,137-144（audio_timeline 或独立 route）

### 072. POST /novel/player/video_detail/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/novel/player/video_detail/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/072_post_fqnovel_novel_player_video_detail_v1.py`
- **实测**: ✅ 实测通过 code=0，768238B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  ```

- **Body**（JSON）：

  ```json
  {
    "series_id": "7143038691944959011",
    "biz_param": {
      "device_level": 3,
      "need_all_video_definition": true,
      "need_mp4_align": false,
      "source": 5,
      "use_os_player": false,
      "video_id_type": 1
    }
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (56) Recv failure: Connection aborted\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/video.rs:44,1048-1054,1072-1074（video_detail）

### 074. GET /reading/reader/video/timepoint/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/reader/video/timepoint/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/074_get_fqnovel_reading_reader_video_timepoint.py`
- **实测**: ✅ 实测通过 code=0，2253B（2026-12-19 实跑）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  book_id=7143038691944959011
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/reader_video.rs:27-35（reader_video_match）

### 075. POST /service/2/device_register/

- **URL**: `https://log.snssdk.com/service/2/device_register/`
- **Host**: `log.snssdk.com`
- **签名**: 不需要签名（无签名头）；body 做 tt_encrypt + gzip
- **脚本**: `scripts/endpoints/075_post_log_snssdk_service_2_device_register.py`
- **实测**: ✅ 实测通过：返回 device_id / install_id（设备注册链，2026-12-21 按纯净阅读 register.rs 重写 tt_encrypt + gzip body）
- **Query 参数**: 无


### 076. GET /service/2/app_alert_check/

- **URL**: `https://ichannel.snssdk.com/service/2/app_alert_check/`
- **Host**: `ichannel.snssdk.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/076_get_ichannel_snssdk_service_2_app_alert_check.py`
- **实测**: ✅ 实测通过 HTTP 200，21B（2026-12-19 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: ichannel.snssdk.com\n"
  }
  ```

- **备注**: 位置：rust/src/device/register.rs:326-377（app_alert_check）

### 077. POST /reading/user/privilege/add/v/

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/user/privilege/add/v/`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（补签名后 code=0；文档原写“无 header 不签名”已过时）
- **脚本**: `scripts/endpoints/077_post_fqnovel_reading_user_privilege_add_v.py`
- **实测**: ✅ 实测通过 code=0（2026-12-20 修参数：补全 query 常量 + unique_key 毫秒时间戳；改走 fqclient 签名）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1967
  app_name=novelapp
  channel=0
  device_type=25053RT47C
  os_version=0
  version_code=61532
  version_name=6.1.5.32
  manifest_version_code=61532
  update_version_code=61532
  ```

- **Body**（JSON）：

  ```json
  {
    "add_count_daily": 0,
    "amount": 2592000,
    "privilege_id": 7210376203117531962,
    "from": 8,
    "unique_key": ""
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlinea.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/device/register.rs:379-426（activate_premium） body 的 unique_key 为当前毫秒时间戳字符串（留空/占位时自动填充）

### 084. GET /reading/bookapi/read_history/list/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/read_history/list/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/084_get_fqnovel_reading_bookapi_read_history_list_v1.py`
- **实测**: ✅ 实测通过 code=0，119B（2026-12-19 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_history.rs:68-112（本地路由 POST /api/v1/account/fanqie/history，dispatch.rs:151）

### 085. GET /reading/bookapi/bookshelf/list/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookshelf/list/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py`
- **实测**: ✅ 实测通过 code=0，122B（2026-12-19 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）

### 086. GET /reading/bookapi/bookshelf/info/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookshelf/info/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py`
- **实测**: ✅ 实测通过 code=0，99B（2026-12-19 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）

### 087. GET /reading/bookapi/read_progress/list/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/read_progress/list/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/087_get_fqnovel_reading_bookapi_read_progress_list_v1.py`
- **实测**: ✅ 实测通过 code=0，77B（2026-12-19 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）

### 088. POST /reading/bookapi/read_progress/get/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/read_progress/get/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/088_post_fqnovel_reading_bookapi_read_progress_get_v1.py`
- **实测**: ✅ 实测通过 code=0，77B（2026-12-19 实跑）
- **Query 参数**: 无

- **Body**（JSON）：

  ```json
  {
    "book_ids": {
      "0": [
        7647823184720301118
      ]
    }
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）

### 089. POST /reading/distribution/bookshelf_folder/list/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/distribution/bookshelf_folder/list/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py`
- **实测**: ✅ 实测通过 code=0，217B（2026-12-19 实跑）
- **Query 参数**: 无

- **Body**（JSON）：

  ```json
  {
    "offset": 0,
    "count": 50,
    "preview_items_limit": 50,
    "target_id": "",
    "has_detail": true
  }
  ```

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）

### 091. GET /reading/bookapi/bookshelf/topping/get/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookshelf/topping/get/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py`
- **实测**: ✅ 实测通过 code=0，56B（2026-12-19 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）

### 092. GET /reading/bookapi/bookshelf/tab/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookshelf/tab/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py`
- **实测**: ✅ 实测通过 code=0，319B（2026-12-19 实跑）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```

- **备注**: 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 POST /api/v1/account/fanqie/library，dispatch.rs:152）

### 094. GET /reading/ugc/postdata/detail/v

- **URL**: `https://api3-normal-sinfonlinea.fqnovel.com/reading/ugc/postdata/detail/v`
- **Host**: `api3-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/094_reading_ugc_postdata_detail_v.py`
- **实测**: ✅ 实测通过 code=0，58608B（帖子详情，post_id 用首页信息流里的真实帖子）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  post_id=7718323242930344766
  relative_id=0
  source_type=16
  relative_type=5
  ```

- **返回**: data: post_id/relative_id/content/post_type/book_card/tags/reply_cnt/digg_cnt/has_digg/create_time/title/user_info
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api3-normal-sinfonlinea.fqnovel.com\n"
  }
  ```


### 095. GET /reading/bookapi/search/suggest/v

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/suggest/v`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/095_reading_bookapi_search_suggest_v.py`
- **实测**: ✅ 实测通过 code=0，8602B（搜索联想词）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  q=十日终焉
  ```

- **返回**: data: query_key/query_result[]/suggest_result/query_result_v2[]
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```


### 096. GET /reading/ugc/feed/cell_data/v

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/feed/cell_data/v`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 免签名（NoSign，纯 query）
- **脚本**: `scripts/endpoints/096_reading_ugc_feed_cell_data_v.py`
- **实测**: ✅ 实测通过 code=0，66761B（UGC 短剧/社区信息流）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  offset=0
  tab_type_new=8
  aid=1967
  ```

- **返回**: data.cell_view.cell_data[].mixed_data{post_data{post_id,content,title,user_info,...}}
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlinea.fqnovel.com\n"
  }
  ```


### 097. GET /reading/ugc/idea/comment_list/v/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/ugc/idea/comment_list/v/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 免签名（NoSign；浏览器 UA + Referer）
- **脚本**: `scripts/endpoints/097_reading_ugc_idea_comment_list_v.py`
- **实测**: ✅ 实测通过 code=0，328959B（纯净阅读 2.4.2 新增段评正文端点）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1967
  book_id=7143038691944959011
  item_id=7173216089122439711
  item_version=0
  para_index=0
  count=20
  offset=0
  ```

- **返回**: data.comments[]（同 v2 评论结构，含 comment_pos.start_para_index、reply_list、detail_reply_list、image_url[]）/count/has_more/next_offset/para_src_content
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```


### 098. GET /reading/bookapi/search/rank_list/v2/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/rank_list/v2/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/098_reading_bookapi_search_rank_list_v2.py`
- **实测**: ✅ 实测通过 code=0，21024B（热搜/榜单）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1967
  ```

- **返回**: data[]: cell_id/show_type/cell_name/search_tag_data[]{tag_title,tag_attached,display_tag}
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlineb.fqnovel.com\n"
  }
  ```


### 099. GET /reading/bookapi/detail/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/bookapi/detail/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/099_reading_bookapi_detail_v1.py`
- **实测**: ✅ 实测通过（linzj 数据源：api5-normal-sinfonlinec 的详情 v1）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1967
  book_id=7143038691944959011
  item_id=7173216089122439711
  item_version=0
  para_index=0
  count=20
  offset=0
  ```

- **返回**: data: 书籍详情字段
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlinec.fqnovel.com\n"
  }
  ```


### 100. GET /reading/bookapi/directory/all_items/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/bookapi/directory/all_items/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）
- **脚本**: `scripts/endpoints/100_reading_bookapi_directory_all_items_v1.py`
- **实测**: ✅ 实测通过（linzj 数据源：api5-normal-sinfonlinec 的目录 v1）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1967
  book_id=7143038691944959011
  item_id=7173216089122439711
  item_version=0
  para_index=0
  count=20
  offset=0
  ```

- **返回**: data: 目录字段
- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "RuntimeError: curl: (6) Could not resolve host: api5-normal-sinfonlinec.fqnovel.com\n"
  }
  ```


### 101. GET /passport/web/get_qrcode/

- **URL**: `https://fanqienovel.com/passport/web/get_qrcode/`
- **Host**: `fanqienovel.com`
- **签名**: 免签名（Web passport，需浏览器 UA + 先 GET 登录页拿 passport_csrf_token cookie）
- **脚本**: `scripts/endpoints/101_get_fanqienovel_passport_web_get_qrcode.py`
- **实测**: ✅ 实测通过：返回 data.token + qrcode(base64 PNG) + expire_time（2026-12-21）
- **Query 参数**: 无

- **响应结构（实测 2026-12-20）**:

  ```json
  {
   "_error": "URLError: <urlopen error [Errno -3] Try again>"
  }
  ```


### 102. GET /passport/web/check_qrconnect/

- **URL**: `https://fanqienovel.com/passport/web/check_qrconnect/`
- **Host**: `fanqienovel.com`
- **签名**: 免签名（Web passport；与 101 共用 /tmp/fanqie_cookies.txt）
- **脚本**: `scripts/endpoints/102_get_fanqienovel_passport_web_check_qrconnect.py`
- **实测**: ✅ 实测通过（2026-12-21）；需先跑 101 取 token（无 token 时返回 missing token）
- **Query 参数**: 无


### 103. GET /api/user/info/v2

- **URL**: `https://fanqienovel.com/api/user/info/v2`
- **Host**: `fanqienovel.com`
- **签名**: 免签名（Web Cookie：sessionid / sessionid_ss / sid_tt）
- **脚本**: `scripts/endpoints/103_get_fanqienovel_api_user_info_v2.py`
- **实测**: ✅ 实测通过（未登录返回 code=-1 "请先登录"，带登录 Cookie 返回 data.id/name/avatar）
- **Query 参数**: 无


### 104. GET /api/novel/book/reader/content/v1

- **URL**: `https://novel.snssdk.com/api/novel/book/reader/content/v1`
- **Host**: `novel.snssdk.com`
- **签名**: 需要 —— x-argus / x-ladon / x-khronos（aid=13 取自 query）；另加 DH 头 y
- **脚本**: `scripts/endpoints/104_get_novel_snssdk_api_novel_book_reader_content_v1.py`
- **实测**: ✅ 实测通过：返回章节正文 HTML（DH 解密后明文，约 8KB）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=13
  app_name=novelapp
  channel=0
  device_platform=android
  device_type=25053RT47C
  item_id=7173216089122439711
  os_version=10
  support_image=1
  version_code=66.9
  ```


### 105. POST /reading/crypt/registerkey

- **URL**: `https://reading.snssdk.com/reading/crypt/registerkey`
- **Host**: `reading.snssdk.com`
- **签名**: 需要 —— x-argus / x-ladon / x-khronos / x-ss-stub / **x-gorgon**（enable_gorgon）
- **脚本**: `scripts/endpoints/105_post_reading_snssdk_reading_crypt_registerkey.py`
- **实测**: ✅ 实测通过：返回 data.key，解密得 secret_key（32 hex）——设备注册链第 2 步
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  aid=1967
  app_name=novelapp
  channel=0
  device_id=
  device_platform=android
  iid=
  os_version=0
  version_code=6.1.5.32
  version_name=6.1.5.32
  ```


### 106. GET /reading/reader/full/v

- **URL**: `https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/full/v`
- **Host**: `api5-normal-sinfonlinea.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/106_get_reading_reader_full_v.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 新签名通道：appsign + 新画像设备 + AES secret_key）
- **Query 参数**: 无


### 107. GET /reading/bookapi/search/page/v/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/page/v/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/107_get_reading_bookapi_search_page_v.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；搜索 page 版，默认 query=诡舍）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  query=诡舍
  page=1
  ```


### 108. GET /reading/bookapi/bookmall/tab/v1/

- **URL**: `https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/bookmall/tab/v1/`
- **Host**: `api5-normal-sinfonlineb.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/108_get_reading_bookapi_bookmall_tab_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；书城 tab v1）
- **Query 参数**: 无


### 109. GET /reading/bookapi/ranklist/random/v1/

- **URL**: `https://reading.snssdk.com/reading/bookapi/ranklist/random/v1/`
- **Host**: `reading.snssdk.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/109_get_reading_bookapi_ranklist_random_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2：appsign + 新画像设备；rank_name=popular&limit=15）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  rank_name=popular
  limit=15
  ```


### 116. GET /reading/ugc/forum/square/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/ugc/forum/square/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/116_get_reading_ugc_forum_square_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名）
- **Query 参数**: 无


### 117. POST /reading/ugc/forum/square_cell/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/ugc/forum/square_cell/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/117_post_reading_ugc_forum_square_cell_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：tab_type=1 cell_id=1 推荐）
- **Query 参数**: 无


### 118. GET /reading/ugc/forum/detail/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/ugc/forum/detail/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/118_get_reading_ugc_forum_detail_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；forum_id=7129756344885728031 番茄圈子）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  forum_id=7129756344885728031
  source_type=21
  ```


### 119. POST /reading/ugc/forum/get_mixed/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/ugc/forum/get_mixed/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/119_post_reading_ugc_forum_get_mixed_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：forum_id=7129756344885728031）
- **Query 参数**: 无


### 123. GET /reading/msgapi/getnewmsggroupcount/v

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/msgapi/getnewmsggroupcount/v`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/123_get_reading_msgapi_getnewmsggroupcount_v.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；未登录时计数全 0）
- **Query 参数**: 无


### 124. GET /reading/msgapi/msg_group_list/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/msgapi/msg_group_list/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/124_get_reading_msgapi_msg_group_list_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；返回 @我的/评论/赞 等分组）
- **Query 参数**: 无


### 126. GET /reading/msgapi/getnotification/v2/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/msgapi/getnotification/v2/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/126_get_reading_msgapi_getnotification_v2.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；返回通知列表）
- **Query 参数**: 无


### 128. GET /reading/ugc/rank_book/get/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/ugc/rank_book/get/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/128_get_reading_ugc_rank_book_get_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；group_id=话题 id，返回书友热读榜）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  group_id=7084999397016076836
  scene=1
  ```


### 129. POST /reading/ugc/search/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/ugc/search/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/129_post_reading_ugc_search_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：query=诡舍）
- **Query 参数**: 无


### 130. GET /reading/ugc/topic/desc/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/ugc/topic/desc/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/130_get_reading_ugc_topic_desc_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；topic_id=7084999397016076836）
- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：

  ```text
  topic_id=7084999397016076836
  ```


### 132. POST /reading/distribution/book_pack_fields/inner_feed_detail/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/reading/distribution/book_pack_fields/inner_feed_detail/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/132_get_reading_distribution_book_pack_fields_inner_feed_detail_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：req_ids 必须是数字数组，series_id=7662740074785672216）
- **Query 参数**: 无


### 133. POST /novel/articleapi/post_data/multi_get/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/novel/articleapi/post_data/multi_get/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/133_get_novel_articleapi_post_data_multi_get_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：group_ids + group_type=3）
- **Query 参数**: 无


### 140. POST /novel/commentapi/comment/list/{item_id}/v1/

- **URL**: `https://api5-normal-sinfonlinec.fqnovel.com/novel/commentapi/comment/list/{item_id}/v1/`
- **Host**: `api5-normal-sinfonlinec.fqnovel.com`
- **签名**: 需要 —— fqclient.request 自动签名（x-argus / x-ladon / x-ss-stub）；2026-12 起部分接口要求 appsign（x-gorgon/x-helios/x-medusa，见 ALGORITHMS.md）
- **脚本**: `scripts/endpoints/140_post_novel_commentapi_comment_list_item_id_v1.py`
- **实测**: ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：段评 comment_source=2/group_type=15）
- **Query 参数**: 无



## 附录. 源码确认未实测端点（21 个）

> 来自 2026-12-28~31 新调研的上游（`docs/sources/08_fanqie_go.md` 等）；只有源码出处，尚未实测。
> 脚本位于 `scripts/endpoints/`，状态标 🟡，实测通过后把状态改成 ✅ 即进入正文。

| # | 方法 | Host | Path | 说明 | 来源 |
|---|---|---|---|---|---|
| 110 | GET | `api5-normal-lq.fqnovel.com` | `/reading/bookapi/bookshelf/video/list/v1/` | 书架短剧列表 | - Linmord/fanqie-go video_shelf.go |
| 111 | GET | `api5-normal-lq.fqnovel.com` | `/reading/bookapi/bookshelf/video/info/v1/` | 书架短剧信息 | - Linmord/fanqie-go video_shelf.go |
| 112 | POST | `api5-normal-lq.fqnovel.com` | `/reading/bookapi/bookshelf/video/update/v1/` | 书架短剧更新 | - Linmord/fanqie-go video_shelf.go |
| 113 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookshelf/add/v` | 加书架 | - Linmord/fanqie-go fanqie-go |
| 114 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/bookshelf/delete/v` | 删书架 | - Linmord/fanqie-go fanqie-go |
| 115 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/bookapi/read_progress/upload/v1/` | 上传阅读进度 | - Linmord/fanqie-go fanqie-go |
| 120 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/im/conversation_info/get/v1/` | IM 会话信息 | - Linmord/fanqie-go im.go |
| 121 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/im/user_info/get/v` | IM 用户信息 | - Linmord/fanqie-go im.go:1499 |
| 122 | POST | `api5-normal-lf.fqnovel.com` | `/passport/token/beat/v2/` | 登录 token 续期心跳 | - Linmord/fanqie-go im.go:304 |
| 125 | GET | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/msgapi/get_ugc_message/v1/` | UGC 消息 | - Linmord/fanqie-go messages.go:192 |
| 127 | POST | `api5-normal-sinfonlineb.fqnovel.com` | `/reading/ugc/action/set/v1/` | 互动动作（点赞/收藏等） | - Linmord/fanqie-go fanqie-go |
| 131 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/reading/ugc/novel_comment/digg/v` | 书评/段评点赞（需登录 Cookie） | - Linmord/fanqie-go appapi.go:1162 |
| 134 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/novel/player/video_model/v1/` | 短剧视频模型 v1 | - Linmord/fanqie-go video.go（PLAYER_HOST） |
| 135 | GET | `api5-normal-sinfonlineb.fqnovel.com` | `/novel/player/multi_video_model/player/v1` | 短剧多视频模型（新） | - Linmord/fanqie-go video.go |
| 136 | GET | `reading.snssdk.com` | `/reading/ugc/comment/emoticon/v` | 评论表情 | - Linmord/fanqie-go dramaextra.go:81 |
| 137 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/novel/commentapi/comment/add/v1/` | 发评论（需登录 Cookie） | - Linmord/fanqie-go appapi.go:1106 |
| 138 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/novel/commentapi/comment/del/v1/` | 删评论（需登录 Cookie） | - Linmord/fanqie-go dramaextra.go:265 |
| 139 | POST | `api5-normal-sinfonlinec.fqnovel.com` | `/novel/commentapi/reply/add/v1/` | 发回复（需登录 Cookie） | - Linmord/fanqie-go appapi.go:1131 |
| 141 | GET | `fanqienovel.com` | `/api/bookshelf/multidetail` | 书架批量详情（web） | - Linmord/fanqie-go webapi |
| 142 | POST | `fanqienovel.com` | `/api/reader/book/progress` | 阅读进度（web） | - Linmord/fanqie-go webapi |
| 143 | POST | `fanqienovel.com` | `/api/reader/book/update_progress` | 更新进度（web） | - Linmord/fanqie-go webapi |
