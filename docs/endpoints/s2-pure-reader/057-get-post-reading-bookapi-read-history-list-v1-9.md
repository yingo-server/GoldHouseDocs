# GET/POST /reading/bookapi/read_history/list/v1/ 等 9 个资源

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET/POST /reading/bookapi/read_history/list/v1/ 等 9 个资源
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`ORIGIN`，account_library.rs:13）
- 位置：rust/src/endpoints/account_library.rs:138-250（本地路由 `POST /api/v1/account/fanqie/library`，dispatch.rs:152）
- 资源 → method + path（account_library.rs:139-147）：
  - `history` GET `/reading/bookapi/read_history/list/v1/`
  - `shelf_list` GET `/reading/bookapi/bookshelf/list/v1/`
  - `shelf_info` GET `/reading/bookapi/bookshelf/info/v1/`
  - `progress_list` GET `/reading/bookapi/read_progress/list/v1/`
  - `progress_batch` POST `/reading/bookapi/read_progress/get/v1/`
  - `folder_list` POST `/reading/distribution/bookshelf_folder/list/v1/`
  - `folder_detail` POST `/reading/distribution/bookshelf_folder/detail/v1/`
  - `topping` GET `/reading/bookapi/bookshelf/topping/get/v1/`
  - `tabs` GET `/reading/bookapi/bookshelf/tab/v1/`
- 请求参数：公共 `aid=1967&app_name=novelapp&device_platform=android&version_code=73932&version_name=7.3.9.32&device_id&iid`；history 附加 `book_type, limit=0, offset, last_min_read_timestamp_ms=0, full_field=true, is_first_load=true, query_soft_deleted=false`；shelf_list `server_time=0`；progress_list `limit=0`；topping `min_data_version=0`；tabs `session_data=""`；POST body：progress_batch `{"book_ids":{<book_type>:[ids]}}`、folder_list `{"offset":..,"count":50,"preview_items_limit":50,"target_id":"","has_detail":true}`、folder_detail `{"folder_id":..,"offset":..,"limit":50,"target_id":"","has_detail":true}`
- header：签名头 `Manager::new().generate_headers(query, body)` + `Cookie` + `DEFAULT_USER_AGENT` +（POST 时）`Content-Type: application/json; charset=utf-8`
- 响应解析：透传

## 统计与覆盖

- 本文档共写 **57 个**以 `### METHOD path` 标记的端点点节（其中 1 个为漫画复用小节、2 个账号路由小节各含多个资源：account_library 一节内列出 9 个 `host+path`，书旗 CDN 一节为模板）；对应上游不同 `host+path` 约 **62 个**。
- 覆盖文件（均已读取）：`rust/src/endpoints/{base,home,search,author,book,content,dhcontent,toutiao,wkcontent,comments,community,audio,audio_text,reader_video,full,video,manga,account_history,account_library,util,session,router,mod}.rs`、`rust/src/endpoints/shuqi/{common,book,search,toc,content,mod}.rs`、`rust/src/device/{register,mod,crypto}.rs`、`rust/src/sign/{mod,argus,ladon,simon,sm3,abogus,gorgon,protobuf}.rs`、`rust/src/upstream/{client,cm,dh,http}.rs`、`rust/src/upstream/shuqi/{url,params,request}.rs`、`rust/src/crypto.rs`、`rust/src/config.rs`、`rust/src/dispatch.rs`、`lib/novel/starter_books.dart`。
- `lib/`（Flutter 侧）没有任何番茄 API 调用；所有请求由 Rust 本地服务（默认端口 18921，`config.rs:41`）代理。
- 未修改仓库任何文件。
