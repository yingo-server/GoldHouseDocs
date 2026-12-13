import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/book.dart';
import 'book_store.dart';

/// 默认实现：hive（web→IndexedDB；移动/桌面→本地文件）。
///
/// 与 SqlBookStore 对齐的 schema：
///   books_box     : id -> Book.toMap()
///   chapters_box  : "<bookId>/<itemId>" -> Chapter.toMap()（额外写入 bookId 便于聚合）
///   covers_box    : bookId -> CoverState.toMap()        （v2 新增）
///   meta_box      : key -> value（profile / schema.ensured / shelf.lastRefreshAt）
///   netlog_box    : 追加写入，超过 500 条裁旧
///
/// 启动性能：books/meta 在 open() 里打开（首帧就要用），
/// chapters/covers/netlog 首次访问再开（懒加载），避免启动时一次性打开 4 个 box。
class HiveBookStore implements BookStore {
  HiveBookStore();

  static const _books = 'books_box';
  static const _chapters = 'chapters_box';
  static const _covers = 'covers_box';
  static const _meta = 'meta_box';
  static const _netlog = 'netlog_box';

  static const String schemaVersion = '2';

  Box? _bookBox;
  Box? _chapterBox;
  Box? _coverBox;
  Box? _metaBox;
  Box? _logBox;

  bool _inited = false;

  @override
  Future<void> open() async {
    await _initHive();
    _bookBox = await _openBox(_books);
    _metaBox = await _openBox(_meta);
    // schema 标记：hive 无列概念，用 meta 记录一次「已按 v2 归一化」，避免重复扫库
    final meta = _metaBox;
    if (meta != null) {
      final v = '${meta.get('schema.ensured') ?? ''}';
      if (v != schemaVersion) {
        await meta.put('schema.ensured', schemaVersion);
      }
    }
  }

  Future<void> _initHive() async {
    if (_inited) return;
    _inited = true;
    if (Hive.isBoxOpen(_books)) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      Hive.init(dir.path);
    } catch (_) {
      await Hive.initFlutter();
    }
  }

  Future<Box?> _openBox(String name) async {
    try {
      if (Hive.isBoxOpen(name)) return Hive.box(name);
      return await Hive.openBox(name);
    } catch (_) {
      return null;
    }
  }

  Future<Box?> _booksBox() async => _bookBox ??= await _openBox(_books);
  Future<Box?> _chaptersBox() async => _chapterBox ??= await _openBox(_chapters);
  Future<Box?> _coversBox() async => _coverBox ??= await _openBox(_covers);
  Future<Box?> _metaBoxOrOpen() async => _metaBox ??= await _openBox(_meta);
  Future<Box?> _logBoxOrOpen() async => _logBox ??= await _openBox(_netlog);

  /// 预热：可选，把章节/封面的 box 提前打开并读一次长度
  @override
  Future<void> warmUp() async {
    try {
      final c = await _chaptersBox();
      if (c == null) return;
      if (c.isEmpty) return; // 读一次 length，让 Hive 建好键索引
    } catch (_) {}
  }

  @override
  Future<List<Book>> allBooks() async {
    final box = await _booksBox();
    if (box == null) return const [];
    final list = <Book>[];
    for (final k in box.keys) {
      final raw = box.get(k);
      if (raw is Map) {
        list.add(Book.fromMap(normalizeBookRow(raw)));
      }
    }
    list.sort((a, b) {
      final x = a.lastReadAt ?? a.addedAt ?? DateTime(1970);
      final y = b.lastReadAt ?? b.addedAt ?? DateTime(1970);
      return y.compareTo(x);
    });
    return list;
  }

  @override
  Future<void> putBook(Book book) async {
    final box = await _booksBox();
    await box?.put(book.id, book.toMap());
  }

  @override
  Future<void> deleteBook(String id) async {
    final box = await _booksBox();
    await box?.delete(id);
    final covers = await _coversBox();
    await covers?.delete(id);
    await dropChapters(id);
  }

  @override
  Future<Chapter?> chapter(String bookId, String itemId) async {
    final box = await _chaptersBox();
    final raw = box?.get('$bookId/$itemId');
    if (raw is! Map) return null;
    return Chapter.fromMap(normalizeChapterRow(raw));
  }

  @override
  Future<void> putChapter(String bookId, Chapter chapter) async {
    final box = await _chaptersBox();
    if (box == null) return;
    final map = <String, dynamic>{
      'itemId': chapter.itemId,
      'bookId': bookId,
      'title': chapter.title,
      'index': chapter.index,
      'content': chapter.content,
      'cachedAt': (chapter.cachedAt ?? DateTime.now()).toIso8601String(),
    };
    await box.put('$bookId/${chapter.itemId}', map);
  }

  Future<List<String>> _chapterKeysOf(Box box, String bookId) async {
    final out = <String>[];
    final prefix = '$bookId/';
    for (final k in box.keys) {
      if ('$k'.startsWith(prefix)) out.add('$k');
    }
    return out;
  }

  @override
  Future<List<Chapter>> cachedChapters(String bookId) async {
    final box = await _chaptersBox();
    if (box == null) return const [];
    final out = <Chapter>[];
    for (final k in await _chapterKeysOf(box, bookId)) {
      final v = box.get(k);
      if (v is Map) out.add(Chapter.fromMap(normalizeChapterRow(v)));
    }
    out.sort((a, b) => a.index.compareTo(b.index));
    return out;
  }

  @override
  Future<int> cachedCount(String bookId) async {
    final box = await _chaptersBox();
    if (box == null) return 0;
    return (await _chapterKeysOf(box, bookId)).length;
  }

  @override
  Future<void> dropChapters(String bookId) async {
    final box = await _chaptersBox();
    if (box == null) return;
    final keys = await _chapterKeysOf(box, bookId);
    if (keys.isEmpty) return;
    await box.deleteAll(keys);
  }

  // ---- 封面索引 ----

  @override
  Future<CoverState?> coverState(String bookId) async {
    final box = await _coversBox();
    final raw = box?.get(bookId);
    if (raw is! Map) return null;
    return CoverState.fromMap(raw);
  }

  @override
  Future<void> putCoverState(CoverState state) async {
    final box = await _coversBox();
    await box?.put(state.bookId, state.toMap());
  }

  @override
  Future<Map<String, CoverState>> allCoverStates() async {
    final box = await _coversBox();
    if (box == null) return const {};
    final out = <String, CoverState>{};
    for (final k in box.keys) {
      final v = box.get(k);
      if (v is Map) out['$k'] = CoverState.fromMap(v);
    }
    return out;
  }

  @override
  Future<void> pruneCoverStates(Set<String> keepBookIds) async {
    final box = await _coversBox();
    if (box == null) return;
    final doomed = <dynamic>[
      for (final k in box.keys)
        if (!keepBookIds.contains('$k')) k,
    ];
    if (doomed.isEmpty) return;
    await box.deleteAll(doomed);
  }

  // ---- meta ----

  @override
  Future<String?> readMeta(String key) async {
    final box = await _metaBoxOrOpen();
    final v = box?.get(key);
    return v == null ? null : '$v';
  }

  @override
  Future<void> writeMeta(String key, String? value) async {
    final box = await _metaBoxOrOpen();
    if (box == null) return;
    if (value == null) {
      await box.delete(key);
    } else {
      await box.put(key, value);
    }
  }

  @override
  Future<Map?> profile() async {
    final box = await _metaBoxOrOpen();
    final v = box?.get('profile');
    return v is Map ? Map<dynamic, dynamic>.from(v) : null;
  }

  @override
  Future<void> saveProfile(Map data) async {
    final box = await _metaBoxOrOpen();
    await box?.put('profile', Map<String, dynamic>.from(data));
  }

  @override
  Future<void> appendNetLog(String line) async {
    final box = await _logBoxOrOpen();
    if (box == null) return;
    await box.add('${DateTime.now().toIso8601String()} $line');
    if (box.length > 500) await box.deleteAt(0);
  }

  @override
  Future<List<String>> readNetLog({int limit = 200}) async {
    final box = await _logBoxOrOpen();
    if (box == null) return const [];
    final v = box.values.map((e) => '$e').toList();
    return v.length <= limit ? v : v.sublist(v.length - limit);
  }

  @override
  Future<LibraryAggregate> aggregate() async {
    final books = await allBooks();
    final box = await _chaptersBox();
    final perBook = <String, int>{};
    var chars = 0;
    var cached = 0;
    if (box != null) {
      var i = 0;
      for (final k in box.keys) {
        final v = box.get(k);
        if (v is Map) {
          final key = '$k';
          final slash = key.indexOf('/');
          final bookId = '${v['bookId'] ?? (slash > 0 ? key.substring(0, slash) : key)}';
          perBook[bookId] = (perBook[bookId] ?? 0) + 1;
          cached++;
          final content = v['content'];
          if (content is String) chars += content.length;
        }
        // 每 200 章让出一次事件循环，大库统计也不卡 UI
        if (++i % 200 == 0) await Future<void>.delayed(Duration.zero);
      }
    }
    var total = 0;
    var complete = 0;
    for (final b in books) {
      total += b.totalChapters;
      if (b.totalChapters > 0 && (perBook[b.id] ?? 0) >= b.totalChapters) complete++;
    }
    return LibraryAggregate(
      books: books.length,
      totalChapters: total,
      cachedChapters: cached,
      completeBooks: complete,
      chars: chars,
    );
  }

  @override
  Future<String> describe() async {
    final b = _bookBox?.isOpen == true ? '${_bookBox!.length}' : '0';
    final c = _chapterBox?.isOpen == true ? '${_chapterBox!.length}' : 'lazy';
    final cv = _coverBox?.isOpen == true ? '${_coverBox!.length}' : 'lazy';
    return 'hive · schema v$schemaVersion · books=$b chapters=$c covers=$cv';
  }
}
