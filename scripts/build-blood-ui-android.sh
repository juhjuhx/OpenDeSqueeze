#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$(pwd)"
pin=5e39bf1df33b6f948a10ad29dc8060682bf0233d # Blood v0.0.26
test -f blood-ui/package.blood || { echo 'Shared blood-ui package is required; integrate its PR first.' >&2; exit 1; }
command -v blood >/dev/null || { echo 'Blood 0.0.26 required' >&2; exit 1; }
ndk="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
test -d "$ndk/toolchains/llvm/prebuilt" || { echo 'Set ANDROID_NDK_HOME' >&2; exit 1; }
host="$(find "$ndk/toolchains/llvm/prebuilt" -mindepth 1 -maxdepth 1 -type d | head -1)"
export ANDROID_NDK_HOME="$ndk"
export BLOOD_TOOLCHAIN=0.0.26
stage="$root/app/build/bloodUiStage"
generated="$root/app/build/generated"
rm -rf "$stage" "$generated/bloodUiJava" "$generated/bloodUiJni" "$generated/bloodUiAssets"
mkdir -p "$stage/android" "$stage/upstream" "$generated/bloodUiJava" "$generated/bloodUiJni/arm64-v8a" "$generated/bloodUiAssets/licenses"
curl -fsSL "https://github.com/anomalyco/blood/archive/$pin.tar.gz" -o "$stage/blood.tar.gz"
tar -xzf "$stage/blood.tar.gz" -C "$stage/upstream" --strip-components=1
up="$stage/upstream"
test -f "$up/pkg/ui/android/AndroidApp.h"
cp -R "$root/app/src/bloodUi/native/." "$stage/android/"
cp -R "$root/blood-ui" "$stage/blood-ui"
# .Path dependencies must be workspace members in Blood 0.0.26.
printf '%s\n' 'Workspace { toolchain: "0.0.26", members: ["android", "blood-ui"] }' > "$stage/workspace.blood"
# Toolchain pins are root-only in Blood. Preserve the exact pin at the staged root.
if grep -q '^[[:space:]]*toolchain:' "$stage/blood-ui/package.blood"; then
  grep -Eq '^[[:space:]]*toolchain:[[:space:]]*"0[.]0[.]26"[[:space:]]*
mkdir -p "$stage/android/android" "$stage/android/mac"
cp "$up/pkg/ui/android/AndroidApp.h" "$stage/android/android/"
cp -R "$up/pkg/ui/android/host" "$stage/android/android/"
for header in ui_host_abi.h ui_host_abi_gen.h ui_clips.h ui_icons.h; do
  cp "$up/pkg/ui/$header" "$stage/android/"
done
cp "$up/pkg/ui/mac/ui_types.h" "$stage/android/mac/"
cp -R "$up/pkg/ui/android/java/." "$generated/bloodUiJava/"
cp "$up/LICENSE" "$generated/bloodUiAssets/licenses/Blood-MIT.txt"
(
  cd "$stage/android"
  blood pkg lock
  blood build ods_android.main --target android-arm64 --emit cdylib -o "$generated/bloodUiJni/arm64-v8a/libods_android.so"
)
lib="$generated/bloodUiJni/arm64-v8a/libods_android.so"
test -s "$lib"
symbols="$("$host/bin/llvm-nm" -D --defined-only "$lib")"
for symbol in JNI_OnLoad blood_android_open blood_android_close blood_android_event blood_android_snapshot; do
  grep -E "[[:space:]]$symbol\$" <<< "$symbols" || { echo "Missing Blood UI export: $symbol" >&2; exit 1; }
done
loads="$("$host/bin/llvm-readelf" -lW "$lib" | awk '$1 == "LOAD" {print $NF}')"
test -n "$loads"
for align in $loads; do
  echo "Blood UI ELF PT_LOAD $align"
  [[ "$align" =~ ^0[xX][0-9a-fA-F]+$ ]] && (( align >= 16384 )) || { echo 'Blood UI ELF not 16 KiB aligned' >&2; exit 1; }
done
echo "Blood native UI library compiled and verified: $lib"
 "$stage/blood-ui/package.blood" || { echo 'Unexpected shared UI toolchain pin' >&2; exit 1; }
  sed '/^[[:space:]]*toolchain:/d' "$stage/blood-ui/package.blood" > "$stage/blood-ui/package.blood.tmp"
  mv "$stage/blood-ui/package.blood.tmp" "$stage/blood-ui/package.blood"
fi
mkdir -p "$stage/android/android" "$stage/android/mac"
cp "$up/pkg/ui/android/AndroidApp.h" "$stage/android/android/"
cp -R "$up/pkg/ui/android/host" "$stage/android/android/"
for header in ui_host_abi.h ui_host_abi_gen.h ui_clips.h ui_icons.h; do
  cp "$up/pkg/ui/$header" "$stage/android/"
done
cp "$up/pkg/ui/mac/ui_types.h" "$stage/android/mac/"
cp -R "$up/pkg/ui/android/java/." "$generated/bloodUiJava/"
cp "$up/LICENSE" "$generated/bloodUiAssets/licenses/Blood-MIT.txt"
(
  cd "$stage/android"
  blood pkg lock
  blood build ods_android.main --target android-arm64 --emit cdylib -o "$generated/bloodUiJni/arm64-v8a/libods_android.so"
)
lib="$generated/bloodUiJni/arm64-v8a/libods_android.so"
test -s "$lib"
symbols="$("$host/bin/llvm-nm" -D --defined-only "$lib")"
for symbol in JNI_OnLoad blood_android_open blood_android_close blood_android_event blood_android_snapshot; do
  grep -E "[[:space:]]$symbol\$" <<< "$symbols" || { echo "Missing Blood UI export: $symbol" >&2; exit 1; }
done
loads="$("$host/bin/llvm-readelf" -lW "$lib" | awk '$1 == "LOAD" {print $NF}')"
test -n "$loads"
for align in $loads; do
  echo "Blood UI ELF PT_LOAD $align"
  [[ "$align" =~ ^0[xX][0-9a-fA-F]+$ ]] && (( align >= 16384 )) || { echo 'Blood UI ELF not 16 KiB aligned' >&2; exit 1; }
done
echo "Blood native UI library compiled and verified: $lib"
