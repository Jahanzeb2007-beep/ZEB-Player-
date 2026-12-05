#!/usr/bin/env bash
# ZEB Player - emulator smoke test. Runs INSIDE the GitHub emulator (free, no card, no keys).
# Usage: bash tool/emulator_smoke.sh <label> <monkey_events> <minutes_note>
# Installs the APK, puts test media on the phone, opens the app, taps/swipes randomly (Android "monkey"),
# and watches the log for crashes, ANRs (app frozen) and native crashes. Exit 1 = a problem was found.
set -u
LABEL="${1:-phone}"
EVENTS="${2:-3000}"
PKG="com.zeb.player"
OUT="emu_report/${LABEL}"
mkdir -p "$OUT"

REL="$(adb shell getprop ro.build.version.release | tr -d '\r')"
SDK="$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
MODEL="$(adb shell getprop ro.product.model | tr -d '\r')"
MEM="$(adb shell cat /proc/meminfo | head -1 | tr -d '\r')"
echo "Phone: $MODEL | Android $REL (API $SDK) | $MEM" | tee "$OUT/phone.txt"

fail=0
ANR_WARN=""
problems=()
note() { problems+=("$1"); fail=1; echo "PROBLEM: $1"; }

adb logcat -c || true
if ! adb install -r -t apk/app-debug.apk > "$OUT/install.log" 2>&1 || ! grep -q "Success" "$OUT/install.log"; then
  cat "$OUT/install.log"
  note "ऐप इंस्टॉल ही नहीं हुई: $(tail -1 "$OUT/install.log")"
fi

# Test media so the player has something to open
adb shell mkdir -p /sdcard/Movies /sdcard/Music /sdcard/Download || true
for f in media/zeb_test.mp4:/sdcard/Movies media/zeb_test.mp3:/sdcard/Music media/zeb_test.srt:/sdcard/Download; do
  adb push "${f%%:*}" "${f##*:}/" > /dev/null 2>&1 || true
done
adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Movies/zeb_test.mp4 > /dev/null 2>&1 || true

# Permissions (the ones that do not exist on this Android version are simply refused: fine)
for p in READ_EXTERNAL_STORAGE WRITE_EXTERNAL_STORAGE READ_MEDIA_VIDEO READ_MEDIA_AUDIO READ_MEDIA_IMAGES POST_NOTIFICATIONS; do
  adb shell pm grant "$PKG" "android.permission.$p" > /dev/null 2>&1 || true
done

adb logcat -v threadtime > "$OUT/logcat.txt" 2>&1 &
LOGPID=$!

# 1) open the app and wait (a slow low-end phone needs time)
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > "$OUT/launch.log" 2>&1 || true
sleep 40
adb exec-out screencap -p > "$OUT/1_after_launch.png" 2>/dev/null || true
if ! adb shell ps 2>/dev/null | tr -d '\r' | grep -q "$PKG"; then
  note "ऐप खुलने के बाद चल ही नहीं रही (शुरू होते ही बंद हो गई)"
fi

# 2) random taps / swipes for a while. Monkey stops by itself when the app crashes or freezes.
adb shell monkey -p "$PKG" --throttle 300 -s 20261203 \
  --pct-syskeys 0 --pct-appswitch 0 --pct-anyevent 0 --monitor-native-crashes \
  --ignore-timeouts -v "$EVENTS" > "$OUT/monkey.log" 2>&1
MONKEY_EXIT=$?
adb exec-out screencap -p > "$OUT/2_after_monkey.png" 2>/dev/null || true

sleep 5
kill "$LOGPID" 2>/dev/null || true

grep -q "// CRASH" "$OUT/monkey.log" && note "monkey को ऐप क्रैश मिला (monkey.log देखें)"
if grep -q "// CRASH" "$OUT/monkey.log"; then
  echo "===== CRASH STACK (from monkey.log) ====="
  grep -m1 -B3 -A40 "// CRASH" "$OUT/monkey.log" | head -80
  echo "===== FATAL lines from logcat ====="
  grep -E "FATAL EXCEPTION|Fatal signal|AndroidRuntime" -A12 "$OUT/logcat.txt" 2>/dev/null | head -60
  echo "===== END CRASH ====="
fi
# ANR: monkey पूरे फ़ोन के ANR गिनता है (SystemUI, launcher, Google ऐप भी)। इसलिए प्रोसेस का नाम देखते हैं:
# ZEB का ANR = फ़ेल, किसी और का = सिर्फ़ चेतावनी (ऐप की गलती नहीं)।
grep "// NOT RESPONDING" "$OUT/monkey.log" > "$OUT/anr_processes.txt" 2>/dev/null || true
if [ -s "$OUT/anr_processes.txt" ]; then
  if grep -q "NOT RESPONDING: $PKG" "$OUT/anr_processes.txt"; then
    note "ZEB ऐप अटक गई (ANR): $(grep -m1 "NOT RESPONDING: $PKG" "$OUT/anr_processes.txt")"
  else
    echo "WARNING: ANR किसी और प्रोसेस में आया (ZEB में नहीं): $(sort -u "$OUT/anr_processes.txt" | head -3 | tr '\n' ' ')"
    ANR_WARN="$(sort -u "$OUT/anr_processes.txt" | head -3 | tr '\n' ' ')"
  fi
fi
[ "$MONKEY_EXIT" -ne 0 ] && ! grep -q "// CRASH\|// NOT RESPONDING" "$OUT/monkey.log" && note "monkey बीच में रुका (exit $MONKEY_EXIT): $(tail -2 "$OUT/monkey.log" | tr '\n' ' ')"
grep -E "FATAL EXCEPTION|ANR in $PKG|Fatal signal|signal 11 \(SIGSEGV\)" "$OUT/logcat.txt" | grep -v "^--" > "$OUT/crash_lines.txt" || true
if [ -s "$OUT/crash_lines.txt" ] && grep -q "$PKG" "$OUT/logcat.txt"; then
  # only count lines that belong to our app
  if grep -E "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$OUT/logcat.txt" | grep -q "$PKG"; then
    note "log में ऐप का क्रैश/ANR मिला (crash_lines.txt, logcat.txt देखें)"
  fi
fi

{
  echo "## ${LABEL} — Android ${REL} (API ${SDK})"
  echo
  echo "फोन: ${MODEL} | ${MEM} | ${EVENTS} random tap/swipe"
  echo
  [ -n "${ANR_WARN:-}" ] && echo "⚠️ चेतावनी: ANR दूसरे प्रोसेस में आया (ZEB का नहीं): ${ANR_WARN}" && echo
  if [ "$fail" = "0" ]; then
    echo "**RESULT: ✅ PASSED** — ऐप खुली, ${EVENTS} टैप/स्वाइप के बाद भी न क्रैश हुई न अटकी."
  else
    echo "**RESULT: ❌ PROBLEM FOUND**"
    for p in "${problems[@]}"; do echo "- $p"; done
    echo
    echo '```'; head -20 "$OUT/crash_lines.txt"; tail -8 "$OUT/monkey.log"; echo '```'
  fi
  echo
  echo "स्क्रीनशॉट और पूरा log: Artifacts में **emulator-${LABEL}** download करें."
} | tee "$OUT/summary.md" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"

exit "$fail"
