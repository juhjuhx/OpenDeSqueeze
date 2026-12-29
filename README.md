<div align="center">

<img src="assets/opendesqueeze-banner.svg" width="780" alt="OpenDeSqueeze — local-first Android anamorphic desqueeze">

# OpenDeSqueeze

**Local-first batch anamorphic desqueeze for Android photos and video.**

[繁體中文](README.zh-TW.md) · [Architecture](docs/ARCHITECTURE.md) · [Build](BUILDING.md) · [Contributing](CONTRIBUTING.md)

![Android](https://img.shields.io/badge/Android-8.0%2B-3DDC84?logo=android&logoColor=white)
![Java](https://img.shields.io/badge/Java-17-ED8B00?logo=openjdk&logoColor=white)
![License](https://img.shields.io/badge/License-MITNC--1.0-blue)
![CI](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/android.yml/badge.svg)

</div>

## Download and quick start

[Download Android v0.1.1 preview](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) · [All releases](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [CI status](https://github.com/juhjuhx/OpenDeSqueeze/actions)

Install the APK, select photos or videos, choose your lens squeeze factor, check output dimensions and export. Check signing compatibility before upgrading.

### Build locally in one line

Install JDK 17, Gradle 9.5.0, Android SDK 36 / Build Tools 36.0.0, then run in Bash:

```sh
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git && cd OpenDeSqueeze && bash scripts/build-local.sh android
```

Output: `app/build/outputs/apk/debug/app-debug.apk`. This builds the existing Android app. Installable iOS and desktop builds are not available yet. See [platform build guide](BUILDING.md) and [release checklist](docs/RELEASE-CHECKLIST.md).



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

The Blood Edition is being developed on the [experimental/blood-rewrite branch](https://github.com/juhjuhx/OpenDeSqueeze/tree/experimental/blood-rewrite). Its goal is to share deterministic desqueeze logic across Android and iOS while retaining platform-native media processing. The existing Android preview remains the installable baseline.

| Capability | Android baseline | Blood Edition |
| --- | --- | --- |
| Photo and video batch export | Implemented | Integration pending |
| Geometry and squeeze presets | Implemented | Shared core under development |
| Native hardware encoding | MediaCodec | Android integration pending; iOS planned |
| iOS application | Not part of this Android baseline | Planned |
| HDR / 10-bit | Experimental | Requires device validation |
| Distribution | Debug-signed preview | Release gate pending |

### Architecture and responsibilities

```text
Android application                 iOS application (planned)
        |                                    |
       JNI                              Swift / C ABI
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

An iOS device-installable build requires appropriate Apple signing and provisioning. No Blood Edition release or performance improvement is claimed here until the relevant checks pass.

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

Preserve Width avoids generating a ~5108-pixel-wide stream from a 3840×2160 input, which improves the chance of remaining inside mobile hardware encoder limits.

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

Your source files are read through Android's media/document APIs and outputs are written to the device's media store. There is no account, analytics SDK, cloud processing service, or remote upload path in the current project.

## Install / build

The latest public preview is available from GitHub Releases. It is still debug-signed while stable release signing is being prepared.

You can:

1. Download [OpenDeSqueeze v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1), or
2. Build locally using [BUILDING.md](BUILDING.md).

A stable release signing workflow is planned before a formal 1.0 release.

### Upgrade and build on your own device

Existing Android users should check signing compatibility before installing an update. See [upgrade instructions](BUILDING.md#upgrading-an-existing-android-installation). The [local build matrix](BUILDING.md#local-builds-platform-support) covers desktop Android builds, experimental Termux and mobile Linux routes, iOS signing limitations and planned native desktop support. The Blood branch is not yet a verified in-place upgrade or a complete iOS/desktop application.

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

