import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../../state/shelf_controller.dart';
import '../reader/reader_page.dart';
import '../theme/app_theme.dart';
import 'widgets/book_tile.dart';
import 'widgets/shelf_board.dart';
import 'widgets/login_dialog.dart';
import 'widgets/shelf_drawer.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<ScaffoldState> _scaffold = GlobalKey<ScaffoldState>();
  int _tab = 0; // 0 全部书架 1 近期书架
  bool _grid = true;

  ShelfController get shelf => AppInit.instance.shelf;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shelf,
      builder: (context, _) {
        final books = _tab == 0 ? shelf.allShelf : shelf.recentShelf;
        return Scaffold(
          key: _scaffold,
          drawer: ShelfDrawer(
            selected: _tab,
            onSelect: (i) {
              setState(() => _tab = i);
              Navigator.of(context).maybePop();
            },
          ),
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: '菜单',
              onPressed: () => _scaffold.currentState?.openDrawer(),
            ),
            title: Row(
              children: [
                AnimatedSwitcher(
                  duration: Motion.normal,
                  switchInCurve: Motion.emphasized,
                  transitionBuilder: (c, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(a),
                      child: c,
                    ),
                  ),
                  child: Text(
                    _tab == 0 ? '书籍标签' : '近期阅读',
                    key: ValueKey(_tab),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.arrow_drop_down_rounded, color: Theme.of(context).colorScheme.outline),
              ],
            ),
            actions: [
              IconButton(
                icon: AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Icon(_grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded,
                      key: ValueKey(_grid)),
                ),
                tooltip: '切换布局',
                onPressed: () => setState(() => _grid = !_grid),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (v) async {
                  switch (v) {
                    case 'sync':
                      final n = await AppInit.instance.sync.syncNow();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('已同步 $n 本')));
                      break;
                    case 'login':
                      await showLoginDialog(context, shelf);
                      break;
                    case 'skin':
                      await shelf.toggleShelfSkin();
                      break;
                    case 'wood':
                      await _pickWood(context);
                      break;
                    case 'log':
                      _showNetLog(context);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'sync', child: Text('立即同步书架')),
                  const PopupMenuItem(value: 'login', child: Text('番茄账号 / 导入')),
                  PopupMenuItem(
                    value: 'skin',
                    child: Text(shelf.classicShelf ? '切换为现代书架' : '切换为拟物书架'),
                  ),
                  if (shelf.classicShelf)
                    const PopupMenuItem(value: 'wood', child: Text('木纹主题（A–E）')),
                  const PopupMenuItem(value: 'log', child: Text('网络抓包日志')),
                ],
              ),
            ],
          ),
          body: AnimatedSwitcher(
            duration: Motion.slow,
            switchInCurve: Motion.emphasized,
            switchOutCurve: Curves.easeInCubic,
            child: shelf.loading
                ? _loadingGrid(key: const ValueKey('loading'))
                : books.isEmpty
                    ? _empty(key: const ValueKey('empty'))
                    : shelf.classicShelf
                        ? ShelfBoard(
                            key: ValueKey('board-$_tab'),
                            woodTheme: shelf.woodTheme,
                            books: books,
                            onTap: (b) => _openReader(context, b),
                            onLongPress: (b) => _bookActions(context, b),
                          )
                        : _shelfGrid(books, key: ValueKey('shelf-$_tab-$_grid')),
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'reader-fab',
            onPressed: () {
              final list = _tab == 0 ? shelf.allShelf : shelf.recentShelf;
              if (list.isEmpty) {
                showLoginDialog(context, shelf);
                return;
              }
              _openReader(context, list.first);
            },
            icon: const Icon(Icons.auto_stories_rounded),
            label: Text(_tab == 0 ? '继续阅读' : '最近这本'),
          ),
        );
      },
    );
  }

  Widget _shelfGrid(List<Book> books, {Key? key}) {
    final crossAxisCount = _grid ? (MediaQuery.of(context).size.width > 900 ? 6 : 3) : 1;
    final childAspectRatio = _grid ? 0.58 : 3.1;
    return GridView.builder(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: books.length,
      itemBuilder: (context, i) {
        final b = books[i];
        return BookTile(
          book: b,
          index: i,
          onTap: () => _openReader(context, b),
          onLongPress: () => _bookActions(context, b),
        );
      },
    );
  }

  Widget _loadingGrid({Key? key}) {
    return GridView.builder(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.58,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => const BookTileSkeleton(),
    );
  }

  Widget _empty({Key? key}) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      key: key,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.slow,
        curve: Motion.emphasized,
        builder: (context, v, child) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, (1 - v) * 24), child: child),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories_outlined, size: 72, color: scheme.outline),
            const SizedBox(height: 16),
            const Text('书架还是空的', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('点击头像输入番茄 ID，自动同步书架',
                style: TextStyle(fontSize: 13, color: scheme.outline)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => showLoginDialog(context, shelf),
              icon: const Icon(Icons.sync_rounded),
              label: const Text('立即同步'),
            ),
          ],
        ),
      ),
    );
  }

  void _openReader(BuildContext context, Book book) {
    Navigator.of(context).push(PageRouteBuilder(
      transitionDuration: Motion.slow,
      pageBuilder: (_, __, ___) => ReaderPage(book: book),
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Motion.emphasized);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(curved), child: child),
        );
      },
    ));
  }

  void _bookActions(BuildContext context, Book book) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.download_for_offline_rounded),
              title: const Text('全本下载'),
              subtitle: const Text('分块 mget（≤3000 章/次），逐章落盘、断点续传'),
              onTap: () async {
                Navigator.pop(ctx);
                await AppInit.instance.download.wholeBook(book);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('已加入全本下载：${book.title}')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.bolt_rounded),
              title: const Text('预存 20 章'),
              subtitle: const Text('离线前快速预读'),
              onTap: () async {
                Navigator.pop(ctx);
                await AppInit.instance.download.prefetch(book, fromIndex: 0, count: 20);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('已预存 20 章：${book.title}')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.update_rounded),
              title: const Text('检查更新（增量）'),
              onTap: () async {
                Navigator.pop(ctx);
                await AppInit.instance.download.autoUpdate(book);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('已开始增量更新')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('移出书架'),
              onTap: () async {
                Navigator.pop(ctx);
                await shelf.removeBook(book.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSearch(BuildContext context) async {
    final c = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.search_rounded),
        title: const Text('搜索书籍'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: '书名 / 作者'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('搜索')),
        ],
      ),
    );
    if (result == null || result.trim().isEmpty) return;
    try {
      final list = await AppInit.instance.api.search(result.trim());
      if (!context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          builder: (_, scroll) => ListView.builder(
            controller: scroll,
            itemCount: list.length,
            itemBuilder: (_, i) {
              final b = list[i];
              return ListTile(
                title: Text(b.title),
                subtitle: Text(b.author),
                trailing: IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  onPressed: () async {
                    await shelf.addBooks([b]);
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('已加入：${b.title}')));
                  },
                ),
              );
            },
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('搜索失败：$e')));
    }
  }

  Future<void> _pickWood(BuildContext context) async {
    const themes = {
      'a': 'A 浅橡木',
      'b': 'B 暖棕木',
      'c': 'C 北欧白',
      'd': 'D 黑碳纤',
      'e': 'E 深胡桃',
    };
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('木纹主题'),
        children: [
          for (final e in themes.entries)
            SimpleDialogOption(
              onPressed: () {
                shelf.setWoodTheme(e.key);
                Navigator.pop(ctx);
              },
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset('assets/shelf/wood_${e.key}2.png',
                        width: 56, height: 36, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  Text(e.value),
                  const Spacer(),
                  if (shelf.woodTheme == e.key) const Icon(Icons.check_rounded),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showNetLog(BuildContext context) async {
    final lines = await AppInit.instance.store.readNetLog(limit: 120);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, scroll) => ListView.builder(
          controller: scroll,
          itemCount: lines.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(lines[i], style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
          ),
        ),
      ),
    );
  }
}
