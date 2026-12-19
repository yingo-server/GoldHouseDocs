# GET /reading/bookapi/new_category/front/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/new_category/front/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/new_category/front/v`
- 位置：rust/src/endpoints/search.rs:205（`category_front`，route `category_front`）
- 请求参数：`reading724_params()` + `category_tab` 默认 `1`（1=男频）、`need_hot=0`、`last_chose_tab=1`、`source=0`、`distinct_style=0`、`new_category_tab=1`、`sub_category_tab=0`、`req_scene=0`、`category_tab_v2=1`、`last_choose_tab_v2=1`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传；注释读取 `data.category_tab_config.tab_list[].category_tab/tab_name`、`cell_data[].atom_data[].category_data{name,pic_url,category_id}`，`sub_tabs`
