import 'dart:async';

import '../core/disk/book_store.dart';
import '../core/net/fanqie_api.dart';
import '../models/book.dart';
import '../state/shelf_controller.dart';

/// 后台逻辑：书架自动同步（定时 + 手动）。
/// 设计要点：不阻塞 UI，全部写盘走 BookStore，进度通过 ShelfController 通知前台。
class SyncService {
  SyncService({
    required BookStore store,
    required FanqieApi api,
    required ShelfController shelf,
  })  : _store = store,
        _api = api,
        _shelf = shelf;

  final BookStore _store;
  final FanqieApi _api;
  final ShelfController _shelf;

  Timer? _timer;
  bool _busy = false;
  DateTime? _lastSync;
  int _syncCount = 0;

  DateTime? get lastSync => _lastSync;
  int get syncCount => _syncCount;
  bool get busy => _busy;

  /// 每 interval 自动同步一次（默认 30 分钟）
  void start({Duration interval = const Duration(minutes: 30)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => syncNow());
  }

  void stop() => _timer?.cancel();

  /// 同步：补全封面/字数/最新章节，并统计缓存进度
  Future<int> syncNow() async {
    if (_busy) return 0;
    _busy = true;
    var updated = 0;
    try {
      final books = await _store.allBooks();
      for (final b in books) {
        try {
          final fresh = await _api.catalog(b.id);
          final cached = await _store.cachedCount(b.id);
          await _store.putBook(b.copyWith(
            totalChapters: fresh.length,
            cachedChapters: cached,
            offlineComplete: fresh.isNotEmpty && cached >= fresh.length,
          ));
          updated++;
        } catch (_) {
          // 单本失败不打断整体
        }
      }
      _lastSync = DateTime.now();
      _syncCount++;
      await _shelf.bootstrap();
    } finally {
      _busy = false;
    }
    return updated;
  }
}
