import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.fullWidth = true,
    this.compact = false,
    this.semanticHint,
    this.semanticIdentifier,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppIconName? icon;
  final bool loading;
  final bool fullWidth;
  final bool compact;
  final String? semanticHint;
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final disabled = onPressed == null || loading;

    final bg = switch (variant) {
      AppButtonVariant.primary => colors.primary,
      AppButtonVariant.secondary => colors.surfaceSubtle,
      AppButtonVariant.ghost => Colors.transparent,
      AppButtonVariant.danger => colors.dangerTint,
    };

    final fg = switch (variant) {
      AppButtonVariant.primary => colors.onPrimary,
      AppButtonVariant.secondary => colors.textPrimary,
      AppButtonVariant.ghost => colors.primary,
      AppButtonVariant.danger => colors.danger,
    };

    final border = switch (variant) {
      AppButtonVariant.secondary => colors.border,
      AppButtonVariant.danger => colors.danger.withValues(alpha: 0.35),
      _ => Colors.transparent,
    };

    final minHeight = compact ? 44.0 : 48.0;

    return ScalePressable(
      onPressed: disabled ? null : onPressed,
      semanticLabel: label,
      semanticHint: semanticHint,
      semanticIdentifier: semanticIdentifier,
      minTapSize: minHeight,
      child: Opacity(
        opacity: disabled ? 0.55 : 1.0,
        child: Container(
          width: fullWidth ? double.infinity : null,
          constraints: BoxConstraints(minHeight: minHeight, minWidth: 44),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.md : AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading) ...[
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(fg),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ] else if (icon != null) ...[
                AppIcon(icon!, size: 18, color: fg),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: compact ? 14 : 15,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
