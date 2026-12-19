# GET /api/novel/book/reader/content/v1

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /api/novel/book/reader/content/v1
- host: `https://novel.snssdk.com`（`HOST_NOVEL_SNSSDK`）
- URL 模板：`https://novel.snssdk.com/api/novel/book/reader/content/v1?aid=13&app_name=novelapp&channel=0&device_platform=android&device_type=25053RT47C&item_id={item_id}&os_version=10&support_image=1&version_code=66.9`
- 位置：rust/src/endpoints/dhcontent.rs:13-17,96-105（`fetch_novel_reader_content`，被 content.rs `api_type=novel` 与 toutiao.rs:11-19 route `toutiao` 调用）
- 请求参数：`item_id`（必填，`item_ids` 别名）
- header：`novel_reader_content_headers(y)`：`User-Agent: com.ss.android.article.news/13400 (Linux; U; Android 10; zh_CN; tb8788p1_64_bsp; Build/QQ3A.200805.001; Cronet/TTNetVersion:fc4cebd3 2024-12-10 QuicVersion:d9628e3d 2024-10-11)`，`Accept-Encoding: gzip, deflate`，`y: {DH y}`；模式 **Signed**
- 响应解析：读响应头 `y`、`c`；读 body `data.content`；`c=1` 时把 content 当 c；再 `dh::decrypt_dh_content(y, c, state)` 解密，写回 `data.content` 并加 `data.content_decrypted = true`
- 备注：DH 密钥交换 `upstream/dh.rs::generate_y`（素数 `DH_PRIME_DEC`），`DHState`。
