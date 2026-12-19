# GET /reading/ugc/item/mix_data/get/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/ugc/item/mix_data/get/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/ugc/item/mix_data/get/v`
- 位置：rust/src/endpoints/book.rs:294,339-346（`forum_id`）
- 请求参数：`reading724_large_screen_params()`（`resolution` 覆盖为 `1280*2772`，见 comments.rs:56-60）；POST body 为 JSON
- header：`dragon_read_json_headers()`；`DeviceSigned`
- 响应解析：透传
