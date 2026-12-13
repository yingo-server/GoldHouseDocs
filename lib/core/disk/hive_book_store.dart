import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/book.dart';
import 'book_store.dart';

/// 默认实现：hive（web→IndexedDB；移动/桌面→本地文件）。
class HiveBookStore implements BookStore {
  HiveBookStore();

  static const _books = 'books_box';
  static const _chapters = 'chapters_box';
  static const _meta = 'meta_box';
  static const _netlog = 'netlog_box';

  Box? _bookBox;
  Box? _chapterBox;
  Box? _metaBox;
  Box? _logBox;

  @override
  Future<void> open() async {
    if (!Hive.isBoxOpen(_books)) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        Hive.init(dir.path);
      } catch (_) {
        await Hive.initFlutter();
      }
    }
    _bookBox = Hive.isBoxOpen(_books) ? Hive.box(_books) : await Hive.openBox(_books);
    _chapterBox ??= await Hive.openBox(_chapters);
    _metaBox ??= await Hive.openBox(_meta);
    _logBox ??= await Hive.openBox(_netlog);
  }

  @override
  Future<List<Book>> allBooks() async {
    final box = _bookBox;
    if (box == null) return const [];
    final list = box.values
        .map((e) => Book.fromMap(Map<dynamic, dynamic>.from(e as Map)))
        .toList();
    list.sort((a, b) {
      final x = a.lastReadAt ?? a.addedAt ?? DateTime(1970);
      final y = b.lastReadAt ?? b.addedAt ?? DateTime(1970);
      return y.compareTo(x);
    });
    return list;
  }

  @override
  Future<void> putBook(Book book) async {
    await _bookBox?.put(book.id, book.toMap());
  }

  @override
  Future<void> deleteBook(String id) async {
    await _bookBox?.delete(id);
    await dropChapters(id);
  }

  @override
  Future<Chapter?> chapter(String bookId, String itemId) async {
    final raw = _chapterBox?.get('$bookId/$itemId');
    if (raw == null) return null;
    return Chapter.fromMap(Map<dynamic, dynamic>.from(raw as Map));
  }

  @override
  Future<void> putChapter(String bookId, Chapter chapter) async {
    final c = Chapter(
      itemId: chapter.itemId,
      title: chapter.title,
      index: chapter.index,
      content: chapter.content,
      cachedAt: DateTime.now(),
    );
    await _chapterBox?.put('$bookId/${chapter.itemId}', c.toMap());
  }

  @override
  Future<List<Chapter>> cachedChapters(String bookId) async {
    final box = _chapterBox;
    if (box == null) return const [];
    final out = <Chapter>[];
    for (final k in box.keys) {
      if ('$k'.startsWith('$bookId/')) {
        final v = box.get(k);
        if (v is Map) out.add(Chapter.fromMap(Map<dynamic, dynamic>.from(v)));
      }
    }
    out.sort((a, b) => a.index.compareTo(b.index));
    return out;
  }

  @override
  Future<int> cachedCount(String bookId) async => (await cachedChapters(bookId)).length;

  @override
  Future<void> dropChapters(String bookId) async {
    final box = _chapterBox;
    if (box == null) return;
    final keys = box.keys.where((k) => '$k'.startsWith('$bookId/')).toList();
    await box.deleteAll(keys);
  }

  @override
  Future<Map?> profile() async {
    final v = _metaBox?.get('profile');
    return v is Map ? Map<dynamic, dynamic>.from(v) : null;
  }

  @override
  Future<void> saveProfile(Map data) async {
    await _metaBox?.put('profile', data);
  }

  @override
  Future<void> appendNetLog(String line) async {
    final box = _logBox;
    if (box == null) return;
    await box.add('${DateTime.now().toIso8601String()} $line');
    if (box.length > 500) await box.deleteAt(0);
  }

  @override
  Future<List<String>> readNetLog({int limit = 200}) async {
    final box = _logBox;
    if (box == null) return const [];
    final v = box.values.map((e) => '$e').toList();
    return v.length <= limit ? v : v.sublist(v.length - limit);
  }

  @override
  Future<String> describe() async =>
      'hive · books=${_bookBox?.length ?? 0} chapters=${_chapterBox?.length ?? 0}';
}
