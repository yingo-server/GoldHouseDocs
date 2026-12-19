# GET /reading/bookapi/bookmall/cell/change/v

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/bookapi/bookmall/cell/change/v
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/bookapi/bookmall/cell/change/v`
- 位置：rust/src/endpoints/home.rs:246（`series_feed`，route `series_feed`）
- 请求参数：`cell_id`（必填）、`tab_type` 默认 `16`、`client_template` 默认 `2`、`client_req_type` 默认 `2`、`unlimited_selector_change_type` 默认 `2`、`screen_width_px` 默认 `1281`、`offset` 默认 `0`、可选 `cell_name`/`cell_sub_id`/`selected_items`/`sub_selected_items`/`session_id`/`filter_ids`，另加 `last_search_query_from_rec=false`、`ClickedContent=""`、`last_tab_index=0`、`classic_tab_style=v3`、`first_use_category_select=false`、`disable_digg_stat=false`、`ecom_refresh_type=0`、`pad_column_cover=0`、`last_tab_type=0`、`req_rank_category_id=0`、`video_tab_cold_start=0`、`last_session_video_tab_type=0`、`current_name=""`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：原样透传 JSON（`raw_json`）
- 备注：另有 `/v1/` 变体见 `### GET /reading/bookapi/bookmall/cell/change/v1/`（rank_data）。
