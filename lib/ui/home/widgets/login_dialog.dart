
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../state/shelf_controller.dart';
import '../../theme/app_theme.dart';

/// 唯一数据入口：设置番茄 UID → 同步书架元数据（不含正文）。
Future<void> showLoginDialog(BuildContext context, ShelfController shelf) {
  final controller = TextEditingController(text: shelf.profile.tomatoId);
  bool working = false;
  String? error;

  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final text = Theme.of(ctx).textTheme;
      return StatefulBuilder(builder: (ctx, setState) {
        return AlertDialog(
          icon: const Icon(Icons.badge_outlined),
          title: const Text('设置番茄 UID'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'UID',
                    hintText: '纯数字，16–19 位（在番茄「关于」页狂点版本号获取）',
                    helperText: '番茄 App → 我的 → 设置 → 关于 → 连续点击版本号',
                  ),
                  onSubmitted: (_) {},
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => _showUidHelp(ctx),
                    icon: const Icon(Icons.help_outline_rounded, size: 18),
                    label: const Text('怎么拿 UID'),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: text.bodySmall?.copyWith(color: scheme.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: working
                  ? null
                  : () async {
                      final uid = controller.text.trim();
                      if (uid.isEmpty) {
                        setState(() => error = 'UID 不能为空');
                        return;
                      }
                      setState(() {
                        working = true;
                        error = null;
                      });
                      try {
                        await shelf.loginWithTomatoId(uid);
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('已同步 ${shelf.allShelf.length} 本')),
                        );
                      } catch (e) {
                        setState(() => error = '同步失败：$e');
                      } finally {
                        if (ctx.mounted) setState(() => working = false);
                      }
                    },
              child: working
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('同步'),
            ),
          ],
        );
      });
    },
  );
}

void _showUidHelp(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final text = Theme.of(ctx).textTheme;
      Widget step(int i, String s) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: scheme.secondaryContainer,
                  child: Text('$i',
                      style: text.labelSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                      )),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(s, style: text.bodyMedium?.copyWith(height: 1.5))),
              ],
            ),
          );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('获取番茄 UID', style: text.headlineSmall),
              const SizedBox(height: 12),
              step(1, '打开番茄小说，右下角进入「我的」'),
              step(2, '点右上角「设置」'),
              step(3, '滑到最底部，点「关于番茄」'),
              step(4, '在版本号上连续快速点击 5～10 下'),
              step(5, '弹窗显示「UID：数字」，长按复制'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(M3Shape.medium),
                ),
                child: Text(
                  '说明\n'
                  '· 弹窗通常同时显示设备 ID、渠道、版本号。\n'
                  '· 部分版本入口在「版本信息」一行，或需连点顶部 Logo。\n'
                  '· UID 是账号 id，与作者 id 不是同一个数字。',
                  style: text.bodySmall?.copyWith(height: 1.7),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
