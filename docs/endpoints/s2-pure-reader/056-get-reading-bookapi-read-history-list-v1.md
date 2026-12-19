# GET /reading/bookapi/read_history/list/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/read_history/list/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/read_history/list/v1/`
- 位置：rust/src/endpoints/account_history.rs:68-112（本地路由 `POST /api/v1/account/fanqie/history`，dispatch.rs:151）
- 请求参数：`aid=1967&app_name=novelapp&device_platform=android&version_code=73932&version_name=7.3.9.32&device_id={device_id}&iid={install_id}&book_type=0&limit=0&offset={offset}&last_min_read_timestamp_ms=0&full_field=false&is_first_load={true|false}&query_soft_deleted=false`
- header：`Manager::new().generate_headers(query, None)` 签名头 + `Cookie: <用户cookie>` + `User-Agent: com.dragon.read/66732 (...Pixel 4 XL...)`（`DEFAULT_USER_AGENT`）
- 响应解析：透传给本地调用方（8MB 上限）
- 备注：本地入参 `HistoryRequest{cookie, offset, last_min_read_timestamp_ms, is_first_load, device_id}`，仅 POST、禁 query、body 上限 `ACCOUNT_REQUEST_BODY_LIMIT`。
