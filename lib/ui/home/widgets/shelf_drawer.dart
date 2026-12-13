import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../models/book.dart';
import '../../theme/app_theme.dart';
import 'login_dialog.dart';

/// 左侧抽屉（M3 NavigationDrawer）：
///  · 头像（未登录占位 / 登录后 profile.avatar）+ 昵称 + UID
///  · 「全部书架 / 近期书架」横排 SegmentedButton
///  · 底部状态区：同步时间 / 已缓存章节 / 磁盘
///  · 重新同步按钮
class ShelfDrawer extends StatefulWidget {
  const ShelfDrawer({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  State<ShelfDrawer> createState() => _ShelfDrawerState();
}

class _ShelfDrawerState extends State<ShelfDrawer> {
  /// 磁盘描述只取一次（避免每帧重新 await）
  late final Future<String> _disk = _describeDisk();
  bool _syncing = false;

  Future<String> _describeDisk() async {
    try {
      return await AppInit.instance.store.describe();
    } catch (_) {
      return '本地库';
    }
  }

  Future<void> _resync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final n = await AppInit.instance.sync.syncNow();
      messenger.showSnackBar(SnackBar(content: Text('已同步 $n 本')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('同步失败：$e')));
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final shelf = AppInit.instance.shelf;

    // 未使用 NavigationDrawerDestination（栏目用 SegmentedButton），
    // selectedIndex 在 3.27 是非空字段，保持默认 0 即可。
    return NavigationDrawer(
      children: [
        // ---- 账号区
        AnimatedBuilder(
          animation: shelf,
          builder: (context, _) {
            final profile = shelf.profile;
            final loggedIn = profile.loggedIn;
            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(M3Shape.large),
                onTap: () => showLoginDialog(context, shelf),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      _Avatar(profile: profile),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loggedIn
                                  ? (profile.nickname.isEmpty ? '已登录' : profile.nickname)
                                  : '未登录',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              loggedIn
                                  ? 'UID ${profile.tomatoId.isEmpty ? "—" : profile.tomatoId}'
                                  : '点击设置番茄 UID',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        // ---- 书架切换
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: AnimatedBuilder(
            animation: shelf,
            builder: (context, _) => SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment<int>(
                    value: 0,
                    icon: const Icon(Icons.library_books_rounded, size: 18),
                    label: Text('全部 ${shelf.allShelf.length}'),
                  ),
                  ButtonSegment<int>(
                    value: 1,
                    icon: const Icon(Icons.history_rounded, size: 18),
                    label: Text('近期 ${shelf.recentShelf.length}'),
                  ),
                ],
                selected: <int>{widget.selected},
                onSelectionChanged: (s) => widget.onSelect(s.first),
              ),
            ),
          ),
        ),

        const Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: Divider(),
        ),

        // ---- 状态区
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 6),
          child: Text(
            '运行状态',
            style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        AnimatedBuilder(
          animation: shelf,
          builder: (context, _) {
            final sync = AppInit.instance.sync;
            final last = sync.lastSync;
            return Column(
              children: [
                ListTile(
                  leading: Icon(
                    sync.busy ? Icons.sync_rounded : Icons.sync_problem_rounded,
                    color: sync.busy ? scheme.primary : null,
                  ),
                  title: const Text('书架同步'),
                  subtitle: Text(
                    last == null
                        ? '尚未同步'
                        : '${_ago(last)} · 共 ${sync.syncCount} 次',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.offline_pin_rounded),
                  title: const Text('已缓存章节'),
                  subtitle: Text('${shelf.totalCached} 章 · ${shelf.allShelf.length} 本'),
                  trailing: Badge.count(
                    count: shelf.totalCached,
                    isLabelVisible: shelf.totalCached > 0,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.storage_rounded),
                  title: const Text('本地库'),
                  subtitle: FutureBuilder<String>(
                    future: _disk,
                    builder: (context, snapshot) => Text(
                      snapshot.data ?? '读取中',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            );
          },
        ),

        const Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: Divider(),
        ),

        // ---- 操作区
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _syncing ? null : _resync,
                  icon: _syncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('重新同步'),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    shelf.toggleShelfSkin();
                    Navigator.of(context).maybePop();
                  },
                  icon: Icon(
                    shelf.classicShelf
                        ? Icons.grid_view_rounded
                        : Icons.view_agenda_rounded,
                    size: 18,
                  ),
                  label: Text(shelf.classicShelf ? '现代书架' : '拟物书架'),
                ),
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
    if (d.inDays < 1) return '${d.inHours} 小时前';
    return '${d.inDays} 天前';
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final loggedIn = profile.loggedIn;
    final hasAvatar = loggedIn && profile.avatar.isNotEmpty;
    return CircleAvatar(
      radius: 27,
      backgroundColor:
          loggedIn ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      foregroundColor:
          loggedIn ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      foregroundImage: hasAvatar ? NetworkImage(profile.avatar) : null,
      child: Icon(
        loggedIn ? Icons.person_rounded : Icons.person_outline_rounded,
        color: loggedIn ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      ),
    );
  }
}
