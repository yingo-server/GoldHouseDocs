/// 签名接口。真机签名（x-argus/x-ladon/x-khronos）由后续 Dart 移植或本地引擎提供。
/// 现在默认 NoopSigner：请求照发，但上游会按"未签名"处理（便于先跑通 UI 与架构）。
abstract class Signer {
  Map<String, String> sign({
    required String method,
    required Uri url,
    required Map<String, String> query,
    String? body,
    String? canonicalQuery,
  });

  bool get active;
}

class NoopSigner implements Signer {
  const NoopSigner();

  @override
  Map<String, String> sign({
    required String method,
    required Uri url,
    required Map<String, String> query,
    String? body,
    String? canonicalQuery,
  }) =>
      const {};

  @override
  bool get active => false;
}
