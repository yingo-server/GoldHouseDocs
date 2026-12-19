# GET /reading/ugc/novel_comment/book/v/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/ugc/novel_comment/book/v/
- host: `https://api3-normal-sinfonlineb.fqnovel.com`（`BOOK_COMMENTS_LEGACY_HOST`）
- path: `/reading/ugc/novel_comment/book/v/`
- 位置：rust/src/endpoints/comments.rs:24-25,763-769（`book_comments_legacy`）
- 请求参数（query）：`book_id`（必填）、`count` 默认 `10`、`offset` 默认 `0` 等（:747-756）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传
