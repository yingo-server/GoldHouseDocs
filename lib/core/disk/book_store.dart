import '../../models/book.dart';

/// 磁盘层抽象：上层（后台逻辑）只依赖此接口，不关心底层实现。
/// 设计上允许按平台/架构替换：hive(全平台) / sqflite(Android) / sqlite3-ffi(桌面) / IndexedDB(Web)。
abstract class BookStore {
  Future<void> open();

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
}
