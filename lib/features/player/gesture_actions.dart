import 'package:shared_preferences/shared_preferences.dart';

/// Gesture Studio: the user chooses what every swipe / double-tap does.
///
/// Before this file each gesture was only ON / OFF with a fixed job. Now every
/// gesture "slot" has its own action. Stored in SharedPreferences (device only)
/// under the keys `ga_<slot>`. Old ON/OFF keys (g_seek, g_bright, g_vol, g_dtap)
/// are still read once as defaults so nobody loses their old choices:
/// an old OFF becomes "Off" for that slot.

/// What a gesture can do.
enum GestureAction {
  none,
  seek,
  brightness,
  volume,
  speed,
  playPause,
  back10,
  fwd10,
  back30,
  fwd30,
  mute,
}

/// Where the gesture happens.
enum GestureSlot {
  swipeH,
  swipeVLeft,
  swipeVRight,
  tapLeft,
  tapCenter,
  tapRight,
}

/// Actions that follow a finger while it moves (swipes).
const List<GestureAction> swipeActions = [
  GestureAction.none,
  GestureAction.seek,
  GestureAction.brightness,
  GestureAction.volume,
  GestureAction.speed,
];

/// Actions that happen once (double-taps).
const List<GestureAction> tapActions = [
  GestureAction.none,
  GestureAction.playPause,
  GestureAction.back10,
  GestureAction.fwd10,
  GestureAction.back30,
  GestureAction.fwd30,
  GestureAction.mute,
];

extension GestureSlotInfo on GestureSlot {
  String get prefKey => 'ga_$name';

  bool get isSwipe => index <= GestureSlot.swipeVRight.index;

  List<GestureAction> get allowed => isSwipe ? swipeActions : tapActions;

  /// Factory default (same behaviour the player always had).
  GestureAction get factoryDefault {
    switch (this) {
      case GestureSlot.swipeH:
        return GestureAction.seek;
      case GestureSlot.swipeVLeft:
        return GestureAction.brightness;
      case GestureSlot.swipeVRight:
        return GestureAction.volume;
      case GestureSlot.tapLeft:
        return GestureAction.back10;
      case GestureSlot.tapCenter:
        return GestureAction.playPause;
      case GestureSlot.tapRight:
        return GestureAction.fwd10;
    }
  }

  /// Old ON/OFF key that used to control this slot.
  String get legacyKey {
    switch (this) {
      case GestureSlot.swipeH:
        return 'g_seek';
      case GestureSlot.swipeVLeft:
        return 'g_bright';
      case GestureSlot.swipeVRight:
        return 'g_vol';
      case GestureSlot.tapLeft:
      case GestureSlot.tapCenter:
      case GestureSlot.tapRight:
        return 'g_dtap';
    }
  }
}

/// The user's choice for every slot.
class GestureMap {
  const GestureMap(this._m);

  final Map<GestureSlot, GestureAction> _m;

  /// Factory defaults.
  factory GestureMap.defaults() =>
      GestureMap({for (final s in GestureSlot.values) s: s.factoryDefault});

  GestureAction of(GestureSlot s) => _m[s] ?? s.factoryDefault;

  GestureMap with_(GestureSlot s, GestureAction a) => GestureMap({..._m, s: a});

  /// Parses a stored name; unknown or not-allowed values fall back to [fallback].
  static GestureAction parse(
    GestureSlot s,
    String? name,
    GestureAction fallback,
  ) {
    if (name == null) return fallback;
    for (final a in s.allowed) {
      if (a.name == name) return a;
    }
    return fallback;
  }

  /// Loads from preferences. An old OFF switch becomes GestureAction.none.
  static GestureMap load(SharedPreferences p) {
    final out = <GestureSlot, GestureAction>{};
    for (final s in GestureSlot.values) {
      final legacyOn = p.getBool(s.legacyKey) ?? true;
      final base = legacyOn ? s.factoryDefault : GestureAction.none;
      out[s] = parse(s, p.getString(s.prefKey), base);
    }
    return GestureMap(out);
  }

  Future<void> saveSlot(SharedPreferences p, GestureSlot s) =>
      p.setString(s.prefKey, of(s).name);

  /// Back to the factory behaviour.
  static Future<void> resetAll(SharedPreferences p) async {
    for (final s in GestureSlot.values) {
      await p.remove(s.prefKey);
      await p.remove(s.legacyKey);
    }
  }
}

/// Speed steps used when the "Speed" action follows a swipe.
const List<double> gestureSpeedSteps = [
  0.25,
  0.5,
  0.75,
  1.0,
  1.25,
  1.5,
  2.0,
  3.0,
  4.0,
];

/// Index of the speed step nearest to [speed].
int nearestSpeedIndex(double speed) {
  var best = 0;
  var bestD = double.infinity;
  for (var i = 0; i < gestureSpeedSteps.length; i++) {
    final d = (gestureSpeedSteps[i] - speed).abs();
    if (d < bestD) {
      bestD = d;
      best = i;
    }
  }
  return best;
}

/// Texts for Gesture Studio: English, Urdu, Hindi (other languages show English).
class GestureText {
  static const langs = ['en', 'ur', 'hi'];

  static String _l(String code) => langs.contains(code) ? code : 'en';

  static const _title = {
    'en': 'Gesture Studio',
    'ur': 'جیسچر اسٹوڈیو',
    'hi': 'जेस्चर स्टूडियो',
  };
  static const _hint = {
    'en': 'Choose what each swipe and double-tap does.',
    'ur': 'ہر swipe اور double-tap سے کیا ہو، خود چنیں۔',
    'hi': 'हर swipe और double-tap से क्या हो, खुद चुनें।',
  };
  static const _reset = {
    'en': 'Reset gestures',
    'ur': 'جیسچر ری سیٹ کریں',
    'hi': 'जेस्चर रीसेट करें',
  };
  static const _resetDone = {
    'en': 'Gestures reset to default.',
    'ur': 'جیسچر پہلے والی حالت میں آ گئے۔',
    'hi': 'जेस्चर पहले जैसे हो गए।',
  };

  static const _slot = {
    'swipeH': {
      'en': 'Swipe left / right',
      'ur': 'بائیں / دائیں swipe',
      'hi': 'बाएँ / दाएँ swipe',
    },
    'swipeVLeft': {
      'en': 'Swipe up / down (left side)',
      'ur': 'اوپر / نیچے swipe (بائیں طرف)',
      'hi': 'ऊपर / नीचे swipe (बायाँ हिस्सा)',
    },
    'swipeVRight': {
      'en': 'Swipe up / down (right side)',
      'ur': 'اوپر / نیچے swipe (دائیں طرف)',
      'hi': 'ऊपर / नीचे swipe (दायाँ हिस्सा)',
    },
    'tapLeft': {
      'en': 'Double-tap left',
      'ur': 'بائیں طرف double-tap',
      'hi': 'बाएँ double-tap',
    },
    'tapCenter': {
      'en': 'Double-tap centre',
      'ur': 'درمیان میں double-tap',
      'hi': 'बीच में double-tap',
    },
    'tapRight': {
      'en': 'Double-tap right',
      'ur': 'دائیں طرف double-tap',
      'hi': 'दाएँ double-tap',
    },
  };

  static const _action = {
    'none': {'en': 'Off', 'ur': 'بند', 'hi': 'बंद'},
    'seek': {
      'en': 'Seek (forward / back)',
      'ur': 'آگے / پیچھے کریں',
      'hi': 'आगे / पीछे करें',
    },
    'brightness': {'en': 'Brightness', 'ur': 'روشنی', 'hi': 'ब्राइटनेस'},
    'volume': {'en': 'Volume', 'ur': 'آواز', 'hi': 'आवाज़'},
    'speed': {'en': 'Playback speed', 'ur': 'رفتار', 'hi': 'स्पीड'},
    'playPause': {
      'en': 'Play / Pause',
      'ur': 'چلائیں / روکیں',
      'hi': 'चलाएँ / रोकें',
    },
    'back10': {
      'en': 'Back 10 s',
      'ur': '10 سیکنڈ پیچھے',
      'hi': '10 सेकंड पीछे',
    },
    'fwd10': {'en': 'Forward 10 s', 'ur': '10 سیکنڈ آگے', 'hi': '10 सेकंड आगे'},
    'back30': {
      'en': 'Back 30 s',
      'ur': '30 سیکنڈ پیچھے',
      'hi': '30 सेकंड पीछे',
    },
    'fwd30': {'en': 'Forward 30 s', 'ur': '30 سیکنڈ آگے', 'hi': '30 सेकंड आगे'},
    'mute': {
      'en': 'Mute / Unmute',
      'ur': 'خاموش / آواز',
      'hi': 'म्यूट / अनम्यूट',
    },
  };

  static String title(String code) => _title[_l(code)]!;
  static String hint(String code) => _hint[_l(code)]!;
  static String reset(String code) => _reset[_l(code)]!;
  static String resetDone(String code) => _resetDone[_l(code)]!;
  static String slot(GestureSlot s, String code) => _slot[s.name]![_l(code)]!;
  static String action(GestureAction a, String code) =>
      _action[a.name]![_l(code)]!;
}
