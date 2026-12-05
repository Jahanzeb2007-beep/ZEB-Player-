import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/core/l10n/app_strings.dart';
import 'package:zeb_player/core/l10n/fallback_delegates.dart';
import 'package:zeb_player/core/settings/settings_controller.dart';
import 'package:zeb_player/core/theme/zeb_motion.dart';
import 'package:zeb_player/features/home/home_screen.dart';
import 'package:zeb_player/features/splash/splash_screen.dart';

const List<String> _channels = <String>[
  'zeb/biometric',
  'zeb/cast',
  'zeb/cast_remux',
  'zeb/cast_remux/events',
  'zeb/light',
  'zeb/media',
  'zeb/music',
  'zeb/music/events',
  'zeb/native_engine',
  'zeb/orientation',
  'zeb/remote',
  'zeb/smart',
  'zeb/smart_events',
  'zeb/system',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'language_onboarded': true,
      'zeb_adv_video_allowed_v1': true,
      // No update check after 4 s: its waiting timer would still be pending when the test ends.
      'auto_update_check': false,
    });
    for (final String c in _channels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(c), (MethodCall call) async {
            if (c == 'zeb/system' && call.method == 'sdk') return 33;
            return null;
          });
    }
  });

  testWidgets('an already set-up app opens straight on the home screen', (
    WidgetTester t,
  ) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);

    final SettingsController settings = SettingsController();
    await settings.load();
    expect(settings.languageOnboarded, isTrue);

    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppStrings.delegate,
          ...kFlutterFallbackDelegates,
        ],
        supportedLocales: AppStrings.supportedLocales,
        home: SplashScreen(settings: settings),
      ),
    );
    for (int i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }

    expect(find.byType(ZebEntrance), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);

    // Close the screen and let anything it started finish, so no timer is left running.
    await t.pumpWidget(const SizedBox.shrink());
    // The home screen starts quiet one-shot waits (the music loudness check waits 20 s). Moving the
    // test clock past them lets them finish (they see the screen is gone and stop) before the test ends.
    await t.pump(const Duration(seconds: 25));
  });
}
