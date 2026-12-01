# Offline subtitles: 3 languages, model inside the app (1 Dec 2026)

## What the user sees
CC button -> three choices: English, Urdu (Pakistani), Hindi -> subtitles start. When subtitles are
running, CC shows the same three choices plus "Turn off subtitles". No download, no permission
question, no language pack, no internet, no other language, no translation.

## How it works
- Model: Whisper tiny multilingual INT8 (sherpa-onnx). Files in `assets/models/`:
  `tiny-encoder.int8.onnx` + `tiny-tokens.txt` (in the repository) and `tiny-decoder.int8.onnx` (~85 MB).
- The decoder is added at BUILD time by `tool/fetch_speech_model.sh` (both jobs of
  `.github/workflows/android-build.yml`). Every file is checked by SHA-256. If the decoder cannot be
  fetched or does not match, the build STOPS - an app without a speech model is never produced.
  The decoder is in `.gitignore` (never commit it).
- On the phone, `AutoSubtitleWavExtractor.kt` (`installModels`) copies the three files from the app to
  private storage in 256 KB pieces (never the whole decoder in RAM), checks the SHA-256 while copying
  and writes a small `.ok` marker (`sha:length`). `AutoSubtitleGenerator.modelsReady()` only reads the
  markers, so it is instant. The copy runs in the background a few seconds after a film starts
  (`_warmUpSubtitleModel`), so CC normally starts at once; if not yet copied, a short
  "Getting subtitles ready" dialog shows (first use only).
- Language: the chosen code (`en` / `ur` / `hi`) is given to Whisper as the spoken language.
  `AutoSubtitleGenerator.safeLanguage` turns anything else into `en`.

## Removed
- GStreamer engine (native/gstreamer, GstPlayer.kt, ZebGstNative.java, tool/build_gstreamer_ext.sh,
  docs/GSTREAMER_NOTES.md, GStreamer CI steps, ProGuard rules, `EngineKind.gstreamer`).
  Live streams (RTSP/RTMP/UDP/SRT) now go to libVLC first.
- Google ML Kit translation (ZebTranslate.kt, `com.google.mlkit:translate`, manifest override,
  `SubtitleTranslator`, language-pack dialogs) and the runtime model download code.
- `tool/prepare_android.py` also deletes these files itself if they are still in the repository
  (list `OBSOLETE`), and `cleanup.yml` removes them when run once.
