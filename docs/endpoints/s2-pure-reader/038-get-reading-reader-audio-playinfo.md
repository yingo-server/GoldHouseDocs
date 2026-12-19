# GET /reading/reader/audio/playinfo/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### GET /reading/reader/audio/playinfo/
- host: `https://api5-normal-sinfonlineb.fqnovel.com`
- path: `/reading/reader/audio/playinfo/`
- 位置：rust/src/endpoints/audio.rs:55,79-88（`audio_chapter_info`）
- 请求参数：`reading_724_params()` + `book_id`（必填）、`item_ids`=chapter_id（必填）、`tone_id` 默认 `0`、`req_type=0`、`is_local_book=false`
- header：`dragon_read_headers()`；`DeviceSigned`
- 响应解析：`patch_playinfo_keys` → 遍历 `video_model`（JSON 字符串）内 `video_list[].encrypt_info` 的 `encrypt`（bool）、`spade_a`、`kid`，用 `video::derive_spade_content_key(spade_a)` 补 `key_hex`（`patch_playinfo_keys`，audio.rs:131-190）；另读 `code`
