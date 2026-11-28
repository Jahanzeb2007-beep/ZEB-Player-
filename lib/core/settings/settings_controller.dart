import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings stored only on this device.
class SettingsController extends ChangeNotifier {
  static const _kTheme = 'theme_mode';
  static const _kLocale = 'locale_code';
  static const _kOnboarded = 'language_onboarded';

  SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.system;
  Locale? _locale;
  bool _onboarded = false;

  ThemeMode get themeMode => _themeMode;

  /// null means "follow the system language".
  Locale? get locale => _locale;

  /// True once the user has been through the first-launch language picker
  /// (or chose "skip"). Checked once by [SplashScreen]; never shown again.
  bool get languageOnboarded => _onboarded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    final theme = prefs.getString(_kTheme);
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == theme,
      orElse: () => ThemeMode.system,
    );
    final code = prefs.getString(_kLocale);
    _locale = (code == null || code.isEmpty) ? null : Locale(code);
    _onboarded = prefs.getBool(_kOnboarded) ?? false;
  }

  Future<void> completeLanguageOnboarding() async {
    _onboarded = true;
    await _prefs?.setBool(_kOnboarded, true);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs?.setString(_kTheme, mode.name);
  }

  Future<void> setLocale(Locale? locale) async {
    _locale = locale;
    notifyListeners();
    if (locale == null) {
      await _prefs?.remove(_kLocale);
    } else {
      await _prefs?.setString(_kLocale, locale.languageCode);
    }
  }
}
