# GET /reading/reader/audio/timepoint/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/reader/audio/timepoint/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/audio/timepoint/`
- 位置：rust/src/endpoints/audio_text.rs:110,137-144（`audio_timeline` 或独立 route）
- 请求参数：`book_id`、`item_id`、`tone_id`、`req_type` 等（audio_text.rs:128-131）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 视频 / 短剧
