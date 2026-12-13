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
                              hintText: '例如 66292947550（作者/用户 ID）',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(() => importMode = !importMode),
                    icon: Icon(importMode ? Icons.badge_outlined : Icons.data_object_rounded, size: 18),
                    label: Text(importMode ? '改为输入番茄 ID' : '或粘贴 JSON 导入（签名未接入时）'),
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
