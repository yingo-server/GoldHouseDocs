# GET /api/novel/book/directory/detail/v/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /api/novel/book/directory/detail/v/
- host: `https://novel.snssdk.com`
- path: `/api/novel/book/directory/detail/v/`
- 位置：rust/src/endpoints/book.rs:354,389-396（`item_info`）
- 请求参数：`aid=1319`、`item_ids`（必填）等
- header：`item_info_headers()`（含 `Referer: https://novel.snssdk.com/`）；模式 **NoSign**
- 响应解析：透传
