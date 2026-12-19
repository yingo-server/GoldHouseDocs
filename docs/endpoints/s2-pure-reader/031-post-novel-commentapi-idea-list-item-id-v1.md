# POST /novel/commentapi/idea/list/{item_id}/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/commentapi/idea/list/{item_id}/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path 模板：`{IDEA_LIST_PATH}{item_id}/v1/`，`IDEA_LIST_PATH="/novel/commentapi/idea/list/"`
- 位置：rust/src/endpoints/comments.rs:16,721-727（`idea_list`）
- 请求参数：query `reading724_params()`；body `idea_list_body`（:223-231）：`item_id`、`item_version`、`comment_source`（默认 0）
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：透传
