#!/usr/bin/env bash
# LGPL: the source and the means to rebuild libffmpegJNI.so (ZEB's own FFmpeg audio decoders, where
# FFmpeg is linked statically). Usage: pack_ffmpeg_source.sh OUTPUT.tar.gz
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$(realpath -m "$1")"
BUILD="$ROOT/tool/build_ffmpeg_ext.sh"
COMMIT="$(sed -n 's/^FFMPEG_COMMIT="${FFMPEG_COMMIT:-\([0-9a-f]*\)}".*/\1/p' "$BUILD")"
MEDIA3="$(sed -n 's/^MEDIA3_TAG="${MEDIA3_TAG:-\([0-9.]*\)}".*/\1/p' "$BUILD")"
[ -n "$COMMIT" ] && [ -n "$MEDIA3" ] || { echo "could not read the pins from $BUILD" >&2; exit 1; }
T="$(mktemp -d)"; K="$T/ffmpeg-relink-kit"
mkdir -p "$K"
git init -q "$T/ff"
git -C "$T/ff" fetch -q --depth 1 https://github.com/FFmpeg/FFmpeg.git "$COMMIT"
git -C "$T/ff" archive --format=tar --prefix=ffmpeg/ FETCH_HEAD | tar -C "$K" -xf -
git clone --quiet --depth 1 --branch "$MEDIA3" https://github.com/androidx/media.git "$T/media"
cp -r "$T/media/libraries/decoder_ffmpeg" "$K/media3_decoder_ffmpeg"
cp "$T/media/LICENSE" "$K/media3_LICENSE"
cp "$BUILD" "$K/build_ffmpeg_ext.sh"
cp -r "$ROOT/tool/ffmpeg_module" "$K/ffmpeg_module"
cat > "$K/README.txt" <<INFO
FFmpeg commit: $COMMIT (LGPL-2.1-or-later; configured with --disable-gpl --disable-nonfree)
Media3 decoder_ffmpeg: $MEDIA3 (Apache-2.0)
To rebuild with a changed FFmpeg: follow build_ffmpeg_ext.sh (it lists every configure option),
using the ffmpeg/ folder here, then build the Gradle module in ffmpeg_module/. This gives a new
libffmpegJNI.so that can replace the one inside the app package.
INFO
tar -C "$T" -czf "$OUT" ffmpeg-relink-kit
rm -rf "$T"
echo "wrote $OUT"
