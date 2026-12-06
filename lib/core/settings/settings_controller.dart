import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings stored only on this device.
class SettingsController extends ChangeNotifier {
  static const _kTheme = 'theme_mode';
  static const _kLocale = 'locale_code';
  static const _kOnboarded = 'language_onboarded';
  static const _kAutoUpdate = 'auto_update_check';
  static const _kPkBadge = 'show_pk_badge';
  static const _kAccent = 'accent_color';

  SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.system;
  Locale? _locale;
  bool _onboarded = false;
  bool _autoUpdateCheck = true;
  bool _showPakistanBadge = true;

  int? _accent;

  /// A colour the person picked for the app (null = the ZEB violet).
  Color? get accent => _accent == null ? null : Color(_accent!);

  Future<void> setAccent(Color? c) async {
    _accent = c?.toARGB32();
    notifyListeners();
    if (c == null) {
      await _prefs?.remove(_kAccent);
    } else {
      await _prefs?.setInt(_kAccent, c.toARGB32());
    }
  }

  ThemeMode get themeMode => _themeMode;

  /// Look for a new version a few seconds after the app opens (on by default).
  bool get autoUpdateCheck => _autoUpdateCheck;

  /// Show the small Pakistan flag badge at the top of the app (on by default).
  bool get showPakistanBadge => _showPakistanBadge;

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
    _autoUpdateCheck = prefs.getBool(_kAutoUpdate) ?? true;
    _showPakistanBadge = prefs.getBool(_kPkBadge) ?? true;
    _accent = prefs.getInt(_kAccent);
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

  Future<void> setAutoUpdateCheck(bool value) async {
    _autoUpdateCheck = value;
    notifyListeners();
    await _prefs?.setBool(_kAutoUpdate, value);
  }

  Future<void> setShowPakistanBadge(bool value) async {
    _showPakistanBadge = value;
    notifyListeners();
    await _prefs?.setBool(_kPkBadge, value);
  }
}
