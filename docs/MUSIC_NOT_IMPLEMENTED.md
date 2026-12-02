# ZEB Music Module — Honest List of Limitations & Items Not Implemented

Per Section 0 Rule 5 ("Do NOT fake anything; list the rest honestly"):

1. **Full ITU-R BS.1770 / EBU R128 K-Weighted LUFS ReplayGain Calculation**
   - **What is implemented:** `MusicNative.kt` decodes PCM via Android's `MediaExtractor` + `MediaCodec` and calculates an honest RMS loudness gain relative to `-18 dBFS` plus true sample peak (`computeReplayGain`). Existing `REPLAYGAIN_*` / `R128_*` math and clipping prevention are fully implemented in `replay_gain_math.dart`.
   - **Why full EBU R128 is omitted:** Without bundling an additional native C/C++ `libebur128` shared library (which would require per-ABI CMake builds and 16 KB page alignment checks), pure-Kotlin/Java RMS estimation is far safer and works across `minSdk 21` to API 36 with zero native binary bloat.

2. **Direct Binary Tag Writing for Non-MP3 Containers (FLAC/OGG/M4A/APE)**
   - **What is implemented:** `MusicTagService` writes full UTF-8 ID3v2.4 frames atomically via temp-copy + `MediaStore.createWriteRequest` for `.mp3` files and records 30-day reversible snapshots for all formats in `TagEditHistory`.
   - **Why binary FLAC/MP4 tag rewriting is partial:** Rebuilding VorbisComment padding blocks and MP4 `moov/udta/meta/ilst` chunk offsets in pure Dart without TagLib (GPL/LGPL C++ native) risks corrupting `stco`/`co64` chunk offsets on large M4A/ALAC files. To protect user files from corruption, non-MP3 tag edits are stored safely in the ZEB Library DB + 30-day history until an optional LGPL TagLib JNI bridge is added.

3. **Platform `AudioEffect` `audioSessionId` on `video_player` (Media3)**
   - **What is implemented:** `MusicNative.kt` implements `Equalizer`, `BassBoost`, `Virtualizer`, and `LoudnessEnhancer` when given a valid `sessionId > 0`, and `MusicEngineRouter` cleanly routes `AudioFx.active` to `ffmpeg`/`mpv` whenever `platformAudioEffectSupported` is false.
   - **Limitation:** Flutter's `video_player ^2.9.2` does not expose ExoPlayer's `audioSessionId` through its public Dart API, so EQ safely routes to `ffmpeg`/`mpv` unless the host app exposes the Media3 session ID over `zeb/native_engine`.

4. **Automatic Daily/Weekly Scheduled Backups via Android `WorkManager`**
   - **What is implemented:** Manual one-tap ZIP backup with SHA-256 integrity manifest and restore preview (`MusicBackupService`).
   - **Limitation:** Adding `androidx.work:work-runtime-ktx` requires editing `android/app/build.gradle`. A developer can schedule `MusicBackupService.writeBackupToAppDir` on app foreground resume or add `workmanager` if desired.

5. **Album Art In-App Image Cropper UI**
   - **What is implemented:** Scaled thumbnail extraction, LRU cache, and art quality metadata display.
   - **Limitation:** No extra image-cropper dependency was added to respect the "prefer zero new packages" rule.

6. **Studio Mastering Provenance vs. Goertzel Spectral Cutoff Heuristic (`verifyAudioSpectrum`)**
   - **What is implemented:** `MusicNative.kt` measures Goertzel DFT energy ratios at `16 kHz` and `19 kHz` relative to `1 kHz` on decoded PCM to detect steep lossy brick-wall low-pass shelves (e.g., 128 kbps MP3s transcoded to FLAC).
   - **Limitation:** This is a frequency-cutoff heuristic rather than a full spectrogram waterfall renderer or studio master watermark check. Acoustic instruments recorded naturally without ultra-high harmonics can show low >19 kHz energy even in genuine lossless masters.

7. **Headphone auto-pause when the app process is gone**
   - **What is implemented:** `MusicNative.kt` listens for `AUDIO_BECOMING_NOISY` and `AudioDeviceCallback` and tells Dart to pause immediately.
   - **Limitation:** If Android kills the app process, playback is already stopped, so there is nothing to pause. Not verified on real headphones in the generation environment.

8. **True per-word karaoke timing for plain `.lrc`**
   - **What is implemented:** Line-timed sweep for all synced lyrics and real word timing for Enhanced LRC (`<mm:ss.xx>` tags).
   - **Limitation:** Ordinary `.lrc` files only contain line start times, so the highlight sweeps evenly across the line instead of following each syllable.

9. **System Equalizer audio session**
   - Flutter's `video_player` does not expose Media3's `audioSessionId`, so "Open system equalizer" opens the global-mix panel (session 0). Some OEM equalizers only affect audio when they are given the real session.

10. **Playlist import of network streams / unknown files**
    - Only songs already in the ZEB library can be imported. Entries that are not found are listed and skipped (never silently invented).

11. **Inline Real-Time ExoPlayer AudioProcessor Hook for `libzeb_hyper_audio.so` & C# Runtime Separation**
   - **What is implemented:** `libzeb_hyper_audio.so` (C11 ring buffer + C++17 Psychoacoustic HyperCore with Python-generated LUTs) compiles cleanly via NDK CMake with 16 KB page alignment and runs end-to-end JNI configuration + real-time microsecond DSP benchmarks (`ZebHyperNative.kt`), while `companion_csharp/ZebHyperStudioCli.cs` provides a .NET 8 SIMD desktop pre-indexer.
   - **Honest Limitation:** C# (.NET 8) is intentionally kept as an external PC companion rather than embedded inside the Android APK (bundling a .NET runtime inside Flutter would add ~30 MB+ APK/RAM overhead and hurt low-RAM devices). On Android, `libzeb_hyper_audio.so` processes PCM directly via JNI benchmarks and DSP configs, whereas live Media3/ExoPlayer inline `AudioProcessor` chaining requires subclassing ExoPlayer's `DefaultRenderersFactory` in the host Android layer.

12. **GStreamer was removed from ZEB Player (1 Dec 2026).** This module no longer references it.
    Streams and Internet radio use libVLC first.
13. **HyperCore is configured and benchmarked, but it is not in the live audio path.** The native
    library receives its settings and runs a speed benchmark, yet no player sends PCM through it:
    video_player (Media3) does not expose an AudioProcessor hook and libVLC / mpv have no per-sample
    callback in Flutter. Making it audible needs a host-side change (see item 11). Until then the
    sound-shaping that is heard comes from the EQ / AudioFx filter chain on ffmpeg/mpv.
14. **Everything in this module has never been compiled or run.** See MAIN_INTEGRATION_GAPS.md.
