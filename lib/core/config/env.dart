enum AppFlavor { dev, staging, prod }

final class FeatureFlags {
  const FeatureFlags({
    required this.crashReporting,
    required this.mockBanner,
    required this.forgotPassword,
  });

  final bool crashReporting;
  final bool mockBanner;
  final bool forgotPassword;

  FeatureFlags copyWith({
    bool? crashReporting,
    bool? mockBanner,
    bool? forgotPassword,
  }) {
    return FeatureFlags(
      crashReporting: crashReporting ?? this.crashReporting,
      mockBanner: mockBanner ?? this.mockBanner,
      forgotPassword: forgotPassword ?? this.forgotPassword,
    );
  }
}

final class EnvConfig {
  const EnvConfig({
    required this.flavor,
    required this.apiBaseUrl,
    required this.appVersion,
    required this.featureFlags,
  });

  final AppFlavor flavor;
  final String apiBaseUrl;
  final String appVersion;
  final FeatureFlags featureFlags;

  String get envName => switch (flavor) {
    AppFlavor.dev => 'development',
    AppFlavor.staging => 'staging',
    AppFlavor.prod => 'production',
  };

  bool get isMockApi =>
      apiBaseUrl.contains('localhost:4106') ||
      apiBaseUrl.contains('127.0.0.1:4106') ||
      apiBaseUrl.contains('10.0.2.2:4106');

  EnvConfig copyWith({
    AppFlavor? flavor,
    String? apiBaseUrl,
    String? appVersion,
    FeatureFlags? featureFlags,
  }) {
    return EnvConfig(
      flavor: flavor ?? this.flavor,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      appVersion: appVersion ?? this.appVersion,
      featureFlags: featureFlags ?? this.featureFlags,
    );
  }

  static EnvConfig fromEnvironment({String? apiUrlOverride}) {
    const rawFlavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    const rawApiUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    const appVersion = String.fromEnvironment(
      'APP_VERSION',
      defaultValue: '1.0.0',
    );

    final flavor = switch (rawFlavor.toLowerCase()) {
      'prod' || 'production' => AppFlavor.prod,
      'staging' => AppFlavor.staging,
      _ => AppFlavor.dev,
    };

    final defaultApiUrl = switch (flavor) {
      AppFlavor.dev => 'http://localhost:4106',
      AppFlavor.staging => 'https://staging-api.example.com',
      AppFlavor.prod => 'https://api.example.com',
    };

    final trimmedOverride = apiUrlOverride?.trim() ?? '';
    final resolvedUrl = trimmedOverride.isNotEmpty
        ? trimmedOverride
        : (rawApiUrl.trim().isNotEmpty ? rawApiUrl.trim() : defaultApiUrl);

    return EnvConfig(
      flavor: flavor,
      apiBaseUrl: resolvedUrl,
      appVersion: appVersion,
      featureFlags: FeatureFlags(
        crashReporting: flavor != AppFlavor.dev,
        mockBanner: flavor == AppFlavor.dev,
        forgotPassword: true,
      ),
    );
  }
}
