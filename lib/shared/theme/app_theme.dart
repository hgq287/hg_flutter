import 'package:material_ui/material_ui.dart';

@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfacePressed,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.primaryPressed,
    required this.primaryTint,
    required this.onPrimary,
    required this.success,
    required this.successTint,
    required this.warning,
    required this.warningTint,
    required this.danger,
    required this.dangerTint,
    required this.info,
    required this.infoTint,
    required this.overlay,
    required this.scrimStrong,
    required this.onDark,
    required this.onDarkMuted,
    required this.tabBarBg,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfacePressed;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color primary;
  final Color primaryPressed;
  final Color primaryTint;
  final Color onPrimary;
  final Color success;
  final Color successTint;
  final Color warning;
  final Color warningTint;
  final Color danger;
  final Color dangerTint;
  final Color info;
  final Color infoTint;
  final Color overlay;
  final Color scrimStrong;
  final Color onDark;
  final Color onDarkMuted;
  final Color tabBarBg;

  static const light = AppColors(
    canvas: Color(0xFFF7F6F3),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF1EFEA),
    surfacePressed: Color(0xFFE7E3DC),
    border: Color(0xFFE7E5E0),
    borderStrong: Color(0xFFD4CFC7),
    textPrimary: Color(0xFF141413),
    textSecondary: Color(0xFF4A4945),
    textMuted: Color(0xFF6E6C66),
    primary: Color(0xFFA66E24),
    primaryPressed: Color(0xFF8B5A1B),
    primaryTint: Color(0xFFFAF1E4),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF16794B),
    successTint: Color(0xFFEAF7F0),
    warning: Color(0xFFB25E09),
    warningTint: Color(0xFFFEF5E7),
    danger: Color(0xFFC0292B),
    dangerTint: Color(0xFFFDEEEE),
    info: Color(0xFF1F57C3),
    infoTint: Color(0xFFEEF3FD),
    overlay: Color(0x7A111110),
    scrimStrong: Color(0xB80E0F12),
    onDark: Color(0xFFFAF9F7),
    onDarkMuted: Color(0xC7FAF9F7),
    tabBarBg: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    canvas: Color(0xFF0D0F12),
    surface: Color(0xFF15181E),
    surfaceSubtle: Color(0xFF1E232C),
    surfacePressed: Color(0xFF272D38),
    border: Color(0xFF232832),
    borderStrong: Color(0xFF343C4A),
    textPrimary: Color(0xFFF5F4F1),
    textSecondary: Color(0xFFC5C3BC),
    textMuted: Color(0xFF8D8C86),
    primary: Color(0xFFE2A854),
    primaryPressed: Color(0xFFCC933F),
    primaryTint: Color(0x29E2A854),
    onPrimary: Color(0xFF141413),
    success: Color(0xFF4ADE80),
    successTint: Color(0x244ADE80),
    warning: Color(0xFFFBBF24),
    warningTint: Color(0x24FBBF24),
    danger: Color(0xFFF87171),
    dangerTint: Color(0x26F87171),
    info: Color(0xFF60A5FA),
    infoTint: Color(0x2660A5FA),
    overlay: Color(0xA6050608),
    scrimStrong: Color(0xD1080A0E),
    onDark: Color(0xFFF5F4F1),
    onDarkMuted: Color(0xC7F5F4F1),
    tabBarBg: Color(0xFF12151B),
  );

  @override
  AppColors copyWith({Color? primary}) {
    return AppColors(
      canvas: canvas,
      surface: surface,
      surfaceSubtle: surfaceSubtle,
      surfacePressed: surfacePressed,
      border: border,
      borderStrong: borderStrong,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      textMuted: textMuted,
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed,
      primaryTint: primaryTint,
      onPrimary: onPrimary,
      success: success,
      successTint: successTint,
      warning: warning,
      warningTint: warningTint,
      danger: danger,
      dangerTint: dangerTint,
      info: info,
      infoTint: infoTint,
      overlay: overlay,
      scrimStrong: scrimStrong,
      onDark: onDark,
      onDarkMuted: onDarkMuted,
      tabBarBg: tabBarBg,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) {
      return this;
    }
    return t < 0.5 ? this : other;
  }
}

extension AppThemeContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

ThemeData buildLightTheme() => _buildTheme(Brightness.light, AppColors.light);

ThemeData buildDarkTheme() => _buildTheme(Brightness.dark, AppColors.dark);

ThemeData _buildTheme(Brightness brightness, AppColors colors) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: colors.primary,
    onPrimary: colors.onPrimary,
    secondary: colors.primary,
    onSecondary: colors.onPrimary,
    error: colors.danger,
    onError: colors.onPrimary,
    surface: colors.surface,
    onSurface: colors.textPrimary,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.canvas,
    dividerColor: colors.border,
    extensions: <ThemeExtension<dynamic>>[colors],
    appBarTheme: AppBarTheme(
      backgroundColor: colors.canvas,
      foregroundColor: colors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardColor: colors.surface,
    splashFactory: NoSplash.splashFactory,
    highlightColor: isDark ? colors.surfacePressed : colors.surfaceSubtle,
  );
}
