# GoldHouseDocs

番茄小说（Fanqie Novel）App / Web API 的逆向文档，加上一套能直接跑的 Python 脚本。

仓库名字里有「金」字。古人说书中自有黄金屋，这里书架上摆的是 84 个实测能用的接口（另加 22 个新上游源码确认、待实测的端点），抽屉里放的是能跑通的代码。

所有签名都在 Python 里算（`x-argus` / `x-ladon` / `x-khronos` / `x-ss-stub` / `x-ss-req-ticket` / `x-gorgon`），
正文的 3072-bit DH 握手和 AES 解密也是。大部分端点不需要登录账号；需要登录的只有网页扫码拿 Cookie
（101→102→103）这一条路。不需要第三方库，不需要开模拟器挂 frida。

```
84 个端点脚本，实测可运行（+22 个源码确认待实测）
1 份单文件文档 docs/API.md（196KB）
5 个签名头，纯 Python
0 个第三方依赖
```

## 这里有什么

- **84 个番茄官方端点脚本**实测通过（2026-12-21 首轮 68 个 + 2026-12-31 经 `fqv2`（appsign + 新画像设备）实测通过 16 个；057 旧正文通道 2026-12 改版后失效，已转 🟡；
  大多数无需登录即返回非空业务数据，9 个依赖登录 Cookie —— account_library 系列与 103 `/api/user/info/v2`，网页扫码登录见 ALGORITHMS.md §C）。
  另有 **22 个 🟡 待实测/已失效**（21 个 106–143 号新端点，几乎都卡在「需登录 Cookie」或「需有效 video_id」；+ 057 旧正文通道；逐条原因见 README 总表）。
  我们筛掉了 404 占位、服务端异常的条目。
- **算法管理**：`scripts/fqalgos.py` 登记每个算法（上游源码出处 / 本仓库实现 / 自测状态），
  `scripts/algos_selftest.py` 用固定向量自测并和网关独立实现交叉比对。
- **文档**：`docs/API.md` 是主文档（签名算法写到每个 ProtoBuf 字段、每一轮 SIMON；每个端点给实测的默认 Query、Body、返回结构）；
  `docs/ALGORITHMS.md` 是附录（算法登记表、V5 短剧签名、CENC/spade、DH 正文、abogus、书旗加密、设备注册链加密、网页扫码登录，以及 22 个源码确认未实测/已失效的端点）。
- **零依赖**：标准库 + 系统 `curl`。拷走就能用。

| 能力 | 数量 | 端点举例 |
|---|---:|---|
| 搜索 | 10 | channel 搜索、`search/tab/v`、`search/cue/v`、热搜、suggest（v1/v2）、`rank_list`（v1/v2） |
| 书籍详情 / 分享 | 6 | `detail/v2`、`detail/v`、`detail/v1`、`excerpt/list`、`share/info`、`share/short_url` |
| 目录 | 5 | `directory/all_items/v`、`directory/all_items/v1`、web 目录、`novel.snssdk.com` 目录 |
| 正文 / 摘要 | 3 | **`reader/full/v`（2026-12 新通道，appsign + 新画像设备）**、`full/mget/v1`（多章批量 + CM 解密，已失效）、`item_summary/mget`、`novel/book/reader/content/v1`（DH 解密） |
| 书评 / 段评 / 楼中楼 | 10 | `novel_comment/book/v2`、`novel_comment/item/v2`、`idea/list`、`reply/list`、**`idea/comment_list/v`（2.4.2 段评正文）** |
| 书城 / 分类 / 推荐 | 11 | `bookmall/homepage/v2`、`tab/v2`、`category/list/v2`、`new_category/front`、`ugc/feed/cell_data/v` |
| 有声 / 视频 | 8 | `audio/detail`、`toneinfo`、`playinfo`、`speech/text`、`video_model/mget` |
| 用户 | 3 | `basic_info/get`、`person/bookshelf`、`privilege/add` |
| 书架 / 进度 / 历史 | 9 | `bookshelf/list` v2/v1、`bookshelf/tab`、`topping/get`、`read_progress`、`read_history` |
| 设备 / 注册链 | 3 | `device_register`（tt_encrypt 注册体）、`reading/crypt/registerkey`（返回 secret_key）、`app_alert_check` |
| 登录（网页扫码） | 3 | `/passport/web/get_qrcode/`、`/passport/web/check_qrconnect/`、`/api/user/info/v2` |
| 社区 / 帖子 | 10 | `ugc/postdata/detail/v` |
| 消息 / 通知 | 3 | `msgapi/getnewmsggroupcount`、`msgapi/msg_group_list/v1`、`msgapi/getnotification/v2` |

**功能目录**：[`docs/FEATURES.md`](docs/FEATURES.md) —— 70 个实测端点逐条列出，每项约 50 字说明。

## 数据源

**数据源名单**：[`docs/sources/REGISTRY.md`](docs/sources/REGISTRY.md) —— GitHub 近三天（2026-12-28 ~ 12-31）
有更新的番茄衍生项目全量登记（90 个，按类别；不要求有正文接口，三天内更新即入册）。

**2026-12 新增的逐文件调研源**（笔记 `docs/sources/08`~`10`）：

| 数据源 | 类型 | 用到了什么 |
|---|---|---|
| [Linmord/fanqie-go](https://github.com/Linmord/fanqie-go) `3ba1494` | Go | **2026-12 正文改版**：appsign 新签名（x-gorgon/x-helios/x-medusa）、新画像设备（7.3.9.32）、`reader/full/v`、36 个新端点 |
| [MoYiC6/fanqie-desktop](https://github.com/MoYiC6/fanqie-desktop) `ca80cca` | Rust | `appsign.rs` / `appapi.rs` / `webapi.rs`（fanqie-go 的上游） |
| [Linmord/fanqie-desktop-enhanced](https://github.com/Linmord/fanqie-desktop-enhanced) `3f4a111` | Go + React | 前端 service 线索 |

2026-12-21 重做本仓库时对照的三个源码仓库：

| 数据源 | 类型 | 用到了什么 |
|---|---|---|
| [GodBook/fanqie-pure-reader](https://github.com/GodBook/fanqie-pure-reader) v2.4.2 | Flutter + Rust | 全部端点的最新配方；**2.4.2 新增段评正文 `GET /reading/ugc/idea/comment_list/v/`**（旧 `comment/list` 对段评恒 110001）；`server_channel=38` 段评 recipe；CM/DH 解密 |
| [Maicy0609/fanqie-api-collection](https://github.com/Maicy0609/fanqie-api-collection) | Rust | 从 fqapp 移植的完整 HTTP 后端：`search/suggest/v`、`ugc/feed/cell_data/v`、短剧/视频 V5 签名、CENC 解密等与纯净阅读的差异点 |
| [linzj/fanqie-dl](https://github.com/linzj/fanqie-dl) | Rust | libmetasec_ml.so 签名逆向（SHA-256 + AES）、`api5-normal-sinfonlinec` 的 detail/directory v1 变体 |

每个源归纳后的原始笔记已收进本仓库：`docs/sources/05_pure_reader_2.4.2.md`、`06_maicy_fqapi_collection.md`、`07_linzj_fanqie_dl.md`（索引见 `docs/sources/README.md`）。

## 跑起来

```bash
# 搜书
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py

# 目录
python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011

# 书评
python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011

# 正文（密文 + CM 解密）
python3 scripts/endpoints/057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py

# 全部 106 个跑一遍（通过的标 ✅，待实测的标 ❌）
python3 scripts/endpoints/00_run_all.py
```

每个脚本支持 `--set k=v` 改 query，`--body '<json>'` 改 body。返回码 0 表示拿到 `code=0`。

### 需要登录的端点（账号库 / 进度 / 消息 / 评论写……）

```bash
python3 tools/qr_login.py --verify     # 101 取二维码 → 番茄 App 扫码 → 102 拿 sessionid → 写 ~/.fq_cookie
python3 scripts/endpoints/024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py   # 自动带上 Cookie
```

- Cookie 来源：环境变量 `OB_COOKIE` 优先，其次 `~/.fq_cookie`（`OB_COOKIE_FILE` 可改路径）。
  整行 Cookie 头、多行 `k=v`、Netscape `cookies.txt` 三种格式都认。
- `scripts/fqclient.py`（旧签名）和 `scripts/fqv2.py`（appsign）都会自动带上——脚本不用改。
- 没有登录 Cookie 时，这些端点只会回空列表 / `请先登录`（README 总表里逐条标了原因）。
默认设备身份已经内置可用：`device_id=4447944712936391`、`install_id=4447944712940487`、
`uid=2165407966301368`。

自己写调用的话，文档 §1.7 有模板：

```python
import sys; sys.path.insert(0, 'scripts')
import fqclient

r = fqclient.request('https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/',
                     params={'book_id': '7143038691944959011', 'aid': '1967', 'offset': '0', 'count': '20'})
print(r['code'], len(r['data']['comment']))
```

## 文档里有什么

`docs/API.md`，190KB，分四部分：

- **§0 总览**：84 个实测端点的 Host 分布、按能力分组的功能表
- **§1 签名与解密**：`x-argus` 的 25 个 ProtoBuf 字段、`x-ladon` 的 34 轮 ARX、
  SM3、SIMON-128/64、`x-ss-stub = md5(body)`；正文的 3072-bit MODP DH、握手格式、
  AES-128-CBC 解密流程；公共默认参数；怎么调用；已知的坑
- **§2 评论/段评数据结构**：评论对象 42 个字段逐个说明（楼中楼预览字段叫
  `detail_reply_list`，不是 `reply_list`），段评计数、楼中楼、与网关字段的对应
- **§3–4 逐端点**：URL、Host、要不要签名、实测默认 Query/Body、实测响应结构

最容易踩的几个坑（脚本里已经处理，自己写代码要注意）：

1. `aid` 要从 query 里读再参与签名。正文 mget 用 `aid=3040`，其他端点 `aid=1967`。写死 1967，正文会返回 `code 6000`。
2. body 必须是紧凑 JSON（无空格），因为 `x-ss-stub = md5(body)`。带空格网关回 `code 6000`。
3. 传输要用 `curl` 或 OkHttp。正文网关会校验 TLS 指纹，Python 标准库 `http.client` 会被拒。
4. 评论 v2 接口缺 `aid=1967` 会返回 `code 101003`，`data` 是 null，看起来像解析失败。
5. 楼中楼 `reply/list` 需要 `comment_source=5`。

## 目录

```
docs/API.md           主文档（190KB）
docs/ALGORITHMS.md    算法登记表 + 未移植算法 + 未实测端点 + 扫码登录
docs/sources/         三份源码调研笔记（每条带 file:line）
scripts/
  fqsign.py           签名 + SM3/Simon/protobuf + CM 解密 + x-gorgon
  fqalgos.py          算法登记表 + DH 正文 / tt_encrypt / registerkey / decrypt_upstream
  fqclient.py         请求封装（curl）+ base724()
  algos_selftest.py   算法自测（33 项固定向量 / 回环 / 交叉比对）
  endpoints/          84 个实测可运行 + 22 个待实测/已失效的端点脚本 + README 总表 + 00_run_all.py
  README.md           脚本用法
tools/
  gen_api_doc.py      从脚本 + schemas.json 生成 docs/API.md
  gen_endpoints_readme.py  生成 scripts/endpoints/README.md
  probe_schemas.py    实测响应结构 → tools/schemas.json
  schemas.json        84 个端点的响应结构
```

## 资料来源

- 番茄小说 API 逆向文档（APK v7.3.2.32 / version_code 73232）
- [GodBook/fanqie-pure-reader](https://github.com/GodBook/fanqie-pure-reader) v2.4.2
- [Maicy0609/fanqie-api-collection](https://github.com/Maicy0609/fanqie-api-collection)
- [linzj/fanqie-dl](https://github.com/linzj/fanqie-dl)
- 登录流程：`MoYiC6/fanqie-desktop`、`hesan1232/fanqie.koplugin`
- 逐文件调研笔记见 `docs/sources/`

只收录番茄官方的 App / Web 端点。

## 许可证

[GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）。
