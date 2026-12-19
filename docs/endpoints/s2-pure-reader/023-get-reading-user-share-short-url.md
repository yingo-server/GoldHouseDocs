# GET /reading/user/share/short_url/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/user/share/short_url/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/user/share/short_url/`
- 位置：rust/src/endpoints/book.rs:516,472-479（`share_short_url`）
- 请求参数：`target`（必填）+ `share_info_device_params()`（book.rs:498-513：`ac=wifi, channel=xiaomi_1967_64, aid=1967, app_name=novelapp, version_code=65132, version_name=6.5.1.32, device_platform=android, os=android, ssmix=a, device_type=FRD-AL10, device_brand=honor, language=zh, os_api=28, os_version=9, manifest_version_code=65132, resolution=1080*1920, dpi=480, update_version_code=65132, pv_player=65132, need_personal_recommend=1, player_so_load=1, is_android_pad_screen=0, host_abi=arm64-v8a, dragon_device_type=phone, compliance_status=0`）
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传

## 正文
