import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderBox;

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../theme/app_theme.dart';
import '../home/toc_page.dart';
import '../widgets/book_cover.dart';

enum FlipMode { slide, scroll, curl }

/// 阅读器：
///  · 三种翻页：滑动 / 上下滚动 / 仿真卷曲
///  · 顶栏（返回 / 书名 / 目录 / 书签 / 设置）+ 底栏进度
///  · 设置面板：字号 / 行高 / 段距 / 背景 / 字体 / 首行缩进
///  · 段评默认折叠（段落右下角气泡 + 数量，点击展开列表）
///  · 进入时封面 Hero 飞入后淡出
class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.book, this.startIndex = 0});

  final Book book;
  final int startIndex;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage>
    with SingleTickerProviderStateMixin {
  late final PageController _page;
  late final AnimationController _enter;

  List<Chapter> _chapters = const <Chapter>[];
  bool _loading = true;
  String? _error;
  int _index = 0;

  bool _chrome = false;
  final Set<int> _bookmarks = <int>{};

  // 阅读设置
  FlipMode _mode = FlipMode.slide;
  double? _fontSize; // null = 跟随 textTheme.bodyLarge
  double _lineHeight = 1.75;
  double _paraGap = 14;
  int _bg = 0; // 0 纸白 1 米黄 2 夜间
  int _fontFamily = 0; // 0 默认 1 衬线 2 等宽
  bool _indent = true;

  // 段评
  final Map<int, List<Map<String, dynamic>>> _comments = <int, List<Map<String, dynamic>>>{};
  final Map<int, int> _commentTotal = <int, int>{};
  final Set<int> _commentPending = <int>{};
  final Map<int, GlobalKey> _chapterKeys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _index = widget.startIndex < 0 ? 0 : widget.startIndex;
    _page = PageController(initialPage: _index);
    _enter = AnimationController(vsync: this, duration: M3Duration.long1)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) setState(() {});
      });
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // 等 Hero 飞行结束（medium2）再揭开正文
      await Future<void>.delayed(M3Duration.medium2);
      if (mounted) _enter.forward();
    });
  }

  @override
  void dispose() {
    _enter.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final store = AppInit.instance.store;
      var list = await store.cachedChapters(widget.book.id);
      if (list.isEmpty) {
        try {
          list = await AppInit.instance.api.catalog(widget.book.id);
        } catch (_) {
          list = const <Chapter>[];
        }
      }
      if (!mounted) return;
      setState(() {
        _chapters = list;
        _error = null;
        _index = list.isEmpty ? 0 : _index.clamp(0, list.length - 1).toInt();
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _page.hasClients) _page.jumpToPage(_index);
      });
      unawaited(_ensureComments(_index));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  // ---------------------------------------------------------------- 配色

  /// 阅读配色：全部由当前 ColorScheme 角色派生，零字面色值
  ColorScheme _palette(ColorScheme base) {
    if (_bg == 2) {
      return ColorScheme.fromSeed(
        seedColor: base.primary,
        brightness: Brightness.dark,
      );
    }
    if (_bg == 1) {
      return base.copyWith(
        surface: Color.alphaBlend(
          base.secondaryContainer.withValues(alpha: 0.55),
          base.surface,
        ),
      );
    }
    return base;
  }

  String? get _fontName {
    switch (_fontFamily) {
      case 1:
        return 'serif';
      case 2:
        return 'monospace';
      default:
        return null;
    }
  }

  // ---------------------------------------------------------------- 构建

  @override
  Widget build(BuildContext context) {
    final scheme = _palette(Theme.of(context).colorScheme);
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Stack(
        children: [
          Positioned.fill(child: _content(scheme)),
          _heroCurtain(scheme),
          _topBar(scheme),
          _bottomBar(scheme),
        ],
      ),
    );
  }

  Widget _content(ColorScheme scheme) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: scheme.primary));
    }
    if (_error != null) return _message(scheme, Icons.error_outline_rounded, '打开失败', _error!);
    if (_chapters.isEmpty) {
      return _message(scheme, Icons.cloud_off_rounded, '尚未本地化', '返回书架点一下封面，等全书缓存完成后再阅读');
    }
    if (_mode == FlipMode.scroll) return _scrollBody(scheme);
    return _pagedBody(scheme, curl: _mode == FlipMode.curl);
  }

  Widget _message(ColorScheme scheme, IconData icon, String title, String body) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: scheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(title, style: text.titleMedium?.copyWith(color: scheme.onSurface)),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pagedBody(ColorScheme scheme, {required bool curl}) {
    final insets = MediaQuery.paddingOf(context);
    return PageView.builder(
      controller: _page,
      itemCount: _chapters.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, i) {
        final body = _chapterBlock(
          scheme,
          i,
          topPad: insets.top + 12,
          bottomPad: insets.bottom + 72,
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _onTapZone(details.globalPosition.dx),
          child: curl
              ? _CurlTransform(controller: _page, index: i, shadow: scheme.shadow, child: body)
              : body,
        );
      },
    );
  }

  Widget _scrollBody(ColorScheme scheme) {
    final insets = MediaQuery.paddingOf(context);
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollEndNotification ||
            notification is UserScrollNotification) {
          _syncScrollIndex();
        }
        return false;
      },
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(0, insets.top + 12, 0, insets.bottom + 96),
        itemCount: _chapters.length,
        itemBuilder: (context, i) {
          final key = _chapterKeys.putIfAbsent(i, () => GlobalKey());
          return GestureDetector(
            key: key,
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _chrome = !_chrome),
            child: _chapterBlock(scheme, i, topPad: 0, bottomPad: 0, embedded: true),
          );
        },
      ),
    );
  }

  /// 滚动模式下用可见章节标题位置反推当前章
  void _syncScrollIndex() {
    if (!mounted) return;
    final topLimit = MediaQuery.paddingOf(context).top + 96;
    var idx = _index;
    for (var i = 0; i < _chapters.length; i++) {
      final ctx = _chapterKeys[i]?.currentContext;
      if (ctx == null) continue;
      final obj = ctx.findRenderObject();
      if (obj is! RenderBox || !obj.hasSize) continue;
      final dy = obj.localToGlobal(Offset.zero).dy;
      if (dy <= topLimit) {
        idx = i;
      } else {
        break;
      }
    }
    if (idx != _index) {
      setState(() => _index = idx);
      unawaited(_ensureComments(idx));
    }
  }

  Widget _chapterBlock(
    ColorScheme scheme,
    int ci, {
    required double topPad,
    required double bottomPad,
    bool embedded = false,
  }) {
    final text = Theme.of(context).textTheme;
    final chapter = _chapters[ci];
    final paragraphs = chapter.content.isEmpty
        ? const <String>[]
        : chapter.content
            .split('\n')
            .where((p) => p.trim().isNotEmpty)
            .toList();
    final baseSize = text.bodyLarge?.fontSize ?? 16;
    final size = (_fontSize ?? baseSize).clamp(12.0, 40.0).toDouble();

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          chapter.title,
          style: text.titleLarge?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '第 ${ci + 1} / ${_chapters.length} 章',
          style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        if (paragraphs.isEmpty)
          Text(
            '本章正文尚未缓存',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          )
        else
          for (var p = 0; p < paragraphs.length; p++)
            _paragraphBlock(
              scheme,
              ci,
              p,
              paragraphs[p],
              size,
              paragraphs.length,
            ),
        if (embedded) const SizedBox(height: 32),
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(22, topPad, 22, bottomPad),
      child: embedded ? column : SingleChildScrollView(child: column),
    );
  }

  Widget _paragraphBlock(
    ColorScheme scheme,
    int ci,
    int p,
    String raw,
    double size,
    int paraCount,
  ) {
    final count = _anchorCount(ci, p, paraCount);
    return Padding(
      padding: EdgeInsets.only(bottom: _paraGap),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: count > 0 ? 20 : 0),
            child: Text(
              _indent ? '\u3000\u3000$raw' : raw,
              textAlign: TextAlign.justify,
              style: TextStyle(
                fontSize: size,
                height: _lineHeight,
                color: scheme.onSurface,
                fontFamily: _fontName,
                letterSpacing: 0.1,
              ),
            ),
          ),
          if (count > 0)
            Positioned(
              right: 0,
              bottom: 0,
              child: _CommentAnchor(
                count: count,
                scheme: scheme,
                onTap: () => _openComments(ci, p),
              ),
            ),
        ],
      ),
    );
  }

  /// 段评锚点数量：优先用真实段落映射；否则把本章总评论数落在最后一段（默认折叠）
  int _anchorCount(int ci, int p, int paraCount) {
    final per = _comments[ci];
    var count = 0;
    if (per != null) {
      for (final c in per) {
        final raw = c['para'] ?? c['paragraph_index'] ?? c['index'];
        final idx = raw is int ? raw : int.tryParse('$raw');
        if (idx == p) count++;
      }
    }
    if (p == paraCount - 1) {
      final total = _commentTotal[ci] ?? 0;
      count = math.max(count, total);
    }
    return count;
  }

  Future<void> _ensureComments(int ci) async {
    if (ci < 0 || ci >= _chapters.length) return;
    if (_comments.containsKey(ci) || _commentPending.contains(ci)) return;
    _commentPending.add(ci);
    try {
      final list = await AppInit.instance.api.paragraphComments(_chapters[ci].itemId);
      if (!mounted) return;
      setState(() {
        _comments[ci] = list;
        _commentTotal[ci] = list.length;
      });
    } catch (_) {
      // 段评接口不可用时静默降级，不干扰阅读
    } finally {
      _commentPending.remove(ci);
    }
  }

  Future<void> _openComments(int ci, int p) async {
    unawaited(_ensureComments(ci));
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final text = Theme.of(ctx).textTheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.92,
          builder: (_, scrollController) {
            final list = _comments[ci] ?? const <Map<String, dynamic>>[];
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('本段评论', style: text.titleMedium),
                    ),
                    Badge.count(count: list.length, isLabelVisible: list.isNotEmpty),
                    const SizedBox(width: 16),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '第 ${ci + 1} 章 · 第 ${p + 1} 段',
                  style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        '这一段还没有人评论',
                        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  for (final c in list)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: scheme.secondaryContainer,
                        foregroundColor: scheme.onSecondaryContainer,
                        child: Text(
                          '${c['user'] ?? ''}'.isEmpty
                              ? '读'
                              : '${c['user']}'.substring(0, 1),
                          style: text.labelMedium?.copyWith(
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                      title: Text(
                        '${c['text'] ?? ''}',
                        style: text.bodyMedium?.copyWith(color: scheme.onSurface),
                      ),
                      subtitle: Text(
                        '${c['user'] ?? '读者'} · 赞 ${c['digg'] ?? 0}',
                        style: text.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------- 交互

  void _onTapZone(double dx) {
    final width = MediaQuery.sizeOf(context).width;
    if (dx < width * 0.28) {
      if (_index > 0) {
        _page.previousPage(
          duration: M3Duration.medium3,
          curve: M3Easing.emphasizedDecelerate,
        );
      }
    } else if (dx > width * 0.72) {
      if (_index < _chapters.length - 1) {
        _page.nextPage(
          duration: M3Duration.medium3,
          curve: M3Easing.emphasizedDecelerate,
        );
      }
    } else {
      setState(() => _chrome = !_chrome);
    }
  }

  void _onPageChanged(int i) {
    setState(() => _index = i);
    unawaited(_ensureComments(i));
    if (_chapters.isNotEmpty) {
      unawaited(
        AppInit.instance.shelf.touchRead(
          widget.book,
          progress: (i + 1) / _chapters.length,
        ),
      );
    }
  }

  Future<void> _openToc() async {
    final picked = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => TocPage(
          book: widget.book,
          currentIndex: _index + 1,
          pickMode: true,
        ),
      ),
    );
    if (!mounted || picked == null) return;
    _jumpTo(picked);
  }

  void _jumpTo(int i) {
    if (i < 0 || i >= _chapters.length) return;
    if (_mode == FlipMode.scroll) {
      _syncScrollIndex();
    }
    setState(() => _index = i);
    if (_page.hasClients) {
      _page.jumpToPage(i);
    }
    unawaited(_ensureComments(i));
    if (_chapters.isNotEmpty) {
      unawaited(
        AppInit.instance.shelf.touchRead(
          widget.book,
          progress: (i + 1) / _chapters.length,
        ),
      );
    }
  }

  void _toggleBookmark() {
    setState(() {
      if (!_bookmarks.add(_index)) _bookmarks.remove(_index);
    });
    final marked = _bookmarks.contains(_index);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(marked ? '已加入书签：第 ${_index + 1} 章' : '已移除书签'),
        duration: M3Duration.medium2,
      ),
    );
  }

  // ---------------------------------------------------------------- 顶/底栏

  Widget _topBar(ColorScheme scheme) {
    final text = Theme.of(context).textTheme;
    final insets = MediaQuery.paddingOf(context);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedSlide(
        offset: _chrome ? Offset.zero : const Offset(0, -1.15),
        duration: M3Duration.medium2,
        curve: M3Easing.emphasizedDecelerate,
        child: Material(
          color: scheme.surface,
          surfaceTintColor: scheme.surfaceTint,
          elevation: 3,
          child: Padding(
            padding: EdgeInsets.only(top: insets.top),
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                    tooltip: '返回',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: scheme.onSurface,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall?.copyWith(color: scheme.onSurface),
                        ),
                        if (_chapters.isNotEmpty)
                          Text(
                            '第 ${_index + 1} / ${_chapters.length} 章',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '目录',
                    onPressed: _openToc,
                    icon: const Icon(Icons.format_list_bulleted_rounded),
                    color: scheme.onSurface,
                  ),
                  IconButton(
                    tooltip: '书签',
                    onPressed: _toggleBookmark,
                    icon: Icon(
                      _bookmarks.contains(_index)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                    ),
                    color: _bookmarks.contains(_index)
                        ? scheme.primary
                        : scheme.onSurface,
                  ),
                  IconButton(
                    tooltip: '阅读设置',
                    onPressed: _openSettings,
                    icon: const Icon(Icons.tune_rounded),
                    color: scheme.onSurface,
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(ColorScheme scheme) {
    final text = Theme.of(context).textTheme;
    final insets = MediaQuery.paddingOf(context);
    final total = _chapters.length;
    final value = total == 0 ? 0.0 : (_index + 1) / total;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: AnimatedSlide(
        offset: _chrome ? Offset.zero : const Offset(0, 1.15),
        duration: M3Duration.medium2,
        curve: M3Easing.emphasizedDecelerate,
        child: Material(
          color: scheme.surface,
          surfaceTintColor: scheme.surfaceTint,
          elevation: 3,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, insets.bottom + 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ProgressBar(
                  value: value,
                  track: scheme.surfaceContainerHighest,
                  color: scheme.primary,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      '$total 章',
                      style: text.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(value * 100).toStringAsFixed(0)}%',
                      style: text.labelMedium?.copyWith(color: scheme.onSurface),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.tonalIcon(
                      onPressed: _openToc,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: const Text('目录'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Hero 幕布

  Widget _heroCurtain(ColorScheme scheme) {
    if (_enter.isCompleted) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _enter,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_enter.value);
            return Opacity(
              opacity: 1 - t,
              child: Transform.scale(scale: 1 + 0.04 * t, child: child),
            );
          },
          child: ColoredBox(
            color: scheme.surface,
            child: Center(
              child: SizedBox(
                width: 132,
                height: 190,
                child: BookCover(
                  book: widget.book,
                  heroTag: 'cover-${widget.book.id}',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- 设置面板

  Future<void> _openSettings() async {
    final baseSize = Theme.of(context).textTheme.bodyLarge?.fontSize ?? 16;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final text = Theme.of(ctx).textTheme;
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            void sync(VoidCallback fn) {
              setState(fn);
              setSheet(() {});
            }

            final size = (_fontSize ?? baseSize).clamp(12.0, 40.0).toDouble();

            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('阅读设置', style: text.titleLarge),
                    const SizedBox(height: 20),
                    Text('翻页方式', style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    SegmentedButton<FlipMode>(
                      segments: const [
                        ButtonSegment(
                          value: FlipMode.slide,
                          icon: Icon(Icons.swipe_rounded, size: 18),
                          label: Text('滑动'),
                        ),
                        ButtonSegment(
                          value: FlipMode.scroll,
                          icon: Icon(Icons.swap_vert_rounded, size: 18),
                          label: Text('滚动'),
                        ),
                        ButtonSegment(
                          value: FlipMode.curl,
                          icon: Icon(Icons.auto_stories_rounded, size: 18),
                          label: Text('仿真'),
                        ),
                      ],
                      selected: <FlipMode>{_mode},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => sync(() => _mode = s.first),
                    ),
                    const SizedBox(height: 20),
                    _SettingSlider(
                      label: '字号',
                      value: size,
                      min: 12,
                      max: 34,
                      display: size.toStringAsFixed(0),
                      onChanged: (v) => sync(() => _fontSize = v),
                    ),
                    _SettingSlider(
                      label: '行高',
                      value: _lineHeight.clamp(1.1, 2.6).toDouble(),
                      min: 1.1,
                      max: 2.6,
                      display: _lineHeight.toStringAsFixed(1),
                      onChanged: (v) => sync(() => _lineHeight = v),
                    ),
                    _SettingSlider(
                      label: '段距',
                      value: _paraGap.clamp(2.0, 32.0).toDouble(),
                      min: 2,
                      max: 32,
                      display: _paraGap.toStringAsFixed(0),
                      onChanged: (v) => sync(() => _paraGap = v),
                    ),
                    const SizedBox(height: 8),
                    Text('背景', style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < 3; i++)
                          ChoiceChip(
                            label: Text(const ['纸白', '米黄', '夜间'][i]),
                            selected: _bg == i,
                            onSelected: (_) => sync(() => _bg = i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('字体', style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < 3; i++)
                          ChoiceChip(
                            label: Text(const ['默认', '衬线', '等宽'][i]),
                            selected: _fontFamily == i,
                            onSelected: (_) => sync(() => _fontFamily = i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('首行缩进', style: text.bodyLarge),
                      subtitle: Text(
                        '每段首行空两格',
                        style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      value: _indent,
                      onChanged: (v) => sync(() => _indent = v),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('完成'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ------------------------------------------------------------------ 局部组件

/// 底栏进度：数值变化时平滑位移（而不是直接跳变）
class _ProgressBar extends StatefulWidget {
  const _ProgressBar({
    required this.value,
    required this.track,
    required this.color,
  });

  final double value;
  final Color track;
  final Color color;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: M3Duration.medium3,
    value: 1,
  );
  late final Animation<double> _curve =
      CurvedAnimation(parent: _c, curve: M3Easing.emphasizedDecelerate);

  double _from = 0;
  late double _to = widget.value;

  @override
  void didUpdateWidget(covariant _ProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _to) {
      _from = _current;
      _to = widget.value;
      _c.forward(from: 0);
    }
  }

  double get _current => _from + (_to - _from) * _curve.value;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) => ClipRRect(
        borderRadius: BorderRadius.circular(M3Shape.extraSmall),
        child: LinearProgressIndicator(
          value: _current.clamp(0.0, 1.0).toDouble(),
          minHeight: 4,
          backgroundColor: widget.track,
          color: widget.color,
        ),
      ),
    );
  }
}

/// 设置面板里的滑杆行
class _SettingSlider extends StatelessWidget {
  const _SettingSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String display;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        SizedBox(
          width: 44,
          child: Text(
            label,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            display,
            textAlign: TextAlign.end,
            style: text.labelMedium?.copyWith(color: scheme.onSurface),
          ),
        ),
      ],
    );
  }
}

/// 段评折叠态锚点：只有气泡 + 数量
class _CommentAnchor extends StatelessWidget {
  const _CommentAnchor({
    required this.count,
    required this.scheme,
    required this.onTap,
  });

  final int count;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: scheme.secondaryContainer.withValues(alpha: 0.72),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.mode_comment_outlined,
                size: 13,
                color: scheme.onSecondaryContainer,
              ),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: text.labelSmall?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 仿真卷曲：透视 + 绕书脊旋转 + 阴影扫过（无需第三方包，纯 Flutter）
class _CurlTransform extends StatelessWidget {
  const _CurlTransform({
    required this.controller,
    required this.index,
    required this.shadow,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Color shadow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        double delta = 0;
        if (controller.hasClients && controller.position.haveDimensions) {
          final page = controller.page ?? index.toDouble();
          delta = (page - index).clamp(-1.0, 1.0).toDouble();
        }
        if (delta == 0) return child;

        final angle = delta * (math.pi / 2.7);
        final fold = delta.abs();
        return Transform(
          alignment: delta > 0 ? Alignment.centerLeft : Alignment.centerRight,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateY(-angle),
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              // 折痕阴影：靠近书脊一侧逐渐变深
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: delta > 0
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      end: delta > 0
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      colors: [
                        shadow.withValues(alpha: 0.30 * fold),
                        shadow.withValues(alpha: 0.0),
                        shadow.withValues(alpha: 0.10 * fold),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: child,
    );
  }
}
