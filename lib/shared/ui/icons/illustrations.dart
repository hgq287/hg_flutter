import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

enum OnboardingIllustrationKind {
  architecture('onboarding-architecture'),
  api('onboarding-api'),
  themes('onboarding-themes');

  const OnboardingIllustrationKind(this.assetName);
  final String assetName;
}

class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration(
    this.kind, {
    super.key,
    this.width = 240,
    this.height = 180,
  });

  final OnboardingIllustrationKind kind;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/illustrations/${kind.assetName}.svg',
      width: width,
      height: height,
      semanticsLabel: kind.assetName,
    );
  }
}
