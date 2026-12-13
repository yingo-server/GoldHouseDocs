import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/digests/sha1.dart';

/// cached_network_image 默认走 DefaultCacheManager，其磁盘目录 key 为
/// `libCachedImageData`，文件名是 URL 的 SHA-1 十六进制串。
///
/// 这里**只读不写、不下载**：先看约定路径，再在目录内做一次带上限的前缀扫描
/// （兼容个别版本写入方式差异）。扫描不到就返回 false，目录本身不存在返回 null。
Future<(bool?, String)> lookupCoverFile(String url, {String? rootOverride}) async {
  if (url.isEmpty) return (null, '');

  final roots = <Directory>[];
  if (rootOverride != null && rootOverride.isNotEmpty) {
    roots.add(Directory(rootOverride));
  } else {
    try {
      roots.add(await getTemporaryDirectory());
    } catch (_) {}
    try {
      roots.add(await getApplicationCacheDirectory());
    } catch (_) {}
  }
  if (roots.isEmpty) return (null, '');

  final key = sha1Hex(url);

  for (final root in roots) {
    for (final sub in const ['libCachedImageData', 'flutter_cache_manager']) {
      final dir = Directory(p.join(root.path, sub));
      bool exists;
      try {
        exists = await dir.exists();
      } catch (_) {
        exists = false;
      }
      if (!exists) continue;

      final direct = File(p.join(dir.path, key));
      try {
        if (await direct.exists() && await direct.length() > 0) {
          return (true, direct.path);
        }
      } catch (_) {}

      // 兜底：不同版本可能带后缀或放进一级子目录
      var scanned = 0;
      try {
        await for (final e in dir.list(followLinks: false)) {
          if (++scanned > 2000) break;
          if (e is File && p.basename(e.path).startsWith(key)) {
            return (true, e.path);
          }
        }
      } catch (_) {}

      // 目录认识、但确认没有该文件
      return (false, '');
    }
  }
  return (null, '');
}

/// SHA-1(UTF-8(url)) -> 小写十六进制
String sha1Hex(String input) {
  final bytes = Uint8List.fromList(utf8.encode(input));
  final digest = SHA1Digest();
  digest.update(bytes, 0, bytes.length);
  final out = Uint8List(digest.digestSize);
  digest.doFinal(out, 0);
  final sb = StringBuffer();
  for (final b in out) {
    sb.write(b.toRadixString(16).padLeft(2, '0'));
  }
  return sb.toString();
}
