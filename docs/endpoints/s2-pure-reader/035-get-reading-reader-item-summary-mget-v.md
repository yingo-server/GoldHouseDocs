# GET /reading/reader/item_summary/mget/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/reader/item_summary/mget/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/item_summary/mget/v`
- 位置：rust/src/endpoints/comments.rs:18,898-904（`chapter_summary`）
- 请求参数：`item_ids`、`book_id`（:891-892）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（章节摘要）
