<div align="center">
<img src="assets/opendesqueeze-banner.png" width="780" alt="OpenDeSqueeze local anamorphic media">
<h1>OpenDeSqueeze · Blood V2 · 0.2.1</h1>
<p>Local-first anamorphic photo and video desqueeze · one shared Blood UI and pixel core</p>
<p><a href="README.zh-TW.md">繁體中文</a> · <a href="BUILDING.md">Build from source</a> · <a href="https://github.com/juhjuhx/OpenDeSqueeze/releases/latest">Downloads</a></p>
</div>

Correct squeezed footage and photos from your anamorphic lens without sending media to a server. Choose a lens ratio, preserve width or height, and export to a new file. The V2 product screen, state reducer, geometry and bounded RGB/RGBA resampling share Blood code; platform file pickers and codecs are native adapters.

## See how it works

### Actual Web UI, tested in Chromium

<table>
<tr><th>Before selecting media</th><th>After a successful synthetic photo export</th></tr>
<tr><td><img src="docs/assets/web-ui-fixed-440-start.png" width="260" alt="Actual Blood Web UI before media selection: export button disabled"></td><td><img src="docs/assets/web-ui-fixed-440-result.png" width="260" alt="Actual Blood Web UI after synthetic 16 by 16 photo export: 1 success and JPEG download link"></td></tr>
</table>

Unedited post-fix screenshots from [GitHub-hosted Chromium, run 52761566417](https://github.com/juhjuhx/OpenDeSqueeze/actions/runs/52761566417). At 360, 440 and 1280 px, the title, 1.33× and STATUS fit their actual glyph bounds, and real synthetic PNG-to-JPEG export produced 16×12. Scroll to access video controls. These are Web renderer tests, not native mobile/desktop acceptance. [Three viewport screenshots and evidence](docs/USER_GUIDE.md#real-web-capture--實際-web-畫面).

### Historical UI walkthrough before text fix (6 seconds, silent)

[<img src="docs/assets/web-ui-demo-preview.gif" width="320" alt="Actual Web UI recording: choose generated PNG, preserve width at 1.33x, export and download the JPEG">](docs/assets/web-ui-demo.webm)

[Download original WebM recording (330 KiB)](docs/assets/web-ui-demo.webm) · [GitHub Actions evidence](https://github.com/juhjuhx/OpenDeSqueeze/actions/runs/52759987986) · [Recording provenance and hashes](docs/assets/web-ui-video-evidence.json).

Actual Chromium file selection and export of a generated 16×16 PNG to a 16×12 JPEG; no private/customer media and no native mobile/desktop acceptance. The animation is a downsampled preview of the silent recording, with pre-fix 440 px text clipping preserved; this historical recording predates the 0.2.1 layout fix and is not footage of the corrected source.

### Control map

![Annotated shared Blood control map](docs/assets/shared-ui-control-map.svg)

*Source-based illustration of the shared controls, not a live screenshot or a photo preview.* The real screen shares these five sections across supported hosts:

1. **Source media** — choose/replace media; selection summary, then batch export where supported.
2. **Lens factor** — 1.25×, 1.33×, 1.50×, 1.55×, 1.80×, 2.00× presets and a 1.01–3.00× custom slider.
3. **Photo output** — JPEG, PNG, WebP, 80–100% quality; actual format support differs by platform.
4. **Video output** — Auto, H.264, HEVC, AV1; 4–100 Mbps, audio retained by default, HDR off. The adapter may reject unsupported settings.
5. **Status / Export** — choose media before export; while active the settings lock. Read success/failure status and retrieve the new files.

![Illustration: portrait 1.33x expansion and height reduction](docs/assets/desqueeze-geometry.svg)

The ratio restores squeezed horizontal geometry, not detail lost during capture. Core outputs are even-aligned. With a 4000 × 6000 photo, 1.33× produces **5320 × 6000** in Preserve height mode, or **4000 × 4510** in Preserve width mode. These are arithmetic examples, not cross-device certification.

### Photo example

Choose a backup 4000 × 6000 portrait → **1.33×** → turn **Preserve height ON** → JPEG 95% (PNG for alpha where supported) → **Export selected media**. Open the new file and check 5320 × 6000, orientation and shape proportions. The actual web Chromium smoke uses a synthetic image, system picker, Blood UI click and a downloaded JPEG. [Full photo guide and evidence](docs/USER_GUIDE.md#3-walkthrough-portrait-jpeg--直幅照片).

### Video example

Choose a short 1920 × 1080 SDR 8-bit CFR clip with sound → **1.33×**, Preserve height OFF (keep width) → 1920 × 812 → H.264/16 Mbps (or Auto), Retain audio ON, HDR OFF → export. Verify duration, dimensions, playback and audio sync. **iOS accepts Auto, 16 default control, audio retained, SDR only** (platform selects actual encoder/bitrate). Web requires WebCodecs/CDN; desktop native SDR path rejects HDR/VFR/high-bit depth. Don't assume the examples prove your device supports a mode.

Android exports to Pictures/OpenDeSqueeze or Movies/OpenDeSqueeze; Web adds download links below the form; iOS uses a share results sheet; native desktop selects an output directory. [Illustrated handbook: photo, video, ratios, file destinations and limits](docs/USER_GUIDE.md).

## Download and install

This document describes **Blood V2 0.2.1 source**, Android 0.2.1/code 3 and iOS 0.2.1/build 2. The [latest published release](https://github.com/juhjuhx/OpenDeSqueeze/releases/latest) determines which version is available to download. If 0.2.1 is not listed yet, use the published [v0.2.0](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.2.0), or choose an actually listed `v0.2.1-rc.*` from [all releases](https://github.com/juhjuhx/OpenDeSqueeze/releases). Download the matching `manifest.json` and `SHA256SUMS`. A green CI does not certify devices, production signing or commercial acceptance.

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

**Android update:** do not uninstall to force an update. Back up your exports and settings. App ID is `io.opendesqueeze`, versionCode 3 / versionName 0.2.1. Check old/new certificates with `apksigner verify --print-certs file.apk`; different debug certificates cannot update each other. A stable upgrade channel requires a persistent signing key and a real upgrade test.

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
TAG=v0.2.1 # to select an existing RC, set TAG to its actual tag
# If 0.2.1 is not available, use the existing v0.2.0.
if ! git rev-parse --verify --quiet "refs/tags/$TAG" >/dev/null; then TAG=v0.2.0; fi
git switch --detach "$TAG"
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

### Quick build commands (always visible)

First install the complete prerequisites in the detailed recipes below; run these commands from the repository root with the appropriate platform toolchain.

#### Android ARM64 (Linux SDK/NDK, JDK 17, Gradle 9.5.0)

```sh
bash scripts/build-blood-ui-android.sh
ODS_REQUIRE_BLOOD_UI=1 ODS_REQUIRE_BLOOD_PIXELS=1 ODS_REQUIRE_BLOOD_ANDROID=1 ODS_REQUIRE_16K_ANDROID=1 bash scripts/build-local.sh android
# app/build/outputs/apk/debug/app-debug.apk
```

#### iOS ARM64 (Apple Silicon macOS / Xcode)

```sh
bash ios/blood-host/build.sh
# dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
```

#### Web (Node 22, Clang + wasm-ld)

```sh
bash scripts/build-blood-web.sh
# dist/OpenDeSqueeze-Web.zip
```

#### macOS ARM64 (Xcode CLT, Python/Pillow, FFmpeg)

```sh
BLOOD_CPU=generic bash scripts/build-blood-desktop-ui.sh --build-only
bash scripts/build-blood-desktop-ui.sh
# desktop/ods-native
```

#### Linux x86-64 (Clang 19, wgpu-native, Python/Pillow, FFmpeg)

```sh
BLOOD_CC=clang-19 BLOOD_CPU=generic bash scripts/build-blood-desktop-ui.sh --build-only
BLOOD_CC=clang-19 bash scripts/build-blood-desktop-ui.sh
# desktop/ods-native
```

#### Windows x64 (Web recommended; experimental geometry DLL unverified)

```powershell
$env:BLOOD_TOOLCHAIN = "0.0.26"
.\scripts\build-local.ps1 blood-desktop
# blood-core/out/desktop/desqueeze.dll
```

### Copy-paste build recipes

The commands below reproduce the actual integrated workflow's build paths. Install only the target's prerequisites; use [BUILDING.md](BUILDING.md) for additional context and failure recovery.

<details>
<summary><b>0 · Shared source and Blood 0.0.26</b></summary>

Prerequisites: Git, Bash and Python 3 on Linux/macOS. The versioned release tag below is an example of a reproducible checkout; use any actual newer RC tag listed in Releases by changing the variable.

```sh
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
TAG=v0.2.1 # to select an existing RC, set TAG to its actual tag
# If 0.2.1 is not available, use the existing v0.2.0.
if ! git rev-parse --verify --quiet "refs/tags/$TAG" >/dev/null; then TAG=v0.2.0; fi
git switch --detach "$TAG"  # skip for main development
curl -fsSL https://blood-lang.org/install.sh -o /tmp/blood-install.sh
# Review the official installer before executing it.
sh /tmp/blood-install.sh
export PATH="$HOME/.blood/bin:$PATH" BLOOD_TOOLCHAIN=0.0.26
blood toolchain install 0.0.26
blood --version
bash scripts/build-local.sh core
git rev-parse HEAD
```

</details>
<details>
<summary><b>1 · Android ARM64 native APK (Linux desktop toolchain)</b></summary>

Install JDK 17, Gradle 9.5.0 (no Gradle wrapper), Android SDK command-line tools, API 36 + Build Tools 36.0.0, compatible Android NDK, Git, Bash, curl, zip/unzip, Blood 0.0.26. Set SDK and NDK to your actual installed directories before the commands. Native UI supports API 28+.

```sh
export ANDROID_HOME="$HOME/Android/Sdk" # replace if different
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/REPLACE_WITH_INSTALLED_REVISION"
# Ensure sdkmanager is on PATH.
sdkmanager --sdk_root="$ANDROID_HOME" "platforms;android-36" "build-tools;36.0.0"
java -version
gradle --version
bash scripts/test-blood-android-host.sh
bash scripts/build-blood-ui-android.sh
ODS_REQUIRE_BLOOD_UI=1 ODS_REQUIRE_BLOOD_PIXELS=1 ODS_REQUIRE_BLOOD_ANDROID=1 ODS_REQUIRE_16K_ANDROID=1 bash scripts/build-local.sh android
APK=app/build/outputs/apk/debug/app-debug.apk
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose --print-certs "$APK"
"$ANDROID_HOME/build-tools/36.0.0/zipalign" -c -P 16 -v 4 "$APK"
unzip -l "$APK" | grep 'lib/arm64-v8a/'
```

**Output:** `app/build/outputs/apk/debug/app-debug.apk`, four ARM64 Blood libraries. Debug signing only. Do not uninstall an older app to force signature-incompatible updates.

</details>
<details>
<summary><b>2 · iOS ARM64 developer IPA (Apple Silicon macOS/Xcode)</b></summary>

Install Xcode with iPhoneOS SDK, Python 3, Git, Bash, zip/unzip, and the pinned Blood compiler. Target iOS 17.4+.

```sh
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-path
bash ios/blood-host/build.sh
unzip -t dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
shasum -a 256 dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
```

**Output:** `dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa`. The archive is unsigned and requires Apple signing/provisioning; it cannot install directly.

</details>
<details>
<summary><b>3 · Web Blood V2 WASM app (Linux/macOS)</b></summary>

Install Node.js 22, Python 3, Git, Bash, Clang wasm32, wasm-ld, unzip and Blood 0.0.26 (Ubuntu: `sudo apt-get install clang lld`; macOS use compatible Clang/LLD). Use the V2 script, not the legacy PWA target.

```sh
node --version
clang --version
wasm-ld --version
bash scripts/build-blood-web.sh
unzip -t dist/OpenDeSqueeze-Web.zip
STAGE="$(mktemp -d)"
unzip -q dist/OpenDeSqueeze-Web.zip -d "$STAGE"
python3 -m http.server 8765 --bind 127.0.0.1 --directory "$STAGE"
```

Open http://127.0.0.1:8765. **Output:** `dist/OpenDeSqueeze-Web.zip` contains `surface.wasm` and `desqueeze.wasm`.

</details>
<details>
<summary><b>4 · macOS ARM64 native desktop candidate</b></summary>

Requires Xcode Command Line Tools 16.3+, Git, Python 3.12, Pillow 11.3.0, FFmpeg/ffprobe and Blood 0.0.26.

```sh
brew install ffmpeg
python3 -m venv .venv
source .venv/bin/activate
python -m pip install Pillow==11.3.0
export BLOOD_CPU=generic
bash scripts/build-blood-desktop-ui.sh --build-only
file desktop/ods-native blood-core/out/desktop/libdesqueeze.dylib
lipo desktop/ods-native -verify_arch arm64
ODS_TEST_NATIVE_MEDIA=1 python -m unittest discover -s desktop -p 'test_blood_media_host.py' -v
bash scripts/build-blood-desktop-ui.sh
```

**Output:** `desktop/ods-native`, `blood-core/out/desktop/libdesqueeze.dylib`. Native window/device acceptance separately pending; distributed ZIP runs via `bash launch-native.sh`.

</details>
<details>
<summary><b>5 · Linux x86-64 native desktop candidate (Ubuntu 24.04 CI recipe)</b></summary>

Install Git, Bash, Python 3.12, venv, Pillow, ffmpeg and Blood 0.0.26. Official renderer wgpu-native v29.0.1.1 is necessary; review the archive and system-level changes first. Use architecture-matching headers and runtime.

```sh
sudo apt-get update
sudo apt-get install -y clang-19 lld-19 libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev libfreetype6-dev libharfbuzz-dev libfontconfig1-dev libdbus-1-dev libvulkan1 mesa-vulkan-drivers zenity ffmpeg zip unzip
WGPU_TMP="$(mktemp -d)"
curl -fL https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip -o "$WGPU_TMP/wgpu.zip"
unzip -q "$WGPU_TMP/wgpu.zip" -d "$WGPU_TMP/runtime"
sudo install -D "$(find "$WGPU_TMP/runtime" -name webgpu.h -type f -print -quit)" /usr/local/include/webgpu/webgpu.h
sudo install -D "$(find "$WGPU_TMP/runtime" -name wgpu.h -type f -print -quit)" /usr/local/include/webgpu/wgpu.h
sudo install -D "$(find "$WGPU_TMP/runtime" -name libwgpu_native.so -type f -print -quit)" /usr/local/lib/libwgpu_native.so
sudo ldconfig
python3 -m venv .venv
source .venv/bin/activate
python -m pip install Pillow==11.3.0
export BLOOD_CC=clang-19 BLOOD_CPU=generic
bash scripts/build-blood-desktop-ui.sh --build-only
file desktop/ods-native blood-core/out/desktop/libdesqueeze.so
ODS_TEST_NATIVE_MEDIA=1 python -m unittest discover -s desktop -p 'test_blood_media_host.py' -v
bash scripts/build-blood-desktop-ui.sh
```

**Output:** `desktop/ods-native`, `blood-core/out/desktop/libdesqueeze.so`; graphical runtime/picker separately pending. Linux Zenity currently selects one file at a time.

</details>
<details>
<summary><b>6 · Windows x64 experimental geometry CLI (not native Blood GUI)</b></summary>

Use official Blood 0.0.26 compatible Windows toolchain (Clang/MSVC linker as required by Blood), Git, Python 3, FFmpeg and PowerShell 7. The already packaged Web V2 is the supported trial route; native Windows toolchain/runtime is not validated.

```powershell
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
$env:BLOOD_TOOLCHAIN = "0.0.26"
blood --version
.\scripts\build-local.ps1 blood-desktop
Get-FileHash -Algorithm SHA256 blood-core/out/desktop/desqueeze.dll
python desktop/desqueeze.py --help
# Use copied SDR media and a new, non-existing output path:
python desktop/desqueeze.py input.mp4 output.mp4 --library blood-core/out/desktop/desqueeze.dll --factor 1330 --preserve-height
```

**Output:** `blood-core/out/desktop/desqueeze.dll`, geometry-only CLI. Linux ARM64 / Termux remain conditional; no native Windows or Linux ARM64 installation package is provided by this RC.

</details>

## Architecture and evidence

- [blood-ui/](blood-ui/) — shared view, reducer, interaction and export protocol (official MIT `ui.kit`).
- [blood-core/](blood-core/) — geometry, alpha-aware bounded RGB/RGBA resampling and ABI.
- [app/](app/), [ios/](ios/), [web/blood/](web/blood/), [desktop/](desktop/) — thin platform host and media adapters.
- [Blood V2 design](docs/BLOOD_V2.md) · [Release checklist](docs/RELEASE-CHECKLIST.md) · [CI workflow](.github/workflows/blood-v2-integrated-release.yml) · [Issue #3](https://github.com/juhjuhx/OpenDeSqueeze/issues/3).

Known limitations: mobile-device interaction and codecs, native desktop window/runtime and Linux ARM64/Windows native builds, HDR/10-bit/VFR, audio sync, production signing and commercial acceptance are not certified by CI. Do not use unsupported modes or overwrite client material. Verify on your devices and actual workflow first. [Legacy v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) remains available. Project license: [LICENSE](LICENSE); upstream Blood MIT notices accompany the distributed host code.
