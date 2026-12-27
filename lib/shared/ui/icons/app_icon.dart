import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';

enum AppIconName {
  home('home'),
  bell('bell'),
  user('user'),
  settings('settings'),
  chevronLeft('chevron-left'),
  chevronRight('chevron-right'),
  eye('eye'),
  eyeOff('eye-off'),
  mail('mail'),
  lock('lock'),
  plus('plus'),
  trash('trash'),
  edit('edit'),
  check('check'),
  checkCircle('check-circle'),
  close('close'),
  alertCircle('alert-circle'),
  info('info'),
  wifiOff('wifi-off'),
  sun('sun'),
  moon('moon'),
  monitor('monitor'),
  globe('globe'),
  logOut('log-out'),
  refresh('refresh'),
  inbox('inbox'),
  sparkles('sparkles'),
  shield('shield'),
  moreHorizontal('more-horizontal'),
  search('search');

  const AppIconName(this.assetName);

  final String assetName;
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.name, {
    super.key,
    this.size = 20,
    this.color,
    this.semanticLabel,
  });

  final AppIconName name;
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.colors.textPrimary;
    final isDecorative = semanticLabel == null || semanticLabel!.isEmpty;
    final svg = SvgPicture.asset(
      'assets/icons/${name.assetName}.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      excludeFromSemantics: isDecorative,
      semanticsLabel: isDecorative ? null : semanticLabel,
    );
    return isDecorative ? ExcludeSemantics(child: svg) : svg;
  }
}
