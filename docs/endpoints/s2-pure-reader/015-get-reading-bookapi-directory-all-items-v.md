# GET /reading/bookapi/directory/all_items/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/directory/all_items/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- URL 模板（book.rs:167）：`{HOST_FQNOVEL}/reading/bookapi/directory/all_items/v?book_type=0&item_data_list_md5=&catalog_data_md5=&book_id={book_id}&book_info_md5=&need_version=true&device_id={device_id}&ac=wifi&channel=xiaomi_1967_64&aid=1967&app_name=novelapp&version_code=65132&version_name=6.5.1.32&device_platform=android&os=android&ssmix=a&device_type=FRD-AL10&device_brand=honor&language=zh&os_api=28&os_version=9&manifest_version_code=65132&resolution=1080*1920&dpi=480&update_version_code=65132&pv_player=65132&=&need_personal_recommend=1&player_so_load=1&is_android_pad_screen=0&host_abi=arm64-v8a&dragon_device_type=phone&rom_version=FRD-AL10+8.0.0.556%28C00%29&compliance_status=0`
- 位置：rust/src/endpoints/book.rs:122-123,166-180（`directory`，`api_type != novel` 分支）；video.rs:40-42 同模板
- 请求参数：`book_id`（必填）+ 上述 6.5.1.32 query（注意源码里有个空键 `&=&`）
- header：`user_agent_headers(UA_ANDROID_BROWSER)`（`Mozilla/5.0 (Linux; Android 13)`）；`DeviceSigned`
- 响应解析：透传
