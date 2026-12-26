import 'package:material_ui/material_ui.dart';

final class MotionTokens {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 360);
  static const int staggerMs = 55;

  static const Curve standard = Curves.easeOutCubic;
  static const Curve editorial = Cubic(0.22, 1, 0.36, 1);

  static bool reduceMotion(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return (media?.disableAnimations ?? false) ||
        (media?.accessibleNavigation ?? false);
  }
}
