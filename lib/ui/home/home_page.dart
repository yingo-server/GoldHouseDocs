import 'dart:async';

import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../../state/shelf_controller.dart';
import '../debug/diag_page.dart';
import '../reader/reader_page.dart';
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
  final GlobalKey<ScaffoldState> _scaffold = GlobalKey<ScaffoldState>();
  int _tab = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      unawaited(AppInit.instance.shelf.refreshMetadata(force: true));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(AppInit.instance.shelf.refreshMetadata());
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
      unawaited(AppInit.instance.shelf.refreshMetadata());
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
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.25),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Text(
                _tab == 0 ? '全部书架' : '近期书架',
                key: ValueKey<int>(_tab),
              ),
            ),
            actions: [
              IconButton(
                tooltip: shelf.classicShelf ? '切换为现代书架' : '切换为拟物书架',
                icon: Icon(
                  shelf.classicShelf
                      ? Icons.grid_view_rounded
                      : Icons.view_agenda_rounded,
                ),
                onPressed: () => unawaited(shelf.toggleShelfSkin()),
              ),
              PopupMenuButton<String>(
                tooltip: '更多',
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (v) => _onMenu(v),
                itemBuilder: (context) => [
                  const PopupMenuItem<String>(
                    value: 'sync',
                    child: Text('同步书架'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'uid',
                    child: Text('番茄 UID'),
                  ),
                  if (shelf.classicShelf)
                    const PopupMenuItem<String>(
                      value: 'wood',
                      child: Text('木纹主题'),
                    ),
                  const PopupMenuItem<String>(
                    value: 'log',
                    child: Text('网络日志'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'stats',
                    child: Text('统计'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'diag',
                    child: Text('诊断'),
                  ),
                ],
              ),
            ],
          ),
          body: AnimatedSwitcher(
            duration: M3Duration.medium3,
            switchInCurve: M3Easing.emphasizedDecelerate,
            switchOutCurve: M3Easing.standardAccelerate,
            // 同一本书在“旧/新”两个列表里都有 Hero 会造成 tag 冲突：
            // 正在退场的子树统一关闭 Hero。
            layoutBuilder: (currentChild, previousChildren) => Stack(
              fit: StackFit.expand,
              children: [
                for (final child in previousChildren)
                  HeroMode(enabled: false, child: child),
                if (currentChild != null) currentChild,
              ],
            ),
            child: shelf.loading
                ? _loading(key: const ValueKey<String>('loading'))
                : books.isEmpty
                    ? _empty(key: const ValueKey<String>('empty'))
                    : _body(books),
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

  Widget _body(List<Book> books) {
    final key = ValueKey<String>('body-$_tab-${shelf.classicShelf}');
    final child = shelf.classicShelf
        ? ShelfBoard(
            key: key,
            woodTheme: shelf.woodTheme,
            books: books,
            onTap: _open,
            onLongPress: (b) => showBookDetailSheet(context, b),
          )
        : _grid(books, key: key);
    return RefreshIndicator(
      onRefresh: () async {
        await AppInit.instance.sync.syncNow();
      },
      child: child,
    );
  }

  Widget _grid(List<Book> books, {Key? key}) {
    final width = MediaQuery.sizeOf(context).width;
    final cross = width > 1200 ? 7 : (width > 900 ? 6 : (width > 600 ? 4 : 3));
    return GridView.builder(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cross,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        // 只有封面：2:3 的卡片，不再为文字预留高度
        childAspectRatio: 0.66,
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

  Widget _loading({Key? key}) {
    final width = MediaQuery.sizeOf(context).width;
    final cross = width > 1200 ? 7 : (width > 900 ? 6 : (width > 600 ? 4 : 3));
    return GridView.builder(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cross,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.66,
      ),
      itemCount: 9,
      itemBuilder: (_, __) => const BookTileSkeleton(),
    );
  }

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
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_stories_outlined,
                size: 40,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text('书架还是空的', style: text.titleLarge?.copyWith(color: scheme.onSurface)),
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

  /// 点开封面：已满 100% → 阅读器；未满 → 同步进度页（满 100% 自动进阅读）
  void _open(Book book) {
    final progress = shelf.progressOf(book.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => progress >= 0.999
            ? ReaderPage(book: book)
            : SyncProgressPage(book: book),
      ),
    );
  }

  Future<void> _onMenu(String value) async {
    switch (value) {
      case 'sync':
        final n = await AppInit.instance.sync.syncNow();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已同步 $n 本')),
        );
        break;
      case 'uid':
        await showLoginDialog(context, shelf);
        break;
      case 'wood':
        await _pickWood();
        break;
      case 'log':
        await _showNetLog();
        break;
      case 'stats':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const StatsPage()),
        );
        break;
      case 'diag':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const DiagPage()),
        );
        break;
    }
  }

  Future<void> _pickWood() async {
    const themes = <String, String>{
      'a': '浅橡木',
      'b': '暖棕木',
      'c': '北欧白',
      'd': '黑碳纤',
      'e': '深胡桃',
    };
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final text = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: Text('木纹主题', style: text.titleMedium),
                ),
                for (final entry in themes.entries)
                  ListTile(
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(M3Shape.medium)),
                    ),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(M3Shape.small),
                      child: Image.asset(
                        'assets/shelf/wood_${entry.key}2.webp',
                        width: 48,
                        height: 32,
                        fit: BoxFit.cover,
                        errorBuilder: (context, _, __) => SizedBox(
                          width: 48,
                          height: 32,
                          child: ColoredBox(color: scheme.surfaceContainerHighest),
                        ),
                      ),
                    ),
                    title: Text(entry.value),
                    trailing: shelf.woodTheme == entry.key
                        ? Icon(Icons.check_rounded, color: scheme.primary)
                        : null,
                    onTap: () {
                      unawaited(shelf.setWoodTheme(entry.key));
                      Navigator.of(ctx).maybePop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showNetLog() async {
    final lines = await AppInit.instance.store.readNetLog(limit: 120);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (context, scrollController) {
          final text = Theme.of(context).textTheme;
          final scheme = Theme.of(context).colorScheme;
          return ListView.builder(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: lines.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                lines[i],
                style: text.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
