// Port of rust/src/sign/ladon.rs — x-ladon, a custom 34-round ARX block cipher
// over u64. Words are Dart `int` in two's complement; `<<`/`+` wrap to 64 bits
// and `>>>` is the logical right shift.
import 'dart:convert' show base64;
import 'dart:typed_data';

import 'package:convert/convert.dart' show hex;
import 'package:crypto/crypto.dart' show md5;

int _rotl64(int v, int n) {
  final k = n & 63;
  if (k == 0) return v;
  return (v << k) | (v >>> (64 - k));
}

int _rotr64(int v, int n) {
  final k = n & 63;
  if (k == 0) return v;
  return (v >>> k) | (v << (64 - k));
}

/// Builds the 288-byte hash table from the 32-char lowercase md5 hex string.
Uint8List ladonExpandHashTable(String md5Hex) {
  final ht = Uint8List(288);
  final bytes = md5Hex.codeUnits;
  final prefixLen = 32 < bytes.length ? 32 : bytes.length;
  for (int i = 0; i < prefixLen; i++) {
    ht[i] = bytes[i];
  }

  int load(int off) {
    var v = 0;
    for (int j = 0; j < 8; j++) {
      v |= ht[off + j] << (j * 8);
    }
    return v;
  }

  final temp = <int>[load(0), load(8), load(16), load(24)];
  var bufB0 = temp[0];
  var bufB8 = temp[1];
  temp.removeRange(0, 2);

  for (int i = 0; i < 34; i++) {
    final x9 = bufB0;
    var x8 = bufB8;

    x8 = _rotr64(x8, 8);
    x8 = x8 + x9;
    x8 ^= i;
    temp.add(x8);

    final rorX9 = _rotl64(x9, 3);
    x8 ^= rorX9;

    for (int j = 0; j < 8; j++) {
      ht[(i + 1) * 8 + j] = (x8 >>> (j * 8)) & 255;
    }

    bufB0 = x8;
    bufB8 = temp[0];
    temp.removeAt(0);
  }
  return ht;
}

Uint8List ladonEncryptBlock(Uint8List ht, List<int> block) {
  var data0 = 0;
  var data1 = 0;
  for (int i = 0; i < 8; i++) {
    data0 |= block[i] << (i * 8);
    data1 |= block[8 + i] << (i * 8);
  }

  for (int i = 0; i < 34; i++) {
    var hash = 0;
    for (int j = 0; j < 8; j++) {
      hash |= ht[i * 8 + j] << (j * 8);
    }
    final rotated = _rotr64(data1, 8);
    final sum = data0 + rotated;
    data1 = hash ^ sum;

    final rotated2 = _rotl64(data0, 3);
    data0 = data1 ^ rotated2;
  }

  final out = Uint8List(16);
  for (int i = 0; i < 8; i++) {
    out[i] = (data0 >>> (i * 8)) & 255;
    out[8 + i] = (data1 >>> (i * 8)) & 255;
  }
  return out;
}

Uint8List ladonEncryptRaw(String md5Hex, List<int> data) {
  final ht = ladonExpandHashTable(md5Hex);

  final size = data.length;
  final newSize = size + (16 - size % 16);
  final padVal = newSize - size;
  final input = Uint8List(newSize);
  for (int i = 0; i < newSize; i++) {
    input[i] = padVal;
  }
  input.setRange(0, size, data);

  final out = <int>[];
  for (int i = 0; i < newSize ~/ 16; i++) {
    out.addAll(ladonEncryptBlock(ht, input.sublist(i * 16, i * 16 + 16)));
  }
  return Uint8List.fromList(out);
}

/// x-ladon value from khronos, lcId, aid and 4 random bytes.
String ladonEncrypt(int khronos, int lcId, int aid, List<int> randomBytes) {
  final data = '$khronos-$lcId-$aid';

  final keygen = <int>[...randomBytes, ...aid.toString().codeUnits];
  final md5Hex = hex.encode(md5.convert(keygen).bytes);

  final encrypted = ladonEncryptRaw(md5Hex, data.codeUnits);
  final out = <int>[...randomBytes, ...encrypted];
  return base64.encode(out);
}
