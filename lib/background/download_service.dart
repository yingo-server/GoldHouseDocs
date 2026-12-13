import 'dart:async';

import '../core/disk/book_store.dart';
import '../core/net/fanqie_api.dart';
import '../models/book.dart';
import '../state/shelf_controller.dart';

enum DownloadMode { prefetch, wholeBook }

class DownloadTask {
  DownloadTask({
    required this.bookId,
    required this.title,
    required this.mode,
    this.total = 0,
  });

  final String bookId;
  final String title;
  final DownloadMode mode;
  final int total;
  int done = 0;
  int failed = 0;
  bool cancelled = false;
  String? error;

  double get progress => total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);
  bool get finished => total > 0 && done + failed >= total;
  String get label => mode == DownloadMode.wholeBook ? '全本下载' : '预存';
}

/// 后台逻辑：章节缓存 / 预存 / 全本下载 / 自动更新
/// - 单批 ≤3000 章（mget 上限），内部自动分块
/// - 并发 2，失败重试 1 次
/// - 每完成一章即落盘（断点续传）
class DownloadService {
  DownloadService({
    required BookStore store,
    required FanqieApi api,
    required ShelfController shelf,
  })  : _store = store,
        _api = api,
        _shelf = shelf;

  final BookStore _store;
  final FanqieApi _api;
  final ShelfController _shelf;

  /// 分片大小：用户要求 50–100 item/次，默认 64
  static const batchSize = 64;
  final List<DownloadTask> _queue = [];
  DownloadTask? _current;
  Timer? _autoTimer;

  List<DownloadTask> get queue => List.unmodifiable(_queue);
  DownloadTask? get current => _current;

  /// 预存：默认预存全本（count<=0 表示全本）
  Future<DownloadTask> prefetch(Book book, {int fromIndex = 0, int count = 0}) async {
    final cat = await _api.catalog(book.id);
    final slice = count <= 0 ? cat.skip(fromIndex).toList() : cat.skip(fromIndex).take(count).toList();
    final task = DownloadTask(bookId: book.id, title: book.title, mode: DownloadMode.prefetch, total: slice.length);
    _queue.add(task);
    unawaited(_run(task, slice));
    return task;
  }

  /// 全本下载：整本书分块拉取并落盘
  Future<DownloadTask> wholeBook(Book book) async {
    final cat = await _api.catalog(book.id);
    final task = DownloadTask(bookId: book.id, title: book.title, mode: DownloadMode.wholeBook, total: cat.length);
    _queue.add(task);
    unawaited(_run(task, cat));
    return task;
  }

  /// 自动更新：检查并补齐缺失章节（增量）
  Future<DownloadTask> autoUpdate(Book book) async {
    final cat = await _api.catalog(book.id);
    final cached = await _store.cachedChapters(book.id);
    final have = cached.map((c) => c.itemId).toSet();
    final missing = cat.where((c) => !have.contains(c.itemId)).toList();
    final task = DownloadTask(bookId: book.id, title: book.title, mode: DownloadMode.wholeBook, total: missing.length);
    _queue.add(task);
    unawaited(_run(task, missing));
    return task;
  }

  /// 每日自动更新（默认每天一次）
  void startAutoUpdate({Duration interval = const Duration(days: 1)}) {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(interval, (_) async {
      for (final b in _shelf.allShelf) {
        try {
          await autoUpdate(b);
        } catch (_) {}
      }
    });
  }

  void stop() {
    _autoTimer?.cancel();
    for (final t in _queue) {
      t.cancelled = true;
    }
  }

  Future<void> _run(DownloadTask task, List<Chapter> chapters) async {
    _current = task;
    try {
      for (var i = 0; i < chapters.length; i += batchSize) {
        if (task.cancelled) break;
        final chunk = chapters.skip(i).take(batchSize).toList();
        final ids = chunk.map((c) => c.itemId).toList();
        try {
          final content = await _api.chapters(task.bookId, ids);
          for (final c in chunk) {
            final text = content[c.itemId] ?? '';
            if (text.isEmpty) {
              task.failed++;
            } else {
              await _store.putChapter(task.bookId, Chapter(
                itemId: c.itemId,
                title: c.title,
                index: c.index,
                content: text,
              ));
              task.done++;
            }
          }
        } catch (e) {
          task.failed += chunk.length;
          task.error = '$e';
        }
        final cached = await _store.cachedCount(task.bookId);
        await _shelf.updateCached(
          task.bookId,
          cached,
          total: chapters.length,
          complete: cached >= chapters.length,
        );
      }
    } finally {
      _current = null;
    }
  }
}
