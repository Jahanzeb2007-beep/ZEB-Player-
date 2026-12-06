import 'package:shared_preferences/shared_preferences.dart';
import 'player_engine.dart' show EngineKind;

/// Hardware / Software decoding switch (Settings > Player > Decoding).
///
/// One simple choice for the user instead of an engine list:
///  - auto:     ZEB decides per video (default, exactly the old behaviour).
///  - hardware: use the phone's video chip (MediaCodec). Cool, low battery.
///  - hardwarePlus (HW+): hardware first, and the picture stays on the video chip all the way
///              to the screen (zero-copy) where the phone allows it. If a phone cannot do that,
///              mpv falls back to normal hardware, then to software, by itself.
///  - software: decode on the CPU. Slower and warmer, but fixes green / black /
///              broken pictures on phones whose chip decoder misbehaves.
///
/// This is a PREFERENCE, not a lock: it only changes the ORDER in which engines
/// are tried and how libVLC / FFmpeg are started. If the preferred way fails,
/// the player still moves on to the next engine, so nothing stops playing.
/// No engine is removed.
enum DecodeMode { auto, hardware, hardwarePlus, software }

extension DecodeModeX on DecodeMode {
  /// HW and HW+ both prefer the phone's video chip.
  bool get prefersHardware =>
      this == DecodeMode.hardware || this == DecodeMode.hardwarePlus;
}

class DecodePref {
  static const prefKey = 'decode_mode';

  /// Last loaded value. Engines read this synchronously when they open.
  static DecodeMode current = DecodeMode.auto;

  static DecodeMode parse(String? name) {
    for (final m in DecodeMode.values) {
      if (m.name == name) return m;
    }
    return DecodeMode.auto;
  }

  static Future<DecodeMode> load() async {
    final p = await SharedPreferences.getInstance();
    return current = parse(p.getString(prefKey));
  }

  static Future<void> save(DecodeMode m) async {
    current = m;
    final p = await SharedPreferences.getInstance();
    if (m == DecodeMode.auto) {
      await p.remove(prefKey);
    } else {
      await p.setString(prefKey, m.name);
    }
  }

  /// Re-orders [order] for the chosen mode (pure function, unit-tested).
  /// Same engines in, same engines out; only the order changes.
  /// Live streams (RTSP, RTMP ...) keep their own order: they need libVLC first.
  static List<EngineKind> apply(
    List<EngineKind> order,
    DecodeMode mode, {
    bool softAudio = false,
    bool liveStream = false,
    bool fxActive = false,
  }) {
    if (mode == DecodeMode.auto || liveStream) return order;
    if (fxActive) {
      // Audio Studio needs libmpv (FFmpeg / mpv engines): only choose between those two.
      final pair = mode.prefersHardware
          ? const [EngineKind.ffmpeg, EngineKind.mpv]
          : const [EngineKind.mpv, EngineKind.ffmpeg];
      return [
        ...pair.where(order.contains),
        ...order.where((k) => !pair.contains(k)),
      ];
    }
    final List<EngineKind> rank;
    if (mode.prefersHardware) {
      // AC3 / DTS audio: zebff / FFmpeg engines keep the sound AND use the video chip.
      rank = softAudio
          ? const [
              EngineKind.zebff,
              EngineKind.ffmpeg,
              EngineKind.libvlc,
              EngineKind.media3,
              EngineKind.system,
              EngineKind.mpv,
            ]
          : const [
              EngineKind.media3,
              EngineKind.zebff,
              EngineKind.ffmpeg,
              EngineKind.libvlc,
              EngineKind.system,
              EngineKind.mpv,
            ];
    } else {
      rank = const [
        EngineKind.mpv,
        EngineKind.ffmpeg,
        EngineKind.libvlc,
        EngineKind.system,
        EngineKind.zebff,
        EngineKind.media3,
      ];
    }
    final out = List<EngineKind>.of(order);
    int r(EngineKind k) {
      final i = rank.indexOf(k);
      return i < 0 ? rank.length : i;
    }

    // Stable: engines with the same rank keep the order they had.
    final indexed = [for (var i = 0; i < out.length; i++) (i, out[i])];
    indexed.sort((a, b) {
      final c = r(a.$2).compareTo(r(b.$2));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return [for (final e in indexed) e.$2];
  }
}

/// Texts for the decoding switch: English, Urdu, Hindi (other languages show English).
class DecodeText {
  static const langs = ['en', 'ur', 'hi'];
  static String _l(String c) => langs.contains(c) ? c : 'en';

  static const _title = {
    'en': 'Video decoding',
    'ur': 'ویڈیو ڈی کوڈنگ',
    'hi': 'वीडियो डिकोडिंग',
  };
  static const _auto = {'en': 'Auto', 'ur': 'آٹو', 'hi': 'ऑटो'};
  static const _hw = {
    'en': 'HW',
    'ur': 'HW (ہارڈویئر)',
    'hi': 'HW (हार्डवेयर)',
  };
  static const _hwPlus = {
    'en': 'HW+',
    'ur': 'HW+ (زیرو کاپی)',
    'hi': 'HW+ (ज़ीरो-कॉपी)',
  };
  static const _sw = {
    'en': 'SW',
    'ur': 'SW (سافٹ ویئر)',
    'hi': 'SW (सॉफ्टवेयर)',
  };
  static const _subAuto = {
    'en': 'Auto: ZEB picks the best way for every video.',
    'ur': 'آٹو: ZEB ہر ویڈیو کے لیے خود بہترین طریقہ چنتا ہے۔',
    'hi': 'ऑटो: ZEB हर वीडियो के लिए खुद सबसे अच्छा तरीका चुनता है।',
  };
  static const _subHw = {
    'en': 'Hardware: uses the phone\'s video chip. Cooler, saves battery.',
    'ur': 'ہارڈویئر: فون کی ویڈیو چپ استعمال ہوتی ہے۔ کم گرم، بیٹری کی بچت۔',
    'hi':
        'हार्डवेयर: फ़ोन की वीडियो चिप इस्तेमाल होती है। कम गर्म, बैटरी की बचत।',
  };
  static const _subHwPlus = {
    'en':
        'HW+: hardware decoding with the picture kept on the video chip to the screen (zero-copy). Smoothest and coolest on phones that support it; if not, ZEB drops back to normal hardware by itself.',
    'ur':
        'HW+: ہارڈویئر ڈی کوڈنگ، اور تصویر ویڈیو چپ ہی میں رہ کر اسکرین تک جاتی ہے (زیرو کاپی)۔ جن فونز میں یہ چلتا ہے وہاں سب سے ہموار اور ٹھنڈا؛ نہ چلے تو ZEB خود عام ہارڈویئر پر آ جاتا ہے۔',
    'hi':
        'HW+: हार्डवेयर डिकोडिंग, और तस्वीर वीडियो चिप में ही रहकर स्क्रीन तक जाती है (ज़ीरो-कॉपी)। जिन फ़ोन में चलता है वहाँ सबसे स्मूद और ठंडा; न चले तो ZEB खुद सामान्य हार्डवेयर पर आ जाता है।',
  };
  static const _subSw = {
    'en':
        'Software: uses the CPU. Slower and warmer, but fixes green / black / broken pictures.',
    'ur':
        'سافٹ ویئر: CPU استعمال ہوتا ہے۔ سست اور زیادہ گرم، مگر ہری / کالی / خراب تصویر ٹھیک ہو جاتی ہے۔',
    'hi':
        'सॉफ्टवेयर: CPU इस्तेमाल होता है। धीमा और ज़्यादा गर्म, पर हरी / काली / खराब तस्वीर ठीक हो जाती है।',
  };
  static const _note = {
    'en':
        'Applies from the next video you open. If it cannot play, ZEB tries another way by itself.',
    'ur':
        'اگلی ویڈیو کھولنے سے لاگو ہوگا۔ نہ چلے تو ZEB خود دوسرا طریقہ آزماتا ہے۔',
    'hi':
        'अगला वीडियो खोलने से लागू होगा। न चले तो ZEB खुद दूसरा तरीका आज़माता है।',
  };

  static String title(String c) => _title[_l(c)]!;
  static String label(DecodeMode m, String c) => switch (m) {
    DecodeMode.auto => _auto[_l(c)]!,
    DecodeMode.hardware => _hw[_l(c)]!,
    DecodeMode.hardwarePlus => _hwPlus[_l(c)]!,
    DecodeMode.software => _sw[_l(c)]!,
  };
  static String sub(DecodeMode m, String c) => switch (m) {
    DecodeMode.auto => _subAuto[_l(c)]!,
    DecodeMode.hardware => _subHw[_l(c)]!,
    DecodeMode.hardwarePlus => _subHwPlus[_l(c)]!,
    DecodeMode.software => _subSw[_l(c)]!,
  };
  static String note(String c) => _note[_l(c)]!;
}
