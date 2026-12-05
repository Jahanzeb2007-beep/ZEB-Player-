import 'package:flutter/material.dart';
import '../../engines/audio_fx.dart';

/// Texts for Audio Studio (English, Urdu, Hindi; other languages show English).
class AudioStudioText {
  static const langs = ['en', 'ur', 'hi'];
  static String _l(String c) => langs.contains(c) ? c : 'en';

  static const _t = <String, Map<String, String>>{
    'title': {
      'en': 'Audio Studio',
      'ur': 'آڈیو اسٹوڈیو',
      'hi': 'ऑडियो स्टूडियो',
    },
    'boost': {
      'en': 'Volume boost',
      'ur': 'آواز تیز (boost)',
      'hi': 'आवाज़ तेज़ (boost)',
    },
    'loud': {
      'en': 'Very loud. Keep the volume low at first and protect your ears.',
      'ur': 'بہت تیز آواز۔ پہلے آواز کم رکھیں اور اپنے کانوں کو بچائیں۔',
      'hi': 'बहुत तेज़ आवाज़। पहले आवाज़ कम रखें और अपने कानों को बचाएँ।',
    },
    'limiter': {
      'en': 'Clear-loud limiter',
      'ur': 'صاف آواز لمیٹر',
      'hi': 'साफ़ आवाज़ लिमिटर',
    },
    'limiterSub': {
      'en': 'Stops cracking and distortion when the sound is loud.',
      'ur': 'تیز آواز پر پھٹنے اور خراب ہونے سے بچاتا ہے۔',
      'hi': 'तेज़ आवाज़ पर फटने और खराब होने से बचाता है।',
    },
    'level': {'en': 'Smart level', 'ur': 'سمارٹ لیول', 'hi': 'स्मार्ट लेवल'},
    'levelSub': {
      'en': 'Makes soft films and songs clear, keeps loud parts under control.',
      'ur':
          'ہلکی آواز والی فلم / گانا صاف سنائی دیتا ہے، تیز حصے قابو میں رہتے ہیں۔',
      'hi':
          'हल्की आवाज़ वाली फ़िल्म / गाना साफ़ सुनाई देता है, तेज़ हिस्से काबू में रहते हैं।',
    },
    'denoise': {
      'en': 'Reduce hiss',
      'ur': 'سرسراہٹ (hiss) کم کریں',
      'hi': 'सरसराहट (hiss) कम करें',
    },
    'denoiseSub': {
      'en': 'Cuts steady hiss / hum that is recorded in the audio itself.',
      'ur': 'آڈیو میں ریکارڈ شدہ مسلسل شور کو کم کرتا ہے۔',
      'hi': 'ऑडियो में रिकॉर्ड हुए लगातार शोर को कम करता है।',
    },
    'bass': {'en': 'Bass boost', 'ur': 'باس بوسٹ', 'hi': 'बास बूस्ट'},
    'virt': {
      'en': 'Virtualizer (wide sound)',
      'ur': 'ورچوئلائزر (چوڑی آواز)',
      'hi': 'वर्चुअलाइज़र (चौड़ी आवाज़)',
    },
    'eq': {
      'en': 'Equalizer (60, 230, 910, 3.6k, 14k Hz)',
      'ur': 'ایکویلائزر (60, 230, 910, 3.6k, 14k Hz)',
      'hi': 'इक्वलाइज़र (60, 230, 910, 3.6k, 14k Hz)',
    },
    'note': {
      'en':
          'Works the same on the speaker, earphones and Bluetooth / hands-free. The player chooses the best engine by itself.',
      'ur':
          'سپیکر، ایئرفون اور بلوٹوتھ / ہینڈز فری پر ایک جیسا کام کرتا ہے۔ پلیئر بہترین انجن خود چنتا ہے۔',
      'hi':
          'स्पीकर, ईयरफ़ोन और ब्लूटूथ / हैंड्स-फ़्री पर एक जैसा काम करता है। प्लेयर सबसे अच्छा इंजन खुद चुनता है।',
    },
  };

  static const _profile = <String, Map<String, String>>{
    'off': {'en': 'Off', 'ur': 'بند', 'hi': 'बंद'},
    'movie': {'en': 'Movie', 'ur': 'فلم', 'hi': 'फ़िल्म'},
    'voice': {'en': 'Voice', 'ur': 'آواز', 'hi': 'आवाज़'},
    'dialogue': {'en': 'Dialogue', 'ur': 'ڈائیلاگ', 'hi': 'डायलॉग'},
    'bass': {'en': 'Bass', 'ur': 'باس', 'hi': 'बास'},
    'night': {'en': 'Night', 'ur': 'رات', 'hi': 'रात'},
    'music': {'en': 'Music', 'ur': 'موسیقی', 'hi': 'संगीत'},
    'noisy': {'en': 'Noisy room', 'ur': 'شور والا کمرہ', 'hi': 'शोर वाला कमरा'},
  };

  static String of(String key, String lang) => _t[key]![_l(lang)]!;
  static String profile(String p, String lang) =>
      (_profile[p] ?? {'en': p})[_l(lang)] ?? p;
}

/// The Audio Studio controls, used in Settings > Player and in the player's audio sheet.
/// [onChange] fires while a control moves (update the screen); [onCommit] fires when a change
/// is finished (save and apply it).
List<Widget> audioStudioControls({
  required AudioFx fx,
  required String lang,
  required void Function(AudioFx) onChange,
  required VoidCallback onCommit,
}) {
  String t(String k) => AudioStudioText.of(k, lang);
  Widget slider(
    String label,
    double value,
    double min,
    double max,
    int? divisions,
    void Function(double) on,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label),
      Slider(
        min: min,
        max: max,
        divisions: divisions,
        value: value.clamp(min, max),
        onChanged: on,
        onChangeEnd: (_) => onCommit(),
      ),
    ],
  );
  Widget toggle(String title, String sub, bool v, void Function(bool) on) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(title),
        subtitle: Text(sub, style: const TextStyle(fontSize: 11)),
        value: v,
        onChanged: (b) {
          on(b);
          onCommit();
        },
      );
  return [
    Text(t('title')),
    Wrap(
      spacing: 8,
      children: [
        for (final p in AudioFx.profiles)
          ChoiceChip(
            label: Text(AudioStudioText.profile(p, lang)),
            selected: fx.profile == p,
            onSelected: (_) {
              onChange(fx.copyWith(profile: p));
              onCommit();
            },
          ),
      ],
    ),
    slider(
      '${t('boost')} ${fx.boost}%',
      fx.boost.toDouble(),
      100,
      AudioFx.maxBoost.toDouble(),
      30,
      (v) => onChange(fx.copyWith(boost: v.round())),
    ),
    if (fx.boost > 200)
      Text(
        t('loud'),
        style: const TextStyle(fontSize: 11, color: Colors.orangeAccent),
      ),
    toggle(
      t('limiter'),
      t('limiterSub'),
      fx.limiter,
      (b) => onChange(fx.copyWith(limiter: b)),
    ),
    toggle(
      t('level'),
      t('levelSub'),
      fx.autoLevel,
      (b) => onChange(fx.copyWith(autoLevel: b)),
    ),
    toggle(
      t('denoise'),
      t('denoiseSub'),
      fx.denoise,
      (b) => onChange(fx.copyWith(denoise: b)),
    ),
    slider(
      '${t('bass')} ${fx.bass}%',
      fx.bass.toDouble(),
      0,
      100,
      20,
      (v) => onChange(fx.copyWith(bass: v.round())),
    ),
    slider(
      '${t('virt')} ${fx.virtualizer}%',
      fx.virtualizer.toDouble(),
      0,
      100,
      20,
      (v) => onChange(fx.copyWith(virtualizer: v.round())),
    ),
    Text(t('eq'), style: const TextStyle(fontSize: 12)),
    for (var i = 0; i < 5; i++)
      Slider(
        min: -12,
        max: 12,
        divisions: 24,
        value: fx.bands[i],
        onChanged: (v) {
          final l = [...fx.bands];
          l[i] = v;
          onChange(fx.copyWith(bands: l));
        },
        onChangeEnd: (_) => onCommit(),
      ),
    Text(t('note'), style: const TextStyle(fontSize: 11)),
  ];
}
