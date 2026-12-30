# 10 · Linmord/fanqie-desktop-enhanced（2026-12-29 · 番茄桌面增强版：Go 网关 + React）

- 仓库：https://github.com/Linmord/fanqie-desktop-enhanced（`main` `3f4a111`，2026-12-29；本地镜像 `/tmp/Linmord_fanqie-desktop-enhanced`）
- 定位：番茄小说桌面版（Go · React · TypeScript · WebView，本地优先），与 `Linmord/fanqie-go` 同一作者。
- 仓库主体是 React 前端（`src/services/*.ts`：`api.ts`、`catalog.ts`、`circlesApi.ts`、`accountState.ts` …），
  Go 网关不在本仓库内（见 fanqie-go 的 `cmd/fanqie-server`）。**API 端点以 `08_fanqie_go.md` 为准**。
- 可参考的前端线索：阅读/听书/短剧/漫画/圈子（circles）等页面的 service 文件与字段命名。
