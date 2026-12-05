import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';
import 'audio_fx.dart';

/// "Auto Loud": the user never picks a boost. The player adds clean extra gain by itself, ALWAYS behind
/// a peak limiter, so the sound is louder than the phone's own maximum but does not crack, puff or distort.
///
/// The gain is bigger when the phone volume is low and smaller when it is high ("volume compensation"):
/// a film played at volume 10 sounds far closer to a film played at 100 than before, and at full volume
/// there is still a clean extra push. A limiter cannot create loudness out of nothing, so a very quiet
/// recording stays quieter than a loud one, but speech and effects come up a lot.
///
/// - Gain: [lowVolumeDb] (at or below [lowVolumeAt] of the phone volume) falling in a straight line to
///   [fullVolumeDb] at full volume.
/// - Engines with libmpv filters get it as a percentage in the filter chain ([boostFor]); the native
///   engines (ZEB Media3+FFmpeg, system player) get it in dB inside the audio session ([gainDbFor]).
/// - The value moves in steps so the audio filter is not rebuilt for tiny changes.
///
/// Pure functions, unit-tested.
class AutoLoud {
  AutoLoud._();

  static const prefKey = 'auto_loud';

  /// Extra gain at low phone volume / at full phone volume, in dB.
  static const double lowVolumeDb = 12.0;
  static const double fullVolumeDb = 8.0;
  static const double lowVolumeAt = 0.10;

  /// Largest boost in percent (matches [AudioFx.maxBoost]) and its step.
  static const int maxBoost = 400;
  static const int step = 10;

  /// Extra gain in dB (0..[lowVolumeDb]) for a phone volume from 0.0 to 1.0, in whole-dB steps.
  static double gainDbFor(double systemVolume) {
    final v = systemVolume.isNaN ? 0.0 : systemVolume.clamp(0.0, 1.0);
    final t = v <= lowVolumeAt ? 0.0 : (v - lowVolumeAt) / (1 - lowVolumeAt);
    final db = lowVolumeDb + (fullVolumeDb - lowVolumeDb) * t;
    return db.roundToDouble();
  }

  /// Boost in percent (100..[maxBoost]) for a phone volume from 0.0 to 1.0.
  static int boostFor(double systemVolume) {
    final db = gainDbFor(systemVolume);
    final raw = math.pow(10.0, db / 20.0) * 100;
    final stepped = (raw / step).round() * step;
    return stepped.clamp(100, maxBoost);
  }

  /// The user's Audio Studio settings plus the automatic boost (never lower than the user's own).
  static AudioFx apply(AudioFx base, int autoBoost) {
    if (autoBoost <= 100 && base.boost <= 100) return base;
    return base.copyWith(
      boost: autoBoost > base.boost ? autoBoost : base.boost,
      limiter: true,
    );
  }

  static Future<bool> isOn() async =>
      (await SharedPreferences.getInstance()).getBool(prefKey) ?? true;

  static Future<void> setOn(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(prefKey, on);
}

/// Texts for the one Auto Loud switch in Settings (English, Urdu, Hindi; other languages show English).
class AutoLoudText {
  static const _t = <String, Map<String, String>>{
    'title': {'en': 'Auto Loud', 'ur': 'آٹو لاؤڈ', 'hi': 'ऑटो लाउड'},
    'sub': {
      'en':
          'Makes every film and song louder than the phone speaker alone, clean and without cracking. Works at any phone volume. No settings needed.',
      'ur':
          'ہر فلم اور گانے کی آواز فون کے اسپیکر سے زیادہ تیز اور صاف کرتا ہے، بغیر پھٹے۔ ہر والیوم پر کام کرتا ہے۔ کوئی سیٹنگ نہیں چاہیے۔',
      'hi':
          'हर फ़िल्म और गाने की आवाज़ फ़ोन के स्पीकर से ज़्यादा तेज़ और साफ़ करता है, बिना फटे। हर वॉल्यूम पर काम करता है। कोई सेटिंग नहीं चाहिए।',
    },
  };
  static String of(String key, String lang) {
    final Map<String, String>? texts = _t[key];
    if (texts == null) return '';
    return texts[lang] ?? texts['en'] ?? '';
  }
}
