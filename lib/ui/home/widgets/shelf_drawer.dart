import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../state/shelf_controller.dart';
import '../../theme/app_theme.dart';
import 'login_dialog.dart';

/// 左侧抽屉：空白头像（登录后自动填充） + 横排栏目（全部书架 / 近期书架）
class ShelfDrawer extends StatelessWidget {
  const ShelfDrawer({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final int selected; // 0=全部书架 1=近期书架
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shelf = AppInit.instance.shelf;
    return Drawer(
      child: SafeArea(
        child: AnimatedBuilder(
          animation: shelf,
          builder: (context, _) {
            final p = shelf.profile;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 头像区
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => showLoginDialog(context, shelf),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          Hero(
                            tag: 'avatar',
                            child: _Avatar(profile: p),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AnimatedSwitcher(
                                  duration: Motion.fast,
                                  child: Text(
                                    p.loggedIn ? (p.nickname.isEmpty ? '已登录' : p.nickname) : '点击登录',
                                    key: ValueKey(p.loggedIn),
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.loggedIn ? '番茄 ID：${p.tomatoId}' : '未绑定番茄账号',
                                  style: TextStyle(fontSize: 12, color: scheme.outline),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: scheme.outline),
                        ],
                      ),
                    ),
                  ),
                ),
                const Divider(height: 24),
                // 横排栏目（全部书架 / 近期书架）
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _NavPill(
                        icon: Icons.library_books_rounded,
                        label: '全部书架',
                        count: shelf.allShelf.length,
                        selected: selected == 0,
                        onTap: () => onSelect(0),
                      ),
                      const SizedBox(width: 8),
                      _NavPill(
                        icon: Icons.history_rounded,
                        label: '近期书架',
                        count: shelf.recentShelf.length,
                        selected: selected == 1,
                        onTap: () => onSelect(1),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // 底部：后台状态
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _stat(context, Icons.sync_rounded, '自动同步',
                          AppInit.instance.sync.lastSync == null
                              ? '待触发'
                              : '${AppInit.instance.sync.syncCount} 次 · ${_ago(AppInit.instance.sync.lastSync!)}'),
                      const SizedBox(height: 8),
                      _stat(context, Icons.download_rounded, '已缓存章节', '${shelf.totalCached} 章'),
                      const SizedBox(height: 8),
                      _stat(context, Icons.storage_rounded, '磁盘', 'hive（IndexedDB / 文件）'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => AppInit.instance.sync.syncNow(),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('立即同步'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            onPressed: p.loggedIn
                                ? () => showLoginDialog(context, shelf)
                                : () => showLoginDialog(context, shelf),
                            icon: const Icon(Icons.manage_accounts_rounded),
                            tooltip: '账号',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return '刚刚';
    if (d.inHours < 1) return '${d.inMinutes} 分钟前';
    return '${d.inHours} 小时前';
  }

  Widget _stat(BuildContext context, IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.outline),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, color: scheme.outline)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});
  final dynamic profile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final logged = profile.loggedIn == true;
    final avatar = '${profile.avatar ?? ''}';
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: logged
              ? [scheme.primary, scheme.tertiary]
              : [scheme.surfaceContainerHighest, scheme.surfaceContainerHigh],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipOval(
        child: avatar.isEmpty || !logged
            ? Icon(logged ? Icons.person_rounded : Icons.person_outline_rounded,
                size: 30, color: logged ? Colors.white : scheme.outline)
            : Image.network(avatar, fit: BoxFit.cover, errorBuilder: (_, __, ___) =>
                Icon(Icons.person_rounded, color: scheme.outline)),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: AnimatedContainer(
        duration: Motion.normal,
        curve: Motion.emphasized,
        decoration: BoxDecoration(
          color: selected ? scheme.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, size: 20,
                    color: selected ? scheme.onSecondaryContainer : scheme.outline),
                const SizedBox(height: 4),
                Text(label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? scheme.onSecondaryContainer : scheme.outline,
                    )),
                Text('$count',
                    style: TextStyle(
                      fontSize: 11,
                      color: selected ? scheme.onSecondaryContainer : scheme.outline,
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
