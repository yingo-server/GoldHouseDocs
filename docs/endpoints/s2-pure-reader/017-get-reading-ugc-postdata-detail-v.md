# GET /reading/ugc/postdata/detail/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/ugc/postdata/detail/v
- host: `https://api3-normal-sinfonlinea.fqnovel.com`（`NOVEL_DETAIL_HOST`）
- path: `/reading/ugc/postdata/detail/v`
- 位置：rust/src/endpoints/book.rs:185-186,246-252（`novel_detail`）
- 请求参数（book.rs:211-240 全量固定）：`post_id`（必填）、`relative_id=0`、`source_type=16`、`relative_type=5`、`ac=wifi`、`channel=43536133a`、`aid=1967`、`app_name=novelapp`、`version_code=70932`、`version_name=7.0.9.32`、`device_platform=android`、`os=android`、`ssmix=a`、`device_type=2112123AC`、`device_brand=Xiaomi`、`language=zh`、`os_api=33`、`os_version=13`、`manifest_version_code=70932`、`resolution=1080*2313`、`dpi=440`、`update_version_code=70932`、`host_abi=armeabi-v7a`、`dragon_device_type=phone`、`pv_player=70932`、`compliance_status=0`、`need_personal_recommend=1`、`player_so_load=1`、`is_android_pad_screen=0`、`rom_version=miui_V816_V816.0.10.0.TLDCNXM`
- header：`novel_detail_headers()`（book.rs:186 附近，7.0.9.32 UA）；模式 **Signed**（非 DeviceSigned）
- 响应解析：透传
