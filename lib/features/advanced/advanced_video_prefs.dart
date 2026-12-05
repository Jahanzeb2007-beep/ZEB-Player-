import 'package:shared_preferences/shared_preferences.dart';

import '../smart/edge_color_sampler.dart';
import '../../core/stability/ignored_error.dart';

/// Global switches for the "Advanced" video picture tools.
///
/// The tools run inside the app's own video pipeline, so they need no Android
/// permission. [isAllowed] only records that the user opened the feature
/// (the Allow screen). Nothing is loaded or applied while it is false.
class AdvancedVideoPrefs {
  AdvancedVideoPrefs._();

  static const String _allowedKey = 'zeb_adv_video_allowed_v1';
  static const String _colorOnKey = 'zeb_adv_video_color_on_v1';

  /// The picture tools need a phone that can run them smoothly: Android 10 or newer.
  /// On older phones they cannot be turned on (and not off): the switches stay locked and
  /// the player menu does not show them. An unknown Android version counts as not supported.
  static Future<bool> isDeviceSupported() => EdgeColorSampler.isSupported();

  static const String unsupportedText =
      'Not available on this phone: the picture tools need Android 10 or newer.';

  static Future<bool> isAllowed() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_allowedKey) ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<void> setAllowed(bool value) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_allowedKey, value);
    } on Object catch (caught) {
      ignoredError('advanced_video_prefs.setAllowed', caught);
    }
  }

  /// Gamma & Color Temperature keeps its numbers per video; this is its
  /// single global ON/OFF.
  static Future<bool> isColorOn() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_colorOnKey) ?? false;
    } on Object catch (_) {
      return false;
    }
  }

  static Future<void> setColorOn(bool value) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_colorOnKey, value);
    } on Object catch (caught) {
      ignoredError('advanced_video_prefs.setColorOn', caught);
    }
  }
}
