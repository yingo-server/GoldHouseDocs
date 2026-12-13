import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../../../lib/core/net/cm.dart';
import '../../../lib/core/net/sign/manager.dart';

String esc(String v) => Uri.encodeQueryComponent(v).replaceAll('%20','+').replaceAll('*','%2A');
String can(Map<String,String> q){final k=q.keys.toList()..sort();return k.map((e)=>'${esc(e)}=${esc(q[e]!)}').join('&');}

void main() async {
  final did = Platform.environment['OB_DEVICE_ID']!, iid = Platform.environment['OB_INSTALL_ID']!;
  final bookId = Platform.environment['BOOK_ID'] ?? '7647823184720301118';
  final item = Platform.environment['ITEM_ID'] ?? '7647823214860567102';
  final cm = CM.create();
  final body = jsonEncode({'book_id': bookId, 'item_ids': [item], 'key': cm.handshake()});
  final p = <String,String>{'aid':'3040','app_name':'novelapp','channel':'0','device_id':did,
    'device_platform':'android','device_type':'UGFFI55','iid':iid,'os_version':'0',
    'version_code':'58932','version_name':'5.8.9.32'};
  final q = can(p);
  final h = <String,String>{
    ...SignManager().headers(query: q, deviceId: did, installId: iid, body: body),
    'User-Agent':'com.dragon.read', 'content-type':'application/json; charset=utf-8',
  };
  final url = 'https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/?$q';
  final r = await Dio(BaseOptions(responseType: ResponseType.plain, validateStatus: (s)=>s!=null&&s<500))
      .post<String>(url, data: body, options: Options(headers: h));
  print('DART_RESP=${r.statusCode} len=${(r.data ?? "").length}');
  final snap = {'url': url, 'headers': h, 'body': body};
  File('/tmp/dart_mget.json').writeAsStringSync(jsonEncode(snap));
  print('snapshot saved; key=${body.substring(0, 60)}…');
}
