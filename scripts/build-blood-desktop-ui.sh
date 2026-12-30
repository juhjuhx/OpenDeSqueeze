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
# Blood 0.0.26 local .Path dependencies must be registered in one workspace.
# Stage a build-only workspace so other platform/toolchain manifests stay intact.
stage="$(mktemp -d "${TMPDIR:-/tmp}/ods-desktop.XXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage/blood-ui" "$stage/desktop"
cp blood-ui/*.blood "$stage/blood-ui/"
cp desktop/blood-native/*.blood "$stage/desktop/"
sed '/toolchain: "0.0.26"/d' blood-ui/package.blood > "$stage/blood-ui/package.blood"
sed -e '/toolchain: "0.0.26"/d' -e 's#../../blood-ui#../blood-ui#' desktop/blood-native/package.blood > "$stage/desktop/package.blood"
printf '%s\n' 'Workspace { toolchain: "0.0.26", members: ["blood-ui", "desktop"] }' > "$stage/workspace.blood"
(
  cd "$stage"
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
