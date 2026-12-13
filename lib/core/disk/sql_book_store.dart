import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';

import '../../models/book.dart';
import 'book_store.dart';

/// 真分库的 SQL 实现：Android/iOS 用 sqflite，Windows/Linux/macOS 用 sqflite_common_ffi。
/// 同一套表结构，同一套 BookStore 语义。
///
/// 兼容策略（老数据不丢、缺字段不崩）：
///   · schema v2 在 v1 基础上**只加不删**：covers 表 + books/chapters 缺失列补齐
///   · onCreate / onUpgrade 建全量 schema（全部 IF NOT EXISTS）
///   · onOpen 再做一次「补列」兜底（老库可能被别人用别的版本升过 version，却少列）
///   · 读出来的每一行先 normalizeBookRow/normalizeChapterRow 再进模型，
///     避免 SQLite 把 BOOL 存成 INTEGER 后 `as bool` 直接抛 TypeError
class SqlBookStore implements BookStore {
  SqlBookStore({required DatabaseFactory factory, required String fileName})
      : _factory = factory,
        _fileName = fileName;

  final DatabaseFactory _factory;
  final String _fileName;
  Database? _db;

  /// 当前 schema 版本（v1: books/chapters/meta/netlog；v2: + covers + 索引）
  static const int schemaVersion = 2;

  /// 与 Hive 实现保持一致的列集合
  static const _schema = <String>[
    "CREATE TABLE IF NOT EXISTS books("
        "id TEXT PRIMARY KEY, title TEXT, author TEXT, cover TEXT, abstract TEXT,"
        "lastChapter TEXT, wordCount INTEGER, cachedChapters INTEGER, totalChapters INTEGER,"
        "addedAt TEXT, lastReadAt TEXT, progress REAL, offlineComplete INTEGER)",
    "CREATE TABLE IF NOT EXISTS chapters("
        "bookId TEXT, itemId TEXT, title TEXT, idx INTEGER, content TEXT, cachedAt TEXT,"
        "PRIMARY KEY(bookId, itemId))",
    // v2：封面本地可用状态的二级索引（Book 模型不需要改）
    "CREATE TABLE IF NOT EXISTS covers("
        "bookId TEXT PRIMARY KEY, url TEXT, path TEXT, cached INTEGER,"
        "checkedAt TEXT, verifiedAt TEXT)",
    "CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY, v TEXT)",
    "CREATE TABLE IF NOT EXISTS netlog(id INTEGER PRIMARY KEY AUTOINCREMENT, line TEXT)",
    // 目录/章节读取主索引：按书 + idx 排序
    "CREATE INDEX IF NOT EXISTS idx_chapters_book_idx ON chapters(bookId, idx)",
    // 统计/计数用：只按 bookId
    "CREATE INDEX IF NOT EXISTS idx_chapters_book ON chapters(bookId)",
  ];

  /// books 期望列（老库缺列时 ALTER 补齐）
  static const _bookColumns = <String, String>{
    'title': 'TEXT',
    'author': 'TEXT',
    'cover': 'TEXT',
    'abstract': 'TEXT',
    'lastChapter': 'TEXT',
    'wordCount': 'INTEGER',
    'cachedChapters': 'INTEGER',
    'totalChapters': 'INTEGER',
    'addedAt': 'TEXT',
    'lastReadAt': 'TEXT',
    'progress': 'REAL',
    'offlineComplete': 'INTEGER',
  };

  static const _chapterColumns = <String, String>{
    'title': 'TEXT',
    'idx': 'INTEGER',
    'content': 'TEXT',
    'cachedAt': 'TEXT',
  };

  @override
  Future<void> open() async {
    if (_db != null) return;
    final dir = await _factory.getDatabasesPath();
    _db = await _factory.openDatabase(
      p.join(dir, _fileName),
      options: OpenDatabaseOptions(
        version: schemaVersion,
        readOnly: false,
        singleInstance: true,
        onConfigure: (db) async {
          // 写放大与启动锁：WAL 显著降低「书架写 + 目录批量写」互相阻塞
          try {
            await db.rawQuery('PRAGMA journal_mode=WAL');
          } catch (_) {}
          try {
            await db.execute('PRAGMA synchronous=NORMAL');
          } catch (_) {}
          try {
            await db.execute('PRAGMA foreign_keys=OFF');
          } catch (_) {}
        },
        onCreate: (db, version) async {
          await _createAll(db);
        },
        onUpgrade: (db, from, to) async {
          // v1 -> v2（以及任意更早版本）：只加表/加列/加索引，不重建不删数据
          await _createAll(db);
        },
        onDowngrade: (db, from, to) async {
          // 旧版 App 覆盖安装（库版本更高）时也不许崩：按「只加不删」处理
          await _createAll(db);
        },
        onOpen: (db) async {
          // 兜底：某些老库被别人改过 version 却没跑升级（或升级中断）
          final ensured = await _metaGet(db, 'schema.ensured');
          if (ensured != '$schemaVersion') {
            await _createAll(db);
            await _metaSet(db, 'schema.ensured', '$schemaVersion');
          }
        },
      ),
    );
  }

  Future<void> _createAll(Database db) async {
    for (final sql in _schema) {
      try {
        await db.execute(sql);
      } catch (_) {
        // 建表/建索引失败不阻断启动：下面的补列还会兜一次
      }
    }
    await _ensureColumns(db, 'books', _bookColumns);
    await _ensureColumns(db, 'chapters', _chapterColumns);
  }

  /// 缺列就 ALTER TABLE 补上（SQLite 不支持 IF NOT EXISTS 加列，只能先查 PRAGMA）
  Future<void> _ensureColumns(
      Database db, String table, Map<String, String> columns) async {
    try {
      final info = await db.rawQuery('PRAGMA table_info($table)');
      if (info.isEmpty) return; // 表都不存在，交给建表逻辑
      final have = <String>{for (final r in info) '${r['name']}'};
      for (final entry in columns.entries) {
        if (have.contains(entry.key)) continue;
        try {
          await db.execute(
              'ALTER TABLE $table ADD COLUMN ${entry.key} ${entry.value}');
        } catch (_) {}
      }
    } catch (_) {}
  }

  Database get _d {
    final db = _db;
    if (db == null) {
      throw StateError('SqlBookStore.open() 尚未完成');
    }
    return db;
  }

  @override
  Future<void> warmUp() async {
    // 预热：把索引页和章节计数缓存读一遍，首帧滚动书架时不用再等磁盘
    try {
      await _d.rawQuery('PRAGMA optimize');
      await _d.rawQuery('SELECT COUNT(*) FROM chapters');
    } catch (_) {}
  }

  @override
  Future<List<Book>> allBooks() async {
    final rows = await _d.query('books', orderBy: 'COALESCE(lastReadAt, addedAt) DESC');
    return rows.map((r) => Book.fromMap(normalizeBookRow(r))).toList();
  }

  @override
  Future<void> putBook(Book b) async {
    final map = Map<String, Object?>.from(b.toMap());
    map['offlineComplete'] = b.offlineComplete ? 1 : 0;
    map['addedAt'] = b.addedAt?.toIso8601String();
    map['lastReadAt'] = b.lastReadAt?.toIso8601String();
    await _d.insert('books', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteBook(String id) async {
    await _d.delete('books', where: 'id = ?', whereArgs: [id]);
    await _d.delete('covers', where: 'bookId = ?', whereArgs: [id]);
    await dropChapters(id);
  }

  @override
  Future<Chapter?> chapter(String bookId, String itemId) async {
    final rows = await _d.query('chapters',
        where: 'bookId = ? AND itemId = ?', whereArgs: [bookId, itemId], limit: 1);
    if (rows.isEmpty) return null;
    return Chapter.fromMap(normalizeChapterRow(rows.first));
  }

  @override
  Future<void> putChapter(String bookId, Chapter c) async {
    await _d.insert(
      'chapters',
      {
        'bookId': bookId,
        'itemId': c.itemId,
        'title': c.title,
        'idx': c.index,
        'content': c.content,
        'cachedAt': (c.cachedAt ?? DateTime.now()).toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<Chapter>> cachedChapters(String bookId) async {
    final rows = await _d.query('chapters',
        where: 'bookId = ?', whereArgs: [bookId], orderBy: 'idx ASC');
    return rows.map((r) => Chapter.fromMap(normalizeChapterRow(r))).toList();
  }

  @override
  Future<int> cachedCount(String bookId) async {
    final r = await _d.rawQuery(
        'SELECT COUNT(*) AS c FROM chapters WHERE bookId = ?', [bookId]);
    return asInt(r.isEmpty ? null : r.first['c']);
  }

  @override
  Future<void> dropChapters(String bookId) async {
    await _d.delete('chapters', where: 'bookId = ?', whereArgs: [bookId]);
  }

  // ---- 封面索引 ----

  @override
  Future<CoverState?> coverState(String bookId) async {
    final rows = await _d.query('covers',
        where: 'bookId = ?', whereArgs: [bookId], limit: 1);
    if (rows.isEmpty) return null;
    return CoverState.fromMap(rows.first);
  }

  @override
  Future<void> putCoverState(CoverState state) async {
    await _d.insert('covers', state.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Map<String, CoverState>> allCoverStates() async {
    final rows = await _d.query('covers');
    return {
      for (final r in rows)
        '${r['bookId']}': CoverState.fromMap(r),
    };
  }

  @override
  Future<void> pruneCoverStates(Set<String> keepBookIds) async {
    // 先算出该删的 id，再按块 DELETE ... IN (?,?,...)，避免 NOT IN 分块互相误删
    final rows = await _d.query('covers', columns: ['bookId']);
    final doomed = <String>[
      for (final r in rows)
        if (!keepBookIds.contains('${r['bookId']}')) '${r['bookId']}',
    ];
    if (doomed.isEmpty) return;
    const chunk = 200;
    for (var i = 0; i < doomed.length; i += chunk) {
      final part = doomed.sublist(
          i, (i + chunk) > doomed.length ? doomed.length : i + chunk);
      final ph = List<String>.filled(part.length, '?').join(',');
      await _d.delete('covers', where: 'bookId IN ($ph)', whereArgs: part);
    }
  }

  // ---- meta ----

  @override
  Future<String?> readMeta(String key) async => _metaGet(_d, key);

  @override
  Future<void> writeMeta(String key, String? value) async =>
      _metaSet(_d, key, value);

  Future<String?> _metaGet(Database db, String key) async {
    try {
      final rows =
          await db.query('meta', where: 'k = ?', whereArgs: [key], limit: 1);
      if (rows.isEmpty) return null;
      return rows.first['v'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> _metaSet(Database db, String key, String? value) async {
    try {
      await db.insert(
        'meta',
        {'k': key, 'v': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {}
  }

  @override
  Future<Map?> profile() async {
    final rows = await _d.query('meta', where: 'k = ?', whereArgs: ['profile'], limit: 1);
    if (rows.isEmpty) return null;
    final raw = '${rows.first['v'] ?? ''}';
    if (raw.isEmpty) return null;
    final out = <String, dynamic>{};
    for (final kv in raw.split('&')) {
      final i = kv.indexOf('=');
      if (i > 0) out[kv.substring(0, i)] = kv.substring(i + 1);
    }
    return out;
  }

  @override
  Future<void> saveProfile(Map data) async {
    final raw = data.entries.map((e) => '${e.key}=${e.value}').join('&');
    await _d.insert('meta', {'k': 'profile', 'v': raw},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> appendNetLog(String line) async {
    await _d.insert('netlog', {'line': '${DateTime.now().toIso8601String()} $line'});
    await _d.rawDelete('DELETE FROM netlog WHERE id <= (SELECT MAX(id) - 500 FROM netlog)');
  }

  @override
  Future<List<String>> readNetLog({int limit = 200}) async {
    final rows = await _d.query('netlog', orderBy: 'id DESC', limit: limit);
    return rows.reversed.map((r) => '${r['line']}').toList();
  }

  @override
  Future<LibraryAggregate> aggregate() async {
    // 两个聚合查询搞定，不把正文读进内存
    final bookRows = await _d.rawQuery('SELECT id, totalChapters FROM books');
    final chapterRows = await _d.rawQuery(
        'SELECT bookId, COUNT(*) AS n, COALESCE(SUM(LENGTH(content)), 0) AS len '
        'FROM chapters GROUP BY bookId');

    final perBook = <String, int>{};
    var chars = 0;
    var cached = 0;
    for (final r in chapterRows) {
      final id = '${r['bookId']}';
      final n = asInt(r['n']);
      perBook[id] = n;
      cached += n;
      chars += asInt(r['len']);
    }

    var total = 0;
    var complete = 0;
    for (final r in bookRows) {
      final t = asInt(r['totalChapters']);
      total += t;
      final have = perBook['${r['id']}'] ?? 0;
      if (t > 0 && have >= t) complete++;
    }

    return LibraryAggregate(
      books: bookRows.length,
      totalChapters: total,
      cachedChapters: cached,
      completeBooks: complete,
      chars: chars,
    );
  }

  @override
  Future<String> describe() async {
    try {
      final n = await _d.rawQuery('SELECT COUNT(*) AS c FROM books');
      final c = await _d.rawQuery('SELECT COUNT(*) AS c FROM chapters');
      final v = await _d.rawQuery('PRAGMA user_version');
      final uv = v.isEmpty ? 0 : asInt(v.first.values.first);
      return 'sqlite(${_fileName}) · schema v$uv · books=${asInt(n.first['c'])} '
          'chapters=${asInt(c.first['c'])}';
    } catch (_) {
      return 'sqlite(${_fileName})';
    }
  }

  /// 调试用：把整库导出成 JSON（导出/备份能力预留）
  Future<String> dumpJson() async {
    final books = await allBooks();
    return jsonEncode(books.map((b) => b.toMap()).toList());
  }
}
