import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.retryLabel,
    this.onRetry,
  });

  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      liveRegion: true,
      container: true,
      label: message,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.dangerTint,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: colors.danger.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            AppIcon(AppIconName.alertCircle, size: 18, color: colors.danger),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: AppText(
                message,
                variant: AppTextVariant.caption,
                color: colors.danger,
              ),
            ),
            if (retryLabel != null && onRetry != null) ...[
              const SizedBox(width: AppSpacing.xs),
              ScalePressable(
                onPressed: onRetry,
                semanticLabel: retryLabel,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: Center(
                    child: AppText(
                      retryLabel!,
                      variant: AppTextVariant.label,
                      color: colors.danger,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
