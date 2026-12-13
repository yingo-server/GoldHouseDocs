import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../../lib/core/net/cm.dart';
import '../../../lib/core/net/sign/manager.dart';

String esc(String v) => Uri.encodeQueryComponent(v).replaceAll('%20', '+').replaceAll('*', '%2A');
String canonical(Map<String, String> q) {
  final keys = q.keys.toList()..sort();
  return keys.map((k) => '${esc(k)}=${esc(q[k]!)}').join('&');
}

void main(List<String> args) async {
  final bookId = args.isNotEmpty ? args[0] : '7647823184720301118';
  final did = Platform.environment['OB_DEVICE_ID']!;
  final iid = Platform.environment['OB_INSTALL_ID']!;
  final signer = SignManager();
  final dio = Dio(BaseOptions(responseType: ResponseType.plain, validateStatus: (s) => s != null && s < 500));

  // 1) 目录
  final dq = <String, String>{
    'iid': iid, 'device_id': did, 'ac': 'wifi', 'aid': '1967', 'app_name': 'novelapp',
    'channel': 'xiaomi_1967_64', 'compliance_status': '0', 'device_brand': 'Redmi',
    'device_platform': 'android', 'device_type': '25053RT47C', 'dpi': '520',
    'dragon_device_type': 'phone', 'host_abi': 'arm64-v8a', 'is_android_pad_screen': '0',
    'language': 'zh', 'manifest_version_code': '72432', 'need_personal_recommend': '1',
    'os': 'android', 'os_api': '36', 'os_version': '16', 'player_so_load': '1',
    'pv_player': '72432', 'resolution': '1280*2620', 'rom_version': 'miui_V816_OS3.0.9.0.WOLCNXM',
    'ssmix': 'a', 'update_version_code': '72432', 'version_code': '72432', 'version_name': '7.2.4.32',
    'book_type': '0', 'book_id': bookId, 'item_data_list_md5': '', 'catalog_data_md5': '',
  };
  final cq = canonical(dq);
  final dr = await dio.get<String>(
    'https://api5-normal-sinfonlineb.fqnovel.com/reading/bookapi/directory/all_items/v?$cq',
    options: Options(headers: {...signer.headers(query: cq, deviceId: did, installId: iid), 'User-Agent': 'com.dragon.read'}),
  );
  final dj = jsonDecode(dr.data!) as Map;
  final cat = (dj['data']['catalog_data'] as List).take(2).toList();
  final ids = cat.map((e) => '${e['item_id']}').toList();
  print('catalog: ${(dj['data']['catalog_data'] as List).length} chapters, take ${ids.length}');

  // 2) mget + CM
  final cm = CM.create();
  final body = jsonEncode({'book_id': bookId, 'item_ids': ids, 'key': cm.handshake()});
  final mq = <String, String>{
    'aid': '3040', 'app_name': 'novelapp', 'channel': '0', 'device_id': did,
    'device_platform': 'android', 'device_type': 'UGFFI55', 'iid': iid,
    'os_version': '0', 'version_code': '58932', 'version_name': '5.8.9.32',
  };
  final mr = await dio.post<String>(
    'https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/?${canonical(mq)}',
    data: body,
    options: Options(headers: {
      ...signer.headers(query: canonical(mq), deviceId: did, installId: iid, body: body),
      'User-Agent': 'com.dragon.read',
      'content-type': 'application/json; charset=utf-8',
    }),
  );
  final mj = jsonDecode(mr.data!) as Map;
  print('mget code=${mj['code']} keys=${mj.keys}');
  final infos = (mj['data']?['item_infos'] ?? {}) as Map;
  infos.forEach((k, v) {
    final plain = cm.decryptChapter('${v['key'] ?? ''}', '${v['content'] ?? ''}');
    print('  $k -> ${plain.length} chars: ${plain.length > 60 ? plain.substring(0, 60).replaceAll("\n", " ") : plain}');
  });
}
