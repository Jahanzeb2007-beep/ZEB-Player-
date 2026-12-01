import 'package:shared_preferences/shared_preferences.dart';
import 'audio_fx.dart';

/// "Auto Loud": the user never picks a boost. When the phone volume is turned (nearly) full,
/// the player adds a little extra gain by itself, always behind the peak limiter, so the sound
/// gets louder than the phone's own maximum but does not crack or distort.
///
/// - Below [startAt] of the phone volume nothing is added (boost stays 100 %).
/// - From [startAt] to full volume the extra gain rises smoothly to [maxBoost].
/// - The value moves in steps of [step] so the audio filter is not rebuilt for tiny changes.
/// - The limiter is always on while the boost is above 100 %.
///
/// It never changes the engine: the boost is applied only on an engine that already has audio
/// filters (see PlayerEngine.supportsAudioFx). Pure functions, unit-tested.
class AutoLoud {
  AutoLoud._();

  static const prefKey = 'auto_loud';
  static const double startAt = 0.80;
  static const int maxBoost = 200;
  static const int step = 10;

  /// Boost in percent (100..[maxBoost]) for a phone volume from 0.0 to 1.0.
  static int boostFor(double systemVolume) {
    final v = systemVolume.isNaN ? 0.0 : systemVolume.clamp(0.0, 1.0);
    if (v <= startAt) return 100;
    final t = (v - startAt) / (1 - startAt);
    final raw = 100 + t * (maxBoost - 100);
    final stepped = (raw / step).round() * step;
    return stepped.clamp(100, maxBoost);
  }

  /// The user's Audio Studio settings plus the automatic boost (never lower than the user's own).
  static AudioFx apply(AudioFx base, int autoBoost) {
    if (autoBoost <= 100 && base.boost <= 100) return base;
    return base.copyWith(boost: autoBoost > base.boost ? autoBoost : base.boost, limiter: true);
  }

  static Future<bool> isOn() async => (await SharedPreferences.getInstance()).getBool(prefKey) ?? true;

  static Future<void> setOn(bool on) async => (await SharedPreferences.getInstance()).setBool(prefKey, on);
}

/// Texts for the one Auto Loud switch in Settings (English, Urdu, Hindi; other languages show English).
class AutoLoudText {
  static const _t = <String, Map<String, String>>{
    'title': {'en': 'Auto Loud', 'ur': 'آٹو لاؤڈ', 'hi': 'ऑटो लाउड'},
    'sub': {
      'en': 'When the phone volume is full, adds a little clean extra loudness by itself. No settings needed.',
      'ur': 'فون کی آواز فل ہونے پر خود تھوڑی صاف اضافی آواز دیتا ہے۔ کوئی سیٹنگ نہیں چاہیے۔',
      'hi': 'फ़ोन की आवाज़ फुल होने पर खुद थोड़ी साफ़ अतिरिक्त आवाज़ देता है। कोई सेटिंग नहीं चाहिए।',
    },
  };
  static String of(String key, String lang) => _t[key]![_t[key]!.containsKey(lang) ? lang : 'en']!;
}
