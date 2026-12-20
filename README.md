# GoldHouseDocs

番茄小说（Fanqie Novel）App / Web API 逆向文档 + 可直接运行的 Python 端点脚本。

签名（`X-Argus` / `X-Ladon` / `X-Khronos` / `X-SS-Req-Ticket` / `X-SS-Stub`）与正文 CM（3072-bit DH 握手 + AES 解密）全部在 Python 内完成，**不需要登录账号**。

> 前身为 `OriginalBook_Flutter`（Flutter 客户端已移除，只保留 `docs/` 与 `scripts/`）。

## 目录

```
docs/
  API.md               ★ 唯一完整文档（170KB）：总览 / 签名与解密算法 / 公共默认参数 /
                       评论·段评数据结构 / 56 端点（域名·参数·实测响应结构）
scripts/
  fqsign.py            签名与解密库（SM3 / Simon / protobuf / x-argus / x-ladon / x-khronos / x-ss-stub / CM）
  fqclient.py          请求封装（curl 传输）+ 端点函数 + 正文 HTML 转文本
  endpoints/           ★ 56 个官方端点脚本（全部实测 code=0）+ README.md 56 行总表 + 00_run_all.py
  README.md            脚本用法
```

仓库里**只有实测通过**的脚本与文档：早先 176 个候选脚本删到 56 个（删掉 404 占位路径、需登录、
需加密注册体、服务端异常等未通过项），旧版本其他文档（ENDPOINTS / APP-SPEC / SIGN-PORT / samples）已删，内容并入 `docs/API.md`。

## 可用功能一览（56 端点，全部实测 code=0）

| 能力 | 编号（脚本） | 覆盖端点 |
|---|---|---|
| **搜索** | 001、038、037、039、040、022、023 | channel 搜索 v1（api-lf / api.fanqiesdk 双源）、`search/tab/v`、`search/cue/v` 搜索提示、`search/rank_list/v2`、`hot-search/v2` 热搜、`suggest/v2` 建议词 |
| **书籍详情 / 分享** | 004、045、052、051、053 | `detail/v2`、`detail/v`（别名/字数/评分/章节数/更新）、`excerpt/list` 摘录、`share/info`、`share/short_url` |
| **目录** | 002、003、046、050 | `directory/all_items/v`（App 全目录 + `book_info`）、`fanqienovel.com` web 目录、`novel.snssdk.com` 目录 list/detail |
| **正文（CM 解密）** | 057、065 | `novelfm/playerapi/full/mget/v1`（3072-bit DH 握手 + AES 解密，一次多章）、`reader/item_summary/mget` 章节摘要 |
| **书评 / 段评 / 楼中楼** | 010、011、064、061、062、066、067、049 | 书评 v2、段评 v2、书评 v（旧）、`idea/list` 段评计数、`reply/list` 楼中楼、评论话题 + 话题内容、`item/mix_data/get` |
| **书城 / 分类 / 推荐** | 007、008、009、034、035、041、044、048 | 书城首页 v2、tab v2/v、分类列表 v2、`new_category/front`、`cell/change` 换一换、`recommend_data_plan` 推荐 |
| **有声 / 视频** | 030、032、033、069、070、068、072、074 | 有声详情、toneinfo、`reader/audio/playinfo`、`audio/speech/text`（TTS 文本）、听书时间点、`video_model/mget`、`video_detail`、视频时间点 |
| **用户** | 042、043、077 | `basic_info/get`（昵称/头像/阅读分钟）、`person/bookshelf` 作者书架、`privilege/add` 领取权益 |
| **书架 / 进度 / 历史** | 024、085、086、087、088、091、092、089、084 | 书架 list v2/v1、`bookshelf/info`、`bookshelf/tab`、`topping/get` 置顶、`bookshelf_folder/list`、`read_progress` list/get、`read_history/list` |
| **设备 / 风控** | 075、076 | `log.snssdk.com` 设备注册、`ichannel.snssdk.com` 配置检查 |

### 还没做 / 实测不通（已从仓库删除）

- **需登录态**：评论/回复发布、点赞（`comment/add`、`reply/add`、`digg`）、`bookshelf_folder/detail`
- **需加密注册体**：`crypt/registerkey`（`content` = `device_id` LE8 + `user_id` LE8 后 AES-CBC，未移植）
- **需真实 id / 服务端无数据**：`postdata/detail`、`ranklist/sequence|random`、`plan/v`、`multi-detail/v2`
- **旧通道废弃 / 空响应**：`reader/full/v`、`reader/batch_full/v`、`player/video_model`、`player/multi_video_model`、无 `aid` 的 v2 评论
- **404 占位路径**（上传文档 §11 的 `read_progress/sync|get|item_sync|upload`、`read_history/update`、`audio/playurl`）→ 真实可用的是 087/088/084/033/068
- **passport 登录域**（`security.snssdk.com` 6 个）：error_code 16/7（无权限/太频繁）

## 快速开始

```bash
# 单个端点
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py
python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011
python3 scripts/endpoints/008_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011

# 56 个全部跑一遍（每条 timeout 45s）
python3 scripts/endpoints/00_run_all.py
```

每个 `scripts/endpoints/NNN_*.py`：路径占位符（`{book_id}` / `{item_id}` …）为位置参数，带实测默认值；
支持 `--set k=v`（覆盖/追加 query）、`--body '<json>'`（覆盖 body）；返回码 0 = `code=0`，1 = 失败。
默认设备身份已内置可用：`device_id=4447944712936391`、`install_id=4447944712940487`、`uid=2165407966301368`。

## 必须知道的坑

1. **`aid` 从 query 取**：正文 mget 用 `aid=3040`，其余 `aid=1967`；写死 1967 会让正文返回 `code 6000`。
   评论 v2 接口不带 `aid=1967` 会回 `code 101003 data:null`（看似「不可解析」）。
2. **body 必须紧凑 JSON**（无空格）：`x-ss-stub = md5(body)`，带空格回 `code 6000`。
3. **传输走 curl**（或 OkHttp/Dart）：正文网关校验 TLS 指纹，纯 Python `http.client` 被拒（`code 6000`）。
4. **免签名端点**：`fanqienovel.com`（必须带 `Referer: https://fanqienovel.com/`）、`api-lf.fanqiesdk.com`、
   `security.snssdk.com`、`open-client.douyin.com`。
5. **`comment_source` 参与 handler 选择**：`reply/list` 需 `comment_source=5`。
6. **`x-gorgon / x-helios / x-medusa` 当前 56 端点都不需要**。

## 文档

- [docs/API.md](docs/API.md)（170KB，唯一文档）
  - §0 总览 / §1 签名与解密算法（x-argus 逐字段 / x-ladon 34 轮 / SM3 / Simon / AES / CM 3072-bit DH）
  - §2 评论·段评数据结构（v2 评论 42 键、`detail_reply_list`、段评计数、楼中楼、与网关字段映射）
  - §3 56 端点索引 / §4 逐端点（URL / Host / 签名 / 实测默认 Query / JSON Body / **实测响应结构**）
- 脚本总表：[scripts/endpoints/README.md](scripts/endpoints/README.md)
- 脚本用法：[scripts/README.md](scripts/README.md)

## 数据来源

- 番茄小说 API 逆向文档（APK v7.3.2.32 / version_code 73232）
- [GodBook/fanqie-pure-reader](https://github.com/GodBook/fanqie-pure-reader)（Rust 参考实现）

只收录**番茄官方** App/Web 端点。

## 许可证

[GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）。
