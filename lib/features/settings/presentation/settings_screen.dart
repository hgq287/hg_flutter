import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/notifications/push_adapter.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';
import 'package:hg_flutter/features/settings/presentation/dev_menu_sheet.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_badge.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_card.dart';
import 'package:hg_flutter/shared/ui/app_header_bar.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';
import 'package:hg_flutter/shared/ui/segmented_control.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int _versionTapCount = 0;
  PushPermissionStatus _pushStatus = PushPermissionStatus.notDetermined;
  String? _pushToken;
  bool _registeringPush = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPushState());
  }

  Future<void> _loadPushState() async {
    final adapter = ref.read(pushAdapterProvider);
    final status = await adapter.getPermissionStatus();
    final token = await adapter.getToken();
    if (mounted) {
      setState(() {
        _pushStatus = status;
        _pushToken = token;
      });
    }
  }

  Future<void> _enablePush() async {
    setState(() => _registeringPush = true);
    try {
      final token = await ref
          .read(pushRegistrationServiceProvider)
          .enableAndRegister();
      await _loadPushState();
      if (token != null) {
        final s = ref.read(stringsProvider);
        ref
            .read(toastControllerProvider)
            .show(s.t('settings.pushEnabledToast'), tone: ToastTone.success);
      }
    } finally {
      if (mounted) {
        setState(() => _registeringPush = false);
      }
    }
  }

  void _handleVersionTap() {
    if (!kDebugMode) {
      return;
    }
    final next = _versionTapCount + 1;
    if (next >= 5) {
      setState(() => _versionTapCount = 0);
      unawaited(showDevMenuSheet(context));
    } else {
      setState(() => _versionTapCount = next);
      if (next >= 2) {
        final s = ref.read(stringsProvider);
        ref
            .read(toastControllerProvider)
            .show(
              s.t('settings.devMenuHint', <String, Object?>{'count': 5 - next}),
              duration: const Duration(seconds: 2),
            );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final appearance = ref.watch(appearanceProvider);
    final locale = ref.watch(localeProvider);
    final env = ref.watch(envConfigProvider);
    final flags = ref.watch(featureFlagsProvider);
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            AppHeaderBar(
              title: s.t('settings.title'),
              onBack: () =>
                  context.canPop() ? context.pop() : context.go('/profile'),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  AppText(
                    s.t('settings.appearanceSection'),
                    variant: AppTextVariant.overline,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          s.t('profile.appearance'),
                          variant: AppTextVariant.label,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        SegmentedControl<AppearanceMode>(
                          selected: appearance,
                          onChanged: (mode) => unawaited(
                            ref.read(appearanceProvider.notifier).setMode(mode),
                          ),
                          options: <SegmentOption<AppearanceMode>>[
                            SegmentOption(
                              value: AppearanceMode.system,
                              label: s.t('profile.themeSystem'),
                            ),
                            SegmentOption(
                              value: AppearanceMode.light,
                              label: s.t('profile.themeLight'),
                            ),
                            SegmentOption(
                              value: AppearanceMode.dark,
                              label: s.t('profile.themeDark'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppText(
                          s.t('profile.language'),
                          variant: AppTextVariant.label,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        SegmentedControl<AppLocale>(
                          selected: locale,
                          onChanged: (loc) => unawaited(
                            ref.read(localeProvider.notifier).setLocale(loc),
                          ),
                          options: <SegmentOption<AppLocale>>[
                            SegmentOption(
                              value: AppLocale.en,
                              label: s.t('profile.langEn'),
                            ),
                            SegmentOption(
                              value: AppLocale.vi,
                              label: s.t('profile.langVi'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppText(
                    s.t('settings.pushSection'),
                    variant: AppTextVariant.overline,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _KeyValueRow(
                          label: s.t('settings.pushPermission'),
                          value: _pushStatus.name,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _KeyValueRow(
                          label: s.t('settings.pushToken'),
                          value:
                              _pushToken ?? s.t('settings.pushNotRegistered'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppButton(
                          label: s.t('settings.pushEnableCta'),
                          icon: AppIconName.bell,
                          variant: AppButtonVariant.secondary,
                          compact: true,
                          loading: _registeringPush,
                          onPressed: _enablePush,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppText(
                    s.t('settings.onboardingSection'),
                    variant: AppTextVariant.overline,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppCard(
                    child: AppButton(
                      label: s.t('settings.replayOnboarding'),
                      icon: AppIconName.sparkles,
                      variant: AppButtonVariant.secondary,
                      compact: true,
                      onPressed: () async {
                        await ref.read(onboardingDoneProvider.notifier).reset();
                        if (context.mounted) {
                          context.go('/onboarding');
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppText(
                    s.t('settings.featureFlagsSection'),
                    variant: AppTextVariant.overline,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppCard(
                    child: Column(
                      children: [
                        _FlagRow(
                          label: s.t('settings.crashReporting'),
                          enabled: flags.crashReporting,
                          onLabel: s.t('settings.enabled'),
                          offLabel: s.t('settings.disabled'),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _FlagRow(
                          label: s.t('settings.mockBanner'),
                          enabled: flags.mockBanner,
                          onLabel: s.t('settings.enabled'),
                          offLabel: s.t('settings.disabled'),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _FlagRow(
                          label: s.t('settings.forgotPassword'),
                          enabled: flags.forgotPassword,
                          onLabel: s.t('settings.enabled'),
                          offLabel: s.t('settings.disabled'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppText(
                    s.t('settings.environmentSection'),
                    variant: AppTextVariant.overline,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppCard(
                    child: Column(
                      children: [
                        _KeyValueRow(
                          label: s.t('settings.appEnv'),
                          value: env.envName,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _KeyValueRow(
                          label: s.t('settings.apiUrl'),
                          value: env.apiBaseUrl,
                        ),
                        Divider(color: colors.border, height: 24),
                        ScalePressable(
                          key: const Key('settingsAppVersionRow'),
                          semanticIdentifier: 'settings.appVersion',
                          onPressed: _handleVersionTap,
                          child: _KeyValueRow(
                            label: s.t('settings.appVersion'),
                            value: env.appVersion,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: AppText(label, variant: AppTextVariant.body)),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: AppText(
            value,
            variant: AppTextVariant.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _FlagRow extends StatelessWidget {
  const _FlagRow({
    required this.label,
    required this.enabled,
    required this.onLabel,
    required this.offLabel,
  });

  final String label;
  final bool enabled;
  final String onLabel;
  final String offLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: AppText(label, variant: AppTextVariant.body)),
        AppBadge(
          label: enabled ? onLabel : offLabel,
          tone: enabled ? AppBadgeTone.success : AppBadgeTone.neutral,
        ),
      ],
    );
  }
}
