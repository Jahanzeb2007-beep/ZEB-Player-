import 'package:shared_preferences/shared_preferences.dart';

/// Audio Studio settings. Applied through libmpv audio filters, so they work
/// on the FFmpeg and mpv engines. When any effect is on, the Auto engine
/// chooses one of those two automatically (the user never sees engine names).
class AudioFx {
  const AudioFx({this.profile = 'off', this.boost = 100, this.bands = const [0, 0, 0, 0, 0]});

  final String profile; // off, movie, voice, dialogue, bass, night, music
  final int boost; // 100..200 (%)
  final List<double> bands; // 60, 230, 910, 3600, 14000 Hz, in dB (-12..12)

  static const profiles = ['off', 'movie', 'voice', 'dialogue', 'bass', 'night', 'music'];
  static const _hz = [60, 230, 910, 3600, 14000];

  bool get active => profile != 'off' || boost > 100 || bands.any((b) => b != 0);

  /// libmpv "af" value, or '' for no filter.
  String get filter {
    final f = <String>[];
    for (var i = 0; i < 5; i++) {
      if (bands[i] != 0) f.add('equalizer=f=${_hz[i]}:t=o:w=1:g=${bands[i].toStringAsFixed(1)}');
    }
    switch (profile) {
      case 'movie':
        f.addAll(['bass=g=3', 'treble=g=2']);
      case 'voice':
        f.addAll(['highpass=f=100', 'equalizer=f=3000:t=o:w=1:g=4']);
      case 'dialogue':
        f.addAll(['highpass=f=90', 'equalizer=f=2500:t=o:w=1.5:g=5', 'acompressor=threshold=0.1:ratio=3:attack=20:release=250']);
      case 'bass':
        f.add('bass=g=8:f=100');
      case 'night':
        f.add('acompressor=threshold=0.05:ratio=6:attack=10:release=200:makeup=2');
      case 'music':
        f.addAll(['bass=g=2', 'treble=g=1']);
    }
    return f.isEmpty ? '' : 'lavfi=[${f.join(',')}]';
  }

  AudioFx copyWith({String? profile, int? boost, List<double>? bands}) =>
      AudioFx(profile: profile ?? this.profile, boost: boost ?? this.boost, bands: bands ?? this.bands);

  static Future<AudioFx> load() async {
    final p = await SharedPreferences.getInstance();
    final b = (p.getString('fx_bands') ?? '0,0,0,0,0').split(',').map((e) => double.tryParse(e) ?? 0).toList();
    return AudioFx(
      profile: p.getString('fx_profile') ?? 'off',
      boost: p.getInt('fx_boost') ?? 100,
      bands: b.length == 5 ? b : const [0, 0, 0, 0, 0],
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('fx_profile', profile);
    await p.setInt('fx_boost', boost);
    await p.setString('fx_bands', bands.join(','));
  }
}
