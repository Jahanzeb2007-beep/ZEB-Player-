# ZEB HyperCore Polyglot Architecture (C11 + C++17 + Python + C# + Kotlin + Dart)

## Why Multi-Language?
Each language in `zeb_music_module/` handles the exact workload where it delivers maximum speed and zero bloat:

| Language | File(s) | Role & Runtime |
|---|---|---|
| **Python 3** | `standalone_apk/zeb_dsp_lut_gen.py`, `prepare_standalone.py` | Pre-computes ISO-226 Fletcher-Munson equal-loudness tables and a 256-entry `tanh` LUT into `zeb_dsp_lut.h`, and configures NDK CMake + 16 KB ELF alignment in Gradle. |
| **C11** | `android_overrides/app/src/main/cpp/zeb_hyper_ringbuf.{h,c}` | Wait-free atomic SPSC ring buffer (`<stdatomic.h>`) and single-pass DC blocker + RMS/Peak meter with zero heap allocations on hot audio paths. |
| **C++17** | `android_overrides/app/src/main/cpp/zeb_hyper_dsp.{hpp,cpp}`, `zeb_hyper_jni.cpp` | Psychoacoustic engine: adaptive Fletcher-Munson contour, Missing-Fundamental harmonic sub-bass synthesizer (for small phone speakers), Mid-Side vocal-pocket clarity, soft-knee limiter, and real-time latency benchmark compiled via NDK (`arm64-v8a` + `armeabi-v7a`, `-Wl,-z,max-page-size=16384`). |
| **Kotlin** | `ZebHyperNative.kt`, `MusicNative.kt` | JNI bindings + Universal Hardware-Tier Profiler (`ActivityManager` RAM, `isLowRamDevice`, CPU cores, Android API 21..36, `AudioManager` burst frames). |
| **Dart (Flutter)** | `hyper_core_screen.dart`, `artwork_cache.dart`, `music_player_controller.dart` | Dynamically scales art LRU cache (`6 MB` Nano / `12 MB` Turbo / `32 MB` Flagship), waveform bar density (`48 / 96 / 144`), and blur effects for 60/120fps butter-smooth scrolling on every phone. |
| **C# (.NET 8)** | `companion_csharp/ZebHyperStudioCli.cs` | Optional PC companion batch scanner using `Span<byte>` and `System.Numerics.Vector<float>` SIMD to pre-analyze 50,000+ audio files into `zeb_hyper_manifest.json` before transferring to mobile. |
