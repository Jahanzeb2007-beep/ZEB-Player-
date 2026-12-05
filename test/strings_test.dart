import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/l10n/app_strings.dart';
import 'package:zeb_player/core/l10n/languages.dart';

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
    // 'xh' (isiXhosa) has no translation yet, so it shows English text.
    expect(AppStrings(const Locale('xh')).settings, 'Settings');
  });

  test('Every translated locale has a real, non-fallback tagline', () {
    final en = AppStrings(const Locale('en')).tagline;
    for (final code in AppStrings.translatedCodes) {
      final t = AppStrings(Locale(code)).tagline;
      expect(t, isNotEmpty, reason: '$code tagline is empty');
      if (code != 'en')
        expect(t, isNot(en), reason: '$code tagline falls back to English');
    }
  });

  test('There are exactly 96 unique languages', () {
    expect(kLanguages.length, 96);
    expect(kLanguages.map((l) => l.code).toSet().length, 96);
  });

  test(
    'Urdu, Arabic, Persian, Pashto, Sindhi and Hebrew are right-to-left; Hindi and English are not',
    () {
      for (final c in ['ur', 'ar', 'fa', 'ps', 'sd', 'he', 'ckb', 'ug', 'dv']) {
        expect(isRtlCode(c), isTrue, reason: c);
      }
      for (final c in ['en', 'hi', 'fr', 'zh']) {
        expect(isRtlCode(c), isFalse, reason: c);
      }
    },
  );

  test('At least 40 languages have translated interface text', () {
    expect(AppStrings.translatedCodes.length, greaterThanOrEqualTo(40));
  });

  test('RTL language codes are a subset of supported locales', () {
    final codes = AppStrings.supportedLocales
        .map((l) => l.languageCode)
        .toSet();
    for (final c in AppStrings.rtlLanguageCodes) {
      expect(
        codes.contains(c),
        isTrue,
        reason: '$c marked RTL but not in supportedLocales',
      );
    }
  });
}
