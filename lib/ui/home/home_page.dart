import 'dart:async';

import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../../state/shelf_controller.dart';
import '../reader/reader_page.dart';
import '../debug/diag_page.dart';
import '../theme/app_theme.dart';
import 'stats_page.dart';
import 'sync_progress_page.dart';
import 'toc_page.dart';
import 'widgets/book_detail_sheet.dart';
import 'widgets/book_tile.dart';
import 'widgets/login_dialog.dart';
import 'widgets/shelf_board.dart';
import 'widgets/shelf_drawer.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _tab = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 前台每 30 分钟检查一次元数据
    _refreshTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      AppInit.instance.shelf.refreshMetadata(force: true);
    });
    // 启动时检查一次
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppInit.instance.shelf.refreshMetadata();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppInit.instance.shelf.refreshMetadata(); // TTL 内自动跳过
    }
  }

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
              tooltip: '菜单',
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => _scaffold.currentState?.openDrawer(),
            ),
            title: AnimatedSwitcher(
              duration: M3Duration.medium2,
              switchInCurve: M3Easing.emphasizedDecelerate,
              switchOutCurve: M3Easing.standardAccelerate,
              child: Text(
                _tab == 0 ? '全部书架' : '近期书架',
                key: ValueKey(_tab),
              ),
            ),
            actions: [
              IconButton(
                tooltip: '切换布局',
                icon: Icon(shelf.classicShelf
                    ? Icons.grid_view_rounded
                    : Icons.view_agenda_rounded),
                onPressed: shelf.toggleShelfSkin,
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (v) async {
                  switch (v) {
                    case 'sync':
                      final n = await AppInit.instance.sync.syncNow();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('已同步 $n 本')),
                      );
                      break;
                    case 'uid':
                      await showLoginDialog(context, shelf);
                      break;
                    case 'wood':
                      await _pickWood(context);
                      break;
                    case 'log':
                      await _showNetLog(context);
                      break;
                    case 'stats':
                      await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const StatsPage(),
                      ));
                      break;
                    case 'diag':
                      await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const DiagPage(),
                      ));
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'sync', child: Text('同步书架')),
                  const PopupMenuItem(value: 'uid', child: Text('番茄 UID')),
                  if (shelf.classicShelf)
                    const PopupMenuItem(value: 'wood', child: Text('木纹主题')),
                  const PopupMenuItem(value: 'log', child: Text('网络日志')),
                  const PopupMenuItem(value: 'stats', child: Text('统计')),
                  const PopupMenuItem(value: 'diag', child: Text('诊断')),
                ],
              ),
            ],
          ),
          body: AnimatedSwitcher(
            duration: M3Duration.medium4,
            switchInCurve: M3Easing.emphasizedDecelerate,
            switchOutCurve: M3Easing.standardAccelerate,
            child: shelf.loading
                ? _loading(key: const ValueKey('loading'))
                : books.isEmpty
                    ? _empty(key: const ValueKey('empty'))
                    : shelf.classicShelf
                        ? ShelfBoard(
                            key: ValueKey('board-$_tab'),
                            woodTheme: shelf.woodTheme,
                            books: books,
                            onTap: (b) => _open(b),
                            onLongPress: (b) => showBookDetailSheet(context, b),
                          )
                        : _grid(books, key: ValueKey('grid-$_tab')),
          ),
          floatingActionButton: books.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _open(books.first),
                  icon: const Icon(Icons.auto_stories_rounded),
                  label: const Text('继续阅读'),
                ),
        );
      },
    );
  }

  Widget _grid(List<Book> books, {Key? key}) {
    final width = MediaQuery.of(context).size.width;
    final cross = width > 1000 ? 6 : (width > 700 ? 5 : 3);
    return GridView.builder(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cross,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.56,
      ),
      itemCount: books.length,
      itemBuilder: (context, i) => BookTile(
        book: books[i],
        index: i,
        onTap: () => _open(books[i]),
        onLongPress: () => showBookDetailSheet(context, books[i]),
      ),
    );
  }

  Widget _loading({Key? key}) => GridView.builder(
        key: key,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.56,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => const BookTileSkeleton(),
      );

  Widget _empty({Key? key}) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      key: key,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_stories_outlined, size: 72, color: scheme.onSurfaceVariant),
            const SizedBox(height: 20),
            Text('书架还是空的', style: text.titleLarge),
            const SizedBox(height: 8),
            Text(
              '设置番茄 UID 后自动同步书架',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => showLoginDialog(context, shelf),
              icon: const Icon(Icons.login_rounded),
              label: const Text('设置 UID'),
            ),
          ],
        ),
      ),
    );
  }

  /// 点开封面：已落地→直接读；未落地→同步进度页（100% 自动进入）
  void _open(Book book) {
    final p = shelf.progressOf(book.id);
    if (p >= 0.999) {
      Navigator.of(context).push(PageRouteBuilder(
        transitionDuration: M3Duration.medium2,
        pageBuilder: (_, __, ___) => ReaderPage(book: book),
      ));
    } else {
      Navigator.of(context).push(PageRouteBuilder(
        transitionDuration: M3Duration.medium2,
        pageBuilder: (_, __, ___) => SyncProgressPage(book: book),
      ));
    }
  }

  Future<void> _pickWood(BuildContext context) async {
    const themes = {'a': '浅橡木', 'b': '暖棕木', 'c': '北欧白', 'd': '黑碳纤', 'e': '深胡桃'};
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in themes.entries)
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(M3Shape.small),
                  child: Image.asset('assets/shelf/wood_${e.key}2.webp',
                      width: 48, height: 32, fit: BoxFit.cover),
                ),
                title: Text(e.value),
                trailing: shelf.woodTheme == e.key ? const Icon(Icons.check_rounded) : null,
                onTap: () {
                  shelf.setWoodTheme(e.key);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNetLog(BuildContext context) async {
    final lines = await AppInit.instance.store.readNetLog(limit: 120);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, scroll) => ListView.builder(
          controller: scroll,
          itemCount: lines.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(lines[i],
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    )),
          ),
        ),
      ),
    );
  }
}
