# GET /api/novel/book/directory/list/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /api/novel/book/directory/list/v1/
- host: `https://novel.snssdk.com`（`HOST_NOVEL_SNSSDK`）
- URL 模板（book.rs:150）：`{HOST_NOVEL_SNSSDK}/api/novel/book/directory/list/v1/?app_name=news_article&version_name=7.0.8&app_version=7.0.8&device_id={device_id}&aid=13&device_id={book_id? 见常量}&...`——常量 `DIRECTORY_NOVEL_BOOK_ID_PREFIX` 与 `DIRECTORY_NOVEL_QUERY_SUFFIX`（`&aid=13&device_type=25053RT47C&os_version=15&openudid={openudid}&manifest_version_code=708&update_version_code=70899`），其中 `device_id` 为 `random_numeric_id(16)`（不是设备池 id）
- 位置：rust/src/endpoints/book.rs:124-127,139-164（`directory`，`api_type=novel`）
- 请求参数：`book_id` + 上述新闻端常量
- header：`user_agent_headers("com.ss.android.article.news")`；`DeviceSigned`
- 响应解析：透传
