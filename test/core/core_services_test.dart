import 'package:flutter_test/flutter_test.dart';
import 'package:hg_flutter/app/router.dart';
import 'package:hg_flutter/core/config/env.dart';
import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/http/refresh_coordinator.dart';
import 'package:hg_flutter/core/http/token_store.dart';
import 'package:hg_flutter/core/logging/app_logger.dart';
import 'package:hg_flutter/core/notifications/push_adapter.dart';
import 'package:hg_flutter/core/remote_config/remote_config_service.dart';
import 'package:hg_flutter/core/remote_config/semver.dart';
import 'package:hg_flutter/core/security/biometric_lock.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';
import 'package:hg_flutter/core/storage/storage.dart';
import 'package:hg_flutter/core/telemetry/telemetry.dart';

class _StubApiClient implements ApiClient {
  Map<String, dynamic> nextGet = <String, dynamic>{};
  final List<String> calls = <String>[];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    calls.add('GET $path');
    return nextGet;
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    calls.add('POST $path');
    return <String, dynamic>{'ok': true};
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    calls.add('PATCH $path');
    return <String, dynamic>{'ok': true};
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    calls.add('DELETE $path');
    return <String, dynamic>{'ok': true};
  }
}

void main() {
  group('Core services', () {
    test('AppLogger.redact hides bearer tokens and passwords', () {
      const raw =
          'Authorization: Bearer secret_abc123 "password": "Password123!"';
      final cleaned = AppLogger.redact(raw);
      expect(cleaned, isNot(contains('secret_abc123')));
      expect(cleaned, isNot(contains('Password123!')));
      expect(cleaned, contains('[REDACTED]'));
    });

    test('EnvConfig applies API URL override', () {
      final env = EnvConfig.fromEnvironment(
        apiUrlOverride: 'http://10.0.2.2:4106',
      );
      expect(env.apiBaseUrl, 'http://10.0.2.2:4106');
      expect(env.isMockApi, isTrue);
    });

    test('SettingsRepository persists appearance, locale, onboarding, and override', () async {
      final kv = InMemoryKeyValueStorage();
      final repo = SettingsRepository(kv);

      expect(repo.getAppearance(), AppearanceMode.system);
      expect(repo.getLocale(), AppLocale.en);
      expect(repo.isOnboardingDone(), isFalse);

      await repo.setAppearance(AppearanceMode.dark);
      await repo.setLocale(AppLocale.vi);
      await repo.setOnboardingDone(true);
      await repo.setApiUrlOverride('http://localhost:4106');

      expect(repo.getAppearance(), AppearanceMode.dark);
      expect(repo.getLocale(), AppLocale.vi);
      expect(repo.isOnboardingDone(), isTrue);
      expect(repo.getApiUrlOverride(), 'http://localhost:4106');
      expect(repo.allKeys().length, 4);

      await repo.setApiUrlOverride('');
      expect(repo.getApiUrlOverride(), isNull);
    });

    test('RefreshCoordinator coalesces concurrent refresh calls into single flight', () async {
      final storage = InMemorySecureStorage();
      final store = TokenStore(storage);
      await store.save(
        const TokenPair(accessToken: 'old_a', refreshToken: 'old_r'),
      );

      var refreshCount = 0;
      final coordinator = RefreshCoordinator(
        tokenStore: store,
        onRefresh: (refreshToken) async {
          refreshCount += 1;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const TokenPair(accessToken: 'new_a', refreshToken: 'new_r');
        },
      );

      final results = await Future.wait<TokenPair?>([
        coordinator.refresh(),
        coordinator.refresh(),
        coordinator.refresh(),
      ]);

      expect(refreshCount, 1);
      expect(results.every((r) => r?.accessToken == 'new_a'), isTrue);
      expect((await store.read())?.refreshToken, 'new_r');
    });

    test('TelemetryBuffer keeps at most 50 recent events', () {
      final telemetry = DefaultTelemetryService();
      for (var i = 0; i < 65; i++) {
        telemetry.trackEvent('event_$i');
      }
      expect(telemetry.buffer.records.length, 50);
      expect(telemetry.buffer.records.first.name, 'event_15');
      expect(telemetry.buffer.records.last.name, 'event_64');
    });

    test(
      'semver and RemoteConfigService evaluate maintenance and force update',
      () async {
        expect(isVersionBelow('1.0.0', '1.2.0'), isTrue);
        expect(isVersionBelow('1.2.0', '1.2.0'), isFalse);
        expect(isVersionBelow('2.0.0', '1.9.9'), isFalse);

        final client = _StubApiClient()
          ..nextGet = <String, dynamic>{
            'minVersion': '2.0.0',
            'maintenance': false,
            'storeUrl': 'https://apps.apple.com',
          };
        final service = RemoteConfigService(client);
        final cfg = await service.fetch();
        final decision = service.evaluate(config: cfg, currentVersion: '1.0.0');
        expect(decision.kind, AppGateKind.forceUpdate);

        final maintDecision = service.evaluate(
          config: const RemoteConfig(
            maintenance: true,
            maintenanceMessage: 'Back soon',
          ),
          currentVersion: '2.0.0',
        );
        expect(maintDecision.kind, AppGateKind.maintenance);
        expect(maintDecision.message, 'Back soon');
      },
    );

    test('PushRegistrationService requests permission and registers/unregisters device', () async {
      final adapter = MockPushNotificationAdapter();
      final client = _StubApiClient();
      final service = PushRegistrationService(
        adapter: adapter,
        apiClient: client,
      );

      final token = await service.enableAndRegister();
      expect(token, isNotNull);
      expect(client.calls, contains('POST /v1/devices'));

      await service.unregister();
      expect(client.calls.last, startsWith('DELETE /v1/devices/'));
      adapter.dispose();
    });

    test(
      'BiometricLockService checks availability and toggles setting',
      () async {
        final kv = InMemoryKeyValueStorage();
        final settings = SettingsRepository(kv);
        final adapter = FakeBiometricAuthAdapter(
          available: true,
          shouldSucceed: true,
        );
        final service = BiometricLockService(
          adapter: adapter,
          settings: settings,
        );

        expect(service.isEnabled, isFalse);
        final enabled = await service.setEnabled(true, promptReason: 'Unlock');
        expect(enabled, isTrue);
        expect(service.isEnabled, isTrue);

        await service.setEnabled(false, promptReason: 'Unlock');
        expect(service.isEnabled, isFalse);

        adapter.available = false;
        final blocked = await service.setEnabled(true, promptReason: 'Unlock');
        expect(blocked, isFalse);
      },
    );

    test(
      'normalizeDeepLink handles hgapp:// and https://hgapp.example.com',
      () {
        expect(normalizeDeepLink('hgapp://notifications'), '/notifications');
        expect(normalizeDeepLink('hgapp://home/items/123'), '/home/items/123');
        expect(
          normalizeDeepLink('https://hgapp.example.com/profile/settings'),
          '/profile/settings',
        );
      },
    );
  });
}
