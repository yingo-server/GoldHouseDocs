# POST /novel/commentapi/reply/add/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/commentapi/reply/add/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/novel/commentapi/reply/add/v1/`
- 位置：rust/src/endpoints/comments.rs:20,521-531（`playlet_comment_reply`）
- 请求参数：query `reading724_params()`；body（comments.rs:497-512）：`business_param{book_id=series_id, ref_reply_id(可选), insert_reply_ids(可选)}`、`group_id=series_id`、`text`（必填）及可选透传键
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传
