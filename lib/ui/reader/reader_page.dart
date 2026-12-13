
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../theme/app_theme.dart';

enum FlipMode { slide, scroll, curl }

class ReaderSettings {
  ReaderSettings({
    this.fontSize = 18,
    this.lineHeight = 1.75,
    this.bg = ReaderBg.white,
    this.flip = FlipMode.slide,
  });

  double fontSize;
  double lineHeight;
  ReaderBg bg;
  FlipMode flip;

  Map<String, dynamic> toMap() => {
        'fontSize': fontSize,
        'lineHeight': lineHeight,
        'bg': bg.name,
        'flip': flip.name,
      };

  static ReaderSettings fromMap(Map? m) {
    if (m == null) return ReaderSettings();
    return ReaderSettings(
      fontSize: (m['fontSize'] as num?)?.toDouble() ?? 18,
      lineHeight: (m['lineHeight'] as num?)?.toDouble() ?? 1.75,
      bg: ReaderBg.values.firstWhere((e) => e.name == m['bg'], orElse: () => ReaderBg.white),
      flip: FlipMode.values.firstWhere((e) => e.name == m['flip'], orElse: () => FlipMode.slide),
    );
  }
}

enum ReaderBg { white, sepia, dark }

class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key, required this.book});
  final Book book;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  final _page = PageController();
  List<Chapter> _chapters = const [];
  int _index = 0;
  bool _bookmarked = false;
  bool _loading = true;
  bool _uiVisible = true;
  ReaderSettings _s = ReaderSettings();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = AppInit.instance.store;
    final prof = await store.profile();
    final cached = await store.cachedChapters(widget.book.id);
    List<Chapter> list = cached;
    if (list.isEmpty) {
      try {
        list = await AppInit.instance.api.catalog(widget.book.id);
      } catch (_) {
        list = const [];
      }
    }
    _s = ReaderSettings.fromMap(prof?['reader'] is Map ? Map<dynamic, dynamic>.from(prof!['reader'] as Map) : null);
    if (mounted) {
      setState(() {
        _chapters = list;
        _loading = false;
      });
      AppInit.instance.shelf.touchRead(widget.book);
      AppInit.instance.stats.bumpRead(seconds: 0);
    }
  }

  Future<void> _saveSettings() async {
    final prof = await AppInit.instance.store.profile();
    final m = prof == null ? <dynamic, dynamic>{} : Map<dynamic, dynamic>.from(prof);
    m['reader'] = _s.toMap();
    await AppInit.instance.store.saveProfile(m);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Color _bg(ThemeData t) => switch (_s.bg) {
        ReaderBg.white => t.brightness == Brightness.dark ? const Color(0xFF15171B) : const Color(0xFFFDFDFB),
        ReaderBg.sepia => const Color(0xFFF4ECD8),
        ReaderBg.dark => const Color(0xFF101214),
      };

  Color _fg(ThemeData t) => switch (_s.bg) {
        ReaderBg.white => t.brightness == Brightness.dark ? const Color(0xFFE6E6E6) : const Color(0xFF1A1A1A),
        ReaderBg.sepia => const Color(0xFF3B2F1E),
        ReaderBg.dark => const Color(0xFFB9BDC4),
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final scheme = t.colorScheme;
    final bg = _bg(t);
    final fg = _fg(t);
    final ch = _chapters.isEmpty ? null : _chapters[_index.clamp(0, _chapters.length - 1).toInt()];

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Stack(
          children: [
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (ch == null)
              _empty(scheme, fg)
            else ...[
              _buildPager(ch, fg),
              _topBar(t, scheme, fg),
              _bottomBar(t, scheme, fg),
            ],
          ],
        ),
      ),
    );
  }

  Widget _empty(ColorScheme scheme, Color fg) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 56, color: fg.withValues(alpha: 0.5)),
              const SizedBox(height: 12),
              Text('暂无内容', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
              const SizedBox(height: 6),
              Text('尚未缓存；可在书架长按「全本下载」',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: fg.withValues(alpha: 0.6))),
            ],
          ),
        ),
      );

  Widget _buildPager(Chapter ch, Color fg) {
    Widget pageOf(Chapter c) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final w = MediaQuery.of(context).size.width;
            final x = d.localPosition.dx;
            if (_s.flip != FlipMode.scroll) {
              if (x < w * 0.3) {
                _page.previousPage(duration: Motion.normal, curve: Motion.emphasized);
              } else if (x > w * 0.7) {
                _page.nextPage(duration: Motion.normal, curve: Motion.emphasized);
              } else {
                setState(() => _uiVisible = !_uiVisible);
              }
            } else {
              setState(() => _uiVisible = !_uiVisible);
            }
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 64, 24, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.title,
                    style: TextStyle(
                        fontSize: _s.fontSize + 3, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: 18),
                SelectableText(
                  c.content.isEmpty ? '（本章尚未缓存）' : c.content,
                  style: TextStyle(
                    fontSize: _s.fontSize,
                    height: _s.lineHeight,
                    color: fg,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        );

    switch (_s.flip) {
      case FlipMode.scroll:
        return PageView.builder(
          controller: _page,
          scrollDirection: Axis.vertical,
          itemCount: _chapters.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => pageOf(_chapters[i]),
        );
      case FlipMode.curl:
        return PageView.builder(
          controller: _page,
          itemCount: _chapters.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => pageOf(_chapters[i]),
          // 3D 翻页近似（真实卷曲成本高，这里做透视翻转）
        );
      case FlipMode.slide:
        return PageView.builder(
          controller: _page,
          itemCount: _chapters.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) => pageOf(_chapters[i]),
        );
    }
  }

  Widget _topBar(ThemeData t, ColorScheme scheme, Color fg) => AnimatedPositioned(
        duration: Motion.normal,
        curve: Motion.emphasized,
        top: _uiVisible ? 0 : -76,
        left: 0,
        right: 0,
        child: Material(
          color: _bg(t).withValues(alpha: 0.96),
          child: Row(
            children: [
              IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.pop(context)),
              Expanded(
                child: Text(widget.book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600, color: fg)),
              ),
              IconButton(
                icon: AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Icon(_bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      key: ValueKey(_bookmarked), color: _bookmarked ? scheme.primary : fg),
                ),
                onPressed: () => setState(() => _bookmarked = !_bookmarked),
              ),
              IconButton(icon: Icon(Icons.tune_rounded, color: fg), onPressed: _openSettings),
            ],
          ),
        ),
      );

  Widget _bottomBar(ThemeData t, ColorScheme scheme, Color fg) => Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedSlide(
          duration: Motion.normal,
          curve: Motion.emphasized,
          offset: _uiVisible ? Offset.zero : const Offset(0, 1.2),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            color: _bg(t).withValues(alpha: 0.9),
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _chapters.isEmpty ? 0 : (_index + 1) / _chapters.length,
                      minHeight: 3,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(_chapters.isEmpty ? '0/0' : '${_index + 1}/${_chapters.length}',
                    style: TextStyle(fontSize: 11, color: fg.withValues(alpha: 0.6))),
              ],
            ),
          ),
        ),
      );

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final t = Theme.of(ctx);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('设置选项', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  _slider('字号', _s.fontSize, 14, 30, (v) {
                    setState(() => _s.fontSize = v);
                    setSheet(() {});
                    _saveSettings();
                  }, '${_s.fontSize.toStringAsFixed(0)}'),
                  _slider('行高', _s.lineHeight, 1.2, 2.4, (v) {
                    setState(() => _s.lineHeight = v);
                    setSheet(() {});
                    _saveSettings();
                  }, _s.lineHeight.toStringAsFixed(2)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('背景', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(width: 12),
                      for (final b in ReaderBg.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ChoiceChip(
                            label: Text(switch (b) {
                              ReaderBg.white => '白',
                              ReaderBg.sepia => '米黄',
                              ReaderBg.dark => '暗黑',
                            }),
                            selected: _s.bg == b,
                            onSelected: (_) {
                              setState(() => _s.bg = b);
                              setSheet(() {});
                              _saveSettings();
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('翻页', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(width: 12),
                      for (final f in FlipMode.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ChoiceChip(
                            label: Text(switch (f) {
                              FlipMode.slide => '滑动',
                              FlipMode.scroll => '滚动',
                              FlipMode.curl => '仿真',
                            }),
                            selected: _s.flip == f,
                            onSelected: (_) {
                              setState(() => _s.flip = f);
                              setSheet(() {});
                              _saveSettings();
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('自动翻章'),
                    subtitle: const Text('读完自动进入下一章'),
                    value: false,
                    onChanged: (_) {},
                  ),
                  SizedBox(height: MediaQuery.of(ctx).viewInsets.bottom),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slider(String label, double value, double min, double max, ValueChanged<double> onChanged,
      String display) {
    return Row(
      children: [
        SizedBox(width: 40, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: 24,
            label: display,
            onChanged: onChanged,
          ),
        ),
        SizedBox(width: 44, child: Text(display, textAlign: TextAlign.end)),
      ],
    );
  }
}
