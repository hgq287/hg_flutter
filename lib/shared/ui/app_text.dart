import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';

class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.variant = AppTextVariant.body,
    this.color,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String data;
  final AppTextVariant variant;
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final defaultColor = switch (variant) {
      AppTextVariant.caption ||
      AppTextVariant.overline => context.colors.textMuted,
      AppTextVariant.subtitle => context.colors.textSecondary,
      _ => context.colors.textPrimary,
    };
    final text = variant == AppTextVariant.overline ? data.toUpperCase() : data;
    return Text(
      text,
      style: appTextStyle(variant, color: color ?? defaultColor),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
