<div align="center">
<img src="assets/opendesqueeze-banner.svg" width="780" alt="OpenDeSqueeze local anamorphic media">
<h1>OpenDeSqueeze · Blood V2</h1>
<p>Local-first anamorphic photo and video desqueeze · one shared Blood UI and pixel core</p>
<p><a href="README.zh-TW.md">繁體中文</a> · <a href="BUILDING.md">Build from source</a> · <a href="https://github.com/juhjuhx/OpenDeSqueeze/releases">Downloads</a></p>
</div>

Correct squeezed footage and photos from your anamorphic lens without sending media to a server. Choose a lens ratio, preserve width or height, and export to a new file. The V2 product screen, state reducer, geometry and bounded RGB/RGBA resampling share Blood code; platform file pickers and codecs are native adapters.

## Download and install

Go to [Releases](https://github.com/juhjuhx/OpenDeSqueeze/releases). Choose the newest **Blood V2 release candidate** (`v0.2.0-rc.*`) with its matching `manifest.json` and `SHA256SUMS`. A previously verified build is [Blood V2 b2d2a68](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/preview-bloodv2-b2d2a687df812c52bc458a37f049c3cfa422de70). The versioned RC pipeline builds each platform from the exact same commit; a green build is not physical-device or commercial acceptance.

| Platform | Asset | How to use / limitations |
| --- | --- | --- |
| Android (ARM64, API 28+) | `OpenDeSqueeze-Android-Blood-native-debug.apk` | Open APK with system installer. Debug signing; check signatures before upgrade. Device tests pending. |
| iOS (ARM64, iOS 17.4+) | `OpenDeSqueeze-iOS-Blood-native-unsigned.ipa` | Developer archive only; cannot install as-is. Use Apple signing/provisioning. Physical test pending. |
| Web (desktop and mobile browsers) | `OpenDeSqueeze-Web.zip` | Extract, serve over HTTP(S); modern browser required. Chromium photo-export smoke tested, video capability depends on WebCodecs and pinned Mediabunny. |
| macOS Apple Silicon | `OpenDeSqueeze-Blood-v2-desktop-macos-arm64.zip` | Extract, install Python/Pillow and FFmpeg, run `bash launch-native.sh`. Native window/device test pending. |
| Linux x86-64 | `OpenDeSqueeze-Blood-v2-desktop-linux-x64.zip` | Extract, install Python/Pillow, FFmpeg and official graphical runtime (see [setup](BUILDING.md#desktop)); run `bash launch-native.sh`. Native window test pending. |
| Windows x64 / other Linux architectures | Web ZIP / source | Web available with supported browser; experimental geometry DLL/source paths below. No verified native Blood installer on Windows, no Linux ARM64 native package in this RC. |

Verify downloaded files before installing. Download the five packages and checksum file together and run:

```sh
sha256sum -c SHA256SUMS           # Linux
shasum -a 256 -c SHA256SUMS       # macOS
```

Windows PowerShell: `Get-FileHash -Algorithm SHA256 .\OpenDeSqueeze-Web.zip` and compare the printed digest with its entry. If downloading only one package, compare its individual digest rather than requiring all files.

**Android update:** do not uninstall to force an update. Back up your exports and settings. App ID is `io.opendesqueeze`, versionCode 2 / versionName 0.2.0-preview. Check old/new certificates with `apksigner verify --print-certs file.apk`; different debug certificates cannot update each other. A stable upgrade channel requires a persistent signing key and a real upgrade test.

**Web quick start:**

```sh
python3 -m http.server 8765 --bind 127.0.0.1 --directory <extracted-directory>
# Open http://127.0.0.1:8765 in your browser.
```

On Windows use `py -3 -m http.server 8765 --bind 127.0.0.1 --directory <extracted-directory>`. Do not open only the HTML file. The browser app shell is local; video may load its pinned dependency from a CDN. Media remains on the device.

## Quick start

1. Select one or several files. Start with a copied photo and short SDR video.
2. Choose lens squeeze **1.01–3.00×** (e.g. 1.33×, 1.5× or 2×).
3. Choose **Preserve height** (expand width) or **Preserve width** (reduce height). For a portrait 4000 × 6000 input, 1.33× with Preserve height should produce 5320 × 6000.
4. Set photo JPEG/PNG/WebP and quality; video codec, bitrate, audio retention depend on each host's actual capabilities. Unsupported options are rejected rather than silently downgraded.
5. Export into a new destination. Compare dimensions, orientation, color, sound and playback against the original.

## Build from source

Use a release tag for reproducibility or `main` for development. Do not follow the old experimental/blood-rewrite branch for V2.

```sh
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
git switch --detach <release-tag>  # choose an existing tag from Releases; omit for main
```

Install [Blood 0.0.26](https://blood-lang.org/) and the platform prerequisites. Then select one target. [BUILDING.md](BUILDING.md) contains complete setup, verification, and output paths.

| Target | Command (repository root) | Output |
| --- | --- | --- |
| Core tests | `bash scripts/build-local.sh core` | Blood test/check/lint |
| Android full native | `bash scripts/build-blood-ui-android.sh` then `ODS_REQUIRE_BLOOD_UI=1 ODS_REQUIRE_BLOOD_PIXELS=1 ODS_REQUIRE_BLOOD_ANDROID=1 ODS_REQUIRE_16K_ANDROID=1 bash scripts/build-local.sh android` | `app/build/outputs/apk/debug/app-debug.apk` |
| iOS native (macOS/Xcode) | `bash ios/blood-host/build.sh` | `dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa` |
| Web Blood V2 | `bash scripts/build-blood-web.sh` | `dist/OpenDeSqueeze-Web.zip` |
| Linux/macOS native UI | `bash scripts/build-blood-desktop-ui.sh --build-only`; run without flag to launch | `desktop/ods-native` + platform library |
| Windows geometry DLL (experimental) | `pwsh ./scripts/build-local.ps1 blood-desktop` | `blood-core/out/desktop/desqueeze.dll`; not native GUI |

Windows may use the verified Web ZIP without compiling. The simple `build-local.sh web` or `build-local.ps1 web` target is the preserved legacy PWA, **not** the Blood V2 WASM UI. Native Windows, Termux and Linux ARM64 remain conditional and unverified.

## Architecture and evidence

- [blood-ui/](blood-ui/) — shared view, reducer, interaction and export protocol (official MIT `ui.kit`).
- [blood-core/](blood-core/) — geometry, alpha-aware bounded RGB/RGBA resampling and ABI.
- [app/](app/), [ios/](ios/), [web/blood/](web/blood/), [desktop/](desktop/) — thin platform host and media adapters.
- [Blood V2 design](docs/BLOOD_V2.md) · [Release checklist](docs/RELEASE-CHECKLIST.md) · [CI workflow](.github/workflows/blood-v2-integrated-release.yml) · [Issue #3](https://github.com/juhjuhx/OpenDeSqueeze/issues/3).

Known limitations: mobile-device interaction and codecs, native desktop window/runtime and Linux ARM64/Windows native builds, HDR/10-bit/VFR, audio sync, production signing and commercial acceptance are not certified by CI. Do not use unsupported modes or overwrite client material. Verify on your devices and actual workflow first. [Legacy v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) remains available. Project license: [LICENSE](LICENSE); upstream Blood MIT notices accompany the distributed host code.
