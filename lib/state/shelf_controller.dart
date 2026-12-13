import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/disk/book_store.dart';
import '../core/disk/cover_cache.dart';
import '../core/disk/debug_log.dart';
import '../core/net/fanqie_api.dart';
import '../models/book.dart';
import 'refresh_policy.dart';

export 'refresh_policy.dart';

/// 前台状态：书架、账号、近期、缓存统计。后台逻辑（同步/下载）通过它回写。
///
/// 缓存与刷新是两件事：
///   · 缓存（books/chapters/covers）保证「随时能看」
///   · 刷新（refreshMetadata）保证「看到的是新的」
/// 刷新永远只在**成功**时覆盖，异常/空结果一律保留旧缓存，并进入短退避，避免打爆上游。
class ShelfController extends ChangeNotifier {
  ShelfController({
    required BookStore store,
    required FanqieApi api,
    this.policy = ShelfRefreshPolicy.standard,
  })  : _store = store,
        _api = api;

  final BookStore _store;
  final FanqieApi _api;
  final ShelfRefreshPolicy policy;

  BookStore get store => _store;

  /// 跨启动保存「上次成功刷新时间」的 meta 键（只用于展示，不参与 TTL 判定）
  static const String kLastRefreshAt = 'shelf.lastRefreshAt';

  // ---- 书架状态 ----

  List<Book> _books = const [];
  Map<String, Book> _index = const {};
  List<Book>? _recentCache;

  Profile _profile = Profile();
  bool _classicShelf = false;
  String _woodTheme = 'a';
  bool _loading = true;
  String? _lastError;
  bool _disposed = false;

  List<Book> get books => _books;
  Profile get profile => _profile;
  bool get loading => _loading;
  bool get classicShelf => _classicShelf;
  String get woodTheme => _woodTheme;
  String? get lastError => _lastError;

  /// 全部书架
  List<Book> get allShelf => _books;

  /// 近期书架（按最后阅读时间，取 12 本）。
  /// 结果缓存：原来每次 build 都复制 + 排序整个书架，书架一大就掉帧。
  List<Book> get recentShelf {
    final cached = _recentCache;
    if (cached != null) return cached;
    final sorted = [..._books]..sort((a, b) {
        final x = a.lastReadAt ?? a.addedAt ?? DateTime(1970);
        final y = b.lastReadAt ?? b.addedAt ?? DateTime(1970);
        return y.compareTo(x);
      });
    final out = List<Book>.unmodifiable(sorted.take(12));
    _recentCache = out;
    return out;
  }

  int get totalCached => _books.fold(0, (s, b) => s + b.cachedChapters);

  Book? bookById(String id) => _index[id];

  /// 统一入口：换书架时同步重建索引与派生缓存（O(n) 只做一次）
  void _setBooks(List<Book> books) {
    _books = List<Book>.unmodifiable(books);
    _index = {for (final b in books) b.id: b};
    _recentCache = null;
  }

  // ---- 进度上报（per-book 节流 + 全局 ≤16ms 合并）----

  /// 运行期同步进度（0..1），不落库，仅驱动 UI
  final Map<String, double> _progress = {};

  /// bookId -> 上次真正发出去的时间点
  final Map<String, _ProgressMark> _marks = {};

  Timer? _flushTimer;
  Timer? _deferTimer;
  int _deferDueMs = 0;
  bool _dirty = false;

  int _nowMs() => DateTime.now().millisecondsSinceEpoch;

  /// 一本书的真实进度：运行期值优先（比 DB 里的 cachedChapters 新），
  /// 且不允许回退（页面重建时 DB 值可能更小）。
  double progressOf(String bookId) {
    final runtime = _progress[bookId];
    final b = _index[bookId];
    final derived = (b != null && b.totalChapters > 0)
        ? (b.cachedChapters / b.totalChapters).clamp(0.0, 1.0).toDouble()
        : 0.0;
    if (runtime == null) return derived;
    return runtime > derived ? runtime : derived;
  }

  /// 进度上报：单本 ≥1% 且 ≥200ms 才排一次刷新；所有书共用 16ms 的合并窗口，
  /// 一帧最多 notifyListeners 一次。完成（1.0）永远立即排程，不会被节流吞掉。
  void notifyProgress(String bookId, double p) {
    if (_disposed) return;
    final v = p.isNaN ? 0.0 : p.clamp(0.0, 1.0).toDouble();
    final old = _progress[bookId];
    if (old != null && (old - v).abs() < 1e-9) return;

    _progress[bookId] = v;

    // 首次上报 0 没有信息量，直接记下不刷 UI
    if (old == null && v <= 0.0) return;

    final delta = old == null ? 1.0 : (v - old).abs();
    if (v < 1.0 && delta < policy.progressEpsilon) return;

    if (v >= 1.0) {
      _marks[bookId] = _ProgressMark(_nowMs());
      _scheduleFlush();
      return;
    }

    final mark = _marks[bookId];
    final now = _nowMs();
    final gap = policy.progressMinGap.inMilliseconds;
    if (mark != null && now - mark.atMs < gap) {
      // 被单本节流挡住：排一个尾随刷新，保证「最后一次」不会被丢掉
      _scheduleDeferred(gap - (now - mark.atMs));
      return;
    }
    _marks[bookId] = _ProgressMark(now);
    _scheduleFlush();
  }

  void clearProgress(String bookId) {
    _progress.remove(bookId);
    _marks.remove(bookId);
    _scheduleFlush();
  }

  void _scheduleDeferred(int ms) {
    final due = _nowMs() + (ms < 1 ? 1 : ms);
    if (_deferTimer != null && _deferDueMs <= due) return;
    _deferTimer?.cancel();
    _deferDueMs = due;
    _deferTimer = Timer(Duration(milliseconds: ms < 1 ? 1 : ms), () {
      _deferTimer = null;
      _scheduleFlush();
    });
  }

  void _scheduleFlush() {
    _dirty = true;
    if (_flushTimer != null) return;
    final ms = policy.frameMerge.inMilliseconds;
    _flushTimer = Timer(Duration(milliseconds: ms < 1 ? 1 : ms), () {
      _flushTimer = null;
      if (!_dirty || _disposed) return;
      _dirty = false;
      final now = _nowMs();
      for (final e in _progress.entries) {
        _marks[e.key] = _ProgressMark(now);
      }
      notifyListeners();
    });
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _flushTimer?.cancel();
    _deferTimer?.cancel();
    _flushTimer = null;
    _deferTimer = null;
    super.dispose();
  }

  // ---- 引导 ----

  Future<void> bootstrap() async {
    _loading = true;
    _emit();
    try {
      final p = await _store.profile();
      if (p != null) {
        _profile = Profile.fromMap(p);
        _classicShelf = '${p['skin'] ?? ''}' == 'classic';
        _woodTheme = '${p['wood'] ?? 'a'}';
      }
      _setBooks(await _store.allBooks());
      final raw = await _store.readMeta(kLastRefreshAt);
      _persistedRefresh = DateTime.tryParse(raw ?? '');
    } catch (e) {
      // 磁盘异常不能拖垮启动：先上空书架，后续重试
      _lastError = '读取本地书架失败';
      await debugLog('[shelf] bootstrap failed: $e');
    } finally {
      _loading = false;
      _emit();
    }
  }

  // ---- 元数据刷新 ----

  DateTime? _lastRefresh; // 本次进程内最后一次成功（TTL 基准）
  DateTime? _persistedRefresh; // 跨启动展示用
  DateTime? _lastAttemptAt;
  DateTime? _cooldownUntil;
  int _consecutiveFailures = 0;
  String? _refreshError;
  bool _refreshing = false;
  int _refreshEpoch = 0;

  DateTime? get lastRefreshAt => _lastRefresh ?? _persistedRefresh;
  DateTime? get lastRefreshAttemptAt => _lastAttemptAt;
  DateTime? get cooldownUntil => _cooldownUntil;
  bool get refreshing => _refreshing;
  String? get refreshError => _refreshError;
  int get consecutiveFailures => _consecutiveFailures;
  Duration get refreshTtl => policy.ttl;

  /// TTL 是否已过期（用于统计页展示与「何时会再检查」）
  bool get isStale {
    final last = _lastRefresh;
    if (last == null) return true;
    return DateTime.now().difference(last) >= policy.ttl;
  }

  /// 下一次允许自动刷新的时刻（null = 立即可）
  DateTime? get nextAutoRefreshAt {
    final last = _lastRefresh;
    if (last == null) return null;
    return last.add(policy.ttl);
  }

  /// 元数据刷新：覆盖式更新（失败保留旧缓存），TTL 内直接跳过。
  ///
  /// 返回值 = 实际写入的书籍条数（0 表示跳过/失败/无变化）。
  /// force=true 只绕过 TTL，不绕过「同一时间只有一个刷新」和「失败退避」。
  Future<int> refreshMetadata({bool force = false}) async {
    if (_disposed) return 0;
    if (_refreshing) return 0;

    final uid = _profile.tomatoId;
    if (uid.isEmpty) return 0;

    final now = DateTime.now();
    final attempt = _lastAttemptAt;
    if (attempt != null && now.difference(attempt) < policy.forceMinGap) {
      return 0;
    }
    final cool = _cooldownUntil;
    if (cool != null && now.isBefore(cool)) return 0;
    if (!force && !isStale) return 0;

    _refreshing = true;
    _lastAttemptAt = now;
    _emit();

    final epoch = ++_refreshEpoch;
    var updated = 0;
    try {
      final remote = await _api.authorShelf(uid);
      if (epoch != _refreshEpoch || _disposed) return 0;
      if (remote.isEmpty) {
        // 空结果不算成功：不覆盖、不推进 TTL 基准
        throw StateError('远端书架为空');
      }
      updated = await _applyRemote(remote);
      final done = DateTime.now();
      _lastRefresh = done;
      _persistedRefresh = done;
      _consecutiveFailures = 0;
      _cooldownUntil = null;
      _refreshError = null;
      await _store.writeMeta(kLastRefreshAt, done.toIso8601String());
    } catch (e) {
      _consecutiveFailures++;
      _refreshError = _shortError(e);
      _cooldownUntil = DateTime.now().add(_backoff(_consecutiveFailures));
      // 关键：一个字节都不动旧缓存
      await debugLog('[shelf] refresh failed, cache kept: $e');
    } finally {
      _refreshing = false;
      _emit();
    }

    // 刷新成功后顺便校准封面本地可用状态（异步，不阻塞刷新返回）
    if (updated > 0 && !_disposed) {
      unawaited(verifyCovers());
    }
    return updated;
  }

  /// 回前台 / 启动时的检查入口（受 TTL 约束）
  Future<int> refreshIfStale() => refreshMetadata();

  Duration _backoff(int failures) {
    final ms = policy.failureBackoffBase.inMilliseconds * failures;
    return Duration(
        milliseconds: ms > policy.failureBackoffMax.inMilliseconds
            ? policy.failureBackoffMax.inMilliseconds
            : ms);
  }

  String _shortError(Object e) {
    final s = '$e'.replaceAll('\n', ' ');
    return s.length <= 160 ? s : s.substring(0, 160);
  }

  /// 成功才走到这里：把远端元数据覆盖到本地，但保留本地进度/缓存/时间戳
  Future<int> _applyRemote(List<Book> remote) async {
    var changed = 0;
    final local = _index;
    for (final r in remote) {
      if (r.id.isEmpty) continue;
      final old = local[r.id];
      if (old == null) {
        final fresh = Book(
          id: r.id,
          title: r.title,
          author: r.author,
          cover: r.cover,
          abstract: r.abstract,
          lastChapter: r.lastChapter,
          wordCount: r.wordCount,
          cachedChapters: 0,
          totalChapters: r.totalChapters,
          addedAt: r.addedAt ?? DateTime.now(),
          progress: 0,
          offlineComplete: false,
        );
        await _store.putBook(fresh);
        changed++;
        continue;
      }
      final merged = _mergeBook(old, r);
      if (_sameMeta(old, merged)) continue; // 没变就不写盘（减少 IO 与闪动）
      await _store.putBook(merged);
      changed++;
    }
    if (changed > 0) {
      _setBooks(await _store.allBooks());
    }
    return changed;
  }

  /// 字段合并规则：
  ///   · 远端「有值」才覆盖（空串/0 视为缺失）→ 覆盖式 + 不被空值冲掉
  ///   · 本地专属字段一律保留：addedAt / lastReadAt / progress / cachedChapters / offlineComplete
  ///   · 不使用 Book.copyWith（它会丢掉 addedAt）
  Book _mergeBook(Book local, Book remote) => Book(
        id: local.id,
        title: _prefer(remote.title, local.title),
        author: _prefer(remote.author, local.author),
        cover: _prefer(remote.cover, local.cover),
        abstract: _prefer(remote.abstract, local.abstract),
        lastChapter: _prefer(remote.lastChapter, local.lastChapter),
        wordCount: remote.wordCount > 0 ? remote.wordCount : local.wordCount,
        cachedChapters: local.cachedChapters,
        totalChapters:
            remote.totalChapters > 0 ? remote.totalChapters : local.totalChapters,
        addedAt: local.addedAt,
        lastReadAt: local.lastReadAt,
        progress: local.progress,
        offlineComplete: local.offlineComplete,
      );

  String _prefer(String remote, String local) =>
      remote.trim().isEmpty ? local : remote;

  bool _sameMeta(Book a, Book b) =>
      a.title == b.title &&
      a.author == b.author &&
      a.cover == b.cover &&
      a.abstract == b.abstract &&
      a.lastChapter == b.lastChapter &&
      a.wordCount == b.wordCount &&
      a.totalChapters == b.totalChapters;

  /// 覆盖单个字段的安全复制（替代有 bug 的 Book.copyWith）
  Book _with(
    Book b, {
    String? title,
    String? author,
    String? cover,
    String? abstract,
    String? lastChapter,
    int? wordCount,
    int? cachedChapters,
    int? totalChapters,
    DateTime? addedAt,
    DateTime? lastReadAt,
    double? progress,
    bool? offlineComplete,
  }) =>
      Book(
        id: b.id,
        title: title ?? b.title,
        author: author ?? b.author,
        cover: cover ?? b.cover,
        abstract: abstract ?? b.abstract,
        lastChapter: lastChapter ?? b.lastChapter,
        wordCount: wordCount ?? b.wordCount,
        cachedChapters: cachedChapters ?? b.cachedChapters,
        totalChapters: totalChapters ?? b.totalChapters,
        addedAt: addedAt ?? b.addedAt,
        lastReadAt: lastReadAt ?? b.lastReadAt,
        progress: progress ?? b.progress,
        offlineComplete: offlineComplete ?? b.offlineComplete,
      );

  // ---- 封面本地可用状态（二次索引）----

  bool _verifyingCovers = false;

  /// 校验封面在本地是否可用（只查本地缓存，不发网络请求）。
  ///   · 结果三态：true 命中 / false 确认没有 / null 无法判定（Web、目录不认识）
  ///   · null 时不写库，保留旧状态（宁可不更新，也不谎报）
  ///   · 同一 URL 在 policy.coverRecheckAfter（默认 24h）内不重复查
  Future<int> verifyCovers({bool force = false}) async {
    if (_disposed || _verifyingCovers) return 0;
    _verifyingCovers = true;
    var checked = 0;
    try {
      final books = _books;
      final existing = await _store.allCoverStates();
      final now = DateTime.now();
      const probe = CoverCacheProbe();
      for (var i = 0; i < books.length; i++) {
        final b = books[i];
        if (b.cover.isEmpty) continue;
        final prev = existing[b.id];
        final sameUrl = prev != null && prev.url == b.cover;
        final checkedAt = prev?.checkedAt;
        if (!force &&
            sameUrl &&
            checkedAt != null &&
            now.difference(checkedAt) < policy.coverRecheckAfter) {
          continue;
        }

        final look = await probe.lookup(b.cover);
        if (_disposed) return checked;
        CoverState next;
        if (look.cached == null) {
          // 无法判定：URL 变了就至少把「未知」记下来，否则原样不动
          if (sameUrl) continue;
          next = CoverState(
            bookId: b.id,
            url: b.cover,
            cached: false,
            checkedAt: now,
            verifiedAt: prev?.verifiedAt,
          );
        } else {
          next = CoverState(
            bookId: b.id,
            url: b.cover,
            path: look.cached! ? look.path : '',
            cached: look.cached!,
            checkedAt: now,
            verifiedAt: look.cached! ? now : prev?.verifiedAt,
          );
        }
        await _store.putCoverState(next);
        checked++;
        if (i % 8 == 7) await Future<void>.delayed(Duration.zero); // 分帧
      }

      if (checked > 0) {
        await _store.pruneCoverStates(_index.keys.toSet());
      }
    } catch (e) {
      await debugLog('[shelf] verifyCovers failed: $e');
    } finally {
      _verifyingCovers = false;
    }
    return checked;
  }

  Future<CoverState?> coverStateOf(String bookId) => _store.coverState(bookId);

  Future<Map<String, CoverState>> coverStates() => _store.allCoverStates();

  /// 用真实章节行数校准 Book.cachedChapters（stats 页 / 启动空闲时调用）
  Future<int> reconcileCacheCounts() async {
    var fixed = 0;
    for (final b in List<Book>.from(_books)) {
      final actual = await _store.cachedCount(b.id);
      final complete = b.totalChapters > 0 && actual >= b.totalChapters;
      if (actual == b.cachedChapters && complete == b.offlineComplete) continue;
      await _store.putBook(_with(
        b,
        cachedChapters: actual,
        offlineComplete: complete,
      ));
      fixed++;
      await Future<void>.delayed(Duration.zero);
    }
    if (fixed > 0) _setBooks(await _store.allBooks());
    return fixed;
  }

  // ---- 书架写操作 ----

  Future<void> addBooks(Iterable<Book> books) async {
    final now = DateTime.now();
    for (final b in books) {
      if (b.id.isEmpty) continue;
      final existing = _index[b.id];
      final base = existing ??
          Book(
            id: b.id,
            title: b.title,
            author: b.author,
            cover: b.cover,
            abstract: b.abstract,
            lastChapter: b.lastChapter,
            wordCount: b.wordCount,
            totalChapters: b.totalChapters,
            addedAt: b.addedAt ?? now,
          );
      final merged = _mergeBook(base, b);
      await _store.putBook(_with(
        merged,
        addedAt: merged.addedAt ?? now,
        lastReadAt: merged.lastReadAt ?? now,
      ));
    }
    _setBooks(await _store.allBooks());
    _emit();
  }

  Future<void> removeBook(String id) async {
    await _store.deleteBook(id);
    _progress.remove(id);
    _marks.remove(id);
    _setBooks(await _store.allBooks());
    _emit();
  }

  Future<void> touchRead(Book book, {double? progress}) async {
    final current = _index[book.id] ?? book;
    await _store.putBook(_with(
      current,
      lastReadAt: DateTime.now(),
      progress: progress ?? current.progress,
    ));
    _setBooks(await _store.allBooks());
    _emit();
  }

  Future<void> updateCached(String bookId, int cached,
      {int? total, bool? complete}) async {
    final b = _index[bookId];
    if (b == null) return;
    final t = total ?? b.totalChapters;
    final isComplete = complete ?? (t > 0 && cached >= t);
    await _store.putBook(_with(
      b,
      cachedChapters: cached,
      totalChapters: t,
      offlineComplete: isComplete,
    ));
    _setBooks(await _store.allBooks());
    _emit();
  }

  // ---- 账号 ----

  Future<void> _persistProfile({String? wood}) async {
    final m = <String, dynamic>{
      ..._profile.toMap(),
      'skin': _classicShelf ? 'classic' : 'modern',
      'wood': wood ?? _woodTheme,
    };
    await _store.saveProfile(m);
  }

  /// 番茄 ID 登录（真签名未接入时，走"作者作品书架"公开端点或 JSON 导入）
  Future<void> loginWithTomatoId(String tomatoId) async {
    _lastError = null;
    _emit();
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
        // 这次拉取就是一次成功的全量刷新
        final now = DateTime.now();
        _lastRefresh = now;
        _persistedRefresh = now;
        _consecutiveFailures = 0;
        _cooldownUntil = null;
        _refreshError = null;
        await _store.writeMeta(kLastRefreshAt, now.toIso8601String());
      }
      _profile = Profile(
          tomatoId: tomatoId, nickname: nickname, avatar: avatar, loggedIn: true);
      await _persistProfile();
    } catch (e) {
      _lastError = '$e';
      _profile = Profile(
          tomatoId: tomatoId, nickname: nickname, avatar: avatar, loggedIn: true);
      await _persistProfile();
    }
    _emit();
  }

  Future<void> importShelfJson(String raw) async {
    final list = _api.importFromJson(raw);
    if (list.isEmpty) {
      _lastError = 'JSON 里没有解析到书籍';
      _emit();
      return;
    }
    await addBooks(list);
    _profile = _profile.copyWith(
        loggedIn: true,
        nickname: _profile.tomatoId.isEmpty ? '本地导入' : _profile.nickname);
    await _store.saveProfile(_profile.toMap());
    _lastError = null;
    final now = DateTime.now();
    _lastRefresh = now;
    _persistedRefresh = now;
    await _store.writeMeta(kLastRefreshAt, now.toIso8601String());
    _emit();
  }

  Future<void> setWoodTheme(String t) async {
    _woodTheme = t;
    await _persistProfile(wood: t);
    _emit();
  }

  Future<void> toggleShelfSkin() async {
    _classicShelf = !_classicShelf;
    await _persistProfile();
    _emit();
  }

  Future<void> logout() async {
    _profile = Profile();
    await _store.saveProfile(_profile.toMap());
    _emit();
  }
}

/// 单本进度节流的时间戳
class _ProgressMark {
  const _ProgressMark(this.atMs);
  final int atMs;
}
