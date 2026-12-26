import 'package:material_ui/material_ui.dart';

final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
}

final class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double full = 999;
}

enum AppTextVariant {
  display,
  title,
  heading,
  subtitle,
  body,
  bodyMedium,
  label,
  caption,
  overline,
}

TextStyle appTextStyle(AppTextVariant variant, {Color? color}) {
  final base = switch (variant) {
    AppTextVariant.display => const TextStyle(
      fontSize: 30,
      height: 37 / 30,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
    AppTextVariant.title => const TextStyle(
      fontSize: 24,
      height: 31 / 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    ),
    AppTextVariant.heading => const TextStyle(
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.15,
    ),
    AppTextVariant.subtitle => const TextStyle(
      fontSize: 15,
      height: 22 / 15,
      fontWeight: FontWeight.w400,
    ),
    AppTextVariant.body => const TextStyle(
      fontSize: 15,
      height: 22 / 15,
      fontWeight: FontWeight.w400,
    ),
    AppTextVariant.bodyMedium => const TextStyle(
      fontSize: 15,
      height: 22 / 15,
      fontWeight: FontWeight.w600,
    ),
    AppTextVariant.label => const TextStyle(
      fontSize: 13,
      height: 18 / 13,
      fontWeight: FontWeight.w600,
    ),
    AppTextVariant.caption => const TextStyle(
      fontSize: 12,
      height: 17 / 12,
      fontWeight: FontWeight.w400,
    ),
    AppTextVariant.overline => const TextStyle(
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.8,
    ),
  };
  return base.copyWith(color: color);
}
