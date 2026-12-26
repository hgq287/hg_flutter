import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hg_flutter/app/app.dart';
import 'package:hg_flutter/app/container.dart';
import 'package:hg_flutter/core/storage/storage.dart';
import 'package:hg_flutter/core/telemetry/telemetry.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final kvStorage = SharedPreferencesKvStorage(prefs);
  final secureStorage = FlutterSecureStorageAdapter();
  final telemetry = DefaultTelemetryService();

  FlutterError.onError = (details) {
    telemetry.recordError(
      details.exception,
      details.stack,
      context: 'flutter_error',
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    telemetry.recordError(error, stack, context: 'platform_dispatcher');
    return true;
  };

  runApp(
    ProviderScope(
      overrides: [
        kvStorageProvider.overrideWithValue(kvStorage),
        secureStorageProvider.overrideWithValue(secureStorage),
        telemetryProvider.overrideWithValue(telemetry),
      ],
      child: const HgApp(),
    ),
  );
}
