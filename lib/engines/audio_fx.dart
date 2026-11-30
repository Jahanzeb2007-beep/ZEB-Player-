import 'package:shared_preferences/shared_preferences.dart';

/// Audio Studio settings. Applied through libmpv audio filters (libavfilter,
/// LGPL - no new library, no new licence), so they work on the FFmpeg and mpv
/// engines. When any effect is on, the Auto engine chooses one of those two
/// automatically (the user never sees engine names).
///
/// "Loud AND clean": the volume gain is done INSIDE the filter chain and is
/// followed by a peak limiter, so even 400 % does not crack or distort - the
/// limiter catches the peaks. Because everything happens in the player before the
/// sound leaves the app, it is identical on the phone speaker, wired earphones
/// and Bluetooth / hands-free.
class AudioFx {
  const AudioFx({
    this.profile = 'off',
    this.boost = 100,
    this.bands = const [0, 0, 0, 0, 0],
    this.limiter = true,
    this.bass = 0,
    this.virtualizer = 0,
    this.autoLevel = false,
    this.denoise = false,
  });

  final String profile; // off, movie, voice, dialogue, bass, night, music, noisy
  final int boost; // 100..400 (%)
  final List<double> bands; // 60, 230, 910, 3600, 14000 Hz, in dB (-12..12)

  /// Peak limiter after the gain: stops cracking / distortion when loud. On by default.
  final bool limiter;

  /// Extra bass boost, 0..100 (separate from the "bass" profile).
  final int bass;

  /// Surround / wide-sound "virtualizer", 0..100 (best with earphones / Bluetooth).
  final int virtualizer;

  /// Smart level: lifts quiet parts (soft film, soft song) and tames loud parts.
  final bool autoLevel;

  /// Reduces steady hiss / hum that is recorded inside the audio itself.
  final bool denoise;

  static const maxBoost = 400;
  static const profiles = ['off', 'movie', 'voice', 'dialogue', 'bass', 'night', 'music', 'noisy'];
  static const _hz = [60, 230, 910, 3600, 14000];

  bool get active =>
      profile != 'off' || boost > 100 || bands.any((b) => b != 0) || bass > 0 || virtualizer > 0 || autoLevel || denoise;

  /// libmpv "af" value, or '' for no filter.
  /// Order: clean-up -> tone -> level -> widening -> GAIN -> limiter (limiter always last).
  String get filter {
    final f = <String>[];
    if (virtualizer > 0) f.add('aformat=channel_layouts=stereo'); // 5.1 -> stereo first
    if (denoise) f.add('afftdn=nr=12:nf=-45:tn=1');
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
      case 'noisy':
        // Noisy room: drop rumble the speaker cannot play anyway, lift the speech band,
        // squeeze the loud/quiet gap so words stay above the room noise.
        f.addAll([
          'highpass=f=90',
          'equalizer=f=2500:t=o:w=1.5:g=5',
          'equalizer=f=4000:t=o:w=1:g=3',
          'acompressor=threshold=0.05:ratio=8:attack=5:release=150:makeup=4',
        ]);
    }
    if (bass > 0) f.add('bass=g=${(bass * 0.15).toStringAsFixed(1)}:f=90');
    if (autoLevel) f.add('dynaudnorm=f=200:g=15:p=0.9:m=10');
    if (virtualizer > 0) {
      final v = virtualizer / 100;
      f.add('stereowiden=delay=20:feedback=${(0.1 + 0.5 * v).toStringAsFixed(2)}:'
          'crossfeed=${(0.1 + 0.3 * v).toStringAsFixed(2)}:drymix=${(0.9 - 0.2 * v).toStringAsFixed(2)}');
    }
    if (boost > 100) f.add('volume=${(boost / 100).toStringAsFixed(2)}:precision=float');
    if (limiter && f.isNotEmpty) f.add('alimiter=limit=0.95:attack=5:release=60:level=0');
    return f.isEmpty ? '' : 'lavfi=[${f.join(',')}]';
  }

  AudioFx copyWith({
    String? profile,
    int? boost,
    List<double>? bands,
    bool? limiter,
    int? bass,
    int? virtualizer,
    bool? autoLevel,
    bool? denoise,
  }) =>
      AudioFx(
        profile: profile ?? this.profile,
        boost: boost ?? this.boost,
        bands: bands ?? this.bands,
        limiter: limiter ?? this.limiter,
        bass: bass ?? this.bass,
        virtualizer: virtualizer ?? this.virtualizer,
        autoLevel: autoLevel ?? this.autoLevel,
        denoise: denoise ?? this.denoise,
      );

  static Future<AudioFx> load() async {
    final p = await SharedPreferences.getInstance();
    final b = (p.getString('fx_bands') ?? '0,0,0,0,0').split(',').map((e) => double.tryParse(e) ?? 0).toList();
    final profile = p.getString('fx_profile') ?? 'off';
    return AudioFx(
      profile: profiles.contains(profile) ? profile : 'off',
      boost: (p.getInt('fx_boost') ?? 100).clamp(100, maxBoost),
      bands: b.length == 5 ? b : const [0, 0, 0, 0, 0],
      limiter: p.getBool('fx_limiter') ?? true,
      bass: (p.getInt('fx_bass') ?? 0).clamp(0, 100),
      virtualizer: (p.getInt('fx_virt') ?? 0).clamp(0, 100),
      autoLevel: p.getBool('fx_level') ?? false,
      denoise: p.getBool('fx_denoise') ?? false,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('fx_profile', profile);
    await p.setInt('fx_boost', boost);
    await p.setString('fx_bands', bands.join(','));
    await p.setBool('fx_limiter', limiter);
    await p.setInt('fx_bass', bass);
    await p.setInt('fx_virt', virtualizer);
    await p.setBool('fx_level', autoLevel);
    await p.setBool('fx_denoise', denoise);
  }
}
