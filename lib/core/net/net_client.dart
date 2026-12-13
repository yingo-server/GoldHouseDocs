import 'dart:convert';

import 'package:dio/dio.dart';

import '../disk/book_store.dart';
import '../disk/debug_log.dart';
import 'legacy_tls_stub.dart' if (dart.library.io) 'legacy_tls_io.dart';
import 'signer.dart';

/// 网络底层（唯一出口）：
///  - 所有请求必须经过这里中转（可拦截、重试、落盘、统一 UA/指纹）
///  - 老旧系统 TLS 兼容（IO 平台可放宽）
///  - 抓包式捕获：请求/响应摘要写入磁盘层 netlog，供调试与"捕获数据"需求
class NetClient {
  NetClient({required BookStore store, Signer signer = const NoopSigner()})
      : _store = store,
        _signer = signer;

  final BookStore _store;
  Signer _signer;

  /// 运行期可替换（设备池就绪后装入真签名器）
  set signer(Signer s) => _signer = s;
  Signer get signerForLog => _signer;

  /// 最近一次响应（诊断用）
  String lastBody = '';
  String lastErrorText = '';

  late final Dio _dio = _build();
  bool allowLegacyTls = true;
  int maxRetries = 2;

  String userAgent =
      'com.dragon.read/73932 (Linux; U; Android 15; zh_CN; NIC-AN00; Build/V417IR) okhttp/4.10.0';

  Dio _build() {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 40),
      sendTimeout: const Duration(seconds: 20),
      headers: {'User-Agent': userAgent, 'Accept': 'application/json'},
      responseType: ResponseType.plain,
      validateStatus: (s) => s != null && s < 500,
    ));

    applyLegacyAdapter(dio, allowLegacyTls: allowLegacyTls);

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        options.headers.putIfAbsent('x-ob-net', () => 'ob/0.1');
        handler.next(options);
      },
      onResponse: (res, handler) async {
        final body = '${res.data ?? ''}';
        await _store.appendNetLog(
          '${res.statusCode} ${res.requestOptions.method} ${res.requestOptions.uri} '
          '<- ${body.length}B ${_snippet(body)}',
        );
        await debugLog('[net] ${res.statusCode} ${res.requestOptions.method} '
            '${res.requestOptions.uri} <- ${body.length}B ${_snippet(body)}');
        handler.next(res);
      },
      onError: (e, handler) async {
        await _store.appendNetLog(
          'ERR ${e.requestOptions.method} ${e.requestOptions.uri} :: ${e.message}',
        );
        await debugLog('[net-err] ${e.requestOptions.method} ${e.requestOptions.uri} :: ${e.message}');
        handler.next(e);
      },
    ));
    return dio;
  }

  static String _snippet(String s) {
    final flat = s.replaceAll(RegExp(r'\s+'), ' ');
    return flat.length <= 120 ? flat : '${flat.substring(0, 120)}…';
  }

  /// Go `url.Values.Encode()`：按 key 排序、空格用 `+`。
  static String canonicalQuery(Map<String, dynamic> q) {
    final keys = q.keys.toList()..sort();
    return keys.map((k) {
      String esc(String v) =>
          Uri.encodeQueryComponent(v).replaceAll('%20', '+');
      return '${esc(k)}=${esc('${q[k]}')}';
    }).join('&');
  }

  /// 统一请求入口（带重试）。返回原始字符串。
  Future<NetResult> request(
    String url, {
    String method = 'GET',
    Map<String, dynamic>? query,
    Object? body,
    Map<String, String>? headers,
    bool retry = true,
    String? userAgent,
  }) async {
    var attempt = 0;
    // 签名与实发必须逐字节一致：自建 URL，禁用 Dio 的 query 排序/编码
    final canonical = (query == null || query.isEmpty) ? '' : canonicalQuery(query);
    final fullUrl = canonical.isEmpty ? url : '$url?$canonical';
    final signed = _signer.sign(
      method: method,
      url: Uri.parse(fullUrl),
      query: (query ?? const {}).map((k, v) => MapEntry('$k', '$v')),
      body: body is String ? body : null,
      canonicalQuery: canonical,
    );

    while (true) {
      try {
        final res = await _dio.request<String>(
          fullUrl,
          queryParameters: null,
          data: body,
          options: Options(
            method: method,
            headers: {
              if (userAgent != null) 'User-Agent': userAgent,
              ...?headers,
              ...signed,
            },
          ),
        );
        final text = res.data ?? '';
        return NetResult(
          status: res.statusCode ?? 0,
          body: text,
          ok: (res.statusCode ?? 0) >= 200 && (res.statusCode ?? 0) < 300,
        );
      } on DioException catch (e) {
        attempt++;
        if (!retry || attempt > maxRetries) {
          return NetResult(status: e.response?.statusCode ?? -1, body: '${e.response?.data ?? e.message}', ok: false);
        }
        await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
      }
    }
  }

  /// 便捷：GET JSON
  Future<Map<String, dynamic>> getJson(String url,
      {Map<String, dynamic>? query, String? userAgent}) async {
    final r = await request(url, query: query, userAgent: userAgent);
    lastBody = r.body;
    lastErrorText = r.ok ? '' : 'http=${r.status}';
    if (!r.ok || r.body.trim().isEmpty) {
      throw NetException(r.status, r.body);
    }
    final decoded = json.decode(r.body);
    if (decoded is Map<String, dynamic>) return decoded;
    return {'data': decoded};
  }
}

class NetResult {
  NetResult({required this.status, required this.body, required this.ok});
  final int status;
  final String body;
  final bool ok;
}

class NetException implements Exception {
  NetException(this.status, this.body);
  final int status;
  final String body;
  @override
  String toString() => 'NetException($status): ${body.length > 200 ? body.substring(0, 200) : body}';
}
