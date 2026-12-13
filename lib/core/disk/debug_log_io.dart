
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 调试日志：logcat（tag=flutter）+ App 外部私有目录文件，双通道。
Future<void> debugLog(String line) async {
  // 1) logcat：release 也能看到
  // ignore: avoid_print
  print('[ob] $line');

  // 2) 文件：/storage/emulated/0/Android/data/<pkg>/files/ob.log
  try {
    Directory? dir;
    try {
      dir = await getExternalStorageDirectory();
    } catch (_) {
      dir = null;
    }
    if (dir == null) return;
    final f = File('${dir.path}/ob.log');
    final ts = DateTime.now().toIso8601String();
    await f.writeAsString('$ts $line\n', mode: FileMode.append, flush: true);
  } catch (_) {}
}
