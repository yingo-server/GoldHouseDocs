# GET /reading/bookapi/audio/detail/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/audio/detail/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/audio/detail/`
- 位置：rust/src/endpoints/audio.rs:28,45-52（`audio_book_detail`）
- 请求参数：`reading_724_params()` + `version=v3`、`book_id`（必填）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传
