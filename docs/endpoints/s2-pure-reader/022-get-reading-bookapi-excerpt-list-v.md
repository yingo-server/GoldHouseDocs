# GET /reading/bookapi/excerpt/list/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/excerpt/list/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path/模板：`/reading/bookapi/excerpt/list/v?limit=0&book_id={book_id}` + `BOOK_SHARE_EXCERPT_URL_SUFFIX`（book.rs:406）
- 位置：rust/src/endpoints/book.rs:405-406,541（`book_share`，`mode=excerpt|both`）
- 请求参数：`book_id`、`limit=0`、suffix
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传；`book_share` 的 `mode` 非法时本地返回 `{"excerpts":null,"share_info":null}`
