#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
for cmd in blood python3 ffmpeg ffprobe; do command -v "$cmd" >/dev/null || { echo "Missing $cmd" >&2; exit 1; }; done
case "$(uname -s)" in
  Darwin) library=libdesqueeze.dylib ;;
  Linux) library=libdesqueeze.so ;;
  *) echo "Native GUI launcher supports macOS and Linux; Windows requires the documented experimental upstream setup." >&2; exit 2 ;;
esac
bash scripts/build-local.sh blood-desktop
(
  cd desktop/blood-native
  BLOOD_TOOLCHAIN=0.0.26 blood pkg lock
  BLOOD_TOOLCHAIN=0.0.26 blood check
  BLOOD_TOOLCHAIN=0.0.26 blood build ods_desktop.main -o "$root/desktop/ods-native"
)
if [[ "${1:-}" == "--build-only" ]]; then exit 0; fi
python3 -c 'import PIL' || { echo "Install Pillow in the selected Python environment for still-image codecs" >&2; exit 1; }
export ODS_DESKTOP_LIBRARY="$root/blood-core/out/desktop/$library"
export ODS_DESKTOP_HOST="$root/desktop/media_host.py"
export ODS_DESKTOP_PYTHON="$(command -v python3)"
exec "$root/desktop/ods-native"
