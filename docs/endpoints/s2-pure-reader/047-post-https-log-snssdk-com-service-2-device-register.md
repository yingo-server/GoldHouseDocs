# POST https://log.snssdk.com/service/2/device_register/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST https://log.snssdk.com/service/2/device_register/
- host: `https://log.snssdk.com`
- path: `/service/2/device_register/`
- 位置：rust/src/device/register.rs:286-323（`device_register`）
- 请求参数（query）：`DevInfo::url_params`（:96-140）：`tt_data=a, os_api=29, device_type=MI 12, ssmix=a, manifest_version_code=65132, dpi=560, version_name=6.5.1.32, ts=<now_secs>, cpu_support64=true, app_type=normal, appTheme=light, ac=wifi, host_abi=arm64-v8a, update_version_code=65132, channel=xiaomi_1967_64, _rticket=<now_millis>, device_platform=android, version_code=65132, cdid=<uuid>, os=android, is_android_pad=0, openudid=<hex16>, package=com.dragon.read, resolution=1440*2392, os_version=10, language=zh, device_brand=Xiaomi, need_personal_recommend=1, aid=1967, minor_status=0, app_name=novel, mcc_mnc=46007`（按 key 排序后拼接）
- 请求体：`gzip(json)` 再 `tt_encrypt` 加密：`{"magic_tag":"ss_app_log","header":{...},"_gen_time":<ms>}`；header 内含 `display_name:"番茄小说"`, `update_version_code`, `manifest_version_code`, `aid:1967`, `channel`, `package:"com.dragon.read"`, `app_version:"6.5.1.32"`, `version_code:"65132"`, `sdk_version:"v04.04.05-ov-android"`, `sdk_target_version:29`, `os:"Android"`, `device_model:"MI 12"`, `device_brand:"Xiaomi"`, `device_manufacturer:"Google"`, `device_category:"phone"`, `cpu_abi:"arm64-v8a"`, `release_build:<uuid>`, `density_dpi`, `display_density:"mdpi"`, `resolution:<x 代 *>`, `language:"zh"`, `mac:<rand_mac>`, `timezone:8`, `access:"wifi"`, `not_request_sender:0`, `carrier:"CHINA MOBILE"`, `mcc_mnc:"46007"`, `rom:"EMUI-<13随机>"`, `rom_version`, `sig_hash:<md5(uuid)>`, `openudid`, `clientudid`, `sim_serial_number:[]`, `region:"CN"`, `tz_name:"Asia/Shanghai"`, `tz_offset:28800`, `sim_region:"cn"`
- header：`content-type: application/octet-stream;tt-data=a`、`accept-encoding: gzip`、`user-agent: com.dragon.read/65132 (Linux; U; Android 10; zh_CN; MI 12; Build/MMB29M; Cronet/TTNetVersion:9ac8d95c 2024-11-25 QuicVersion:3f326df4 2024-11-14)`、`host: log.snssdk.com`、`connection: Keep-Alive`
- 响应解析：`device_id_str`/`device_id`、`install_id_str`/`install_id`（`pick_str`）
- 备注：`tt_encrypt`（device/crypto.rs:18，固定 magic `74 63 05 10 00 00`、固定 key blob `TT_FIXED_STRING_B64`）
