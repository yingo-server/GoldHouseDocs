// Port of rust/src/sign/mod.rs — SignManager, the single public entry point.
//
// Assembles the signature headers for a fanqie (番茄) request: x-ss-req-ticket,
// x-khronos, x-ladon, x-argus and (POST only) x-ss-stub. x-gorgon is legacy/dead
// for the current upstream and is exposed separately via [gorgon].
import 'dart:convert' show utf8;
import 'dart:math' show Random;

import 'package:convert/convert.dart' show hex;
import 'package:crypto/crypto.dart' show md5;

import 'argus.dart';
import 'gorgon.dart';
import 'ladon.dart';

class SignManager {
  SignManager({this.aid = 1967, this.licenseId = 1611921764});

  final int aid;
  final int licenseId;

  /// Returns the header key/value pairs to attach to a request (lowercase names).
  Map<String, String> headers({
    required String query,
    String? body,
    required String deviceId,
    required String installId,
    int? ts,
    int? argusRand,
    List<int>? ladonRandomOverride,
  }) {
    final timestamp = ts ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final effectiveAid = _aidFromQuery(query);

    var stubHex = '';
    if (body != null && body.isNotEmpty) {
      stubHex = hex.encode(md5.convert(utf8.encode(body)).bytes);
    }

    final ladonRandom = ladonRandomOverride ?? _randomBytes(4);
    final randField = argusRand ?? _randI32();

    final headers = <String, String>{};
    headers['x-ss-req-ticket'] = (timestamp * 1000).toString();
    headers['x-khronos'] = timestamp.toString();
    headers['x-ladon'] =
        ladonEncrypt(timestamp, licenseId, effectiveAid, ladonRandom);
    headers['x-argus'] = argusGetSign(ArgusParams(
      queryString: query,
      stubHex: stubHex,
      timestamp: timestamp,
      aid: effectiveAid,
      licenseId: licenseId,
      deviceId: deviceId,
      installId: installId,
      style: ArgusBeanStyle.argusBean551,
      randField: randField,
      versionName: _queryParam(query, 'version_name') ?? '',
    ));
    if (stubHex.isNotEmpty) {
      headers['x-ss-stub'] = stubHex;
    }
    return headers;
  }

  /// Standalone x-gorgon (legacy; not part of [headers] by default).
  String gorgon(String query) => generateXGorgon(query);

  int _aidFromQuery(String query) {
    final v = _queryParam(query, 'aid');
    if (v != null) {
      final n = int.tryParse(v);
      if (n != null) return n;
    }
    return aid;
  }

  static List<int> _randomBytes(int n) {
    final r = Random();
    return List<int>.generate(n, (_) => r.nextInt(256));
  }

  static int _randI32() => Random().nextInt(1 << 32);
}

/// Go's `url.Values.Get` on a raw query string: first match, percent-decoded.
String? _queryParam(String query, String name) {
  if (query.isEmpty) return null;
  for (final part in query.split('&')) {
    if (part.isEmpty) continue;
    final eq = part.indexOf('=');
    final k = eq < 0 ? part : part.substring(0, eq);
    final v = eq < 0 ? '' : part.substring(eq + 1);
    if (_decode(k) == name) return _decode(v);
  }
  return null;
}

String _decode(String s) => Uri.decodeQueryComponent(s);
