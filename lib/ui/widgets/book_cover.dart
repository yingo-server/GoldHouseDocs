import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../theme/app_theme.dart';

/// 唯一封面渲染出口：
///  · 走 CachedNetworkImage，**不做任何降采样**（不传 cacheWidth / memCacheWidth / ResizeImage）
///  · 占位/失败态全部使用 ColorScheme 角色色
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.heroTag,
  });

  final Book book;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  /// 传入后在外层包一个 Hero（tag 全项目统一 `cover-<bookId>`）
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = borderRadius ?? M3Shape.image;

    Widget content;
    if (book.cover.isEmpty) {
      content = ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            Icons.menu_book_rounded,
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    } else {
      content = CachedNetworkImage(
        imageUrl: book.cover,
        fit: fit,
        fadeInDuration: M3Duration.short4,
        fadeInCurve: M3Easing.standard,
        fadeOutDuration: M3Duration.short2,
        placeholder: (_, __) => ColoredBox(color: scheme.surfaceContainerHighest),
        errorWidget: (_, __, ___) => ColoredBox(
          color: scheme.surfaceContainerHigh,
          child: Center(
            child: Icon(
              Icons.image_not_supported_outlined,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    Widget out = ClipRRect(borderRadius: radius, child: content);
    final tag = heroTag;
    if (tag != null) {
      out = Hero(tag: tag, child: out);
    }
    return out;
  }
}

/// 未满 100% 时：整体压暗 + 百分比 + 细进度条（书籍封面专用，无任何文字标签）
class BookProgressVeil extends StatelessWidget {
  const BookProgressVeil({
    super.key,
    required this.progress,
    this.percentStyle,
    this.padding = const EdgeInsets.fromLTRB(8, 0, 8, 7),
  });

  /// 0..1
  final double progress;
  final TextStyle? percentStyle;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = scheme.onInverseSurface;
    final percent = (progress.clamp(0.0, 1.0) * 100).floor();

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 压暗层（scrim 角色色）
          ColoredBox(color: scheme.scrim.withValues(alpha: 0.52)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percent%',
                    maxLines: 1,
                    style: (percentStyle ?? text.labelSmall)?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(M3Shape.extraSmall),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0).toDouble()),
                      duration: M3Duration.medium3,
                      curve: M3Easing.emphasizedDecelerate,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 3,
                        backgroundColor: fg.withValues(alpha: 0.28),
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
