import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../models/book.dart';
import '../../theme/app_theme.dart';

/// 拟物书架：整页木纹背景 + 通栏隔板 + 书竖立站在隔板上（无文字说明）。
class ShelfBoard extends StatelessWidget {
  const ShelfBoard({
    super.key,
    required this.books,
    required this.onTap,
    required this.onLongPress,
    this.woodTheme = 'a',
    this.perShelf = 4,
  });

  final List<Book> books;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;
  final String woodTheme;
  final int perShelf;

  static const _rowHeight = 250.0;
  static const _plankHeight = 16.0;
  static const _bookHeight = 196.0;

  @override
  Widget build(BuildContext context) {
    final rows = <List<Book>>[];
    for (var i = 0; i < books.length; i += perShelf) {
      rows.add(books.skip(i).take(perShelf).toList());
    }
    return Stack(
      children: [
        // 整页木纹底
        Positioned.fill(
          child: Image.asset(
            'assets/shelf/wood_${woodTheme}2.webp',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFD9C3A1)),
          ),
        ),
        ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: rows.length + 1,
          itemBuilder: (context, r) {
            if (r == rows.length) return const SizedBox(height: 96);
            return _ShelfRow(
              books: rows[r],
              index: r,
              woodTheme: woodTheme,
              height: _rowHeight,
              plankHeight: _plankHeight,
              bookHeight: _bookHeight,
              onTap: onTap,
              onLongPress: onLongPress,
            );
          },
        ),
      ],
    );
  }
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({
    required this.books,
    required this.index,
    required this.woodTheme,
    required this.height,
    required this.plankHeight,
    required this.bookHeight,
    required this.onTap,
    required this.onLongPress,
  });

  final List<Book> books;
  final int index;
  final String woodTheme;
  final double height;
  final double plankHeight;
  final double bookHeight;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          // 书：底部对齐隔板上沿
          Positioned(
            left: 16,
            right: 16,
            bottom: plankHeight,
            height: bookHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < books.length; i++) ...[
                  Expanded(child: _Book(book: books[i], onTap: onTap, onLongPress: onLongPress)),
                  if (i != books.length - 1) const SizedBox(width: 10),
                ],
                // 空位补齐，保证 4 本时宽度一致
                for (var i = books.length; i < 4; i++) ...[
                  const SizedBox(width: 10),
                  const Expanded(child: SizedBox()),
                ],
              ],
            ),
          ),
          // 通栏隔板
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: plankHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFC7A477), Color(0xFF9A7346), Color(0xFF6E4E2C)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
                border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.18))),
              ),
            ),
          ),
          // 隔板下方阴影（营造纵深）
          Positioned(
            left: 0,
            right: 0,
            bottom: -14,
            height: 14,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withValues(alpha: 0.22), Colors.transparent],
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            bottom: plankHeight + 4,
            child: Text(
              '${index + 1}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.15),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 书：满幅封面、圆角、投影，未缓存时压暗并显示百分比
class _Book extends StatelessWidget {
  const _Book({required this.book, required this.onTap, required this.onLongPress});
  final Book book;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = AppInit.instance.shelf.progressOf(book.id);
    final complete = p >= 0.999;
    return GestureDetector(
      onTap: () => onTap(book),
      onLongPress: () => onLongPress(book),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3), bottom: Radius.circular(2)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.42), blurRadius: 9, offset: const Offset(2, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3), bottom: Radius.circular(2)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: 'cover-${book.id}',
                child: book.cover.isEmpty
                    ? const ColoredBox(color: Color(0xFFCDC0AE))
                    : CachedNetworkImage(
                        imageUrl: book.cover,
                        fit: BoxFit.cover,
                        fadeInDuration: M3Duration.short4,
                        placeholder: (_, __) => const ColoredBox(color: Color(0xFFCDC0AE)),
                        errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFFCDC0AE)),
                      ),
              ),
              if (!complete) ...[
                const ColoredBox(color: Color(0x8C000000)),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${(p * 100).floor()}%',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: p,
                            minHeight: 3,
                            backgroundColor: Colors.white24,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
