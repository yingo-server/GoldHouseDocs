import '../../models/book.dart';

/// 封面缓存索引的一条记录。
///
/// 为什么不直接加字段到 Book：Book 是纯数据模型（lib/models 不在本次重构范围），
/// 且老库里的 books 表可能只有旧列。用独立二级索引（SQL: covers 表 / Hive: covers_box）
/// 记录「某个 bookId 的封面 URL 在本地是否可用、最近一次校验是什么时候」，
/// 读不到就当作「未知」，绝不因此丢弃或覆盖 Book 本体。
class CoverState {
  const CoverState({
    required this.bookId,
    this.url = '',
    this.path = '',
    this.cached = false,
    this.checkedAt,
    this.verifiedAt,
  });

  final String bookId;

  /// 索引时的封面地址；与 Book.cover 不一致说明索引过期（封面换过）
  final String url;

  /// 本地缓存文件路径（探明时写入，探不到就留空）
  final String path;

  /// 最近一次校验时，本地是否可用
  final bool cached;

  /// 最近一次校验时间（无论命中与否）
  final DateTime? checkedAt;

  /// 最近一次「确认可用」的时间
  final DateTime? verifiedAt;

  CoverState copyWith({
    String? url,
    String? path,
    bool? cached,
    DateTime? checkedAt,
    DateTime? verifiedAt,
  }) =>
      CoverState(
        bookId: bookId,
        url: url ?? this.url,
        path: path ?? this.path,
        cached: cached ?? this.cached,
        checkedAt: checkedAt ?? this.checkedAt,
        verifiedAt: verifiedAt ?? this.verifiedAt,
      );

  Map<String, Object?> toMap() => {
        'bookId': bookId,
        'url': url,
        'path': path,
        'cached': cached ? 1 : 0,
        'checkedAt': checkedAt?.toIso8601String(),
        'verifiedAt': verifiedAt?.toIso8601String(),
      };

  static CoverState fromMap(Map<dynamic, dynamic> m) => CoverState(
        bookId: '${m['bookId'] ?? ''}',
        url: '${m['url'] ?? ''}',
        path: '${m['path'] ?? ''}',
        cached: asBool(m['cached']),
        checkedAt: DateTime.tryParse('${m['checkedAt'] ?? ''}'),
        verifiedAt: DateTime.tryParse('${m['verifiedAt'] ?? ''}'),
      );
}

/// 统计口径的聚合结果（一次扫库得出，避免 UI 层逐本 await 造成卡顿）。
class LibraryAggregate {
  const LibraryAggregate({
    this.books = 0,
    this.totalChapters = 0,
    this.cachedChapters = 0,
    this.completeBooks = 0,
    this.chars = 0,
  });

  /// 书籍数
  final int books;

  /// 远端目录声明的总章节数（Book.totalChapters 之和）
  final int totalChapters;

  /// 实际落库的章节行数（不是 Book.cachedChapters 缓存列）
  final int cachedChapters;

  /// 已完成全本：totalChapters > 0 且已落库章节数 >= totalChapters
  final int completeBooks;

  /// 正文字数（按 UTF-16 code unit 计；中文 BMP 字符 1 个 code unit ≈ 1 字）
  final int chars;

  /// 估算占用：正文按 UTF-8 中文 3 字节，另加每本书约 0.5KB 元数据/索引开销
  int get estimatedBytes => chars * 3 + books * 512;

  double get coverage => totalChapters <= 0
      ? 0.0
      : (cachedChapters / totalChapters).clamp(0.0, 1.0).toDouble();
}

/// 磁盘层抽象：上层（后台逻辑）只依赖此接口，不关心底层实现。
/// 设计上允许按平台/架构替换：hive(全平台) / sqflite(Android) / sqlite3-ffi(桌面) / IndexedDB(Web)。
///
/// 表结构契约（三种实现必须一致）：
///   books(id, title, author, cover, abstract, lastChapter, wordCount,
///         cachedChapters, totalChapters, addedAt, lastReadAt, progress, offlineComplete)
///   chapters(bookId, itemId, title, idx, content, cachedAt)  PK(bookId,itemId) + INDEX(bookId,idx)
///   covers(bookId, url, path, cached, checkedAt, verifiedAt) PK(bookId)
///   meta(k, v)  PK(k)
///   netlog(id, line)
abstract class BookStore {
  Future<void> open();

  /// 预热（可选）：把热路径需要的东西提前摊平，别在首帧做。
  /// 默认空实现，实现方按需覆盖。
  Future<void> warmUp() async {}

  Future<List<Book>> allBooks();
  Future<void> putBook(Book book);
  Future<void> deleteBook(String id);

  Future<Chapter?> chapter(String bookId, String itemId);
  Future<void> putChapter(String bookId, Chapter chapter);
  Future<List<Chapter>> cachedChapters(String bookId);
  Future<int> cachedCount(String bookId);
  Future<void> dropChapters(String bookId);

  Future<Map?> profile();
  Future<void> saveProfile(Map data);

  Future<void> appendNetLog(String line);
  Future<List<String>> readNetLog({int limit = 200});

  Future<String> describe();

  // ---- 封面缓存索引（新增，带默认实现 → 旧实现不实现也能跑） ----

  Future<CoverState?> coverState(String bookId) async => null;
  Future<void> putCoverState(CoverState state) async {}
  Future<Map<String, CoverState>> allCoverStates() async => const {};
  Future<void> pruneCoverStates(Set<String> keepBookIds) async {}

  // ---- 通用 meta（新增）----
  // 用于跨启动保存 lastRefreshAt / 迁移标记等，避免污染 profile（profile 只放账号与皮肤）。

  Future<String?> readMeta(String key) async => null;
  Future<void> writeMeta(String key, String? value) async {}

  // ---- 统计聚合（默认逐本读，实现方应覆盖成一次扫库）----

  Future<LibraryAggregate> aggregate() async {
    final books = await allBooks();
    var cached = 0;
    var chars = 0;
    var complete = 0;
    var total = 0;
    for (var i = 0; i < books.length; i++) {
      final b = books[i];
      total += b.totalChapters;
      final list = await cachedChapters(b.id);
      cached += list.length;
      for (final c in list) {
        chars += c.content.length;
      }
      if (b.totalChapters > 0 && list.length >= b.totalChapters) complete++;
      if (i % 4 == 3) {
        // 分帧：不让一次统计把 UI 线程占满
        await Future<void>.delayed(Duration.zero);
      }
    }
    return LibraryAggregate(
      books: books.length,
      totalChapters: total,
      cachedChapters: cached,
      completeBooks: complete,
      chars: chars,
    );
  }
}

// ---------------------------------------------------------------------------
// 行 → 模型 的容错归一化
//
// 老库的坑：SQLite 里 BOOL 存成 INTEGER(0/1)，Hive 里老版本可能把数字存成 double，
// 而 Book.fromMap 用的是 `as int` / `as bool` 硬转 —— 一旦类型不符直接抛
// TypeError，整本书架都读不出来。所有实现读库前都必须先过这里。
// ---------------------------------------------------------------------------

int asInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is bool) return v ? 1 : 0;
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt() ?? fallback;
  return fallback;
}

double asDouble(Object? v, [double fallback = 0.0]) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

bool asBool(Object? v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0' || s.isEmpty) return false;
  }
  return fallback;
}

String asText(Object? v) {
  if (v == null) return '';
  if (v is String) return v == 'null' ? '' : v;
  return '$v';
}

DateTime? asDate(Object? v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  if (v is int) {
    // 兼容毫秒/秒时间戳
    final ms = v > 100000000000 ? v : v * 1000;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }
  final s = '$v';
  if (s.isEmpty || s == 'null') return null;
  return DateTime.tryParse(s);
}

/// 把任一实现读出的 books 行归一化成 Book.fromMap 一定吃得下的类型。
Map<String, Object?> normalizeBookRow(Map<dynamic, dynamic> row) => {
      'id': asText(row['id']),
      'title': asText(row['title']),
      'author': asText(row['author']),
      'cover': asText(row['cover']),
      'abstract': asText(row['abstract']),
      'lastChapter': asText(row['lastChapter']),
      'wordCount': asInt(row['wordCount']),
      'cachedChapters': asInt(row['cachedChapters']),
      'totalChapters': asInt(row['totalChapters']),
      'addedAt': asDate(row['addedAt'])?.toIso8601String(),
      'lastReadAt': asDate(row['lastReadAt'])?.toIso8601String(),
      'progress': asDouble(row['progress']),
      'offlineComplete': asBool(row['offlineComplete']),
    };

/// 章节行归一化（idx / 时间戳容错）
Map<String, Object?> normalizeChapterRow(Map<dynamic, dynamic> row) => {
      'itemId': asText(row['itemId']),
      'title': asText(row['title']),
      'index': asInt(row['idx'] ?? row['index']),
      'content': asText(row['content']),
      'cachedAt': asDate(row['cachedAt'])?.toIso8601String(),
    };
