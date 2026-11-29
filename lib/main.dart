import 'dart:async';
import 'core/legal/third_party_notices.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';
import 'data/app_databases.dart';
import 'core/stability/stability_runtime.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    debugPrint('ZEB Flutter error: ${details.exceptionAsString()}');
    if (previousFlutterError != null) previousFlutterError(details);
    else FlutterError.presentError(details);
  };
  StabilityRuntime.install();
  registerNativeNotices();
  MediaKit.ensureInitialized();
  // Offline-first: only local settings are read at startup. No network calls.
  final settings = SettingsController();
  await settings.load();
  runZonedGuarded(() {
    runApp(ZebApp(settings: settings));
    // Open the library and user databases in the background inside the guarded zone.
    AppDatabases.instance.warmUp();
  }, (error, stack) {
    debugPrint('ZEB uncaught async error: $error');
    debugPrintStack(stackTrace: stack);
  });
}
