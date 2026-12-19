# POST /novelfm/playerapi/full/mget/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novelfm/playerapi/full/mget/v1/
- host: `https://novelfm-hl.snssdk.com`（`FULL_MGET_URL`）
- URL 模板：`https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/?aid=3040&app_name=novelapp&channel=0&device_id={device_id}&device_platform=android&device_type=UGFFI55&iid={install_id}&os_version=0&version_code=58932&version_name=5.8.9.32`
- 位置：rust/src/endpoints/full.rs:17,50-64（`get_chapters`，route `full`）
- 请求参数（body JSON）：`{"book_id": book_id, "item_ids": item_ids, "key": <CM::client_handshake() 结果>}`；query 见 URL
- header：`dragon_read_json_headers()`；`DeviceSigned`
- 响应解析：`data.item_infos` 每个 item 的 `content` 用 `CM::decrypt(server_key_b64, content_b64)` 解密（`decrypt_full_item_content`，full.rs:154）；另有 `key` 相关处理
- 备注：`upstream/cm.rs::CM` 自定义大素数 DH 握手，素数 `CM_PRIME_HEX`（cm.rs:17）。

## 评论 / 社区（全部 `dragon_read_json_headers()`，除 legacy / summary / topic）
