import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/remote_config/remote_config_service.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class AppGateScreen extends ConsumerWidget {
  const AppGateScreen({super.key, required this.decision});

  final AppGateDecision decision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final colors = context.colors;
    final isUpdate = decision.kind == AppGateKind.forceUpdate;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: isUpdate ? colors.primaryTint : colors.warningTint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon(
                    isUpdate ? AppIconName.sparkles : AppIconName.alertCircle,
                    size: 28,
                    color: isUpdate ? colors.primary : colors.warning,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppText(
                  isUpdate
                      ? s.t('gate.updateTitle')
                      : s.t('gate.maintenanceTitle'),
                  variant: AppTextVariant.title,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppText(
                  decision.message ??
                      (isUpdate
                          ? s.t('gate.updateMessage')
                          : s.t('gate.maintenanceMessage')),
                  variant: AppTextVariant.subtitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (isUpdate)
                  AppButton(
                    label: s.t('gate.updateCta'),
                    onPressed: () {
                      final rawUrl = decision.storeUrl;
                      if (rawUrl != null && rawUrl.isNotEmpty) {
                        final uri = Uri.tryParse(rawUrl);
                        if (uri != null) {
                          unawaited(launchUrl(uri));
                        }
                      }
                    },
                  ),
                if (decision.isSimulated) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: s.t('gate.exitSimulation'),
                    variant: AppButtonVariant.secondary,
                    onPressed: () => ref.read(appGateProvider.notifier).clear(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
