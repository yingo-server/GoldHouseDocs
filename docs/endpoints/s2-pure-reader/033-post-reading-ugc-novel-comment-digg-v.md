# POST /reading/ugc/novel_comment/digg/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /reading/ugc/novel_comment/digg/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/ugc/novel_comment/digg/v`
- 位置：rust/src/endpoints/comments.rs:22,461-472（`playlet_comment_digg`）
- 请求参数：query `reading724_params()`；body（:447-454）：`comment_id`（必填）、`digg_type`（`liked ? 1 : 3`）、可选 `book_id`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST（虽然路径是 GET 风格的 `/v`，代码固定用 POST）
- 响应解析：透传
