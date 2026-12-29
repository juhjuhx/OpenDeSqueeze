#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
target="${1:-android}"
case "$target" in
android)
  for cmd in java gradle; do command -v "$cmd" >/dev/null || { echo "Missing $cmd; see BUILDING.md" >&2; exit 1; }; done
  bash scripts/run-host-tests.sh
  bash scripts/verify-source.sh
  gradle :app:assembleDebug --stacktrace
  echo "APK: app/build/outputs/apk/debug/app-debug.apk"
  ;;
core)
  command -v blood >/dev/null || { echo "Install a compatible Blood compiler; see BUILDING.md" >&2; exit 1; }
  cd blood-core
  blood test
  blood check
  ;;
*) echo "Unsupported target: $target (available: android, core)" >&2; exit 2;;
esac
