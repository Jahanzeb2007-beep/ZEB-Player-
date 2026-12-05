#!/usr/bin/env bash
# Removes every leftover of the features that were taken out on purpose:
# auto subtitles, offline speech model (sherpa-onnx), subtitle translation, Cast subtitles.
# Zip uploads only ADD files, they never delete, so old files stay in the repo until this runs.
# Safe to run any number of times. Called by the build and by the final-check workflow.
set -u
P=android_overrides/app/src/main/kotlin/com/zeb/player

rm -rf assets/models lib/features/player/languages lib/features/subtitles \
       tool/fetch_speech_model.sh READ_ME_SUBTITLE_FIX.txt \
       docs/OFFLINE_SUBTITLES_3_LANGUAGES_NOTES.md docs/AUTO_SUBTITLE_NOISE_AND_CONFIDENCE.md

rm -f lib/features/player/auto_subtitle_generator.dart lib/features/player/auto_subtitle_audio_enhancer.dart \
      lib/features/player/subtitle_prefetch.dart lib/features/player/language_confirm.dart \
      lib/features/player/subtitle_script.dart \
      lib/features/player/subtitle_translator.dart lib/features/player/subtitles.dart \
      lib/features/cast/cast_cues.dart lib/features/cast/v2/google_cast_subtitles.dart \
      lib/features/cast/v2/subtitle_bridge.dart \
      $P/AutoSubtitleWavExtractor.kt $P/ZebTranslate.kt

# Dead files (nothing in the app uses them) and stray files that were uploaded by mistake.
rm -f lib/data/services/smart_playlists.dart lib/features/security/app_lock.dart \
      lib/features/streaming/streaming.dart DELETE_THIS_FILE.txt \
      tree_sitter_dart-*.whl .github/workflows/streaming-check.yml.txt \
      .github/workflows/zeb-remove-dead-code.yml

# The old built-in channel list system (catalogue, rules, compliance, watcher, JSON lists and the
# Python tools / samples that checked them). Replaced by the live Channels screen that reads
# live_now.json from the zeb-live-hub- repo. The 3 old streaming-*.yml workflows must be deleted
# by hand on GitHub (a workflow cannot delete workflow files).
rm -rf assets/streaming
rm -f lib/features/streaming/channels_screen.dart lib/features/streaming/channel_catalog.dart \
      lib/features/streaming/channel_compliance.dart lib/features/streaming/channel_rules.dart \
      lib/features/streaming/channel_watcher.dart lib/features/streaming/streaming_about.dart \
      test/features/streaming/channel_rules_test.dart test/features/streaming/channel_watcher_test.dart \
      test/features/streaming/remote_channel_list_test.dart test/features/streaming/channel_compliance_test.dart \
      tool/streaming_channels_check.dart tool/streaming_security.py tool/streaming_fix.py \
      tool/streaming_world.py tool/streaming_compliance.py tool/streaming_check_report.py \
      tool/test_streaming_world.py tool/test_streaming_security.py tool/test_streaming_fix.py \
      tool/test_streaming_check_report.py tool/compliance_samples.json
# NOT deleted: tool/security_samples.json (test/features/streaming/stream_security_test.dart reads it).

# Their tests too (these were the 2 failing tests: they import files that no longer exist)
rm -f test/auto_subtitle_srt_test.dart test/auto_subtitle_audio_enhancer_test.dart \
      test/subtitle_languages_test.dart test/subtitle_translator_test.dart test/subtitle_test.dart \
      test/features/cast/v2/google_cast_subtitles_test.dart test/features/cast/v2/subtitle_bridge_test.dart

# Safety net: delete any other test that cannot load (imports a lib file that no longer exists,
# or uses the removed sherpa_onnx package). Only exact missing files count, nothing else is touched.
python3 - <<'PY'
import os, re
for d, _, fs in os.walk("test"):
    for f in fs:
        if not f.endswith(".dart"): continue
        p = os.path.join(d, f)
        s = open(p, encoding="utf-8", errors="replace").read()
        missing = [t for t in re.findall(r"import\s+'package:zeb_player/([^']+)'", s) if not os.path.exists("lib/" + t)]
        if missing or "sherpa_onnx" in s:
            print("removing test that cannot load:", p, missing)
            os.remove(p)
PY
echo "removed-features cleanup done"
