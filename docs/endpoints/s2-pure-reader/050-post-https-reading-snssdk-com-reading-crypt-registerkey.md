# POST https://reading.snssdk.com/reading/crypt/registerkey

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST https://reading.snssdk.com/reading/crypt/registerkey
- host: `https://reading.snssdk.com`
- path: `/reading/crypt/registerkey`
- 位置：rust/src/device/register.rs:428-538（`register_key`）
- 请求参数（query，排序）：`aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android, iid, os_version=0, version_code=6.1.5.32, version_name=6.1.5.32`
- 请求体：`gzip(json({"content": encrypt_register_key_request(device_id, None)}))`
- header：`User-Agent: com.dragon.read`、`Content-Encoding: gzip` + `Manager::generate_headers(query, Some(compressed))` 签名头；POST
- 响应解析：`data.key`（base64）→ `decrypt_register_key` → 大写 hex 作为设备 `secret_key`；重试 3 次（每次 sleep 1s）
- 备注：解密后的 `secret_key` 用于正文 `decrypt_upstream`（AES-CBC）。

## 书旗（`rust/src/endpoints/shuqi/*` + `upstream/shuqi/*`，全部 `UpstreamMode::NoSign`）
