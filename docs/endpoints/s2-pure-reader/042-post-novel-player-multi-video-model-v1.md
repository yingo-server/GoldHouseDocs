# POST /novel/player/multi_video_model/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/player/multi_video_model/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVELB`）
- URL 模板（base.rs:179-181 `phoenix_player_url()`）：`{HOST_FQNOVELB}/novel/player/multi_video_model/v1/?iid={install_id}&device_id={device_id}&ac=wifi&channel=update_64&aid=8662&app_name=novelread&version_code=71332&version_name=7.1.3.32&device_platform=android&os=android&ssmix=a&device_type=25053RT47C&device_brand=Redmi&language=zh&os_api=36&os_version=16&manifest_version_code=71332&resolution=1280*2772&dpi=520&update_version_code=71332&host_abi=arm64-v8a&dragon_device_type=phone&pv_player=71332&compliance_status=0&need_personal_recommend=1&player_so_load=1&is_android_pad_screen=0`
- 位置：rust/src/endpoints/base.rs:178-182；video.rs:220-243（`fetch_phoenix_video_model`，短剧多清晰度）；video.rs:1155（`pseries`）
- 请求参数（body JSON，video.rs:220-232）：`{"biz_param":{"detail_page_version":0,"device_level":3,"disable_digg_stat":false,"need_all_video_definition":true,"need_mp4_align":false,"use_os_player":false,"use_server_dns":false,"video_platform":1024},"mixed_video_id_map":{"1004":[video_id]}}`；pseries 版（video.rs:1127-1146）：`biz_param` 追加 `pseries_type`（默认 5）、`offset`（默认 1）、`count`（默认 30）、`total`（默认 80）、`from_category:"search"`、`category_name:"related"`、`mode:"range"`、`continue_play:0`，`mixed_video_id_map:{"1004":[pseries_id]}`
- header：`phoenix_player_headers()`（`com.phoenix.read/71332` 长 Cronet UA、`x-xs-from-web:0`、`sdk-version:2`）；`DeviceSigned` POST
- 响应解析：video.rs 内解析 `video_list[]`、`main_url`/`backup_url`、`encrypt_info{encrypt,kid,spade_a,encryption_method:"cenc-aes-ctr"}`、`status`、`media_type`（:331、358 测试向量），下载后做 CENC 解密（`mp4_needs_cenc_decrypt`、`cenc_index_for_file`）
