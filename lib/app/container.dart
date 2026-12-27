import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_flutter/core/config/env.dart';
import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/http/token_store.dart';
import 'package:hg_flutter/core/logging/app_logger.dart';
import 'package:hg_flutter/core/notifications/push_adapter.dart';
import 'package:hg_flutter/core/offline/offline_mutation_queue.dart';
import 'package:hg_flutter/core/remote_config/remote_config_service.dart';
import 'package:hg_flutter/core/security/biometric_lock.dart';
import 'package:hg_flutter/core/session/session.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';
import 'package:hg_flutter/core/storage/storage.dart';
import 'package:hg_flutter/core/telemetry/telemetry.dart';
import 'package:hg_flutter/features/auth/data/auth_service.dart';
import 'package:hg_flutter/features/home/data/items_api.dart';
import 'package:hg_flutter/features/notifications/data/notifications_api.dart';
import 'package:hg_flutter/features/profile/data/profile_api.dart';
import 'package:hg_flutter/shared/i18n/app_strings.dart';
import 'package:hg_flutter/shared/ui/error_boundary.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';

final secureStorageProvider = Provider<SecureStorage>(
  (ref) => InMemorySecureStorage(),
);

final kvStorageProvider = Provider<KeyValueStorage>(
  (ref) => InMemoryKeyValueStorage(),
);

final appLoggerProvider = Provider<AppLogger>((ref) => AppLogger());

final telemetryProvider = Provider<DefaultTelemetryService>(
  (ref) => DefaultTelemetryService(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(kvStorageProvider)),
);

final envConfigProvider = Provider<EnvConfig>((ref) {
  final settings = ref.watch(settingsRepositoryProvider);
  return EnvConfig.fromEnvironment(
    apiUrlOverride: settings.getApiUrlOverride(),
  );
});

class FeatureFlagsNotifier extends Notifier<FeatureFlags> {
  @override
  FeatureFlags build() => ref.watch(envConfigProvider).featureFlags;

  void setCrashReporting(bool enabled) =>
      state = state.copyWith(crashReporting: enabled);

  void setMockBanner(bool enabled) =>
      state = state.copyWith(mockBanner: enabled);

  void setForgotPassword(bool enabled) =>
      state = state.copyWith(forgotPassword: enabled);
}

final featureFlagsProvider =
    NotifierProvider<FeatureFlagsNotifier, FeatureFlags>(
      FeatureFlagsNotifier.new,
    );

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => TokenStore(ref.watch(secureStorageProvider)),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final env = ref.watch(envConfigProvider);
  final tokenStore = ref.watch(tokenStoreProvider);
  return DioApiClient(
    baseUrl: env.apiBaseUrl,
    tokenStore: tokenStore,
    onSessionExpired: () async {
      ref.read(sessionProvider.notifier).markUnauthenticated();
    },
  );
});

final remoteConfigServiceProvider = Provider<RemoteConfigService>(
  (ref) => RemoteConfigService(ref.watch(apiClientProvider)),
);

class AppGateNotifier extends Notifier<AppGateDecision> {
  @override
  AppGateDecision build() => AppGateDecision.none;

  Future<void> checkRemoteConfig() async {
    try {
      final service = ref.read(remoteConfigServiceProvider);
      final env = ref.read(envConfigProvider);
      final config = await service.fetch();
      state = service.evaluate(config: config, currentVersion: env.appVersion);
    } catch (_) {
      // Non-blocking on startup if server is unreachable
    }
  }

  void simulateForceUpdate() {
    state = const AppGateDecision(
      kind: AppGateKind.forceUpdate,
      storeUrl: 'https://apps.apple.com',
      isSimulated: true,
    );
  }

  void simulateMaintenance() {
    state = const AppGateDecision(
      kind: AppGateKind.maintenance,
      isSimulated: true,
    );
  }

  void clear() {
    state = AppGateDecision.none;
  }
}

final appGateProvider = NotifierProvider<AppGateNotifier, AppGateDecision>(
  AppGateNotifier.new,
);

final pushAdapterProvider = Provider<PushNotificationAdapter>((ref) {
  final adapter = MockPushNotificationAdapter();
  ref.onDispose(adapter.dispose);
  return adapter;
});

final pushRegistrationServiceProvider = Provider<PushRegistrationService>(
  (ref) => PushRegistrationService(
    adapter: ref.watch(pushAdapterProvider),
    apiClient: ref.watch(apiClientProvider),
  ),
);

final biometricAdapterProvider = Provider<BiometricAuthAdapter>(
  (ref) => LocalAuthBiometricAdapter(),
);

final biometricLockServiceProvider = Provider<BiometricLockService>(
  (ref) => BiometricLockService(
    adapter: ref.watch(biometricAdapterProvider),
    settings: ref.watch(settingsRepositoryProvider),
  ),
);

class AppearanceNotifier extends Notifier<AppearanceMode> {
  @override
  AppearanceMode build() =>
      ref.watch(settingsRepositoryProvider).getAppearance();

  Future<void> setMode(AppearanceMode mode) async {
    state = mode;
    await ref.read(settingsRepositoryProvider).setAppearance(mode);
  }
}

final appearanceProvider = NotifierProvider<AppearanceNotifier, AppearanceMode>(
  AppearanceNotifier.new,
);

class LocaleNotifier extends Notifier<AppLocale> {
  @override
  AppLocale build() => ref.watch(settingsRepositoryProvider).getLocale();

  Future<void> setLocale(AppLocale locale) async {
    state = locale;
    await ref.read(settingsRepositoryProvider).setLocale(locale);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, AppLocale>(
  LocaleNotifier.new,
);

final stringsProvider = Provider<AppStrings>(
  (ref) => AppStrings(ref.watch(localeProvider)),
);

class OnboardingDoneNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).isOnboardingDone();

  Future<void> markDone() async {
    state = true;
    await ref.read(settingsRepositoryProvider).setOnboardingDone(true);
  }

  Future<void> reset() async {
    state = false;
    await ref.read(settingsRepositoryProvider).setOnboardingDone(false);
  }
}

final onboardingDoneProvider = NotifierProvider<OnboardingDoneNotifier, bool>(
  OnboardingDoneNotifier.new,
);

final toastControllerProvider = Provider<ToastController>((ref) {
  final controller = ToastController();
  ref.onDispose(controller.dispose);
  return controller;
});

final errorBoundaryControllerProvider = Provider<ErrorBoundaryController>((
  ref,
) {
  final controller = ErrorBoundaryController();
  ref.onDispose(controller.dispose);
  return controller;
});

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(
    apiClient: ref.watch(apiClientProvider),
    tokenStore: ref.watch(tokenStoreProvider),
    settings: ref.watch(settingsRepositoryProvider),
    telemetry: ref.watch(telemetryProvider),
  ),
);

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() => SessionState.unknown;

  Future<void> restore() async {
    final user = await ref.read(authServiceProvider).restoreSession();
    state = user != null
        ? SessionState(status: SessionStatus.authenticated, user: user)
        : SessionState.unauthenticated;
  }

  void setAuthenticated(AuthUser user) {
    state = SessionState(status: SessionStatus.authenticated, user: user);
  }

  void updateUser(AuthUser user) {
    if (state.isAuthenticated) {
      state = SessionState(status: SessionStatus.authenticated, user: user);
    }
  }

  void markUnauthenticated() {
    state = SessionState.unauthenticated;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);

final itemsApiProvider = Provider<ItemsApi>(
  (ref) => ItemsApi(ref.watch(apiClientProvider)),
);

final notificationsApiProvider = Provider<NotificationsApi>(
  (ref) => NotificationsApi(ref.watch(apiClientProvider)),
);

final profileApiProvider = Provider<ProfileApi>(
  (ref) => ProfileApi(ref.watch(apiClientProvider)),
);

final offlineMutationQueueProvider = Provider<OfflineMutationQueue>(
  (ref) => OfflineMutationQueue(ref.watch(kvStorageProvider)),
);

final class OfflineSyncState {
  const OfflineSyncState({
    this.isOffline = false,
    this.pendingCount = 0,
    this.isSyncing = false,
  });

  final bool isOffline;
  final int pendingCount;
  final bool isSyncing;

  OfflineSyncState copyWith({
    bool? isOffline,
    int? pendingCount,
    bool? isSyncing,
  }) {
    return OfflineSyncState(
      isOffline: isOffline ?? this.isOffline,
      pendingCount: pendingCount ?? this.pendingCount,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}

class OfflineSyncNotifier extends Notifier<OfflineSyncState> {
  @override
  OfflineSyncState build() {
    final queue = ref.watch(offlineMutationQueueProvider);
    return OfflineSyncState(pendingCount: queue.length);
  }

  void setOffline(bool offline) {
    state = state.copyWith(isOffline: offline);
  }

  void refreshCount() {
    final queue = ref.read(offlineMutationQueueProvider);
    state = state.copyWith(pendingCount: queue.length);
  }

  void setSyncing(bool syncing) {
    state = state.copyWith(isSyncing: syncing);
  }
}

final offlineSyncProvider =
    NotifierProvider<OfflineSyncNotifier, OfflineSyncState>(
      OfflineSyncNotifier.new,
    );
