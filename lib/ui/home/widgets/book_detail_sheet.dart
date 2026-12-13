import 'dart:async';

import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../models/book.dart';
import '../../theme/app_theme.dart';
import '../../widgets/book_cover.dart';
import '../../reader/reader_page.dart';
import '../sync_progress_page.dart';
import '../toc_page.dart';

/// 长按封面 → 简介弹层。三个动作：继续阅读 / 目录 / 全本缓存。
Future<void> showBookDetailSheet(BuildContext context, Book book) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _BookDetailSheet(book: book),
  );
}

class _BookDetailSheet extends StatefulWidget {
  const _BookDetailSheet({required this.book});
  final Book book;

  @override
  State<_BookDetailSheet> createState() => _BookDetailSheetState();
}

class _BookDetailSheetState extends State<_BookDetailSheet> {
  bool _caching = false;

  Book get book => widget.book;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final shelf = AppInit.instance.shelf;

    return AnimatedBuilder(
      animation: shelf,
      builder: (context, _) {
        final progress = shelf.progressOf(book.id).clamp(0.0, 1.0).toDouble();
        final complete = progress >= 0.999;
        final words = book.wordCount > 0
            ? '${(book.wordCount / 10000).toStringAsFixed(1)} 万字'
            : '篇幅未知';

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.66,
          minChildSize: 0.42,
          maxChildSize: 0.95,
          builder: (_, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 104,
                    height: 148,
                    child: BookCover(book: book, borderRadius: M3Shape.card),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title.isEmpty ? '未命名' : book.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.headlineSmall?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          book.author.isEmpty ? '佚名' : book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MetaChip(
                              icon: Icons.format_list_numbered_rounded,
                              label: '${book.totalChapters} 章',
                            ),
                            _MetaChip(
                              icon: Icons.notes_rounded,
                              label: words,
                            ),
                            _MetaChip(
                              icon: complete
                                  ? Icons.offline_pin_rounded
                                  : Icons.cloud_download_outlined,
                              label: complete ? '已缓存全本' : '已缓存 ${(progress * 100).floor()}%',
                              highlighted: complete,
                            ),
                          ],
                        ),
                        if (book.lastChapter.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            '最新：${book.lastChapter}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      onPressed: () => _open(context, book, progress),
                      icon: const Icon(Icons.auto_stories_rounded, size: 18),
                      label: Text(complete ? '继续阅读' : '同步后阅读'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.of(context).maybePop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TocPage(book: book),
                          ),
                        );
                      },
                      icon: const Icon(Icons.format_list_bulleted_rounded, size: 18),
                      label: const Text('目录'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    tooltip: '全本缓存',
                    onPressed: _caching ? null : () => _cacheAll(context),
                    icon: _caching
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_for_offline_outlined),
                  ),
                ],
              ),
              if (!complete) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(M3Shape.extraSmall),
                  child: LinearProgressIndicator(
                    value: progress == 0 ? null : progress,
                    minHeight: 5,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text('简介', style: text.titleMedium?.copyWith(color: scheme.onSurface)),
              const SizedBox(height: 8),
              Text(
                book.abstract.isEmpty ? '这本书还没有简介。' : book.abstract,
                style: text.bodyMedium?.copyWith(
                  height: 1.7,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 已满 100% → 阅读器；未满 → 同步进度页（满后自动进阅读）
  void _open(BuildContext context, Book book, double progress) {
    Navigator.of(context).maybePop();
    final route = MaterialPageRoute<void>(
      builder: (_) => progress >= 0.999
          ? ReaderPage(book: book)
          : SyncProgressPage(book: book),
    );
    Navigator.of(context).push(route);
  }

  /// 全本缓存：即使后台服务尚未就绪也不能崩，一律 try/catch 兜住
  Future<void> _cacheAll(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _caching = true);
    try {
      final sync = AppInit.instance.bookSync;
      unawaited(
        sync.ensureBook(book).catchError((Object error) {
          // 后台异常只记录，不抛给 UI
          return Future<void>.value();
        }),
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('已加入全本缓存队列')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('全本缓存启动失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _caching = false);
    }
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.label,
    required this.icon,
    this.highlighted = false,
  });

  final String label;
  final IconData icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = highlighted ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: highlighted ? scheme.secondaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(M3Shape.small),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
            Text(label, style: text.labelMedium?.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}
