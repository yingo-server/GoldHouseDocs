# GET /reading/ugc/person/bookshelf/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/ugc/person/bookshelf/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/ugc/person/bookshelf/v`
- 位置：rust/src/endpoints/author.rs:77（`author_bookshelf`）
- 请求参数：`reading724_params()` + `user_id={author_id}`、`count` 默认 `30`、`offset` 默认 `0`、`tab_name=""`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传
