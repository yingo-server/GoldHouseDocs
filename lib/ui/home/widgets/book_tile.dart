import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../models/book.dart';
import '../../theme/app_theme.dart';
import '../../widgets/book_cover.dart';

/// 现代皮肤卡片：**只有封面 + 圆角**，下方没有任何书名/作者/留白。
/// 未满 100%：压暗层 + 百分比 + 细进度条；满 100%：正常亮度 + 右下角离线徽标。
class BookTile extends StatelessWidget {
  const BookTile({
    super.key,
    required this.book,
    required this.index,
    this.onTap,
    this.onLongPress,
  });

  final Book book;
  final int index;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = AppInit.instance.shelf.progressOf(book.id).clamp(0.0, 1.0).toDouble();
    final complete = p >= 0.999;

    // 交错淡入：同行内偏移 40ms，最多补偿 6 格，避免长列表末尾延迟过久
    final delay = Duration(milliseconds: (index % 6) * 40);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: M3Duration.medium4 + delay,
      curve: M3Easing.emphasizedDecelerate,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 16), child: child),
      ),
      child: RepaintBoundary(
        child: Card.filled(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Stack(
              fit: StackFit.expand,
              children: [
                BookCover(
                  book: book,
                  borderRadius: BorderRadius.zero,
                  heroTag: 'cover-${book.id}',
                ),
                if (!complete) BookProgressVeil(progress: p),
                if (complete)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: 0.82),
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          Icons.offline_pin_rounded,
                          size: 15,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 骨架屏：M3 呼吸（surfaceContainerHighest ↔ High），与真实卡片同形状
class BookTileSkeleton extends StatefulWidget {
  const BookTileSkeleton({super.key});

  @override
  State<BookTileSkeleton> createState() => _BookTileSkeletonState();
}

class _BookTileSkeletonState extends State<BookTileSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: M3Duration.extraLong1,
  )..repeat(reverse: true);

  late final Animation<double> _breath = CurvedAnimation(
    parent: _c,
    curve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _breath,
      builder: (context, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(
            scheme.surfaceContainerHighest,
            scheme.surfaceContainerHigh,
            _breath.value,
          ),
          borderRadius: M3Shape.card,
        ),
      ),
    );
  }
}
