import 'dart:math' as math;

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
/// Vocal tricks used by ZEB Music (karaoke / vocal focus).
enum VocalDspMode { off, isolateVocals, karaokeInstrumental }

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
    // ---- ZEB Music extras. All default to "off", so video playback is unchanged. ----
    this.bands10 = const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    this.use10Band = false,
    this.crossfeed = 0,
    this.warmth = 0,
    this.reverb = 0,
    this.pitchSemitones = 0.0,
    this.preservePitchOnSpeed = true,
    this.vocalMode = VocalDspMode.off,
    this.replayGainDb = 0.0,
    this.preampDb = 0.0,
    this.preventClipping = true,
    this.mono = false,
    this.balance = 0.0,
    this.swapChannels = false,
    this.trimSilence = false,
    this.bypassAll = false,
  });

  final String
      profile; // off, movie, voice, dialogue, bass, night, music, noisy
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

  /// 10 ISO bands (31..16000 Hz) in dB, used instead of [bands] when [use10Band] is on.
  final List<double> bands10;
  final bool use10Band;

  /// Headphone soundstage 0..100, soft analog warmth 0..100, room / slowed+reverb 0..100.
  final int crossfeed, warmth, reverb;

  /// Pitch shift in semitones (-12..12) and whether speed changes keep the pitch.
  final double pitchSemitones;
  final bool preservePitchOnSpeed;
  final VocalDspMode vocalMode;

  /// Loudness correction (ReplayGain) and pre-amp in dB.
  final double replayGainDb, preampDb;
  final bool preventClipping;

  /// Channel tools.
  final bool mono, swapChannels, trimSilence;
  final double balance; // -1 (left) .. 1 (right)

  /// A/B comparison: plays the song with every effect off.
  final bool bypassAll;

  static const maxBoost = 400;
  static const _hz10 = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000];
  static const profiles = [
    'off',
    'movie',
    'voice',
    'dialogue',
    'bass',
    'night',
    'music',
    'noisy'
  ];
  static const _hz = [60, 230, 910, 3600, 14000];

  bool get active =>
      !bypassAll &&
      (profile != 'off' ||
          boost > 100 ||
          (!use10Band && bands.any((b) => b != 0)) ||
          (use10Band && bands10.any((b) => b.abs() > 0.05)) ||
          bass > 0 ||
          virtualizer > 0 ||
          autoLevel ||
          denoise ||
          crossfeed > 0 ||
          warmth > 0 ||
          reverb > 0 ||
          pitchSemitones.abs() > 0.05 ||
          vocalMode != VocalDspMode.off ||
          replayGainDb.abs() > 0.05 ||
          preampDb.abs() > 0.05 ||
          mono ||
          balance.abs() > 0.02 ||
          swapChannels ||
          trimSilence);

  /// libmpv "af" value, or '' for no filter.
  /// Order: clean-up -> tone -> level -> widening -> GAIN -> limiter (limiter always last).
  String get filter {
    if (bypassAll) return '';
    final f = <String>[];
    if (virtualizer > 0)
      f.add('aformat=channel_layouts=stereo'); // 5.1 -> stereo first
    if (denoise) f.add('afftdn=nr=12:nf=-45:tn=1');
    if (use10Band) {
      for (var i = 0; i < 10 && i < bands10.length; i++) {
        if (bands10[i].abs() > 0.05)
          f.add(
              'equalizer=f=${_hz10[i]}:t=q:w=1.4:g=${bands10[i].toStringAsFixed(2)}');
      }
    } else {
      for (var i = 0; i < 5; i++) {
        if (bands[i] != 0)
          f.add(
              'equalizer=f=${_hz[i]}:t=o:w=1:g=${bands[i].toStringAsFixed(1)}');
      }
    }
    switch (profile) {
      case 'movie':
        f.addAll(['bass=g=3', 'treble=g=2']);
      case 'voice':
        f.addAll(['highpass=f=100', 'equalizer=f=3000:t=o:w=1:g=4']);
      case 'dialogue':
        f.addAll([
          'highpass=f=90',
          'equalizer=f=2500:t=o:w=1.5:g=5',
          'acompressor=threshold=0.1:ratio=3:attack=20:release=250'
        ]);
      case 'bass':
        f.add('bass=g=8:f=100');
      case 'night':
        f.add(
            'acompressor=threshold=0.05:ratio=6:attack=10:release=200:makeup=2');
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
      f.add(
          'stereowiden=delay=20:feedback=${(0.1 + 0.5 * v).toStringAsFixed(2)}:'
          'crossfeed=${(0.1 + 0.3 * v).toStringAsFixed(2)}:drymix=${(0.9 - 0.2 * v).toStringAsFixed(2)}');
    }
    // ---- ZEB Music extras (nothing is added unless the field is set) ----
    if (crossfeed > 0) {
      final s = (crossfeed / 100.0).clamp(0.1, 1.0);
      f.add('crossfeed=strength=${s.toStringAsFixed(2)}:slope=0.5');
    }
    if (warmth > 0)
      f.add(
          'asoftclip=type=tanh:param=${(1.0 + (warmth / 100.0) * 2.5).toStringAsFixed(2)}');
    if (reverb > 0) {
      final d = (0.25 + (reverb / 100.0) * 0.55).clamp(0.1, 0.85);
      f.add(
          'aecho=0.8:0.88:42|68:${d.toStringAsFixed(2)}|${(d * 0.7).toStringAsFixed(2)}');
    }
    if (pitchSemitones.abs() > 0.05) {
      final ratio = math.pow(2.0, pitchSemitones / 12.0).toDouble();
      f.add('asetrate=44100*${ratio.toStringAsFixed(4)},aresample=44100,'
          'atempo=${(1.0 / ratio).clamp(0.5, 2.0).toStringAsFixed(4)}');
    }
    if (vocalMode == VocalDspMode.karaokeInstrumental) {
      f.add('stereotools=mlev=0.05:slev=1.2');
    } else if (vocalMode == VocalDspMode.isolateVocals) {
      f.add('bandpass=f=1100:w=2400');
    }
    if (trimSilence)
      f.add(
          'silenceremove=start_periods=1:start_threshold=-45dB:detection=peak');
    if (swapChannels) {
      f.add('pan=stereo|c0=c1|c1=c0');
    } else if (mono) {
      f.add('pan=mono|c0=0.5*c0+0.5*c1');
    } else if (balance.abs() > 0.02) {
      final l = balance <= 0 ? 1.0 : (1.0 - balance).clamp(0.0, 1.0);
      final r = balance >= 0 ? 1.0 : (1.0 + balance).clamp(0.0, 1.0);
      f.add(
          'pan=stereo|c0=${l.toStringAsFixed(2)}*c0|c1=${r.toStringAsFixed(2)}*c1');
    }
    final extraGainDb = preampDb + replayGainDb;
    if (extraGainDb.abs() > 0.05)
      f.add('volume=${extraGainDb.toStringAsFixed(2)}dB');
    if (boost > 100)
      f.add('volume=${(boost / 100).toStringAsFixed(2)}:precision=float');
    if ((limiter || preventClipping && extraGainDb > 0) && f.isNotEmpty)
      f.add('alimiter=limit=0.95:attack=5:release=60:level=0');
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
    List<double>? bands10,
    bool? use10Band,
    int? crossfeed,
    int? warmth,
    int? reverb,
    double? pitchSemitones,
    bool? preservePitchOnSpeed,
    VocalDspMode? vocalMode,
    double? replayGainDb,
    double? preampDb,
    bool? preventClipping,
    bool? mono,
    double? balance,
    bool? swapChannels,
    bool? trimSilence,
    bool? bypassAll,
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
        bands10: bands10 ?? this.bands10,
        use10Band: use10Band ?? this.use10Band,
        crossfeed: crossfeed ?? this.crossfeed,
        warmth: warmth ?? this.warmth,
        reverb: reverb ?? this.reverb,
        pitchSemitones: pitchSemitones ?? this.pitchSemitones,
        preservePitchOnSpeed: preservePitchOnSpeed ?? this.preservePitchOnSpeed,
        vocalMode: vocalMode ?? this.vocalMode,
        replayGainDb: replayGainDb ?? this.replayGainDb,
        preampDb: preampDb ?? this.preampDb,
        preventClipping: preventClipping ?? this.preventClipping,
        mono: mono ?? this.mono,
        balance: balance ?? this.balance,
        swapChannels: swapChannels ?? this.swapChannels,
        trimSilence: trimSilence ?? this.trimSilence,
        bypassAll: bypassAll ?? this.bypassAll,
      );

  static Future<AudioFx> load() async {
    final p = await SharedPreferences.getInstance();
    final b = (p.getString('fx_bands') ?? '0,0,0,0,0')
        .split(',')
        .map((e) => double.tryParse(e) ?? 0)
        .toList();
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
