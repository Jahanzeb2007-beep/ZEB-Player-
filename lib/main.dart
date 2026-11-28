import 'core/legal/third_party_notices.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerNativeNotices();
  MediaKit.ensureInitialized();
  // Offline-first: only local settings are read at startup. No network calls.
  final settings = SettingsController();
  await settings.load();
  await _cacheDeviceRam();
  runApp(ZebApp(settings: settings));
}

/// Reads total device RAM once (if the native side supports it) so
/// [ZebEngine] can bias engine choice toward lighter decoders on low-RAM
/// phones without asking the platform channel on every video.
Future<void> _cacheDeviceRam() async {
  try {
    final mb = await const MethodChannel('zeb/system').invokeMethod<int>('totalRamMb');
    if (mb != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('device_ram_mb', mb);
    }
  } catch (_) {
    // Older native build without this method, or channel not ready yet:
    // ZebEngine simply falls back to AutoEngine's normal engine order.
  }
}
