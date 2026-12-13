import 'book_store.dart';
import 'hive_book_store.dart';

/// 平台 → 数据库实现的工厂。
/// 目前统一 hive（全平台可跑通）；后续按平台在此挂 sqflite(Android)/sqlite3-ffi(桌面)。
class StoreFactory {
  static BookStore create() => HiveBookStore();
}
