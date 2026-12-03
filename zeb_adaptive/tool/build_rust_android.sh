#!/usr/bin/env bash
# Builds the Rust brain (libzeb_brain.so) for every Android CPU type with cargo-ndk, then checks the
# result (exported functions, 16 KB page alignment). Used by CI and by the main app build.
#
#   bash zeb_adaptive/tool/build_rust_android.sh                       # all 4 CPU types -> zeb_adaptive/rust/jniLibs
#   bash zeb_adaptive/tool/build_rust_android.sh /path/to/jniLibs      # custom output (e.g. android/app/src/main/jniLibs)
#   ZEB_ABIS="arm64-v8a armeabi-v7a" bash ...                          # only some CPU types
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$HERE/rust/jniLibs}"
ABIS="${ZEB_ABIS:-arm64-v8a armeabi-v7a x86_64 x86}"

export ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-${ANDROID_NDK_LATEST_HOME:-${ANDROID_NDK_ROOT:-}}}"
if [ -z "${ANDROID_NDK_HOME}" ] || [ ! -d "${ANDROID_NDK_HOME}" ]; then
  echo "ERROR: Android NDK not found. Set ANDROID_NDK_HOME." >&2
  exit 1
fi

# 16 KB page alignment on every target (needed by Android 15+ on 64-bit; harmless elsewhere)
export RUSTFLAGS="${RUSTFLAGS:-} -C link-arg=-Wl,-z,max-page-size=16384"

declare -A TRIPLE=( [arm64-v8a]=aarch64-linux-android [armeabi-v7a]=armv7-linux-androideabi [x86_64]=x86_64-linux-android [x86]=i686-linux-android )
for abi in $ABIS; do rustup target add "${TRIPLE[$abi]}" >/dev/null; done

if ! command -v cargo-ndk >/dev/null 2>&1; then
  cargo install cargo-ndk --locked
fi

TARGETS=""
for abi in $ABIS; do TARGETS="$TARGETS -t $abi"; done

mkdir -p "$OUT"
( cd "$HERE/rust" && cargo ndk $TARGETS -o "$OUT" build --release --lib )

python3 "$HERE/tool/check_elf.py" "$OUT"
echo "Rust brain built for: $ABIS  ->  $OUT"
