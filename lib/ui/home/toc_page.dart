import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../reader/reader_page.dart';
import '../theme/app_theme.dart';

/// 目录：全部章节 + 本地状态 + 跳转。
class TocPage extends StatefulWidget {
  const TocPage({super.key, required this.book, this.currentIndex = 0});
  final Book book;
  final int currentIndex;

  @override
  State<TocPage> createState() => _TocPageState();
}

class _TocPageState extends State<TocPage> {
  List<Chapter> _chapters = const [];
  Set<String> _cached = {};
  bool _loading = true;
  bool _descending = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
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
      _cached = local.map((c) => c.itemId).toSet();
      _loading = false;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final list = _descending ? _chapters.reversed.toList() : _chapters;
    return Scaffold(
      appBar: AppBar(
        title: Text('目录 · ${widget.book.title}'),
        actions: [
          IconButton(
            tooltip: _descending ? '正序' : '倒序',
            icon: Icon(_descending ? Icons.sort_rounded : Icons.sort_outlined),
            onPressed: () => setState(() => _descending = !_descending),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              controller: _scroll,
              itemCount: list.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: scheme.outlineVariant,
              ),
              itemBuilder: (context, i) {
                final c = list[i];
                final isCached = _cached.contains(c.itemId);
                final active = c.index == widget.currentIndex;
                return ListTile(
                  selected: active,
                  leading: Text(
                    '${c.index}',
                    style: text.labelMedium?.copyWith(
                      color: active ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
                    ),
                  ),
                  title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: isCached
                      ? Icon(Icons.offline_pin_rounded, size: 18, color: scheme.primary)
                      : Icon(Icons.cloud_download_outlined,
                          size: 18, color: scheme.onSurfaceVariant),
                  onTap: () {
                    Navigator.of(context).pushReplacement(PageRouteBuilder(
                      transitionDuration: M3Duration.medium2,
                      pageBuilder: (_, __, ___) =>
                          ReaderPage(book: widget.book, startIndex: c.index - 1),
                    ));
                  },
                );
              },
            ),
    );
  }
}
