import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../reader/reader_page.dart';
import '../theme/app_theme.dart';

/// 目录：正/倒序、已缓存标记、点击跳转、当前章高亮。
///
/// [pickMode] = true 时本页只负责“选章”：点击后 `Navigator.pop(index)` 把章节下标
/// 交回阅读器原地跳转（不重建阅读器）。
/// [pickMode] = false 时由书架/简介入口打开，点击后直接 push 阅读器。
class TocPage extends StatefulWidget {
  const TocPage({
    super.key,
    required this.book,
    this.currentIndex = 0,
    this.pickMode = false,
  });

  final Book book;

  /// 1 基章节号
  final int currentIndex;
  final bool pickMode;

  @override
  State<TocPage> createState() => _TocPageState();
}

class _TocPageState extends State<TocPage> {
  static const double _rowExtent = 58;

  final ScrollController _scroll = ScrollController();
  List<Chapter> _chapters = const <Chapter>[];
  Set<String> _cached = <String>{};
  bool _loading = true;
  bool _descending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final store = AppInit.instance.store;
      var list = await store.cachedChapters(widget.book.id);
      final local = list;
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
        _cached = local.map((c) => c.itemId).toSet();
        _loading = false;
      });
      _scrollToCurrent();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  /// 打开即定位到当前章（itemExtent 固定，可直接算偏移）
  void _scrollToCurrent() {
    final visible = _visible();
    final at = visible.indexWhere((c) => c.index == widget.currentIndex);
    if (at < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = (at * _rowExtent - _rowExtent * 2).clamp(
        0.0,
        _scroll.position.maxScrollExtent,
      );
      _scroll.jumpTo(target.toDouble());
    });
  }

  List<Chapter> _visible() =>
      _descending ? _chapters.reversed.toList() : _chapters;

  void _select(Chapter chapter) {
    if (widget.pickMode) {
      Navigator.of(context).pop<int>(chapter.index - 1);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ReaderPage(
          book: widget.book,
          startIndex: chapter.index - 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final list = _visible();
    final cachedRatio =
        _chapters.isEmpty ? 0.0 : (_cached.length / _chapters.length).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: _descending ? '切换为正序' : '切换为倒序',
            onPressed: () {
              setState(() => _descending = !_descending);
              _scrollToCurrent();
            },
            icon: Icon(
              _descending ? Icons.sort_rounded : Icons.sort_outlined,
            ),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Icon(Icons.offline_pin_rounded, size: 16, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  '已缓存 ${_cached.length} / ${_chapters.length} 章',
                  style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(M3Shape.extraSmall),
                    child: LinearProgressIndicator(value: cachedRatio, minHeight: 4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.list_alt_rounded,
                            size: 48, color: scheme.onSurfaceVariant),
                        const SizedBox(height: 12),
                        Text('目录为空', style: text.titleMedium),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  itemExtent: _rowExtent,
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final chapter = list[i];
                    final cached = _cached.contains(chapter.itemId);
                    final active = chapter.index == widget.currentIndex;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      child: ListTile(
                        dense: true,
                        selected: active,
                        selectedTileColor: scheme.secondaryContainer,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(M3Shape.medium)),
                        ),
                        leading: SizedBox(
                          width: 34,
                          child: Text(
                            '${chapter.index}',
                            textAlign: TextAlign.end,
                            style: text.labelMedium?.copyWith(
                              color: active
                                  ? scheme.onSecondaryContainer
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        title: Text(
                          chapter.title.isEmpty ? '第 ${chapter.index} 章' : chapter.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: active
                                ? scheme.onSecondaryContainer
                                : scheme.onSurface,
                            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        trailing: cached
                            ? Icon(
                                Icons.offline_pin_rounded,
                                size: 18,
                                color: active ? scheme.onSecondaryContainer : scheme.primary,
                              )
                            : Icon(
                                Icons.cloud_download_outlined,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                        onTap: () => _select(chapter),
                      ),
                    );
                  },
                ),
    );
  }
}
