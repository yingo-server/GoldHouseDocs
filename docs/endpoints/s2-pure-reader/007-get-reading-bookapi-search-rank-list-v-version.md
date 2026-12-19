# GET /reading/bookapi/search/rank_list/v:version/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/search/rank_list/v:version/
- host: `https://api5-normal-sinfonlinec.fqnovel.com`（`HOST_FQNOVELC`）
- path: `/reading/bookapi/search/rank_list/v:version/`（`:version` 是字面路径段，非占位符）
- 位置：rust/src/endpoints/search.rs:168（`hot_search`，route `hot_search`）
- 请求参数：`reading724_params()` + `show_type` 默认 `472`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传；注释称返回一个 cell 含 50 个 tag：`tag_title`、`tag_attached`、`display_tag`
