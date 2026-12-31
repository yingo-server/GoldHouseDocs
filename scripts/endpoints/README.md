# scripts/endpoints/ —— 番茄官方端点逐脚本（106 个：85 实测可运行 + 21 源码确认未实测）

> 共 **106 个**端点脚本：**85 个**实测可运行（2026-12-21 复跑核验）；**21 个**为 2026-12-30 新增数据源（fanqie-go 等）源码确认、状态 🟡 未实测。
> 口径：**连续两次调用都返回非空业务数据**才算实测通过；返回空列表/元信息/仅消息的单独标注；未通过（404 占位 / 服务端异常 / 已废弃通道）的脚本不收录。
> 完整文档（域名、参数、返回、签名算法）：[docs/API.md](../../docs/API.md)。

## 目录

```
scripts/endpoints/
├── README.md   # 本文件：判定规则 + 106 行总表
├── 00_run_all.py  # 依次运行全部脚本，末尾汇总「通过 N / 失败 M」
├── NNN_*.py    # 每个 (method, host, path) 一个脚本，编号沿用旧编号（有跳号）
```

依赖：`scripts/fqsign.py` / `scripts/fqalgos.py` / `scripts/fqclient.py`（签名型端点，`sys.path` 自动上溯到 `scripts/`）、
系统 `curl`（签名型端点传输）、Python 3 标准库（免签名端点 `urllib`）。

## 运行

```bash
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py
python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011
python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011
python3 scripts/endpoints/00_run_all.py             # 全部跑一遍
python3 scripts/endpoints/00_run_all.py --only 010,057
```

每个脚本：`main(argv)`；路径占位符（`{book_id}` / `{item_id}` / `{id}` …）为位置参数；
`--set K=V` 追加/覆盖 query（可重复）；`--body '<json>'` 覆盖默认请求体；返回码 0 = `code=0`，1 = 失败。

环境变量（可选）：`OB_DEVICE_ID` / `OB_INSTALL_ID` / `OB_UID`（`fqsign` 内置默认已可用）、`OB_COOKIE`。

## 两种模板

| 类型 | 走什么 |
|---|---|
| 签名型（fq） | `fqclient.request(url, params=fqclient.base724(**extra), body=..., method=...)`：`x-argus/x-ladon/x-khronos/x-ss-req-ticket`（+有 body 时的 `x-ss-stub`），curl 传输 |
| 免签名（none） | `urllib.request` 直连 + 浏览器 UA；`fanqienovel.com` 需 `Referer: https://fanqienovel.com/` |

## 总表（106 条；✅ = 2026-12-21 复跑核验，🟡 = 源码确认未实测）

| # | 脚本 | 方法 | Host | Path | 签名 | 实测 |
|---|---|---|---|---|---|---|
| 001 | [001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py](001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py) | GET | api-lf.fanqiesdk.com | `/api/novel/channel/homepage/search/search/v1/` | 免签 | ✅ 实测通过 code=0（2026-12-20 实跑；修正路径为 /search/search/v1/） |
| 002 | [002_get_fqnovel_reading_bookapi_directory_all_items_v.py](002_get_fqnovel_reading_bookapi_directory_all_items_v.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/directory/all_items/v` | 签名 | ✅ 实测通过 code=0，660209B（2026-12-20 实跑） |
| 003 | [003_get_fanqienovel_api_reader_directory_detail.py](003_get_fanqienovel_api_reader_directory_detail.py) | GET | fanqienovel.com | `/api/reader/directory/detail` | 免签 | ✅ 实测通过 code=0（2026-12-20 实跑） |
| 004 | [004_get_fqnovel_reading_bookapi_detail_v2.py](004_get_fqnovel_reading_bookapi_detail_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/detail/v2/` | 签名 | ✅ 实测通过 code=0，45436B（2026-12-20 实跑） |
| 007 | [007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py](007_get_fqnovel_reading_bookapi_bookmall_homepage_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/bookmall/homepage/v2/` | 签名 | ✅ 实测通过 code=0，387741B（2026-12-20 实跑；改签名并补齐参数） |
| 008 | [008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py](008_get_fqnovel_reading_bookapi_bookmall_tab_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/bookmall/tab/v2/` | 签名 | ✅ 实测通过 code=0，670970B（2026-12-20 实跑；改签名） |
| 009 | [009_get_fqnovel_reading_bookapi_category_list_v2.py](009_get_fqnovel_reading_bookapi_category_list_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/category/list/v2/` | 签名 | ✅ 实测通过 code=0，443B（2026-12-20 实跑；改签名） |
| 010 | [010_get_fqnovel_reading_ugc_novel_comment_book_v2.py](010_get_fqnovel_reading_ugc_novel_comment_book_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/ugc/novel_comment/book/v2/` | 签名 | ✅ 实测通过 code=0，224857B（2026-12-20 实跑；改签名并补 book_id/offset/count） |
| 011 | [011_get_fqnovel_reading_ugc_novel_comment_item_v2.py](011_get_fqnovel_reading_ugc_novel_comment_item_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/ugc/novel_comment/item/v2/` | 签名 | ✅ 实测通过 code=0，112733B（2026-12-20 实跑；改签名并补 item_id/book_id/offset/count） |
| 022 | [022_get_fqnovel_reading_bookapi_search_hot_search_v2.py](022_get_fqnovel_reading_bookapi_search_hot_search_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/search/hot-search/v2/` | 签名 | ✅ 实测通过 code=0，986B（2026-12-20 实跑） |
| 023 | [023_get_fqnovel_reading_bookapi_search_suggest_v2.py](023_get_fqnovel_reading_bookapi_search_suggest_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/search/suggest/v2/` | 签名 | ✅ 实测通过 code=0，8679B（2026-12-20 实跑） |
| 024 | [024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py](024_get_fqnovel_reading_bookapi_bookshelf_list_v2.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/bookshelf/list/v2/` | 签名 | ✅ 实测通过 code=0，122B（2026-12-20 实跑） |
| 030 | [030_get_fqnovel_reading_bookapi_audio_detail.py](030_get_fqnovel_reading_bookapi_audio_detail.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/audio/detail/` | 签名 | ✅ 实测通过 code=0，22732B（2026-12-20 实跑） |
| 032 | [032_get_fqnovel_reading_bookapi_audio_toneinfo.py](032_get_fqnovel_reading_bookapi_audio_toneinfo.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/bookapi/audio/toneinfo/` | 签名 | ✅ 实测通过 code=0，12809B（2026-12-20 实跑） |
| 033 | [033_get_fqnovel_reading_reader_audio_playinfo.py](033_get_fqnovel_reading_reader_audio_playinfo.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/reader/audio/playinfo/` | 签名 | ✅ 实测通过 code=0，3673B（2026-12-20 实跑；tone_id=4 修正） |
| 034 | [034_get_fqnovel_reading_bookapi_bookmall_tab_v.py](034_get_fqnovel_reading_bookapi_bookmall_tab_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookmall/tab/v` | 签名 | ✅ 实测通过 code=0，691989B（2026-12-20 实跑；补齐 UI 参数） |
| 035 | [035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py](035_get_fqnovel_reading_bookapi_bookmall_cell_change_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookmall/cell/change/v` | 签名 | ✅ 实测通过 code=0，478730B（2026-12-20 实跑；补齐参数） |
| 037 | [037_get_fqnovel_reading_bookapi_search_tab_v.py](037_get_fqnovel_reading_bookapi_search_tab_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/search/tab/v` | 签名 | ✅ 实测通过 code=0，778471B（2026-12-20 实跑；补齐参数） |
| 038 | [038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py](038_get_api_fanqiesdk_api_novel_channel_homepage_search_search_v1.py) | GET | api.fanqiesdk.com | `/api/novel/channel/homepage/search/search/v1/` | 签名 | ✅ 实测通过 code=0，13985B（2026-12-20 实跑） |
| 039 | [039_get_fqnovel_reading_bookapi_search_cue_v.py](039_get_fqnovel_reading_bookapi_search_cue_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/search/cue/v` | 签名 | ✅ 实测通过 code=0，1266B（2026-12-20 实跑；补齐参数） |
| 040 | [040_get_fqnovel_reading_bookapi_search_rank_list_v2.py](040_get_fqnovel_reading_bookapi_search_rank_list_v2.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/bookapi/search/rank_list/v2/` | 签名 | ✅ 实测通过 code=0，21759B（2026-12-20 实跑） |
| 041 | [041_get_fqnovel_reading_bookapi_new_category_front_v.py](041_get_fqnovel_reading_bookapi_new_category_front_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/new_category/front/v` | 签名 | ✅ 实测通过 code=0，93370B（2026-12-20 实跑；补齐参数） |
| 042 | [042_get_fqnovel_reading_user_basic_info_get_v.py](042_get_fqnovel_reading_user_basic_info_get_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/user/basic_info/get/v` | 签名 | ✅ 实测通过 code=0，2358B（2026-12-20 实跑） |
| 043 | [043_get_fqnovel_reading_ugc_person_bookshelf_v.py](043_get_fqnovel_reading_ugc_person_bookshelf_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/person/bookshelf/v` | 签名 | ✅ 实测通过 code=0，22204B（2026-12-20 实跑） |
| 044 | [044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py](044_get_fqnovel_reading_bookapi_bookmall_cell_change_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookmall/cell/change/v1/` | 签名 | ✅ 实测通过 code=0，4771647B（2026-12-20 实跑；补齐参数） |
| 045 | [045_get_fqnovel_reading_bookapi_detail_v.py](045_get_fqnovel_reading_bookapi_detail_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/detail/v` | 签名 | ✅ 实测通过 code=0，45444B（2026-12-20 实跑） |
| 046 | [046_get_novel_snssdk_api_novel_book_directory_list_v1.py](046_get_novel_snssdk_api_novel_book_directory_list_v1.py) | GET | novel.snssdk.com | `/api/novel/book/directory/list/v1/` | 签名 | ✅ 实测通过 code=0，51249B（2026-12-19 实跑） |
| 048 | [048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py](048_get_fqnovel_reading_reader_book_recommend_data_plan_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/book/recommend_data_plan/v` | 签名 | ✅ 实测通过 code=0，40B（2026-12-19 实跑） |
| 049 | [049_get_fqnovel_reading_ugc_item_mix_data_get_v.py](049_get_fqnovel_reading_ugc_item_mix_data_get_v.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/item/mix_data/get/v` | 签名 | ✅ 实测通过 code=0（2026-12-20 修参数：POST + body book_id + resolution=1280*2772） |
| 050 | [050_get_novel_snssdk_api_novel_book_directory_detail_v.py](050_get_novel_snssdk_api_novel_book_directory_detail_v.py) | GET | novel.snssdk.com | `/api/novel/book/directory/detail/v/` | 免签 | ✅ 实测通过 code=0，返回书籍详情（2026-12-21 按纯净阅读 book.rs:389 item_info 配方修正：aid=1319 + iPhone UA + Referer + Accept-Language） |
| 051 | [051_get_fqnovel_reading_user_share_info_v.py](051_get_fqnovel_reading_user_share_info_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/user/share/info/v` | 签名 | ✅ 实测通过 code=0，3606B（2026-12-19 实跑） |
| 052 | [052_get_fqnovel_reading_bookapi_excerpt_list_v.py](052_get_fqnovel_reading_bookapi_excerpt_list_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/excerpt/list/v` | 签名 | ✅ 实测通过 code=0，117B（2026-12-19 实跑） |
| 053 | [053_get_fqnovel_reading_user_share_short_url.py](053_get_fqnovel_reading_user_share_short_url.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/user/share/short_url/` | 签名 | ✅ 实测通过 code=0（2026-12-20 修参数：target 改为有效分享页 URL + share_info_device_params） |
| 057 | [057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py](057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py) | POST | novelfm-hl.snssdk.com | `/novelfm/playerapi/full/mget/v1/` | 签名 | ✅ 实测通过（2026-12-19）；⚠️ 2026-12-31 复跑：上游 2026-12 改版后 HTTP 200 空包（旧 CM mget 已被 appsign + reader/full/v 取代，见 ALGORITHMS §D） |
| 061 | [061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py](061_post_fqnovel_novel_commentapi_idea_list_item_id_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/commentapi/idea/list/{item_id}/v1/` | 签名 | ✅ 实测通过 code=0，12749B（2026-12-19 实跑） |
| 062 | [062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py](062_post_fqnovel_novel_commentapi_reply_list_comment_id_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/commentapi/reply/list/{comment_id}/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-20 修参数：comment_id 改真实 id + body.comment_source=5） |
| 064 | [064_get_fqnovel_reading_ugc_novel_comment_book_v.py](064_get_fqnovel_reading_ugc_novel_comment_book_v.py) | GET | api3-normal-sinfonlineb.fqnovel.com | `/reading/ugc/novel_comment/book/v/` | 签名 | ✅ 实测通过 code=0，224971B（2026-12-19 实跑） |
| 065 | [065_get_fqnovel_reading_reader_item_summary_mget_v.py](065_get_fqnovel_reading_reader_item_summary_mget_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/item_summary/mget/v` | 签名 | ✅ 实测通过 code=0，1047B（2026-12-19 实跑） |
| 066 | [066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py](066_get_fqnovel_reading_ugc_novel_comment_topic_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/novel_comment/topic/v1/` | 签名 | ✅ 实测通过 code=0，7588B（2026-12-19 实跑） |
| 067 | [067_get_fqnovel_reading_ugc_topic_content_v1.py](067_get_fqnovel_reading_ugc_topic_content_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/topic/content/v1/` | 签名 | ✅ 实测通过 code=0，34391B（2026-12-19 实跑） |
| 068 | [068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py](068_post_api5_sinfonlineb_novelfm_novelfm_playerapi_video_model_mget_v1.py) | POST | api5-sinfonlineb.novelfm.com | `/novelfm/playerapi/video_model/mget/v1` | 签名 | ✅ 实测通过 code=0，3654B（2026-12-19 实跑） |
| 069 | [069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py](069_get_api_sinfonlinea_fanqiesdk_api_novel_audio_speech_text_v1.py) | GET | api-sinfonlinea.fanqiesdk.com | `/api/novel/audio/speech/text/v1/` | 签名 | ✅ 实测通过 code=0，15579B（2026-12-20 修参数：补 gold_browser 全量常量 + TTS item_id） |
| 070 | [070_get_fqnovel_reading_reader_audio_timepoint.py](070_get_fqnovel_reading_reader_audio_timepoint.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/audio/timepoint/` | 签名 | ✅ 实测通过 code=0，9056B（2026-12-19 实跑） |
| 072 | [072_post_fqnovel_novel_player_video_detail_v1.py](072_post_fqnovel_novel_player_video_detail_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/novel/player/video_detail/v1/` | 签名 | ✅ 实测通过 code=0，768238B（2026-12-19 实跑） |
| 074 | [074_get_fqnovel_reading_reader_video_timepoint.py](074_get_fqnovel_reading_reader_video_timepoint.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/reader/video/timepoint/` | 签名 | ✅ 实测通过 code=0，2253B（2026-12-19 实跑） |
| 075 | [075_post_log_snssdk_service_2_device_register.py](075_post_log_snssdk_service_2_device_register.py) | POST | log.snssdk.com | `/service/2/device_register/` | 签名 | ✅ 实测通过：返回 device_id / install_id（设备注册链，2026-12-21 按纯净阅读 register.rs 重写 tt_encrypt + gzip body） |
| 076 | [076_get_ichannel_snssdk_service_2_app_alert_check.py](076_get_ichannel_snssdk_service_2_app_alert_check.py) | GET | ichannel.snssdk.com | `/service/2/app_alert_check/` | 签名 | ✅ 实测通过 HTTP 200，21B（2026-12-19 实跑） |
| 077 | [077_post_fqnovel_reading_user_privilege_add_v.py](077_post_fqnovel_reading_user_privilege_add_v.py) | POST | api5-normal-sinfonlinea.fqnovel.com | `/reading/user/privilege/add/v/` | 签名 | ✅ 实测通过 code=0（2026-12-20 修参数：补全 query 常量 + unique_key 毫秒时间戳；改走 fqclient 签名） |
| 084 | [084_get_fqnovel_reading_bookapi_read_history_list_v1.py](084_get_fqnovel_reading_bookapi_read_history_list_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/read_history/list/v1/` | 签名 | ✅ 实测通过 code=0，119B（2026-12-19 实跑） |
| 085 | [085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py](085_get_fqnovel_reading_bookapi_bookshelf_list_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/list/v1/` | 签名 | ✅ 实测通过 code=0，122B（2026-12-19 实跑） |
| 086 | [086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py](086_get_fqnovel_reading_bookapi_bookshelf_info_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/info/v1/` | 签名 | ✅ 实测通过 code=0，99B（2026-12-19 实跑） |
| 087 | [087_get_fqnovel_reading_bookapi_read_progress_list_v1.py](087_get_fqnovel_reading_bookapi_read_progress_list_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/read_progress/list/v1/` | 签名 | ✅ 实测通过 code=0，77B（2026-12-19 实跑） |
| 088 | [088_post_fqnovel_reading_bookapi_read_progress_get_v1.py](088_post_fqnovel_reading_bookapi_read_progress_get_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/read_progress/get/v1/` | 签名 | ✅ 实测通过 code=0，77B（2026-12-19 实跑） |
| 089 | [089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py](089_post_fqnovel_reading_distribution_bookshelf_folder_list_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/distribution/bookshelf_folder/list/v1/` | 签名 | ✅ 实测通过 code=0，217B（2026-12-19 实跑） |
| 091 | [091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py](091_get_fqnovel_reading_bookapi_bookshelf_topping_get_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/topping/get/v1/` | 签名 | ✅ 实测通过 code=0，56B（2026-12-19 实跑） |
| 092 | [092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py](092_get_fqnovel_reading_bookapi_bookshelf_tab_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/tab/v1/` | 签名 | ✅ 实测通过 code=0，319B（2026-12-19 实跑） |
| 094 | [094_reading_ugc_postdata_detail_v.py](094_reading_ugc_postdata_detail_v.py) | GET | api3-normal-sinfonlinea.fqnovel.com | `/reading/ugc/postdata/detail/v` | 签名 | ✅ 实测通过 code=0，58608B（帖子详情，post_id 用首页信息流里的真实帖子） |
| 095 | [095_reading_bookapi_search_suggest_v.py](095_reading_bookapi_search_suggest_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/search/suggest/v` | 签名 | ✅ 实测通过 code=0，8602B（搜索联想词） |
| 096 | [096_reading_ugc_feed_cell_data_v.py](096_reading_ugc_feed_cell_data_v.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/ugc/feed/cell_data/v` | 免签 | ✅ 实测通过 code=0，66761B（UGC 短剧/社区信息流） |
| 097 | [097_reading_ugc_idea_comment_list_v.py](097_reading_ugc_idea_comment_list_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/idea/comment_list/v/` | 免签 | ✅ 实测通过 code=0，328959B（纯净阅读 2.4.2 新增段评正文端点） |
| 098 | [098_reading_bookapi_search_rank_list_v2.py](098_reading_bookapi_search_rank_list_v2.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/search/rank_list/v2/` | 签名 | ✅ 实测通过 code=0，21024B（热搜/榜单） |
| 099 | [099_reading_bookapi_detail_v1.py](099_reading_bookapi_detail_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/bookapi/detail/v1/` | 签名 | ✅ 实测通过（linzj 数据源：api5-normal-sinfonlinec 的详情 v1） |
| 100 | [100_reading_bookapi_directory_all_items_v1.py](100_reading_bookapi_directory_all_items_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/bookapi/directory/all_items/v1/` | 签名 | ✅ 实测通过（linzj 数据源：api5-normal-sinfonlinec 的目录 v1） |
| 101 | [101_get_fanqienovel_passport_web_get_qrcode.py](101_get_fanqienovel_passport_web_get_qrcode.py) | GET | fanqienovel.com | `/passport/web/get_qrcode/` | 免签 | ✅ 实测通过：返回 data.token + qrcode(base64 PNG) + expire_time（2026-12-21） |
| 102 | [102_get_fanqienovel_passport_web_check_qrconnect.py](102_get_fanqienovel_passport_web_check_qrconnect.py) | GET | fanqienovel.com | `/passport/web/check_qrconnect/` | 免签 | ✅ 实测通过（2026-12-21）；需先跑 101 取 token（无 token 时返回 missing token） |
| 103 | [103_get_fanqienovel_api_user_info_v2.py](103_get_fanqienovel_api_user_info_v2.py) | GET | fanqienovel.com | `/api/user/info/v2` | 免签 | ✅ 实测通过（未登录返回 code=-1 "请先登录"，带登录 Cookie 返回 data.id/name/avatar） |
| 104 | [104_get_novel_snssdk_api_novel_book_reader_content_v1.py](104_get_novel_snssdk_api_novel_book_reader_content_v1.py) | GET | novel.snssdk.com | `/api/novel/book/reader/content/v1` | 签名 | ✅ 实测通过：返回章节正文 HTML（DH 解密后明文，约 8KB） |
| 105 | [105_post_reading_snssdk_reading_crypt_registerkey.py](105_post_reading_snssdk_reading_crypt_registerkey.py) | POST | reading.snssdk.com | `/reading/crypt/registerkey` | 签名 | ✅ 实测通过：返回 data.key，解密得 secret_key（32 hex）——设备注册链第 2 步 |
| 106 | [106_get_reading_reader_full_v.py](106_get_reading_reader_full_v.py) | GET | api5-normal-sinfonlinea.fqnovel.com | `/reading/reader/full/v` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 新签名通道：appsign + 新画像设备 + AES secret_key） |
| 107 | [107_get_reading_bookapi_search_page_v.py](107_get_reading_bookapi_search_page_v.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/search/page/v/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；搜索 page 版，默认 query=诡舍） |
| 108 | [108_get_reading_bookapi_bookmall_tab_v1.py](108_get_reading_bookapi_bookmall_tab_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookmall/tab/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；书城 tab v1） |
| 109 | [109_get_reading_bookapi_ranklist_random_v1.py](109_get_reading_bookapi_ranklist_random_v1.py) | GET | reading.snssdk.com | `/reading/bookapi/ranklist/random/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2：appsign + 新画像设备；rank_name=popular&limit=15） |
| 110 | [110_get_reading_bookapi_bookshelf_video_list_v1.py](110_get_reading_bookapi_bookshelf_video_list_v1.py) | GET | api5-normal-lq.fqnovel.com | `/reading/bookapi/bookshelf/video/list/v1/` | 签名 | 🟡 fqv2 code=0 但匿名返回空数组（video_shelf_info=[]，需登录 Cookie） |
| 111 | [111_get_reading_bookapi_bookshelf_video_info_v1.py](111_get_reading_bookapi_bookshelf_video_info_v1.py) | GET | api5-normal-lq.fqnovel.com | `/reading/bookapi/bookshelf/video/info/v1/` | 签名 | 🟡 fqv2 匿名 data=null（需登录 Cookie） |
| 112 | [112_post_reading_bookapi_bookshelf_video_update_v1.py](112_post_reading_bookapi_bookshelf_video_update_v1.py) | POST | api5-normal-lq.fqnovel.com | `/reading/bookapi/bookshelf/video/update/v1/` | 签名 | 🟡 写操作，需登录 Cookie（未测） |
| 113 | [113_post_reading_bookapi_bookshelf_add_v.py](113_post_reading_bookapi_bookshelf_add_v.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/add/v` | 签名 | 🟡 fqv2 返回 100103 参数错误（书架写操作需登录 Cookie + 完整 body） |
| 114 | [114_post_reading_bookapi_bookshelf_delete_v.py](114_post_reading_bookapi_bookshelf_delete_v.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/bookshelf/delete/v` | 签名 | 🟡 写操作，需登录 Cookie（未测） |
| 115 | [115_post_reading_bookapi_read_progress_upload_v1.py](115_post_reading_bookapi_read_progress_upload_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/bookapi/read_progress/upload/v1/` | 签名 | 🟡 写操作，需登录 Cookie（未测） |
| 116 | [116_get_reading_ugc_forum_square_v1.py](116_get_reading_ugc_forum_square_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/forum/square/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名） |
| 117 | [117_post_reading_ugc_forum_square_cell_v1.py](117_post_reading_ugc_forum_square_cell_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/forum/square_cell/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：tab_type=1 cell_id=1 推荐） |
| 118 | [118_get_reading_ugc_forum_detail_v1.py](118_get_reading_ugc_forum_detail_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/forum/detail/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；forum_id=7129756344885728031 番茄圈子） |
| 119 | [119_post_reading_ugc_forum_get_mixed_v1.py](119_post_reading_ugc_forum_get_mixed_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/forum/get_mixed/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：forum_id=7129756344885728031） |
| 120 | [120_get_reading_ugc_im_conversation_info_get_v1.py](120_get_reading_ugc_im_conversation_info_get_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/im/conversation_info/get/v1/` | 签名 | 🟡 fqv2 返回 101003（IM 接口需登录 Cookie） |
| 121 | [121_get_reading_ugc_im_user_info_get_v.py](121_get_reading_ugc_im_user_info_get_v.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/im/user_info/get/v` | 签名 | 🟡 fqv2 返回 101003（IM 接口需登录 Cookie） |
| 122 | [122_post_passport_token_beat_v2.py](122_post_passport_token_beat_v2.py) | POST | api5-normal-lf.fqnovel.com | `/passport/token/beat/v2/` | 签名 | 🟡 fqv2 返回 401 session_expired（需登录 Cookie） |
| 123 | [123_get_reading_msgapi_getnewmsggroupcount_v.py](123_get_reading_msgapi_getnewmsggroupcount_v.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/msgapi/getnewmsggroupcount/v` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；未登录时计数全 0） |
| 124 | [124_get_reading_msgapi_msg_group_list_v1.py](124_get_reading_msgapi_msg_group_list_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/msgapi/msg_group_list/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；返回 @我的/评论/赞 等分组） |
| 125 | [125_get_reading_msgapi_get_ugc_message_v1.py](125_get_reading_msgapi_get_ugc_message_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/msgapi/get_ugc_message/v1/` | 签名 | 🟡 fqv2 返回 100105 用户未登录（需登录 Cookie） |
| 126 | [126_get_reading_msgapi_getnotification_v2.py](126_get_reading_msgapi_getnotification_v2.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/msgapi/getnotification/v2/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；返回通知列表） |
| 127 | [127_post_reading_ugc_action_set_v1.py](127_post_reading_ugc_action_set_v1.py) | POST | api5-normal-sinfonlineb.fqnovel.com | `/reading/ugc/action/set/v1/` | 签名 | 🟡 fqv2 返回 101003（写操作需登录 Cookie + 正确 body） |
| 128 | [128_get_reading_ugc_rank_book_get_v1.py](128_get_reading_ugc_rank_book_get_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/rank_book/get/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；group_id=话题 id，返回书友热读榜） |
| 129 | [129_post_reading_ugc_search_v1.py](129_post_reading_ugc_search_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/search/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：query=诡舍） |
| 130 | [130_get_reading_ugc_topic_desc_v1.py](130_get_reading_ugc_topic_desc_v1.py) | GET | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/topic/desc/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名；topic_id=7084999397016076836） |
| 131 | [131_post_reading_ugc_novel_comment_digg_v.py](131_post_reading_ugc_novel_comment_digg_v.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/reading/ugc/novel_comment/digg/v` | 签名 | 🟡 fqv2 返回 101030 请登录后重新发表（需登录 Cookie） |
| 132 | [132_get_reading_distribution_book_pack_fields_inner_feed_detail_v1.py](132_get_reading_distribution_book_pack_fields_inner_feed_detail_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/reading/distribution/book_pack_fields/inner_feed_detail/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：req_ids 必须是数字数组，series_id=7662740074785672216） |
| 133 | [133_get_novel_articleapi_post_data_multi_get_v1.py](133_get_novel_articleapi_post_data_multi_get_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/novel/articleapi/post_data/multi_get/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：group_ids + group_type=3） |
| 134 | [134_get_novel_player_video_model_v1.py](134_get_novel_player_video_model_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/novel/player/video_model/v1/` | 签名 | 🟡 旧签名通道 HTTP 200 空 body（需有效 video_id；appsign 同样空） |
| 135 | [135_get_novel_player_multi_video_model_player_v1.py](135_get_novel_player_multi_video_model_player_v1.py) | GET | api5-normal-sinfonlineb.fqnovel.com | `/novel/player/multi_video_model/player/v1` | 签名 | 🟡 HTTP 200 空 body（需有效 video_id；v5 路径见 fanqie-go video_v5.go） |
| 136 | [136_get_ugc_comment_emoticon_v.py](136_get_ugc_comment_emoticon_v.py) | GET | reading.snssdk.com | `/reading/ugc/comment/emoticon/v` | 签名 | 🟡 fqv2 code=0 但 info_list 为空（匿名无表情数据） |
| 137 | [137_post_novel_commentapi_comment_add_v1.py](137_post_novel_commentapi_comment_add_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/novel/commentapi/comment/add/v1/` | 签名 | 🟡 写操作，需登录 Cookie（未测） |
| 138 | [138_post_novel_commentapi_comment_del_v1.py](138_post_novel_commentapi_comment_del_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/novel/commentapi/comment/del/v1/` | 签名 | 🟡 写操作，需登录 Cookie（未测） |
| 139 | [139_post_novel_commentapi_reply_add_v1.py](139_post_novel_commentapi_reply_add_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/novel/commentapi/reply/add/v1/` | 签名 | 🟡 写操作，需登录 Cookie（未测） |
| 140 | [140_post_novel_commentapi_comment_list_item_id_v1.py](140_post_novel_commentapi_comment_list_item_id_v1.py) | POST | api5-normal-sinfonlinec.fqnovel.com | `/novel/commentapi/comment/list/{item_id}/v1/` | 签名 | ✅ 实测通过 code=0（2026-12-31 两次实跑；fqv2 签名 + JSON body：段评 comment_source=2/group_type=15） |
| 141 | [141_get_api_bookshelf_multidetail.py](141_get_api_bookshelf_multidetail.py) | GET | fanqienovel.com | `/api/bookshelf/multidetail` | 签名 | 🟡 网页通道返回非 JSON（需 Web UA + 登录 Cookie） |
| 142 | [142_post_api_reader_book_progress.py](142_post_api_reader_book_progress.py) | POST | fanqienovel.com | `/api/reader/book/progress` | 签名 | 🟡 网页通道返回非 JSON（需 Web UA + 登录 Cookie） |
| 143 | [143_post_api_reader_book_update_progress.py](143_post_api_reader_book_update_progress.py) | POST | fanqienovel.com | `/api/reader/book/update_progress` | 签名 | 🟡 fqv2 返回 code=-1 请先登录（网页通道需登录 Cookie） |

