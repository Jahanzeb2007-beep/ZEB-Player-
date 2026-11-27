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
}
