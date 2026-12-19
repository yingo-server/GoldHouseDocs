# GET /reading/user/share/info/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/user/share/info/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path/模板：`/reading/user/share/info/v`（book.rs:449-455，`share_short_url` 系 param 形式）；模板（book.rs:403）：`/reading/user/share/info/v?tone_id=0&share_type=0&group_id={book_id}` + `BOOK_SHARE_INFO_URL_SUFFIX`（`&only_share_status=false&status=0&...&gender=2&need_personal_recommend=1...&compliance_status=0`，完整见 book.rs:404）
- 位置：rust/src/endpoints/book.rs:403-404,449-455（`playlet_share`）；book.rs:515,538-542（`book_share`，`mode=share|both`）
- 请求参数：`group_id`={book_id}（必填）、suffix 中 6.5.1.32 常量包
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：透传
