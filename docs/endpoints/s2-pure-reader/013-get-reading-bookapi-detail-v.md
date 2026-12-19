# GET /reading/bookapi/detail/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/detail/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVEL`）
- URL 模板（book.rs:50）：`{HOST_FQNOVEL}/reading/bookapi/detail/v?book_id={book_id}&aid=1967&app_name=novelapp&channel=xiaomi_1967_64&version_code=65132&version_name=6.5.1.32&device_platform=android&os=android&device_id={device_id}&iid={install_id}&ssmix=a&device_type=FRD-AL10&device_brand=honor&language=zh&os_api=28&os_version=9&manifest_version_code=65132&resolution=1080*1920&dpi=480&update_version_code=65132&pv_player=65132&ac=wifi&host_abi=arm64-v8a&dragon_device_type=phone&rom_version=FRD-AL10%2B8.0.0.556%28C00%29&compliance_status=0`
- 位置：rust/src/endpoints/book.rs:39-40,42-64（`book_detail_legacy`）
- 请求参数：`book_id`（必填，go_query_escape）+ `BOOK_DETAIL_LEGACY_QUERY_SUFFIX`（6.5.1.32 常量包）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传
