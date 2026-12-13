import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';

import '../../models/book.dart';
import 'book_store.dart';

/// 真分库的 SQL 实现：Android/iOS 用 sqflite，Windows/Linux/macOS 用 sqflite_common_ffi。
/// 同一套表结构，同一套 BookStore 语义。
class SqlBookStore implements BookStore {
  SqlBookStore({required DatabaseFactory factory, required String fileName})
      : _factory = factory,
        _fileName = fileName;

  final DatabaseFactory _factory;
  final String _fileName;
  Database? _db;

  static const _schema = [
    "CREATE TABLE books("
        "id TEXT PRIMARY KEY, title TEXT, author TEXT, cover TEXT, abstract TEXT,"
        "lastChapter TEXT, wordCount INTEGER, cachedChapters INTEGER, totalChapters INTEGER,"
        "addedAt TEXT, lastReadAt TEXT, progress REAL, offlineComplete INTEGER)",
    "CREATE TABLE chapters("
        "bookId TEXT, itemId TEXT, title TEXT, idx INTEGER, content TEXT, cachedAt TEXT,"
        "PRIMARY KEY(bookId, itemId))",
    "CREATE TABLE meta(k TEXT PRIMARY KEY, v TEXT)",
    "CREATE TABLE netlog(id INTEGER PRIMARY KEY AUTOINCREMENT, line TEXT)",
    "CREATE INDEX idx_chapters_book ON chapters(bookId, idx)",
  ];

  @override
  Future<void> open() async {
    final dir = await _factory.getDatabasesPath();
    _db = await _factory.openDatabase(
      p.join(dir, _fileName),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, v) async {
          for (final sql in _schema) {
            await db.execute(sql);
          }
        },
      ),
    );
  }

  Database get _d => _db!;

  @override
  Future<List<Book>> allBooks() async {
    final rows = await _d.query('books', orderBy: 'COALESCE(lastReadAt, addedAt) DESC');
    return rows.map(Book.fromMap).toList();
  }

  @override
  Future<void> putBook(Book b) async {
    await _d.insert('books', b.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteBook(String id) async {
    await _d.delete('books', where: 'id = ?', whereArgs: [id]);
    await dropChapters(id);
  }

  @override
  Future<Chapter?> chapter(String bookId, String itemId) async {
    final rows = await _d.query('chapters',
        where: 'bookId = ? AND itemId = ?', whereArgs: [bookId, itemId], limit: 1);
    if (rows.isEmpty) return null;
    return Chapter.fromMap(rows.first);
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
        'cachedAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<Chapter>> cachedChapters(String bookId) async {
    final rows = await _d.query('chapters',
        where: 'bookId = ?', whereArgs: [bookId], orderBy: 'idx ASC');
    return rows.map(Chapter.fromMap).toList();
  }

  @override
  Future<int> cachedCount(String bookId) async {
    final r = await _d.rawQuery('SELECT COUNT(*) c FROM chapters WHERE bookId = ?', [bookId]);
    return (r.first['c'] as int?) ?? 0;
  }

  @override
  Future<void> dropChapters(String bookId) async {
    await _d.delete('chapters', where: 'bookId = ?', whereArgs: [bookId]);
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
  Future<String> describe() async {
    final n = await _d.rawQuery('SELECT COUNT(*) c FROM books');
    return 'sqlite(${_fileName}) · books=${n.first['c']}';
  }

  /// 调试用：把整库导出成 JSON（导出/备份能力预留）
  Future<String> dumpJson() async {
    final books = await allBooks();
    return jsonEncode(books.map((b) => b.toMap()).toList());
  }
}
