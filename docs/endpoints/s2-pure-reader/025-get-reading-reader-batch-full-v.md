# GET /reading/reader/batch_full/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/reader/batch_full/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`CONTENT_BATCH_URL`）
- URL 模板：`https://api5-normal-sinfonlineb.fqnovel.com/reading/reader/batch_full/v?aid=1967&app_name=novelapp&channel=0&device_platform=android&device_id={device_id}&device_type=Honor10&os_version=0&version_code=66.9&book_id=0&item_ids={item_id}&novel_text_type=1&req_type=1`
- 位置：rust/src/endpoints/content.rs:13-14,22-24,141（`handle_batch`，`item_ids` 含逗号或 `api_type=batch`）；manga.rs:34
- 请求参数：`item_ids`（逗号分隔）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：遍历 `data` 下每个 `{item_id}` 对象的 `content` 字段→`decrypt_upstream` 明文回写；空 data 原样返回
