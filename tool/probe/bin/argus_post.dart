import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../../lib/core/net/sign/argus.dart';

String md5Hex(String s) => md5.convert(utf8.encode(s)).toString();

void main() {
  final q = 'aid=3040&app_name=novelapp&channel=0&device_id=4447944712936391&device_platform=android&device_type=UGFFI55&iid=4447944712940487&os_version=0&version_code=58932&version_name=5.8.9.32';
  const body = '{"book_id":"1","item_ids":["2"],"key":"abc"}';
  final stub = md5Hex(body);
  print('STUB=$stub');
  print('ARGUS=' + argusGetSign(ArgusParams(
    queryString: q, stubHex: stub, timestamp: 1700000000, aid: 1967,
    licenseId: 1611921764, deviceId: '4447944712936391',
    installId: '4447944712940487', style: ArgusBeanStyle.argusBean551,
    randField: 0x12345678, versionName: '5.8.9.32')));
}
