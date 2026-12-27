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
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  late final TextEditingController _emailCtrl;
  final TextEditingController _passwordCtrl = TextEditingController();
  String? _emailError;
  String? _passwordError;
  String? _serverError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final lastEmail = ref.read(settingsRepositoryProvider).getLastEmail() ?? '';
    _emailCtrl = TextEditingController(text: lastEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = ref.read(stringsProvider);
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    String? emailErr;
    String? passErr;
    if (email.isEmpty) {
      emailErr = s.t('auth.validation.emailRequired');
    } else if (!email.contains('@') || !email.contains('.')) {
      emailErr = s.t('auth.validation.invalidEmail');
    }
    if (password.isEmpty) {
      passErr = s.t('auth.validation.passwordRequired');
    } else if (password.length < 8) {
      passErr = s.t('auth.validation.passwordMin', <String, Object?>{'min': 8});
    }

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
      _serverError = null;
    });
    if (emailErr != null || passErr != null) {
      return;
    }

    setState(() => _submitting = true);
    try {
      final user = await ref
          .read(authServiceProvider)
          .signIn(email: email, password: password);
      ref.read(sessionProvider.notifier).setAuthenticated(user);
      if (mounted) {
        context.go('/home');
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() => _serverError = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _serverError = s.t('common.unexpectedError'));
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
    final flags = ref.watch(featureFlagsProvider);
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            AppHeaderBar(
              title: s.t('auth.signInTitle'),
              onBack: () =>
                  context.canPop() ? context.pop() : context.go('/welcome'),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      s.t('auth.signInSubtitle'),
                      variant: AppTextVariant.subtitle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_serverError != null) ...[
                      ErrorBanner(message: _serverError!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppTextField(
                      fieldKey: const Key('signInEmail'),
                      controller: _emailCtrl,
                      label: s.t('auth.emailLabel'),
                      semanticIdentifier: 'signIn.email',
                      placeholder: s.t('auth.emailPlaceholder'),
                      leadingIcon: AppIconName.mail,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      errorText: _emailError,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: const Key('signInPassword'),
                      controller: _passwordCtrl,
                      label: s.t('auth.passwordLabel'),
                      semanticIdentifier: 'signIn.password',
                      placeholder: s.t('auth.passwordPlaceholder'),
                      leadingIcon: AppIconName.lock,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      errorText: _passwordError,
                      onSubmitted: (_) => _submit(),
                    ),
                    if (flags.forgotPassword) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ScalePressable(
                          onPressed: () => context.push('/forgot-password'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: AppText(
                              s.t('auth.forgotPassword'),
                              variant: AppTextVariant.label,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: s.t('auth.signInButton'),
                      semanticIdentifier: 'signIn.submit',
                      loading: _submitting,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      subtle: true,
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(
                        children: [
                          AppIcon(
                            AppIconName.info,
                            size: 16,
                            color: colors.textMuted,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: AppText(
                              s.t('auth.demoHint'),
                              variant: AppTextVariant.caption,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppText(
                          s.t('auth.noAccountPrompt'),
                          variant: AppTextVariant.caption,
                        ),
                        const SizedBox(width: 6),
                        ScalePressable(
                          onPressed: () => context.push('/sign-up'),
                          child: AppText(
                            s.t('welcome.createAccount'),
                            variant: AppTextVariant.label,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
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
