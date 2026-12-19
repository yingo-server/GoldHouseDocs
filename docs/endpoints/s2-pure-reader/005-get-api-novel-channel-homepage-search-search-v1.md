# GET /api/novel/channel/homepage/search/search/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /api/novel/channel/homepage/search/search/v1/
- host: `https://api.fanqiesdk.com`
- path: `/api/novel/channel/homepage/search/search/v1/?`
- 位置：rust/src/endpoints/search.rs:10-12,36-60（`search_fanqie`，route `search` + `search_type=fanqie`）
- 请求参数：`q`、`offset` + `FANQIE_SEARCH_QUERY_SUFFIX`：`&enterfrom_aid=&enter_from=inner_search&app_name=news_article&version_name=7.0.8&app_version=7.0.8&channel=tt_huawei2019_yz&version_code=708&device_platform=android&parent_enterfrom=novel_list&novel_host=&aid=13&scm_version=1.0.0.4112&device_type=25053RT47C&device_brand=Redmi&language=zh&os_api=35&os_version=15&openudid={openudid}&update_version_code=70899&plugin=0&tma_jssdk_version=1.10.0.0&rom_version=miui__os2.0.209.0.volcnxm`
- header：`user_agent_headers("com.ss.android.article.news/13400")`；`DeviceSigned`
- 响应解析：先 `strip_control_chars` 去除 ≤0x08/0x0B/0x0C/0x0E–0x1F/0x7F 控制字符再 `serde_json::from_slice`，透传
- 备注：代码注释说明只因 suffix 带 `openudid={openudid}` 才必须用 DeviceSigned。
