import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/brand_mark.dart';
import 'package:hg_flutter/shared/ui/motion/fade_in_view.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final colors = context.colors;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0F12),
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FadeInView(child: BrandMark(size: 72)),
                      const SizedBox(height: AppSpacing.lg),
                      FadeInView(
                        delayMs: 55,
                        child: AppText(
                          s.t('welcome.title'),
                          variant: AppTextVariant.display,
                          color: colors.onDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      FadeInView(
                        delayMs: 110,
                        child: AppText(
                          s.t('welcome.subtitle'),
                          variant: AppTextVariant.subtitle,
                          color: colors.onDarkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadii.xxl),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppButton(
                        label: s.t('welcome.signIn'),
                        semanticIdentifier: 'welcome.signIn',
                        onPressed: () => context.push('/sign-in'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: s.t('welcome.createAccount'),
                        semanticIdentifier: 'welcome.createAccount',
                        variant: AppButtonVariant.secondary,
                        onPressed: () => context.push('/sign-up'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
