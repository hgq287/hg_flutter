import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/core/security/biometric_lock.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_card.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/app_text_field.dart';
import 'package:hg_flutter/shared/ui/error_banner.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';
import 'package:hg_flutter/shared/ui/overlays/confirm_dialog.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _editing = false;
  bool _saving = false;
  String? _error;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  BiometricAvailability _bioAvail = const BiometricAvailability(
    available: false,
    label: 'Biometrics',
  );
  bool _bioEnabled = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(sessionProvider).user;
    _nameCtrl = TextEditingController(text: user?.displayName ?? '');
    _bioCtrl = TextEditingController(text: user?.bio ?? '');
    _bioEnabled = ref.read(biometricLockServiceProvider).isEnabled;
    unawaited(_loadBioAvailability());
  }

  Future<void> _loadBioAvailability() async {
    final avail = await ref
        .read(biometricLockServiceProvider)
        .checkAvailability();
    if (mounted) {
      setState(() => _bioAvail = avail);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _toggleEdit() {
    final user = ref.read(sessionProvider).user;
    setState(() {
      _editing = !_editing;
      _error = null;
      if (_editing) {
        _nameCtrl.text = user?.displayName ?? '';
        _bioCtrl.text = user?.bio ?? '';
      }
    });
  }

  Future<void> _saveProfile() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(profileApiProvider)
          .updateMe(displayName: _nameCtrl.text, bio: _bioCtrl.text);
      ref.read(sessionProvider.notifier).updateUser(updated);
      if (mounted) {
        setState(() => _editing = false);
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _toggleBiometric(bool next) async {
    final s = ref.read(stringsProvider);
    final toast = ref.read(toastControllerProvider);
    if (next && !_bioAvail.available) {
      toast.show(
        s.t('profile.biometricUnavailableToast'),
        tone: ToastTone.warning,
      );
      return;
    }
    final ok = await ref
        .read(biometricLockServiceProvider)
        .setEnabled(next, promptReason: s.t('biometric.promptTitle'));
    if (!mounted) {
      return;
    }
    if (ok) {
      setState(() => _bioEnabled = next);
      toast.show(
        next
            ? s.t('profile.biometricEnabledToast')
            : s.t('profile.biometricDisabledToast'),
        tone: ToastTone.success,
      );
    }
  }

  Future<void> _confirmSignOut() async {
    final s = ref.read(stringsProvider);
    final confirmed = await showAppConfirmDialog(
      context,
      title: s.t('profile.signOutConfirmTitle'),
      message: s.t('profile.signOutConfirmMessage'),
      confirmLabel: s.t('profile.signOut'),
      cancelLabel: s.t('common.cancel'),
    );
    if (!confirmed) {
      return;
    }
    await ref.read(authServiceProvider).signOut();
    ref.read(sessionProvider.notifier).markUnauthenticated();
    if (mounted) {
      context.go('/welcome');
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final s = ref.read(stringsProvider);
    final confirmed = await showAppConfirmDialog(
      context,
      title: s.t('profile.deleteAccountConfirmTitle'),
      message: s.t('profile.deleteAccountConfirmMessage'),
      confirmLabel: s.t('profile.deleteAccount'),
      cancelLabel: s.t('common.cancel'),
      destructive: true,
    );
    if (!confirmed) {
      return;
    }
    try {
      await ref.read(authServiceProvider).deleteAccount();
      ref.read(sessionProvider.notifier).markUnauthenticated();
      ref
          .read(toastControllerProvider)
          .show(s.t('profile.deleteAccountSuccess'), tone: ToastTone.success);
      if (mounted) {
        context.go('/welcome');
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final user = ref.watch(sessionProvider).user;
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                Expanded(
                  child: AppText(
                    s.t('profile.title'),
                    variant: AppTextVariant.title,
                  ),
                ),
                AppButton(
                  label: _editing
                      ? s.t('common.cancel')
                      : s.t('profile.editProfile'),
                  icon: _editing ? AppIconName.close : AppIconName.edit,
                  variant: AppButtonVariant.secondary,
                  fullWidth: false,
                  compact: true,
                  onPressed: _toggleEdit,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: AppSpacing.md),
            ],
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: colors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: AppText(
                          user?.initials ?? 'U',
                          variant: AppTextVariant.heading,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              user?.displayName ?? 'Demo User',
                              variant: AppTextVariant.heading,
                            ),
                            AppText(
                              user?.email ?? '',
                              variant: AppTextVariant.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_editing) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _nameCtrl,
                      label: s.t('profile.displayNameLabel'),
                      semanticIdentifier: 'profile.displayName',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _bioCtrl,
                      label: s.t('profile.bioLabel'),
                      semanticIdentifier: 'profile.bio',
                      placeholder: s.t('profile.bioPlaceholder'),
                      maxLines: 3,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: s.t('common.save'),
                      loading: _saving,
                      onPressed: _saveProfile,
                    ),
                  ] else if ((user?.bio ?? '').isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppText(user!.bio, variant: AppTextVariant.subtitle),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      AppIcon(
                        AppIconName.shield,
                        size: 20,
                        color: colors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              s.t('profile.biometricLock'),
                              variant: AppTextVariant.bodyMedium,
                            ),
                            AppText(
                              _bioAvail.available
                                  ? s.t(
                                      'profile.biometricAvailable',
                                      <String, Object?>{
                                        'type': _bioAvail.label,
                                      },
                                    )
                                  : s.t('profile.biometricUnavailable'),
                              variant: AppTextVariant.caption,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _bioEnabled,
                        onChanged: (v) => unawaited(_toggleBiometric(v)),
                        activeThumbColor: colors.primary,
                      ),
                    ],
                  ),
                  Divider(color: colors.border, height: 24),
                  ScalePressable(
                    onPressed: () => context.push('/profile/settings'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          AppIcon(
                            AppIconName.settings,
                            size: 20,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppText(
                              s.t('profile.settings'),
                              variant: AppTextVariant.bodyMedium,
                            ),
                          ),
                          AppIcon(
                            AppIconName.chevronRight,
                            size: 18,
                            color: colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: s.t('profile.signOut'),
              semanticIdentifier: 'profile.signOut',
              icon: AppIconName.logOut,
              variant: AppButtonVariant.secondary,
              onPressed: _confirmSignOut,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: s.t('profile.deleteAccount'),
              icon: AppIconName.trash,
              variant: AppButtonVariant.danger,
              onPressed: _confirmDeleteAccount,
            ),
          ],
        ),
      ),
    );
  }
}
