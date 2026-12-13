import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../state/shelf_controller.dart';
import '../../theme/app_theme.dart';

/// 头像点击 → 番茄 ID 登录 / JSON 导入（M3 对话框，缩放+淡入转场）
Future<void> showLoginDialog(BuildContext context, ShelfController shelf) {
  final controller = TextEditingController(text: shelf.profile.tomatoId);
  final jsonController = TextEditingController();
  bool working = false;
  bool importMode = false;
  String? error;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'login',
    barrierColor: Colors.black54,
    transitionDuration: Motion.normal,
    pageBuilder: (ctx, _, __) {
      return StatefulBuilder(builder: (ctx, setState) {
        final scheme = Theme.of(ctx).colorScheme;
        return Center(
          child: AlertDialog(
            icon: Icon(Icons.account_circle_rounded, size: 44, color: scheme.primary),
            title: const Text('同步番茄书架'),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSwitcher(
                    duration: Motion.normal,
                    switchInCurve: Motion.emphasized,
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SizeTransition(sizeFactor: a, child: c),
                    ),
                    child: importMode
                        ? TextField(
                            key: const ValueKey('json'),
                            controller: jsonController,
                            minLines: 4,
                            maxLines: 8,
                            decoration: const InputDecoration(
                              hintText: '粘贴 fqcli author_bookshelf 的 JSON 输出',
                            ),
                          )
                        : TextField(
                            key: const ValueKey('id'),
                            controller: controller,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(
                              labelText: '番茄 ID',
                              hintText: '例如 66292947550（番茄 UID）',
                              helperText: '番茄 App → 我的 → 设置 → 关于 → 狂点版本号',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => setState(() => importMode = !importMode),
                        icon: Icon(importMode ? Icons.badge_outlined : Icons.data_object_rounded, size: 18),
                        label: Text(importMode ? '改为输入 UID' : '或粘贴 JSON 导入'),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => _showUidHelp(ctx),
                        icon: const Icon(Icons.help_outline_rounded, size: 18),
                        label: const Text('怎么拿 UID？'),
                      ),
                    ],
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(error!, style: TextStyle(color: scheme.error, fontSize: 12)),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
              FilledButton(
                onPressed: working
                    ? null
                    : () async {
                        setState(() {
                          working = true;
                          error = null;
                        });
                        try {
                          if (importMode) {
                            await shelf.importShelfJson(jsonController.text);
                          } else {
                            await shelf.loginWithTomatoId(controller.text.trim());
                          }
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('已同步 ${shelf.allShelf.length} 本')),
                          );
                        } catch (e) {
                          setState(() => error = '$e');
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
          ),
        );
      });
    },
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Motion.spring);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(curved), child: child),
      );
    },
  );
}


/// 番茄 UID 获取方式（About 页狂点版本号）
void _showUidHelp(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      Widget step(int i, String text, {String? code}) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: scheme.secondaryContainer,
                  child: Text('$i',
                      style: TextStyle(fontSize: 12, color: scheme.onSecondaryContainer)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(text, style: const TextStyle(fontSize: 13.5, height: 1.45)),
                      if (code != null)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(code,
                              style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('获取番茄 UID', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('UID 是番茄账号的数字 ID，用来同步书架。',
                  style: TextStyle(fontSize: 12, color: scheme.outline)),
              const SizedBox(height: 12),
              step(1, '打开番茄小说 App，右下角进入「我的」'),
              step(2, '点右上角「设置」（齿轮图标）'),
              step(3, '滑到最底部，点「关于番茄」/「关于我们」'),
              step(4, '在版本号上连续快速点击 5～10 下', code: '例如：6.0.0'),
              step(5, '弹窗出现「UID：1234567890123456789」，长按复制'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('说明', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(
                      '• 该弹窗还常一并显示设备 ID、渠道、版本号，排障时有用。\n'
                      '• 部分版本入口为「设置 → 关于」里的「版本信息」一行，或需连点顶部 Logo。\n'
                      '• UID = 账号 id；作者页的 author_id 是另一个数字。本项目书架同步走的是'
                      ' author_bookshelf（作者作品书架）公开接口，输入普通账号 UID 可能返回空；'
                      '此时可用「粘贴 JSON 导入」兜底。\n'
                      '• 若后续接入 passport 登录，同一 UID 即可用于个人书架/阅读进度同步。',
                      style: TextStyle(fontSize: 12, height: 1.6, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
