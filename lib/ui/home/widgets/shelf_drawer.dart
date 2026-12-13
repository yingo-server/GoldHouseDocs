import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../theme/app_theme.dart';
import 'login_dialog.dart';

/// 侧边栏（M3）：头部账号 + 横排栏目（SegmentedButton）+ 底部状态。
class ShelfDrawer extends StatelessWidget {
  const ShelfDrawer({super.key, required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final shelf = AppInit.instance.shelf;

    return NavigationDrawer(
      selectedIndex: null,
      onDestinationSelected: (_) {},
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(M3Shape.large),
            onTap: () => showLoginDialog(context, shelf),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: AnimatedBuilder(
                animation: shelf,
                builder: (context, _) {
                  final p = shelf.profile;
                  return Row(
                    children: [
                      Hero(
                        tag: 'avatar',
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: p.loggedIn
                              ? scheme.primaryContainer
                              : scheme.surfaceContainerHighest,
                          foregroundImage: (p.loggedIn && p.avatar.isNotEmpty)
                              ? NetworkImage(p.avatar)
                              : null,
                          child: Icon(
                            p.loggedIn ? Icons.person_rounded : Icons.person_outline_rounded,
                            color: p.loggedIn
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.loggedIn ? (p.nickname.isEmpty ? '已登录' : p.nickname) : '未登录',
                              style: text.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              p.loggedIn ? 'UID ${p.tomatoId}' : '点击设置番茄 UID',
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AnimatedBuilder(
            animation: shelf,
            builder: (context, _) => SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.library_books_rounded, size: 18),
                  label: Text('全部 ${shelf.allShelf.length}'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: Text('近期 ${shelf.recentShelf.length}'),
                ),
              ],
              selected: {selected},
              onSelectionChanged: (s) => onSelect(s.first),
              showSelectedIcon: false,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Divider(),
        ),
        AnimatedBuilder(
          animation: shelf,
          builder: (context, _) => Column(
            children: [
              ListTile(
                leading: const Icon(Icons.sync_rounded),
                title: const Text('自动同步'),
                subtitle: Text(
                  AppInit.instance.sync.lastSync == null
                      ? '待触发'
                      : '${AppInit.instance.sync.syncCount} 次 · ${_ago(AppInit.instance.sync.lastSync!)}',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.download_done_rounded),
                title: const Text('已落地章节'),
                subtitle: Text('${shelf.totalCached} 章'),
              ),
              ListTile(
                leading: const Icon(Icons.storage_rounded),
                title: const Text('本地库'),
                subtitle: const Text('SQLite / IndexedDB'),
              ),
            ],
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => AppInit.instance.sync.syncNow(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('重新同步书架'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: '账号',
                onPressed: () => showLoginDialog(context, shelf),
                icon: const Icon(Icons.manage_accounts_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return '刚刚';
    if (d.inHours < 1) return '${d.inMinutes} 分钟前';
    return '${d.inHours} 小时前';
  }
}
