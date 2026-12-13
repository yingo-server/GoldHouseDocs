import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../models/book.dart';
import '../../theme/app_theme.dart';
import '../toc_page.dart';

/// 长按封面 → 简介。点开封面则直接阅读（不经过这里）。
Future<void> showBookDetailSheet(BuildContext context, Book book) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final text = Theme.of(ctx).textTheme;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: M3Shape.image,
                  child: book.cover.isEmpty
                      ? Container(
                          width: 96,
                          height: 132,
                          color: scheme.surfaceContainerHighest,
                          child: Icon(Icons.menu_book_rounded,
                              color: scheme.onSurfaceVariant),
                        )
                      : Image.network(book.cover, width: 96, height: 132, fit: BoxFit.cover),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.title, style: text.titleLarge),
                      const SizedBox(height: 6),
                      Text(book.author, style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      )),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MetaChip(label: '${book.totalChapters} 章'),
                          if (book.wordCount > 0)
                            _MetaChip(label: '${(book.wordCount / 10000).toStringAsFixed(1)} 万字'),
                          _MetaChip(
                            label: book.offlineComplete ? '本地已备' : '未完成',
                            highlighted: book.offlineComplete,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () {
                      Navigator.pop(ctx);
                      AppInit.instance.bookSync.ensureBook(book);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('已开始全本缓存')),
                      );
                    },
                    child: const Text('全本缓存'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => TocPage(book: book),
                      ));
                    },
                    child: const Text('目录'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => TocPage(book: book),
                      ));
                    },
                    child: const Text('开始阅读'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('简介', style: text.titleMedium),
            const SizedBox(height: 8),
            Text(
              book.abstract.isEmpty ? '暂无简介' : book.abstract,
              style: text.bodyMedium?.copyWith(height: 1.7),
            ),
          ],
        ),
      );
    },
  );
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label, this.highlighted = false});
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted ? scheme.secondaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(M3Shape.small),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: highlighted ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
