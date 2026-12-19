# GET https://fanqienovel.com/api/reader/directory/detail

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET https://fanqienovel.com/api/reader/directory/detail
- host: `https://fanqienovel.com`
- URL 模板（book.rs:97-107）：`https://fanqienovel.com/api/reader/directory/detail?bookId={book_id}&msToken={ms_token}&a_bogus={a_bogus}`
- 位置：rust/src/endpoints/book.rs:69-118（`book`，route `book`）
- 请求参数：`bookId`（必填）、`msToken`（`generate_ms_token(182)`，字符集 `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_`）、`a_bogus`（`sign::abogus::generate_a_bogus("bookId={book_id}", BOOK_USER_AGENT)`）
- header：`book_headers()`：`User-Agent: Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/136.0.0.0 Mobile Safari/537.36`，`Accept: application/json`；模式 **NoSign**（无 x-argus 等）
- 响应解析：透传
- 备注：这是唯一走 `fanqienovel.com` 的正式端点：`abogus.rs` 生成 a_bogus。
