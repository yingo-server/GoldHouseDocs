import 'cover_cache_web.dart' if (dart.library.io) 'cover_cache_io.dart' as impl;

/// 封面缓存「二次索引」探针：只查本地，不发任何网络请求。
///
/// 语义三态（关键：不确定就别写库）：
///   true  → 本地确实有这张封面的文件
///   false → 缓存目录存在，但没有对应文件
///   null  → 无法判定（Web / 没有缓存目录 / 目录结构不认识）
///
/// 上层只把 true/false 写成 CoverState.cached，null 则保留上一次已知状态。
class CoverCacheProbe {
  const CoverCacheProbe() : rootOverride = null;

  /// 仅供测试/自定义
  const CoverCacheProbe.withRoot(this.rootOverride);

  /// 覆盖缓存根目录（null = 由实现自行解析）
  final String? rootOverride;

  Future<CoverLookup> lookup(String url) async {
    if (url.isEmpty) return const CoverLookup(null, '');
    try {
      final r = await impl.lookupCoverFile(url, rootOverride: rootOverride);
      return CoverLookup(r.$1, r.$2);
    } catch (_) {
      return const CoverLookup(null, '');
    }
  }
}

/// 探针结果：命中与否 + 本地路径（路径仅命中时非空）
class CoverLookup {
  const CoverLookup(this.cached, this.path);
  final bool? cached;
  final String path;
}
