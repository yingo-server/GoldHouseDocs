# docs/sources/ —— 数据源调研笔记（原始归纳）

这里存放做文档时从各个数据源源码里逐文件归纳出来的原始笔记。它们是 `docs/API.md`、
`docs/ALGORITHMS.md` 和 `scripts/endpoints/` 的依据；每条都带 `文件:行号`。

> 笔记里的 `/tmp/src_*`、`/tmp/pure` 等路径是调研时本地克隆的位置，不属于本仓库。

| 文件 | 数据源 | 版本 / commit | 规模 | 主要贡献 |
|---|---|---|---|---|
| `01_upload_doc.md` | 用户上传的《番茄小说 API 逆向文档》(`____API____.md`) | APK v7.3.2.32 文档 | 29 端点 | 最早端点清单、passport 账号服务、两套取数路径 |
| `02_pure_reader.md` | `GodBook/fanqie-pure-reader` | 第一轮（2026-12-19） | 57 节 / 62 host+path | 第一版权威配方（Flutter+Rust） |
| `03_fanqie_api.md` | 本机网关 `fanqie_api` | 第一轮 | 41 对外 API + 上游端点表 | 端点字段语义参考 |
| `04_novel_sound.md` | `ch6vip/novel-sound`（原 fqapp） | 2026-12-19 | 39 端点 | Dart 侧桥接路由表里的上游端点线索 |
| `05_pure_reader_2.4.2.md` | `GodBook/fanqie-pure-reader` | **v2.4.2** `d9ed7d0` | 59 节 | **新增段评正文 `GET /reading/ugc/idea/comment_list/v/`**、`server_channel=38`、DH 正文、设备注册链 |
| `06_maicy_fqapi_collection.md` | `Maicy0609/fanqie-api-collection` | `692fea5` | 64 节 / 80+ host+path | fqapp 移植的完整 HTTP 后端；V5 短剧签名、CENC/spade、书旗、账号写；x-gorgon 8404 |
| `07_linzj_fanqie_dl.md` | `linzj/fanqie-dl` | `7c3c57f` | 8 节 | libmetasec_ml.so 签名逆向（Helios/Medusa）、`api5-normal-sinfonlinec` 的 detail/directory v1 |
| `08_fanqie_go.md` | `Linmord/fanqie-go` | `3ba1494`（2026-12-29） | 36 个新端点 | **2026-12 正文改版权威出处**：appsign（x-gorgon/x-helios/x-medusa）+ 新画像设备（7.3.9.32）+ `reader/full/v`；论坛/IM/消息/短剧/评论写等新端点 |
| `09_fanqie_desktop.md` | `MoYiC6/fanqie-desktop` | `ca80cca`（2026-12-28） | — | Rust 桌面端：`appsign.rs` / `appapi.rs` / `webapi.rs`（fanqie-go 的上游） |
| `10_fanqie_desktop_enhanced.md` | `Linmord/fanqie-desktop-enhanced` | `3f4a111`（2026-12-29） | — | React 前端（Go 网关见 fanqie-go） |
| `11_legado_book_source_protocol.md` | `LegadoTeam/legado`（开源阅读） | `master` 2027-01-01 | BookSource + 7 个规则类 | **书源协议全字段对照**：fanqie_api JSON 书源已覆盖的字段、缺口、可补的端点（发现页 tab / 音频源 / 段评写操作） |
| `REGISTRY.md` | 数据源名单 | 2026-12-28 ~ 12-31 | 90 个仓库 | GitHub 近三天有更新的番茄衍生项目全量名单（按类别） |

## 怎么用这些笔记

1. 找端点是哪来的：`scripts/endpoints/NNN_*.py` 头部 `来源:` → 本目录对应笔记的 `### METHOD /path` 小节。
2. 找算法是照哪段代码移植的：`scripts/fqalgos.py` 的 `ALGO_REGISTRY` → `docs/ALGORITHMS.md` §0 → 笔记里引用的 `file:line`。
3. 想补新端点：先在本目录新增/更新一份笔记，再按 `docs/ALGORITHMS.md` 顶部约定走「登记 → 实现 → 自测 → 生成文档」。
