# GET /reading/ugc/novel_comment/topic/v1/  与  /reading/ugc/topic/content/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/ugc/novel_comment/topic/v1/  与  /reading/ugc/topic/content/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path：`community_part=comments` 时 `/reading/ugc/novel_comment/topic/v1/`，否则 `/reading/ugc/topic/content/v1/`
- 位置：rust/src/endpoints/community.rs:44-54（`community_topic`）
- 请求参数：`reading724_params()` + `topic_id`（必填，10–20 位纯数字校验）、`book_id=11111`；comments 模式追加 `service_id=6`、`source=bookstore`、`has_book=true`、`count=20`、`offset`（默认 0，clamp 0..1_000_000）、`sort`（`create_time` 或默认 `smart_hot`）、`session_id`（可选）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 音频 / 听书
