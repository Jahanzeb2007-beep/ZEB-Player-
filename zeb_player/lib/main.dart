import 'package:flutter/material.dart';

import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  // Offline-first: only local settings are read at startup. No network calls.
  final settings = SettingsController();
  await settings.load();
  runApp(ZebApp(settings: settings));
}
