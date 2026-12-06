// =============================================================================
// ZEB Music Module — Audio Studio Pro Equalizer, 10-Band ISO EQ,
// Binaural Crossfeed, Warmth, Slowed+Reverb, Vocal/Karaoke, A/B Blind Compare,
// ReplayGain & On-Device Acoustic DNA / Spectral Lossless Check Screen
// =============================================================================

import 'dart:async';
import 'package:zeb_player/engines/audio_fx.dart';
import 'package:flutter/material.dart';
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import 'package:zeb_player/data/services/music_replay_gain_service.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/music_strings.dart';
import '../widgets/music_scope.dart';

class EqualizerScreen extends StatefulWidget {
  const EqualizerScreen({super.key});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen> {
  static const Map<String, List<double>> _presets5 = <String, List<double>>{
    'ZEB Boombox': <double>[4, 2, 0, 1, 3],
    'Flat': <double>[0, 0, 0, 0, 0],
    'Bass Boost': <double>[7, 4.5, 0, -1, 0],
    'Vocal / Podcast': <double>[-3, 1, 5, 4, 1],
    'Rock': <double>[4.5, 2, -1.5, 3, 5],
    'Classical': <double>[3, 1, 0, 2, 4],
    'Night': <double>[2, 1, 0, -1, -2],
  };

  static const Map<String, List<double>> _presets10 = <String, List<double>>{
    'ZEB Boombox': <double>[4, 4, 3, 2, 1, 0, 0, 1, 2, 3],
    'Flat': <double>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    'Bass Boost': <double>[7, 6, 4.5, 2, 0, 0, -1, 0, 1, 1],
    'Vocal / Podcast': <double>[-4, -3, 0, 2, 4, 5, 4, 3, 1, 0],
    'Rock': <double>[5, 4, 2.5, 0, -1.5, -1, 1.5, 3.5, 5, 5],
    'Classical': <double>[3, 2, 1, 0, 0, 0, 1, 2.5, 3.5, 4],
    'Night': <double>[2.5, 2, 1, 0, 0, 0, -1, -1.5, -2, -2],
  };

  static const List<String> _labels5 = <String>[
    '60Hz',
    '230Hz',
    '910Hz',
    '3.6kHz',
    '14kHz',
  ];

  static const List<String> _labels10 = <String>[
    '31Hz',
    '62Hz',
    '125Hz',
    '250Hz',
    '500Hz',
    '1kHz',
    '2kHz',
    '4kHz',
    '8kHz',
    '16kHz',
  ];

  final MusicReplayGainService _rgService = MusicReplayGainService();
  ReplayGainScanProgress? _rgProgress;
  bool _scanningRg = false;

  @override
  Widget build(BuildContext context) {
    final MusicScope scope = MusicScope.of(context);
    final MusicPlayerController player = scope.player;
    final MusicLibraryController library = scope.library;
    final MusicStrings str = MusicStrings.of(context);
    final ColorScheme cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: player,
      builder: (BuildContext context, _) {
        final DeviceEqProfile profile = player.activeEqProfile;
        final List<double> activeBands = profile.use10Band
            ? profile.bands10
            : profile.bands;
        final List<String> bandLabels = profile.use10Band
            ? _labels10
            : _labels5;
        final AudioDnaProfile? dna = player.currentSongDna;
        final SpectrumCheckResult? spec = player.currentSpectrumCheck;

        return Scaffold(
          appBar: AppBar(
            title: Text(str.t('equalizer')),
            actions: <Widget>[
              IconButton(
                tooltip: 'Open system equalizer',
                icon: const Icon(Icons.equalizer_rounded),
                onPressed: () async {
                  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(
                    context,
                  );
                  final bool ok = await player.openSystemEqualizer();
                  if (!ok) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'No system equalizer was found on this device.',
                        ),
                      ),
                    );
                  }
                },
              ),
              TextButton.icon(
                onPressed: player.toggleAbBypass,
                icon: Icon(
                  player.abBypass
                      ? Icons.hearing_disabled_rounded
                      : Icons.hearing_rounded,
                  color: player.abBypass ? cs.error : cs.primary,
                ),
                label: Text(player.abBypass ? 'A/B: RAW' : 'A/B: DSP'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // Active Output Route Banner
              Card(
                child: ListTile(
                  leading: Icon(
                    profile.routeType == OutputRouteType.bluetooth
                        ? Icons.bluetooth_audio_rounded
                        : profile.routeType == OutputRouteType.wiredHeadset
                        ? Icons.headphones_rounded
                        : Icons.speaker_rounded,
                    color: cs.primary,
                  ),
                  title: Text('Profile: ${profile.deviceLabel}'),
                  subtitle: Text(
                    player.abBypass
                        ? 'A/B Blind Bypass Active — hearing uncolored raw audio'
                        : 'Auto-saved per output & Bluetooth MAC (${profile.deviceKey})',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(Icons.tune_rounded, color: cs.primary),
                  title: const Text('Open system equalizer'),
                  subtitle: const Text(
                    "Use your phone's built-in EQ (Dolby / Samsung / Wavelet etc.)",
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: () async {
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(context);
                    final bool ok = await player.openSystemEqualizer();
                    if (!ok) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'No system equalizer was found on this device.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),

              // 5-Band vs 10-Band Mode + Slowed + Reverb 1-Tap Studio
              Row(
                children: <Widget>[
                  Expanded(
                    child: SegmentedButton<bool>(
                      segments: const <ButtonSegment<bool>>[
                        ButtonSegment<bool>(
                          value: false,
                          label: Text('5-Band'),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text('10-Band ISO'),
                        ),
                      ],
                      selected: <bool>{profile.use10Band},
                      onSelectionChanged: (Set<bool> sel) =>
                          player.updateEqProfile(
                            _copyProfile(profile, use10Band: sel.first),
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.nightlight_round, size: 18),
                    label: const Text('Slowed+Reverb'),
                    onPressed: () async {
                      final bool active =
                          profile.reverb >= 40 && player.currentSpeed <= 0.90;
                      if (active) {
                        await player.setSpeed(1.0);
                        await player.updateEqProfile(
                          _copyProfile(
                            profile,
                            presetName: 'Flat',
                            reverb: 0,
                            pitchSemitones: 0.0,
                            warmth: 0,
                          ),
                        );
                      } else {
                        await player.setSpeed(0.84);
                        await player.updateEqProfile(
                          _copyProfile(
                            profile,
                            presetName: 'Slowed+Reverb',
                            reverb: 65,
                            warmth: 35,
                            pitchSemitones: -1.5,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Preset Chips
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _presets5.keys.map((String name) {
                  return ChoiceChip(
                    label: Text(name),
                    selected: profile.presetName == name,
                    onSelected: (_) {
                      unawaited(
                        player.updateEqProfile(
                          _copyProfile(
                            profile,
                            presetName: name,
                            bands: List<double>.from(_presets5[name]!),
                            bands10: List<double>.from(_presets10[name]!),
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Band EQ Sliders (5 or 10)
              ...List<Widget>.generate(bandLabels.length, (int idx) {
                final double val =
                    (idx < activeBands.length ? activeBands[idx] : 0.0).clamp(
                      -12.0,
                      12.0,
                    );
                return Row(
                  children: <Widget>[
                    SizedBox(width: 58, child: Text(bandLabels[idx])),
                    Expanded(
                      child: Slider(
                        value: val,
                        min: -12,
                        max: 12,
                        divisions: 48,
                        label: '${val.toStringAsFixed(1)} dB',
                        onChanged: (double next) {
                          if (profile.use10Band) {
                            final List<double> updated = List<double>.from(
                              profile.bands10,
                            );
                            updated[idx] = next;
                            unawaited(
                              player.updateEqProfile(
                                _copyProfile(
                                  profile,
                                  presetName: 'Custom',
                                  bands10: updated,
                                ),
                              ),
                            );
                          } else {
                            final List<double> updated = List<double>.from(
                              profile.bands,
                            );
                            updated[idx] = next;
                            unawaited(
                              player.updateEqProfile(
                                _copyProfile(
                                  profile,
                                  presetName: 'Custom',
                                  bands: updated,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text(
                        '${val.toStringAsFixed(1)}dB',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                );
              }),

              const Divider(height: 28),
              Text(
                'Audiophile Soundstage, Warmth & Pitch',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),

              _intSlider('Bass Boost', profile.bass, 0, 100, (int v) {
                unawaited(
                  player.updateEqProfile(_copyProfile(profile, bass: v)),
                );
              }),
              _intSlider('Virtualizer', profile.virtualizer, 0, 100, (int v) {
                unawaited(
                  player.updateEqProfile(_copyProfile(profile, virtualizer: v)),
                );
              }),
              _intSlider('Binaural Crossfeed', profile.crossfeed, 0, 100, (
                int v,
              ) {
                unawaited(
                  player.updateEqProfile(_copyProfile(profile, crossfeed: v)),
                );
              }),
              _intSlider('Analog Tape Warmth', profile.warmth, 0, 100, (int v) {
                unawaited(
                  player.updateEqProfile(_copyProfile(profile, warmth: v)),
                );
              }),
              _intSlider('Studio Room Reverb', profile.reverb, 0, 100, (int v) {
                unawaited(
                  player.updateEqProfile(_copyProfile(profile, reverb: v)),
                );
              }),
              _intSlider('Preamp / Boost (%)', profile.boost, 100, 300, (
                int v,
              ) {
                unawaited(
                  player.updateEqProfile(_copyProfile(profile, boost: v)),
                );
              }),

              // Pitch Shifter (-12..+12 semitones)
              Row(
                children: <Widget>[
                  const SizedBox(width: 120, child: Text('Pitch (semitones)')),
                  Expanded(
                    child: Slider(
                      value: profile.pitchSemitones.clamp(-12.0, 12.0),
                      min: -12,
                      max: 12,
                      divisions: 48,
                      label:
                          '${profile.pitchSemitones >= 0 ? '+' : ''}${profile.pitchSemitones.toStringAsFixed(1)} st',
                      onChanged: (double v) => player.updateEqProfile(
                        _copyProfile(profile, pitchSemitones: v),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      profile.pitchSemitones.toStringAsFixed(1),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              const Text('Vocal / Karaoke Engine (Center-Channel Matrix)'),
              const SizedBox(height: 6),
              SegmentedButton<VocalDspMode>(
                segments: const <ButtonSegment<VocalDspMode>>[
                  ButtonSegment<VocalDspMode>(
                    value: VocalDspMode.off,
                    label: Text('Off'),
                  ),
                  ButtonSegment<VocalDspMode>(
                    value: VocalDspMode.isolateVocals,
                    label: Text('Vocals'),
                  ),
                  ButtonSegment<VocalDspMode>(
                    value: VocalDspMode.karaokeInstrumental,
                    label: Text('Karaoke'),
                  ),
                ],
                selected: <VocalDspMode>{profile.vocalMode},
                onSelectionChanged: (Set<VocalDspMode> sel) =>
                    player.updateEqProfile(
                      _copyProfile(profile, vocalMode: sel.first),
                    ),
              ),
              const SizedBox(height: 8),

              SwitchListTile(
                title: const Text('Preserve Pitch when Changing Speed'),
                value: profile.preservePitchOnSpeed,
                onChanged: (bool v) => player.updateEqProfile(
                  _copyProfile(profile, preservePitchOnSpeed: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Peak Limiter (anti-clipping)'),
                value: profile.limiter,
                onChanged: (bool v) =>
                    player.updateEqProfile(_copyProfile(profile, limiter: v)),
              ),
              SwitchListTile(
                title: const Text('Night / Auto-Level Dynamic Compression'),
                value: profile.autoLevel,
                onChanged: (bool v) =>
                    player.updateEqProfile(_copyProfile(profile, autoLevel: v)),
              ),
              SwitchListTile(
                title: const Text('Noise Reduction (Denoise)'),
                value: profile.denoise,
                onChanged: (bool v) =>
                    player.updateEqProfile(_copyProfile(profile, denoise: v)),
              ),
              SwitchListTile(
                title: const Text('Trim Silence'),
                value: profile.trimSilence,
                onChanged: (bool v) => player.updateEqProfile(
                  _copyProfile(profile, trimSilence: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Force Mono Audio'),
                value: profile.mono,
                onChanged: (bool v) =>
                    player.updateEqProfile(_copyProfile(profile, mono: v)),
              ),
              SwitchListTile(
                title: const Text('Swap L/R Channels'),
                value: profile.swapChannels,
                onChanged: (bool v) => player.updateEqProfile(
                  _copyProfile(profile, swapChannels: v),
                ),
              ),

              const Divider(height: 28),

              // World-First On-Device Acoustic DNA & True-Lossless Spectral Check
              Text(
                'Acoustic DNA & True-Lossless Verifier (100% Offline)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (player.currentSong == null)
                        const Text(
                          'Play any track to inspect BPM, Crest Factor DR & Spectral Shelf.',
                        )
                      else ...<Widget>[
                        Text(
                          player.currentSong!.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            FilledButton.tonalIcon(
                              icon: const Icon(
                                Icons.psychology_rounded,
                                size: 18,
                              ),
                              label: const Text('Analyze Acoustic DNA'),
                              onPressed: player.isAnalyzingDna
                                  ? null
                                  : player.analyzeCurrentSongDna,
                            ),
                            OutlinedButton.icon(
                              icon: const Icon(
                                Icons.verified_rounded,
                                size: 18,
                              ),
                              label: const Text('Check True-Lossless'),
                              onPressed: player.isAnalyzingDna
                                  ? null
                                  : player.verifyCurrentSongSpectrum,
                            ),
                          ],
                        ),
                        if (player.isAnalyzingDna)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: LinearProgressIndicator(),
                          ),
                        if (dna != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Text(
                            'Mood: ${dna.moodLabel} · ${dna.estimatedBpm} BPM · Crest Factor DR ${dna.dynamicRangeDb.toStringAsFixed(1)} dB',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Energy ${dna.energyPercent}% · Bass ${dna.bassWeightPercent}% · Air/Brightness ${dna.brightnessPercent}%',
                          ),
                        ],
                        if (spec != null) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            spec.verdict,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: spec.possibleTranscode
                                  ? cs.error
                                  : cs.primary,
                            ),
                          ),
                          Text(
                            '16 kHz ratio: ${spec.ratio16kHz.toStringAsFixed(3)} · 19 kHz ratio: ${spec.ratio19kHz.toStringAsFixed(3)} (${spec.sampleRateHz} Hz)',
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),

              const Divider(height: 28),
              Text(
                str.t('replayGain'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SegmentedButton<ReplayGainMode>(
                segments: const <ButtonSegment<ReplayGainMode>>[
                  ButtonSegment<ReplayGainMode>(
                    value: ReplayGainMode.off,
                    label: Text('Off'),
                  ),
                  ButtonSegment<ReplayGainMode>(
                    value: ReplayGainMode.track,
                    label: Text('Track'),
                  ),
                  ButtonSegment<ReplayGainMode>(
                    value: ReplayGainMode.album,
                    label: Text('Album'),
                  ),
                ],
                selected: <ReplayGainMode>{player.replayGainMode},
                onSelectionChanged: (Set<ReplayGainMode> sel) =>
                    player.setReplayGainSettings(mode: sel.first),
              ),
              SwitchListTile(
                title: const Text('Prevent clipping using peak'),
                value: player.replayGainPreventClipping,
                onChanged: (bool v) =>
                    player.setReplayGainSettings(preventClipping: v),
              ),
              if (_scanningRg && _rgProgress != null) ...<Widget>[
                LinearProgressIndicator(
                  value: _rgProgress!.total > 0
                      ? _rgProgress!.done / _rgProgress!.total
                      : null,
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Scanning ${_rgProgress!.done}/${_rgProgress!.total}: ${_rgProgress!.currentTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _rgService.cancel(),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ] else
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.graphic_eq_rounded),
                  label: const Text('Scan Library Loudness (ReplayGain)'),
                  onPressed: library.allSongs.isEmpty
                      ? null
                      : () async {
                          setState(() => _scanningRg = true);
                          final Map<String, ({double gainDb, double peak})>
                          res = await _rgService.scanSongs(
                            library.allSongs,
                            onProgress: (ReplayGainScanProgress p) {
                              if (mounted) setState(() => _rgProgress = p);
                            },
                          );
                          await library.applyReplayGainResults(res);
                          if (mounted) setState(() => _scanningRg = false);
                        },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _intSlider(
    String label,
    int value,
    int min,
    int max,
    ValueChanged<int> onChanged,
  ) {
    return Row(
      children: <Widget>[
        SizedBox(width: 120, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
            min: min.toDouble(),
            max: max.toDouble(),
            onChanged: (double v) => onChanged(v.round()),
          ),
        ),
        SizedBox(width: 44, child: Text('$value', textAlign: TextAlign.end)),
      ],
    );
  }

  DeviceEqProfile _copyProfile(
    DeviceEqProfile p, {
    String? presetName,
    List<double>? bands,
    List<double>? bands10,
    bool? use10Band,
    int? bass,
    int? virtualizer,
    int? crossfeed,
    int? warmth,
    int? reverb,
    double? pitchSemitones,
    bool? preservePitchOnSpeed,
    VocalDspMode? vocalMode,
    int? boost,
    bool? limiter,
    bool? autoLevel,
    bool? denoise,
    bool? mono,
    bool? swapChannels,
    bool? trimSilence,
  }) {
    return DeviceEqProfile(
      deviceKey: p.deviceKey,
      deviceLabel: p.deviceLabel,
      routeType: p.routeType,
      presetName: presetName ?? p.presetName,
      bands: bands ?? p.bands,
      bands10: bands10 ?? p.bands10,
      use10Band: use10Band ?? p.use10Band,
      bass: bass ?? p.bass,
      virtualizer: virtualizer ?? p.virtualizer,
      crossfeed: crossfeed ?? p.crossfeed,
      warmth: warmth ?? p.warmth,
      reverb: reverb ?? p.reverb,
      pitchSemitones: pitchSemitones ?? p.pitchSemitones,
      preservePitchOnSpeed: preservePitchOnSpeed ?? p.preservePitchOnSpeed,
      vocalMode: vocalMode ?? p.vocalMode,
      boost: boost ?? p.boost,
      limiter: limiter ?? p.limiter,
      autoLevel: autoLevel ?? p.autoLevel,
      denoise: denoise ?? p.denoise,
      mono: mono ?? p.mono,
      balance: p.balance,
      swapChannels: swapChannels ?? p.swapChannels,
      trimSilence: trimSilence ?? p.trimSilence,
    );
  }
}
