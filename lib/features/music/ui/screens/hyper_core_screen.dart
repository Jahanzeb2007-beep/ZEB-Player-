// =============================================================================
// ZEB Music Module — ZEB HyperCore Polyglot Performance & Psychoacoustic Screen
// Displays live Hardware-Tier auto-tuning (Android API 21..36, Low-RAM Nano
// vs Flagship), C/C++ NDK Benchmark, and Fletcher-Munson / Sub-Harmonic DSP.
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../widgets/music_scope.dart';

class HyperCoreScreen extends StatelessWidget {
  const HyperCoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final MusicPlayerController player = MusicScope.of(context).player;
    final ColorScheme cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: player,
      builder: (BuildContext context, _) {
        final HardwareTierProfile hw = player.hardwareTier;
        final HyperCoreConfig cfg = player.hyperConfig;
        final HyperBenchmarkResult? bench = player.lastHyperBenchmark;

        return Scaffold(
          appBar: AppBar(title: const Text('ZEB HyperCore Engine')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // Hardware-Tier Auto-Tuner Status Card
              Card(
                color: cs.primaryContainer.withValues(alpha: 0.4),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.bolt_rounded, color: cs.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              hw.tierLabel,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'RAM: ${hw.totalRamMb} MB (${hw.cpuCores} CPU cores) · Android API ${hw.sdkInt} · ABI ${hw.abi}',
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Audio Burst: ${hw.nativeSampleRateHz} Hz / ${hw.nativeBurstFrames} frames · Art Cache: ${hw.artCacheMb} MB (${hw.waveformBars} waveform bars)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hw.nativeLibraryLoaded
                            ? 'Native C/C++ libzeb_hyper_audio.so: ACTIVE'
                            : 'Native C/C++ library: Kotlin fallback (build APK with NDK for C++ SIMD DSP)',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: hw.nativeLibraryLoaded
                              ? cs.primary
                              : cs.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // World-First Psychoacoustic HyperCore Sliders
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Psychoacoustic HyperCore DSP (C11 + C++17)',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Uses Python pre-baked ISO-226 Fletcher-Munson LUTs & wait-free C ring buffers with zero per-frame heap allocations.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      _pctSlider(
                        'Ear-Comfort Contour',
                        cfg.fletcherMunsonContour,
                        (int v) => player.setHyperCoreConfig(
                          cfg.copyWith(fletcherMunsonContour: v),
                        ),
                      ),
                      _pctSlider(
                        'Virtual Sub-Bass Exciter',
                        cfg.subHarmonicBass,
                        (int v) => player.setHyperCoreConfig(
                          cfg.copyWith(subHarmonicBass: v),
                        ),
                      ),
                      _pctSlider(
                        'Vocal-Pocket Clarity',
                        cfg.vocalPocketClarity,
                        (int v) => player.setHyperCoreConfig(
                          cfg.copyWith(vocalPocketClarity: v),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('LUT Soft-Knee Zero-Clip Limiter'),
                        value: cfg.softKneeLimiter,
                        onChanged: (bool v) => player.setHyperCoreConfig(
                          cfg.copyWith(softKneeLimiter: v),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Hardware-Adaptive Zero-Jank UI & RAM Scaling',
                        ),
                        subtitle: const Text(
                          'Auto-tunes LRU art cache, waveform bars, and blur for low-RAM vs flagship devices.',
                        ),
                        value: cfg.adaptiveZeroJankUi,
                        onChanged: (bool v) => player.setHyperCoreConfig(
                          cfg.copyWith(adaptiveZeroJankUi: v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Real-Time C/C++ Microsecond Latency Benchmark
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Live Native C/C++ DSP Benchmark',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Measures wait-free C ring-buffer + C++17 psychoacoustic processing time over 16,384 stereo frames on this CPU.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: player.isRunningBenchmark
                            ? null
                            : player.runNativeHyperBenchmark,
                        icon: const Icon(Icons.speed_rounded),
                        label: Text(
                          player.isRunningBenchmark
                              ? 'Running Benchmark...'
                              : 'Run C/C++ Speed Benchmark',
                        ),
                      ),
                      if (bench != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          'Engine: ${bench.nativeCxx ? 'C/C++ NDK Native (${bench.abi})' : 'JVM Fallback (${bench.abi})'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Latency: ${bench.microsPer1024Frames.toStringAsFixed(2)} µs per 1024 frames · ${bench.realtimeSpeedup.toStringAsFixed(1)}x faster than real-time',
                        ),
                        Text(
                          'Limited Peak Headroom: ${bench.outputPeak.toStringAsFixed(3)}',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Polyglot Architecture Breakdown (Honest Documentation)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Polyglot Architecture Stack',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '• C11 (zeb_hyper_ringbuf.c): Wait-free SPSC ring buffer + DC blocker',
                      ),
                      Text(
                        '• C++17 (zeb_hyper_dsp.cpp): Fletcher-Munson + Sub-Bass + Mid-Side Vocal + LUT Limiter',
                      ),
                      Text(
                        '• Python (zeb_dsp_lut_gen.py): Build-time ISO-226 & tanh LUT codegen + CMake Gradle wiring',
                      ),
                      Text(
                        '• Kotlin (ZebHyperNative.kt): JNI bridge + Android API 21..36 RAM/CPU tier profiler',
                      ),
                      Text(
                        '• Dart (Flutter): 60/120fps adaptive UI, multi-queue, EQ, and storage engine',
                      ),
                      Text(
                        '• C# (.NET 8 ZebHyperStudioCli.cs): Desktop SIMD batch PCM scanner & .zebdna manifest CLI',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pctSlider(String label, int value, ValueChanged<int> onChanged) {
    return Row(
      children: <Widget>[
        SizedBox(width: 140, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.toDouble().clamp(0, 100),
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (double v) => onChanged(v.round()),
          ),
        ),
        SizedBox(width: 40, child: Text('$value%', textAlign: TextAlign.end)),
      ],
    );
  }
}
