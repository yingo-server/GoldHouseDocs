# GET /reading/bookapi/bookmall/tab/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/bookmall/tab/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`（`HOST_FQNOVEL`）
- path: `/reading/bookapi/bookmall/tab/v`
- 位置：rust/src/endpoints/home.rs:123（`homepage_recommend`，route `homepage_recommend`）；home.rs:315（同端点，另一条 tab 分支）
- 请求参数：`reading724_params()` 全量 28 项 + 约 60 个 UI 场景参数，代码默认值：`need_personal_recommend`（由 `personalized` 决定，"0"/"false"→0 否则 1）、`last_search_query_from_rec=false`、`ClickedContent=""`、`client_template=0`、`last_tab_index`（默认=tab_index）、`screen_width_px=1281`、`classic_tab_style=v3`、`tab_type=2`、`first_use_category_select=false`、`last_session_video_tab_type=0`、`current_name=""`、`disable_digg_stat=false`、`ecom_refresh_type=0`、`pad_column_cover=0`、`last_tab_type=0`、`req_rank_category_id=0`、`video_tab_cold_start=0`、`offset=0`、`session_id`（透传）、`video_type_preferences_str=[]`、`auth_aweme=false`、`cold_start_is_double_gd=false`、`page_entry_time=0`、`cold_start_session=1`、`tab_index=0`、`lore_tab_style=v5`、`device_level=3`、`unlimited_short_series_change_type=0`、`book_id=0`、`ecom_impression_start_time=0`、`enable_search_box_collapse=false`、`landing_bottom_tab_type=0`、`bottom_tab_type=0`、`top_tab_extra=""`、`migration_top_tab_enable=false`、`auth_backward=true`、`pad_column_detail=0`、`after_genre_preference_popup=0`、`client_req_type=1`、`req_rank_algo=101`、`unlimited_short_series_next_offset=0`、`normal_session_cnt_in_day=6`、`cold_start_session_cnt_in_day=2`、`sys_mini_window=1`、`app_mini_window=0`、`har_status=0`、`cold_start_session_cnt_in_life=2`、`charging=0`、`normal_session_cnt_in_life=6`、`is_power_save_mode=0`、`app_dark_mode=0`、`screen_brightness=36`、`battery_pct=10`、`down_speed=51430`、`sys_dark_mode=0`、`font_scale=100`、`network_type=4`、`current_volume=0`
- header：`dragon_read_headers()`（`User-Agent: com.dragon.read`）；签名 `DeviceSigned`（x-ladon/x-argus/x-khronos/x-ss-req-ticket）
- 响应解析：`raw_json` 原样透传（不重命名字段）；`session_id_from_response` 递归找 `session_id` 字段（session.rs:107）并 `record_device_session` 绑定设备
- 备注：支持内部 `pin_device`（`INTERNAL_DEVICE_PIN_KEY`）固定设备；第二处调用会 `enable_search_box_collapse=false`、`top_tab_extra=""` 等。
