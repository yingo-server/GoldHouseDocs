# POST /novelfm/playerapi/video_model/mget/v1

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novelfm/playerapi/video_model/mget/v1
- host: `https://api5-sinfonlineb.novelfm.com`（`AUDIO_PLAY_HOST`）
- path: `/novelfm/playerapi/video_model/mget/v1`
- 位置：rust/src/endpoints/audio.rs:194-195,248-256（`audio_play`）
- 请求参数（query 固定，audio.rs:210-228）：`os=android, aid=3040, ssmix=a, manifest_version_code=632, dpi=440, device_brand=Redmi, language=zh, os_api=35, comment_tag_c=5, vip_state=0, host_abi=arm64-v8a, category_style=1, need_personal_recommend=1, rom_version=miui_V816_OS3.0.1.0.VMRCNXM`
- 请求 body（JSON，:231-241）：`{"audio_type":0,"bgm_used":0,"book_id":book_id,"device_score":0,"item_ids":[ids...],"multi_shift":false,"source":"default","tone_id":int_default(...,0),"user_select_start_para":0,"user_select_start_para_off":0}`
- header：`dragon_read_json_headers()`；模式 **Signed**（不走设备池）；失败重试到 4 次（`AUDIO_PLAY_ATTEMPTS`）
- 响应解析：`code`（0 成功）、`video_info`、`video_model_datas[].video_model`（JSON 字符串，`encrypt/spade_a` 同上派生 key）
