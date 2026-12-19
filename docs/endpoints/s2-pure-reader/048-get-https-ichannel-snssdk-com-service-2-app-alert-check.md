# GET https://ichannel.snssdk.com/service/2/app_alert_check/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET https://ichannel.snssdk.com/service/2/app_alert_check/
- host: `https://ichannel.snssdk.com`
- path: `/service/2/app_alert_check/`
- 位置：rust/src/device/register.rs:326-377（`app_alert_check`）
- 请求参数：`DevInfo::url_params` + `device_id` + `iid`
- header：`content-type: application/octet-stream;tt-data=a`、`accept-encoding: gzip`、`log-encode-type: gzip`、`x-tt-request-tag: t=0;n=1`、`x-ss-req-ticket:<ms>`、`sdk-version: 2`、`passport-sdk-version:<version_code>`、`x-vc-bdturing-sdk-version: 3.7.4.cn`、`user-agent`、`host: ichannel.snssdk.com`、`connection: Keep-Alive` + `Manager::generate_headers`（x-argus/x-ladon/x-khronos）
- 响应解析：忽略
