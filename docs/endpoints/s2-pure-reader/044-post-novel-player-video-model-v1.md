# POST /novel/player/video_model/v1/

> 来源：GodBook/fanqie-pure-reader（notes/source2_pure_reader.md） · 自动拆分自 notes，原文完整保留

### POST /novel/player/video_model/v1/
- host: `https://api3-normal-sinfonlinea.fqnovel.com`（`SHORTPLAY_VIDEO_MODEL_URL`）
- URL 模板（video.rs:36）：`https://api3-normal-sinfonlinea.fqnovel.com/novel/player/video_model/v1/?iid={install_id}&device_id={device_id}&aid=1967&app_name=novelapp&version_code=72132&version_name=7.2.1.32&device_platform=android&device_brand=Xiaomi&os_version=13&cdid={cdid}`
- 位置：rust/src/endpoints/video.rs:36,250-273（`fetch_shortplay_video_model`）
- 请求参数（body JSON）：`{"video_id":video_id,"content_type":1004,"biz_param":{detail_page_version:0,device_level:3,disable_digg_stat:false,disable_video_relate_book:false,from_video_id:"",need_all_video_definition:true,need_mp4_align:false,source:4,use_os_player:false,use_server_dns:false,video_platform:3}}`
- header：`dragon_read_json_headers()`；`DeviceSigned` POST
- 响应解析：与 phoenix 同一套 video_list 解析
