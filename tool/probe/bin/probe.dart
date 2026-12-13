import 'dart:io';

import 'package:dio/dio.dart';

import '../../../lib/core/net/sign/manager.dart';

// Go url.Values.Encode 的转义规则（'*' -> %2A，空格 -> +）
String esc(String v) => Uri.encodeQueryComponent(v)
    .replaceAll('%20', '+')
    .replaceAll('*', '%2A');

String canonical(Map<String, String> q) {
  final keys = q.keys.toList()..sort();
  return keys.map((k) => '${esc(k)}=${esc(q[k]!)}').join('&');
}

void main(List<String> args) async {
  final uid = args.isNotEmpty ? args[0] : '2165407966301368';
  final did = Platform.environment['OB_DEVICE_ID'] ?? '';
  final iid = Platform.environment['OB_INSTALL_ID'] ?? '';
  print('device: $did / $iid  uid=$uid');

  final signer = SignManager();
  final dio = Dio(BaseOptions(
    responseType: ResponseType.plain,
    validateStatus: (s) => s != null && s < 500,
  ));

  // 与 Rust 完全一致的参数集（顺序无关，排序后发送）
  final q = <String, String>{
    'ac': 'wifi',
    'aid': '1967',
    'app_name': 'novelapp',
    'channel': 'xiaomi_1967_64',
    'compliance_status': '0',
    'count': '30',
    'device_brand': 'Redmi',
    'device_id': did,
    'device_platform': 'android',
    'device_type': '25053RT47C',
    'dpi': '520',
    'dragon_device_type': 'phone',
    'host_abi': 'arm64-v8a',
    'iid': iid,
    'is_android_pad_screen': '0',
    'language': 'zh',
    'manifest_version_code': '72432',
    'need_personal_recommend': '1',
    'offset': '0',
    'os': 'android',
    'os_api': '36',
    'os_version': '16',
    'player_so_load': '1',
    'pv_player': '72432',
    'resolution': '1280*2620',
    'rom_version': 'miui_V816_OS3.0.9.0.WOLCNXM',
    'ssmix': 'a',
    'tab_name': '',
    'update_version_code': '72432',
    'user_id': uid,
    'version_code': '72432',
    'version_name': '7.2.4.32',
  };

  final cq = canonical(q);
  final url = 'https://api5-normal-sinfonlineb.fqnovel.com/reading/ugc/person/bookshelf/v?$cq';
  final headers = signer.headers(query: cq, deviceId: did, installId: iid);
  headers['User-Agent'] = 'com.dragon.read';

  final r = await dio.get<String>(url, options: Options(headers: headers));
  final body = r.data ?? '';
  print('HTTP ${r.statusCode} len=${body.length}');
  print(body.length > 260 ? body.substring(0, 260) : body);
  final total = RegExp(r'"total"\s*:\s*(\d+)').firstMatch(body)?.group(1);
  print('RESULT total=$total books=${RegExp(r'"book_id"').allMatches(body).length}');
}
