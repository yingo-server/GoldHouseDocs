
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../home/toc_page.dart';
import '../theme/app_theme.dart';

enum FlipMode { slide, scroll, curl }

/// 阅读器：三种翻页 + 全套设置 + 目录跳转 + 段评（默认折叠）。
class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.book, this.startIndex = 0});
  final Book book;
  final int startIndex;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  final _page = PageController();

  List<Chapter> _chapters = const [];
  int _index = 0;
  bool _loading = true;
  bool _chrome = false;
  bool _bookmarked = false;

  // 阅读设置
  FlipMode _mode = FlipMode.slide;
  double _fontSize = 18;
  double _lineHeight = 1.8;
  int _bg = 0; // 0 纸白 1 米黄 2 深色
  int _fontFamily = 0;
  bool _indent = true;
  double _paraGap = 12;

  // 段评：默认折叠（只在段尾显示数量）
  final Map<int, int> _commentCount = {};
  final Set<int> _commentExpanded = {};

  @override
  void initState() {
    super.initState();
    _index = widget.startIndex.clamp(0, 1 << 30);
    _load();
  }

  Future<void> _load() async {
    final store = AppInit.instance.store;
    final local = await store.cachedChapters(widget.book.id);
    var list = local;
    if (list.isEmpty) {
      try {
        list = await AppInit.instance.api.catalog(widget.book.id);
      } catch (_) {
        list = const [];
      }
    }
    if (!mounted) return;
    setState(() {
      _chapters = list;
      _index = _index.clamp(0, math.max(0, list.length - 1));
      _loading = false;
    });
    if (list.isNotEmpty) {
      _page.jumpToPage(_index);
      AppInit.instance.shelf.touchRead(widget.book,
          progress: list.length == 0 ? 0 : _index / list.length);
    }
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Color _bgColor() => switch (_bg) {
        1 => const Color(0xFFF6EFE3),
        2 => const Color(0xFF101418),
        _ => const Color(0xFFFDFDFD),
      };

  Color _fgColor() => _bg == 2 ? const Color(0xFFDDE1E6) : const Color(0xFF1B1B1F);

  String? get _font => switch (_fontFamily) {
        1 => 'serif',
        2 => 'monospace',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: _bgColor(),
      body: SafeArea(
        child: Stack(
          children: [
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_chapters.isEmpty)
              _empty()
            else
              AnimatedSwitcher(
                duration: M3Duration.medium2,
                switchInCurve: M3Easing.emphasizedDecelerate,
                child: switch (_mode) {
                  FlipMode.slide => _paged(scheme, curl: false),
                  FlipMode.curl => _paged(scheme, curl: true),
                  FlipMode.scroll => _scrolling(),
                },
              ),
            _topBar(scheme),
            _bottomBar(scheme),
          ],
        ),
      ),
    );
  }

  Widget _empty() {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: _fgColor().withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            Text('尚未本地化', style: text.titleMedium?.copyWith(color: _fgColor())),
            const SizedBox(height: 6),
            Text('返回书架点击封面完成同步后再阅读',
                style: text.bodySmall?.copyWith(color: _fgColor().withValues(alpha: 0.7))),
          ],
        ),
      ),
    );
  }

  Widget _paged(ColorScheme scheme, {required bool curl}) {
    return PageView.builder(
      controller: _page,
      itemCount: _chapters.length,
      onPageChanged: (i) {
        setState(() => _index = i);
        AppInit.instance.shelf.touchRead(widget.book,
            progress: _chapters.isEmpty ? 0 : i / _chapters.length);
      },
      itemBuilder: (context, i) {
        final page = _chapterBody(_chapters[i]);
        if (!curl) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _onTapZone(d.localPosition.dx),
            child: page,
          );
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _onTapZone(d.localPosition.dx),
          child: AnimatedBuilder(
            animation: _page,
            builder: (context, child) {
              final page = _page.hasClients ? (_page.page ?? i) : i.toDouble();
              final delta = (page - i).clamp(-1.0, 1.0);
              final angle = delta * (math.pi / 12);
              return Transform(
                alignment: delta > 0 ? Alignment.centerLeft : Alignment.centerRight,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(angle),
                child: child,
              );
            },
            child: page,
          ),
        );
      },
    );
  }

  Widget _scrolling() {
    return ListView.builder(
      itemCount: _chapters.length,
      itemBuilder: (context, i) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _chrome = !_chrome),
        child: _chapterBody(_chapters[i], scrollable: true),
      ),
    );
  }

  void _onTapZone(double x) {
    final w = MediaQuery.of(context).size.width;
    if (x < w * 0.3) {
      _page.previousPage(duration: M3Duration.medium2, curve: M3Easing.emphasizedDecelerate);
    } else if (x > w * 0.7) {
      _page.nextPage(duration: M3Duration.medium2, curve: M3Easing.emphasizedDecelerate);
    } else {
      setState(() => _chrome = !_chrome);
    }
  }

  Widget _chapterBody(Chapter chapter, {bool scrollable = false}) {
    final text = Theme.of(context).textTheme;
    final paragraphs = chapter.content.split('\n').where((p) => p.trim().isNotEmpty).toList();
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 64),
        Text(chapter.title,
            style: text.titleLarge?.copyWith(color: _fgColor(), fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        for (var i = 0; i < paragraphs.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: _paraGap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _indent ? '　　${paragraphs[i]}' : paragraphs[i],
                  style: TextStyle(
                    fontSize: _fontSize,
                    height: _lineHeight,
                    color: _fgColor(),
                    fontFamily: _font,
                  ),
                ),
                if (_commentCount.containsKey(i) || _commentExpanded.contains(i))
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _CommentAnchor(
                      count: _commentCount[i] ?? 0,
                      fg: _fgColor(),
                      onTap: () => _openComments(chapter, i),
                    ),
                  ),
              ],
            ),
          ),
        if (scrollable)
          Padding(
            padding: const EdgeInsets.only(bottom: 96),
            child: Center(
              child: TextButton.icon(
                onPressed: () => _page.nextPage(
                    duration: M3Duration.medium2, curve: M3Easing.emphasizedDecelerate),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('下一章'),
              ),
            ),
          ),
        if (!scrollable) const SizedBox(height: 96),
      ],
    );
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: body,
    );
    return scrollable ? padded : SingleChildScrollView(child: padded);
  }

  Widget _topBar(ColorScheme scheme) {
    return AnimatedPositioned(
      duration: M3Duration.medium2,
      curve: M3Easing.emphasizedDecelerate,
      top: _chrome ? 0 : -72,
      left: 0,
      right: 0,
      child: Material(
        color: _bgColor(),
        elevation: 3,
        surfaceTintColor: scheme.surfaceTint,
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded),
              color: _fgColor(),
            ),
            Expanded(
              child: Text(widget.book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: _fgColor())),
            ),
            IconButton(
              tooltip: '目录',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => TocPage(book: widget.book, currentIndex: _index + 1),
              )),
              icon: const Icon(Icons.format_list_bulleted_rounded),
              color: _fgColor(),
            ),
            IconButton(
              tooltip: '书签',
              onPressed: () => setState(() => _bookmarked = !_bookmarked),
              icon: Icon(_bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
              color: _bookmarked ? scheme.primary : _fgColor(),
            ),
            IconButton(
              tooltip: '设置',
              onPressed: _openSettings,
              icon: const Icon(Icons.tune_rounded),
              color: _fgColor(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(ColorScheme scheme) {
    return AnimatedPositioned(
      duration: M3Duration.medium2,
      curve: M3Easing.emphasizedDecelerate,
      bottom: _chrome ? 0 : -80,
      left: 0,
      right: 0,
      child: Material(
        color: _bgColor(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(M3Shape.extraSmall),
                child: LinearProgressIndicator(
                  value: _chapters.isEmpty ? 0 : (_index + 1) / _chapters.length,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${_index + 1}/${_chapters.length}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: _fgColor().withValues(alpha: 0.7),
                        ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => TocPage(book: widget.book, currentIndex: _index + 1),
                    )),
                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                    label: const Text('目录'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        final text = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('阅读设置', style: text.titleMedium),
                const SizedBox(height: 16),
                Text('翻页', style: text.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<FlipMode>(
                  segments: const [
                    ButtonSegment(value: FlipMode.slide, label: Text('滑动')),
                    ButtonSegment(value: FlipMode.scroll, label: Text('滚动')),
                    ButtonSegment(value: FlipMode.curl, label: Text('仿真')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) {
                    setState(() => _mode = s.first);
                    setSheet(() {});
                  },
                ),
                const SizedBox(height: 20),
                _rowSlider('字号', _fontSize, 14, 30, (v) {
                  setState(() => _fontSize = v);
                  setSheet(() {});
                }, ctx),
                _rowSlider('行高', _lineHeight, 1.2, 2.6, (v) {
                  setState(() => _lineHeight = v);
                  setSheet(() {});
                }, ctx),
                _rowSlider('段距', _paraGap, 4, 28, (v) {
                  setState(() => _paraGap = v);
                  setSheet(() {});
                }, ctx),
                const SizedBox(height: 8),
                Text('背景', style: text.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < 3; i++)
                      ChoiceChip(
                        label: Text(['纸白', '米黄', '夜间'][i]),
                        selected: _bg == i,
                        onSelected: (_) {
                          setState(() => _bg = i);
                          setSheet(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('字体', style: text.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < 3; i++)
                      ChoiceChip(
                        label: Text(['默认', '衬线', '等宽'][i]),
                        selected: _fontFamily == i,
                        onSelected: (_) {
                          setState(() => _fontFamily = i);
                          setSheet(() {});
                        },
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('首行缩进'),
                  value: _indent,
                  onChanged: (v) {
                    setState(() => _indent = v);
                    setSheet(() {});
                  },
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _rowSlider(String label, double value, double min, double max,
      ValueChanged<double> onChanged, BuildContext ctx) {
    final text = Theme.of(ctx).textTheme;
    return Row(
      children: [
        SizedBox(width: 40, child: Text(label, style: text.bodyMedium)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(value.toStringAsFixed(value % 1 == 0 ? 0 : 1),
              textAlign: TextAlign.end, style: text.labelMedium),
        ),
      ],
    );
  }

  /// 段评：默认折叠，点击展开评论列表
  Future<void> _openComments(Chapter chapter, int paragraph) async {
    List<Map<String, dynamic>> list = const [];
    String? err;
    try {
      list = await AppInit.instance.api.paragraphComments(chapter.itemId);
    } catch (e) {
      err = '$e';
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text('本章段评', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (err != null)
              Text('读取失败：$err',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ))
            else if (list.isEmpty)
              const Text('暂无段评')
            else
              for (final c in list)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                    child: Text('${c['user']}'.isEmpty ? '读' : '${c['user']}'.substring(0, 1)),
                  ),
                  title: Text('${c['text']}'),
                  subtitle: Text('${c['user']} · 赞 ${c['digg']}'),
                ),
          ],
        ),
      ),
    );
  }
}

class _CommentAnchor extends StatelessWidget {
  const _CommentAnchor({required this.count, required this.fg, required this.onTap});
  final int count;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(M3Shape.small),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chat_bubble_outline_rounded, size: 14, color: fg.withValues(alpha: 0.6)),
              const SizedBox(width: 4),
              Text('$count',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: fg.withValues(alpha: 0.6),
                      )),
            ],
          ),
        ),
      ),
    );
  }
}
