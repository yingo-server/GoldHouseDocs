/// Web 端没有可枚举的磁盘缓存目录（IndexedDB 不暴露文件路径），一律「无法判定」。
Future<(bool?, String)> lookupCoverFile(String url, {String? rootOverride}) async =>
    (null, '');
