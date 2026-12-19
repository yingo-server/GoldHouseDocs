# GET /reading/bookapi/plan/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/plan/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/plan/v`
- 位置：rust/src/endpoints/home.rs:349（`series_related`）
- 请求参数：`book_id`、`filter_ids`（=book_id，去重过滤），其余来自 `reading724_params()`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传
