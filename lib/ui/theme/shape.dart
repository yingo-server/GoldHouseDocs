
import 'package:flutter/widgets.dart';

/// Material 3 shape scale
class M3Shape {
  const M3Shape._();

  static const none = 0.0;
  static const extraSmall = 4.0;
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 16.0;
  static const extraLarge = 28.0;

  static const card = BorderRadius.all(Radius.circular(medium));
  static const dialog = BorderRadius.all(Radius.circular(extraLarge));
  static const sheet = BorderRadius.vertical(top: Radius.circular(extraLarge));
  static const button = StadiumBorder();
  static const chip = BorderRadius.all(Radius.circular(small));
  static const field = BorderRadius.all(Radius.circular(extraSmall));
  static const image = BorderRadius.all(Radius.circular(large));
}
