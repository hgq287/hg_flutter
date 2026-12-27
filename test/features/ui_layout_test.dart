import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/app.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';
import 'package:hg_flutter/core/storage/storage.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/ui/app_text_field.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/motion/scale_pressable.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  AppearanceMode appearance = AppearanceMode.light,
}) async {
  final kv = InMemoryKeyValueStorage();
  await kv.setBool(SettingsKeys.onboardingDone, true);
  await kv.setString(SettingsKeys.appearance, appearance.name);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        kvStorageProvider.overrideWithValue(kv),
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      ],
      child: const HgApp(),
    ),
  );
  await tester.pumpAndSettle();
}

SystemUiOverlayStyle _topOverlayStyle(WidgetTester tester) {
  final regions = tester
      .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      )
      .toList();
  expect(regions, isNotEmpty);
  // The deepest region is painted last, so it decides the status bar style.
  return regions.last.value;
}

void main() {
  testWidgets('password visibility icon stays pinned to the right edge', (
    tester,
  ) async {
    final ctrl = TextEditingController(text: 'Password123!');
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: AppTextField(
              fieldKey: const Key('password'),
              controller: ctrl,
              leadingIcon: AppIconName.lock,
              obscureText: true,
            ),
          ),
        ),
      ),
    );

    final field = tester.getRect(find.byKey(const Key('password')));
    final eye = tester.getRect(
      find.byWidgetPredicate((w) => w is AppIcon && w.name == AppIconName.eye),
    );
    final lock = tester.getRect(
      find.byWidgetPredicate((w) => w is AppIcon && w.name == AppIconName.lock),
    );

    expect(eye.center.dx, greaterThan(field.center.dx));
    expect(field.right - eye.right, lessThanOrEqualTo(20));
    expect(lock.left - field.left, lessThanOrEqualTo(20));
    expect((eye.center.dy - field.center.dy).abs(), lessThanOrEqualTo(1));

    // The toggle keeps a 44pt touch target.
    final toggle = tester.getSize(
      find
          .ancestor(
            of: find.byWidgetPredicate(
              (w) => w is AppIcon && w.name == AppIconName.eye,
            ),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    expect(toggle.width, greaterThanOrEqualTo(44));
    expect(toggle.height, greaterThanOrEqualTo(44));

    await tester.tap(
      find.byWidgetPredicate((w) => w is AppIcon && w.name == AppIconName.eye),
    );
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.name == AppIconName.eyeOff,
      ),
      findsOneWidget,
    );
  });

  testWidgets('ScalePressable centers its child inside the 44pt tap target', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: Center(
            child: ScalePressable(
              key: const Key('pressable'),
              onPressed: () {},
              child: const Text('Create account'),
            ),
          ),
        ),
      ),
    );

    final outer = tester.getRect(find.byKey(const Key('pressable')));
    final text = tester.getRect(find.text('Create account'));
    expect(outer.width, greaterThanOrEqualTo(44));
    expect(outer.height, greaterThanOrEqualTo(44));
    expect((outer.center.dy - text.center.dy).abs(), lessThanOrEqualTo(0.5));
    expect((outer.center.dx - text.center.dx).abs(), lessThanOrEqualTo(0.5));
  });

  testWidgets('Sign in footer link lines up with the prompt text', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    final prompt = tester.getRect(find.text('New here?'));
    final link = tester.getRect(find.text('Create account'));
    expect((prompt.center.dy - link.center.dy).abs(), lessThanOrEqualTo(0.5));

    final linkTarget = tester.getRect(
      find.ancestor(
        of: find.text('Create account'),
        matching: find.byType(ScalePressable),
      ),
    );
    expect(linkTarget.height, greaterThanOrEqualTo(44));
    expect(linkTarget.width, greaterThanOrEqualTo(44));
  });

  testWidgets('status bar icons stay readable on light and dark screens', (
    tester,
  ) async {
    await _pumpApp(tester);

    // Welcome is always dark, so it asks for light icons.
    expect(find.text('Sign in'), findsOneWidget);
    expect(_topOverlayStyle(tester), SystemUiOverlayStyle.light);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // Sign in is light, so the status bar must switch back to dark icons.
    expect(_topOverlayStyle(tester).statusBarIconBrightness, Brightness.dark);
    expect(_topOverlayStyle(tester).statusBarBrightness, Brightness.light);
  });

  testWidgets('status bar icons are light when the dark theme is active', (
    tester,
  ) async {
    await _pumpApp(tester, appearance: AppearanceMode.dark);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    expect(_topOverlayStyle(tester).statusBarIconBrightness, Brightness.light);
    expect(_topOverlayStyle(tester).statusBarBrightness, Brightness.dark);
  });
}
