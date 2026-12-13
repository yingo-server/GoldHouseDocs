import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../theme/app_theme.dart';

/// 统计页：一次扫库得出准确口径，分帧计算，绝不阻塞首帧。
///
/// 口径（与存储层 LibraryAggregate 对齐）：
///   · 书籍数            books 表行数
///   · 总章节            sum(Book.totalChapters)（远端目录声明的章数）
///   · 已缓存章节        chapters 表真实行数（不是 Book.cachedChapters 的缓存列）
///   · 已完成全本        已缓存章节 >= 总章节 且总章节 > 0 的书数
///   · 正文字数          sum(length(content))，按 UTF-16 code unit 计（中文 ≈ 1:1）
///   · 估算占用          chars * 3 字节（UTF-8 中文）+ 每本 0.5KB 元数据/索引开销
///   · 上次刷新          shelf.lastRefreshAt（跨启动从 meta 读回）
///   · 设备 ID / UID     设备池 / 账号
///   · 数据库类型        store.describe()（sqlite/hive + schema 版本 + 行数）
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  bool _busy = true;
  String? _error;
  _Snapshot _snap = const _Snapshot();

  @override
  void initState() {
    super.initState();
    // 微任务排在首帧之后：进页面先看到骨架，再逐步填数
    Future.microtask(_load);
  }

  Future<void> _load({bool refreshMeta = false}) async {
    if (_busy && _snap.loaded) return;
    if (mounted) {
      setState(() {
        _busy = true;
        _error = null;
      });
    }

    try {
      // 让 setState 先提交一帧，避免统计和首帧抢同一个 frame
      await Future<void>.delayed(Duration.zero);

      final init = AppInit.instance;
      final store = init.store;
      final shelf = init.shelf;

      if (refreshMeta) {
        await shelf.refreshMetadata(force: true);
      }

      var cachedCovers = 0;
      var knownCovers = 0;
      var coverIndexSize = 0;

      final agg = await store.aggregate();
      await Future<void>.delayed(Duration.zero);

      final states = await shelf.coverStates();
      coverIndexSize = states.length;
      var i = 0;
      for (final s in states.values) {
        if (s.cached) cachedCovers++;
        if (s.checkedAt != null) knownCovers++;
        // 每 50 条让出一次事件循环
        if (++i % 50 == 0) await Future<void>.delayed(Duration.zero);
      }

      final describe = await store.describe();

      final snap = _Snapshot(
        loaded: true,
        books: agg.books,
        totalChapters: agg.totalChapters,
        cachedChapters: agg.cachedChapters,
        completeBooks: agg.completeBooks,
        chars: agg.chars,
        bytes: agg.estimatedBytes,
        coverage: agg.coverage,
        coverIndexSize: coverIndexSize,
        cachedCovers: cachedCovers,
        knownCovers: knownCovers,
        lastRefreshAt: shelf.lastRefreshAt,
        nextAutoRefreshAt: shelf.nextAutoRefreshAt,
        ttl: shelf.refreshTtl,
        refreshError: shelf.refreshError,
        refreshing: shelf.refreshing,
        deviceId: init.devices.deviceId,
        uid: shelf.profile.tomatoId,
        nickname: shelf.profile.nickname,
        loggedIn: shelf.profile.loggedIn,
        dbType: describe,
      );

      if (!mounted) return;
      setState(() {
        _snap = snap;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final s = _snap;

    return Scaffold(
      appBar: AppBar(
        title: const Text('统计'),
        actions: [
          IconButton(
            tooltip: '重新统计',
            onPressed: _busy ? null : () => _load(),
            icon: Icon(Icons.refresh_rounded, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (_error != null)
              _Card(
                title: '统计失败',
                icon: Icons.error_outline_rounded,
                accent: scheme.error,
                children: [
                  Text(_error!,
                      style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            _Card(
              title: '书架',
              icon: Icons.auto_stories_rounded,
              accent: scheme.primary,
              trailing: _busy
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.primary,
                      ),
                    )
                  : null,
              children: [
                _Metric(
                  icon: Icons.library_books_rounded,
                  label: '书籍数',
                  value: s.loaded ? '${_fmtInt(s.books)} 本' : '--',
                ),
                _Metric(
                  icon: Icons.format_list_numbered_rounded,
                  label: '总章节',
                  value: s.loaded ? '${_fmtInt(s.totalChapters)} 章' : '--',
                ),
                _Metric(
                  icon: Icons.download_done_rounded,
                  label: '已缓存章节',
                  value: s.loaded ? '${_fmtInt(s.cachedChapters)} 章' : '--',
                  hint: s.loaded
                      ? '覆盖率 ${(s.coverage * 100).toStringAsFixed(1)}%'
                      : null,
                ),
                _Metric(
                  icon: Icons.offline_pin_rounded,
                  label: '已完成全本',
                  value: s.loaded ? '${_fmtInt(s.completeBooks)} 本' : '--',
                ),
                const SizedBox(height: 8),
                _CoverageBar(value: s.coverage),
              ],
            ),
            _Card(
              title: '存储',
              icon: Icons.storage_rounded,
              accent: scheme.tertiary,
              children: [
                _Metric(
                  icon: Icons.text_snippet_rounded,
                  label: '正文字数',
                  value: s.loaded ? '${_fmtInt(s.chars)} 字' : '--',
                ),
                _Metric(
                  icon: Icons.data_usage_rounded,
                  label: '估算占用',
                  value: s.loaded ? _fmtBytes(s.bytes) : '--',
                  hint: '正文按 UTF-8 中文 3 字节估算，含元数据开销',
                ),
                _Metric(
                  icon: Icons.image_rounded,
                  label: '封面索引',
                  value: s.loaded
                      ? '${_fmtInt(s.cachedCovers)}/${_fmtInt(s.coverIndexSize)} 可用'
                      : '--',
                  hint: s.loaded
                      ? '已校验 ${_fmtInt(s.knownCovers)} 条，其余待校验'
                      : null,
                ),
                _Metric(
                  icon: Icons.storage_rounded,
                  label: '数据库',
                  value: s.loaded ? s.dbType : '--',
                ),
              ],
            ),
            _Card(
              title: '刷新',
              icon: Icons.sync_rounded,
              accent: scheme.secondary,
              children: [
                _Metric(
                  icon: Icons.schedule_rounded,
                  label: '上次刷新',
                  value: s.loaded ? _fmtTime(s.lastRefreshAt) : '--',
                  hint: s.loaded
                      ? (s.refreshing ? '正在刷新' : _fmtAgo(s.lastRefreshAt))
                      : null,
                ),
                _Metric(
                  icon: Icons.timelapse_rounded,
                  label: '下次自动检查',
                  value: s.loaded
                      ? (s.nextAutoRefreshAt == null
                          ? '立即可'
                          : _fmtTime(s.nextAutoRefreshAt))
                      : '--',
                  hint: 'TTL ${s.ttl.inMinutes} 分钟；启动 / 回前台 / 前台 30 分钟各检查一次',
                ),
                if (s.refreshError != null)
                  _Metric(
                    icon: Icons.error_outline_rounded,
                    label: '上次失败原因',
                    value: '已保留旧缓存',
                    hint: s.refreshError,
                  ),
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.tonalIcon(
                    onPressed: _busy
                        ? null
                        : () async {
                            await _load(refreshMeta: true);
                            if (!mounted) return;
                            final shelf = AppInit.instance.shelf;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(shelf.refreshError == null
                                    ? '元数据已刷新'
                                    : '刷新失败，旧缓存保留'),
                              ),
                            );
                          },
                    icon: const Icon(Icons.cloud_download_rounded),
                    label: const Text('立即刷新'),
                  ),
                ),
              ],
            ),
            _Card(
              title: '身份',
              icon: Icons.badge_outlined,
              accent: scheme.primary,
              children: [
                _Metric(
                  icon: Icons.phone_android_rounded,
                  label: '设备 ID',
                  value: s.loaded ? _orDash(s.deviceId) : '--',
                ),
                _Metric(
                  icon: Icons.person_outline_rounded,
                  label: 'UID',
                  value: s.loaded ? _orDash(s.uid) : '--',
                  hint: s.loaded
                      ? (s.loggedIn
                          ? (s.nickname.isEmpty ? '已登录' : s.nickname)
                          : '未登录')
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '统计在后台分帧计算：先出骨架，再逐批扫库填数，不阻塞首帧。',
              style: text.bodySmall?.copyWith(color: scheme.outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _Snapshot {
  const _Snapshot({
    this.loaded = false,
    this.books = 0,
    this.totalChapters = 0,
    this.cachedChapters = 0,
    this.completeBooks = 0,
    this.chars = 0,
    this.bytes = 0,
    this.coverage = 0,
    this.coverIndexSize = 0,
    this.cachedCovers = 0,
    this.knownCovers = 0,
    this.lastRefreshAt,
    this.nextAutoRefreshAt,
    this.ttl = const Duration(minutes: 30),
    this.refreshError,
    this.refreshing = false,
    this.deviceId = '',
    this.uid = '',
    this.nickname = '',
    this.loggedIn = false,
    this.dbType = '',
  });

  final bool loaded;
  final int books;
  final int totalChapters;
  final int cachedChapters;
  final int completeBooks;
  final int chars;
  final int bytes;
  final double coverage;
  final int coverIndexSize;
  final int cachedCovers;
  final int knownCovers;
  final DateTime? lastRefreshAt;
  final DateTime? nextAutoRefreshAt;
  final Duration ttl;
  final String? refreshError;
  final bool refreshing;
  final String deviceId;
  final String uid;
  final String nickname;
  final bool loggedIn;
  final String dbType;
}

/// M3 卡片容器：圆角走 M3Shape，颜色全部来自 ColorScheme
class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.icon,
    required this.children,
    this.accent,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Color? accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tint = accent ?? scheme.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card.filled(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(M3Shape.large),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: tint),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: text.titleMedium?.copyWith(color: scheme.onSurface),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// 单条指标：左侧图标 + 标签，右侧数值（数值变化时做 M3 淡入淡出）
class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.label,
    required this.value,
    this.hint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                if (hint != null && hint!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(hint!,
                        style: text.bodySmall?.copyWith(color: scheme.outline)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: AnimatedSwitcher(
              duration: M3Duration.medium2,
              switchInCurve: M3Easing.standardDecelerate,
              switchOutCurve: M3Easing.standardAccelerate,
              child: Text(
                value,
                key: ValueKey<String>(value),
                textAlign: TextAlign.end,
                style: text.titleSmall?.copyWith(color: scheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 缓存覆盖率进度条（数值变化用 M3 long2 + emphasized 缓动过渡）
class _CoverageBar extends StatelessWidget {
  const _CoverageBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(M3Shape.small),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
        duration: M3Duration.long2,
        curve: M3Easing.emphasizedDecelerate,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: 8,
          backgroundColor: scheme.surfaceContainerHighest,
          color: scheme.primary,
        ),
      ),
    );
  }
}

String _orDash(String v) => v.isEmpty ? '未设置' : v;

String _fmtInt(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return n < 0 ? '-$buf' : buf.toString();
}

String _fmtBytes(int bytes) {
  if (bytes <= 0) return '0 MB';
  const kb = 1024;
  const mb = kb * 1024;
  const gb = mb * 1024;
  if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(2)} GB';
  if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  return '${(bytes / kb).toStringAsFixed(1)} KB';
}

String _two(int v) => v < 10 ? '0$v' : '$v';

String _fmtTime(DateTime? t) {
  if (t == null) return '未刷新';
  final l = t.toLocal();
  return '${l.year}-${_two(l.month)}-${_two(l.day)} ${_two(l.hour)}:${_two(l.minute)}';
}

String _fmtAgo(DateTime? t) {
  if (t == null) return '本次启动尚未成功刷新';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return '刚刚';
  if (d.inMinutes < 60) return '${d.inMinutes} 分钟前';
  if (d.inHours < 24) return '${d.inHours} 小时前';
  return '${d.inDays} 天前';
}
