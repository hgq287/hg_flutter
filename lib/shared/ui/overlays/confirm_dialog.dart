import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';

Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      final colors = ctx.colors;
      return Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Dialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.xl),
            side: BorderSide(color: colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: AppText(title, variant: AppTextVariant.heading),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppText(message, variant: AppTextVariant.subtitle),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: cancelLabel,
                        variant: AppButtonVariant.secondary,
                        compact: true,
                        semanticIdentifier: 'dialog.cancel',
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppButton(
                        label: confirmLabel,
                        variant: destructive
                            ? AppButtonVariant.danger
                            : AppButtonVariant.primary,
                        compact: true,
                        semanticIdentifier: 'dialog.confirm',
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
