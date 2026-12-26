import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

final class ActionSheetItem {
  const ActionSheetItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback onTap;
  final AppIconName? icon;
  final bool destructive;
}

Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final colors = ctx.colors;
      final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.xxl),
            ),
            border: Border.all(color: colors.border),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.borderStrong,
                          borderRadius: BorderRadius.circular(AppRadii.full),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: AppText(
                            title,
                            variant: AppTextVariant.heading,
                          ),
                        ),
                        ScalePressable(
                          onPressed: () => Navigator.of(ctx).pop(),
                          semanticLabel: 'Close',
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: AppIcon(
                              AppIconName.close,
                              size: 18,
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showAppActionSheet(
  BuildContext context, {
  required String title,
  required List<ActionSheetItem> actions,
}) {
  return showAppBottomSheet<void>(
    context,
    title: title,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final action in actions)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: ScalePressable(
              onPressed: () {
                Navigator.of(context).pop();
                action.onTap();
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: action.destructive
                      ? context.colors.dangerTint
                      : context.colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  children: [
                    if (action.icon != null) ...[
                      AppIcon(
                        action.icon!,
                        size: 18,
                        color: action.destructive
                            ? context.colors.danger
                            : context.colors.textPrimary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: AppText(
                        action.label,
                        variant: AppTextVariant.bodyMedium,
                        color: action.destructive
                            ? context.colors.danger
                            : context.colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
