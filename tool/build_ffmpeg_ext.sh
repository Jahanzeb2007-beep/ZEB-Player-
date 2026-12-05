#!/usr/bin/env bash
# Builds ZEB's OWN FFmpeg audio decoders (AC3, E-AC3, DTS, TrueHD, ...) as an
# Android library module in third_party/zebffmpeg. Runs in GitHub Actions.
#
# LICENSE GUARD: FFmpeg is built WITHOUT --enable-gpl and WITHOUT --enable-nonfree,
# i.e. LGPL only, and the script aborts if the generated config says otherwise.
# Never add --enable-gpl / --enable-nonfree / x264 / x265 here: that would force
# the app's source code to be published.
#
# If anything fails, third_party/zebffmpeg is removed and the app builds without it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MEDIA3_TAG="${MEDIA3_TAG:-1.8.0}"        # must equal MEDIA3 in tool/prepare_android.py
FFMPEG_COMMIT="${FFMPEG_COMMIT:-573f2b81ebd97da81def2ba762e81b0328547004}"   # release/6.0, pinned (LGPL source must match)
MIN_API=21
OUT="$ROOT/third_party/zebffmpeg"
WORK="${RUNNER_TEMP:-/tmp}/zebff"
HOST="linux-x86_64"
DECODERS=(aac mp3 ac3 eac3 truehd mlp dca vorbis opus flac alac amrnb amrwb pcm_mulaw pcm_alaw)

trap 'echo "::warning::Own FFmpeg decoders could not be built; the app will build without them."; rm -rf "$OUT"' ERR

rm -rf "$OUT" "$WORK"
mkdir -p "$OUT/src" "$WORK"

# ---- NDK r26b (the version the Media3 FFmpeg build script is tested with) ----
NDK=""
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [ -n "$SDK" ] && [ -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" --install "ndk;26.1.10909125" "cmake;3.22.1" >/dev/null || true
  [ -d "$SDK/ndk/26.1.10909125" ] && NDK="$SDK/ndk/26.1.10909125"
fi
NDK="${NDK:-${ANDROID_NDK_LATEST_HOME:-${ANDROID_NDK_HOME:-}}}"
[ -d "$NDK" ] || { echo "No Android NDK found"; exit 1; }
echo "Using NDK: $NDK"
TC="$NDK/toolchains/llvm/prebuilt/$HOST/bin"
[ -d "$TC" ] || { echo "NDK toolchain missing: $TC"; exit 1; }

# ---- Media3's own FFmpeg extension sources (Apache-2.0) ----
git clone --quiet --depth 1 --branch "$MEDIA3_TAG" https://github.com/androidx/media.git "$WORK/media"
cp -r "$WORK/media/libraries/decoder_ffmpeg/src/main" "$OUT/src/main"
cp "$WORK/media/libraries/decoder_ffmpeg/proguard-rules.txt" "$OUT/proguard-rules.txt"
cp "$ROOT/tool/ffmpeg_module/build.gradle.kts" "$OUT/build.gradle.kts"
# AGP 8 wants the namespace in build.gradle.kts, not in the manifest.
cat > "$OUT/src/main/AndroidManifest.xml" <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" />
XML

# ---- FFmpeg itself (LGPL) ----
git init --quiet "$OUT/src/main/jni/ffmpeg"
git -C "$OUT/src/main/jni/ffmpeg" fetch --quiet --depth 1 https://github.com/FFmpeg/FFmpeg.git "$FFMPEG_COMMIT"
git -C "$OUT/src/main/jni/ffmpeg" checkout --quiet --detach FETCH_HEAD
cd "$OUT/src/main/jni/ffmpeg"

COMMON=(
  --target-os=android --enable-static --disable-shared --disable-doc --disable-programs
  --disable-everything --disable-avdevice --disable-avformat --disable-swscale
  --disable-postproc --disable-avfilter --disable-symver --enable-swresample
  --extra-ldexeflags=-pie --disable-v4l2-m2m --disable-vulkan
  --disable-gpl --disable-nonfree
)
for d in "${DECODERS[@]}"; do COMMON+=("--enable-decoder=$d"); done

build_abi() {
  local abi="$1"; shift
  ./configure --libdir="android-libs/$abi" "$@" \
    --nm="$TC/llvm-nm" --ar="$TC/llvm-ar" --ranlib="$TC/llvm-ranlib" --strip="$TC/llvm-strip" \
    "${COMMON[@]}"
  # License guard: abort when GPL or non-free code is switched on.
  grep -q "#define CONFIG_GPL 0" config.h     || { echo "FFmpeg GPL is ON - refusing to build"; exit 1; }
  grep -q "#define CONFIG_NONFREE 0" config.h || { echo "FFmpeg NONFREE is ON - refusing to build"; exit 1; }
  make -j"$(nproc)"
  make install-libs
  make clean
}

build_abi armeabi-v7a \
  --arch=arm --cpu=armv7-a \
  --cross-prefix="$TC/armv7a-linux-androideabi${MIN_API}-" \
  --extra-cflags="-march=armv7-a -mfloat-abi=softfp" \
  --extra-ldflags="-Wl,--fix-cortex-a8"

build_abi arm64-v8a \
  --arch=aarch64 --cpu=armv8-a \
  --cross-prefix="$TC/aarch64-linux-android${MIN_API}-"

rm -rf .git
for abi in armeabi-v7a arm64-v8a; do
  for lib in avutil swresample avcodec; do
    [ -f "android-libs/$abi/lib$lib.a" ] || { echo "missing lib$lib.a for $abi"; exit 1; }
  done
done

# Record exactly what was built (for the licence notice screen / audit).
cat > "$OUT/BUILDINFO.txt" <<INFO
FFmpeg commit: $FFMPEG_COMMIT   (LGPL, --disable-gpl --disable-nonfree)
Media3 extension: $MEDIA3_TAG   (Apache-2.0)
Decoders: ${DECODERS[*]}
INFO
touch "$OUT/READY"
trap - ERR
echo "ZEB FFmpeg decoders built OK."
