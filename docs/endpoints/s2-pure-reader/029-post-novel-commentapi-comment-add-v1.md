# POST /novel/commentapi/comment/add/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/commentapi/comment/add/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/novel/commentapi/comment/add/v1/`
- 位置：rust/src/endpoints/comments.rs:19,611-617（`playlet_comment_add`）
- 请求参数：query = `reading724_params()` 并 `aid=1967`（comments.rs:604）；body = `playlet_comment_add_body`（:353-376）：`business_param{book_id, offset(offset_ms, 可选), shark_param{type}(shark_type 可选)}`、`group_id`、`text`、`vid`（可选）
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传
