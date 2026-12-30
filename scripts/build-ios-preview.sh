#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/build-local.sh blood-ios
mkdir -p dist/Payload/OpenDeSqueeze.app
app=dist/Payload/OpenDeSqueeze.app
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
xcrun --sdk iphoneos swiftc -parse-as-library -target arm64-apple-ios17.0 -sdk "$sdk" ios/OpenDeSqueeze.swift blood-core/out/device/libdesqueeze.a -o "$app/OpenDeSqueeze"
cp ios/Info.plist "$app/"
(cd dist && zip -qr OpenDeSqueeze-iOS-unsigned.ipa Payload)
unzip -t dist/OpenDeSqueeze-iOS-unsigned.ipa
