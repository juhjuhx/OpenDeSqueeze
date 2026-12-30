#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ndk="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
test -d "$ndk/toolchains/llvm/prebuilt" || { echo 'Set ANDROID_NDK_HOME' >&2; exit 1; }
host="$(find "$ndk/toolchains/llvm/prebuilt" -mindepth 1 -maxdepth 1 -type d | head -1)"
cc="$host/bin/aarch64-linux-android26-clang"
test -x "$cc"
out=app/build/generated/bloodJni/arm64-v8a
mkdir -p "$out"
cp blood-core/out/android/libdesqueeze.so "$out/"
"$cc" -shared -fPIC -Wl,--no-undefined -Wl,-z,max-page-size=16384 -Wl,-soname,libdesqueeze_jni.so \
  -o "$out/libdesqueeze_jni.so" blood-core/bridge/android/desqueeze_jni.c \
  -L"$out" -ldesqueeze
"$host/bin/llvm-readelf" -d "$out/libdesqueeze_jni.so" | grep 'libdesqueeze.so'
# The pixel bridge is available only when the new Blood media core is present.
# Required release builds fail closed rather than silently falling back.
rm -f "$out/libods_pixels_jni.so"
core_symbols="$("$host/bin/llvm-nm" -D --defined-only "$out/libdesqueeze.so")"
if grep -E "[[:space:]]ods_resample_u8$" <<< "$core_symbols"; then
  "$cc" -shared -fPIC -Wl,--no-undefined -Wl,-z,max-page-size=16384 -Wl,-soname,libods_pixels_jni.so \
    -o "$out/libods_pixels_jni.so" app/src/bloodUi/native/pixel_bridge.c \
    -L"$out" -ldesqueeze -ljnigraphics
  "$host/bin/llvm-readelf" -d "$out/libods_pixels_jni.so" | grep 'libdesqueeze.so'
  "$host/bin/llvm-nm" -D --defined-only "$out/libods_pixels_jni.so" | grep 'Java_io_opendesqueeze_media_NativePixelResampler_nativeScale'
else
  echo 'Blood pixel ABI absent; compatibility APK only.'
  [[ "${ODS_REQUIRE_BLOOD_PIXELS:-0}" != 1 ]] || exit 1
fi
# A 16 KiB-ready ELF must have all PT_LOAD alignments >= 0x4000.
# Blood's own linker controls the core library alignment independently.
page_failure=0
for lib in "$out/"*.so; do
  loads="$("$host/bin/llvm-readelf" -lW "$lib" | awk '$1 == "LOAD" {print $NF}')"
  [[ -n "$loads" ]] || { echo "No PT_LOAD entries in $lib" >&2; exit 1; }
  for align in $loads; do
    echo "PT_LOAD alignment: $lib $align"
    if [[ ! "$align" =~ ^0[xX][0-9a-fA-F]+$ ]] || (( align < 16384 )); then page_failure=1; fi
  done
done
if (( page_failure )); then
  echo 'WARNING: a native ELF is not 16 KiB page-size aligned; 16 KiB devices are unsupported by this build until corrected.' >&2
  [[ "${ODS_REQUIRE_16K_ANDROID:-0}" != 1 ]] || exit 1
else
  echo 'Native ELF 16 KiB alignment: PASS (runtime still untested)'
fi
