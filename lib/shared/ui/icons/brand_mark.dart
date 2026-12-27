import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isDecorative = semanticLabel == null || semanticLabel!.isEmpty;
    final svg = SvgPicture.asset(
      'assets/brand/hg-logo.svg',
      width: size,
      height: size,
      excludeFromSemantics: isDecorative,
      semanticsLabel: isDecorative ? null : semanticLabel,
    );
    return isDecorative ? ExcludeSemantics(child: svg) : svg;
  }
}
