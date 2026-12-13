import 'package:flutter/material.dart';

import '../../../init/app_init.dart';
import '../../../models/book.dart';
import '../../theme/app_theme.dart';

/// 书架卡片（M3）：未满 100% 时压暗并显示百分比进度；满后正常亮度。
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
    final text = Theme.of(context).textTheme;
    final p = AppInit.instance.shelf.progressOf(book.id);
    final percent = (p * 100).floor();
    final complete = p >= 0.999;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: M3Duration.medium2 + Duration(milliseconds: (index % 6) * 40),
      curve: M3Easing.emphasizedDecelerate,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 12), child: child),
      ),
      child: RepaintBoundary(
        child: Card.filled(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 封面
                    Hero(
                      tag: 'cover-${book.id}',
                      child: _Cover(book: book),
                    ),
                    // 未完成：整体压暗
                    AnimatedOpacity(
                      duration: M3Duration.medium2,
                      curve: M3Easing.standard,
                      opacity: complete ? 0 : 0.55,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(color: Colors.black),
                        child: SizedBox.expand(),
                      ),
                    ),
                    // 未完成：百分比
                    if (!complete)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$percent%',
                                style: text.labelLarge?.copyWith(
                                  color: scheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(M3Shape.extraSmall),
                                child: LinearProgressIndicator(value: p),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // 完成：本地已备徽标
                    if (complete)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(
                          Icons.offline_pin_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title.isEmpty ? '未命名' : book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.author.isEmpty ? '未知作者' : book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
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

class _Cover extends StatelessWidget {
  const _Cover({required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (book.cover.isEmpty) {
      return ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Icon(Icons.menu_book_rounded, color: scheme.onSurfaceVariant),
      );
    }
    // 封面保持原图，不做降采样
    return Image.network(
      book.cover,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Icon(Icons.image_not_supported_outlined, color: scheme.onSurfaceVariant),
      ),
    );
  }
}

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

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        decoration: BoxDecoration(
          color: Color.lerp(
            scheme.surfaceContainerHighest,
            scheme.surfaceContainerHigh,
            _c.value,
          ),
          borderRadius: M3Shape.card,
        ),
      ),
    );
  }
}
