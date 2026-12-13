
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// IO 平台（Android/Windows/Linux/macOS）：可对老旧系统放宽 TLS。
Dio applyLegacyAdapter(Dio dio, {required bool allowLegacyTls}) {
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 20)
        ..idleTimeout = const Duration(seconds: 15);
      if (allowLegacyTls) {
        // 老系统/老 CA：放行自签与弱证书链，否则老设备握手直接失败
        client.badCertificateCallback = (cert, host, port) => true;
      }
      return client;
    },
  );
  return dio;
}
