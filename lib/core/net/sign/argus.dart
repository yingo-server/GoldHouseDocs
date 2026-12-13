// Port of rust/src/sign/argus.rs — x-argus.
//
// Ordered protobuf bean -> PKCS7 -> Simon -> framing -> AES-128-CBC. The AES
// step is raw CBC (the payload is padded by hand), so we drive PointyCastle's
// CBC block cipher directly instead of its padded wrapper.
import 'dart:convert' show base64;
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:convert/convert.dart' show hex;
import 'package:pointycastle/export.dart'
    show AESEngine, CBCBlockCipher, KeyParameter, ParametersWithIV;

import 'pb.dart';
import 'simon.dart';
import 'sm3.dart';

const String _argusSignKeyHex =
    'fc78e0a9657a0c748ce51559903ccf03510e51d3cff232d71343e88a321c5304';
const String _argusAesKeyHex = 'd31e3718288a1027baab59f146a09a9c';
const String _argusAesIvHex = 'ea180a0336ed352fcd24e4d50018ae54';

final Uint8List _signKey = Uint8List.fromList(hex.decode(_argusSignKeyHex));
final Uint8List _aesKey = Uint8List.fromList(hex.decode(_argusAesKeyHex));
final Uint8List _aesIv = Uint8List.fromList(hex.decode(_argusAesIvHex));

const List<int> _prefix551 = <int>[0xf2, 0x81];
const List<int> _magic8551 = <int>[
  0xf2,
  0xf7,
  0xfc,
  0xff,
  0xf2,
  0xf7,
  0xfc,
  0xff
];
const List<int> _tail9551 = <int>[
  0xea,
  0xfb,
  0x2c,
  0xfe,
  0x85,
  0x68,
  0x51,
  0x91,
  0x54
];

Uint8List _sm3Prefix6(List<int> msg) =>
    Uint8List.fromList(sm3Hash(msg).sublist(0, 6));

/// `getBodyHash(stub)`.
Uint8List argusBodyHash(String stubHex) {
  if (stubHex.isEmpty) return _sm3Prefix6(List<int>.filled(16, 0));
  return _sm3Prefix6(hex.decode(stubHex));
}

/// `getQueryHash(query)`.
Uint8List argusQueryHash(String query) {
  if (query.isEmpty) return _sm3Prefix6(List<int>.filled(16, 0));
  return _sm3Prefix6(Uint8List.fromList(query.codeUnits));
}

/// `encryptEncPb($data, $length)` with `length = len(data) + 8`.
Uint8List argusEncryptEncPb(Uint8List data, int length) {
  final buf = Uint8List(length);
  final n = data.length < length ? data.length : length;
  buf.setRange(0, n, data);
  for (int i = 8; i < length; i++) {
    final src = i < data.length ? data[i] : 0;
    buf[i] = src ^ data[i % 8];
  }
  return _reverse(buf);
}

List<int> _simonKeyList() {
  final k = List<int>.filled(4, 0);
  for (int i = 0; i < 4; i++) {
    k[i] = _leU64(_signKey, i * 8);
  }
  return k;
}

Uint8List _simonEncryptPadded(Uint8List protobuf) {
  final key = _simonKeyList();
  final encPb = Uint8List(protobuf.length);
  for (int i = 0; i < protobuf.length ~/ 16; i++) {
    final a = _leU64(protobuf, i * 16);
    final b = _leU64(protobuf, i * 16 + 8);
    final ct = simonEnc(<int>[a, b], key);
    _writeLeU64(encPb, i * 16, ct[0]);
    _writeLeU64(encPb, i * 16 + 8, ct[1]);
  }
  return encPb;
}

Uint8List _pkcs7Align(List<int> data) {
  final padLen = 16 - (data.length % 16);
  final out = Uint8List(data.length + padLen);
  out.setRange(0, data.length, data);
  for (int i = 0; i < padLen; i++) {
    out[data.length + i] = padLen;
  }
  return out;
}

Uint8List _reverse(List<int> data) {
  final out = Uint8List(data.length);
  final n = data.length;
  for (int i = 0; i < n; i++) {
    out[i] = data[n - 1 - i];
  }
  return out;
}

Uint8List _aesCbcEncrypt(Uint8List data, Uint8List key, Uint8List iv) {
  final cbc = CBCBlockCipher(AESEngine());
  cbc.init(true, ParametersWithIV<KeyParameter>(KeyParameter(key), iv));
  final out = Uint8List(data.length);
  for (int off = 0; off < data.length; off += 16) {
    cbc.processBlock(data, off, out, off);
  }
  return out;
}

int _leU64(List<int> b, int off) {
  var v = 0;
  for (int j = 0; j < 8; j++) {
    v |= b[off + j] << (j * 8);
  }
  return v;
}

void _writeLeU64(Uint8List out, int off, int v) {
  for (int j = 0; j < 8; j++) {
    out[off + j] = (v >>> (j * 8)) & 0xFF;
  }
}

/// Legacy (PHP 55 / SignatureManager) encryption path.
String argusEncrypt(ProtoBuf bean) {
  final protobuf = _pkcs7Align(bean.toBuf());
  final newLen = protobuf.length;

  final encPb = _simonEncryptPadded(protobuf);
  final bBuffer = <int>[...argusEncryptEncPb(encPb, newLen + 8), 0x61, 0x6f];

  final padded = _pkcs7Align(bBuffer);
  final out = _aesCbcEncrypt(padded, _aesKey, _aesIv);
  return base64.encode(out);
}

/// The x-argus wrapper accepted by the real fanqie upstream.
String argusEncrypt551(ProtoBuf bean) {
  final protobuf = _pkcs7Align(bean.toBuf());

  final encPb = _simonEncryptPadded(protobuf);

  final un = <int>[..._magic8551, ...encPb, ..._tail9551];

  final buf = Uint8List(un.length);
  for (int i = 0; i < 8; i++) {
    buf[i] = _magic8551[i];
  }
  for (int i = 8; i < un.length; i++) {
    buf[i] = un[i] ^ _magic8551[i % 8];
  }

  final rev = <int>[..._reverse(buf), 0x61, 0x6f];
  final padded = _pkcs7Align(rev);
  final out = _aesCbcEncrypt(padded, _aesKey, _aesIv);

  final raw = <int>[..._prefix551, ...out];
  return base64.encode(raw);
}

/// Bean layout selector for x-argus.
enum ArgusBeanStyle {
  /// Legacy bean layout.
  argusBeanPhp55,

  /// SignatureManager layout.
  argusBeanSigMgr,

  /// Current layout: fields 8-11 plus the 551 framing.
  argusBean551,
}

/// Runtime inputs for building the x-argus bean.
class ArgusParams {
  ArgusParams({
    required this.queryString,
    required this.stubHex,
    required this.timestamp,
    required this.aid,
    required this.licenseId,
    required this.deviceId,
    required this.installId,
    required this.style,
    required this.randField,
    required this.versionName,
  });

  final String queryString;
  final String stubHex;
  final int timestamp;
  final int aid;
  final int licenseId;
  final String deviceId;

  /// Written to bean field 16 when non-empty.
  final String installId;
  final ArgusBeanStyle style;
  final int randField;

  /// `version_name` pulled from the query string.
  final String versionName;
}

int _randI32() => Random().nextInt(1 << 32);

String argusGetSign(ArgusParams p) {
  final aid = p.aid == 0 ? 1967 : p.aid;
  final licenseId = p.licenseId == 0 ? 1611921764 : p.licenseId;
  final randField = p.randField == 0 ? _randI32() : p.randField;

  final bean = ProtoBuf();
  bean.putVarint(1, 1077940818);
  bean.putVarint(2, 2);
  bean.putVarint(3, randField);
  bean.putUtf8(4, aid.toString());
  bean.putUtf8(5, p.deviceId);
  bean.putUtf8(6, licenseId.toString());
  bean.putUtf8(7, p.versionName);
  switch (p.style) {
    case ArgusBeanStyle.argusBean551:
      bean.putUtf8(8, 'v04.04.05-ov-android');
      bean.putVarint(9, 134744640);
      bean.putBytes(10, List<int>.filled(8, 0));
      bean.putVarint(11, 0);
      break;
    case ArgusBeanStyle.argusBeanSigMgr:
      bean.putUtf8(8, 'v04.04.05-ov-android');
      bean.putVarint(9, 134744640);
      bean.putUtf8(10, '');
      bean.putUtf8(11, '0');
      break;
    case ArgusBeanStyle.argusBeanPhp55:
      bean.putUtf8(8, '');
      bean.putVarint(9, 0);
      bean.putUtf8(10, '');
      bean.putUtf8(11, '');
      break;
  }
  bean.putVarint(12, p.timestamp << 1);
  bean.putBytes(13, argusBodyHash(p.stubHex));
  bean.putBytes(14, argusQueryHash(p.queryString));

  final sub15 = ProtoBuf();
  sub15.putVarint(1, 1);
  sub15.putVarint(2, 1);
  sub15.putVarint(3, 1);
  sub15.putVarint(7, 0xC792ECCC);
  bean.putProtobuf(15, sub15);

  bean.putUtf8(16, p.installId);
  bean.putUtf8(20, 'none');
  bean.putVarint(21, 738);

  final sub23 = ProtoBuf();
  sub23.putUtf8(1, 'NX551J');
  sub23.putVarint(2, 8196);
  sub23.putVarint(4, 0x80E0D800);
  bean.putProtobuf(23, sub23);

  bean.putVarint(25, 2);

  if (p.style == ArgusBeanStyle.argusBean551) {
    return argusEncrypt551(bean);
  }
  return argusEncrypt(bean);
}
