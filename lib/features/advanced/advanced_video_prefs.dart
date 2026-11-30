import 'package:shared_preferences/shared_preferences.dart';

/// Global switches for the "Advanced" video picture tools.
///
/// The tools run inside the app's own video pipeline, so they need no Android
/// permission. [isAllowed] only records that the user opened the feature
/// (the Allow screen). Nothing is loaded or applied while it is false.
class AdvancedVideoPrefs {
  AdvancedVideoPrefs._();

  static const String _allowedKey = 'zeb_adv_video_allowed_v1';
  static const String _colorOnKey = 'zeb_adv_video_color_on_v1';

  static Future<bool> isAllowed() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_allowedKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setAllowed(bool value) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_allowedKey, value);
    } catch (_) {}
  }

  /// Gamma & Color Temperature keeps its numbers per video; this is its
  /// single global ON/OFF.
  static Future<bool> isColorOn() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_colorOnKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setColorOn(bool value) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_colorOnKey, value);
    } catch (_) {}
  }
}
