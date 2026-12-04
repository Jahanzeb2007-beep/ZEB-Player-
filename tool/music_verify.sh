#!/usr/bin/env bash
# Runs INSIDE the Android emulator (started by .github/workflows/music-verify.yml).
# 1) puts a real test song on the phone  2) installs the app with all permissions
# 3) records what Android's audio system says while the test plays  4) runs the integration test
# 5) writes music_verify_report/REPORT.md
set -u
OUT=music_verify_report
mkdir -p "$OUT"
APK=build/app/outputs/flutter-apk/app-debug.apk

echo "== put test song on the phone =="
adb shell mkdir -p /sdcard/Music
adb push media/zeb_music_test.mp3 /sdcard/Music/zeb_music_test.mp3
adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Music/zeb_music_test.mp3 >/dev/null 2>&1
sleep 6
adb shell content query --uri content://media/external/audio/media --projection _display_name 2>&1 | tee "$OUT/mediastore.txt" | grep -i zeb_music_test || echo "WARN: test song not in MediaStore yet (the app will scan itself)"

echo "== install app (all permissions granted) =="
adb install -r -g -t "$APK" || adb install -r -t "$APK"
PKG=$(aapt2 dump packagename "$APK" 2>/dev/null || true)
[ -z "$PKG" ] && PKG=$(grep -m1 -o 'applicationId *= *"[^"]*"' android/app/build.gradle* 2>/dev/null | sed 's/.*"\(.*\)"/\1/')
[ -z "$PKG" ] && PKG=com.zeb.player
echo "package: $PKG"
for perm in android.permission.READ_MEDIA_AUDIO android.permission.READ_EXTERNAL_STORAGE android.permission.POST_NOTIFICATIONS; do
  adb shell pm grant "$PKG" "$perm" >/dev/null 2>&1 || true
done

echo "== watch Android audio system while the test runs =="
adb logcat -c
( for i in $(seq 1 600); do adb shell dumpsys audio 2>/dev/null; echo "=== tick $i"; sleep 1; done > "$OUT/audio_dump.txt" ) &
WATCH=$!

echo "== run the music test =="
flutter test integration_test/music_verify_test.dart -d "$(adb devices | awk 'NR==2{print $1}')" --reporter expanded 2>&1 | tee "$OUT/test.log"
CODE=${PIPESTATUS[0]}
kill $WATCH 2>/dev/null || true
adb logcat -d > "$OUT/logcat.txt" 2>&1 || true
adb exec-out screencap -p > "$OUT/last_screen.png" 2>/dev/null || true

APP_UID=$(adb shell pm list packages -U "$PKG" 2>/dev/null | tr -d '\r' | grep -m1 -o 'uid:[0-9]*' | cut -d: -f2)
echo "app uid: ${APP_UID:-unknown}"
# Only OUR app counts. (A system sound player in state started is NOT the music.)
if [ -n "${APP_UID:-}" ]; then
  STARTED=$(grep "AudioPlaybackConfiguration" "$OUT/audio_dump.txt" 2>/dev/null | grep "u/pid:${APP_UID}/" | grep -c "state:started" || true)
else
  STARTED=0
fi
adb shell dumpsys media.audio_flinger > "$OUT/audio_flinger.txt" 2>&1 || true
adb shell dumpsys media_session > "$OUT/media_session.txt" 2>&1 || true
grep -E "AudioTrack|AudioFlinger|AudioPolicy|libOpenSLES|AAudio|mpv|media_kit|ExoPlayer|Exo" "$OUT/logcat.txt" > "$OUT/audio_related_logcat.txt" 2>/dev/null || true
{
  echo "# ZEB Music VERIFY - report"
  echo
  echo "| Check | Result |"
  echo "|---|---|"
  grep -h "ZEBCHECK|" "$OUT/test.log" | sed 's/.*ZEBCHECK|//' | awk -F'|' '{ ic=($1=="PASS")?"OK":"FAIL"; print "| " $2 " | " ic " |" }' | sort -u
  if [ "$STARTED" -gt 0 ]; then
    echo "| Android audio system: ZEB app has a player in state STARTED | OK |"
  else
    echo "| Android audio system: ZEB app has a player in state STARTED | NOT SEEN (the app never opened an audio player - see audio_related_logcat.txt) |"
  fi
  echo
  echo "Integration test exit code: $CODE (0 = every check above passed)"
} > "$OUT/REPORT.md"
cat "$OUT/REPORT.md"
echo "$CODE" > "$OUT/exit_code.txt"
exit "$CODE"
