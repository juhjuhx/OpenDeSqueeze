# Build OpenDeSqueeze Blood V2 / 自行編譯

These are the Blood V2 0.2.1 source build commands (available versions are determined by the latest published release listing), reconciled with the [integrated GitHub Actions workflow](.github/workflows/blood-v2-integrated-release.yml). The prior geometry-only preview remains a compatibility path, not the V2 build procedure. Production signing and physical-device validation are separate.

## Source and toolchain / 原始碼與工具鏈

1. Clone the repository and select an existing [release tag](https://github.com/juhjuhx/OpenDeSqueeze/releases) ([latest published release](https://github.com/juhjuhx/OpenDeSqueeze/releases/latest)), or stay on main for development.

```sh
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
git switch --detach <release-tag>
```

2. Install the official Blood toolchain. Download the installer from its official site and review it before running.

```sh
curl -fsSL https://blood-lang.org/install.sh -o /tmp/blood-install.sh
# Inspect /tmp/blood-install.sh before continuing.
sh /tmp/blood-install.sh
export PATH="$HOME/.blood/bin:$PATH"
blood toolchain install 0.0.26
export BLOOD_TOOLCHAIN=0.0.26
blood --version
bash scripts/build-local.sh core
```

CI fixes Blood 0.0.26 and upstream UI host commit `5e39bf1df33b6f948a10ad29dc8060682bf0233d`. Record `git rev-parse HEAD`, host architecture, tool versions and exit status. Do not use the old `experimental/blood-rewrite` checkout to compile V2.

中文：下載正式工具鏈並先讀安裝腳本；固定 0.0.26，從 Releases 的既有 tag 編譯可重現版本。開發用 main 可略過 detach。下面命令皆從專案根目錄執行。沒有 Gradle wrapper；不應用未驗證下載或繞過簽章。

## Android

**Host prerequisites:** Git, Bash, JDK 17, Gradle 9.5.0, Android SDK platform 36, Build Tools 36.0.0, a host-compatible Android NDK with ARM64 clang, zip/unzip, curl and Blood 0.0.26. CI uses Ubuntu 24.04 and its installed NDK; record the actual NDK revision rather than assuming arbitrary NDK versions are equivalent. AGP is 9.3.0. Full native UI requires Android API 28+ and ARM64.

Set the environment to installed SDK/NDK directories; the values below are placeholders.

```sh
export ANDROID_HOME="/actual/path/to/android-sdk"
export ANDROID_NDK_HOME="/actual/path/to/android-sdk/ndk/<installed-revision>"
sdkmanager --sdk_root="$ANDROID_HOME" "platforms;android-36" "build-tools;36.0.0"
java -version
gradle --version
bash scripts/test-blood-android-host.sh
bash scripts/build-blood-ui-android.sh
ODS_REQUIRE_BLOOD_UI=1 ODS_REQUIRE_BLOOD_PIXELS=1 ODS_REQUIRE_BLOOD_ANDROID=1 ODS_REQUIRE_16K_ANDROID=1 bash scripts/build-local.sh android
```

Output: `app/build/outputs/apk/debug/app-debug.apk`.

```sh
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose --print-certs app/build/outputs/apk/debug/app-debug.apk
"$ANDROID_HOME/build-tools/36.0.0/zipalign" -c -P 16 -v 4 app/build/outputs/apk/debug/app-debug.apk
unzip -l app/build/outputs/apk/debug/app-debug.apk
```

The 0.2.1 build also checks compiled launcher icon and exact version through `scripts/test-brand-icons.py`; the native iOS build checks bundle 0.2.1/build 2 and actual icon payload. The APK must contain `libdesqueeze.so`, `libdesqueeze_jni.so`, `libods_android.so`, `libods_pixels_jni.so` under `lib/arm64-v8a/`. CI additionally verifies the launcher and both native UI/pixel flags. `bash scripts/build-local.sh android` without native flags builds the compatibility path and is not proof of V2 integration. Android Studio can open the project with SDK 36 and JDK 17 after staging both native libraries via these scripts; use the complete native command to produce an equivalent candidate.

中文：先設定真正的 SDK、NDK 路徑，裝 JDK 17、Gradle 9.5.0、API 36 和 36.0.0 Build Tools；先跑原生 UI staging，再帶四個 ODS flags 編譯，確認四個 ARM64 動態函式庫、簽章與 16KiB ZIP alignment。16KiB 實機是否能正常運作依舊需真機驗收。不使用舊版無 flags 指令當作 V2 交付。

### Android installation and upgrade / 安裝與更新

Install via system APK installer or authorized `adb install -r app/build/outputs/apk/debug/app-debug.apk` only when the existing and new APK signatures/versions are compatible. Compare `apksigner verify --print-certs` results for the old and new packages. The 0.2.1 source keeps app ID `io.opendesqueeze`, versionCode 3 and versionName 0.2.1. The existing 0.2.0 tag remains historical; do not assume its debug certificate matches. Debug keys generated independently are not interchangeable. Back up client media, exports and settings; do not uninstall merely to force an update. A stable upgrade channel needs a persistent release key, higher version code and actual upgrade acceptance.

Windows/Termux/Mobile Linux: the supported CI path is desktop Linux. Git Bash or WSL only works if all host SDK/NDK/compiler tools run in that environment; x86-64 Linux AAPT2 is not automatically runnable on ARM64 Android/Bionic. Do not use random patched toolchains. Such paths are conditional, not verified.

中文：APK 不同簽章不能直接覆蓋。不為了強制安裝而卸載舊版、清資料，也不要公開私鑰。Termux／Mobile Linux 的 ARM64 主機 AAPT2、SDK、NDK 相容性尚未實測；可下載已建好的 ARM64 APK 使用。

## iOS

On Apple Silicon macOS with Xcode and iPhoneOS SDK, install Blood 0.0.26, Git, Python 3, zip/unzip. The CI uses macos-15; the app target is arm64 iOS 17.4.

```sh
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-path
bash ios/blood-host/build.sh
unzip -t dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
shasum -a 256 dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
```

Output: `dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa`. Script validates app plist, binary and exported symbols. **Unsigned IPA is not directly installable.** Use an authorized Apple signing/provisioning identity and match the app's entitlements/bundle identity. This repository does not ship credentials or claim a fully verified signing workflow. `bash scripts/build-local.sh blood-ios` builds the XCFramework only; not the V2 app.

中文：需要 Apple Silicon Mac + Xcode/SDK，執行血液語言原生 Host 指令產出 IPA，未簽章版本僅供開發者。真機安裝需 Apple 簽章與對應 provisioning；未驗證的簽署方式不應當成一般用戶安裝流程。

## Web

**Host prerequisites:** Git, Bash, Node.js 22, Python 3, Blood 0.0.26, Clang with wasm32 support, wasm-ld. Ubuntu: `sudo apt-get install clang lld`. On macOS provide a Clang/LLD toolchain that supports the WASM target and executable on PATH.

```sh
bash scripts/build-blood-web.sh
unzip -t dist/OpenDeSqueeze-Web.zip
mkdir -p /tmp/ods-web
unzip -q dist/OpenDeSqueeze-Web.zip -d /tmp/ods-web
python3 -m http.server 8765 --bind 127.0.0.1 --directory /tmp/ods-web
```

Open http://127.0.0.1:8765. ZIP contains shared UI `surface.wasm`, pixel engine `desqueeze.wasm` and JavaScript host. The exact browser smoke used in CI (run while the manual HTTP server is stopped):

```sh
smoke_dir="$(mktemp -d)"
npm install --prefix "$smoke_dir" --no-audit --no-fund playwright@1.56.1
"$smoke_dir/node_modules/.bin/playwright" install chromium
BLOOD_PLAYWRIGHT="$smoke_dir/node_modules/playwright/index.mjs" node scripts/check-blood-browser.mjs /tmp/ods-web
```

Linux Chromium may need the documented Playwright system dependencies (CI uses `install --with-deps chromium`). This tests browser photo export; video depends on WebCodecs and a pinned Mediabunny CDN dependency, not guaranteed fully offline. Do not claim WebGPU/HDR support. Browser output does not upload media. Windows can extract the Web ZIP and run `py -3 -m http.server 8765 --bind 127.0.0.1 --directory <extracted-dir>`.

**Important:** `scripts/build-local.sh web` and PowerShell `./scripts/build-local.ps1 web` package the legacy PWA, not the shared Blood V2 WASM UI. Their output filename is similar; keep separate artifacts.

中文：安裝 Node 22、Python、Blood 及 WASM Clang/LLD 後執行 build-blood-web.sh。解壓 ZIP、用 HTTP 伺服器開啟網頁；不可只雙擊 HTML。Chromium 的照片匯出 smoke 有明確測試，影片依 WebCodecs／CDN 相依套件，不能宣稱全面離線或影片已驗畢。舊 PWA 指令仍保留，但與 V2 不同。

## Desktop

Only macOS ARM64 and Linux x86-64 native desktop candidates are distributed in the RC. Linux ARM64 underlying library build can be attempted; Windows geometry-only source path is experimental. Native GUI interaction/picker/device rendering is a separate acceptance gate from CI's native photo/video codec tests.

### macOS ARM64

Requirements: Xcode / Command Line Tools 16.3+ (CI: macos-15), Git, Python 3.12, Pillow 11.3.0, FFmpeg/ffprobe and Blood 0.0.26.

```sh
brew install ffmpeg
python3 -m venv .venv
source .venv/bin/activate
python -m pip install Pillow==11.3.0
export BLOOD_CPU=generic
bash scripts/build-blood-desktop-ui.sh --build-only
ODS_TEST_NATIVE_MEDIA=1 python -m unittest discover -s desktop -p 'test_blood_media_host.py' -v
bash scripts/build-blood-desktop-ui.sh
```

### Linux x86-64

Ubuntu 24.04 CI installs the following dependencies for the official upstream graphical runtime, plus Python 3.12/Pillow 11.3.0:

```sh
sudo apt-get update
sudo apt-get install -y clang-19 lld-19 libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev libfreetype6-dev libharfbuzz-dev libfontconfig1-dev libdbus-1-dev libvulkan1 mesa-vulkan-drivers zenity ffmpeg zip unzip
```

Install the official [wgpu-native v29.0.1.1](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1) x86-64 runtime. The CI downloads `wgpu-linux-x86_64-release.zip` and installs its two headers in `/usr/local/include/webgpu/` and `libwgpu_native.so` in `/usr/local/lib/`. Review the upstream asset before installing; only use architecture-matching files. These are system-level installs; consult the OS package manager/official upstream docs for alternatives.

```sh
# From a freshly extracted official wgpu-native release directory:
sudo install -D "$(find . -name webgpu.h -type f -print -quit)" /usr/local/include/webgpu/webgpu.h
sudo install -D "$(find . -name wgpu.h -type f -print -quit)" /usr/local/include/webgpu/wgpu.h
sudo install -D "$(find . -name libwgpu_native.so -type f -print -quit)" /usr/local/lib/libwgpu_native.so
sudo ldconfig
```

Back at OpenDeSqueeze root:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install Pillow==11.3.0
export BLOOD_CC=clang-19 BLOOD_CPU=generic
bash scripts/build-blood-desktop-ui.sh --build-only
ODS_TEST_NATIVE_MEDIA=1 python -m unittest discover -s desktop -p 'test_blood_media_host.py' -v
bash scripts/build-blood-desktop-ui.sh
```

Outputs: `desktop/ods-native` plus `blood-core/out/desktop/libdesqueeze.dylib` (macOS) or `libdesqueeze.so` (Linux). To run a downloaded desktop archive, install the same runtime dependencies and run `bash launch-native.sh` within the extracted folder, using your Python environment's interpreter if needed: `ODS_DESKTOP_PYTHON=/path/to/python bash launch-native.sh`. Never relabel this archive as a signed installer. Linux file dialogs use Zenity. Native desktop media path supports bounded SDR 8-bit CFR, rejects HDR, incompatible VFR and unsupported codec settings; use original clips and verify audio/geometry.

中文版：Apple Silicon macOS 裝 FFmpeg、Xcode 與 Pillow 11.3.0；Linux x64 另需要上面的圖形／Vulkan／wgpu-native v29.0.1.1 官方 runtime 與 Zenity。發行 ZIP 不內含這些系統函式庫，解壓後先完成依賴配置，再執行 launch-native.sh。CI 有實際影像核心與媒體轉換測試，但原生視窗、選檔及硬體 GPU 仍需實機驗收。HDR/10-bit/VFR 等不可用時會拒絕，不應默認假裝正常轉換。

### Windows and other architectures (experimental) / Windows 及其他架構

Install PowerShell 7, official Blood 0.0.26 compatible toolchain, Git, Clang/MSVC linker as required by Blood, Python and FFmpeg for CLI. From the repository root:

```powershell
$env:BLOOD_TOOLCHAIN = "0.0.26"
.\scripts\build-local.ps1 blood-desktop
python desktop/desqueeze.py --help
python desktop/desqueeze.py input.mp4 output.mp4 --library blood-core/out/desktop/desqueeze.dll --factor 1330 --preserve-height
```

This produces a geometry DLL and uses a legacy SDR FFmpeg CLI; it is **not a native Blood GUI**. It remains conditional pending a real hosted/native verification. The already packaged Web V2 is the recommended Windows trial. Linux ARM64 can attempt `bash scripts/build-local.sh blood-desktop` with the compatible upstream runtime, but the RC has no verified ARM64 native desktop archive.

## Verify / 驗收

The [integrated workflow](.github/workflows/blood-v2-integrated-release.yml) builds the required five candidate packages with actual Android JNI/launcher and alignment checks, iOS native ARM64 archive, browser photo-export smoke, and desktop native codec tests. It packages the exact source SHA, asset names and hashes in manifest/SHA256SUMS. A versioned RC is distinct from a stable release. See [RELEASE-CHECKLIST.md](docs/RELEASE-CHECKLIST.md). Physical Android/iPhone test, production signing, platform-native GUI, HDR/VFR/codec/audio/upgrade testing and actual client-media acceptance are separate and cannot be inferred from CI.

中文：完整建置交給 GitHub Actions，單一 SHA 五個資產與雜湊一致才發候選版。正式版仍須真機、簽章、升級和影像品質等證據。
