import 'package:flutter/material.dart';

import '../../../models/book.dart';
import '../../theme/app_theme.dart';

/// 书架卡片：Hero(封面) + 进度条 + 缓存徽标，入场带淡入上移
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
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + (index % 8) * 45),
      curve: Motion.emphasized,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child),
      ),
      child: Card(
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
                    Hero(
                      tag: 'cover-${book.id}',
                      child: book.cover.isEmpty
                          ? Container(
                              color: scheme.surfaceContainerHighest,
                              alignment: Alignment.center,
                              child: Icon(Icons.menu_book_rounded, color: scheme.outline, size: 32),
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
                    if (book.offlineComplete)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: _Badge(icon: Icons.download_done_rounded, color: scheme.primary),
                      ),
                    if (!book.offlineComplete && book.cachedChapters > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: _Badge(
                          icon: Icons.downloading_rounded,
                          color: scheme.tertiary,
                          text: '${book.cachedChapters}',
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title.isEmpty ? '未命名' : book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.author.isEmpty ? '—' : book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: scheme.outline),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: book.totalChapters <= 0
                            ? 0
                            : (book.cachedChapters / book.totalChapters).clamp(0.0, 1.0),
                        minHeight: 3,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color, this.text});
  final IconData icon;
  final Color color;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: text == null ? 4 : 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          if (text != null) ...[
            const SizedBox(width: 2),
            Text(text!, style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}

/// 骨架屏（加载中）
class BookTileSkeleton extends StatefulWidget {
  const BookTileSkeleton({super.key});
  @override
  State<BookTileSkeleton> createState() => _BookTileSkeletonState();
}

class _BookTileSkeletonState extends State<BookTileSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final v = 0.35 + _c.value * 0.35;
        return Container(
          decoration: BoxDecoration(
            color: base.withValues(alpha: v),
            borderRadius: BorderRadius.circular(20),
          ),
        );
      },
    );
  }
}
