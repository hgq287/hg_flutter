import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';

enum AppBadgeTone { neutral, primary, success, warning, danger, info }

class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
  });

  final String label;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (bg, fg) = switch (tone) {
      AppBadgeTone.neutral => (colors.surfaceSubtle, colors.textSecondary),
      AppBadgeTone.primary => (colors.primaryTint, colors.primary),
      AppBadgeTone.success => (colors.successTint, colors.success),
      AppBadgeTone.warning => (colors.warningTint, colors.warning),
      AppBadgeTone.danger => (colors.dangerTint, colors.danger),
      AppBadgeTone.info => (colors.infoTint, colors.info),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.full),
      ),
      child: Text(
        label,
        style: appTextStyle(
          AppTextVariant.caption,
          color: fg,
        ).copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
