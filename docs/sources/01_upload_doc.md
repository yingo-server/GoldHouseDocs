# 番茄小说 API 端点清单（归纳自上传文档）

- **来源文件名**：`____API____.md`（/var/minis/attachments/uploads/____API____.md）
- **原文标题**：番茄小说（Fanqie Novel）API 逆向文档
- **原文标注版本/日期**：番茄小说 Android APK v7.3.2.32 / version_code 73232；"核心结论（2026-08 实测）"；"WSA 实测值（2026-08）"；"FanqieStudio 桌面工具（2026-08，当前状态）"
- **原文行数**：234 行
- **整理原则**：只归纳原文出现的端点；原文未标注方法/主机的一律写"原文未标注"，不自行补全；不改写、不省略、未发起任何 HTTP 请求。

## 原文列出的域名

| 域名 | 原文中的用途 |
|---|---|
| `api-lf.fanqiesdk.com` | 搜索接口 Base URL（免签名，curl_cffi 模拟 Chrome 即可） |
| `api5-normal-sinfonlinea.fqnovel.com` | App 域（`/reading/*` 接口，需签名桥） |
| `fanqienovel.com` | Web 域（页面、`/api/reader/directory/detail`、`/reader/{item_id}`；Referer 必须为 `https://fanqienovel.com/`） |
| `security.snssdk.com` | passport 登录/账号服务 Base URL |
| `open-client.douyin.com` | 抖音开放平台登录 `passport/open/*` |
| `p6-tt.bytecdn.cn` | 封面图 CDN（`thumb_url` 示例：`https://p6-tt.bytecdn.cn/novel-pic/...~tplv-shrink:640:0.image`） |
| `p3-reading-sign.fqnovelpic.com` | 封面图 CDN（`thumb_uri` 拼接：`https://p3-reading-sign.fqnovelpic.com/<thumb_uri>`） |

---

## 通用说明

### 两条取数路径（原文"核心结论"）

**有两条取数路径，第二条为当前工具主力：**

1. **Web 免签名路径**：`fanqienovel.com` / `api-lf.fanqiesdk.com`，curl_cffi 模拟 Chrome 即可，覆盖搜索/目录/页面正文/书城/评论（正文需字符映射解码，见 §5.1）。
2. **App 签名桥路径（推荐，FanqieStudio 采用）**：PC 不实现签名算法，用 frida 连接模拟器中运行中的番茄小说 App，hook 签名组件 `ms.bd.c.f3.a`（tag=50331649），把完整 URL+headers 交给 App 现场签名，取回 6 件套签名头，全部 `/reading/*` 接口（含 bookshelf/ranklist/detail 等被网关拦截的接口）均可调。

| 接口 | 免签名 | 签名桥 |
|---|---|---|
| 搜索 `search/search/v1`（web 域） | ✅ | — |
| 目录 `directory/all_items/v` | ❌（App 域） | ✅ |
| 正文 `reader/full/v` | ❌（App 域，空 body 拒签） | ✅ |
| 注册密钥 `crypt/registerkey` | ❌ | ✅ |
| `bookshelf/list`、`bookapi/detail`、`ranklist/*`、`search/hot-search` | ❌ 网关拦截 | ✅ |

**结论**：
1. 目录/正文/密钥注册是签名绑定设备的：必须用与签名机（App）完全一致的 device_id/iid/cdid 等参数，换模拟器后全部失效（实测空 body）。
2. 签名 6 件套：`X-Gorgon`、`X-Khronos`、`X-Argus`、`X-Ladon`、`X-Helios`、`X-Medusa`。X-Bogus 仅为部分接口另加的校验，签名桥方案下无需关心其算法（纯算法破解已被取代，见文末参考）。
3. 需要登录态的接口返回 `USER_NOT_LOGIN`（code 101108）；目录/正文免登录即可读全文。

### 设备参数（DEVICE，签名绑定核心）

完整字段（config.py，签名机必须一致，缺字段服务端可能空 body）：

| 参数 | 说明 |
|---|---|
| `aid` | `1967` 番茄小说应用 ID |
| `iid` / `install_id` | 设备安装标识（19 位数字，App 注册生成） |
| `device_id` | 设备唯一 ID（19 位数字，签名绑定的核心） |
| `cdid` | 设备 CDID（UUID v4，shared_prefs 生成） |
| `channel` | `43536163a` 官网包渠道 |
| `device_platform` / `os` | `android` / `a` |
| `os_api` / `os_version` | API 级别 / 系统版本 |
| `ssmix` | `a` |
| `resolution` / `dpi` | 如 `1920*1080` / `160` |
| `rom_version` | 系统构建号 |

**WSA 实测值（2026-08）**：`device_id=4280842745066746`、`iid=1096657233528281`、`cdid=b1a728c4-3c68-4913-bfd6-c220ada2d6bc`、`channel=43536163a`、`os_version=13`、`os_api=33`。
（config.py 里旧 iid `850366497302217` 已过时，抓取用 GUI「抓取设备参数」自动回填。）

### 必需请求头

```
User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36
Accept: application/json, text/plain, */*
Referer: https://fanqienovel.com/   （web 域目录/章节接口必须）
x-ss-req-ticket / x-reading-request: 毫秒时间戳（签名桥场景由 make_headers 生成）
```

### TLS 指纹（关键）

普通 `requests`/`urllib` 会被风控拦截（200 空 body 或 `PARAM_INVALID`），必须：

```python
from curl_cffi import requests as req
s = req.Session(impersonate="chrome")
```

### 签名相关（原文散见各节，汇总照抄）

- 签名 6 件套：`X-Gorgon`、`X-Khronos`、`X-Argus`、`X-Ladon`、`X-Helios`、`X-Medusa`（原文"核心结论"第 2 条）。
- 签名桥：frida hook `ms.bd.c.f3.a`（tag=50331649 主签名、50331651 返回 Long、16777217 解锁）。
- 未签名请求特征：HTTP 200 **空 body**（网关拦截特征，`r.json()` 报 zero-length）；或 `PARAM_INVALID`。
- 正文 AES 解密（§5.1）：`content` = base64( IV(16B) + AES-128-CBC(压缩后HTML, key=v1_key, iv=IV) )；压缩格式 gzip（魔数 1f 8b）或 zlib（魔数 78 9c），依次尝试。`html_to_text` 清洗。
- 注册密钥 body：`{"content": <加密注册内容>, "keyver": 1}`；`content` 由 device_id(LE8)+user_id(LE8,固定0) 构造后 AES-CBC 加密（见 crypto.py `build_register_content`）。
- 限流（实测）：>5 RPS 突发触发服务端拒签（200 空 body），冷却数分钟恢复；~3 RPS 稳定 300+ 章无失败。内置 0.35s/章限速。
- 签名会话老化：单 frida 会话累计 ~400 次 RPC 后 App 端签名机 hang（sign() 永久阻塞），重建连接即恢复。每 200 章重建 FanqieClient。
- 失败重试：3 次 × 6s 退避，仍失败记入清单不中断。

---

## 端点清单

### GET https://api-lf.fanqiesdk.com/api/novel/channel/homepage/search/v1/

- **host**：`api-lf.fanqiesdk.com`
- **HTTP method**：GET（原文"方法: GET"）
- **完整 URL 路径**：`/api/novel/channel/homepage/search/v1/`
- **免签名**：是（§1 标题"搜索书籍（免签名）"；需 curl_cffi 模拟 Chrome）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `q` | 原文未标注 | 原文未标注 | `剑来`（示例） | 关键词 |
| `offset` | 原文未标注 | 原文未标注 | `'0'`（示例） | 分页 |
| `aid` | 原文未标注 | 原文未标注 | `1967` | — |
| `install_id`（Cookie） | 原文未标注 | 原文未标注 | — | Cookie `install_id`（原文："参数: `q`（关键词）、`offset`（分页）、`aid=1967`、Cookie `install_id`"） |

- **签名/特殊头**：免签名；必须 `curl_cffi` `impersonate="chrome"`（TLS 指纹）；Cookie 带 `install_id`。
- **示例**：

```python
s.get('https://api-lf.fanqiesdk.com/api/novel/channel/homepage/search/search/v1/',
      params={'q': '剑来', 'offset': '0', 'aid': '1967'})
```

- **返回** (`data.ret_data[]`)：`book_id`、`title`、`author`、`abstract`、`thumb_url`、`score`、`category`、`creation_status`、`genre`、`add_bookshelf_count`
- **注意**：搜索接口 `thumb_url` 即封面来源之一（§4）。核心结论表中写作 `search/search/v1`（web 域），免签名 ✅。

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/directory/all_items/v

- **host**：`api5-normal-sinfonlinea.fqnovel.com`
- **HTTP method**：原文未标注（章节标题"目录（App 签名桥，主力）"，未写 GET/POST）
- **完整 URL 路径**：`/reading/bookapi/directory/all_items/v`
- **免签名**：否（App 域，需签名桥；核心结论表：目录 `directory/all_items/v` ❌免签名 / ✅签名桥）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `book_id` | 原文未标注 | 原文未标注 | — | — |
| `book_type` | 原文未标注 | 原文未标注 | `0` | — |
| `need_version` | 原文未标注 | 原文未标注 | `true` | — |
| `filter_copyright_page` | 原文未标注 | 原文未标注 | `true` | — |
| `ug_lock_mode` | 原文未标注 | 原文未标注 | `0` | — |
| 全量 DEVICE | — | — | 见"通用说明" | 原文："+ 全量 DEVICE + 签名" |
| 签名 | — | — | — | 签名桥 6 件套 |

- **签名/特殊头**：需签名桥；含"全量 DEVICE"参数；TLS 指纹用 curl_cffi 模拟 Chrome。
- **返回** (`data.item_data_list[]`)：`item_id`、`title`、`volume` 等；另含 `data.book_info`（书名/作者/分类/字数）。
- **注意**：
  - 响应里的 `book_info` 即含书名/作者/分类，FanqieStudio 文件夹命名用此（无需额外请求）。
  - 目录/正文/密钥注册是签名绑定设备的：必须用与签名机（App）完全一致的 device_id/iid/cdid 等参数，换模拟器后全部失效（实测空 body）。
  - 目录/正文免登录即可读全文。
  - §11 再次列出：`/reading/bookapi/directory/all_items/v          章节目录（签名桥主力）`。
  - 原文代码注释：`# FanqieClient.get_directory(book_id) → [ {item_id, title, ...}, ... ]`。

### (原文未标注方法) https://fanqienovel.com/api/reader/directory/detail

- **host**：`fanqienovel.com`（原文仅写 "web 端 `/api/reader/directory/detail?bookId=`"，域名据 web 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/api/reader/directory/detail?bookId=`
- **免签名**：是（web 端，旧路径）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `bookId` | 原文未标注 | 原文未标注 | — | query 参数（原文写作 `?bookId=`） |

- **签名/特殊头**：web 域目录/章节接口 Referer `https://fanqienovel.com/` 必须；TLS 指纹模拟 Chrome。
- **返回**：`chapterListWithVolume`
- **注意**：原文："（web 端 `/api/reader/directory/detail?bookId=` 仍可用，返回 `chapterListWithVolume`，但需字符映射之外的页面解析，已非主力。）"

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/detail/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §3 未写 Base URL，据 App 域推断；§11 中同路径写作 `/reading/bookapi/detail/v:version/`）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/detail/v2/`
- **免签名**：否（§3："App 接口 `/reading/bookapi/detail/v2/`（需签名桥）"；核心结论表 `bookapi/detail` ❌ 网关拦截 / ✅ 签名桥）
- **请求参数**：原文未列出
- **签名/特殊头**：需签名桥（6 件套签名，TLS 模拟 Chrome）
- **返回**：原文未列字段；§11 对应项说明为"书籍详情"
- **注意**：§3 还给出替代来源：web 页面 `https://fanqienovel.com/page/{book_id}` → 正则提取 `window.__INITIAL_STATE__` → `page` 模块（bookName/author/category/abstract/wordNumber/chapterTotal 等）；以及目录接口 `directory/all_items/v` 响应里的 `book_info` 即含书名/作者/分类，无需额外请求。web 页面非 API 端点，见文末"非 API 资源"。

### POST https://api5-normal-sinfonlinea.fqnovel.com/reading/crypt/registerkey

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §5.1 未写 Base URL，据 App 域推断）
- **HTTP method**：POST（原文："`/reading/crypt/registerkey`（POST）"）
- **完整 URL 路径**：`/reading/crypt/registerkey`
- **免签名**：否（核心结论表：注册密钥 `crypt/registerkey` ❌免签名 / ✅签名桥）
- **请求参数 / body**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `content` | JSON body 字段 | 原文未标注 | `<加密注册内容>` | `content` 由 device_id(LE8)+user_id(LE8,固定0) 构造后 AES-CBC 加密（见 crypto.py `build_register_content`） |
| `keyver` | JSON body 字段 | 原文未标注 | `1` | — |

- **签名/特殊头**：需签名桥；全量 DEVICE。
- **返回**：`v1_key`（大写 hex 16 字节）
- **注意**：**设备级，同一 device_id 复用**；注册密钥是签名绑定设备的，必须用与签名机（App）完全一致的 device_id/iid/cdid 等参数，换模拟器后全部失效（实测空 body）。原文 body 写法：`{"content": <加密注册内容>, "keyver": 1}`。§11 再次列出：`/reading/crypt/registerkey                      注册正文解密密钥`。

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/full/v

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §5.1 未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/reader/full/v`
- **免签名**：否（核心结论表：正文 `reader/full/v` ❌（App 域，空 body 拒签）/ ✅签名桥；§5.1 "未签名请求返回 HTTP 200 **空 body**（网关拦截特征，r.json() 报 zero-length）"）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `book_id` | 原文未标注 | 原文未标注 | — | — |
| `item_id` | 原文未标注 | 原文未标注 | — | — |
| `key_register_ts` | 原文未标注 | 原文未标注 | `0` | — |
| 签名 | — | — | — | "+ 签名" |

- **签名/特殊头**：需签名桥；全量 DEVICE。
- **返回**：`content`（base64，需解密）
- **解密**：`content` = base64( IV(16B) + AES-128-CBC(压缩后HTML, key=v1_key, iv=IV) )；压缩格式 gzip（魔数 1f 8b）或 zlib（魔数 78 9c），依次尝试。示例：
```python
from crypto import content_to_text, html_to_text
html = content_to_text(content_b64, v1_key)   # → 完整 XHTML
text = html_to_text(html)                     # → 纯文本（段落分行）
```
- **注意**：正文 HTML 结构（实测）：`<?xml?><!DOCTYPE><html><head><style>…CSS…</style></head><body><h1><blk>标题</blk></h1><p><blk>段落</blk></p>…`；清洗规则见 crypto.py `html_to_text`。目录/正文免登录即可读全文。§11 再次列出：`/reading/reader/full/v                          章节正文（签名桥主力）`。

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookmall/homepage/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §6 仅写 Path，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/bookmall/homepage/v2/`
- **免签名**：是（§6 标题"书城首页推荐流（免签名）"）
- **请求参数**：`aid=1967&device_platform=android`
- **签名/特殊头**：免签名；TLS 模拟 Chrome
- **返回** (`data[]`)：12 个模块（推荐/排行榜/猜你喜欢/分类推书），cell 含 `cell_id`、`cell_name`、书籍列表

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookmall/tab/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §7 仅写 Path，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/bookmall/tab/v2/`
- **免签名**：是（§7 标题"书城 Tab / 分类（免签名）"）
- **请求参数**：原文未列出
- **返回**：原文仅注"（tab 结构）"

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/category/list/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §7 仅写 Path，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/category/list/v2/`
- **免签名**：是（§7 标题"书城 Tab / 分类（免签名）"）
- **请求参数**：原文未列出
- **返回**：原文仅注"（分类列表）"

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §8 仅写 Path，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/ugc/novel_comment/book/v2/`
- **免签名**：是（§8 标题"书籍评论…（免签名）"）
- **请求参数**：`book_id` + 分页（原文："`/reading/ugc/novel_comment/book/v2/`（book_id + 分页）"）
- **返回**：`data.comment[]`：`comment_id`/`text`/`digg_count`/`reply_count`/`user_info`/`reply_list`

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/item/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §9 仅写 Path，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/ugc/novel_comment/item/v2/`
- **免签名**：是（§9 标题"章节评论（免签名）"）
- **请求参数**：`item_id`（原文："`/reading/ugc/novel_comment/item/v2/`（item_id）"）
- **返回**：`data.comment[]`：`comment_id`/`text`/`digg_count`/`reply_count`/`user_info`/`reply_list`

### GET https://security.snssdk.com/passport/account/info/v2/?aid=1967

- **host**：`security.snssdk.com`
- **HTTP method**：GET
- **完整 URL 路径**：`/passport/account/info/v2/?aid=1967`
- **免签名**：§10 "登录 / 账号（passport 服务）"；"send_code 需 App 级签名权限（'该应用无权限'）；未登录探测可用"
- **请求参数**：`aid=1967`（query，原文路径内含）
- **返回/注意**：账号信息（未登录: error_code:13 会话过期）。需要登录态的接口返回 `USER_NOT_LOGIN`（code 101108）。

### GET https://security.snssdk.com/passport/open/token_info/?aid=1967

- **host**：`security.snssdk.com`
- **HTTP method**：GET
- **完整 URL 路径**：`/passport/open/token_info/?aid=1967`
- **请求参数**：`aid=1967`（query）
- **说明**：token 信息；属"未登录探测可用"的 passport 服务范围。

### POST https://security.snssdk.com/passport/open/send_code/

- **host**：`security.snssdk.com`
- **HTTP method**：POST
- **完整 URL 路径**：`/passport/open/send_code/`
- **说明**：发送短信验证码（需权限）。
- **注意**：原文："send_code 需 App 级签名权限（'该应用无权限'）"

### POST https://security.snssdk.com/passport/auth/login/

- **host**：`security.snssdk.com`
- **HTTP method**：POST
- **完整 URL 路径**：`/passport/auth/login/`
- **说明**：登录族（原文表中与 `one_login/`、`bind_login/` 并列为 "POST | 登录族"）

### POST https://security.snssdk.com/passport/auth/one_login/

- **host**：`security.snssdk.com`
- **HTTP method**：POST
- **完整 URL 路径**：`/passport/auth/one_login/`
- **说明**：登录族（原文表中的缩写 `one_login/`，按同组前缀展开为 `/passport/auth/one_login/`，原文未逐字写出完整路径）

### POST https://security.snssdk.com/passport/auth/bind_login/

- **host**：`security.snssdk.com`
- **HTTP method**：POST
- **完整 URL 路径**：`/passport/auth/bind_login/`
- **说明**：登录族（原文表中的缩写 `bind_login/`，按同组前缀展开为 `/passport/auth/bind_login/`，原文未逐字写出完整路径）

### (原文未标注方法) https://open-client.douyin.com/passport/open/*

- **host**：`open-client.douyin.com`（原文："抖音开放平台登录：`open-client.douyin.com/passport/open/*`"）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/passport/open/*`
- **说明**：抖音开放平台登录，通配族，原文未列具体子路径/参数

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/detail/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §11 未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/detail/v:version/`
- **建议用法（原文）**：`v:version` 实际为 `v2`；"均按 `v2` 替换 `v:version`"
- **免签名**：否（§11 标题"App 签名接口清单（签名桥全可调）"；"以下接口无签名会被网关拒（空 body 或 `PARAM_INVALID`）"）
- **说明**：书籍详情
- **备注**：与上文 §3 的 `/reading/bookapi/detail/v2/` 为同一路径的不同写法。

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/multi-detail/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文档未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/multi-detail/v:version/`
- **签名**：需签名桥（6 件套）；`v:version` → `v2`
- **说明**：批量详情

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/ranklist/sequence/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文档未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/ranklist/sequence/v:version/`
- **签名**：需签名桥；核心结论表：`ranklist/*` ❌ 网关拦截 / ✅ 签名桥
- **说明**：榜单序列

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/ranklist/random/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/ranklist/random/v:version/`
- **签名**：需签名桥；`ranklist/*` 网关拦截
- **说明**：随机榜单

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/search/hot-search/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/search/hot-search/v:version/`
- **签名**：需签名桥（核心结论表：`search/hot-search` ❌ 网关拦截 / ✅ 签名桥）
- **说明**：热搜

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/search/suggest/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/search/suggest/v:version/`
- **签名**：需签名桥
- **说明**：搜索建议

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookshelf/list/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/bookshelf/list/v:version/`
- **签名**：需签名桥（核心结论表：`bookshelf/list` ❌ 网关拦截 / ✅ 签名桥）
- **说明**：书架列表（需登录态；需要登录态的接口返回 `USER_NOT_LOGIN`（code 101108））

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/read_progress/sync|get|item/sync|upload/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/read_progress/sync|get|item/sync|upload/v:version/`（原文以 `|` 列出的 4 个变体：`read_progress/sync`、`read_progress/get`、`read_progress/item/sync`、`read_progress/upload`）
- **签名**：需签名桥
- **说明**：阅读进度族（可能需要登录态；登录态接口返回 `USER_NOT_LOGIN`（code 101108））

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/read_history/update/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/read_history/update/v:version/`
- **签名**：需签名桥
- **说明**：阅读历史（可能需要登录态）

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/audio/detail|playurl|toneinfo/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/audio/detail|playurl|toneinfo/`（原文以 `|` 列出的 3 个变体：`audio/detail`、`audio/playurl`、`audio/toneinfo`）
- **签名**：需签名桥
- **说明**：听书族

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/audio/playinfo/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/reader/audio/playinfo/`
- **签名**：需签名桥
- **说明**：音频播放信息

---

## 原文 §11 App 签名接口清单（原文照录，含与上文重复的 3 条）

以下接口无签名会被网关拒（空 body 或 `PARAM_INVALID`），`v:version` 实际为 `v2`：

```
/reading/bookapi/detail/v:version/              书籍详情
/reading/bookapi/multi-detail/v:version/        批量详情
/reading/bookapi/ranklist/sequence/v:version/   榜单序列
/reading/bookapi/ranklist/random/v:version/     随机榜单
/reading/bookapi/search/hot-search/v:version/   热搜
/reading/bookapi/search/suggest/v:version/      搜索建议
/reading/bookapi/bookshelf/list/v:version/      书架列表
/reading/bookapi/read_progress/sync|get|item/sync|upload/v:version/  阅读进度族
/reading/bookapi/read_history/update/v:version/ 阅读历史
/reading/bookapi/audio/detail|playurl|toneinfo/ 听书族
/reading/reader/audio/playinfo/                 音频播放信息
/reading/bookapi/directory/all_items/v          章节目录（签名桥主力）
/reading/reader/full/v                          章节正文（签名桥主力）
/reading/crypt/registerkey                      注册正文解密密钥
```

> 对照：其中 `/reading/bookapi/directory/all_items/v`、`/reading/reader/full/v`、`/reading/crypt/registerkey` 三条已在上文各节列出（不再重复设节）；`/reading/bookapi/detail/v:version/` 与上文 §3 的 `/reading/bookapi/detail/v2/` 为同一接口的两种写法。

（完整待验证清单：搜索辅助/推荐/书架/听书/短剧/榜单/用户族路径见旧版 §12，均按 `v2` 替换 `v:version`。）

---

## 非 API 资源（原文提及，非接口）

- **web 页面（书籍详情）**：`https://fanqienovel.com/page/{book_id}` → 正则提取 `window.__INITIAL_STATE__` → `page` 模块（bookName/author/category/abstract/wordNumber/chapterTotal 等）
- **web 页面（章节正文，旧路径）**：`https://fanqienovel.com/reader/{item_id}`（Referer 必须）
  - 正文是字符映射加密（Unicode U+E3E8~U+E57C 区间映射中文字，`charset.json` 两套 372/371 字表，mode=0）——**已被 5.1 的 AES 体系取代，仅作背景**
- **封面**：
  - 搜索接口 `thumb_url`（`https://p6-tt.bytecdn.cn/novel-pic/...~tplv-shrink:640:0.image`）
  - 或 `thumb_uri` 拼接 CDN：`https://p3-reading-sign.fqnovelpic.com/<thumb_uri>`

## 待验证清单说明（原文）

原文 §11 注："（完整待验证清单：搜索辅助/推荐/书架/听书/短剧/榜单/用户族路径见旧版 §12，均按 `v2` 替换 `v:version`。）"——原文未给出这些具体路径。

## 原文其他背景（照录要点）

### FanqieStudio 桌面工具（2026-08，当前状态）

PyQt6 桌面下载器 `books/FanqieStudio.exe`（单文件 111.7MB 打包），Material You 壁纸动态取色 + 半透明背景 + 自定义图片背景（根目录 download.png，cover 居中缩放）。

- **签名桥**：frida 连接模拟器中番茄小说 App，hook `ms.bd.c.f3.a`（tag=50331649 主签名、50331651 返回 Long、16777217 解锁），RPC `sign(url, headers)` 返回 6 件套
- **设备参数抓取**：hook `tryAddSecurityFactor` 抓 App 真实请求 URL query → 提取字段 → 合并完整 DEVICE（缺字段空 body，实测）
- **下载链**：目录 → registerkey(v1_key) → 逐章 `reader/full/v` → AES-CBC+gzip 解密 → `html_to_text` 清洗 → txt

### 输出命名
- 文件夹：`书名_全拼`（`十日终焉_shirizhongyan`，pypinyin 无空格）
- 文件：`0001_章节标题.txt`（4 位补零，清洗 Windows 非法字符）
- 正文：标题行 + 空行 + 自然段（`</p>/</blk>/<br>` 转换行）

### X-Bogus / 签名破解参考（已被签名桥取代，仅背景）

App 端 X-Gorgon/X-Argus/X-Ladon 由 native 库 `libsscronet.so`/`libmetasec_ml.so` 生成；开源纯算法实现：
1. `linzj/fanqie-dl` — 纯 Rust 还原（X-Gorgon MD5+S-box / X-Argus SHA-256+AES / X-Ladon Speck 变体）
2. `yingzi4f/a_bogus` — 头条系 a_bogus 算法（JS/纯算，web 端）
3. CSDN u013444182 — X-Bogus/a_bogus/msToken 参数体系说明

> 注意：fanqie-dl 的纯算法方案需为每个新版本维护算法还原；**签名桥方案（frida 现场签名）免维护、版本无关**，为当前工具首选。
