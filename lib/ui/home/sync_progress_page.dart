import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../models/book.dart';
import '../reader/reader_page.dart';
import '../theme/app_theme.dart';

/// 首次点开某本书：全本落地进度页。100% 后自动进入阅读。
class SyncProgressPage extends StatefulWidget {
  const SyncProgressPage({super.key, required this.book});
  final Book book;

  @override
  State<SyncProgressPage> createState() => _SyncProgressPageState();
}

class _SyncProgressPageState extends State<SyncProgressPage> {
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await AppInit.instance.bookSync.ensureBook(widget.book);
    if (!mounted) return;
    if (AppInit.instance.bookSync.isComplete(widget.book.id) && !_entered) {
      _entered = true;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: M3Duration.medium2,
        pageBuilder: (_, __, ___) => ReaderPage(book: widget.book),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final sync = AppInit.instance.bookSync;
    return Scaffold(
      appBar: AppBar(title: Text(widget.book.title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: AnimatedBuilder(
            animation: AppInit.instance.shelf,
            builder: (context, _) {
              final p = sync.progressOf(widget.book.id);
              final err = sync.errorOf(widget.book.id);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Hero(
                    tag: 'cover-${widget.book.id}',
                    child: ClipRRect(
                      borderRadius: M3Shape.image,
                      child: widget.book.cover.isEmpty
                          ? Container(
                              width: 140,
                              height: 190,
                              color: scheme.surfaceContainerHighest,
                              child: Icon(Icons.menu_book_rounded,
                                  color: scheme.onSurfaceVariant),
                            )
                          : Image.network(widget.book.cover,
                              width: 140, height: 190, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text('正在本地化全书', style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    '${(p * 100).floor()}% · ${widget.book.totalChapters} 章',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(M3Shape.extraSmall),
                    child: LinearProgressIndicator(value: p == 0 ? null : p),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 16),
                    Text(err,
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(color: scheme.error)),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: _start,
                      child: const Text('重试'),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
