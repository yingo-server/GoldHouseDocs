
import 'package:flutter/material.dart';

import 'motion.dart';

/// Material 3 "fade through" 页面转场：
/// 出场：short2 内淡出；入场：medium2 内 92%→100% 缩放 + 淡入（emphasizedDecelerate）。
class M3FadeThroughBuilder extends PageTransitionsBuilder {
  const M3FadeThroughBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: M3Easing.emphasizedDecelerate,
      reverseCurve: M3Easing.emphasizedAccelerate,
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: M3Easing.standardAccelerate,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(enter),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0).animate(exit),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(enter),
          child: child,
        ),
      ),
    );
  }
}

/// 对话框 / 弹层用：medium2 内 96%→100% + 淡入（emphasized）。
class M3DialogTransition {
  static Widget build(BuildContext context, Animation<double> anim, Widget child) {
    final curved = CurvedAnimation(parent: anim, curve: M3Easing.emphasized);
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
        child: child,
      ),
    );
  }
}
