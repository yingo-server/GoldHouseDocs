# 09 · MoYiC6/fanqie-desktop（2026-12-28 · 番茄 Rust 桌面客户端）

- 仓库：https://github.com/MoYiC6/fanqie-desktop（`main` `ca80cca`，2026-12-28；本地镜像 `/tmp/MoYiC6_fanqie-desktop`）
- 定位：非官方番茄小说桌面客户端（Tauri + Rust），`src-tauri/src/*.rs` 约 9.1k 行：
  `appapi.rs`（App 通道）、`appsign.rs`（新版签名）、`webapi.rs`（网页通道）、`cenc.rs`（短剧 CENC）、
  `hgsign.rs`/`hongguo.rs`（红果同族签名）、`fontdecode.rs`（网页正文字体混淆）、`rank.rs`、`offline.rs`。
- 与 fanqie-go 的关系：fanqie-go `internal/appapi` 注释写明「逐函数移植自 fanqie-desktop 的 appapi.rs（Rust）」；
  两仓库的 `appsign` 算法一致（`appsign.rs` 34KB，带 `testdata/appsign_vectors.json`）。

## 要点

- **2026-12 正文改版**（commit `f730e4e` 2026-12-20：修复“设备注册次数到上限永不清零、正文一直回退网页试读”）
  —— 正文走 `GET {CONTENT_HOST}/reading/reader/full/v`（`appapi.rs:656`）+ 新画像设备 + `appsign.rs`。
- 设备注册：`REGISTER_URL = https://log5-applog-lq.fqnovel.com/service/2/device_register/`（`appapi.rs:28`），
  正文主机 `CONTENT_HOST = https://api5-normal-sinfonlinea.fqnovel.com`（`appapi.rs:29`），
  评论 `COMMENT_HOST = https://api5-normal-sinfonlinec.fqnovel.com`（`appapi.rs:22`）。
- 网页通道（`webapi.rs`，`WEB_HOST = https://fanqienovel.com`）：`/search/{query}`、`/page/{book_id}`、`/reader/{item_id}`。
- 端点与 fanqie-go 同族（`/reader/full/v`、`/crypt/registerkey`、`/novel/commentapi/comment/list/{}/v1/`、
  `/idea/list/{item_id}/v1/`、`/reply/list/{comment_id}/v1/`、`/bookapi/audio/toneinfo/`、
  `/reader/audio/playinfo/`、`/reader/audio/timepoint/`、`/novel/player/video_detail/v1/`、
  `/novel/player/multi_video_model/player/v1`、`/reading/ugc/novel_comment/digg/v`、`/comment/add/v1/`、
  `/reply/add/v1/`、`/reading/bookapi/search/tab/v`、`/reading/bookapi/bookmall/cell/change/v1/`）。
