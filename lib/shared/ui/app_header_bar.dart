import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

class AppHeaderBar extends StatelessWidget {
  const AppHeaderBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          if (onBack != null) ...[
            ScalePressable(
              onPressed: onBack,
              semanticLabel: 'Back',
              semanticIdentifier: 'header.back',
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: colors.border),
                ),
                child: Center(
                  child: AppIcon(
                    AppIconName.chevronLeft,
                    size: 18,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Semantics(
              header: true,
              child: AppText(
                title,
                variant: AppTextVariant.heading,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}
