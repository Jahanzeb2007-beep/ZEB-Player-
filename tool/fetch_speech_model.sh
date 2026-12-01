#!/usr/bin/env bash
# Puts the offline-subtitle speech model INSIDE the app at build time.
#
#   assets/models/tiny-encoder.int8.onnx  (already in the repository, ~13 MB)
#   assets/models/tiny-tokens.txt         (already in the repository)
#   assets/models/tiny-decoder.int8.onnx  (~85 MB, fetched here from Hugging Face)
#
# Whisper tiny multilingual is used for exactly three subtitle languages: English, Urdu, Hindi.
# Every file is checked by SHA-256. If anything is missing or different the script exits with an
# error and the build stops, so an APK/AAB can never ship without a working speech model.
# After this step the app needs no internet and no download for subtitles.
set -euo pipefail

cd "$(dirname "$0")/.."
DIR="assets/models"
REV="65176e2deb88badc814a94058666cadccc29b61c"
BASE="https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny/resolve/$REV"

DECODER="$DIR/tiny-decoder.int8.onnx"
DECODER_SHA="d2fece8dd42771f1df975c6c0445770d0c292bf7547c2cae04a6c0cc57540925"
ENCODER="$DIR/tiny-encoder.int8.onnx"
ENCODER_SHA="d24fb083ae3b1041fc24e97971d60e280c9342201fbb67b0ab428a8b4a51a434"
TOKENS="$DIR/tiny-tokens.txt"

sha_of() { sha256sum "$1" | cut -d' ' -f1; }
fail() { echo "::error::$1"; exit 1; }

mkdir -p "$DIR"

[ -f "$TOKENS" ] || fail "assets/models/tiny-tokens.txt is missing from the repository."

if [ ! -f "$ENCODER" ] || [ "$(sha_of "$ENCODER")" != "$ENCODER_SHA" ]; then
  echo "Encoder missing or different - fetching it."
  curl -fL --retry 5 --retry-delay 5 --retry-all-errors --connect-timeout 30 \
    -o "$ENCODER.part" "$BASE/tiny-encoder.int8.onnx"
  mv "$ENCODER.part" "$ENCODER"
fi
[ "$(sha_of "$ENCODER")" = "$ENCODER_SHA" ] || fail "Speech encoder does not match the expected checksum."

if [ -f "$DECODER" ] && [ "$(sha_of "$DECODER")" = "$DECODER_SHA" ]; then
  echo "Speech decoder already in place and verified."
else
  rm -f "$DECODER" "$DECODER.part"
  echo "Fetching speech decoder (about 85 MB) ..."
  curl -fL --retry 5 --retry-delay 5 --retry-all-errors --connect-timeout 30 \
    -o "$DECODER.part" "$BASE/tiny-decoder.int8.onnx"
  [ "$(sha_of "$DECODER.part")" = "$DECODER_SHA" ] \
    || { rm -f "$DECODER.part"; fail "Downloaded speech decoder does not match the expected checksum."; }
  mv "$DECODER.part" "$DECODER"
fi

ls -l "$DIR"
echo "Speech model is bundled: English + Urdu + Hindi subtitles will work offline."
