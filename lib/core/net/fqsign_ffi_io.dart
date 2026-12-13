
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

typedef _SignC = Pointer<Utf8> Function(
    Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Int64);
typedef _SignD = Pointer<Utf8> Function(
    Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, int);
typedef _FreeC = Void Function(Pointer<Utf8>);
typedef _FreeD = void Function(Pointer<Utf8>);

class FqSignEngine {
  FqSignEngine._(this._sign, this._free);

  final _SignD _sign;
  final _FreeD _free;

  static FqSignEngine? _instance;

  static FqSignEngine? tryLoad() {
    if (_instance != null) return _instance;
    for (final name in _candidates()) {
      try {
        final lib = DynamicLibrary.open(name);
        final sign = lib.lookupFunction<_SignC, _SignD>('fq_sign');
        final free = lib.lookupFunction<_FreeC, _FreeD>('fq_free');
        _instance = FqSignEngine._(sign, free);
        return _instance;
      } catch (_) {}
    }
    return null;
  }

  static List<String> _candidates() {
    if (Platform.isAndroid) return ['libfqsign.so'];
    if (Platform.isWindows) return ['fqsign.dll', 'libfqsign.dll'];
    if (Platform.isMacOS) return ['libfqsign.dylib'];
    return ['libfqsign.so', './engine/target/release/libfqsign.so'];
  }

  Map<String, String> sign({
    required String query,
    required String body,
    required String deviceId,
    required String installId,
    int ts = 0,
  }) {
    final pQ = query.toNativeUtf8();
    final pB = body.toNativeUtf8();
    final pD = deviceId.toNativeUtf8();
    final pI = installId.toNativeUtf8();
    try {
      final res = _sign(pQ, pB, pD, pI, ts);
      if (res == nullptr) return const {};
      final s = res.toDartString();
      _free(res);
      final m = jsonDecode(s);
      if (m is Map) {
        return m.map((k, v) => MapEntry('$k', '$v'));
      }
      return const {};
    } finally {
      calloc.free(pQ);
      calloc.free(pB);
      calloc.free(pD);
      calloc.free(pI);
    }
  }
}
