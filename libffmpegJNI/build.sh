#!/usr/bin/env bash
# Rebuilds libffmpegJNI.so exactly as it ships in YancoTV for Android.
#
#   ./build.sh <path to Android NDK r26d> [output dir]
#
# Needs: bash, make, cmake (3.22 or newer), tar, and the NDK r26d (26.3.11579264).
# Works on Linux x86_64 and macOS. Everything else comes from this directory.
# See ../README.md for what this file is and where it ships.
set -euo pipefail

NDK="${1:?usage: build.sh <ndk r26d dir> [out dir]}"
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$(mkdir -p "${2:-$HERE/out}" && cd "${2:-$HERE/out}" && pwd)"
case "$(uname -s)" in
  Linux) HOST=linux-x86_64 ;;
  Darwin) HOST=darwin-x86_64 ;;
  *) echo "unsupported host" >&2; exit 1 ;;
esac

grep -q "Pkg.Revision = 26.3.11579264" "$NDK/source.properties" || {
  echo "warning: this is not NDK r26d; the output will not match the shipped bytes" >&2
}

# The decoders YancoTV enables (Media3's build_ffmpeg.sh takes them as arguments).
DECODERS=(
  ac3 eac3 mp3 mp3float aac aac_latm alac flac dca truehd mlp opus vorbis
  pcm_alaw pcm_mulaw pcm_s16le pcm_s16be pcm_s24le pcm_s24be
  pcm_s32le pcm_s32be pcm_f32le pcm_f32be
  hevc h264 mpeg2video mpeg4 vp8 vp9
)

WORK="$OUT/work"
rm -rf "$WORK"
mkdir -p "$WORK/main/jni"
cp "$HERE"/media3-1.5.1-jni/{build_ffmpeg.sh,CMakeLists.txt,ffmpeg_jni.cc} "$WORK/main/jni/"
tar xzf "$HERE"/FFmpeg-7cd3450def6a8e8c7aa187755574b909b7e9eabe.tar.gz -C "$WORK/main/jni"
mv "$WORK"/main/jni/FFmpeg-7cd3450def6a8e8c7aa187755574b909b7e9eabe "$WORK/main/jni/ffmpeg"

# 1. FFmpeg as static libraries, with Media3's own script, unmodified (min API 24).
( cd "$WORK/main/jni" && bash ./build_ffmpeg.sh "$WORK/main" "$NDK" "$HOST" 24 "${DECODERS[@]}" ) \
  > "$OUT/ffmpeg-build.log" 2>&1 || { echo "FFmpeg build failed, see $OUT/ffmpeg-build.log" >&2; exit 1; }

# 2. The JNI shim, linked against them, per ABI the app ships; then stripped.
for abi in armeabi-v7a arm64-v8a; do
  B="$WORK/cmake-$abi"
  cmake -S "$WORK/main/jni" -B "$B" \
    -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=$abi -DANDROID_PLATFORM=android-24 \
    -DCMAKE_BUILD_TYPE=Release -G "Unix Makefiles" > "$OUT/jni-$abi.log" 2>&1
  cmake --build "$B" -j4 >> "$OUT/jni-$abi.log" 2>&1
  "$NDK/toolchains/llvm/prebuilt/$HOST/bin/llvm-strip" --strip-unneeded "$B/libffmpegJNI.so"
  mkdir -p "$OUT/$abi"
  cp "$B/libffmpegJNI.so" "$OUT/$abi/libffmpegJNI.so"
done

# The build ID (.note.gnu.build-id, 20 bytes) is a hash taken before stripping, while the debug
# information still holds this build's folder path, so it differs from one folder to the next.
# Every other byte is the same, so the comparison is made with that note removed.
sum256() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -c1-64; }
echo "Built (whole file / without the build ID):"
for abi in arm64-v8a armeabi-v7a; do
  "$NDK/toolchains/llvm/prebuilt/$HOST/bin/llvm-objcopy" --remove-section=.note.gnu.build-id \
    "$OUT/$abi/libffmpegJNI.so" "$WORK/noid-$abi.so"
  echo "$abi  $(sum256 "$OUT/$abi/libffmpegJNI.so")  $(sum256 "$WORK/noid-$abi.so")"
done
echo "Shipped (see SHIPPED.sha256 and ../README.md):"
grep -v '^#' "$HERE/SHIPPED.sha256"
