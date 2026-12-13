// CM 握手（3072-bit MODP, RFC3526 group 15）+ AES-128/256-CBC，
// 移植自 refs/fanqie-pure-reader/rust/src/upstream/{cm,dh}.rs
import 'dart:math';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:pointycastle/export.dart';

const _cmPrimeHex =
    'ffffffffffffffffc90fdaa22168c234c4c6628b80dc1cd129024e088a67cc74'
    '020bbea63b139b22514a08798e3404ddef9519b3cd3a431b302b0a6df25f1437'
    '4fe1356d6d51c245e485b576625e7ec6f44c42e9a637ed6b0bff5cb6f406b7ed'
    'ee386bfb5a899fa5ae9f24117c4b1fe649286651ece45b3dc2007cb8a163bf05'
    '98da48361c55d39a69163fa8fd24cf5f83655d23dca3ad961c62f356208552bb'
    '9ed529077096966d670c354e4abc9804f1746c08ca237327ffffffffffffffff';

/// handshake 请求用固定 key（Rust: dh_req_key）
final Uint8List _reqKey =
    Uint8List.fromList(hex.decode('ac25c67ddd8f38c1b37a2348828e222e'));

final BigInt _p = BigInt.parse(_cmPrimeHex, radix: 16);
final BigInt _g = BigInt.two;

Uint8List _aesCbc(Uint8List data, Uint8List key, Uint8List iv, bool encrypt) {
  final cipher = CBCBlockCipher(AESEngine())
    ..init(encrypt, ParametersWithIV(KeyParameter(key), iv));
  final out = Uint8List(data.length);
  for (var off = 0; off < data.length; off += 16) {
    cipher.processBlock(data, off, out, off);
  }
  return out;
}

Uint8List _pkcs7Pad(Uint8List data) {
  final pad = 16 - (data.length % 16);
  final out = Uint8List(data.length + pad)..setRange(0, data.length, data);
  for (var i = data.length; i < out.length; i++) {
    out[i] = pad;
  }
  return out;
}

Uint8List _pkcs7Unpad(Uint8List data) {
  if (data.isEmpty) return data;
  final pad = data[data.length - 1];
  if (pad < 1 || pad > 16 || pad > data.length) return data;
  return data.sublist(0, data.length - pad);
}

/// Java BigInteger.toByteArray：大端，最高位为 1 时补 0x00
Uint8List _javaBigIntBytes(BigInt n) {
  if (n == BigInt.zero) return Uint8List(0);
  final raw = _bigIntToBytes(n);
  if (raw.isNotEmpty && (raw[0] & 0x80) != 0) {
    return Uint8List.fromList([0, ...raw]);
  }
  return raw;
}

Uint8List _bigIntToBytes(BigInt n) {
  if (n == BigInt.zero) return Uint8List(0);
  final hexStr = n.toRadixString(16);
  final padded = hexStr.length.isOdd ? '0$hexStr' : hexStr;
  return Uint8List.fromList(hex.decode(padded));
}

class CM {
  CM._(this._priv, this._pubBytes, this._iv);

  final BigInt _priv;
  final Uint8List _pubBytes;
  final Uint8List _iv;

  static final Random _rnd = Random.secure();

  factory CM.create() {
    final privBytes = Uint8List.fromList(
      List<int>.generate(32, (_) => _rnd.nextInt(256)),
    );
    final priv = BigInt.parse(hex.encode(privBytes), radix: 16);
    final pub = _g.modPow(priv, _p);
    final iv = Uint8List.fromList(List<int>.generate(16, (_) => _rnd.nextInt(256)));
    return CM._(priv, _javaBigIntBytes(pub), iv);
  }

  /// 请求体里的 "key"：base64(iv || AES-CBC(pkcs7(pub), reqKey, iv))
  String handshake() {
    final ct = _aesCbc(_pkcs7Pad(_pubBytes), _reqKey, _iv, true);
    return base64EncodeBytes(Uint8List.fromList([..._iv, ...ct]));
  }

  /// 解密一章：content = base64(iv || AES-CBC(pt, shared[0..32], iv))
  String decryptChapter(String serverKeyB64, String contentB64) {
    if (serverKeyB64.isEmpty || contentB64.isEmpty) return '';
    final blob = base64DecodeBytes(contentB64);
    if (blob.length <= 16) return '';
    final iv = Uint8List.sublistView(blob, 0, 16);
    final ct = Uint8List.sublistView(blob, 16);
    if (ct.length % 16 != 0) return '';

    final serverKey = BigInt.parse(hex.encode(base64DecodeBytes(serverKeyB64)), radix: 16);
    final shared = serverKey.modPow(_priv, _p);
    final sharedBytes = _bigIntToBytes(shared);
    if (sharedBytes.length < 32) return '';
    final aesKey = Uint8List.sublistView(sharedBytes, 0, 32);

    final pt = _pkcs7Unpad(_aesCbc(ct, aesKey, iv, false));
    return String.fromCharCodes(pt);
  }
}

Uint8List base64DecodeBytes(String s) {
  const chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  final clean = s.replaceAll(RegExp(r'[^A-Za-z0-9+/]'), '');
  final out = <int>[];
  var buffer = 0;
  var bits = 0;
  for (final ch in clean.codeUnits) {
    final v = chars.indexOf(String.fromCharCode(ch));
    if (v < 0) continue;
    buffer = (buffer << 6) | v;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      out.add((buffer >> bits) & 0xFF);
    }
  }
  return Uint8List.fromList(out);
}

String base64EncodeBytes(Uint8List data) {
  const chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  final sb = StringBuffer();
  for (var i = 0; i < data.length; i += 3) {
    final b1 = data[i];
    final b2 = i + 1 < data.length ? data[i + 1] : 0;
    final b3 = i + 2 < data.length ? data[i + 2] : 0;
    final triple = (b1 << 16) | (b2 << 8) | b3;
    sb.write(chars[(triple >> 18) & 0x3F]);
    sb.write(chars[(triple >> 12) & 0x3F]);
    sb.write(i + 1 < data.length ? chars[(triple >> 6) & 0x3F] : '=');
    sb.write(i + 2 < data.length ? chars[triple & 0x3F] : '=');
  }
  return sb.toString();
}
