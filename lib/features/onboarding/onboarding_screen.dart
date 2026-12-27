import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/illustrations.dart';
import 'package:hg_flutter/shared/ui/motion/motion_tokens.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingDoneProvider.notifier).markDone();
    if (!mounted) {
      return;
    }
    final isAuth = ref.read(sessionProvider).isAuthenticated;
    context.go(isAuth ? '/home' : '/welcome');
  }

  void _next() {
    if (_index < 2) {
      _pageController.nextPage(
        duration: MotionTokens.normal,
        curve: MotionTokens.editorial,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final colors = context.colors;

    final slides =
        <({OnboardingIllustrationKind kind, String title, String body})>[
          (
            kind: OnboardingIllustrationKind.architecture,
            title: s.t('onboarding.slide1Title'),
            body: s.t('onboarding.slide1Body'),
          ),
          (
            kind: OnboardingIllustrationKind.api,
            title: s.t('onboarding.slide2Title'),
            body: s.t('onboarding.slide2Body'),
          ),
          (
            kind: OnboardingIllustrationKind.themes,
            title: s.t('onboarding.slide3Title'),
            body: s.t('onboarding.slide3Body'),
          ),
        ];

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ScalePressable(
                    semanticLabel: s.t('onboarding.skip'),
                    semanticIdentifier: 'onboarding.skip',
                    onPressed: _finish,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xxs,
                      ),
                      child: AppText(
                        s.t('onboarding.skip'),
                        variant: AppTextVariant.label,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, idx) {
                  final slide = slides[idx];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OnboardingIllustration(slide.kind),
                        const SizedBox(height: AppSpacing.xl),
                        AppText(
                          slide.title,
                          variant: AppTextVariant.title,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppText(
                          slide.body,
                          variant: AppTextVariant.subtitle,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(slides.length, (idx) {
                final active = idx == _index;
                return AnimatedContainer(
                  duration: MotionTokens.fast,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? colors.primary : colors.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: AppButton(
                label: _index == slides.length - 1
                    ? s.t('onboarding.getStarted')
                    : s.t('onboarding.next'),
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
