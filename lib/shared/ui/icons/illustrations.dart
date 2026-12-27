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
    this.semanticLabel,
  });

  final OnboardingIllustrationKind kind;
  final double width;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isDecorative = semanticLabel == null || semanticLabel!.isEmpty;
    final svg = SvgPicture.asset(
      'assets/illustrations/${kind.assetName}.svg',
      width: width,
      height: height,
      excludeFromSemantics: isDecorative,
      semanticsLabel: isDecorative ? null : semanticLabel,
    );
    return isDecorative ? ExcludeSemantics(child: svg) : svg;
  }
}
