#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Exercise the platform-independent affine transform on the actual macOS CI runner.
testdir="$(mktemp -d)"
trap 'rm -rf "$testdir"' EXIT
xcrun --sdk macosx swiftc -parse-as-library ios/VideoGeometry.swift ios/VideoGeometryTests.swift -o "$testdir/geometry-tests"
"$testdir/geometry-tests"

bash scripts/build-local.sh blood-ios
rm -rf dist/Payload/OpenDeSqueeze.app
mkdir -p dist/Payload/OpenDeSqueeze.app
app=dist/Payload/OpenDeSqueeze.app
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
xcrun --sdk iphoneos swiftc -parse-as-library -target arm64-apple-ios17.0 -sdk "$sdk" ios/OpenDeSqueeze.swift ios/VideoGeometry.swift blood-core/out/device/libdesqueeze.a -o "$app/OpenDeSqueeze"
cp ios/Info.plist "$app/"
cp ios/AppIcons/*.png "$app/"
plutil -lint "$app/Info.plist"
rm -f dist/OpenDeSqueeze-iOS-unsigned.ipa
(cd dist && zip -qr OpenDeSqueeze-iOS-unsigned.ipa Payload)
unzip -t dist/OpenDeSqueeze-iOS-unsigned.ipa
python3 scripts/test-brand-icons.py --ipa dist/OpenDeSqueeze-iOS-unsigned.ipa
