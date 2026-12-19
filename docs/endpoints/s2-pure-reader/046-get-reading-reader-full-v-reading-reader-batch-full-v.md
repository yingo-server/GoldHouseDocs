# （复用）GET /reading/reader/full/v/ 与 /reading/reader/batch_full/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### （复用）GET /reading/reader/full/v/ 与 /reading/reader/batch_full/v
- host: `https://reading.snssdk.com` 与 `https://api5-normal-sinfonlineb.fqnovel.com`（manga.rs:33-45 两个常量与 content.rs 相同）
- 位置：rust/src/endpoints/manga.rs:85、151（取章节正文取 picInfos）、manga.rs:41-45
- 请求参数：`build_content_url(item_id, api_type)`（api_type 默认 `full`，batch 分支）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：在正文中查找 `picInfos` → `parse_and_download` → `download_image`（`NoSign`、`UA_WINDOWS_BROWSER`、`raw_url` = 图片 URL，manga.rs:403-410）→ `decrypt_manga_image(enc, key)`（AES-256-GCM，12 字节 nonce 前缀 + 16 字节 tag，manga.rs:416）→ 落盘 `/src/{sha256}.{ext}`
- 备注：原图相对 uri 经 `manga_origin_image_url` 补 `https://p3-novel.byteimg.com/origin/{uri}`（manga.rs:271-282）。

## 设备注册链（`rust/src/device/register.rs`，不走 `Upstream`，直接用 `HttpTransport`）
