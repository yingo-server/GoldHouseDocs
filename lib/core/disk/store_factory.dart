import 'book_store.dart';
import 'hive_book_store.dart';
import 'sql_book_store.dart';

/// 平台 → 数据库实现的工厂。
///
/// 现状：默认统一 hive（全平台可跑通，且老用户的 books_box/chapters_box 数据零迁移）。
/// 可选：Android/iOS 用 sqflite（AppInit 需要传入 `databaseFactory`），
///       桌面用 sqflite_common_ffi（需先 sqfliteFfiInit() 并把 databaseFactory 指向 ffi 实现）。
///
/// 三种实现共用同一份 schema 契约（见 BookStore 文档注释）：
///   books / chapters(带 idx 索引) / covers / meta / netlog
/// 切换实现前必须做一次 hive → sql 的搬迁，否则老书架会「看起来消失」。
class StoreFactory {
  const StoreFactory._();

  /// 默认实现：hive（与历史数据完全兼容）
  static BookStore create() => HiveBookStore();

  /// 显式选择 SQLite（Android/iOS）
  static BookStore sqlite({
    required dynamic databaseFactory,
    String fileName = 'original_book.db',
  }) {
    // 这里不做 import 'package:sqflite/sqflite.dart'，避免 Web 构建被 dart:io 依赖污染；
    // 由调用方（Android/iOS 入口）把 databaseFactory 传进来。
    return SqlBookStore(factory: databaseFactory, fileName: fileName);
  }
}
