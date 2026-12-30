# OpenDeSqueeze Blood V2 release acceptance

A versioned **release candidate** (`v0.2.1-rc.*`) is a pre-release, not a stable release. The existing published v0.2.0, historical v0.1.1 and all SHA-specific previews remain immutable.

## Release candidate — automated

[Integrated workflow](../.github/workflows/blood-v2-integrated-release.yml) uses the same source SHA for all required artifacts. It runs on PRs to main (verification only), main push (versioned RC) and the existing experimental Blood UI branch (SHA-specific preview), plus manual dispatch on those publishing branches.

- [ ] Android ARM64 debug APK: genuine shared UI and pixel JNI libraries, native host tests, Blood tests/check/lint, apksigner, zipalign, launcher and required native flags.
- [ ] iOS ARM64 unsigned developer IPA: app, binary, plist, symbol, archive checks. Not installable directly.
- [ ] Browser WASM ZIP: shared UI and pixel modules, host/ABI test and Chromium photo export smoke.
- [ ] Linux x86-64 / macOS ARM64 native desktop ZIPs: executable and native library architecture, actual codec/pixel photo/video tests, explicit system runtime requirements. GUI runtime not validated.
- [ ] Exact five-format inventory, ZIP integrity, SHA256SUMS and manifest bind to the same source commit.
- [ ] Main candidates use a unique run-numbered semantic prerelease tag. Create a draft, download every uploaded asset again and byte-compare with the verified local artifact, check SHA256SUMS, then publish as a prerelease. Verify the release and tag commit. Never overwrite existing drafts/assets/tags, nor publish from a PR. The exact lightweight tag is allocated or verified only after uploaded-asset verification and before making the draft public. A matching draft/tag, a non-404 preflight response, or any checksum mismatch blocks publication; investigate the retained draft, and intentionally start a new main workflow dispatch for a new run-numbered RC. Do not delete/rewrite an old tag or overwrite draft assets to make a rerun green.
- [ ] Working installation links and reproducible build instructions in both READMEs and BUILDING.md.

## Stable / commercial release — additional gates

Do not publish a stable Blood Edition until each supported platform has recorded physical/runnable acceptance appropriate to the declared distribution, from the exact release commit:

| Gate | Required evidence |
| --- | --- |
| Toolchain and licensing | pinned compiler, SDK/NDK/Xcode/tool versions; notices, rights and checksum inventory |
| Android | actual portrait/landscape/rotation, photo and video (including audio), cancellation/batch behavior, 16KiB device, compatible persistent signing identity and actual upgrade |
| iOS | device/simulator tests, authorized Apple signing/provisioning, actual installation and export |
| Desktop/Web | actual runnable GUI/picker, representative local image/video tests; supported browser/codec; explicitly scoped native Windows/Mobile Linux status |
| Media | orientation, exact geometry, alpha, color, codec fallback, temporal/audio sync, cancellation, no overwrite or data loss |
| HDR/VFR/10-bit | device-specific validation, or explicit unsupported behavior; no implied compatibility |
| Distribution | validated installer/downloads, signed assets where applicable, immutable tags, checksum verification and rollback path |
| Commercial | Owner's actual client workflow acceptance using copies, not destructive tests on originals |

First validation set: 4000×6000 portrait at 1.33× Preserve Height gives 5320×6000, rotated JPEG, transparent PNG, batch photo exports, short SDR video with sound, actual image/video output, cancel/failure handling. Never upgrade by uninstalling to force incompatible signatures; never publish signing secrets. A green CI is not a device or commercial pass.

See [BUILDING.md](../BUILDING.md) for exact commands and output paths; [BLOOD_V2.md](BLOOD_V2.md) for architecture and scope. Windows native, Linux ARM64 native delivery, Termux, iOS production signing, actual physical devices and commercial acceptance are not claimed by a release candidate.
