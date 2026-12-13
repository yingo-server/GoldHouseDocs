import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../models/book.dart';
import '../../theme/app_theme.dart';
import '../../widgets/book_cover.dart';

/// 拟物书架（Moon+ Reader 风格）：
///  · 整页木纹平铺背景
///  · **通栏（left/right = 0）木质隔板**，厚 20，带顶部高光 + 底边厚度阴影 + 落地投影
///  · 书竖立站在隔板上（书底边压在隔板上沿，不留缝），书高占层高 80%
///  · 书宽按每层数量均分；**不显示任何文字**
class ShelfBoard extends StatelessWidget {
  const ShelfBoard({
    super.key,
    required this.books,
    required this.onTap,
    required this.onLongPress,
    this.woodTheme = 'a',
    this.perShelf,
  });

  final List<Book> books;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;
  final String woodTheme;

  /// 每层本数；null = 按可用宽度自适应
  final int? perShelf;

  /// 隔板厚度（规范 18–22）
  static const double plankHeight = 20;

  /// 书高 / 层高（规范 78–82%）
  static const double bookHeightRatio = 0.80;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        // 整页木纹（平铺）
        Positioned.fill(
          child: Image.asset(
            'assets/shelf/wood_${woodTheme}2.webp',
            fit: BoxFit.none,
            repeat: ImageRepeat.repeat,
            alignment: Alignment.topLeft,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) =>
                ColoredBox(color: scheme.surfaceContainerHigh),
          ),
        ),
        // 上下轻压暗，增加纵深，避免平铺木纹的“贴纸感”
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.shadow.withValues(alpha: 0.10),
                    scheme.shadow.withValues(alpha: 0.0),
                    scheme.shadow.withValues(alpha: 0.0),
                    scheme.shadow.withValues(alpha: 0.16),
                  ],
                  stops: const [0.0, 0.22, 0.82, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final per = (perShelf ?? (width / 104).floor()).clamp(2, 8).toInt();
              final slot = width / per;
              final bookWidth = (slot - 4).clamp(20.0, slot).toDouble();
              final bookHeight = bookWidth * 1.46;
              final rowHeight = bookHeight / bookHeightRatio;
              final rows = _chunk(books, per);

              return ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: rows.length + 1,
                itemBuilder: (context, r) {
                  if (r >= rows.length) return const SizedBox(height: 104);
                  return _ShelfRow(
                    rowIndex: r,
                    books: rows[r],
                    perShelf: per,
                    rowHeight: rowHeight,
                    bookWidth: bookWidth,
                    bookHeight: bookHeight,
                    woodTheme: woodTheme,
                    onTap: onTap,
                    onLongPress: onLongPress,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  static List<List<Book>> _chunk(List<Book> list, int per) {
    final out = <List<Book>>[];
    for (var i = 0; i < list.length; i += per) {
      out.add(list.sublist(i, (i + per) > list.length ? list.length : i + per));
    }
    return out;
  }
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({
    required this.rowIndex,
    required this.books,
    required this.perShelf,
    required this.rowHeight,
    required this.bookWidth,
    required this.bookHeight,
    required this.woodTheme,
    required this.onTap,
    required this.onLongPress,
  });

  final int rowIndex;
  final List<Book> books;
  final int perShelf;
  final double rowHeight;
  final double bookWidth;
  final double bookHeight;
  final String woodTheme;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  @override
  Widget build(BuildContext context) {
    // 层行交错淡入（每层 +60ms）
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: M3Duration.medium4 + Duration(milliseconds: (rowIndex % 8) * 60),
      curve: M3Easing.emphasizedDecelerate,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child),
      ),
      child: SizedBox(
        height: rowHeight,
        child: Stack(
          children: [
            // 书：底边压在隔板上沿，不留缝
            Positioned(
              left: 0,
              right: 0,
              bottom: ShelfBoard.plankHeight,
              height: bookHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < perShelf; i++)
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 2),
                          child: i < books.length
                              ? _ShelfBook(
                                  book: books[i],
                                  bookWidth: bookWidth,
                                  bookHeight: bookHeight,
                                  onTap: onTap,
                                  onLongPress: onLongPress,
                                )
                              : SizedBox(width: bookWidth, height: bookHeight),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // 通栏木质隔板
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: ShelfBoard.plankHeight,
              child: _Plank(woodTheme: woodTheme),
            ),
          ],
        ),
      ),
    );
  }
}

/// 隔板：满宽木纹 + 顶部高光 + 底边厚度阴影 + 落地投影
class _Plank extends StatelessWidget {
  const _Plank({required this.woodTheme});

  final String woodTheme;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = scheme.onInverseSurface;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.shadow,
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.55),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 板面木纹（隔板专用贴图）
            Image.asset(
              'assets/shelf/wood_${woodTheme}1.webp',
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) =>
                  ColoredBox(color: scheme.surfaceContainerHighest),
            ),
            // 板面光影：顶部高光 → 中段通明 → 底边厚度阴影
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    light.withValues(alpha: 0.32),
                    light.withValues(alpha: 0.05),
                    light.withValues(alpha: 0.0),
                    scheme.shadow.withValues(alpha: 0.45),
                  ],
                  stops: const [0.0, 0.32, 0.66, 1.0],
                ),
              ),
            ),
            // 顶部 1px 高光线
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: 1,
                width: double.infinity,
                child: ColoredBox(color: light.withValues(alpha: 0.55)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 立在隔板上的书：无文字，圆角 3/2，右下投影，书脊高光 + 书口阴影
class _ShelfBook extends StatelessWidget {
  const _ShelfBook({
    required this.book,
    required this.bookWidth,
    required this.bookHeight,
    required this.onTap,
    required this.onLongPress,
  });

  final Book book;
  final double bookWidth;
  final double bookHeight;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  static const BorderRadius _radius = BorderRadius.vertical(
    top: Radius.circular(3),
    bottom: Radius.circular(2),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = AppInit.instance.shelf.progressOf(book.id).clamp(0.0, 1.0).toDouble();
    final complete = p >= 0.999;
    final light = scheme.onInverseSurface;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(book),
      onLongPress: () => onLongPress(book),
      child: SizedBox(
        width: bookWidth,
        height: bookHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: _radius,
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.48),
                blurRadius: 10,
                offset: const Offset(3, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: _radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                BookCover(
                  book: book,
                  borderRadius: BorderRadius.zero,
                  heroTag: 'cover-${book.id}',
                ),
                // 书脊：左缘高光
                Positioned.fill(
                  child: IgnorePointer(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: 0.10,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                light.withValues(alpha: 0.20),
                                light.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // 书口：右缘阴影
                Positioned.fill(
                  child: IgnorePointer(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: 0.06,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerRight,
                              end: Alignment.centerLeft,
                              colors: [
                                scheme.shadow.withValues(alpha: 0.30),
                                scheme.shadow.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!complete)
                  BookProgressVeil(
                    progress: p,
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
