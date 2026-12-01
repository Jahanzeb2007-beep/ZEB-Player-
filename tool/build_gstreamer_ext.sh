#!/usr/bin/env bash
# Builds ZEB's GStreamer engine as a Gradle library module in third_party/zebgst.
# Runs in GitHub Actions (needs internet for the official GStreamer Android SDK).
#
# What it does
#   1. downloads the universal GStreamer Android SDK (official, LGPL) and checks its checksum
#   2. checks that the FFmpeg inside it (gst-libav) is LGPL-only; otherwise libav is left out
#   3. runs ndk-build (native/gstreamer/jni) for armeabi-v7a + arm64-v8a, 16 KB aligned
#   4. packs libs + generated Java + assets as the module third_party/zebgst  (+ READY file)
#
# SAFE BY DESIGN: if anything fails, third_party/zebgst is removed, a warning is printed and the
# script exits 0. The app then builds WITHOUT the gstreamer engine and Auto never offers it.
# Set ZEB_GST_REQUIRED=1 to make a failure stop the build instead.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/third_party/zebgst"
WORK="${RUNNER_TEMP:-/tmp}/zebgst"
SDK_DIR="$WORK/sdk"
BUILD="$WORK/ndkbuild"
LOG="$WORK/build.log"
VERSIONS="${GST_VERSIONS:-1.26.11 1.26.10 1.26.9 1.26.8 1.26.7 1.26.6 1.26.5 1.26.4 1.26.3 1.26.2 1.26.1 1.26.0}"   # tried in this order (1.26 = API 21, keeps minSdk 21; 1.24 was removed from the server)
NDK_VER="${ZEB_GST_NDK:-27.0.12077973}"
ABIS="armeabi-v7a arm64-v8a"

mkdir -p "$WORK"
: > "$LOG"

summary() {
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "$1" >> "$GITHUB_STEP_SUMMARY"
  return 0
}

give_up() {
  echo "::warning title=ZEB GStreamer::$1 - the app is built WITHOUT the gstreamer engine."
  summary "### GStreamer engine: NOT included
$1"
  echo "---- last 60 log lines ----"; tail -n 60 "$LOG" 2>/dev/null || true
  rm -rf "$OUT"
  if [ "${ZEB_GST_REQUIRED:-0}" = "1" ]; then exit 1; fi
  exit 0
}

rm -rf "$OUT" "$BUILD"
mkdir -p "$BUILD"

# ---- NDK ---------------------------------------------------------------
NDK=""
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [ -n "$SDK" ] && [ -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" --install "ndk;$NDK_VER" >>"$LOG" 2>&1 || true
  [ -d "$SDK/ndk/$NDK_VER" ] && NDK="$SDK/ndk/$NDK_VER"
fi
NDK="${NDK:-${ANDROID_NDK_LATEST_HOME:-${ANDROID_NDK_HOME:-}}}"
[ -x "$NDK/ndk-build" ] || give_up "No Android NDK (ndk-build) found"
echo "Using NDK: $NDK"
command -v pkg-config >/dev/null || sudo apt-get install -y -qq pkg-config >>"$LOG" 2>&1 || true
command -v pkg-config >/dev/null || give_up "pkg-config is missing (ndk-build integration needs it)"

# ---- SDK download ------------------------------------------------------
GST_ROOT=""
for V in $VERSIONS; do
  F="gstreamer-1.0-android-universal-$V.tar.xz"
  URL="https://gstreamer.freedesktop.org/data/pkg/android/$V/$F"
  echo "Downloading GStreamer Android SDK $V ..."
  rm -rf "$SDK_DIR"; mkdir -p "$SDK_DIR"
  OKDL=0
  for BASE in "https://gstreamer.freedesktop.org/data/pkg/android/$V" "https://origin.gstreamer.freedesktop.org/data/pkg/android/$V"; do
    URL="$BASE/$F"
    CODE="$(curl -sL -A 'Mozilla/5.0 (X11; Linux x86_64) ZEB-CI' --retry 4 --retry-delay 5 --connect-timeout 30 \
            -o "$WORK/$F" -w '%{http_code}' "$URL" 2>>"$LOG")" || CODE="curl-error"
    echo "  $URL -> HTTP $CODE"
    if [ "$CODE" = "200" ] && [ -s "$WORK/$F" ]; then OKDL=1; break; fi
    rm -f "$WORK/$F"
  done
  if [ "$OKDL" != "1" ]; then
    echo "  not available: $V"; continue
  fi
  if curl -fsL --connect-timeout 30 -o "$WORK/$F.sha256sum" "$URL.sha256sum" 2>>"$LOG"; then
    WANT="$(awk '{print $1}' "$WORK/$F.sha256sum" | head -1)"
    HAVE="$(sha256sum "$WORK/$F" | awk '{print $1}')"
    if [ -n "$WANT" ] && [ "$WANT" != "$HAVE" ]; then
      echo "  checksum mismatch for $V"; rm -f "$WORK/$F"; continue
    fi
    echo "  checksum OK"
  else
    echo "::warning::No checksum file for GStreamer $V; continuing without verification."
  fi
  # Only the two ABIs we ship (saves ~2 GB of runner disk).
  tar -xJf "$WORK/$F" -C "$SDK_DIR" --wildcards '*arm64/*' '*armv7/*' >>"$LOG" 2>&1
  rm -f "$WORK/$F"
  NB="$(find "$SDK_DIR" -maxdepth 6 -type d -path '*/arm64/share/gst-android/ndk-build' | head -1)"
  if [ -n "$NB" ]; then GST_ROOT="${NB%/arm64/share/gst-android/ndk-build}"; GST_VER="$V"; break; fi
  echo "  unexpected SDK layout in $V"
done
[ -n "$GST_ROOT" ] || give_up "Could not download a usable GStreamer Android SDK (tried: $VERSIONS)"
[ -d "$GST_ROOT/armv7/share/gst-android/ndk-build" ] || give_up "SDK has no armv7 part"
echo "GStreamer SDK $GST_VER at $GST_ROOT"

# ---- licence guard: FFmpeg (gst-libav) must be LGPL-only ---------------------
LIBAV=on
for abi in arm64 armv7; do
  AV="$GST_ROOT/$abi/lib/libavutil.a"
  if [ -f "$AV" ]; then
    LIC="$(grep -a -o -E 'L?GPL version [0-9.]+ or later|nonfree and unredistributable' "$AV" | sort -u | tr '\n' ';')"
    echo "libavutil ($abi) licence string: $LIC"
    if echo "$LIC" | grep -q -E '(^|;)GPL|nonfree'; then LIBAV=off; fi
    echo "$LIC" | grep -q 'LGPL' || LIBAV=off
  else
    LIBAV=off
  fi
done
echo "gst-libav (FFmpeg decoders): $LIBAV"
[ "$LIBAV" = "off" ] && echo "::warning::gst-libav left out (FFmpeg in the SDK is not confirmed LGPL-only)."

# ---- ndk-build ----------------------------------------------------------
cp -r "$ROOT/native/gstreamer/jni" "$BUILD/jni"
mkdir -p "$OUT/src/main/jniLibs" "$OUT/src/main/java" "$OUT/src/main/assets"
cd "$BUILD"
echo "Running ndk-build (this takes a few minutes) ..."
if ! "$NDK/ndk-build" -j"$(nproc)" \
      NDK_PROJECT_PATH="$BUILD" \
      NDK_APPLICATION_MK="$BUILD/jni/Application.mk" \
      NDK_LIBS_OUT="$OUT/src/main/jniLibs" \
      NDK_OUT="$BUILD/obj" \
      GSTREAMER_ROOT_ANDROID="$GST_ROOT" \
      GSTREAMER_JAVA_SRC_DIR="$OUT/src/main/java" \
      GSTREAMER_ASSETS_DIR="$OUT/src/main/assets" \
      ZEB_GST_LIBAV="$LIBAV" >>"$LOG" 2>&1; then
  give_up "ndk-build failed (see the log lines above)"
fi
grep -h "ZEB GStreamer (" "$LOG" || true

# ---- check results ------------------------------------------------------
for abi in $ABIS; do
  for lib in libzebgst.so libgstreamer_android.so libc++_shared.so; do
    [ -f "$OUT/src/main/jniLibs/$abi/$lib" ] || give_up "missing $lib for $abi after the build"
  done
done
[ -f "$OUT/src/main/java/org/freedesktop/gstreamer/GStreamer.java" ] || give_up "GStreamer.java was not generated"

# 16 KB page size: our two libraries must be aligned (64-bit ABI). libc++ only warns.
if ! python3 - "$ROOT/tool" "$OUT/src/main/jniLibs/arm64-v8a" <<'PY'
import sys, pathlib
sys.path.insert(0, sys.argv[1])
import check_16kb
bad = []
for name in ("libzebgst.so", "libgstreamer_android.so", "libc++_shared.so"):
    data = pathlib.Path(sys.argv[2], name).read_bytes()
    al = check_16kb.load_alignments(data)
    ok = bool(al) and min(al) >= check_16kb.ALIGN_REQUIRED
    print(f"16 KB check {name}: {'OK' if ok else 'NOT ALIGNED'}")
    if not ok:
        bad.append(name)
if "libzebgst.so" in bad or "libgstreamer_android.so" in bad:
    sys.exit(1)
if bad:
    print("::warning::libc++_shared.so is not 16 KB aligned (NDK issue); update the NDK.")
PY
then
  give_up "native libraries are not 16 KB page-size aligned"
fi

# ---- module files -------------------------------------------------------
cp "$ROOT/native/gstreamer/module/build.gradle.kts" "$OUT/build.gradle.kts"
cp "$ROOT/native/gstreamer/module/proguard-rules.txt" "$OUT/proguard-rules.txt"
cp "$ROOT/native/gstreamer/module/AndroidManifest.xml" "$OUT/src/main/AndroidManifest.xml"
cat > "$OUT/BUILDINFO.txt" <<INFO
GStreamer Android SDK: $GST_VER  (LGPL-2.1+, https://gstreamer.freedesktop.org)
gst-libav (FFmpeg decoders): $LIBAV
NDK: $NDK_VER   ABIs: $ABIS   16 KB aligned
INFO
SIZE="$(du -sh "$OUT/src/main/jniLibs" | cut -f1)"
summary "### GStreamer engine: included
SDK $GST_VER, gst-libav: $LIBAV, native libraries: $SIZE"
touch "$OUT/READY"
rm -rf "$SDK_DIR" "$BUILD/obj"
echo "ZEB GStreamer engine built OK ($SIZE of native libraries)."
