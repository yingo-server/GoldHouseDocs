import 'dart:async';

import '../core/disk/book_store.dart';
import '../core/net/content_parser.dart';
import '../core/net/fanqie_api.dart';
import '../models/book.dart';
import '../state/shelf_controller.dart';

/// 书籍本地化同步（唯一的数据落地路径）：
///  · 首次点开某本书才触发
///  · 每批 150–300 章（默认 240），流式逐章解析落库
///  · 进度按章回写，100% 才允许阅读
///  · 不阻塞 UI（后台 isolate 级别的异步流）
class BookSync {
  BookSync({
    required BookStore store,
    required FanqieApi api,
    required ShelfController shelf,
  })  : _store = store,
        _api = api,
        _shelf = shelf;

  final BookStore _store;
  final FanqieApi _api;
  final ShelfController _shelf;

  /// 每批章节数（规范区间 150–300）
  int batchSize = 240;

  final Map<String, double> _progress = {};
  final Map<String, bool> _running = {};
  final Map<String, String> _errors = {};

  double progressOf(String bookId) => _progress[bookId] ?? 0;
  bool isRunning(String bookId) => _running[bookId] ?? false;
  String? errorOf(String bookId) => _errors[bookId];
  bool isComplete(String bookId) => (_progress[bookId] ?? 0) >= 1.0;

  /// 确保整本已落地；已完整则直接返回。
  Future<void> ensureBook(Book book) async {
    if (_running[book.id] == true) return;

    final have = await _store.cachedCount(book.id);
    final total = book.totalChapters;
    if (total > 0 && have >= total) {
      _progress[book.id] = 1.0;
      return;
    }

    _running[book.id] = true;
    _errors.remove(book.id);
    _progress[book.id] = total > 0 ? (have / total).clamp(0.0, 0.99) : 0.0;
    _shelf.notifyProgress(book.id, _progress[book.id]!);

    try {
      final cat = await _api.catalog(book.id);
      final cached = await _store.cachedChapters(book.id);
      final haveIds = cached.map((c) => c.itemId).toSet();
      final todo = cat.where((c) => !haveIds.contains(c.itemId)).toList();
      final all = cat.length;
      var done = haveIds.length;

      for (var i = 0; i < todo.length; i += batchSize) {
        final chunk = todo.skip(i).take(batchSize).toList();
        final ids = chunk.map((c) => c.itemId).toList();
        try {
          final contents = await _api.chapters(book.id, ids);
          for (final c in chunk) {
            final raw = contents[c.itemId] ?? '';
            if (raw.isEmpty) continue;
            final text = ContentParser.plain(raw);
            await _store.putChapter(
              book.id,
              Chapter(itemId: c.itemId, title: c.title, index: c.index, content: text),
            );
            done++;
          }
        } catch (e) {
          _errors[book.id] = '$e';
        }
        _progress[book.id] = all == 0 ? 0 : (done / all).clamp(0.0, 1.0);
        _shelf.notifyProgress(book.id, _progress[book.id]!);
        await _shelf.updateCached(book.id, done, total: all, complete: done >= all);
      }

      if (all == 0) {
        _errors[book.id] = '目录为空';
        _progress[book.id] = 0;
      }
    } catch (e) {
      _errors[book.id] = '$e';
    } finally {
      _running[book.id] = false;
      _shelf.notifyProgress(book.id, _progress[book.id] ?? 0);
    }
  }

  /// 检查更新：只补新增章节（增量），不改动已存在章节
  Future<int> checkUpdates(Book book) async {
    final cat = await _api.catalog(book.id);
    final cached = await _store.cachedChapters(book.id);
    final haveIds = cached.map((c) => c.itemId).toSet();
    final missing = cat.where((c) => !haveIds.contains(c.itemId)).toList();
    if (missing.isEmpty) return 0;

    _progress[book.id] = cat.isEmpty ? 0 : (cached.length / cat.length).clamp(0.0, 0.99);
    _running[book.id] = true;
    var done = cached.length;
    try {
      for (var i = 0; i < missing.length; i += batchSize) {
        final chunk = missing.skip(i).take(batchSize).toList();
        final contents = await _api.chapters(book.id, chunk.map((c) => c.itemId).toList());
        for (final c in chunk) {
          final text = contents[c.itemId] ?? '';
          if (text.isEmpty) continue;
          await _store.putChapter(
            book.id,
            Chapter(itemId: c.itemId, title: c.title, index: c.index, content: text),
          );
          done++;
        }
        _progress[book.id] = cat.isEmpty ? 0 : (done / cat.length).clamp(0.0, 1.0);
        _shelf.notifyProgress(book.id, _progress[book.id]!);
      }
      await _shelf.updateCached(book.id, done, total: cat.length, complete: done >= cat.length);
    } finally {
      _running[book.id] = false;
    }
    return missing.length;
  }
}
