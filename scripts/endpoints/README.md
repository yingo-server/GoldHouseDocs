# scripts/endpoints/ —— 番茄官方端点逐脚本（87 个）

> 只收录**番茄官方** App/Web 端点（`docs/endpoints/s1-upload` 29 篇 + `s2-pure-reader` 52 篇 = 81 篇）。
> 自有网关（fanqie_api / novel-sound）与书旗端点已全部移除。

按 **(method, host, path)** 去重后每个上游端点一个可独立运行的 Python 脚本，共 **87** 个
（编号沿用旧编号，存在空号：079–083 / 093–176 已删除）。同一端点出现在多篇文档时合并到同一个脚本，
docstring 的「来源」段列全所有来源 md。

## 目录

```
scripts/endpoints/
├── README.md          # 本文件：判定规则 + 87 行总表（含实测）+ 81 篇「文档 → 脚本」对照
├── 00_run_all.py      # 依次运行全部脚本，末尾打印「通过 N / 失败 M」+ 失败清单
├── _verify_coverage.py# 覆盖率校验（docs 链接 ↔ 对照表 ↔ 脚本存在 ↔ py_compile）
└── NNN_*.py           # 每个 (method, host, path) 一个脚本
```

依赖：`scripts/fqsign.py` / `scripts/fqclient.py`（签名型端点，`sys.path` 自动上溯到 `scripts/`）、
系统 `curl`（签名型端点用它传输）、Python 3 标准库（免签名端点用 `urllib`）。

## 运行方式

```bash
cd scripts/endpoints
python3 001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py
python3 002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011
python3 010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011
python3 00_run_all.py                  # 全部跑一遍（每条 timeout 45s）
python3 00_run_all.py --only 010,011
python3 _verify_coverage.py            # 覆盖率校验
```

每个脚本：

- `main(argv)` + `if __name__ == "__main__": sys.exit(main(sys.argv) or 0)`；
- 路径占位符（`{book_id}` / `{item_id}` / `{id}` / `{n}` …）是位置参数，带文档示例默认值；
- 通用选项 `--set K=V`（追加/覆盖 query，可重复）、`--body '<json>'`（覆盖默认请求体）；
- 打印返回 JSON 前 2000 字符 + `code=…`（或 `status=…`）；返回码：0 成功（`code=0` / HTTP 200 且有数据），1 失败。

环境变量（都可选，有默认值）：

| 变量 | 默认 | 用途 |
|---|---|---|
| `OB_DEVICE_ID` / `OB_INSTALL_ID` / `OB_UID` | `fqsign` 内置 | 签名型端点（`fqclient.base724()`） |
| `OB_COOKIE` | 空 | 免签名端点附加 Cookie（passport / web 域登录态） |

## 两种脚本模板

| 类型 | 判定 | 走什么 |
|---|---|---|
| `fq` 签名型 | host 属番茄网关族（`*.fqnovel.com`、`reading.snssdk.com`、`novelfm-hl.snssdk.com`、`novel.snssdk.com`、`api5-sinfonlineb.novelfm.com`、`log.snssdk.com`、`ichannel.snssdk.com`、`api*.fanqiesdk.com` 等） | `fqclient.request(url, params=fqclient.base724(**extra), body=..., method=...)`（x-argus/x-ladon/x-ss-stub 签名，curl 传输） |
| `none` 免签名 | 文档标注免签名（`fanqienovel.com`、`api-lf.fanqiesdk.com`、`security.snssdk.com`、`open-client.douyin.com`） | `urllib.request` 直连，带浏览器 UA；`fanqienovel.com` 另带 `Referer: https://fanqienovel.com/` |

## 总表（87 条，含实测）

「实测」列：`✅` = 脚本真实运行返回 `code=0`（或 HTTP 200 有真实数据），
`⚠️` = 请求发出但上游业务失败 / 需登录或真实 id / 空响应 / error_code；`❌` = 404/传输失败。
详细原因见各脚本 docstring 顶部 `状态:` 行。

| # | 脚本 | 方法 | Host | Path | 来源 | 实测 |
|---|---|---|---|---|---|---|
| 001 | [001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py](001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py) | GET | api-lf.fanqiesdk.com | `/api/novel/channel/homepage/search/search/v1/` | s1-upload/001-get-https-api-lf-fanqiesdk-com-api-novel-channel-homepag.md | ✅ 实测通过 code=0 |
| 002 | [002_get_fqnovel_reading_bookapi_directory_all_items_v.py](002_get_fqnovel_reading_bookapi_directory_all_items_v.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/directory/all_items/v` | s1-upload/002-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，660209B |
| 003 | [003_get_fanqienovel_api_reader_directory_detail.py](003_get_fanqienovel_api_reader_directory_detail.py) | GET | fanqienovel.com | `/api/reader/directory/detail` | s1-upload/003-https-fanqienovel-com-api-reader-directory-detail.md | ✅ 实测通过 code=0 |
| 004 | [004_get_fqnovel_reading_bookapi_detail_v2.py](004_get_fqnovel_reading_bookapi_detail_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/detail/v2/` | s1-upload/004-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，45436B |
| 005 | [005_post_fqnovel_reading_crypt_registerkey.py](005_post_fqnovel_reading_crypt_registerkey.py) | POST | api5-normal-sinfonlinea.fqnovel.com | `/reading/crypt/registerkey` | s1-upload/005-post-https-api5-normal-sinfonlinea-fqnovel-com-reading-c.md | ⚠️ 上游业务失败：code=500002 verify fail |
| 006 | [006_get_fqnovel_reading_reader_full_v.py](006_get_fqnovel_reading_reader_full_v.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/reader/full/v` | s1-upload/006-https-api5-normal-sinfonlinea-fqnovel-com-reading-reader.md | ⚠️ HTTP 200 但响应体为空 |
| 007 | [007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py](007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/bookmall/homepage/v2/` | s1-upload/007-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，387741B |
| 008 | [008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py](008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/bookmall/tab/v2/` | s1-upload/008-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，670970B |
| 009 | [009_get_fqnovel_reading_bookapi_category_list_v2.py](009_get_fqnovel_reading_bookapi_category_list_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/category/list/v2/` | s1-upload/009-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，443B |
| 010 | [010_get_fqnovel_reading_ugc_novel_comment_book_v2.py](010_get_fqnovel_reading_ugc_novel_comment_book_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/ugc/novel_comment/book/v2/` | s1-upload/010-https-api5-normal-sinfonlinea-fqnovel-com-reading-ugc-no.md | ✅ 实测通过 code=0，224857B |
| 011 | [011_get_fqnovel_reading_ugc_novel_comment_item_v2.py](011_get_fqnovel_reading_ugc_novel_comment_item_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/ugc/novel_comment/item/v2/` | s1-upload/011-https-api5-normal-sinfonlinea-fqnovel-com-reading-ugc-no.md | ✅ 实测通过 code=0，112733B |
| 012 | [012_get_security_snssdk_passport_account_info_v2.py](012_get_security_snssdk_passport_account_info_v2.py) | GET | security.snssdk.com | `/passport/account/info/v2/` | s1-upload/012-get-https-security-snssdk-com-passport-account-info-v2-a.md | ⚠️ 上游返回 error_code=13 会话过期，请重新登录 |
| 013 | [013_get_security_snssdk_passport_open_token_info.py](013_get_security_snssdk_passport_open_token_info.py) | GET | security.snssdk.com | `/passport/open/token_info/` | s1-upload/013-get-https-security-snssdk-com-passport-open-token-info-a.md | ⚠️ 上游返回 error_code=16 该应用无权限 |
| 014 | [014_post_security_snssdk_passport_open_send_code.py](014_post_security_snssdk_passport_open_send_code.py) | POST | security.snssdk.com | `/passport/open/send_code/` | s1-upload/014-post-https-security-snssdk-com-passport-open-send-code.md | ⚠️ 上游返回 error_code=16 该应用无权限 |
| 015 | [015_post_security_snssdk_passport_auth_login.py](015_post_security_snssdk_passport_auth_login.py) | POST | security.snssdk.com | `/passport/auth/login/` | s1-upload/015-post-https-security-snssdk-com-passport-auth-login.md | ⚠️ 上游返回 error_code=7 访问太频繁，请稍后再试 |
| 016 | [016_post_security_snssdk_passport_auth_one_login.py](016_post_security_snssdk_passport_auth_one_login.py) | POST | security.snssdk.com | `/passport/auth/one_login/` | s1-upload/016-post-https-security-snssdk-com-passport-auth-one-login.md | ⚠️ 上游返回 error_code=7 访问太频繁，请稍后再试 |
| 017 | [017_post_security_snssdk_passport_auth_bind_login.py](017_post_security_snssdk_passport_auth_bind_login.py) | POST | security.snssdk.com | `/passport/auth/bind_login/` | s1-upload/017-post-https-security-snssdk-com-passport-auth-bind-login.md | ⚠️ 上游返回 error_code=7 访问太频繁，请稍后再试 |
| 018 | [018_get_open_client_douyin_passport_open_action.py](018_get_open_client_douyin_passport_open_action.py) | GET | open-client.douyin.com | `/passport/open/{action}` | s1-upload/018-https-open-client-douyin-com-passport-open.md | ⚠️ 上游返回 error_code=7 系统繁忙，请稍后再试 |
| 019 | [019_get_fqnovel_reading_bookapi_multi_detail_v2.py](019_get_fqnovel_reading_bookapi_multi_detail_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/multi-detail/v2/` | s1-upload/020-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ⚠️ HTTP 200 但响应体为空 |
| 020 | [020_get_fqnovel_reading_bookapi_ranklist_sequence_v2.py](020_get_fqnovel_reading_bookapi_ranklist_sequence_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/ranklist/sequence/v2/` | s1-upload/021-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ⚠️ 上游业务失败：code=100103 PARAM_INVALID |
| 021 | [021_get_fqnovel_reading_bookapi_ranklist_random_v2.py](021_get_fqnovel_reading_bookapi_ranklist_random_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/ranklist/random/v2/` | s1-upload/022-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ⚠️ 上游业务失败：code=100103 PARAM_INVALID |
| 022 | [022_get_fqnovel_reading_bookapi_search_hot_search_v2.py](022_get_fqnovel_reading_bookapi_search_hot_search_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/search/hot-search/v2/` | s1-upload/023-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，986B |
| 023 | [023_get_fqnovel_reading_bookapi_search_suggest_v2.py](023_get_fqnovel_reading_bookapi_search_suggest_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/search/suggest/v2/` | s1-upload/024-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，8679B |
| 024 | [024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py](024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/bookshelf/list/v2/` | s1-upload/025-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，122B |
| 025 | [025_get_fqnovel_reading_bookapi_read_progress_sync_v2.py](025_get_fqnovel_reading_bookapi_read_progress_sync_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/read_progress/sync/v2/` | s1-upload/026-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ❌ 占位路径 404 |
| 026 | [026_get_fqnovel_reading_bookapi_read_progress_get_v2.py](026_get_fqnovel_reading_bookapi_read_progress_get_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/read_progress/get/v2/` | s1-upload/026-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ❌ 占位路径 404 |
| 027 | [027_get_fqnovel_reading_bookapi_read_progress_item_sync_v2.py](027_get_fqnovel_reading_bookapi_read_progress_item_sync_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/read_progress/item/sync/v2/` | s1-upload/026-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ❌ 占位路径 404 |
| 028 | [028_get_fqnovel_reading_bookapi_read_progress_upload_v2.py](028_get_fqnovel_reading_bookapi_read_progress_upload_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/read_progress/upload/v2/` | s1-upload/026-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ❌ 占位路径 404 |
| 029 | [029_get_fqnovel_reading_bookapi_read_history_update_v2.py](029_get_fqnovel_reading_bookapi_read_history_update_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/read_history/update/v2/` | s1-upload/027-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ❌ 占位路径 404 |
| 030 | [030_get_fqnovel_reading_bookapi_audio_detail.py](030_get_fqnovel_reading_bookapi_audio_detail.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/audio/detail/` | s1-upload/028-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，22732B |
| 031 | [031_get_fqnovel_reading_bookapi_audio_playurl.py](031_get_fqnovel_reading_bookapi_audio_playurl.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/audio/playurl/` | s1-upload/028-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ❌ 占位路径 404 |
| 032 | [032_get_fqnovel_reading_bookapi_audio_toneinfo.py](032_get_fqnovel_reading_bookapi_audio_toneinfo.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/audio/toneinfo/` | s1-upload/028-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md | ✅ 实测通过 code=0，12809B |
| 033 | [033_get_fqnovel_reading_reader_audio_playinfo.py](033_get_fqnovel_reading_reader_audio_playinfo.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/reader/audio/playinfo/` | s1-upload/029-https-api5-normal-sinfonlinea-fqnovel-com-reading-reader.md | ✅ 实测通过 code=0，3673B |
| 034 | [034_get_fqnovel_reading_bookapi_bookmall_tab_v.py](034_get_fqnovel_reading_bookapi_bookmall_tab_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookmall/tab/v` | s2-pure-reader/001-get-reading-bookapi-bookmall-tab-v.md | ✅ 实测通过 code=0，691989B |
| 035 | [035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py](035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookmall/cell/change/v` | s2-pure-reader/002-get-reading-bookapi-bookmall-cell-change-v.md | ✅ 实测通过 code=0，478730B |
| 036 | [036_get_fqnovel_reading_bookapi_plan_v.py](036_get_fqnovel_reading_bookapi_plan_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/plan/v` | s2-pure-reader/003-get-reading-bookapi-plan-v.md | ⚠️ 上游业务失败：code=100103 PARAM_INVALID |
| 037 | [037_get_fqnovel_reading_bookapi_search_tab_v.py](037_get_fqnovel_reading_bookapi_search_tab_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/search/tab/v` | s2-pure-reader/004-get-reading-bookapi-search-tab-v.md | ✅ 实测通过 code=0，778471B |
| 038 | [038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py](038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py) | GET | api.fanqiesdk.com | `/api/novel/channel/homepage/search/search/v1/` | s2-pure-reader/005-get-api-novel-channel-homepage-search-search-v1.md | ✅ 实测通过 code=0，13985B |
| 039 | [039_get_fqnovel_reading_bookapi_search_cue_v.py](039_get_fqnovel_reading_bookapi_search_cue_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/search/cue/v` | s2-pure-reader/006-get-reading-bookapi-search-cue-v.md | ✅ 实测通过 code=0，1266B |
| 040 | [040_get_fqnovel_reading_bookapi_search_rank_list_v2.py](040_get_fqnovel_reading_bookapi_search_rank_list_v2.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/bookapi/search/rank_list/v2/` | s2-pure-reader/007-get-reading-bookapi-search-rank-list-v-version.md | ✅ 实测通过 code=0，21759B |
| 041 | [041_get_fqnovel_reading_bookapi_new_category_front_v.py](041_get_fqnovel_reading_bookapi_new_category_front_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/new_category/front/v` | s2-pure-reader/008-get-reading-bookapi-new-category-front-v.md | ✅ 实测通过 code=0，93370B |
| 042 | [042_get_fqnovel_reading_user_basic_info_get_v.py](042_get_fqnovel_reading_user_basic_info_get_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/user/basic_info/get/v` | s2-pure-reader/009-get-reading-user-basic-info-get-v.md | ✅ 实测通过 code=0，2358B |
| 043 | [043_get_fqnovel_reading_ugc_person_bookshelf_v.py](043_get_fqnovel_reading_ugc_person_bookshelf_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/person/bookshelf/v` | s2-pure-reader/010-get-reading-ugc-person-bookshelf-v.md | ✅ 实测通过 code=0，22204B |
| 044 | [044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py](044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookmall/cell/change/v1/` | s2-pure-reader/011-get-reading-bookapi-bookmall-cell-change-v1.md | ✅ 实测通过 code=0，4771647B |
| 045 | [045_get_fqnovel_reading_bookapi_detail_v.py](045_get_fqnovel_reading_bookapi_detail_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/detail/v` | s2-pure-reader/013-get-reading-bookapi-detail-v.md | ✅ 实测通过 code=0，45444B |
| 046 | [046_get_novel_snssdk_api_novel_book_directory_list_v1.py](046_get_novel_snssdk_api_novel_book_directory_list_v1.py) | GET | novel.snssdk.com | `/api/novel/book/directory/list/v1/` | s2-pure-reader/016-get-api-novel-book-directory-list-v1.md | ✅ 实测通过 code=0，51249B |
| 047 | [047_get_fqnovel_reading_ugc_postdata_detail_v.py](047_get_fqnovel_reading_ugc_postdata_detail_v.py) | GET | api3-normal-sinfonlinea.fqnovel.com | `/reading/ugc/postdata/detail/v` | s2-pure-reader/017-get-reading-ugc-postdata-detail-v.md | ⚠️ 参数已按文档补全 |
| 048 | [048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py](048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/book/recommend_data_plan/v` | s2-pure-reader/018-get-reading-reader-book-recommend-data-plan-v.md | ✅ 实测通过 code=0，40B |
| 049 | [049_get_fqnovel_reading_ugc_item_mix_data_get_v.py](049_get_fqnovel_reading_ugc_item_mix_data_get_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/item/mix_data/get/v` | s2-pure-reader/019-get-reading-ugc-item-mix-data-get-v.md | ✅ 实测通过 code=0 |
| 050 | [050_get_novel_snssdk_api_novel_book_directory_detail_v.py](050_get_novel_snssdk_api_novel_book_directory_detail_v.py) | GET | novel.snssdk.com | `/api/novel/book/directory/detail/v/` | s2-pure-reader/020-get-api-novel-book-directory-detail-v.md | ✅ 实测通过 code=0 |
| 051 | [051_get_fqnovel_reading_user_share_info_v.py](051_get_fqnovel_reading_user_share_info_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/user/share/info/v` | s2-pure-reader/021-get-reading-user-share-info-v.md | ✅ 实测通过 code=0，3606B |
| 052 | [052_get_fqnovel_reading_bookapi_excerpt_list_v.py](052_get_fqnovel_reading_bookapi_excerpt_list_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/excerpt/list/v` | s2-pure-reader/022-get-reading-bookapi-excerpt-list-v.md | ✅ 实测通过 code=0，117B |
| 053 | [053_get_fqnovel_reading_user_share_short_url.py](053_get_fqnovel_reading_user_share_short_url.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/user/share/short_url/` | s2-pure-reader/023-get-reading-user-share-short-url.md | ✅ 实测通过 code=0 |
| 054 | [054_get_reading_snssdk_reading_reader_full_v.py](054_get_reading_snssdk_reading_reader_full_v.py) | GET | reading.snssdk.com | `/reading/reader/full/v/` | s2-pure-reader/024-get-reading-reader-full-v.md | ⚠️ 参数已按文档补全 |
| 055 | [055_get_fqnovel_reading_reader_batch_full_v.py](055_get_fqnovel_reading_reader_batch_full_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/batch_full/v` | s2-pure-reader/025-get-reading-reader-batch-full-v.md | ⚠️ 参数已按文档补全 |
| 056 | [056_get_novel_snssdk_api_novel_book_reader_content_v1.py](056_get_novel_snssdk_api_novel_book_reader_content_v1.py) | GET | novel.snssdk.com | `/api/novel/book/reader/content/v1` | s2-pure-reader/026-get-api-novel-book-reader-content-v1.md | ⚠️ 参数已按文档补全 |
| 057 | [057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py](057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py) | POST | novelfm-hl.snssdk.com | `/novelfm/playerapi/full/mget/v1/` | s2-pure-reader/027-post-novelfm-playerapi-full-mget-v1.md | ✅ 实测通过 code=0，14196B |
| 058 | [058_post_fqnovel_novel_commentapi_comment_list_group_id_v1.py](058_post_fqnovel_novel_commentapi_comment_list_group_id_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/commentapi/comment/list/{group_id}/v1` | s2-pure-reader/028-post-novel-commentapi-comment-list-group-id-v1.md | ⚠️ 参数已核对 |
| 059 | [059_post_fqnovel_novel_commentapi_comment_add_v1.py](059_post_fqnovel_novel_commentapi_comment_add_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/commentapi/comment/add/v1/` | s2-pure-reader/029-post-novel-commentapi-comment-add-v1.md | ⚠️ 参数已核对 |
| 060 | [060_post_fqnovel_novel_commentapi_reply_add_v1.py](060_post_fqnovel_novel_commentapi_reply_add_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/commentapi/reply/add/v1/` | s2-pure-reader/030-post-novel-commentapi-reply-add-v1.md | ⚠️ 参数已核对 |
| 061 | [061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py](061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/commentapi/idea/list/{item_id}/v1/` | s2-pure-reader/031-post-novel-commentapi-idea-list-item-id-v1.md | ✅ 实测通过 code=0，12749B |
| 062 | [062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py](062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/commentapi/reply/list/{comment_id}/v1/` | s2-pure-reader/032-post-novel-commentapi-reply-list-comment-id-v1.md | ✅ 实测通过 code=0 |
| 063 | [063_post_fqnovel_reading_ugc_novel_comment_digg_v.py](063_post_fqnovel_reading_ugc_novel_comment_digg_v.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/novel_comment/digg/v` | s2-pure-reader/033-post-reading-ugc-novel-comment-digg-v.md | ⚠️ 参数已补齐 |
| 064 | [064_get_fqnovel_reading_ugc_novel_comment_book_v.py](064_get_fqnovel_reading_ugc_novel_comment_book_v.py) | GET | api3-normal-sinfonlineb.fqnovel.com | `/reading/ugc/novel_comment/book/v/` | s2-pure-reader/034-get-reading-ugc-novel-comment-book-v.md | ✅ 实测通过 code=0，224971B |
| 065 | [065_get_fqnovel_reading_reader_item_summary_mget_v.py](065_get_fqnovel_reading_reader_item_summary_mget_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/item_summary/mget/v` | s2-pure-reader/035-get-reading-reader-item-summary-mget-v.md | ✅ 实测通过 code=0，1047B |
| 066 | [066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py](066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/novel_comment/topic/v1/` | s2-pure-reader/036-get-reading-ugc-novel-comment-topic-v1-reading-ugc-topic.md | ✅ 实测通过 code=0，7588B |
| 067 | [067_get_fqnovel_reading_ugc_topic_content_v1.py](067_get_fqnovel_reading_ugc_topic_content_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/topic/content/v1/` | s2-pure-reader/036-get-reading-ugc-novel-comment-topic-v1-reading-ugc-topic.md | ✅ 实测通过 code=0，34391B |
| 068 | [068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py](068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py) | POST | api5-sinfonlineb.novelfm.com | `/novelfm/playerapi/video_model/mget/v1` | s2-pure-reader/039-post-novelfm-playerapi-video-model-mget-v1.md | ✅ 实测通过 code=0，3654B |
| 069 | [069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py](069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py) | GET | api-sinfonlinea.fanqiesdk.com | `/api/novel/audio/speech/text/v1/` | s2-pure-reader/040-get-api-novel-audio-speech-text-v1.md | ✅ 实测通过 code=0，15579B |
| 070 | [070_get_fqnovel_reading_reader_audio_timepoint.py](070_get_fqnovel_reading_reader_audio_timepoint.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/audio/timepoint/` | s2-pure-reader/041-get-reading-reader-audio-timepoint.md | ✅ 实测通过 code=0，9056B |
| 071 | [071_post_fqnovel_novel_player_multi_video_model_v1.py](071_post_fqnovel_novel_player_multi_video_model_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/player/multi_video_model/v1/` | s2-pure-reader/042-post-novel-player-multi-video-model-v1.md | ⚠️ 参数已按文档补齐 |
| 072 | [072_post_fqnovel_novel_player_video_detail_v1.py](072_post_fqnovel_novel_player_video_detail_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/player/video_detail/v1/` | s2-pure-reader/043-post-novel-player-video-detail-v1.md | ✅ 实测通过 code=0，768238B |
| 073 | [073_post_fqnovel_novel_player_video_model_v1.py](073_post_fqnovel_novel_player_video_model_v1.py) | POST | api3-normal-sinfonlinea.fqnovel.com | `/novel/player/video_model/v1/` | s2-pure-reader/044-post-novel-player-video-model-v1.md | ⚠️ 参数已按文档补齐 |
| 074 | [074_get_fqnovel_reading_reader_video_timepoint.py](074_get_fqnovel_reading_reader_video_timepoint.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/video/timepoint/` | s2-pure-reader/045-get-reading-reader-video-timepoint.md | ✅ 实测通过 code=0，2253B |
| 075 | [075_post_log_snssdk_service_2_device_register.py](075_post_log_snssdk_service_2_device_register.py) | POST | log.snssdk.com | `/service/2/device_register/` | s2-pure-reader/047-post-https-log-snssdk-com-service-2-device-register.md | ✅ 实测通过 HTTP 200，55B |
| 076 | [076_get_ichannel_snssdk_service_2_app_alert_check.py](076_get_ichannel_snssdk_service_2_app_alert_check.py) | GET | ichannel.snssdk.com | `/service/2/app_alert_check/` | s2-pure-reader/048-get-https-ichannel-snssdk-com-service-2-app-alert-check.md | ✅ 实测通过 HTTP 200，21B |
| 077 | [077_post_fqnovel_reading_user_privilege_add_v.py](077_post_fqnovel_reading_user_privilege_add_v.py) | POST | api5-normal-sinfonlinea.fqnovel.com | `/reading/user/privilege/add/v/` | s2-pure-reader/049-post-https-api5-normal-sinfonlinea-fqnovel-com-reading-u.md | ✅ 实测通过 code=0 |
| 078 | [078_post_reading_snssdk_reading_crypt_registerkey.py](078_post_reading_snssdk_reading_crypt_registerkey.py) | POST | reading.snssdk.com | `/reading/crypt/registerkey` | s2-pure-reader/050-post-https-reading-snssdk-com-reading-crypt-registerkey.md | ⚠️ 参数已按文档补齐 |
| 084 | [084_get_fqnovel_reading_bookapi_read_history_list_v1.py](084_get_fqnovel_reading_bookapi_read_history_list_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/read_history/list/v1/` | s2-pure-reader/056-get-reading-bookapi-read-history-list-v1.md | ✅ 实测通过 code=0，119B |
| 085 | [085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py](085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/list/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ✅ 实测通过 code=0，122B |
| 086 | [086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py](086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/info/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ✅ 实测通过 code=0，99B |
| 087 | [087_get_fqnovel_reading_bookapi_read_progress_list_v1.py](087_get_fqnovel_reading_bookapi_read_progress_list_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/read_progress/list/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ✅ 实测通过 code=0，77B |
| 088 | [088_post_fqnovel_reading_bookapi_read_progress_get_v1.py](088_post_fqnovel_reading_bookapi_read_progress_get_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/read_progress/get/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ✅ 实测通过 code=0，77B |
| 089 | [089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py](089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/distribution/bookshelf_folder/list/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ✅ 实测通过 code=0，217B |
| 090 | [090_post_fqnovel_reading_distribution_bookshelf_folder_detail_v1.py](090_post_fqnovel_reading_distribution_bookshelf_folder_detail_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/distribution/bookshelf_folder/detail/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ⚠️ 参数已核对 |
| 091 | [091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py](091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/topping/get/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ✅ 实测通过 code=0，56B |
| 092 | [092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py](092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/tab/v1/` | s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md | ✅ 实测通过 code=0，319B |

**实测汇总（2026-12-20）：通过 56 / 失败 31（共 87）**

### 失败清单（逐条）

| # | 脚本 | 端点 | 原因 |
|---|---|---|---|
| 005 | `005_post_fqnovel_reading_crypt_registerkey.py` | POST api5-normal-sinfonlinea.fqnovel.com/reading/crypt/registerkey | ⚠️ 上游业务失败：code=500002 verify fail（2026-12-20 实跑；需加密 content 体） |
| 006 | `006_get_fqnovel_reading_reader_full_v.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/reader/full/v | ⚠️ HTTP 200 但响应体为空（2026-12-20 实跑） |
| 012 | `012_get_security_snssdk_passport_account_info_v2.py` | GET security.snssdk.com/passport/account/info/v2/ | ⚠️ 上游返回 error_code=13 会话过期，请重新登录（2026-12-20 实跑） |
| 013 | `013_get_security_snssdk_passport_open_token_info.py` | GET security.snssdk.com/passport/open/token_info/ | ⚠️ 上游返回 error_code=16 该应用无权限（2026-12-20 实跑） |
| 014 | `014_post_security_snssdk_passport_open_send_code.py` | POST security.snssdk.com/passport/open/send_code/ | ⚠️ 上游返回 error_code=16 该应用无权限（2026-12-20 实跑） |
| 015 | `015_post_security_snssdk_passport_auth_login.py` | POST security.snssdk.com/passport/auth/login/ | ⚠️ 上游返回 error_code=7 访问太频繁，请稍后再试（2026-12-20 实跑） |
| 016 | `016_post_security_snssdk_passport_auth_one_login.py` | POST security.snssdk.com/passport/auth/one_login/ | ⚠️ 上游返回 error_code=7 访问太频繁，请稍后再试（2026-12-20 实跑） |
| 017 | `017_post_security_snssdk_passport_auth_bind_login.py` | POST security.snssdk.com/passport/auth/bind_login/ | ⚠️ 上游返回 error_code=7 访问太频繁，请稍后再试（2026-12-20 实跑） |
| 018 | `018_get_open_client_douyin_passport_open_action.py` | GET open-client.douyin.com/passport/open/{action} | ⚠️ 上游返回 error_code=7 系统繁忙，请稍后再试（2026-12-20 实跑） |
| 019 | `019_get_fqnovel_reading_bookapi_multi_detail_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/multi-detail/v2/ | ⚠️ HTTP 200 但响应体为空（2026-12-20 实跑） |
| 020 | `020_get_fqnovel_reading_bookapi_ranklist_sequence_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/ranklist/sequence/v2/ | ⚠️ 上游业务失败：code=100103 PARAM_INVALID（2026-12-20 实跑） |
| 021 | `021_get_fqnovel_reading_bookapi_ranklist_random_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/ranklist/random/v2/ | ⚠️ 上游业务失败：code=100103 PARAM_INVALID（2026-12-20 实跑） |
| 025 | `025_get_fqnovel_reading_bookapi_read_progress_sync_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/read_progress/sync/v2/ | ❌ 占位路径 404（2026-12-20：4 个 fqnovel host + web 均 404）——真实端点 GET /reading/bookapi/read_progress/list/v1/（087 ✅） |
| 026 | `026_get_fqnovel_reading_bookapi_read_progress_get_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/read_progress/get/v2/ | ❌ 占位路径 404（2026-12-20）——真实端点 GET /reading/bookapi/read_progress/get/v1/ 走 POST（088 ✅） |
| 027 | `027_get_fqnovel_reading_bookapi_read_progress_item_sync_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/read_progress/item/sync/v2/ | ❌ 占位路径 404（2026-12-20）——read_progress 真实端点为 list/v1、get/v1（087/088 ✅） |
| 028 | `028_get_fqnovel_reading_bookapi_read_progress_upload_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/read_progress/upload/v2/ | ❌ 占位路径 404（2026-12-20）——read_progress 真实端点为 list/v1、get/v1（087/088 ✅） |
| 029 | `029_get_fqnovel_reading_bookapi_read_history_update_v2.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/read_history/update/v2/ | ❌ 占位路径 404（2026-12-20）——真实端点 GET /reading/bookapi/read_history/list/v1/（084 ✅） |
| 031 | `031_get_fqnovel_reading_bookapi_audio_playurl.py` | GET api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/audio/playurl/ | ❌ 占位路径 404（2026-12-20）——音频播放真实端点 POST api5-sinfonlineb.novelfm.com/novelfm/playerapi/video_model/mget/v1（068 ✅）、GET /reading/bookapi/audio/d |
| 036 | `036_get_fqnovel_reading_bookapi_plan_v.py` | GET api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/plan/v | ⚠️ 上游业务失败：code=100103 PARAM_INVALID（2026-12-20 实跑） |
| 047 | `047_get_fqnovel_reading_ugc_postdata_detail_v.py` | GET api3-normal-sinfonlinea.fqnovel.com/reading/ugc/postdata/detail/v | ⚠️ 参数已按文档补全（2026-12-20 实测）：有效格式 post_id 返回 code=101031 该帖子已被删除（需真实 UGC 帖子 id） |
| 054 | `054_get_reading_snssdk_reading_reader_full_v.py` | GET reading.snssdk.com/reading/reader/full/v/ | ⚠️ 参数已按文档补全（2026-12-20 实测）：仍 HTTP 200 空响应（旧 full/v 网关拦截，文档建议改 full/mget） |
| 055 | `055_get_fqnovel_reading_reader_batch_full_v.py` | GET api5-normal-sinfonlineb.fqnovel.com/reading/reader/batch_full/v | ⚠️ 参数已按文档补全（2026-12-20 实测）：仍 code=110 ERROR（旧 batch_full 通道已废弃） |
| 056 | `056_get_novel_snssdk_api_novel_book_reader_content_v1.py` | GET novel.snssdk.com/api/novel/book/reader/content/v1 | ⚠️ 参数已按文档补全（2026-12-20 实测）：仍 code=1101001（需 DH y 头解密，非 query 参数问题） |
| 058 | `058_post_fqnovel_novel_commentapi_comment_list_group_id_v1.py` | POST api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/comment/list/{group_id}/v1 | ⚠️ 参数已核对（2026-12-20 实测）：body 补 cursor 后仍 code=110001 未知异常（服务端 handler 缺省） |
| 059 | `059_post_fqnovel_novel_commentapi_comment_add_v1.py` | POST api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/comment/add/v1/ | ⚠️ 参数已核对（2026-12-20 实测）：code=103008 无社区功能（需登录态/社区开关，非参数问题） |
| 060 | `060_post_fqnovel_novel_commentapi_reply_add_v1.py` | POST api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/reply/add/v1/ | ⚠️ 参数已核对（2026-12-20 实测）：code=103008 无社区功能（需登录态/社区开关，非参数问题） |
| 063 | `063_post_fqnovel_reading_ugc_novel_comment_digg_v.py` | POST api5-normal-sinfonlineb.fqnovel.com/reading/ugc/novel_comment/digg/v | ⚠️ 参数已补齐（2026-12-20 实测）：默认 comment_id 改真实书评 id，仍 code=101030 需登录态 |
| 071 | `071_post_fqnovel_novel_player_multi_video_model_v1.py` | POST api5-normal-sinfonlineb.fqnovel.com/novel/player/multi_video_model/v1/ | ⚠️ 参数已按文档补齐（2026-12-20 实测）：仍 HTTP 200 空响应（phoenix 网关拦截） |
| 073 | `073_post_fqnovel_novel_player_video_model_v1.py` | POST api3-normal-sinfonlinea.fqnovel.com/novel/player/video_model/v1/ | ⚠️ 参数已按文档补齐（2026-12-20 实测）：仍 HTTP 200 空响应（phoenix 网关拦截） |
| 078 | `078_post_reading_snssdk_reading_crypt_registerkey.py` | POST reading.snssdk.com/reading/crypt/registerkey | ⚠️ 参数已按文档补齐（2026-12-20 实测）：仍 code=500002 verify fail（content 需 AES 加密注册串，非普通参数） |
| 090 | `090_post_fqnovel_reading_distribution_bookshelf_folder_detail_v1.py` | POST api5-normal-sinfonlineb.fqnovel.com/reading/distribution/bookshelf_folder/detail/v1/ | ⚠️ 参数已核对（2026-12-20 实测）：folder_id=0 仍 code=100001 网络错误（需登录/真实 folder_id；本机 folder list 为空） |

### 文档 → 脚本 对照表（81 篇）

| 文档 md | 脚本 |
|---|---|
| `docs/endpoints/s1-upload/001-get-https-api-lf-fanqiesdk-com-api-novel-channel-homepag.md` | [001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py](001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py) |
| `docs/endpoints/s1-upload/002-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [002_get_fqnovel_reading_bookapi_directory_all_items_v.py](002_get_fqnovel_reading_bookapi_directory_all_items_v.py) |
| `docs/endpoints/s1-upload/003-https-fanqienovel-com-api-reader-directory-detail.md` | [003_get_fanqienovel_api_reader_directory_detail.py](003_get_fanqienovel_api_reader_directory_detail.py) |
| `docs/endpoints/s1-upload/004-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [004_get_fqnovel_reading_bookapi_detail_v2.py](004_get_fqnovel_reading_bookapi_detail_v2.py) |
| `docs/endpoints/s1-upload/005-post-https-api5-normal-sinfonlinea-fqnovel-com-reading-c.md` | [005_post_fqnovel_reading_crypt_registerkey.py](005_post_fqnovel_reading_crypt_registerkey.py) |
| `docs/endpoints/s1-upload/006-https-api5-normal-sinfonlinea-fqnovel-com-reading-reader.md` | [006_get_fqnovel_reading_reader_full_v.py](006_get_fqnovel_reading_reader_full_v.py) |
| `docs/endpoints/s1-upload/007-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py](007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py) |
| `docs/endpoints/s1-upload/008-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py](008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py) |
| `docs/endpoints/s1-upload/009-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [009_get_fqnovel_reading_bookapi_category_list_v2.py](009_get_fqnovel_reading_bookapi_category_list_v2.py) |
| `docs/endpoints/s1-upload/010-https-api5-normal-sinfonlinea-fqnovel-com-reading-ugc-no.md` | [010_get_fqnovel_reading_ugc_novel_comment_book_v2.py](010_get_fqnovel_reading_ugc_novel_comment_book_v2.py) |
| `docs/endpoints/s1-upload/011-https-api5-normal-sinfonlinea-fqnovel-com-reading-ugc-no.md` | [011_get_fqnovel_reading_ugc_novel_comment_item_v2.py](011_get_fqnovel_reading_ugc_novel_comment_item_v2.py) |
| `docs/endpoints/s1-upload/012-get-https-security-snssdk-com-passport-account-info-v2-a.md` | [012_get_security_snssdk_passport_account_info_v2.py](012_get_security_snssdk_passport_account_info_v2.py) |
| `docs/endpoints/s1-upload/013-get-https-security-snssdk-com-passport-open-token-info-a.md` | [013_get_security_snssdk_passport_open_token_info.py](013_get_security_snssdk_passport_open_token_info.py) |
| `docs/endpoints/s1-upload/014-post-https-security-snssdk-com-passport-open-send-code.md` | [014_post_security_snssdk_passport_open_send_code.py](014_post_security_snssdk_passport_open_send_code.py) |
| `docs/endpoints/s1-upload/015-post-https-security-snssdk-com-passport-auth-login.md` | [015_post_security_snssdk_passport_auth_login.py](015_post_security_snssdk_passport_auth_login.py) |
| `docs/endpoints/s1-upload/016-post-https-security-snssdk-com-passport-auth-one-login.md` | [016_post_security_snssdk_passport_auth_one_login.py](016_post_security_snssdk_passport_auth_one_login.py) |
| `docs/endpoints/s1-upload/017-post-https-security-snssdk-com-passport-auth-bind-login.md` | [017_post_security_snssdk_passport_auth_bind_login.py](017_post_security_snssdk_passport_auth_bind_login.py) |
| `docs/endpoints/s1-upload/018-https-open-client-douyin-com-passport-open.md` | [018_get_open_client_douyin_passport_open_action.py](018_get_open_client_douyin_passport_open_action.py) |
| `docs/endpoints/s1-upload/019-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [004_get_fqnovel_reading_bookapi_detail_v2.py](004_get_fqnovel_reading_bookapi_detail_v2.py) |
| `docs/endpoints/s1-upload/020-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [019_get_fqnovel_reading_bookapi_multi_detail_v2.py](019_get_fqnovel_reading_bookapi_multi_detail_v2.py) |
| `docs/endpoints/s1-upload/021-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [020_get_fqnovel_reading_bookapi_ranklist_sequence_v2.py](020_get_fqnovel_reading_bookapi_ranklist_sequence_v2.py) |
| `docs/endpoints/s1-upload/022-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [021_get_fqnovel_reading_bookapi_ranklist_random_v2.py](021_get_fqnovel_reading_bookapi_ranklist_random_v2.py) |
| `docs/endpoints/s1-upload/023-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [022_get_fqnovel_reading_bookapi_search_hot_search_v2.py](022_get_fqnovel_reading_bookapi_search_hot_search_v2.py) |
| `docs/endpoints/s1-upload/024-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [023_get_fqnovel_reading_bookapi_search_suggest_v2.py](023_get_fqnovel_reading_bookapi_search_suggest_v2.py) |
| `docs/endpoints/s1-upload/025-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py](024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py) |
| `docs/endpoints/s1-upload/026-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [025_get_fqnovel_reading_bookapi_read_progress_sync_v2.py](025_get_fqnovel_reading_bookapi_read_progress_sync_v2.py)<br>[026_get_fqnovel_reading_bookapi_read_progress_get_v2.py](026_get_fqnovel_reading_bookapi_read_progress_get_v2.py)<br>[027_get_fqnovel_reading_bookapi_read_progress_item_sync_v2.py](027_get_fqnovel_reading_bookapi_read_progress_item_sync_v2.py)<br>[028_get_fqnovel_reading_bookapi_read_progress_upload_v2.py](028_get_fqnovel_reading_bookapi_read_progress_upload_v2.py) |
| `docs/endpoints/s1-upload/027-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [029_get_fqnovel_reading_bookapi_read_history_update_v2.py](029_get_fqnovel_reading_bookapi_read_history_update_v2.py) |
| `docs/endpoints/s1-upload/028-https-api5-normal-sinfonlinea-fqnovel-com-reading-bookap.md` | [030_get_fqnovel_reading_bookapi_audio_detail.py](030_get_fqnovel_reading_bookapi_audio_detail.py)<br>[031_get_fqnovel_reading_bookapi_audio_playurl.py](031_get_fqnovel_reading_bookapi_audio_playurl.py)<br>[032_get_fqnovel_reading_bookapi_audio_toneinfo.py](032_get_fqnovel_reading_bookapi_audio_toneinfo.py) |
| `docs/endpoints/s1-upload/029-https-api5-normal-sinfonlinea-fqnovel-com-reading-reader.md` | [033_get_fqnovel_reading_reader_audio_playinfo.py](033_get_fqnovel_reading_reader_audio_playinfo.py) |
| `docs/endpoints/s2-pure-reader/001-get-reading-bookapi-bookmall-tab-v.md` | [034_get_fqnovel_reading_bookapi_bookmall_tab_v.py](034_get_fqnovel_reading_bookapi_bookmall_tab_v.py) |
| `docs/endpoints/s2-pure-reader/002-get-reading-bookapi-bookmall-cell-change-v.md` | [035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py](035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py) |
| `docs/endpoints/s2-pure-reader/003-get-reading-bookapi-plan-v.md` | [036_get_fqnovel_reading_bookapi_plan_v.py](036_get_fqnovel_reading_bookapi_plan_v.py) |
| `docs/endpoints/s2-pure-reader/004-get-reading-bookapi-search-tab-v.md` | [037_get_fqnovel_reading_bookapi_search_tab_v.py](037_get_fqnovel_reading_bookapi_search_tab_v.py) |
| `docs/endpoints/s2-pure-reader/005-get-api-novel-channel-homepage-search-search-v1.md` | [038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py](038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py) |
| `docs/endpoints/s2-pure-reader/006-get-reading-bookapi-search-cue-v.md` | [039_get_fqnovel_reading_bookapi_search_cue_v.py](039_get_fqnovel_reading_bookapi_search_cue_v.py) |
| `docs/endpoints/s2-pure-reader/007-get-reading-bookapi-search-rank-list-v-version.md` | [040_get_fqnovel_reading_bookapi_search_rank_list_v2.py](040_get_fqnovel_reading_bookapi_search_rank_list_v2.py) |
| `docs/endpoints/s2-pure-reader/008-get-reading-bookapi-new-category-front-v.md` | [041_get_fqnovel_reading_bookapi_new_category_front_v.py](041_get_fqnovel_reading_bookapi_new_category_front_v.py) |
| `docs/endpoints/s2-pure-reader/009-get-reading-user-basic-info-get-v.md` | [042_get_fqnovel_reading_user_basic_info_get_v.py](042_get_fqnovel_reading_user_basic_info_get_v.py) |
| `docs/endpoints/s2-pure-reader/010-get-reading-ugc-person-bookshelf-v.md` | [043_get_fqnovel_reading_ugc_person_bookshelf_v.py](043_get_fqnovel_reading_ugc_person_bookshelf_v.py) |
| `docs/endpoints/s2-pure-reader/011-get-reading-bookapi-bookmall-cell-change-v1.md` | [044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py](044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py) |
| `docs/endpoints/s2-pure-reader/012-get-reading-bookapi-audio-toneinfo.md` | [032_get_fqnovel_reading_bookapi_audio_toneinfo.py](032_get_fqnovel_reading_bookapi_audio_toneinfo.py) |
| `docs/endpoints/s2-pure-reader/013-get-reading-bookapi-detail-v.md` | [045_get_fqnovel_reading_bookapi_detail_v.py](045_get_fqnovel_reading_bookapi_detail_v.py) |
| `docs/endpoints/s2-pure-reader/014-get-https-fanqienovel-com-api-reader-directory-detail.md` | [003_get_fanqienovel_api_reader_directory_detail.py](003_get_fanqienovel_api_reader_directory_detail.py) |
| `docs/endpoints/s2-pure-reader/015-get-reading-bookapi-directory-all-items-v.md` | [002_get_fqnovel_reading_bookapi_directory_all_items_v.py](002_get_fqnovel_reading_bookapi_directory_all_items_v.py) |
| `docs/endpoints/s2-pure-reader/016-get-api-novel-book-directory-list-v1.md` | [046_get_novel_snssdk_api_novel_book_directory_list_v1.py](046_get_novel_snssdk_api_novel_book_directory_list_v1.py) |
| `docs/endpoints/s2-pure-reader/017-get-reading-ugc-postdata-detail-v.md` | [047_get_fqnovel_reading_ugc_postdata_detail_v.py](047_get_fqnovel_reading_ugc_postdata_detail_v.py) |
| `docs/endpoints/s2-pure-reader/018-get-reading-reader-book-recommend-data-plan-v.md` | [048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py](048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py) |
| `docs/endpoints/s2-pure-reader/019-get-reading-ugc-item-mix-data-get-v.md` | [049_get_fqnovel_reading_ugc_item_mix_data_get_v.py](049_get_fqnovel_reading_ugc_item_mix_data_get_v.py) |
| `docs/endpoints/s2-pure-reader/020-get-api-novel-book-directory-detail-v.md` | [050_get_novel_snssdk_api_novel_book_directory_detail_v.py](050_get_novel_snssdk_api_novel_book_directory_detail_v.py) |
| `docs/endpoints/s2-pure-reader/021-get-reading-user-share-info-v.md` | [051_get_fqnovel_reading_user_share_info_v.py](051_get_fqnovel_reading_user_share_info_v.py) |
| `docs/endpoints/s2-pure-reader/022-get-reading-bookapi-excerpt-list-v.md` | [052_get_fqnovel_reading_bookapi_excerpt_list_v.py](052_get_fqnovel_reading_bookapi_excerpt_list_v.py) |
| `docs/endpoints/s2-pure-reader/023-get-reading-user-share-short-url.md` | [053_get_fqnovel_reading_user_share_short_url.py](053_get_fqnovel_reading_user_share_short_url.py) |
| `docs/endpoints/s2-pure-reader/024-get-reading-reader-full-v.md` | [054_get_reading_snssdk_reading_reader_full_v.py](054_get_reading_snssdk_reading_reader_full_v.py) |
| `docs/endpoints/s2-pure-reader/025-get-reading-reader-batch-full-v.md` | [055_get_fqnovel_reading_reader_batch_full_v.py](055_get_fqnovel_reading_reader_batch_full_v.py) |
| `docs/endpoints/s2-pure-reader/026-get-api-novel-book-reader-content-v1.md` | [056_get_novel_snssdk_api_novel_book_reader_content_v1.py](056_get_novel_snssdk_api_novel_book_reader_content_v1.py) |
| `docs/endpoints/s2-pure-reader/027-post-novelfm-playerapi-full-mget-v1.md` | [057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py](057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py) |
| `docs/endpoints/s2-pure-reader/028-post-novel-commentapi-comment-list-group-id-v1.md` | [058_post_fqnovel_novel_commentapi_comment_list_group_id_v1.py](058_post_fqnovel_novel_commentapi_comment_list_group_id_v1.py) |
| `docs/endpoints/s2-pure-reader/029-post-novel-commentapi-comment-add-v1.md` | [059_post_fqnovel_novel_commentapi_comment_add_v1.py](059_post_fqnovel_novel_commentapi_comment_add_v1.py) |
| `docs/endpoints/s2-pure-reader/030-post-novel-commentapi-reply-add-v1.md` | [060_post_fqnovel_novel_commentapi_reply_add_v1.py](060_post_fqnovel_novel_commentapi_reply_add_v1.py) |
| `docs/endpoints/s2-pure-reader/031-post-novel-commentapi-idea-list-item-id-v1.md` | [061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py](061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py) |
| `docs/endpoints/s2-pure-reader/032-post-novel-commentapi-reply-list-comment-id-v1.md` | [062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py](062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py) |
| `docs/endpoints/s2-pure-reader/033-post-reading-ugc-novel-comment-digg-v.md` | [063_post_fqnovel_reading_ugc_novel_comment_digg_v.py](063_post_fqnovel_reading_ugc_novel_comment_digg_v.py) |
| `docs/endpoints/s2-pure-reader/034-get-reading-ugc-novel-comment-book-v.md` | [064_get_fqnovel_reading_ugc_novel_comment_book_v.py](064_get_fqnovel_reading_ugc_novel_comment_book_v.py) |
| `docs/endpoints/s2-pure-reader/035-get-reading-reader-item-summary-mget-v.md` | [065_get_fqnovel_reading_reader_item_summary_mget_v.py](065_get_fqnovel_reading_reader_item_summary_mget_v.py) |
| `docs/endpoints/s2-pure-reader/036-get-reading-ugc-novel-comment-topic-v1-reading-ugc-topic.md` | [066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py](066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py)<br>[067_get_fqnovel_reading_ugc_topic_content_v1.py](067_get_fqnovel_reading_ugc_topic_content_v1.py) |
| `docs/endpoints/s2-pure-reader/037-get-reading-bookapi-audio-detail.md` | [030_get_fqnovel_reading_bookapi_audio_detail.py](030_get_fqnovel_reading_bookapi_audio_detail.py) |
| `docs/endpoints/s2-pure-reader/038-get-reading-reader-audio-playinfo.md` | [033_get_fqnovel_reading_reader_audio_playinfo.py](033_get_fqnovel_reading_reader_audio_playinfo.py) |
| `docs/endpoints/s2-pure-reader/039-post-novelfm-playerapi-video-model-mget-v1.md` | [068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py](068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py) |
| `docs/endpoints/s2-pure-reader/040-get-api-novel-audio-speech-text-v1.md` | [069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py](069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py) |
| `docs/endpoints/s2-pure-reader/041-get-reading-reader-audio-timepoint.md` | [070_get_fqnovel_reading_reader_audio_timepoint.py](070_get_fqnovel_reading_reader_audio_timepoint.py) |
| `docs/endpoints/s2-pure-reader/042-post-novel-player-multi-video-model-v1.md` | [071_post_fqnovel_novel_player_multi_video_model_v1.py](071_post_fqnovel_novel_player_multi_video_model_v1.py) |
| `docs/endpoints/s2-pure-reader/043-post-novel-player-video-detail-v1.md` | [072_post_fqnovel_novel_player_video_detail_v1.py](072_post_fqnovel_novel_player_video_detail_v1.py) |
| `docs/endpoints/s2-pure-reader/044-post-novel-player-video-model-v1.md` | [073_post_fqnovel_novel_player_video_model_v1.py](073_post_fqnovel_novel_player_video_model_v1.py) |
| `docs/endpoints/s2-pure-reader/045-get-reading-reader-video-timepoint.md` | [074_get_fqnovel_reading_reader_video_timepoint.py](074_get_fqnovel_reading_reader_video_timepoint.py) |
| `docs/endpoints/s2-pure-reader/046-get-reading-reader-full-v-reading-reader-batch-full-v.md` | [054_get_reading_snssdk_reading_reader_full_v.py](054_get_reading_snssdk_reading_reader_full_v.py)<br>[055_get_fqnovel_reading_reader_batch_full_v.py](055_get_fqnovel_reading_reader_batch_full_v.py) |
| `docs/endpoints/s2-pure-reader/047-post-https-log-snssdk-com-service-2-device-register.md` | [075_post_log_snssdk_service_2_device_register.py](075_post_log_snssdk_service_2_device_register.py) |
| `docs/endpoints/s2-pure-reader/048-get-https-ichannel-snssdk-com-service-2-app-alert-check.md` | [076_get_ichannel_snssdk_service_2_app_alert_check.py](076_get_ichannel_snssdk_service_2_app_alert_check.py) |
| `docs/endpoints/s2-pure-reader/049-post-https-api5-normal-sinfonlinea-fqnovel-com-reading-u.md` | [077_post_fqnovel_reading_user_privilege_add_v.py](077_post_fqnovel_reading_user_privilege_add_v.py) |
| `docs/endpoints/s2-pure-reader/050-post-https-reading-snssdk-com-reading-crypt-registerkey.md` | [078_post_reading_snssdk_reading_crypt_registerkey.py](078_post_reading_snssdk_reading_crypt_registerkey.py) |
| `docs/endpoints/s2-pure-reader/056-get-reading-bookapi-read-history-list-v1.md` | [084_get_fqnovel_reading_bookapi_read_history_list_v1.py](084_get_fqnovel_reading_bookapi_read_history_list_v1.py) |
| `docs/endpoints/s2-pure-reader/057-get-post-reading-bookapi-read-history-list-v1-9.md` | [084_get_fqnovel_reading_bookapi_read_history_list_v1.py](084_get_fqnovel_reading_bookapi_read_history_list_v1.py)<br>[085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py](085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py)<br>[086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py](086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py)<br>[087_get_fqnovel_reading_bookapi_read_progress_list_v1.py](087_get_fqnovel_reading_bookapi_read_progress_list_v1.py)<br>[088_post_fqnovel_reading_bookapi_read_progress_get_v1.py](088_post_fqnovel_reading_bookapi_read_progress_get_v1.py)<br>[089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py](089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py)<br>[090_post_fqnovel_reading_distribution_bookshelf_folder_detail_v1.py](090_post_fqnovel_reading_distribution_bookshelf_folder_detail_v1.py)<br>[091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py](091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py)<br>[092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py](092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py) |
