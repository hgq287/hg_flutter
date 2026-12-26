import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/brand/hg-logo.svg',
      width: size,
      height: size,
      semanticsLabel: 'hg logo',
    );
  }
}
