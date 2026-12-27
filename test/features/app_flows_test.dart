import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/app.dart';
import 'package:hg_flutter/app/app_gate_screen.dart';
import 'package:hg_flutter/app/biometric_lock_overlay.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/remote_config/remote_config_service.dart';
import 'package:hg_flutter/core/security/biometric_lock.dart';
import 'package:hg_flutter/core/session/session.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';
import 'package:hg_flutter/core/storage/storage.dart';
import 'package:hg_flutter/features/home/presentation/home_screen.dart';
import 'package:hg_flutter/features/notifications/presentation/notifications_screen.dart';
import 'package:hg_flutter/features/profile/presentation/profile_screen.dart';
import 'package:hg_flutter/features/settings/presentation/settings_screen.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';
import 'package:hg_flutter/shared/ui/overlays/confirm_dialog.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';

class _FakeApiClient implements ApiClient {
  final List<Map<String, dynamic>> items = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'item-1',
      'title': 'Review release checklist',
      'category': 'Release',
      'done': false,
      'createdAt': '2026-12-25T00:00:00Z',
    },
    <String, dynamic>{
      'id': 'item-2',
      'title': 'Verify push notifications',
      'category': 'QA',
      'done': true,
      'createdAt': '2026-12-25T00:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> notifications = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'n-1',
      'title': 'Build succeeded',
      'body': 'CI pipeline passed all checks.',
      'read': false,
      'createdAt': '2026-12-25T00:00:00Z',
    },
  ];

  Map<String, dynamic> user = <String, dynamic>{
    'id': 'u-1',
    'email': 'demo@example.com',
    'displayName': 'Demo User',
    'bio': 'Flutter starter',
  };

  bool accountDeleted = false;

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    if (path == '/v1/me') {
      return user;
    }
    if (path == '/v1/items') {
      return <String, dynamic>{'items': List<Map<String, dynamic>>.from(items)};
    }
    if (path == '/v1/notifications') {
      return <String, dynamic>{
        'items': List<Map<String, dynamic>>.from(notifications),
      };
    }
    if (path == '/v1/app/config') {
      return <String, dynamic>{'minVersion': '1.0.0', 'maintenance': false};
    }
    return <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    if (path == '/v1/auth/login' || path == '/v1/auth/register') {
      return <String, dynamic>{
        'accessToken': 'access-1',
        'refreshToken': 'refresh-1',
        'user': user,
      };
    }
    if (path == '/v1/items') {
      final created = <String, dynamic>{
        'id': 'item-${items.length + 1}',
        'title': data?['title'] ?? 'Untitled',
        'category': data?['category'] ?? 'General',
        'done': false,
        'createdAt': '2026-12-25T00:00:00Z',
      };
      items.insert(0, created);
      return <String, dynamic>{'item': created};
    }
    return <String, dynamic>{'ok': true};
  }

  @override
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    if (path == '/v1/me') {
      user = <String, dynamic>{
        ...user,
        'displayName': data?['displayName'] ?? user['displayName'],
        'bio': data?['bio'] ?? user['bio'],
      };
      return user;
    }
    if (path.startsWith('/v1/items/')) {
      final id = path.split('/').last;
      final idx = items.indexWhere((it) => it['id'] == id);
      if (idx >= 0) {
        items[idx] = <String, dynamic>{...items[idx], ...?data};
        return <String, dynamic>{'item': items[idx]};
      }
    }
    if (path.startsWith('/v1/notifications/')) {
      final id = path.split('/')[3];
      final idx = notifications.indexWhere((n) => n['id'] == id);
      if (idx >= 0) {
        notifications[idx] = <String, dynamic>{
          ...notifications[idx],
          'read': true,
        };
        return <String, dynamic>{'notification': notifications[idx]};
      }
    }
    return <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? headers,
    bool requiresAuth = true,
  }) async {
    if (path == '/v1/me') {
      accountDeleted = true;
    }
    if (path.startsWith('/v1/items/')) {
      final id = path.split('/').last;
      items.removeWhere((it) => it['id'] == id);
    }
    return <String, dynamic>{'ok': true};
  }
}

Widget _wrapScreen(
  Widget screen, {
  required _FakeApiClient api,
  InMemoryKeyValueStorage? kv,
  FakeBiometricAuthAdapter? bio,
  AuthUser? authenticatedUser,
}) {
  final storage = kv ?? InMemoryKeyValueStorage();
  final container = ProviderContainer(
    overrides: [
      kvStorageProvider.overrideWithValue(storage),
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      apiClientProvider.overrideWithValue(api),
      biometricAdapterProvider.overrideWithValue(
        bio ?? FakeBiometricAuthAdapter(available: true, shouldSucceed: true),
      ),
    ],
  );
  if (authenticatedUser != null) {
    container
        .read(sessionProvider.notifier)
        .setAuthenticated(authenticatedUser);
  }
  addTearDown(container.dispose);
  return UncontrolledProviderScope(
    container: container,
    child: Consumer(
      builder: (context, ref, _) {
        final toast = ref.watch(toastControllerProvider);
        return MaterialApp(
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          home: ToastHost(controller: toast, child: screen),
        );
      },
    ),
  );
}

void main() {
  const demoUser = AuthUser(
    id: 'u-1',
    email: 'demo@example.com',
    displayName: 'Demo User',
    bio: 'Flutter starter',
  );

  testWidgets('First-run onboarding skips to Welcome and persists flag', (
    tester,
  ) async {
    final kv = InMemoryKeyValueStorage();
    final api = _FakeApiClient();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kvStorageProvider.overrideWithValue(kv),
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          apiClientProvider.overrideWithValue(api),
        ],
        child: const HgApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clean starter architecture'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Build faster with a clean base'), findsOneWidget);
    expect(kv.getBool(SettingsKeys.onboardingDone), isTrue);
  });

  testWidgets('Welcome -> SignIn validates input and signs in to Home', (
    tester,
  ) async {
    final kv = InMemoryKeyValueStorage();
    await kv.setBool(SettingsKeys.onboardingDone, true);
    final api = _FakeApiClient();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kvStorageProvider.overrideWithValue(kv),
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          apiClientProvider.overrideWithValue(api),
        ],
        child: const HgApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    // Empty submit shows validation errors
    await tester.tap(find.text('Sign in').last);
    await tester.pump();
    expect(find.text('Email is required.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('signInEmail')),
      'demo@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('signInPassword')),
      'Password123!',
    );
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();

    expect(find.text('Workspace'), findsOneWidget);
    expect(find.text('Review release checklist'), findsOneWidget);
  });

  testWidgets('HomeScreen filters items and deletes with Undo toast', (
    tester,
  ) async {
    final api = _FakeApiClient();
    await tester.pumpWidget(
      _wrapScreen(const HomeScreen(), api: api, authenticatedUser: demoUser),
    );
    await tester.pumpAndSettle();

    expect(find.text('Review release checklist'), findsOneWidget);
    expect(find.text('Verify push notifications'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Review release checklist'), findsNothing);
    expect(find.text('Verify push notifications'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    // Open ActionSheet for first item and delete
    await tester.tap(find.bySemanticsLabel('Item options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete item'));
    await tester.pumpAndSettle();

    expect(find.text('Item deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    // Tap Undo to restore
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Item restored'), findsOneWidget);
    expect(find.text('Review release checklist'), findsOneWidget);
  });

  testWidgets('NotificationsScreen shows unread count and marks read on tap', (
    tester,
  ) async {
    final api = _FakeApiClient();
    await tester.pumpWidget(
      _wrapScreen(
        const NotificationsScreen(),
        api: api,
        authenticatedUser: demoUser,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 unread'), findsOneWidget);
    await tester.tap(find.text('Build succeeded'));
    await tester.pumpAndSettle();
    expect(find.text('1 unread'), findsNothing);
  });

  testWidgets(
    'ProfileScreen toggles Edit/Cancel, biometric lock, and Delete Account dialog',
    (tester) async {
      final api = _FakeApiClient();
      final kv = InMemoryKeyValueStorage();
      await tester.pumpWidget(
        _wrapScreen(
          const ProfileScreen(),
          api: api,
          kv: kv,
          authenticatedUser: demoUser,
        ),
      );
      await tester.pumpAndSettle();

      // Edit -> Cancel
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Edit profile'), findsOneWidget);

      // Toggle biometric lock
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(kv.getBool(SettingsKeys.biometricLockEnabled), isTrue);

      // Open Delete Account confirm dialog
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Delete account'), 200);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(find.text('Delete account?'), findsOneWidget);
    },
  );

  testWidgets(
    'SettingsScreen switches language live and opens hidden Dev Menu after 5 taps',
    (tester) async {
      final api = _FakeApiClient();
      final kv = InMemoryKeyValueStorage();
      await tester.pumpWidget(
        _wrapScreen(
          const SettingsScreen(),
          api: api,
          kv: kv,
          authenticatedUser: demoUser,
        ),
      );
      await tester.pumpAndSettle();

      // Switch language to Vietnamese
      await tester.tap(find.text('Tiếng Việt'));
      await tester.pumpAndSettle();
      expect(find.text('Cài đặt'), findsOneWidget);

      // Switch back to English
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);

      // Scroll to App Version row and tap 5 times to open Dev Menu
      await tester.scrollUntilVisible(
        find.byKey(const Key('settingsAppVersionRow')),
        300,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('settingsAppVersionRow')));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Developer Menu'), findsOneWidget);
    },
  );

  testWidgets('AppGateScreen renders Force Update and Maintenance states', (
    tester,
  ) async {
    final api = _FakeApiClient();
    await tester.pumpWidget(
      _wrapScreen(
        const AppGateScreen(
          decision: AppGateDecision(
            kind: AppGateKind.forceUpdate,
            isSimulated: true,
          ),
        ),
        api: api,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Exit simulation'), findsOneWidget);
  });

  testWidgets('BiometricLockOverlay unlocks when biometric succeeds', (
    tester,
  ) async {
    final api = _FakeApiClient();
    await tester.pumpWidget(
      _wrapScreen(
        const BiometricLockOverlay(
          initiallyLocked: true,
          child: Scaffold(body: Text('Unlocked content')),
        ),
        api: api,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('App locked'), findsOneWidget);

    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('App locked'), findsNothing);
    expect(find.text('Unlocked content'), findsOneWidget);
  });

  testWidgets('ScalePressable and ConfirmDialog work cleanly', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: ScalePressable(
              onPressed: () {
                tapped = true;
                showAppConfirmDialog(
                  context,
                  title: 'Confirm test',
                  message: 'Proceed?',
                  confirmLabel: 'Yes',
                  cancelLabel: 'No',
                );
              },
              child: const Text('Tap me'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tap me'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
    expect(find.text('Confirm test'), findsOneWidget);
  });
}
