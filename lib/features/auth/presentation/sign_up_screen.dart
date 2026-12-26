import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/errors/app_error.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_header_bar.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/app_text_field.dart';
import 'package:hg_flutter/shared/ui/error_banner.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _serverError;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = ref.read(stringsProvider);
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    String? nameErr;
    String? emailErr;
    String? passErr;
    if (name.isEmpty) {
      nameErr = s.t('auth.validation.displayNameRequired');
    }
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
      _nameError = nameErr;
      _emailError = emailErr;
      _passwordError = passErr;
      _serverError = null;
    });
    if (nameErr != null || emailErr != null || passErr != null) {
      return;
    }

    setState(() => _submitting = true);
    try {
      final user = await ref
          .read(authServiceProvider)
          .signUp(displayName: name, email: email, password: password);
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
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            AppHeaderBar(
              title: s.t('auth.signUpTitle'),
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
                      s.t('auth.signUpSubtitle'),
                      variant: AppTextVariant.subtitle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_serverError != null) ...[
                      ErrorBanner(message: _serverError!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppTextField(
                      fieldKey: const Key('signUpName'),
                      controller: _nameCtrl,
                      label: s.t('auth.displayNameLabel'),
                      placeholder: s.t('auth.displayNamePlaceholder'),
                      leadingIcon: AppIconName.user,
                      errorText: _nameError,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: const Key('signUpEmail'),
                      controller: _emailCtrl,
                      label: s.t('auth.emailLabel'),
                      placeholder: s.t('auth.emailPlaceholder'),
                      leadingIcon: AppIconName.mail,
                      keyboardType: TextInputType.emailAddress,
                      errorText: _emailError,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      fieldKey: const Key('signUpPassword'),
                      controller: _passwordCtrl,
                      label: s.t('auth.passwordLabel'),
                      placeholder: s.t('auth.passwordPlaceholder'),
                      leadingIcon: AppIconName.lock,
                      obscureText: true,
                      errorText: _passwordError,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: s.t('auth.signUpButton'),
                      loading: _submitting,
                      onPressed: _submit,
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
