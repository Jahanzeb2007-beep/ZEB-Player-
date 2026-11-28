# Part 4A notes

## Removed (owner decision, 28 Nov 2026)
- Whole recording / clip-export system: record button, clip sheet, "Recording / clips" menu item,
  clip save folder setting, ClipExporter.kt, Loudness.kt (LUFS), Media3 Transformer and effect modules.
- Social share-app package list in the manifest `<queries>` block (it only served clip sharing).
- IjkPlayer and Vitamio engines (Dart, Kotlin, gradle lines, third_party/vitamio).
- Clip-export entries in zeb_manifest.json, zeb_ai_index.json, zeb_capabilities.xml and features.yaml.

## Kept
Audio Studio (Dialogue Enhancement, Audio Profiles, EQ, boost), the custom audio/video pipeline,
Recovery / PIN / hidden-folder system, Media Analyzer, dual subtitles, gestures.

## Engines now
Media3, libVLC, media_kit (FFmpeg), mpv (software profile of media_kit), zebff (own Media3 + FFmpeg
audio decoders, needs the FFmpeg module to build), Android system MediaPlayer.
GStreamer: NOT added yet (owner: later). The enum slot stays reserved and reports "not available".

## Added
1. Power tuning (`lib/core/power/power_tuner.dart` + native `deviceState`): reads RAM, free RAM,
   battery, charging, battery saver and thermal status, then sets mpv demuxer cache / read-ahead,
   libVLC caching, decoder threads and a cheaper decode mode when the phone is hot or weak.
   The mpv engine re-checks every 30 s. ZebEngine puts hardware decoding (Media3) first on weak,
   hot, low-battery or battery-saver phones, unless the file needs a software engine.
   Before this, the RAM-aware ordering never worked: nothing ever stored the RAM value.
2. Cinema-print stutter / audio cut fix (needs your real-file test): mpv gets a 0.5 s audio buffer,
   gradual A/V sync, regenerated timestamps; libVLC gets larger file caching and relaxed clock
   settings. Media3 is unchanged.
3. Settings > Open source licenses, with LGPL notices for FFmpeg, libVLC, libmpv, Media3.
4. Build script deletes leftovers of removed files (zip uploads never delete files).
5. Unit tests: test/power_tuner_test.dart.

## Not in 4A (planned 4B)
Direct MediaCodec path, custom audio/video pipeline work, GStreamer.

## Things I could not verify here
No Flutter / Android toolchain was available, so nothing was compiled or run. The GitHub build is the
first real compile. libVLC option names and mpv property names are from memory of the packages; if the
build or a property is rejected, send me the error.
