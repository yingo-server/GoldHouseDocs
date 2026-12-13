import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../theme/app_theme.dart';

/// 统计：书架规模、本地化进度、缓存体积、刷新时间
class StatsPage extends StatefulWidget {
  const StatsPage({super.key});
  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  int _cached = 0;
  int _chapters = 0;
  int _bytes = 0;
  int _complete = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final shelf = AppInit.instance.shelf;
    var cached = 0, chapters = 0, complete = 0;
    for (final b in shelf.allShelf) {
      final list = await AppInit.instance.store.cachedChapters(b.id);
      cached += list.length;
      chapters += b.totalChapters;
      if (b.totalChapters > 0 && list.length >= b.totalChapters) complete++;
      for (final c in list) {
        _bytes += c.content.length * 3; // UTF-8 中文约 3 字节
      }
    }
    if (!mounted) return;
    setState(() {
      _cached = cached;
      _chapters = chapters;
      _complete = complete;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shelf = AppInit.instance.shelf;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget card(String title, List<Widget> rows) => Card.filled(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(title, style: text.titleMedium), const SizedBox(height: 12), ...rows],
            ),
          ),
        );

    Widget kv(String k, String v, {IconData? icon}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: scheme.onSurfaceVariant),
                const SizedBox(width: 8),
              ],
              Expanded(child: Text(k, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant))),
              Text(v, style: text.titleSmall),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('统计')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          card('书架', [
            kv('书籍', '${shelf.allShelf.length} 本', icon: Icons.library_books_rounded),
            kv('总章节', '$_chapters 章', icon: Icons.format_list_numbered_rounded),
            kv('已完成全本', '$_complete 本', icon: Icons.offline_pin_rounded),
            kv('已本地化章节', '$_cached 章', icon: Icons.download_done_rounded),
          ]),
          const SizedBox(height: 12),
          card('存储', [
            kv('正文字数', '${(_bytes / 3).toStringAsFixed(0)} 字', icon: Icons.text_snippet_rounded),
            kv('估算占用', '${(_bytes / 1048576).toStringAsFixed(1)} MB', icon: Icons.storage_rounded),
          ]),
          const SizedBox(height: 12),
          card('同步', [
            kv('上次刷新',
                shelf.lastRefreshAt == null ? '未刷新' : shelf.lastRefreshAt.toString().substring(0, 16),
                icon: Icons.sync_rounded),
            kv('设备', AppInit.instance.devices.deviceId, icon: Icons.phone_android_rounded),
            kv('UID', shelf.profile.tomatoId.isEmpty ? '未设置' : shelf.profile.tomatoId,
                icon: Icons.badge_outlined),
          ]),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('重新统计'),
          ),
        ],
      ),
    );
  }
}
