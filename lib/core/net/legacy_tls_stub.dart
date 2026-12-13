
import 'package:dio/dio.dart';

/// Web：浏览器自带 TLS，无法/无需自定义（老旧 TLS 由浏览器协商）。
Dio applyLegacyAdapter(Dio dio, {required bool allowLegacyTls}) => dio;
