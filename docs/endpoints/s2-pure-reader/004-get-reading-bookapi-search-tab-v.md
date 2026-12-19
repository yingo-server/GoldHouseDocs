# GET /reading/bookapi/search/tab/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/search/tab/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- URL 模板（search.rs:13,82）：`https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/search/tab/v?bookshelf_search_plan=4&offset={offset}&user_is_login=1&bookstore_tab=2&passback={passback}&query={query}&count={count}&search_source=1&clicked_content=search_history&use_lynx=false&use_correct=true&tab_type={tab_type}` + `READING_SEARCH_QUERY_SUFFIX`（`&tab_name=store&pad_column_cover=0&is_first_enter_search=false&iid={install_id}&device_id={device_id}&ac=wifi&channel=xiaomi_1967_64&aid=1967&app_name=novelapp&version_code=65132&version_name=6.5.1.32&device_platform=android&os=android&ssmix=a&device_type=FRD-AL10&device_brand=honor&language=zh&os_api=28&os_version=9&manifest_version_code=65132&resolution=1080%2A1920&dpi=480&update_version_code=65132&pv_player=65132&gender=2&need_personal_recommend=1&player_so_load=1&is_android_pad_screen=0&host_abi=arm64-v8a&dragon_device_type=phone&rom_version=FRD-AL10%2B8.0.0.556%28C00%29&compliance_status=0`）
- 位置：rust/src/endpoints/search.rs:13,15,82,93-115（`search_reading`，route `search` 默认路径）
- 请求参数：`query`/`q`（必填）、`offset` 默认 `0`、`count` 默认 `0`、`tab_type` 默认 `1`、`passback` 默认 =offset；`need_personal_recommend` 会被替换为 `personal_recommendation_flag`（0/1）
- header：`dragon_read_headers()`；`DeviceSigned`（因为 suffix 含 `{install_id}`/`{device_id}` 占位符）
- 响应解析：`Upstream::json` → `raw_json` 透传
- 备注：`search_type=fanqie` 时改走下面的 `api.fanqiesdk.com` 搜索。
