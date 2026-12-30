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
"$cc" -shared -fPIC -Wl,--no-undefined -Wl,-soname,libdesqueeze_jni.so \
  -o "$out/libdesqueeze_jni.so" blood-core/bridge/android/desqueeze_jni.c \
  -L"$out" -ldesqueeze
"$host/bin/llvm-readelf" -d "$out/libdesqueeze_jni.so" | grep 'libdesqueeze.so'
