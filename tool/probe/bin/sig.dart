import '../../../lib/core/net/sign/manager.dart';

void main(List<String> args) {
  final q = args.isNotEmpty ? args[0] : '';
  final m = SignManager();
  final h = m.headers(
    query: q,
    deviceId: '',
    installId: '',
    ts: 1700000000,
    argusRand: 0x12345678,
    ladonRandomOverride: [1, 2, 3, 4],
  );
  h.forEach((k, v) => print('$k=$v'));
}
