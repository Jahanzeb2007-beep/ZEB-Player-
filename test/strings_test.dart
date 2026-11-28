import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/l10n/app_strings.dart';

void main() {
  test('English strings are returned for English', () {
    expect(AppStrings(const Locale('en')).settings, 'Settings');
  });

  test('Urdu and Hindi differ from English', () {
    final en = AppStrings(const Locale('en')).library;
    expect(AppStrings(const Locale('ur')).library, isNot(en));
    expect(AppStrings(const Locale('hi')).library, isNot(en));
  });

  test('Unknown languages fall back to English', () {
    expect(AppStrings(const Locale('fr')).settings, 'Settings');
  });

  test('Every supported locale has a non-empty, non-fallback tagline', () {
    final en = AppStrings(const Locale('en')).tagline;
    for (final l in AppStrings.supportedLocales) {
      final t = AppStrings(l).tagline;
      expect(t, isNotEmpty, reason: '${l.languageCode} tagline is empty');
      if (l.languageCode != 'en') {
        expect(t, isNot(en), reason: '${l.languageCode} tagline falls back to English');
      }
    }
  });

  test('RTL language codes are a subset of supported locales', () {
    final codes = AppStrings.supportedLocales.map((l) => l.languageCode).toSet();
    for (final c in AppStrings.rtlLanguageCodes) {
      expect(codes.contains(c), isTrue, reason: '$c marked RTL but not in supportedLocales');
    }
  });
}
