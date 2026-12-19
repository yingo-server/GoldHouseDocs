# POST /novel/commentapi/reply/list/{comment_id}/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/commentapi/reply/list/{comment_id}/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path 模板：`{COMMENT_REPLIES_PATH}{comment_id}/v1/`，`COMMENT_REPLIES_PATH="/novel/commentapi/reply/list/"`
- 位置：rust/src/endpoints/comments.rs:17,824-830（`comment_replies`）；comments.rs:867-873（`playlet_comment_replies`，query 换成 `reading724_large_screen_params()`，body 含 `business_param{book_id=series_id, ref_reply_id, insert_reply_ids}`、`group_id`、`comment_id`、`count`）
- 请求参数：query `reading724_params()`；body 含 `business_param.book_id`、`group_id`、`count`、`cursor`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传
