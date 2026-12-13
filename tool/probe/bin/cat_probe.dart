import 'dart:io';
import 'package:dio/dio.dart';
import '../../../lib/core/net/sign/manager.dart';

String esc(String v) => Uri.encodeQueryComponent(v).replaceAll('%20', '+').replaceAll('*', '%2A');
String can(Map<String,String> q){final k=q.keys.toList()..sort();return k.map((e)=>'${esc(e)}=${esc(q[e]!)}').join('&');}

Future<void> main() async {
  final did = Platform.environment['OB_DEVICE_ID']!, iid = Platform.environment['OB_INSTALL_ID']!;
  final b = '7647823184720301118';
  final signer = SignManager();
  final dio = Dio(BaseOptions(responseType: ResponseType.plain, validateStatus: (s)=> s!=null && s<500));
  final base = <String,String>{
    'iid': iid,'device_id': did,'ac':'wifi','aid':'1967','app_name':'novelapp',
    'channel':'xiaomi_1967_64','compliance_status':'0','device_brand':'Redmi','device_platform':'android',
    'device_type':'25053RT47C','dpi':'520','dragon_device_type':'phone','host_abi':'arm64-v8a',
    'is_android_pad_screen':'0','language':'zh','manifest_version_code':'72432','need_personal_recommend':'1',
    'os':'android','os_api':'36','os_version':'16','player_so_load':'1','pv_player':'72432',
    'resolution':'1280*2620','rom_version':'miui_V816_OS3.0.9.0.WOLCNXM','ssmix':'a',
    'update_version_code':'72432','version_code':'72432','version_name':'7.2.4.32',
    'book_type':'0','item_data_list_md5':'','catalog_data_md5':'','book_id':b,
  };
  for (final ua in ['com.dragon.read', 'com.dragon.read/73932 okhttp/4.10.0']) {
    final q = can(base);
    final r = await dio.get<String>(
      'https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/directory/all_items/v?$q',
      options: Options(headers: {...signer.headers(query: q, deviceId: did, installId: iid), 'User-Agent': ua}),
    );
    final body = r.data ?? '';
    final n = RegExp(r'"catalog_id"').allMatches(body).length;
    print('UA="$ua" http=${r.statusCode} len=${body.length} chapters=$n');
    if (n == 0) print('  body: ${body.length > 200 ? body.substring(0,200) : body}');
  }
}
