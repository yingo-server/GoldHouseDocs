import 'package:flutter/foundation.dart';

import '../core/disk/book_store.dart';
import '../core/disk/debug_log.dart';
import '../core/net/fanqie_api.dart';
import '../models/book.dart';

/// 前台状态：书架、账号、近期、缓存统计。后台逻辑（同步/下载）通过它回写。
class ShelfController extends ChangeNotifier {
  ShelfController({required BookStore store, required FanqieApi api})
      : _store = store,
        _api = api;

  final BookStore _store;
  final FanqieApi _api;

  List<Book> _books = const [];
  Profile _profile = Profile();
  bool _classicShelf = false;
  String _woodTheme = 'a';
  bool _loading = true;
  String? _lastError;

  List<Book> get books => _books;
  Profile get profile => _profile;
  bool get loading => _loading;
  bool get classicShelf => _classicShelf;
  String get woodTheme => _woodTheme;
  String? get lastError => _lastError;

  /// 全部书架
  List<Book> get allShelf => _books;

  /// 近期书架（按最后阅读时间，取 12 本）
  List<Book> get recentShelf {
    final sorted = [..._books]..sort((a, b) {
        final x = a.lastReadAt ?? a.addedAt ?? DateTime(1970);
        final y = b.lastReadAt ?? b.addedAt ?? DateTime(1970);
        return y.compareTo(x);
      });
    return sorted.take(12).toList();
  }

  int get totalCached => _books.fold(0, (s, b) => s + b.cachedChapters);

  /// 运行期同步进度（0..1），不落库，仅驱动 UI
  final Map<String, double> _progress = {};
  double progressOf(String bookId) {
    final b = _books.where((x) => x.id == bookId);
    if (b.isNotEmpty && b.first.totalChapters > 0) {
      return (b.first.cachedChapters / b.first.totalChapters).clamp(0.0, 1.0);
    }
    return _progress[bookId] ?? 0;
  }

  DateTime _lastNotify = DateTime(2000);
  void notifyProgress(String bookId, double p) {
    final v = p.clamp(0.0, 1.0);
    final old = _progress[bookId] ?? 0;
    _progress[bookId] = v;
    final now = DateTime.now();
    // 节流：进度变化 >=1% 且距上次 >=200ms 才刷新 UI
    if ((v - old).abs() >= 0.01 && now.difference(_lastNotify).inMilliseconds >= 200) {
      _lastNotify = now;
      notifyListeners();
    }
  }

  Future<void> bootstrap() async {
    _loading = true;
    notifyListeners();
    final p = await _store.profile();
    if (p != null) {
      _profile = Profile.fromMap(p);
      _classicShelf = '${p['skin'] ?? ''}' == 'classic';
      _woodTheme = '${p['wood'] ?? 'a'}';
    }
    _books = await _store.allBooks();
    _loading = false;
    notifyListeners();
  }

  /// 元数据刷新：覆盖式更新（失败保留旧缓存），30 分钟内不重复
  DateTime? _lastRefresh;
  DateTime? get lastRefreshAt => _lastRefresh;

  Future<int> refreshMetadata({bool force = false}) async {
    if (!force &&
        _lastRefresh != null &&
        DateTime.now().difference(_lastRefresh!) < const Duration(minutes: 30)) {
      return 0;
    }
    final uid = _profile.tomatoId;
    if (uid.isEmpty) return 0;
    try {
      final remote = await _api.authorShelf(uid);
      if (remote.isEmpty) return 0;
      final local = {for (final b in _books) b.id: b};
      var updated = 0;
      for (final r in remote) {
        final old = local[r.id];
        if (old == null) {
          await _store.putBook(r.copyWith(lastReadAt: null));
        } else {
          // 只覆盖非空字段；保留本地进度/缓存状态
          await _store.putBook(old.copyWith(
            title: r.title.isEmpty ? null : r.title,
            author: r.author.isEmpty ? null : r.author,
            cover: r.cover.isEmpty ? null : r.cover,
            abstract: r.abstract.isEmpty ? null : r.abstract,
            lastChapter: r.lastChapter.isEmpty ? null : r.lastChapter,
            wordCount: r.wordCount > 0 ? r.wordCount : null,
            totalChapters: r.totalChapters > 0 ? r.totalChapters : null,
          ));
        }
        updated++;
      }
      _books = await _store.allBooks();
      _lastRefresh = DateTime.now();
      notifyListeners();
      return updated;
    } catch (e) {
      // 覆盖失败：保留既有缓存，仅记录
      await debugLog('[shelf] refresh failed (keep cache): $e');
      return 0;
    }
  }

  Future<void> addBooks(Iterable<Book> books) async {
    for (final b in books) {
      await _store.putBook(b.copyWith(lastReadAt: b.lastReadAt ?? DateTime.now()));
    }
    _books = await _store.allBooks();
    notifyListeners();
  }

  Future<void> removeBook(String id) async {
    await _store.deleteBook(id);
    _books = await _store.allBooks();
    notifyListeners();
  }

  Future<void> touchRead(Book book, {double? progress}) async {
    await _store.putBook(book.copyWith(lastReadAt: DateTime.now(), progress: progress));
    _books = await _store.allBooks();
    notifyListeners();
  }

  Future<void> updateCached(String bookId, int cached, {int? total, bool? complete}) async {
    final idx = _books.indexWhere((b) => b.id == bookId);
    if (idx < 0) return;
    final b = _books[idx];
    await _store.putBook(b.copyWith(
      cachedChapters: cached,
      totalChapters: total ?? b.totalChapters,
      offlineComplete: complete ?? b.offlineComplete,
    ));
    _books = await _store.allBooks();
    notifyListeners();
  }

  /// 番茄 ID 登录（真签名未接入时，走"作者作品书架"公开端点或 JSON 导入）
  Future<void> loginWithTomatoId(String tomatoId) async {
    _lastError = null;
    notifyListeners();
    var nickname = '番茄 $tomatoId';
    var avatar = '';
    try {
      await debugLog('[shelf] login uid=$tomatoId start');
      try {
        final info = await _api.userInfo(tomatoId);
        if (info['name']!.isNotEmpty) nickname = info['name']!;
        avatar = info['avatar'] ?? '';
        await debugLog('[shelf] profile: $nickname avatar=${avatar.isNotEmpty}');
      } catch (e) {
        await debugLog('[shelf] profile failed: $e');
      }
      final list = await _api.authorShelf(tomatoId);
      await debugLog('[shelf] uid=$tomatoId -> ${list.length} books');
      if (list.isEmpty) {
        _lastError = '未取到书架：签名未接入或该作者无作品';
      } else {
        await addBooks(list);
      }
      _profile = Profile(tomatoId: tomatoId, nickname: nickname, avatar: avatar, loggedIn: true);
      await _store.saveProfile(_profile.toMap()..['skin'] = _classicShelf ? 'classic' : 'modern');
    } catch (e) {
      _lastError = '$e';
      _profile = Profile(tomatoId: tomatoId, nickname: nickname, avatar: avatar, loggedIn: true);
      await _store.saveProfile(_profile.toMap()..['skin'] = _classicShelf ? 'classic' : 'modern');
    }
    notifyListeners();
  }

  Future<void> importShelfJson(String raw) async {
    final list = _api.importFromJson(raw);
    if (list.isEmpty) {
      _lastError = 'JSON 里没有解析到书籍';
      notifyListeners();
      return;
    }
    await addBooks(list);
    _profile = _profile.copyWith(loggedIn: true, nickname: _profile.tomatoId.isEmpty ? '本地导入' : _profile.nickname);
    await _store.saveProfile(_profile.toMap());
    _lastError = null;
    notifyListeners();
  }

  Future<void> setWoodTheme(String t) async {
    _woodTheme = t;
    final m = _profile.toMap()
      ..['skin'] = _classicShelf ? 'classic' : 'modern'
      ..['wood'] = t;
    await _store.saveProfile(m);
    notifyListeners();
  }

  Future<void> toggleShelfSkin() async {
    _classicShelf = !_classicShelf;
    final m = _profile.toMap()..['skin'] = _classicShelf ? 'classic' : 'modern';
    await _store.saveProfile(m);
    notifyListeners();
  }

  Future<void> logout() async {
    _profile = Profile();
    await _store.saveProfile(_profile.toMap());
    notifyListeners();
  }
}
