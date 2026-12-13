import 'dart:async';

import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../reader/reader_page.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';

/// 首次点开某本书：全本落地进度页。满 100% 后自动进入阅读。
class SyncProgressPage extends StatefulWidget {
  const SyncProgressPage({super.key, required this.book});

  final Book book;

  @override
  State<SyncProgressPage> createState() => _SyncProgressPageState();
}

class _SyncProgressPageState extends State<SyncProgressPage> {
  bool _entered = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    AppInit.instance.shelf.addListener(_maybeEnter);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    AppInit.instance.shelf.removeListener(_maybeEnter);
    super.dispose();
  }

  Future<void> _start() async {
    if (_started || !mounted) return;
    _started = true;
    try {
      await AppInit.instance.bookSync.ensureBook(widget.book);
    } catch (_) {
      // 失败信息由 BookSync.errorOf 提供
    }
    if (!mounted) return;
    _maybeEnter();
  }

  /// 100% → 自动进入阅读（用户无需再点）
  void _maybeEnter() {
    if (!mounted || _entered) return;
    final sync = AppInit.instance.bookSync;
    final done = sync.isComplete(widget.book.id) ||
        AppInit.instance.shelf.progressOf(widget.book.id) >= 0.999;
    if (!done) return;
    _entered = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ReaderPage(book: widget.book)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final sync = AppInit.instance.bookSync;

    return Scaffold(
      appBar: AppBar(title: Text(widget.book.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: AnimatedBuilder(
        animation: AppInit.instance.shelf,
        builder: (context, _) {
          final p = sync.progressOf(widget.book.id).clamp(0.0, 1.0).toDouble();
          final err = sync.errorOf(widget.book.id);
          final pct = (p * 100).floor();
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 132,
                    height: 190,
                    child: BookCover(
                      book: widget.book,
                      heroTag: 'cover-${widget.book.id}',
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    '正在本地化全书',
                    style: text.titleMedium?.copyWith(color: scheme.onSurface),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$pct% · 共 ${widget.book.totalChapters} 章',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(M3Shape.extraSmall),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: p),
                      duration: M3Duration.medium4,
                      curve: M3Easing.emphasizedDecelerate,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v <= 0 ? null : v,
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '全书落地完成后自动进入阅读，可返回书架稍后继续',
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: M3Shape.card,
                      ),
                      child: Text(
                        '同步异常：$err',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        _started = false;
                        unawaited(_start());
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('重试'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('返回书架'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
