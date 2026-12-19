# GET /reading/bookapi/audio/toneinfo/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/audio/toneinfo/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/audio/toneinfo/`
- 位置：rust/src/endpoints/author.rs:177（`tones`）
- 请求参数：`reading724_params()` + `book_id`（必填）、`is_exempt=false`、`is_local_book=false`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 书籍详情 / 目录 / 分享
