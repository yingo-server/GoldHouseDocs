# GET /reading/bookapi/search/cue/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/search/cue/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/search/cue/v`
- 位置：rust/src/endpoints/search.rs:141（`search_cue`，route `search_cue`）
- 请求参数：`reading724_params()` + `cue_type` 默认 `0`、`bookstore_tab`（取 `tab_type`）默认 `2`、`user_is_login=0`、`search_source=1`、可选 `tab_name`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传（注释：`data_v1[]` 由 `rotate_interval_ms` 轮播）
