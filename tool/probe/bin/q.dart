String esc(String v) => Uri.encodeQueryComponent(v).replaceAll('%20','+').replaceAll('*','%2A');
void main(){
  final b = <String,String>{
    'iid':'4447944712940487','device_id':'4447944712936391','ac':'wifi','aid':'1967','app_name':'novelapp',
    'channel':'xiaomi_1967_64','compliance_status':'0','device_brand':'Redmi','device_platform':'android',
    'device_type':'25053RT47C','dpi':'520','dragon_device_type':'phone','host_abi':'arm64-v8a',
    'is_android_pad_screen':'0','language':'zh','manifest_version_code':'72432','need_personal_recommend':'1',
    'os':'android','os_api':'36','os_version':'16','player_so_load':'1','pv_player':'72432',
    'resolution':'1280*2620','rom_version':'miui_V816_OS3.0.9.0.WOLCNXM','ssmix':'a',
    'update_version_code':'72432','version_code':'72432','version_name':'7.2.4.32',
    'book_type':'0','item_data_list_md5':'','catalog_data_md5':'','book_id':'7647823184720301118'};
  final k=b.keys.toList()..sort();
  print(k.map((e)=>'${esc(e)}=${esc(b[e]!)}').join('&'));
}
