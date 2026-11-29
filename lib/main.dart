import 'core/legal/third_party_notices.dart';
import 'package:flutter/material.dart';

import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';
import 'data/app_databases.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerNativeNotices();
  MediaKit.ensureInitialized();
  // Offline-first: only local settings are read at startup. No network calls.
  final settings = SettingsController();
  await settings.load();
  runApp(ZebApp(settings: settings));
  // Open the library and user databases in the background; the UI never waits for them.
  AppDatabases.instance.warmUp();
}
