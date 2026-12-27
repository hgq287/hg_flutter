import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/app/app_gate_screen.dart';
import 'package:hg_flutter/app/biometric_lock_overlay.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/app/router.dart';
import 'package:hg_flutter/core/notifications/push_adapter.dart';
import 'package:hg_flutter/core/remote_config/remote_config_service.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/ui/error_boundary.dart';
import 'package:hg_flutter/shared/ui/overlays/toast.dart';

class HgApp extends ConsumerStatefulWidget {
  const HgApp({super.key, this.autoBootstrap = true});

  final bool autoBootstrap;

  @override
  ConsumerState<HgApp> createState() => _HgAppState();
}

class _HgAppState extends ConsumerState<HgApp> {
  StreamSubscription<PushMessage>? _pushSub;

  @override
  void initState() {
    super.initState();
    _pushSub = ref.read(pushAdapterProvider).onMessageTap.listen((msg) {
      final raw = msg.deepLink;
      if (raw == null) {
        return;
      }
      final route = normalizeDeepLink(raw);
      if (route != null && mounted) {
        ref.read(routerProvider).go(route);
      }
    });

    if (widget.autoBootstrap) {
      Future<void>.microtask(() async {
        await ref.read(sessionProvider.notifier).restore();
        await ref.read(appGateProvider.notifier).checkRemoteConfig();
      });
    }
  }

  @override
  void dispose() {
    unawaited(_pushSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appearanceProvider);
    final appLocale = ref.watch(localeProvider);
    final s = ref.watch(stringsProvider);
    final router = ref.watch(routerProvider);
    final gate = ref.watch(appGateProvider);
    final toastController = ref.watch(toastControllerProvider);
    final errorBoundaryController = ref.watch(errorBoundaryControllerProvider);

    final themeMode = switch (appearance) {
      AppearanceMode.light => ThemeMode.light,
      AppearanceMode.dark => ThemeMode.dark,
      AppearanceMode.system => ThemeMode.system,
    };

    return MaterialApp.router(
      title: 'HG Starter',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: themeMode,
      locale: Locale(appLocale.name),
      supportedLocales: const <Locale>[Locale('en'), Locale('vi')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        final content = gate.kind != AppGateKind.none
            ? AppGateScreen(decision: gate)
            : (child ?? const SizedBox.shrink());

        // Screens here do not use an AppBar, so nothing resets the status
        // bar after an always-dark screen asks for light icons. Set it from
        // the theme so light screens always get dark icons and dark screens
        // always get light icons. Splash and Welcome override this.
        final overlayStyle = Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: AppErrorBoundary(
            controller: errorBoundaryController,
            title: s.t('common.somethingWentWrong'),
            subtitle: s.t('common.unexpectedError'),
            retryLabel: s.t('common.retry'),
            child: BiometricLockOverlay(
              child: ToastHost(controller: toastController, child: content),
            ),
          ),
        );
      },
    );
  }
}
