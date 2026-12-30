<div align="center">

<img src="assets/opendesqueeze-banner.svg" width="780" alt="OpenDeSqueeze — local-first Android anamorphic desqueeze">

# OpenDeSqueeze

**Local-first anamorphic desqueeze · Blood preview · Android / iOS / Web · desktop source builds**

[繁體中文](README.zh-TW.md) · [Architecture](docs/ARCHITECTURE.md) · [Build](BUILDING.md) · [Contributing](CONTRIBUTING.md)

![Android](https://img.shields.io/badge/Android-8.0%2B-3DDC84?logo=android&logoColor=white)
![Java](https://img.shields.io/badge/Java-17-ED8B00?logo=openjdk&logoColor=white)
![License](https://img.shields.io/badge/License-MITNC--1.0-blue)
![CI](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/android.yml/badge.svg)

</div>

## Download and quick start

[Download latest Blood trial](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [Legacy Android v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) · [All releases](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [CI status](https://github.com/juhjuhx/OpenDeSqueeze/actions)

Install the APK, select photos or videos, choose your lens squeeze factor, check output dimensions and export. Check signing compatibility before upgrading.

## Blood trial channel

| Platform | Delivery | Current capability |
| --- | --- | --- |
| **Android (ARM64)** | [GitHub preview APK](https://github.com/juhjuhx/OpenDeSqueeze/releases) | Batch photo/video, Blood geometry JNI, MediaCodec; codec and 16 KiB page support require actual device validation. Other hosts may use explicitly indicated Java geometry. |
| **iOS (ARM64)** | Unsigned IPA on the same preview release | SwiftUI multi-file photo/video processing, Blood geometry, SDR JPEG/PNG and MP4/MOV. Requires Apple signing before installing; actual playback and audio sync are not certified. |
| **Web PWA** | Web ZIP on the same preview release | Browser photo/video conversion, local media; video dependency currently loads from CDN. Offline shell is not an offline video guarantee. |
| **Windows / macOS / Linux / Mobile Linux** | [Build from source](desktop/README.md) | Python/Tk GUI, FFmpeg SDR single-video CLI, native Blood geometry; no installer or platform-specific runtime guarantee. |

Every successful **integrated** push produces a commit-specific preview tag `preview-<source SHA>`, exact packages, `SHA256SUMS` and a JSON manifest. Use the latest matching preview release; never infer physical-device or production-signing acceptance from a green build. If no matching preview exists yet, the build is pending. v0.1.1 remains the historical Java-only preview.

**Client test checklist:** use your own test photo (portrait 4000 × 6000, 1.33× Preserve Height → 5320 × 6000), a rotated image, a short SDR video with sound, and a batch. Check dimensions, orientation, audio duration/sync, export/cancellation, and compare results at normal playback. HDR and multi-audio/video quality require separate validation; do not use client originals without backup. iOS photos export SDR; unsupported video formats/HDR are rejected when identified.

### Build locally from a terminal

All commands below use the development branch and the source you can inspect. **Web and Android are applications; Blood artifacts are geometry libraries, not installable applications.**

**Web PWA (Linux/macOS Bash):** Node.js 22 and Python 3 are required.

~~~sh
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git && cd OpenDeSqueeze && bash scripts/build-local.sh web
~~~

Output: `dist/OpenDeSqueeze-Web.zip`. Extract it into a new directory (the ZIP contains the app files at its root), then run `python3 -m http.server 8765 --directory <extracted-dir>` to open the app at `http://localhost:8765`. Video processing currently loads Mediabunny from a CDN, so **fully offline video processing is not yet supported**.

**Android APK (Linux/macOS Bash or compatible Git Bash):** JDK 17, Gradle 9.5.0, Android SDK Platform 36 and Build Tools 36.0.0 are required.

~~~sh
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git && cd OpenDeSqueeze && bash scripts/build-local.sh android
~~~

Output: `app/build/outputs/apk/debug/app-debug.apk`. This is a debug-signed build of the existing Android app; check signing compatibility before updating an installation.

**Windows PowerShell 7:** Install Git and Node.js 22 to build Web, or add the Android prerequisites and Git Bash for the APK.

~~~powershell
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git && cd OpenDeSqueeze && .\scripts\build-local.ps1 web
~~~

Change `web` to `android` for the APK. The Web build uses PowerShell's built-in ZIP packaging.

**Blood geometry library (Linux/macOS; compiler 0.0.26):**

~~~sh
bash scripts/build-local.sh core
bash scripts/build-local.sh blood-android
~~~

The Android Blood target requires `ANDROID_NDK_HOME` and builds `blood-core/out/android/libdesqueeze.so`. On macOS with Xcode, `bash scripts/build-local.sh blood-ios` generates `blood-core/out/Desqueeze.xcframework`.

**Desktop local source build (no installer):** See [desktop quick start](desktop/README.md) for Windows, Linux, macOS and ARM64 Mobile Linux. Install Python/Tk, FFmpeg and Blood 0.0.26; compile the native geometry library, then launch `python3 desktop/gui.py` (Windows: `python desktop/gui.py`). `bash scripts/build-local.sh blood-desktop` builds a Linux x86-64/ARM64 `.so` or macOS ARM64 `.dylib` if the Blood 0.0.26 toolchain is available. On Windows x64, `./scripts/build-local.ps1 blood-desktop` attempts an experimental Blood `.dll` build with compatible MSVC tools. These contain geometry functions only.

**Blood WebAssembly geometry module:** `bash scripts/build-local.sh blood-wasm` (or `./scripts/build-local.ps1 blood-wasm` with a supported Windows toolchain) uses Clang + `wasm-ld` to output `blood-core/out/wasm/desqueeze.wasm`. **The Web UI does not load this Blood module yet.**

**Platform limits:** Desktop source preview (Python/Tk + Blood + FFmpeg) and iOS photo/video preview source now exist. Desktop installers are not provided; iOS device installation requires Apple signing. Termux/ARM64 host SDK compatibility is unverified. These commands do not claim a completed Blood media-pipeline rewrite. See [BUILDING.md](BUILDING.md), [Web CI](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/web.yml), and [cross-platform build CI](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/local-build-matrix.yml).

OpenDeSqueeze is a small Android utility for correcting footage shot through anamorphic lenses. It batch-processes photos and videos on-device, without uploading media and without bundling FFmpeg.

It is intentionally narrow in scope: **select media → choose the squeeze factor → preview output geometry → export**.

## Features

- Multi-select photos and videos with Android's Storage Access Framework.
- Presets for **1.33×, 1.50×, 1.55×, 1.80×, 2.00×**, plus custom **1.01–3.00×**.
- **Preserve Width** mode, recommended for mobile hardware encoders.
- **Preserve Height** mode when expanding horizontal resolution is acceptable.
- Batch photo export: JPEG, PNG, WebP Lossless.
- Video export: H.264/AVC, H.265/HEVC, and AV1 where the platform supports MP4 AV1 muxing.
- Runtime codec discovery instead of hard-coding Snapdragon, Dimensity, or Exynos codec names.
- Hardware-first codec selection with software fallback where the device exposes it.
- Original compressed audio can be copied without re-encoding.
- Android foreground media-processing service for long-running jobs.
- No Internet permission. Media stays on the device.

## Blood Edition — experimental mobile rewrite

The Blood Edition is being developed on the [experimental/blood-rewrite branch](https://github.com/juhjuhx/OpenDeSqueeze/tree/experimental/blood-rewrite). Its goal is to share deterministic desqueeze logic across Android and iOS while retaining platform-native media processing. The Android preview remains the installable baseline; preview assets and CI status are listed on Releases and Actions.

| Capability | Android baseline | Blood Edition |
| --- | --- | --- |
| Photo and video batch export | Android | iOS photo/video preview; desktop single SDR video |
| Geometry and squeeze presets | Android native application | Blood C ABI available; consumers vary by platform |
| Native hardware encoding | MediaCodec | Device validation pending |
| Web PWA | Local browser photo/video | Web UI uses JavaScript geometry, not Blood WASM |
| Distribution | Debug APK | Preview artifacts only; consult release assets |

### Architecture and responsibilities

```text
Android application                 iOS photo preview
        |                                    |
       platform adapter                 Swift / C ABI
        +---------------+--------------------+
                        |
                  Blood shared core
           Geometry / validation / presets
                        |
              Platform-native media paths
       MediaCodec + OpenGL ES / AVFoundation + Metal
```

Blood is intended to own portable calculations and export configuration. Native platform adapters remain responsible for media access, decoding, GPU rendering, encoding, muxing, lifecycle and permissions. This boundary avoids assuming that a language rewrite alone improves codec throughput or image quality.

### Output geometry and practical use

For a squeezed source of width W, height H and squeeze factor S, the intended display aspect ratio is W × S / H. Preserve Width targets W × (H / S); Preserve Height targets (W × S) × H. Actual encoded dimensions must satisfy codec alignment and capability constraints.

For mobile anamorphic footage, choose Preserve Width when encoder compatibility matters. Choose Preserve Height when retaining vertical pixel count is more important and the device supports the expanded width. Desqueeze corrects geometry; it cannot recover optical detail that was never captured.

### Continuous integration and distribution

[![Blood mobile core](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/blood-core.yml/badge.svg?branch=experimental%2Fblood-rewrite)](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/blood-core.yml)

The experimental workflow defines two GitHub-hosted jobs:

- Ubuntu: Blood tests, checks and lint; Android ARM64 shared library and C header.
- macOS: Blood tests and checks; iOS ARM64 device and simulator libraries packaged as an XCFramework.

These are configured build targets, not evidence that compilation has succeeded. See [Actions](https://github.com/juhjuhx/OpenDeSqueeze/actions) for actual results. Core artifacts are not installable applications.

### Release roadmap

- [ ] Verify Blood toolchain availability, pin a reproducible version and validate C ABI on both targets.
- [ ] Integrate the shared core into the Android application and verify parity with existing exports.
- [ ] Implement the iOS application, media picker, preview, batch queue and native export.
- [ ] Validate cancellation, errors, orientation, audio synchronization and codec fallback.
- [ ] Validate HDR metadata and pixel precision on supported devices before claiming HDR preservation.
- [ ] Build application packages in GitHub Actions, verify signatures and checksums, and publish release notes and artifacts to [GitHub Releases](https://github.com/juhjuhx/OpenDeSqueeze/releases).

An iOS device-installable build requires appropriate Apple signing and provisioning. No device-ready production performance, HDR preservation or signed distribution is claimed without relevant checks.

### Compatibility reporting

For useful regression reports, include device and OS version, source dimensions and codec, frame rate, squeeze factor, output mode, requested codec, actual output dimensions, and whether audio/HDR metadata was preserved. Include the build version or commit and avoid uploading private footage unless necessary.

## Geometry

For a 1.33× anamorphic source:

```text
3840 × 2160 squeezed
        │
        │ 1.33× desqueeze
        ▼
Preserve Width
3840 × 1624
≈ 2.36:1
```

Preserve Width avoids generating a ~5106-pixel-wide stream from a 3840×2160 input, which improves the chance of remaining inside mobile hardware encoder limits.

## Media pipeline

```text
Storage Access Framework
        │
        ▼
SelectedMedia + ExportSettings
        │
        ▼
ProcessingService
        │
        ├────────────── Photos ──────────────┐
        │                                    ▼
        │                               PhotoProcessor
        │                                    │
        │                                    ▼
        │                              MediaStoreWriter
        │
        └────────────── Video ───────────────┐
                                             ▼
                                      MediaExtractor
                                             │
                                             ▼
                                      MediaCodec decoder
                                             │
                                             ▼
                               SurfaceTexture / OpenGL ES
                                             │
                                             ▼
                                      MediaCodec encoder
                                             │
                                             ▼
                                         MediaMuxer
                                             │
                                             ▼
                                      MediaStoreWriter
```

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Codec policy

`Auto` currently prefers:

```text
hardware HEVC
    ↓ fallback
hardware AVC
    ↓ fallback
software HEVC
    ↓ fallback
software AVC
```

OpenDeSqueeze queries `MediaCodecList` and checks target dimensions at runtime. If a codec advertises support but fails during configuration/start, the transcoder moves to the next candidate.

NPU video encoding is not exposed as a portable Android API. OpenDeSqueeze therefore uses Android's standard MediaCodec abstraction, which lets the platform route work to vendor video hardware.

## HDR

HDR support is **experimental** in v0.1.x.

The app detects common HDR transfer metadata and blocks HDR processing by default. Experimental mode forwards metadata where possible, but the current OpenGL ES path is not claimed to be a validated 10-bit HDR pipeline.

## Privacy

OpenDeSqueeze does not request `INTERNET`.

Your source files are read through Android's media/document APIs and outputs are written to the device's media store. There is no account, analytics SDK, cloud processing service or remote media upload path in the Android app. Web video requires a CDN library download, not a media upload.

## Install / build

The latest public preview is available from GitHub Releases. It is still debug-signed while stable release signing is being prepared.

You can:

1. Download a matching [Blood preview release](https://github.com/juhjuhx/OpenDeSqueeze/releases), or
2. Build locally using [BUILDING.md](BUILDING.md).

A stable release signing workflow is planned before a formal 1.0 release.

### Upgrade and build on your own device

Existing Android users should check signing compatibility before installing an update. See [upgrade instructions](BUILDING.md#upgrading-an-existing-android-installation). The [local build matrix](BUILDING.md#local-builds-platform-support) covers desktop Android builds, experimental Termux and mobile Linux routes, iOS signing limitations and source-first desktop support. The Blood branch is a trial channel; in-place Android upgrade, signed iOS installation and desktop GUI runtime require device-specific verification.

## Contributing

Forks, bug reports, device compatibility reports, and pull requests are welcome.

See:

- [CONTRIBUTING.md](CONTRIBUTING.md)
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)
- [SECURITY.md](SECURITY.md)
- [CONTRIBUTORS.md](CONTRIBUTORS.md)

Useful reports include phone model, Android version, SoC, source codec, source dimensions, squeeze factor, export codec, and the exact failure message.

## License

Current source is distributed under the custom MITNC-1.0 license, which includes party-specific restrictions. It is not standard MIT or an OSI-approved open-source license. See [LICENSE](LICENSE) for the full terms. Historical releases retain their applicable license terms.

## Credits and research

OpenDeSqueeze v0.1 is a clean-room implementation built on Android framework APIs. Open-source projects that informed product or architecture research are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Those projects are **references/inspirations**, not automatically contributors to this repository.

---

**Current status:** functional v0.1 Android prototype with successful on-device photo/video transcoding and a working GitHub Actions build pipeline.



## Desktop CLI preview

A Blood-backed FFmpeg converter is available in [desktop/](desktop/README.md). Linux CI exercises a real video conversion. The Python/Tk GUI is available as source; interactive validation and signed installers remain pending.



## Distribution and local builds

[Releases](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [CI artifacts](https://github.com/juhjuhx/OpenDeSqueeze/actions) · [iOS build guide](ios/README.md) · [Desktop guide](desktop/README.md)

Desktop platforms are source-first. Clone the preview branch:

```sh
git clone --branch experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
blood toolchain install 0.0.26
```

Linux/macOS: install Python 3 with Tk, FFmpeg and Blood, then run `bash scripts/build-local.sh blood-desktop` and `python3 desktop/gui.py`. Select the generated library under blood-core/out/desktop in the GUI.

Windows: install Python with Tk, FFmpeg and a compatible Blood toolchain, then run `pwsh -File scripts/build-local.ps1 blood-desktop` and `python desktop/gui.py`. Select the generated DLL. Windows native toolchain support is experimental.

iOS: on Apple Silicon with Xcode, run `bash scripts/build-ios-preview.sh`. The unsigned IPA requires signing; this preview handles photos only.

Web: run `bash scripts/build-local.sh web` with Node 22 and Python 3. Extract the ZIP and serve it using `python3 -m http.server 8000` from the extracted directory.

Only assets actually published on the Releases page are release downloads. CI artifacts are separate and may expire.
