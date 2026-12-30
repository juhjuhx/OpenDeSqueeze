#!/usr/bin/env bash
# Opt-in native Blood UI candidate. It intentionally does not publish or replace
# the validated SwiftUI preview; caller supplies the integrated blood-ui/core.
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
test "$(uname -s)" = Darwin
test -f blood-ui/package.blood && test -f blood-core/resample.blood
command -v blood >/dev/null
export BLOOD_TOOLCHAIN=0.0.26
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
upstream="$work/blood"
mkdir "$upstream"
git -C "$upstream" init -q
git -C "$upstream" remote add origin https://github.com/anomalyco/blood.git
git -C "$upstream" fetch -q --depth=1 origin 5e39bf1df33b6f948a10ad29dc8060682bf0233d
git -C "$upstream" checkout -q --detach FETCH_HEAD
test "$(git -C "$upstream" rev-parse HEAD)" = '5e39bf1df33b6f948a10ad29dc8060682bf0233d'
cmp "$upstream/LICENSE" ios/blood-host/UPSTREAM_LICENSE.txt
python3 ios/blood-host/patch-host.py "$upstream"
mkdir "$work/blood-ui" "$work/ods_ios"
cp blood-ui/{package.blood,ui.blood} "$work/blood-ui/"
cp ios/blood-host/{package.blood,host.blood} "$work/ods_ios/"
# Explicit common-ancestor workspace: only its root may pin a toolchain.
# Verify both original pins before removing them from the temporary member copies.
python3 - "$work/blood-ui/package.blood" "$work/ods_ios/package.blood" <<'PY'
from pathlib import Path
import sys
pin = '    toolchain: "0.0.26"\n'
for raw in sys.argv[1:]:
    p = Path(raw)
    s = p.read_text()
    assert s.count(pin) == 1, f"unexpected member toolchain: {p}"
    p.write_text(s.replace(pin, "", 1))
PY
cat > "$work/workspace.blood" <<'WORKSPACE'
Workspace {
    toolchain: "0.0.26"
    members: ["ods_ios", "blood-ui"]
}
WORKSPACE
# One archive avoids duplicate Blood runtime symbols when linking UI and geometry.
cp blood-core/{geometry.blood,resample.blood} "$work/ods_ios/"
mkdir "$work/out"
(
  cd "$work"
  blood pkg lock
  cd "$work/ods_ios"
  blood build ods_ios --target ios-arm64 --emit staticlib --emit-header "$work/out/BloodApp.h" -o "$work/out/libods.a"
)
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
target=arm64-apple-ios17.4
ui="$upstream/pkg/ui"
xcrun --sdk iphoneos clang -target "$target" -isysroot "$sdk" -fobjc-arc -std=c23 \
  -I "$work/out" -c "$ui/ios/BloodViewController.m" -o "$work/out/host.o"
xcrun --sdk iphoneos clang -target "$target" -isysroot "$sdk" -fobjc-arc -std=c23 \
  -c "$ui/mac/metal_mac.m" -o "$work/out/metal.o"
xcrun --sdk iphoneos clang -target "$target" -isysroot "$sdk" -fobjc-arc \
  -c ios/blood-host/HostCallback.m -o "$work/out/callback.o"
mkdir -p "$work/Payload/OpenDeSqueeze.app/ThirdPartyLicenses"
app="$work/Payload/OpenDeSqueeze.app"
xcrun --sdk iphoneos swiftc -parse-as-library -target "$target" -sdk "$sdk" \
  -D BLOOD_UI_NATIVE -import-objc-header "$ui/ios/BloodViewController.h" \
  ios/OpenDeSqueeze.swift ios/VideoGeometry.swift "$work/out/"{host.o,metal.o,callback.o,libods.a} \
  -framework Metal -framework QuartzCore -framework CoreText -framework CoreGraphics \
  -framework CoreVideo -framework IOSurface -framework ImageIO -framework UniformTypeIdentifiers \
  -o "$app/OpenDeSqueeze"
cp ios/Info.plist "$app/"
cp ios/AppIcons/*.png "$app/"
# Keep deployment target consistent; candidate is a distinct unsigned archive.
 /usr/libexec/PlistBuddy -c 'Set :MinimumOSVersion 17.4' "$app/Info.plist"
cp ios/blood-host/UPSTREAM_LICENSE.txt "$app/ThirdPartyLicenses/Blood-MIT.txt"
plutil -lint "$app/Info.plist"
mkdir -p dist
rm -f dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
(cd "$work" && zip -qr "$root/dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa" Payload)
unzip -t dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
python3 scripts/test-brand-icons.py --ipa dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
xcrun nm -gU "$app/OpenDeSqueeze" > "$work/out/nm.txt"
for symbol in blood_ios_open blood_ios_event ods_resample_u8 ods_ios_host_command; do
  grep -E "[[:space:]]_${symbol}$" "$work/out/nm.txt"
done
shasum -a 256 dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa > dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa.sha256
file "$app/OpenDeSqueeze"
xcrun vtool -show-build "$app/OpenDeSqueeze"
