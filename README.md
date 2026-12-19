# GoldHouseDocs

番茄小说（Fanqie Novel）App / Web API 逆向文档 + 可直接运行的 Python 端点脚本。

签名（`X-Argus` / `X-Ladon` / `X-Khronos` / `X-SS-Req-Ticket` / `X-SS-Stub`）与正文 CM（DH 握手 + AES 解密）全部在 Python 内完成，**不需要登录账号**。

> 本仓库前身为 `OriginalBook_Flutter`（Flutter 客户端已移除，只保留 `docs/` 与 `scripts/`）。

## 目录

```
docs/
  API.md              App 网关全量端点、域名、签名算法、参数与响应样例
  API-live-tests.md   全端点实测记录（入参 / 返回码 / 结构摘要）
  ENDPOINTS.md        端点状态总表（48 条路由）
  SIGN-PORT.md        签名算法移植笔记（Argus / Ladon / Khronos）
  APP-SPEC.md         App 侧行为规格
  samples/            实测响应样本
  endpoints/          ★ 每端点一个 md 的「超级文档」（81 篇）
    README.md         索引
    s1-upload/        上传的 API 逆向文档 29 篇
    s2-pure-reader/   GodBook/fanqie-pure-reader 归纳 52 篇

scripts/
  fqsign.py           签名实现（SM3 / Simon / protobuf / x-argus / x-ladon / x-khronos / x-ss-stub / CM）
  fqclient.py         请求封装（curl 传输）+ 端点函数 + 正文解密
  api/                按端点拆分的旧版调用脚本（49 个，含 00_run_all.py）
  endpoints/          ★ 番茄官方端点逐脚本（87 个，编号 001–078 / 084–092）
    README.md         总表（含实测 ✅/⚠️/❌）+ 失败清单 + 81 篇文档→脚本对照表
    00_run_all.py     一键跑全部（末尾打印「通过 N / 失败 M」+ 失败清单）
    _verify_coverage.py  覆盖率校验（docs ↔ 对照表 ↔ 脚本 ↔ py_compile）
  out/                脚本输出目录
  README.md           脚本用法
```

## 快速开始

```bash
# 单个端点（官方端点脚本）
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py
python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011
python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011

# 全部官方端点脚本跑一遍（timeout 45s/条，末尾汇总 + 失败清单）
python3 scripts/endpoints/00_run_all.py
python3 scripts/endpoints/00_run_all.py --only 010,011,062

# 覆盖率校验（81 篇文档 ↔ 87 个脚本）
python3 scripts/endpoints/_verify_coverage.py

# 旧版脚本（scripts/api/）
python3 scripts/api/06_book.py
python3 scripts/api/00_run_all.py
```

每个 `scripts/endpoints/NNN_*.py`：

- 路径占位符（`{book_id}` / `{item_id}` / `{id}` …）是位置参数，带文档示例默认值；
- 通用选项 `--set K=V`（追加/覆盖 query，可重复）、`--body '<json>'`（覆盖默认请求体）；
- 返回码：`0` = 成功（`code=0` 或 HTTP 200 有真实数据），`1` = 失败；
- 脚本头部 `状态:` 行记录最近一次实测结果（2026-12-20）。

## 实测概况（2026-12-20）

- **`scripts/endpoints/` 87 个番茄官方端点脚本：通过 56 / 失败 31**
  - ✅ 通过：搜索、书籍详情 v2、目录（web + App）、正文、书评/段评 v2、段评计数、楼中楼回复列表、
    榜单、分类、频道 Tab、作者/用户资料、书架/阅读进度/历史、分享、有声书、部分视频接口等
  - ⚠️/❌ 失败原因：需登录态（评论发表/点赞）、需真实 UGC 帖子 id / folder_id、旧通道已废弃（`batch_full`）、
    服务端 handler 异常（`comment/list` 110001）、phoenix 视频网关空响应、passport 需 App 权限
- 完整逐条状态、失败清单与「文档 → 脚本」对照见 [scripts/endpoints/README.md](scripts/endpoints/README.md)
- 每端点独立文档见 [docs/endpoints/README.md](docs/endpoints/README.md)

## 必须知道的坑

1. **`aid` 从 query 取**：正文 mget 用 `aid=3040`，其余接口 `aid=1967`；写死 1967 会让正文返回 `code 6000`。
   评论 v2 接口 *必须* 带 `aid=1967`，否则 `code 101003`（`data:null`，看似「不可解析」）。
2. **body 必须是紧凑 JSON**（无空格）——`x-ss-stub = md5(body)`，带空格会判「版本不安全」。
3. **传输走 curl**（或 Dart/OkHttp）：正文网关校验 TLS/客户端指纹，纯 Python `http.client` 会被拒（`code 6000`）。
4. **段评计数不从主接口来**：`idea/list/{item_id}/v1/` 返回每段 count；段评详情走 `novel_comment/item/v2/`。
5. **`comment_source`** 会参与服务端 handler 选择（如 `reply/list` 需 `comment_source=5`）。
6. **免签名端点**：`fanqienovel.com`、`api-lf.fanqiesdk.com`、`security.snssdk.com`、`open-client.douyin.com`
   —— 但 `fanqienovel.com` 必须带 `Referer: https://fanqienovel.com/`；`api5-normal-*.fqnovel.com` 评论 v2 带签名也可通。

## 文档入口

- 每端点超级文档（81 篇）：[docs/endpoints/README.md](docs/endpoints/README.md)
- 端点总表：[docs/ENDPOINTS.md](docs/ENDPOINTS.md)
- 完整 API：[docs/API.md](docs/API.md)
- 实测记录：[docs/API-live-tests.md](docs/API-live-tests.md)
- 签名移植：[docs/SIGN-PORT.md](docs/SIGN-PORT.md)
- 脚本说明：[scripts/README.md](scripts/README.md)

## 数据来源

- 上传的番茄小说 API 逆向文档（APK v7.3.2.32 / version_code 73232，2026-08 实测）
- [GodBook/fanqie-pure-reader](https://github.com/GodBook/fanqie-pure-reader)（Rust 侧端点/签名归纳）

只收录**番茄官方** App/Web 端点；自有网关与第三方书源端点不在本仓。

## 许可证

[GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）。
