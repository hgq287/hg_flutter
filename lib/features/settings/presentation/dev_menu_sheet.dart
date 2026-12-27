import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/features/home/presentation/items_controller.dart';
import 'package:hg_flutter/core/notifications/push_adapter.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_card.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/app_text_field.dart';
import 'package:hg_flutter/shared/ui/overlays/bottom_sheet.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';

Future<void> showDevMenuSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context,
    title: 'Developer Menu',
    child: const _DevMenuContent(),
  );
}

class _DevMenuContent extends ConsumerStatefulWidget {
  const _DevMenuContent();

  @override
  ConsumerState<_DevMenuContent> createState() => _DevMenuContentState();
}

class _DevMenuContentState extends ConsumerState<_DevMenuContent> {
  late final TextEditingController _apiCtrl;

  @override
  void initState() {
    super.initState();
    final current =
        ref.read(settingsRepositoryProvider).getApiUrlOverride() ??
        ref.read(envConfigProvider).apiBaseUrl;
    _apiCtrl = TextEditingController(text: current);
  }

  @override
  void dispose() {
    _apiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final flags = ref.watch(featureFlagsProvider);
    final settings = ref.watch(settingsRepositoryProvider);
    final telemetry = ref.watch(telemetryProvider);
    final toast = ref.read(toastControllerProvider);
    final colors = context.colors;

    final records = telemetry.buffer.records.reversed.take(8).toList();
    final keys = settings.allKeys();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              s.t('devMenu.apiSection'),
              variant: AppTextVariant.overline,
            ),
            const SizedBox(height: AppSpacing.xs),
            AppTextField(
              controller: _apiCtrl,
              placeholder: s.t('devMenu.apiOverridePlaceholder'),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: s.t('devMenu.saveOverride'),
                    compact: true,
                    onPressed: () async {
                      await settings.setApiUrlOverride(_apiCtrl.text);
                      toast.show(
                        s.t('devMenu.overrideSaved'),
                        tone: ToastTone.success,
                      );
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: AppButton(
                    label: s.t('devMenu.resetOverride'),
                    variant: AppButtonVariant.secondary,
                    compact: true,
                    onPressed: () async {
                      await settings.setApiUrlOverride(null);
                      _apiCtrl.text = ref.read(envConfigProvider).apiBaseUrl;
                      toast.show(s.t('devMenu.overrideCleared'));
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppText(
              s.t('devMenu.flagsSection'),
              variant: AppTextVariant.overline,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: AppText(s.t('settings.crashReporting')),
              value: flags.crashReporting,
              activeThumbColor: colors.primary,
              onChanged: (v) =>
                  ref.read(featureFlagsProvider.notifier).setCrashReporting(v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: AppText(s.t('settings.mockBanner')),
              value: flags.mockBanner,
              activeThumbColor: colors.primary,
              onChanged: (v) =>
                  ref.read(featureFlagsProvider.notifier).setMockBanner(v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: AppText(s.t('settings.forgotPassword')),
              value: flags.forgotPassword,
              activeThumbColor: colors.primary,
              onChanged: (v) =>
                  ref.read(featureFlagsProvider.notifier).setForgotPassword(v),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppText(
              s.t('devMenu.gateSection'),
              variant: AppTextVariant.overline,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                AppButton(
                  label: s.t('devMenu.simulateUpdate'),
                  variant: AppButtonVariant.secondary,
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                    ref.read(appGateProvider.notifier).simulateForceUpdate();
                  },
                ),
                AppButton(
                  label: s.t('devMenu.simulateMaintenance'),
                  variant: AppButtonVariant.secondary,
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                    ref.read(appGateProvider.notifier).simulateMaintenance();
                  },
                ),
                AppButton(
                  label: s.t('devMenu.clearGate'),
                  variant: AppButtonVariant.ghost,
                  fullWidth: false,
                  compact: true,
                  onPressed: () => ref.read(appGateProvider.notifier).clear(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppText(
              s.t('devMenu.toolsSection'),
              variant: AppTextVariant.overline,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                AppButton(
                  label: s.t('devMenu.resetOnboarding'),
                  variant: AppButtonVariant.secondary,
                  fullWidth: false,
                  compact: true,
                  onPressed: () async {
                    await ref.read(onboardingDoneProvider.notifier).reset();
                    toast.show(s.t('devMenu.onboardingResetToast'));
                  },
                ),
                AppButton(
                  label: s.t('devMenu.simulatePush'),
                  variant: AppButtonVariant.secondary,
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                    ref
                        .read(pushAdapterProvider)
                        .simulateMessageTap(
                          const PushMessage(
                            title: 'Test Notification',
                            body: 'Opened from Developer Menu',
                            deepLink: 'hgapp://notifications',
                          ),
                        );
                    toast.show(s.t('devMenu.pushSimulatedToast'));
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppText(
                    s.t('devMenu.telemetrySection'),
                    variant: AppTextVariant.overline,
                  ),
                ),
                AppButton(
                  label: s.t('devMenu.clearTelemetry'),
                  variant: AppButtonVariant.ghost,
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    telemetry.buffer.clear();
                    setState(() {});
                  },
                ),
              ],
            ),
            AppCard(
              subtle: true,
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: records.isEmpty
                  ? AppText(
                      s.t('devMenu.noTelemetry'),
                      variant: AppTextVariant.caption,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final r in records)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: AppText(
                              '[${r.kind.name}] ${r.name}',
                              variant: AppTextVariant.caption,
                            ),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            const AppText(
              'OFFLINE QUEUE & SYNC',
              variant: AppTextVariant.overline,
            ),
            const SizedBox(height: AppSpacing.xs),
            Builder(
              builder: (context) {
                final syncState = ref.watch(offlineSyncProvider);
                final queue = ref.watch(offlineMutationQueueProvider);
                final pending = queue.pending;
                return AppCard(
                  subtle: true,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: AppText(
                              'Simulate offline mode',
                              variant: AppTextVariant.body,
                            ),
                          ),
                          Switch(
                            value: syncState.isOffline,
                            onChanged: (offline) {
                              ref
                                  .read(offlineSyncProvider.notifier)
                                  .setOffline(offline);
                              if (!offline && queue.length > 0) {
                                ref
                                    .read(itemsProvider.notifier)
                                    .flushOfflineQueue(respectBackoff: false);
                              }
                            },
                          ),
                        ],
                      ),
                      AppText(
                        'Pending mutations: ${pending.length}',
                        variant: AppTextVariant.caption,
                      ),
                      if (pending.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        for (final m in pending.take(5))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: AppText(
                              '${m.kind.name} (${m.targetId ?? m.tempId ?? m.id}) attempts=${m.attempts}',
                              variant: AppTextVariant.caption,
                            ),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Flush queue',
                              variant: AppButtonVariant.secondary,
                              compact: true,
                              semanticIdentifier: 'devMenu.flushQueue',
                              onPressed: pending.isEmpty || syncState.isSyncing
                                  ? null
                                  : () async {
                                      final res = await ref
                                          .read(itemsProvider.notifier)
                                          .flushOfflineQueue(
                                            respectBackoff: false,
                                          );
                                      ref
                                          .read(toastControllerProvider)
                                          .show(
                                            'Replayed ${res.replayed}, remaining ${res.remaining}',
                                            tone: res.remaining == 0
                                                ? ToastTone.success
                                                : ToastTone.warning,
                                          );
                                    },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: AppButton(
                              label: 'Clear queue',
                              variant: AppButtonVariant.danger,
                              compact: true,
                              semanticIdentifier: 'devMenu.clearQueue',
                              onPressed: pending.isEmpty
                                  ? null
                                  : () async {
                                      await queue.clear();
                                      ref
                                          .read(offlineSyncProvider.notifier)
                                          .refreshCount();
                                    },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppText(
              s.t('devMenu.storageSection'),
              variant: AppTextVariant.overline,
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              subtle: true,
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: keys.isEmpty
                  ? AppText(
                      s.t('devMenu.noStorageKeys'),
                      variant: AppTextVariant.caption,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final k in keys)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: AppText(
                              '$k = ${settings.rawPreview(k) ?? ""}',
                              variant: AppTextVariant.caption,
                            ),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppText(
              s.t('devMenu.errorSection'),
              variant: AppTextVariant.overline,
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton(
              label: s.t('devMenu.triggerError'),
              variant: AppButtonVariant.danger,
              compact: true,
              onPressed: () {
                Navigator.of(context).pop();
                telemetry.recordError(
                  StateError('Developer Menu test crash'),
                  StackTrace.current,
                  context: 'dev_menu_test_crash',
                );
                ref
                    .read(errorBoundaryControllerProvider)
                    .triggerError(StateError('Developer Menu test crash'));
              },
            ),
          ],
        ),
      ),
    );
  }
}
