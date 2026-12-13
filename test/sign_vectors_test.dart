// 签名原语黄金向量测试：向量来自 Rust 参考实现（testdata/vectors.json），
// 任何字节级偏差都会让 CI 失败。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:original_book/core/net/sign/argus.dart';
import 'package:original_book/core/net/sign/ladon.dart';
import 'package:original_book/core/net/sign/simon.dart';
import 'package:original_book/core/net/sign/sm3.dart';

String hexOf(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();

void main() {
  late Map<String, dynamic> v;
  setUpAll(() {
    final f = File('test/vectors/sign_vectors.json');
    v = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  });

  test('sm3 向量全部匹配', () {
    final sm3 = v['sm3'] as Map<String, dynamic>;
    final inputs = {
      'empty': <int>[],
      'abc': utf8.encode('abc'),
      'zero16': List<int>.filled(16, 0),
      'long': utf8.encode('The quick brown fox jumps over the lazy dog' * 10),
      'query': utf8.encode('aid=1967&app_name=novelapp'),
    };
    for (final e in sm3.entries) {
      final input = inputs[e.key];
      if (input == null) continue;
      expect(hexOf(sm3Hash(Uint8List.fromList(input))), e.value,
          reason: 'sm3(${e.key})');
    }
  });

  test('simon 加密匹配', () {
    final s = v['simon'] as Map<String, dynamic>;
    final pt = (s['pt'] as List).map((e) => int.parse('$e')).toList();
    final k = (s['k'] as List).map((e) => int.parse('$e')).toList();
    final ct = (s['ct'] as List).map((e) => int.parse('$e')).toList();
    expect(simonEnc(pt, k), ct);
  });

  test('ladon 匹配', () {
    final l = v['ladon'] as Map<String, dynamic>;
    final out = ladonEncrypt(
      l['khronos'] as int,
      l['lcId'] as int,
      l['aid'] as int,
      (l['randomBytes'] as List).cast<int>(),
    );
    expect(out, l['result']);
  });

  test('ladonRaw 匹配', () {
    final r = v['ladon_raw'] as Map<String, dynamic>;
    final data = (r['data'] as String);
    final bytes = Uint8List.fromList(
        List.generate(data.length ~/ 2, (i) => int.parse(data.substring(i * 2, i * 2 + 2), radix: 16)));
    final out = ladonEncryptRaw(r['md5'] as String, bytes);
    expect(hexOf(out), r['result']);
  });

  test('argus body/query hash 匹配', () {
    final bh = v['argus_bodyhash'] as Map<String, dynamic>;
    final qh = v['argus_queryhash'] as Map<String, dynamic>;
    expect(hexOf(argusBodyHash('')), bh['null']);
    if (bh['stub'] is String) expect(hexOf(argusBodyHash(bh['stub'])), bh['stub']);
    expect(hexOf(argusQueryHash('')), qh['null']);
    if (qh['query'] is String) expect(hexOf(argusQueryHash(qh['query'])), qh['query']);
  });
}
