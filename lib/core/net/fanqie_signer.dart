
import 'device_pool.dart';
import 'fqsign_ffi.dart';
import 'sign/manager.dart';
import 'signer.dart';

/// 把 Dart 侧的 SignManager 接到网络层：
/// 每个请求自动带 x-khronos / x-ss-req-ticket / x-ladon / x-argus（POST 另加 x-ss-stub）。
class FanqieSigner implements Signer {
  FanqieSigner(this.pool) : _manager = SignManager() {
    _engine = FqSignEngine.tryLoad();
  }

  final DevicePool pool;
  final SignManager _manager;
  FqSignEngine? _engine;

  /// 是否使用内嵌 Rust 引擎（否则回落 Dart 移植）
  bool get usingEngine => _engine != null;

  // 注册阶段 deviceId/installId 为空也要签名：番茄的 device_register 自身校验签名
  @override
  bool get active => true;

  @override
  Map<String, String> sign({
    required String method,
    required Uri url,
    required Map<String, String> query,
    String? body,
    String? canonicalQuery,
  }) {
    // Go 的 url.Values.Encode：**按 key 排序**后编码，签名与实发必须一致
    final keys = query.keys.toList()..sort();
    final canonical = canonicalQuery ??
        keys
            .map((k) => '${Uri.encodeQueryComponent(k)}=${Uri.encodeQueryComponent(query[k]!)}')
            .join('&');

    final engine = _engine;
    if (engine != null) {
      return engine.sign(
        query: canonical,
        body: body ?? '',
        deviceId: pool.deviceId,
        installId: pool.installId,
      );
    }
    return _manager.headers(
      query: canonical,
      body: body,
      deviceId: pool.deviceId,
      installId: pool.installId,
    );
  }
}
