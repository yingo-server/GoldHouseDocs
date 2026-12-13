
import 'package:flutter/animation.dart';

/// Material 3 动效 token（时长 / 缓动），全项目唯一来源。
/// 规范：https://m3.material.io/styles/motion/easing-and-duration
class M3Duration {
  const M3Duration._();

  static const short1 = Duration(milliseconds: 50);
  static const short2 = Duration(milliseconds: 100);
  static const short3 = Duration(milliseconds: 150);
  static const short4 = Duration(milliseconds: 200);
  static const medium1 = Duration(milliseconds: 250);
  static const medium2 = Duration(milliseconds: 300);
  static const medium3 = Duration(milliseconds: 350);
  static const medium4 = Duration(milliseconds: 400);
  static const long1 = Duration(milliseconds: 450);
  static const long2 = Duration(milliseconds: 500);
  static const long3 = Duration(milliseconds: 550);
  static const long4 = Duration(milliseconds: 600);
  static const extraLong1 = Duration(milliseconds: 700);
}

class M3Easing {
  const M3Easing._();

  /// cubic-bezier(0.2, 0, 0, 1)
  static const standard = Cubic(0.2, 0.0, 0.0, 1.0);

  /// cubic-bezier(0, 0, 0, 1)
  static const standardDecelerate = Cubic(0.0, 0.0, 0.0, 1.0);

  /// cubic-bezier(0.3, 0, 1, 1)
  static const standardAccelerate = Cubic(0.3, 0.0, 1.0, 1.0);

  /// cubic-bezier(0.2, 0, 0, 1)
  static const emphasized = Cubic(0.2, 0.0, 0.0, 1.0);

  /// cubic-bezier(0.05, 0.7, 0.1, 1)
  static const emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);

  /// cubic-bezier(0.3, 0, 0.8, 0.15)
  static const emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);
}
