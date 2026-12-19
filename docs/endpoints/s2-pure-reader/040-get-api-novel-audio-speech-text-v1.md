# GET /api/novel/audio/speech/text/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /api/novel/audio/speech/text/v1/
- host: `https://api-sinfonlinea.fanqiesdk.com`
- path: `/api/novel/audio/speech/text/v1/`
- 位置：rust/src/endpoints/audio_text.rs:22-23,83-90（`audio_timeline`）；wkcontent.rs:10-11,39-47（`wkcontent`，raw_url 拼接）
- 请求参数：`item_id`（缺省取 `item_ids`）、`genre` 默认 `4`、`tone_id` 默认 `99`；其余固定为浏览器端（aid=6589）常量：`device_platform=android, os=android, ssmix=a, aid=6589, app_name=gold_browser, version_code=150800, version_name=15.8.0, manifest_version_code=15800, update_version_code=158004(wkcontent 为 15800), ab_group=94569,102754, ab_feature=94563,102749, resolution=1080*1920, dpi=480, device_type=FRD-AL10, device_brand=honor, language=zh, os_api=28, os_version=9, ac=wifi, current_launch_mode=enter_launch, pass_through=update64, recommend_switch=true, current_launch_mode_hot=enter_launch, is_db=0, today_first_launch_mode=enter_launch, dq_param=1, isTTWebViewHeifSupport=0, plugin=0, openlive_plugin_status=0, client_vid=13599182,15697199,13812938, rom_version=28, iid={install_id}, device_id={device_id}`
- header：audio_text 用 `dragon_read_headers()`；wkcontent 用 `wkcontent_headers()`（`com.cat.readall/15800` UA、`sdk-version:2`、`passport-sdk-version:505317`、`x-vc-bdturing-sdk-version:4.0.3.cn`、`x-tt-request-tag:n=0;s=1;p=0`、`x-ss-dp:6589`）；均 `DeviceSigned`
- 响应解析：透传（语音时间轴文本）
