import 'dart:async';
import 'core/legal/third_party_notices.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';
import 'data/app_databases.dart';
import 'core/stability/crash_breaker.dart';
import 'core/stability/stability_runtime.dart';
import 'core/security/zeb_firewall.dart';
import 'core/security/zeb_shield.dart';
import 'core/adaptive/zeb_adaptive.dart';
import 'core/stability/ignored_error.dart';

/// Everything runs in ONE guarded zone: the Flutter binding is created and runApp is called in the
/// same zone (no "Zone mismatch" warning), and an uncaught async error is logged, never fatal.
void main() {
  runZonedGuarded<Future<void>>(_boot, (Object error, StackTrace stack) {
    debugPrint('ZEB uncaught async error: $error');
    debugPrintStack(stackTrace: stack);
  });
}

Future<void> _boot() async {
  WidgetsFlutterBinding.ensureInitialized();
  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    debugPrint('ZEB Flutter error: ${details.exceptionAsString()}');
    if (previousFlutterError != null) {
      previousFlutterError(details);
    } else {
      FlutterError.presentError(details);
    }
  };
  // A broken widget shows a small calm message instead of the red/grey error screen.
  ErrorWidget.builder = (FlutterErrorDetails details) {
    // The real reason is shown in small text under the calm message, so a screenshot is enough to find the bug.
    String reason = details.exceptionAsString().replaceAll('\n', ' ');
    if (reason.length > 320) reason = '${reason.substring(0, 320)}...';
    return Material(
      color: const Color(0xFF101820),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Something went wrong on this screen. Go back and try again.',
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 16),
              ),
              const SizedBox(height: 14),
              Text(
                reason,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: Color(0xFF9FB0C0), fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  };
  StabilityRuntime.install();
  // ZEB Firewall guard: only swaps one settings object (no work, no network). The checks start later.
  ZebFirewall.installGuard();
  // If a native engine killed the app last time, that engine is skipped for that file now.
  unawaited(CrashBreaker.recover());
  registerNativeNotices();
  // libmpv (MediaKit) is loaded lazily when the first video opens, not at start-up.
  // Offline-first: only local settings are read at startup. No network calls.
  final settings = SettingsController();
  await settings.load();
  runApp(ZebApp(settings: settings));
  // Open the library and user databases in the background inside the guarded zone.
  // After the first screen is on screen, so start-up never waits for the databases.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(
      const Duration(milliseconds: 600),
      () => AppDatabases.instance.warmUp(),
    );
    // ZEB Shield: the app checks its own folders once every 24 hours, offline (starts 20 s after launch).
    Future<void>.delayed(const Duration(seconds: 20), ZebShield.start);
    // ZEB Firewall: light watch + 24 h deep scan + net check (starts 25 s after launch, offline-safe).
    Future<void>.delayed(const Duration(seconds: 25), ZebFirewall.start);
    // ZEB Adaptive: fits the app to this phone (starts 1.2 s after the first screen, never blocks, never throws).
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      try {
        unawaited(ZebAdaptive.start());
      } on Object catch (caught) {
        ignoredError('main.registerNativeNotices', caught);
      }
    });
    // libmpv loads quietly in the background, so a video that needs it opens at once too.
    Future<void>.delayed(const Duration(milliseconds: 2500), () {
      try {
        MediaKit.ensureInitialized();
      } on Object catch (caught) {
        ignoredError('main.registerNativeNotices', caught);
      }
    });
  });
}
