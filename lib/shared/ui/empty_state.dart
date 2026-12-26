import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final AppIconName icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppIcon(icon, size: 26, color: colors.textMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            AppText(
              title,
              variant: AppTextVariant.heading,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxs),
            AppText(
              subtitle,
              variant: AppTextVariant.subtitle,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                fullWidth: false,
                compact: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
