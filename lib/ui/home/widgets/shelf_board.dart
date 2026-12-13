
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/book.dart';
import '../../theme/app_theme.dart';
import 'book_tile.dart' show BookTileSkeleton;

/// 拟物书架：代码绘制的木纹背景 + 三层隔板 + 封面叠放。
/// 与「现代卡片」皮肤共用同一批数据，切换只换渲染层。
class ShelfBoard extends StatelessWidget {
  const ShelfBoard({
    super.key,
    required this.books,
    required this.onTap,
    required this.onLongPress,
    this.woodTheme = 'a',
  });

  final List<Book> books;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  /// 木纹主题：a 浅橡木 / b 暖棕木 / c 北欧白 / d 黑碳纤 / e 深胡桃
  final String woodTheme;

  static const _perShelf = 4;

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) return const SizedBox.shrink();
    final rows = <List<Book>>[];
    for (var i = 0; i < books.length; i += _perShelf) {
      rows.add(books.skip(i).take(_perShelf).toList());
    }
    return Stack(
      children: [
        // 背板：平铺木纹
        Positioned.fill(
          child: Image.asset(
            'assets/shelf/wood_${woodTheme}2.webp',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => CustomPaint(
              painter: _WoodPainter(Theme.of(context).brightness == Brightness.dark),
            ),
          ),
        ),
        ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          itemCount: rows.length,
          itemBuilder: (context, r) => _ShelfRow(
            books: rows[r],
            rowIndex: r,
            woodTheme: woodTheme,
            onTap: onTap,
            onLongPress: onLongPress,
          ),
        ),
      ],
    );
  }
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({
    required this.books,
    required this.rowIndex,
    required this.woodTheme,
    required this.onTap,
    required this.onLongPress,
  });

  final List<Book> books;
  final int rowIndex;
  final String woodTheme;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: M3Duration.medium2 + Duration(milliseconds: rowIndex * 80),
      curve: M3Easing.emphasizedDecelerate,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 20), child: child),
      ),
      child: SizedBox(
        height: 210,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 22,
              height: 150,
              child: Image.asset(
                'assets/shelf/wood_${woodTheme}1.webp',
                fit: BoxFit.fill,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 26,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var i = 0; i < books.length; i++)
                    _PlacedBook(
                      book: books[i],
                      tilt: ((i % 2 == 0) ? -1 : 1) * (0.6 + (i % 3) * 0.5),
                      onTap: () => onTap(books[i]),
                      onLongPress: () => onLongPress(books[i]),
                    ),
                ],
              ),
            ),
            // 隔板
            Positioned(
              left: -12,
              right: -12,
              bottom: 8,
              child: Container(
                height: 22,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFC39A6B), Color(0xFF8C6239), Color(0xFF5E3F23)],
                  ),
                  boxShadow: [
                    BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 6)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlacedBook extends StatelessWidget {
  const _PlacedBook({
    required this.book,
    required this.tilt,
    required this.onTap,
    required this.onLongPress,
  });

  final Book book;
  final double tilt;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Transform.rotate(
        angle: tilt * math.pi / 180,
        alignment: Alignment.bottomCenter,
        child: Container(
          width: 96,
          height: 150,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [
              BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(2, 8)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Hero(
            tag: 'cover-${book.id}',
            child: book.cover.isEmpty
                ? Container(
                    color: scheme.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: Icon(Icons.menu_book_rounded, color: scheme.outline),
                  )
                : Image.network(
                    book.cover,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: scheme.surfaceContainerHighest,
                      alignment: Alignment.center,
                      child: Icon(Icons.broken_image_outlined, color: scheme.outline),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// 木纹背景：纵向渐变 + 随机木纹线（确定性种子，避免每帧抖动）
class _WoodPainter extends CustomPainter {
  _WoodPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFF3B2C1E), Color(0xFF2A1F15)]
            : const [Color(0xFFE8CFA9), Color(0xFFD3B183)],
      ).createShader(rect);
    canvas.drawRect(rect, base);

    final rnd = math.Random(42);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = (dark ? Colors.black : Colors.brown).withValues(alpha: 0.06);
    for (var i = 0; i < 140; i++) {
      final y = rnd.nextDouble() * size.height;
      final p = Path()
        ..moveTo(0, y)
        ..cubicTo(size.width * 0.3, y + rnd.nextDouble() * 6 - 3, size.width * 0.7,
            y + rnd.nextDouble() * 6 - 3, size.width, y + rnd.nextDouble() * 4 - 2);
      canvas.drawPath(p, grain);
    }
  }

  @override
  bool shouldRepaint(covariant _WoodPainter oldDelegate) => oldDelegate.dark != dark;
}
