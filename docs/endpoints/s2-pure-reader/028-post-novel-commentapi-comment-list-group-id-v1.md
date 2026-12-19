# POST /novel/commentapi/comment/list/{group_id}/v1

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/commentapi/comment/list/{group_id}/v1
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path 模板：`{BOOK_REVIEWS_PATH}{group_id}/v1`，`BOOK_REVIEWS_PATH="/novel/commentapi/comment/list/"`，`group_id` 经 `go_path_escape`
- 位置：rust/src/endpoints/comments.rs:15,267-275（后半段同端点，path 带尾斜杠：`format!("{BOOK_REVIEWS_PATH}{}/v1/", ...)`，comments.rs:649、694 用于 playlet_hot_comments/danmaku、comments.rs:314 用于 playlet_comments）
- 请求参数（query）：`reading724_params()`；POST body 来自 `book_review_body`（comments.rs:100-134）：`business_param` 内 `book_id`、`count`、`cursor`（可选，仅当非空）、`need_count`（`cursor.is_empty()`）、`insert_comment_ids`（可选）、`group_id`、`sort`（默认 1）、`offset`（可选）等；playlet 版 `playlet_comment_body`（:157-182）多 `book_id=series_id`、`tag`（可选）、`insert_comment_ids`；playlet danmaku（:201-219）`count=90`、`group_id=vid`、`sort=1`
- header：`dragon_read_json_headers()`；`DeviceSigned`，method 显式 `POST`
- 响应解析：透传；参数默认：`count=20`（book）、`sort=1`、`group_id` 缺省 = `book_id`
