# POST https://api5-normal-sinfonlinea.fqnovel.com/reading/user/privilege/add/v/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST https://api5-normal-sinfonlinea.fqnovel.com/reading/user/privilege/add/v/
- host: `https://api5-normal-sinfonlinea.fqnovel.com`
- path: `/reading/user/privilege/add/v/`
- 位置：rust/src/device/register.rs:379-426（`activate_premium`）
- 请求参数（query，排序）：`aid=1967, app_name=novelapp, channel=0, device_id, device_platform=android, device_type, iid, os_version=0, version_code=61532, version_name=6.1.5.32, manifest_version_code=61532, update_version_code=61532`
- 请求体 JSON：`{"add_count_daily":0,"amount":2592000,"privilege_id":7210376203117531962,"from":8,"unique_key":"<ms>"}`
- header：无（`&[]`），不签名
- 响应解析：忽略（失败静默）
