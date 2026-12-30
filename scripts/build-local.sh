#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
target="${1:-android}"
case "$target" in
web)
  command -v node >/dev/null || { echo 'Node.js 22 is required' >&2; exit 1; }
  command -v python3 >/dev/null || { echo 'Python 3 is required' >&2; exit 1; }
  node scripts/check-web.mjs
  mkdir -p dist
  python3 - <<'PY'
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

files = ['index.html', 'sw.js', 'manifest.webmanifest', 'LICENSE', 'assets/icon.svg']
out = Path('dist/OpenDeSqueeze-Web.zip')
with ZipFile(out, 'w', compression=ZIP_DEFLATED, compresslevel=9) as zipfile:
    for name in files:
        path = Path('web') / name
        if not path.is_file():
            raise SystemExit(f'Missing Web distribution file: {path}')
        zipfile.write(path, name)
with ZipFile(out) as zipfile:
    if zipfile.testzip() is not None:
        raise SystemExit('Web ZIP integrity verification failed')
print(f'Web PWA: {out}')
PY
  ;;
android)
  for cmd in java gradle; do command -v "$cmd" >/dev/null || { echo "Missing $cmd; see BUILDING.md" >&2; exit 1; }; done
  bash scripts/run-host-tests.sh
  bash scripts/verify-source.sh
  if [[ "${ODS_REQUIRE_BLOOD_ANDROID:-0}" == 1 ]]; then
    bash scripts/build-local.sh blood-android
    bash scripts/build-blood-jni-android.sh
  else
    echo "Blood JNI packaging optional; set ODS_REQUIRE_BLOOD_ANDROID=1 to require arm64 core"
    rm -rf app/build/generated/bloodJni
  fi
  gradle :app:assembleDebug --stacktrace
  if [[ "${ODS_REQUIRE_BLOOD_ANDROID:-0}" == 1 ]]; then
    unzip -l app/build/outputs/apk/debug/app-debug.apk | grep 'lib/arm64-v8a/libdesqueeze_jni.so'
    unzip -l app/build/outputs/apk/debug/app-debug.apk | grep 'lib/arm64-v8a/libdesqueeze.so'
    zipalign="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}/build-tools/36.0.0/zipalign"
    if [[ -x "$zipalign" ]] && "$zipalign" -c -P 16 -v 4 app/build/outputs/apk/debug/app-debug.apk; then
      echo 'APK ZIP 16 KiB alignment: PASS (ELF and device checks separate)'
    else
      echo 'WARNING: APK 16 KiB ZIP alignment could not be verified.' >&2
      [[ "${ODS_REQUIRE_16K_ANDROID:-0}" != 1 ]] || exit 1
    fi
  fi
  test -s app/build/outputs/apk/debug/app-debug.apk || { echo "APK missing" >&2; exit 1; }
  aapt="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}/build-tools/36.0.0/aapt"
  if [[ -x "$aapt" ]]; then
    python3 scripts/test-brand-icons.py --apk app/build/outputs/apk/debug/app-debug.apk --aapt "$aapt"
  fi
  echo "APK: app/build/outputs/apk/debug/app-debug.apk"
  ;;
core)
  command -v blood >/dev/null || { echo "Install a compatible Blood compiler; see BUILDING.md" >&2; exit 1; }
  cd blood-core
  blood test
  blood check
  blood lint
  ;;
blood-android)
  command -v blood >/dev/null || { echo 'Blood compiler required' >&2; exit 1; }
  ndk="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
  test -n "$ndk" && test -d "$ndk" || { echo 'Set ANDROID_NDK_HOME to an installed Android NDK' >&2; exit 1; }
  export ANDROID_NDK_HOME="$ndk"
  (cd blood-core && blood test && blood check && blood lint)
  (
    cd blood-core
    mkdir -p out/android
    blood build desqueeze --target android-arm64 --emit cdylib --emit-header out/android/desqueeze.h -o out/android/libdesqueeze.so
    test -s out/android/libdesqueeze.so && test -s out/android/desqueeze.h
  )
  echo 'Android Blood library: blood-core/out/android/libdesqueeze.so'
  ;;
blood-ios)
  test "$(uname -s)" = Darwin || { echo 'Requires macOS + Xcode' >&2; exit 1; }
  command -v xcodebuild >/dev/null || { echo 'Xcode is required' >&2; exit 1; }
  command -v blood >/dev/null || { echo 'Blood compiler required' >&2; exit 1; }
  (cd blood-core && blood test && blood check && blood lint)
  (
    cd blood-core
    mkdir -p out/device out/simulator
    blood build desqueeze --target ios-arm64 --emit staticlib --emit-header out/device/desqueeze.h -o out/device/libdesqueeze.a
    blood build desqueeze --target ios-sim-arm64 --emit staticlib --emit-header out/simulator/desqueeze.h -o out/simulator/libdesqueeze.a
    test -s out/device/libdesqueeze.a && test -s out/simulator/libdesqueeze.a
    rm -rf out/Desqueeze.xcframework
    xcodebuild -create-xcframework -library out/device/libdesqueeze.a -headers out/device -library out/simulator/libdesqueeze.a -headers out/simulator -output out/Desqueeze.xcframework
    test -d out/Desqueeze.xcframework
  )
  echo 'iOS Blood library: blood-core/out/Desqueeze.xcframework'
  ;;
blood-desktop)
  command -v blood >/dev/null || { echo 'Blood compiler is required' >&2; exit 1; }
  case "$(uname -s):$(uname -m)" in
    Linux:x86_64) platform=linux-x64; library=libdesqueeze.so ;;
    Linux:aarch64|Linux:arm64) platform=linux-arm64; library=libdesqueeze.so ;;
    Darwin:arm64) platform=macos-arm64; library=libdesqueeze.dylib ;;
    *) echo 'Supported Blood desktop library hosts: Linux x86-64/ARM64, macOS Apple Silicon. Use PowerShell on Windows.' >&2; exit 1 ;;
  esac
  (
    cd blood-core
    blood test
    blood check
    blood lint
    mkdir -p out/desktop
    blood build desqueeze --target "$platform" --emit cdylib --emit-header out/desktop/desqueeze.h -o "out/desktop/$library"
    test -s "out/desktop/$library" && test -s out/desktop/desqueeze.h
  )
  echo "Blood desktop geometry library: blood-core/out/desktop/$library"
  ;;
blood-wasm)
  command -v blood >/dev/null || { echo 'Blood compiler required' >&2; exit 1; }
  command -v clang >/dev/null || { echo 'Clang with wasm32 support required' >&2; exit 1; }
  command -v wasm-ld >/dev/null || { echo 'wasm-ld required' >&2; exit 1; }
  (
    cd blood-core
    blood test
    blood check
    blood lint
    mkdir -p out/wasm
    blood build desqueeze --target wasm32-unknown --emit cdylib -o out/wasm/desqueeze.wasm
    test -s out/wasm/desqueeze.wasm
  )
  echo 'Blood WebAssembly geometry module: blood-core/out/wasm/desqueeze.wasm'
  ;;
help|-h|--help)
  echo 'Targets: android, web, core, blood-android, blood-ios, blood-desktop, blood-wasm'
  echo 'web: Node.js 22 + Python 3 -> dist/OpenDeSqueeze-Web.zip'
  echo 'android: JDK 17 + Gradle 9.5 + Android SDK 36 -> debug APK'
  echo 'core: Blood geometry checks; blood-android: NDK; blood-ios: macOS/Xcode'
  echo 'blood-desktop: native Blood geometry library (Linux x64/ARM64 or macOS ARM64)'
  echo 'blood-wasm: WebAssembly geometry module (Blood + clang/wasm-ld)'
  echo 'No installable iOS app or native desktop app is built by these commands.'
  ;;
*) echo "Unsupported target: $target; use help" >&2; exit 2;;
esac
