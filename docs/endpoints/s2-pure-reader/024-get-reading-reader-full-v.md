# GET /reading/reader/full/v/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/reader/full/v/
- host: `https://reading.snssdk.com`（`CONTENT_FULL_URL`）
- URL 模板：`https://reading.snssdk.com/reading/reader/full/v/?aid=1967&app_name=novelapp&channel=0&device_platform=android&device_id={device_id}&device_type=Honor10&item_id={item_id}&os_version=0&version_code=66.9`
- 位置：rust/src/endpoints/content.rs:12,17-20,38（`content`，`api_type=full` 默认）；manga.rs:33,41
- 请求参数：`item_id`（单个 item，逗号列表时切 batch）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：读取 `data.content`（base64 加密串）→ `crypto::decrypt_upstream(content, dev.secret_key)` 解密后写回 `data.content`；失败时兜底读 `data.novel_data.book_id` 再走 full mget；`full_item_content` 读 `data.item_infos.{item_id}.content`、`.title`
- 备注：加密内容解密；`decrypt_upstream` 见 crypto.rs:196。
