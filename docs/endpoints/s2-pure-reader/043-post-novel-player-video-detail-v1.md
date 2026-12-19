# POST /novel/player/video_detail/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/player/video_detail/v1/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path/模板：`VIDEO_DETAIL_PATH = "/novel/player/video_detail/v1/"`；`video_detail_url()`（video.rs:1072-1074）＝ `phoenix_player_url()` 把 `/novel/player/multi_video_model/v1/` 替换为该 path（即带全部 phoenix query）
- 位置：rust/src/endpoints/video.rs:44,1048-1054,1072-1074（`video_detail`）
- 请求参数：body 由 `video_detail_body`（:1084-1114）构造：`biz_param{device_level:3, need_all_video_definition:true, need_mp4_align:false, source(默认 5), use_os_player:false, video_id_type(默认 1), video_platform(可选), ...}`；`series_id` 来自 `series_id`/`book_id` 参数
- header：`phoenix_player_headers()`；`DeviceSigned` POST
- 响应解析：透传（含 `main_url` 等）
