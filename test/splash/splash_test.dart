import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/core/settings/settings_controller.dart';
import 'package:zeb_player/core/theme/zeb_motion.dart';

void main() {
  group('first-run flag (what the splash checks once)', () {
    test('a fresh install is not onboarded yet', () async {
      SharedPreferences.setMockInitialValues({});
      final s = SettingsController();
      await s.load();
      expect(s.languageOnboarded, isFalse);
    });

    test('finishing onboarding is remembered after a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final first = SettingsController();
      await first.load();
      await first.completeLanguageOnboarding();
      expect(first.languageOnboarded, isTrue);

      final second = SettingsController();
      await second.load();
      expect(second.languageOnboarded, isTrue);
    });

    test('theme and language are kept too', () async {
      SharedPreferences.setMockInitialValues({});
      final a = SettingsController();
      await a.load();
      await a.setThemeMode(ThemeMode.dark);
      await a.setLocale(const Locale('ur'));
      final b = SettingsController();
      await b.load();
      expect(b.themeMode, ThemeMode.dark);
      expect(b.locale?.languageCode, 'ur');
      await b.setLocale(null);
      final c = SettingsController();
      await c.load();
      expect(c.locale, isNull);
    });
  });

  group('app-open entrance animation', () {
    testWidgets('fades in once and ends fully visible', (tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: ZebEntrance(child: Text('hello'))));
      Opacity opacity() => tester.widget<Opacity>(
            find
                .descendant(
                    of: find.byType(ZebEntrance),
                    matching: find.byType(Opacity))
                .first,
          );
      expect(opacity().opacity, lessThan(0.5));
      await tester.pump(const Duration(milliseconds: 700));
      expect(opacity().opacity, 1.0);
      expect(find.text('hello'), findsOneWidget);
    });
  });
}
