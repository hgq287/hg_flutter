import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/ui/app_button.dart';
import 'package:hg_flutter/shared/ui/app_header_bar.dart';
import 'package:hg_flutter/shared/ui/app_text_field.dart';
import 'package:hg_flutter/shared/ui/error_banner.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';
import 'package:hg_flutter/shared/ui/offline_banner.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';
import 'package:hg_flutter/shared/ui/segmented_control.dart';

Widget _wrapA11y(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    theme: buildLightTheme(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: SafeArea(child: child)),
    ),
  );
}

void main() {
  testWidgets(
    'shared controls expose proper Semantics roles, states, and live regions',
    (tester) async {
      final handle = tester.ensureSemantics();
      final ctrl = TextEditingController();
      final toastCtrl = ToastController();
      addTearDown(() {
        ctrl.dispose();
        toastCtrl.dispose();
      });

      await tester.pumpWidget(
        _wrapA11y(
          ToastHost(
            controller: toastCtrl,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  AppHeaderBar(title: 'Settings', onBack: () {}),
                  const OfflineBanner(message: 'Offline mode', pendingCount: 2),
                  ErrorBanner(
                    message: 'Request failed',
                    retryLabel: 'Retry',
                    onRetry: () {},
                  ),
                  AppTextField(
                    controller: ctrl,
                    label: 'Email',
                    placeholder: 'you@example.com',
                    errorText: 'Invalid email',
                    semanticIdentifier: 'test.email',
                  ),
                  SegmentedControl<String>(
                    selected: 'open',
                    onChanged: (_) {},
                    options: const <SegmentOption<String>>[
                      SegmentOption<String>(
                        value: 'all',
                        label: 'All',
                        semanticIdentifier: 'seg.all',
                      ),
                      SegmentOption<String>(
                        value: 'open',
                        label: 'Open',
                        semanticIdentifier: 'seg.open',
                      ),
                    ],
                  ),
                  AppButton(
                    label: 'Save changes',
                    icon: AppIconName.check,
                    semanticIdentifier: 'btn.save',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      toastCtrl.show('Item saved', tone: ToastTone.success);
      await tester.pump();

      // Header role on AppHeaderBar title
      final headerSemantics = tester.getSemantics(find.text('Settings'));
      expect(headerSemantics.flagsCollection.isHeader, isTrue);

      // Button role and minimum 44x44 tap target on AppButton
      final btnSize = tester.getSize(find.byType(AppButton));
      expect(btnSize.height, greaterThanOrEqualTo(48));

      // Selected state on SegmentedControl
      final openSeg = tester.getSemantics(find.text('Open'));
      expect(openSeg.flagsCollection.isButton, isTrue);
      expect(openSeg.flagsCollection.isSelected, Tristate.isTrue);

      // Live regions on OfflineBanner, ErrorBanner, and Toast
      final offlineNode = tester.getSemantics(find.byType(OfflineBanner));
      expect(offlineNode.flagsCollection.isLiveRegion, isTrue);

      final errorNode = tester.getSemantics(find.byType(ErrorBanner));
      expect(errorNode.flagsCollection.isLiveRegion, isTrue);

      final toastFinder = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.identifier == 'toast.banner',
      );
      expect(toastFinder, findsOneWidget);
      expect(
        tester.getSemantics(toastFinder).flagsCollection.isLiveRegion,
        isTrue,
      );
      handle.dispose();
    },
  );

  testWidgets(
    'shared UI scales cleanly at 1.8x accessibility text scale with zero overflow',
    (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        _wrapA11y(
          SingleChildScrollView(
            child: Column(
              children: [
                AppHeaderBar(title: 'Accessibility Check', onBack: () {}),
                OfflineBanner(
                  message: 'Offline mode',
                  pendingCount: 3,
                  onSyncTap: () {},
                ),
                ErrorBanner(
                  message: 'Could not reach server',
                  retryLabel: 'Retry',
                  onRetry: () {},
                ),
                AppTextField(
                  controller: ctrl,
                  label: 'Workspace title',
                  placeholder: 'Enter title',
                  obscureText: true,
                ),
                SegmentedControl<String>(
                  selected: 'all',
                  onChanged: (_) {},
                  options: const <SegmentOption<String>>[
                    SegmentOption<String>(value: 'all', label: 'All'),
                    SegmentOption<String>(value: 'open', label: 'Open'),
                    SegmentOption<String>(value: 'done', label: 'Done'),
                  ],
                ),
                AppButton(
                  label: 'Continue to workspace',
                  icon: AppIconName.plus,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          textScale: 1.8,
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
