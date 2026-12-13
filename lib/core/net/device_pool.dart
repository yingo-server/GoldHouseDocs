
import 'dart:math';

import '../disk/book_store.dart';
import 'net_client.dart';

/// 设备身份池：device_register 一次，持久化 device_id / install_id / secret_key / cdid / openudid。
/// App 端所有 DeviceSigned 请求的 {device_id}/{install_id}/{openudid} 都来自这里。
class DevicePool {
  DevicePool(this._store, this._net);

  final BookStore _store;
  final NetClient _net;

  String deviceId = '';
  String installId = '';
  String secretKey = '';
  String cdid = '';
  String openudid = '';
  bool _loading = false;

  bool get ready => deviceId.isNotEmpty && installId.isNotEmpty;

  /// 用预置身份（assets/device_seed.json）填充设备池
  void seed(Map<String, dynamic> m) {
    deviceId = '${m['device_id'] ?? ''}';
    installId = '${m['install_id'] ?? ''}';
    secretKey = '${m['secret_key'] ?? ''}';
    cdid = '${m['cdid'] ?? ''}';
    openudid = '${m['openudid'] ?? ''}';
  }

  Future<void> ensure() async {
    if (ready || _loading) return;
    _loading = true;
    try {
      final saved = await _store.profile();
      if (saved != null) {
        deviceId = '${saved['device_id'] ?? ''}';
        installId = '${saved['install_id'] ?? ''}';
        secretKey = '${saved['secret_key'] ?? ''}';
        cdid = '${saved['cdid'] ?? ''}';
        openudid = '${saved['openudid'] ?? ''}';
      }
      // 注册协议是 POST + gzip + tt_encrypt，Dart 侧不实现；没有预置身份就保持空
      if (!ready) {
        // ignore: avoid_print
        print('[ob] no seeded device identity; requests will be rejected');
      }
    } finally {
      _loading = false;
    }
  }

  /// POST/GET log5-applog.fqnovel.com/service/2/device_register/
  Future<void> register() async {
    final rnd = Random();
    cdid = _uuid(rnd);
    openudid = _hex16(rnd);
    final query = {
      'device_platform': 'android',
      'os_version': '15',
      'os_api': '35',
      'device_brand': 'honor',
      'device_model': 'NIC-AN00',
      'aid': '1967',
      'app_name': 'com.dragon.read',
      'version_code': '73932',
      'version_name': '6.0.0',
      'channel': 'AppStore',
      'carrier_region': 'CN',
      'ac': 'wifi',
      'install_id': '0',
      'device_id': '0',
      'cdid': cdid,
      'openudid': openudid,
    };
    for (final host in const [
      'https://log5-applog.fqnovel.com',
      'https://log3-applog.fqnovel.com',
    ]) {
      try {
        final res = await _net.request('$host/service/2/device_register/',
            query: query, headers: {'User-Agent': 'okhttp/4.10.0'});
        if (!res.ok) continue;
        final m = RegExp(r'"device_id"\s*:\s*(\d+)').firstMatch(res.body);
        final i = RegExp(r'"install_id"\s*:\s*(\d+)').firstMatch(res.body);
        if (m != null && i != null) {
          final d = m.group(1)!;
          final ins = i.group(1)!;
          if (d != '0' && ins != '0') {
            deviceId = d;
            installId = ins;
            secretKey = _hex32(Random(int.parse(deviceId.substring(0, 6))));
            await _persist();
            return;
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _persist() async {
    final profile = (await _store.profile()) ?? <String, dynamic>{};
    profile['device_id'] = deviceId;
    profile['install_id'] = installId;
    profile['secret_key'] = secretKey;
    profile['cdid'] = cdid;
    profile['openudid'] = openudid;
    await _store.saveProfile(Map<String, dynamic>.from(profile));
  }

  static String _hex16(Random r) =>
      List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();

  static String _hex32(Random r) =>
      List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join().toUpperCase();

  static String _uuid(Random r) {
    String h(int n) => List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${h(8)}-${h(4)}-${h(4)}-${h(4)}-${h(12)}';
  }
}
