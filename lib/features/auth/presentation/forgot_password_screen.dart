import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_card.dart';
import 'package:hg_flutter/shared/ui/app_header_bar.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/app_text_field.dart';
import 'package:hg_flutter/shared/ui/error_banner.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final TextEditingController _emailCtrl = TextEditingController();
  String? _emailError;
  String? _serverError;
  bool _submitting = false;
  bool _sent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = ref.read(stringsProvider);
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _emailError = s.t('auth.validation.emailRequired'));
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _emailError = s.t('auth.validation.invalidEmail'));
      return;
    }

    setState(() {
      _emailError = null;
      _serverError = null;
      _submitting = true;
    });
    try {
      await ref.read(authServiceProvider).forgotPassword(email);
      if (mounted) {
        setState(() => _sent = true);
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() => _serverError = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            AppHeaderBar(
              title: s.t('auth.forgotTitle'),
              onBack: () =>
                  context.canPop() ? context.pop() : context.go('/sign-in'),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      s.t('auth.forgotSubtitle'),
                      variant: AppTextVariant.subtitle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_serverError != null) ...[
                      ErrorBanner(message: _serverError!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (_sent) ...[
                      AppCard(
                        child: Row(
                          children: [
                            AppIcon(
                              AppIconName.checkCircle,
                              size: 20,
                              color: colors.success,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: AppText(
                                s.t('auth.resetSentMessage'),
                                variant: AppTextVariant.body,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: s.t('auth.backToSignIn'),
                        variant: AppButtonVariant.secondary,
                        onPressed: () => context.go('/sign-in'),
                      ),
                    ] else ...[
                      AppTextField(
                        controller: _emailCtrl,
                        label: s.t('auth.emailLabel'),
                        placeholder: s.t('auth.emailPlaceholder'),
                        leadingIcon: AppIconName.mail,
                        keyboardType: TextInputType.emailAddress,
                        errorText: _emailError,
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: s.t('auth.sendResetButton'),
                        loading: _submitting,
                        onPressed: _submit,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
