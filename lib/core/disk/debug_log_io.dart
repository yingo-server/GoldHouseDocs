
import 'dart:io';

/// 调试日志：写到 App 外部私有目录，`adb`/Shizuku 可直接读取。
/// /storage/emulated/0/Android/data/com.yingo.original_book/files/ob.log
Future<void> debugLog(String line) async {
  try {
    final dir = Directory('/storage/emulated/0/Android/data/com.yingo.original_book/files');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final f = File('${dir.path}/ob.log');
    final ts = DateTime.now().toIso8601String();
    await f.writeAsString('$ts $line\n', mode: FileMode.append, flush: true);
  } catch (_) {}
}
