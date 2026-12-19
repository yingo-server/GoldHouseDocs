# GoldHouseDocs

番茄小说（Fanqie Novel）App / Web API 逆向文档 + 可直接运行的 Python 端点脚本。

签名（`X-Argus` / `X-Ladon` / `X-Khronos` / `X-SS-Req-Ticket` / `X-SS-Stub`）与正文 CM（3072-bit DH 握手 + AES 解密）全部在 Python 内完成，**不需要登录账号**。

> 前身为 `OriginalBook_Flutter`（Flutter 客户端已移除，只保留 `docs/` 与 `scripts/`）。

## 目录

```
docs/
  API.md               ★ 单文件完整文档（165KB）：总览 / 签名与解密算法 / 公共默认参数 /
                       评论·段评数据结构（42 字段 + 网关字段映射）/ 56 端点（域名·参数·实测响应结构）
scripts/
  fqsign.py            签名与解密库（SM3 / Simon / protobuf / x-argus / x-ladon / x-khronos / x-ss-stub / CM）
  fqclient.py          请求封装（curl 传输）+ 端点函数 + 正文 HTML 转文本
  api/                 旧版按主题的调用脚本（49 个）
  endpoints/           ★ 56 个官方端点脚本（001–078、084–092 中的通过项，全部实测 code=0）
    README.md          56 行总表（方法 / Host / Path / 签名 / 实测）
    00_run_all.py      一键跑全部（末尾汇总 + 失败清单）
  out/                 脚本输出目录
  README.md            脚本用法
```

## 快速开始

```bash
# 单个端点
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py
python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011
python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011

# 56 个全部跑一遍（每条 timeout 45s）
python3 scripts/endpoints/00_run_all.py

# 旧版脚本
python3 scripts/api/06_book.py
python3 scripts/api/00_run_all.py
```

每个 `scripts/endpoints/NNN_*.py`：路径占位符（`{book_id}` / `{item_id}` …）为位置参数，带实测默认值；
支持 `--set k=v`（覆盖/追加 query）、`--body '<json>'`（覆盖 body）；返回码 0 = `code=0`，1 = 失败。
默认设备身份已内置可用：`device_id=4447944712936391`、`install_id=4447944712940487`、`uid=2165407966301368`。

## 实测概况（2026-12-20）

- **56 个番茄官方端点实测通过（code=0）**，对应 56 个脚本 + `docs/API.md` 56 节
- 覆盖：搜索（含 v1 web）、书籍详情 v2、目录（App + web）、正文（mget + CM 解密）、书评/段评 v2、
  段评计数、楼中楼、榜单/分类/频道 Tab、作者/用户资料、书架/阅读历史/阅读进度（list/get）、
  分享（info / short_url）、有声书（detail / toneinfo / playinfo / speech_text）、部分视频接口、设备注册等
- 已删除 31 个未通过脚本（需登录 / 需真实 id / 404 占位路径 / 服务端异常）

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

- **完整文档（单文件）**：[docs/API.md](docs/API.md)（165KB）
  - §1 签名与解密算法（x-argus 逐字段 / x-ladon 34 轮 / SM3 / Simon / AES / CM 3072-bit DH）
  - §2 评论·段评数据结构（v2 评论对象 42 键、`detail_reply_list`、段评计数、楼中楼、与网关字段映射）
  - §3-4 56 端点索引 + 逐端点（URL / Host / 签名 / 实测默认 Query / JSON Body / **实测响应结构**）
- 脚本总表：[scripts/endpoints/README.md](scripts/endpoints/README.md)
- 脚本用法：[scripts/README.md](scripts/README.md)

## 数据来源

- 番茄小说 API 逆向文档（APK v7.3.2.32 / version_code 73232）
- [GodBook/fanqie-pure-reader](https://github.com/GodBook/fanqie-pure-reader)（Rust 参考实现）

只收录**番茄官方** App/Web 端点。

## 许可证

[GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）。
