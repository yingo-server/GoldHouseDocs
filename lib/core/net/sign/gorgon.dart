// Port of rust/src/sign/gorgon.rs — x-gorgon 8404 scheme (legacy/dead for the
// current upstream, kept for device registration probes).
import 'dart:convert' show utf8;
import 'dart:math' show Random;

import 'package:convert/convert.dart' show hex;
import 'package:crypto/crypto.dart' show md5;

/// Builds the hex-encoded x-gorgon header for [param] (usually the raw query).
String generateXGorgon(String param) {
  final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final t = ts & 0xFFFFFFFF;
  final timeBytes = <int>[
    (t >>> 24) & 0xFF,
    (t >>> 16) & 0xFF,
    (t >>> 8) & 0xFF,
    t & 0xFF,
  ];

  final sum = md5.convert(utf8.encode(param)).bytes;
  final md5Prefix = sum.sublist(0, 4);

  final data = <int>[
    ...md5Prefix,
    0,
    0,
    0,
    0,
    0,
    1,
    7,
    4,
    ...timeBytes,
  ];

  final table = List<int>.generate(256, (i) => i);

  final r = Random();
  final rnd = <int>[r.nextInt(256), r.nextInt(256)];
  final r1 = rnd[0];
  final r2 = rnd[1];
  final key = <int>[74, 0, 22, r2, 71, 108, 0, r1];

  var j = 0;
  for (int i = 0; i < 256; i++) {
    j = (j + table[i] + key[i & 7]) & 0xFFFFFFFF;
    j &= 255;
    table[i] = table[j];
  }

  final dlen = data.length;
  var k = 0;
  for (int i = 1; i <= dlen; i++) {
    final idx = (((((i - 1) ^ 1) + ((i - 1) & 1)) << 1) & 255);
    final tableVal = table[idx];
    final xorVal = k ^ tableVal;
    k = (((k | tableVal) << 1) - xorVal) & 0xFFFFFFFF;

    final idx2 = k & 255;
    final tableVal2 = table[idx2];
    table[idx] = tableVal2;
    table[idx2] = tableVal2;

    final encIdx = ((tableVal2 | tableVal2) + (tableVal2 & tableVal2)) & 255;
    data[i - 1] = (data[i - 1] ^ table[encIdx]) & 0xFF;
  }

  const int w2 = 0xFFFFFFAA;
  const int w3 = 85;
  const int w4 = 51;
  final lenInv = (~dlen) & 0xFFFFFFFF;

  for (int i = 1; i <= dlen; i++) {
    var val = data[i - 1];

    val = ((val >> 4) & 15) | ((val & 15) << 4);
    data[i - 1] = val & 255;

    if (i == dlen) {
      data[i - 1] = (val ^ data[0]) & 0xFF;
    } else {
      final next = data[i];
      data[i - 1] = ((val | next) - (val & next)) & 0xFF;
    }

    var v = data[i - 1];

    final t1 = w2 & (v << 1);
    final t2 = w3 & (v >> 1);
    v = t1 | t2;

    final t3 = v << 2;
    final t4 = w4 & (v >> 2);
    var mix = (t3 & 0xFFFFFFCF) | t4;

    final high = (mix >> 4) & 15;
    final low = mix & 268435455;
    mix = (low << 4) | high;

    val = mix ^ lenInv;
    data[i - 1] = val & 255;
  }

  final out = <int>[132, 4, rnd[0], rnd[1], 0, 0, ...data];
  return hex.encode(out);
}
