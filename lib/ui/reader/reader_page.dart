import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../theme/app_theme.dart';

/// 阅读页：三分区点击（上翻/设置/下翻）+ 书签 + 设置面板，M3 排版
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
  double _fontSize = 18;
  bool _bookmarked = false;
  bool _loading = true;
  bool _uiVisible = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final store = AppInit.instance.store;
    final cached = await store.cachedChapters(widget.book.id);
    if (cached.isEmpty) {
      try {
        final cat = await AppInit.instance.api.catalog(widget.book.id);
        _chapters = cat;
      } catch (_) {
        _chapters = const [];
      }
    } else {
      _chapters = cached;
    }
    if (mounted) {
      setState(() => _loading = false);
      AppInit.instance.shelf.touchRead(widget.book);
    }
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ch = _chapters.isEmpty ? null : _chapters[_index.clamp(0, _chapters.length - 1).toInt()];
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (ch == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_off_rounded, size: 56, color: scheme.outline),
                      const SizedBox(height: 12),
                      const Text('暂无内容', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text('签名未接入或尚未缓存；可在书架长按"全本下载"',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: scheme.outline)),
                    ],
                  ),
                ),
              )
            else
              PageView.builder(
                controller: _page,
                itemCount: _chapters.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final c = _chapters[i];
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) {
                      final w = MediaQuery.of(context).size.width;
                      final x = d.localPosition.dx;
                      if (x < w * 0.3) {
                        _page.previousPage(duration: Motion.normal, curve: Motion.emphasized);
                      } else if (x > w * 0.7) {
                        _page.nextPage(duration: Motion.normal, curve: Motion.emphasized);
                      } else {
                        setState(() => _uiVisible = !_uiVisible);
                      }
                    },
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 64, 22, 96),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.title,
                              style: TextStyle(
                                fontSize: _fontSize + 3,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              )),
                          const SizedBox(height: 18),
                          SelectableText(
                            c.content.isEmpty ? '（本章尚未缓存）' : c.content,
                            style: TextStyle(
                              fontSize: _fontSize,
                              height: 1.75,
                              color: scheme.onSurface.withValues(alpha: 0.92),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            // 顶部栏（点击中间切换）
            AnimatedPositioned(
              duration: Motion.normal,
              curve: Motion.emphasized,
              top: _uiVisible ? 0 : -72,
              left: 0,
              right: 0,
              child: Material(
                color: scheme.surface.withValues(alpha: 0.96),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        widget.book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      icon: AnimatedSwitcher(
                        duration: Motion.fast,
                        child: Icon(
                          _bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          key: ValueKey(_bookmarked),
                          color: _bookmarked ? scheme.primary : null,
                        ),
                      ),
                      onPressed: () => setState(() => _bookmarked = !_bookmarked),
                    ),
                    IconButton(
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: _openSettings,
                    ),
                  ],
                ),
              ),
            ),
            // 底部进度
            Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedOpacity(
                duration: Motion.normal,
                opacity: _uiVisible ? 1 : 0.55,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
                      Text(
                        _chapters.isEmpty ? '0/0' : '${_index + 1}/${_chapters.length}',
                        style: TextStyle(fontSize: 11, color: scheme.outline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('设置选项', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.format_size_rounded),
                    const SizedBox(width: 12),
                    const Text('字号'),
                    Expanded(
                      child: Slider(
                        value: _fontSize,
                        min: 14,
                        max: 26,
                        divisions: 12,
                        label: _fontSize.toStringAsFixed(0),
                        onChanged: (v) {
                          setState(() => _fontSize = v);
                          setSheet(() {});
                        },
                      ),
                    ),
                    Text('${_fontSize.toStringAsFixed(0)}'),
                  ],
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('自动翻章'),
                  subtitle: const Text('到底部自动进入下一章'),
                  value: false,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
