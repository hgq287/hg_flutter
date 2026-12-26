import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class BiometricLockOverlay extends ConsumerStatefulWidget {
  const BiometricLockOverlay({
    super.key,
    required this.child,
    this.initiallyLocked = false,
  });

  final Widget child;
  final bool initiallyLocked;

  @override
  ConsumerState<BiometricLockOverlay> createState() =>
      _BiometricLockOverlayState();
}

class _BiometricLockOverlayState extends ConsumerState<BiometricLockOverlay>
    with WidgetsBindingObserver {
  late bool _locked;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _locked = widget.initiallyLocked;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isAuth = ref.read(sessionProvider).isAuthenticated;
    final enabled = ref.read(biometricLockServiceProvider).isEnabled;
    if (state == AppLifecycleState.resumed && isAuth && enabled) {
      setState(() {
        _locked = true;
        _failed = false;
      });
    }
  }

  Future<void> _unlock() async {
    final s = ref.read(stringsProvider);
    final ok = await ref
        .read(biometricLockServiceProvider)
        .unlock(s.t('biometric.promptTitle'));
    if (!mounted) {
      return;
    }
    setState(() {
      _locked = !ok;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) {
      return widget.child;
    }
    final s = ref.watch(stringsProvider);
    final colors = context.colors;

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: Scaffold(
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
                          color: colors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: AppIcon(
                          AppIconName.lock,
                          size: 28,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppText(
                        s.t('biometric.lockedTitle'),
                        variant: AppTextVariant.title,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      AppText(
                        s.t('biometric.lockedSubtitle'),
                        variant: AppTextVariant.subtitle,
                        textAlign: TextAlign.center,
                      ),
                      if (_failed) ...[
                        const SizedBox(height: AppSpacing.sm),
                        AppText(
                          s.t('biometric.failed'),
                          variant: AppTextVariant.caption,
                          color: colors.danger,
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: s.t('biometric.unlockCta'),
                        icon: AppIconName.shield,
                        onPressed: _unlock,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
