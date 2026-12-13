
import 'device_pool.dart';
import 'sign/manager.dart';
import 'signer.dart';

/// 把 Dart 侧的 SignManager 接到网络层：
/// 每个请求自动带 x-khronos / x-ss-req-ticket / x-ladon / x-argus（POST 另加 x-ss-stub）。
class FanqieSigner implements Signer {
  FanqieSigner(this.pool) : _manager = SignManager();

  final DevicePool pool;
  final SignManager _manager;

  @override
  bool get active => pool.ready;

  @override
  Map<String, String> sign({
    required String method,
    required Uri url,
    required Map<String, String> query,
    String? body,
  }) {
    if (!pool.ready) return const {};
    final canonical = query.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    return _manager.headers(
      query: canonical,
      body: body,
      deviceId: pool.deviceId,
      installId: pool.installId,
    );
  }
}
