#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
case "$(uname -s):$(uname -m)" in
  Darwin:arm64) lib=libdesqueeze.dylib ;;
  Linux:x86_64) lib=libdesqueeze.so ;;
  *) echo 'This candidate supports Apple Silicon macOS and Linux x64 only.' >&2; exit 2 ;;
esac
python="${ODS_DESKTOP_PYTHON:-python3}"
for cmd in "$python" ffmpeg ffprobe; do command -v "$cmd" >/dev/null || { echo "Missing runtime: $cmd" >&2; exit 1; }; done
"$python" -c 'import PIL' || { echo 'Install Pillow in your selected Python environment.' >&2; exit 1; }
export ODS_DESKTOP_LIBRARY="$root/$lib"
export ODS_DESKTOP_HOST="$root/media_host.py"
export ODS_DESKTOP_PYTHON="$(command -v "$python")"
if [[ "$lib" == libdesqueeze.so ]]; then
  # System installation of the official v29 wgpu-native dynamic runtime is required.
  # Linux GPU display remains a manual runtime gate.
  if ! ldd "$root/ods-native" | grep -q 'libwgpu_native.so'; then
    echo "Warning: renderer dependency not detected; native window is unverified." >&2
  fi
  if ldd "$root/ods-native" | grep -q 'not found'; then
    echo 'Missing Linux graphical/runtime libraries. See BLOOD_NATIVE.md.' >&2; exit 2
  fi
fi
exec "$root/ods-native"
