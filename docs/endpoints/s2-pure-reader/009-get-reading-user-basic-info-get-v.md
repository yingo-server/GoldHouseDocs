# GET /reading/user/basic_info/get/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/user/basic_info/get/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/user/basic_info/get/v`
- 位置：rust/src/endpoints/author.rs:46（`author_info`）
- 请求参数：`reading724_params()` 覆盖 `user_id={author_id}`（必填）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传
