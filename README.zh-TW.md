<div align="center">
<img src="assets/opendesqueeze-banner.png" width="780" alt="OpenDeSqueeze 變形鏡頭工具">
<h1>OpenDeSqueeze · Blood V2 · 0.2.1</h1>
<p>本機處理的變形鏡頭照片及影片還原 · 共用 Blood 介面與像素核心</p>
<p><a href="README.md">English</a> · <a href="BUILDING.md">原始碼建置</a> · <a href="https://github.com/juhjuhx/OpenDeSqueeze/releases/latest">下載</a></p>
</div>

使用變形鏡頭拍攝後，選擇倍率、保持寬度或高度並匯出新檔案，無需將媒體上傳到伺服器。V2 的共用畫面、狀態、畫幅及有邊界檢查的 RGB/RGBA 像素重採樣以 Blood 實作；選檔、影音解碼與編碼仍由各平台原生 API 負責。

## 介面與實際工作流程

### 真實 Web 畫面（Chromium 實際測試）

<table>
<tr><th>尚未選擇檔案</th><th>合成照片匯出成功</th></tr>
<tr><td><img src="docs/assets/web-ui-fixed-440-start.png" width="260" alt="實際 Blood Web UI 尚未選擇媒體，匯出按鈕停用"></td><td><img src="docs/assets/web-ui-fixed-440-result.png" width="260" alt="實際 Blood Web UI 合成照片匯出成功，顯示 1 成功與 JPEG 下載連結"></td></tr>
</table>

上圖為修正後的 [GitHub-hosted Chromium 實測 52761566417](https://github.com/juhjuhx/OpenDeSqueeze/actions/runs/52761566417) 原始未修飾截圖。360、440、1280px 均驗過完整標題、1.33×、STATUS 並實際匯出合成 PNG → JPEG（16×12）。影片設定仍需在操作區下滑；這是 Web 版的實測，不代表手機／桌面原生畫面已驗收。[三種寬度、截圖及證據](docs/USER_GUIDE.md#real-web-capture--實際-web-畫面)。

### 修正前歷史操作錄影（6 秒、無聲）

[<img src="docs/assets/web-ui-demo-preview.gif" width="320" alt="真實 Web 操作錄影：選擇合成 PNG、保持寬度、1.33 倍、匯出並下載 JPEG">](docs/assets/web-ui-demo.webm)

[下載原始 WebM 錄影（330 KiB）](docs/assets/web-ui-demo.webm) · [GitHub Actions 實測紀錄](https://github.com/juhjuhx/OpenDeSqueeze/actions/runs/52759987986) · [錄影來源與雜湊](docs/assets/web-ui-video-evidence.json)。

影片為實際 Chromium 選檔與匯出過程；程式生成的 16×16 PNG 轉為 16×12 JPEG，非真實人物或客戶素材，非原生手機／桌面驗收。動畫為原錄影降採樣預覽（無聲），440px 原始視窗部分文字截斷如實保留；此錄影早於上述窄版修正，不是 0.2.1 修正後畫面。

### 控制元件示意

![Blood 共用操作介面示意圖](docs/assets/shared-ui-control-map.svg)

*依原始碼實際操作元件繪製，並非真實截圖或即時照片預覽。* 支援的各平台共用以下五區：

1. **Source media（來源）**：選擇／替換媒體，顯示選檔摘要，依主機能力批量匯出。
2. **Lens factor（鏡頭倍率）**：1.25×、1.33×、1.50×、1.55×、1.80×、2.00× 預設，及 1.01–3.00× 自訂滑桿。
3. **Photo output（照片）**：JPEG、PNG、WebP，80–100% 品質；依平台實際格式能力。
4. **Video output（影片）**：Auto、H.264、HEVC、AV1，4–100Mbps；保留音軌預設開啟、HDR 預設關閉，不支援設定時明確拒絕。
5. **STATUS / Export（狀態／匯出）**：先選檔才可匯出，工作中鎖定控制，確認成功／失敗數與新檔。

![直幅 1.33 倍保持高度或寬度的幾何示意](docs/assets/desqueeze-geometry.svg)

還原變形鏡頭壓縮的水平比例，不是換成任意電影畫面，不會增加原始拍攝細節。核心將尺寸向下對齊偶數。以 4000 × 6000 照片為例，1.33× + 保持高度預期 **5320 × 6000**，保持寬度預期 **4000 × 4510**。此為運算示例，不等於各平台實機都已驗證。

### 照片示例

選擇備份的 4000 × 6000 直幅照片 → **1.33×** → 打開 **Preserve height** → JPEG 95%（透明素材選受支援的 PNG）→ **Export selected media**。新檔檢查 5320 × 6000、方向及物體比例。實際 Web Chromium smoke 已透過合成圖、系統選檔器、Blood UI 點擊並下載 JPEG。[完整照片指南與證據](docs/USER_GUIDE.md#3-walkthrough-portrait-jpeg--直幅照片)。

### 影片示例

選擇含音軌的短 1920 × 1080 SDR 8-bit CFR 測試片 → **1.33×**、Preserve height 關閉（保持寬度）→ 預期 1920 × 812 → H.264/16Mbps 或 Auto、音軌 ON、HDR OFF → 匯出。核對長度、尺寸、播放及音畫同步。**iOS 僅接受 Auto、預設 16 控制值（由平台決定實際位元率）、音軌 ON、SDR**。Web 需 WebCodecs/CDN；桌面原生 SDR 路徑拒絕 HDR／VFR／高 bit depth，不可假稱示例就是裝置支援。

Android 匯出至 Pictures/OpenDeSqueeze 或 Movies/OpenDeSqueeze；Web 表單下方提供下載連結；iOS 以系統分享結果儲存；桌面原生版選擇匯出資料夾。[圖解手冊：照片、影片、倍率、檔案位置與限制](docs/USER_GUIDE.md)。

## 下載與安裝

本文件對應 **Blood V2 0.2.1 原始碼**，Android 0.2.1/code 3、iOS 0.2.1/build 2。正式可下載版本以 [最新正式發行](https://github.com/juhjuhx/OpenDeSqueeze/releases/latest) 為準；如 0.2.1 尚未出現，可先使用已發布的 [v0.2.0](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.2.0)，或從 [完整發行清單](https://github.com/juhjuhx/OpenDeSqueeze/releases) 選擇實際存在的 `v0.2.1-rc.*`。下載同一版本的 `manifest.json`、`SHA256SUMS`。CI 綠色不是實機、正式簽章或商業驗收。

| 平台 | 下載檔案 | 安裝與限制 |
| --- | --- | --- |
| Android ARM64、API 28+ | `OpenDeSqueeze-Android-Blood-native-debug.apk` | 系統 APK 安裝器，為 debug 簽章；覆蓋前核對簽章，實機待驗。 |
| iOS ARM64、iOS 17.4+ | `OpenDeSqueeze-iOS-Blood-native-unsigned.ipa` | 開發者未簽章封裝，需 Apple 簽章與 provisioning，不能直接安裝。 |
| Web（手機／桌面瀏覽器） | `OpenDeSqueeze-Web.zip` | 解壓並經 HTTP(S) 開啟；Chromium 照片匯出 smoke 已驗，影片依賴 WebCodecs 與鎖定版本 Mediabunny。 |
| macOS Apple Silicon | `OpenDeSqueeze-Blood-v2-desktop-macos-arm64.zip` | 解壓、裝 Python/Pillow、FFmpeg，執行 `bash launch-native.sh`；原生視窗與實機待驗。 |
| Linux x86-64 | `OpenDeSqueeze-Blood-v2-desktop-linux-x64.zip` | 解壓、裝 Python/Pillow、FFmpeg 與官方圖形 runtime（見[配置](BUILDING.md#desktop)），執行 `bash launch-native.sh`；原生視窗待驗。 |
| Windows x64／其他 Linux 架構 | Web ZIP／原始碼 | 可用支援的瀏覽器，另有實驗性幾何 DLL／source build；本 RC 未交付已驗證 Windows 原生安裝器及 Linux ARM64 原生包。 |

下載後請先驗證 SHA-256。若下載全套五個封裝與 SHA256SUMS，執行：

```sh
sha256sum -c SHA256SUMS          # Linux
shasum -a 256 -c SHA256SUMS      # macOS
```

Windows PowerShell 可用 `Get-FileHash -Algorithm SHA256 .\OpenDeSqueeze-Web.zip`，與檔案對應的 digest 比對。只下載單一平台檔案時，比對其單項 digest 即可。

**Android 更新注意：** 不要為了強制更新而解除安裝。先備份匯出圖像、影片及應用設定。套件 ID `io.opendesqueeze`，versionCode 3 / versionName 0.2.1。用 `apksigner verify --print-certs file.apk` 核對新舊簽章；不同 debug 金鑰不能覆蓋安裝。正式更新管道需要固定簽章金鑰與真實舊版本升級測試。

**Web 快速使用：**

```sh
python3 -m http.server 8765 --bind 127.0.0.1 --directory <解壓目錄>
# 瀏覽器開啟 http://127.0.0.1:8765
```

Windows 改用 `py -3 -m http.server 8765 --bind 127.0.0.1 --directory <解壓目錄>`。不要直接雙擊 HTML 檔。App shell 本機執行，影片可載入鎖定版本的 CDN 相依套件，媒體不會被上傳。

## 操作指南

1. 選擇一張或多張照片／影片。第一次先使用備份照片及短時間 SDR 影片。
2. 選擇變形倍率 **1.01–3.00×**（如 1.33×、1.5×、2×）。
3. **保持高度**（增加寬度）或**保持寬度**（減少高度）。直幅 4000 × 6000，選 1.33×、保持高度，預期為 5320 × 6000。
4. 設置 JPEG/PNG/WebP 品質與影片編碼、位元率、音軌；依主機實際支援能力使用，不支援時應明確拒絕而非默默降級。
5. 匯出到新目錄，比對尺寸、方向、顏色、音畫同步及原片。

## 原始碼自行建置

以既有 Release tag 固定版本，或使用 `main` 進行開發；不要再用舊版 experimental/blood-rewrite 分支來建 V2。

```sh
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
TAG=v0.2.1 # 若需要已存在的 RC，請自行指定該 tag
# 0.2.1 尚未發布時，使用已存在的 v0.2.0。
if ! git rev-parse --verify --quiet "refs/tags/$TAG" >/dev/null; then TAG=v0.2.0; fi
git switch --detach "$TAG"
```

先安裝 [Blood 0.0.26](https://blood-lang.org/) 與目標平台相依工具。詳細設定、命令、驗證與輸出路徑請見 [BUILDING.md（含中文指南）](BUILDING.md)。

| 目標 | 於專案根目錄執行 | 產物 |
| --- | --- | --- |
| 核心測試 | `bash scripts/build-local.sh core` | Blood test/check/lint |
| Android 完整 Blood 原生版 | 先 `bash scripts/build-blood-ui-android.sh`，再 `ODS_REQUIRE_BLOOD_UI=1 ODS_REQUIRE_BLOOD_PIXELS=1 ODS_REQUIRE_BLOOD_ANDROID=1 ODS_REQUIRE_16K_ANDROID=1 bash scripts/build-local.sh android` | `app/build/outputs/apk/debug/app-debug.apk` |
| iOS 原生版（macOS/Xcode） | `bash ios/blood-host/build.sh` | `dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa` |
| Web Blood V2 | `bash scripts/build-blood-web.sh` | `dist/OpenDeSqueeze-Web.zip` |
| Linux/macOS 原生介面 | `bash scripts/build-blood-desktop-ui.sh --build-only`；去掉參數即可啟動 | `desktop/ods-native` 與平台動態函式庫 |
| Windows 幾何 DLL（實驗） | `pwsh ./scripts/build-local.ps1 blood-desktop` | `blood-core/out/desktop/desqueeze.dll`，非原生 GUI |

Windows 可直接使用已驗證的 Web ZIP。簡易 `build-local.sh web` 或 `build-local.ps1 web` 是保留的舊版 PWA，**不是** Blood V2 WASM UI。原生 Windows、Termux、Linux ARM64 需額外驗證。

### 各平台快速建置（不用展開）

先完成下方完整指令的環境安裝；下列直接從 repo 根目錄執行，並以各平台實際工具鏈為準。

#### Android ARM64（Linux SDK/NDK、JDK 17、Gradle 9.5.0）

```sh
bash scripts/build-blood-ui-android.sh
ODS_REQUIRE_BLOOD_UI=1 ODS_REQUIRE_BLOOD_PIXELS=1 ODS_REQUIRE_BLOOD_ANDROID=1 ODS_REQUIRE_16K_ANDROID=1 bash scripts/build-local.sh android
# app/build/outputs/apk/debug/app-debug.apk
```

#### iOS ARM64（Apple Silicon macOS / Xcode）

```sh
bash ios/blood-host/build.sh
# dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
```

#### Web（Node 22、Clang + wasm-ld）

```sh
bash scripts/build-blood-web.sh
# dist/OpenDeSqueeze-Web.zip
```

#### macOS ARM64（Xcode CLT、Python/Pillow、FFmpeg）

```sh
BLOOD_CPU=generic bash scripts/build-blood-desktop-ui.sh --build-only
bash scripts/build-blood-desktop-ui.sh
# desktop/ods-native
```

#### Linux x86-64（Clang 19、wgpu-native、Python/Pillow、FFmpeg）

```sh
BLOOD_CC=clang-19 BLOOD_CPU=generic bash scripts/build-blood-desktop-ui.sh --build-only
BLOOD_CC=clang-19 bash scripts/build-blood-desktop-ui.sh
# desktop/ods-native
```

#### Windows x64（預覽用途建議 Web；原生幾何 DLL 未驗收）

```powershell
$env:BLOOD_TOOLCHAIN = "0.0.26"
.\scripts\build-local.ps1 blood-desktop
# blood-core/out/desktop/desqueeze.dll
```

### 可直接複製的完整編譯指令

下方直接列出整合 GitHub Actions 所使用的建置路徑；按目標安裝必要工具。更多環境差異與錯誤復原請參考 [BUILDING.md](BUILDING.md)。

<details>
<summary><b>0 · 共用原始碼與 Blood 0.0.26</b></summary>

Linux/macOS 需 Git、Bash、Python 3。下方已知預覽 tag 是可重現的範例；可將變數換成 Releases 中實際存在的更新 RC。

```sh
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
TAG=v0.2.1 # 若需要已存在的 RC，請自行指定該 tag
# 0.2.1 尚未發布時，使用已存在的 v0.2.0。
if ! git rev-parse --verify --quiet "refs/tags/$TAG" >/dev/null; then TAG=v0.2.0; fi
git switch --detach "$TAG"  # 開發 main 時略過
curl -fsSL https://blood-lang.org/install.sh -o /tmp/blood-install.sh
# 確認官方安裝腳本內容後再執行。
sh /tmp/blood-install.sh
export PATH="$HOME/.blood/bin:$PATH" BLOOD_TOOLCHAIN=0.0.26
blood toolchain install 0.0.26
blood --version
bash scripts/build-local.sh core
git rev-parse HEAD
```

</details>
<details>
<summary><b>1 · Android ARM64 原生 APK（Linux 桌面工具鏈）</b></summary>

安裝 JDK 17、Gradle 9.5.0（無 wrapper）、Android SDK CLI、API 36 + Build Tools 36.0.0、相容 NDK、Git、Bash、curl、zip/unzip、Blood 0.0.26。先將 SDK/NDK 路徑改成實際安裝路徑，原生 UI 需 API 28+。

```sh
export ANDROID_HOME="$HOME/Android/Sdk" # 若不同請修改
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/REPLACE_WITH_INSTALLED_REVISION"
# 確認 sdkmanager 在 PATH 中。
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

**產物：** `app/build/outputs/apk/debug/app-debug.apk`，含四個 ARM64 Blood 函式庫；debug 簽章，不可為了覆蓋不相容簽章而解除安裝舊版。

</details>
<details>
<summary><b>2 · iOS ARM64 開發者 IPA（Apple Silicon macOS/Xcode）</b></summary>

安裝 Xcode 與 iPhoneOS SDK、Python 3、Git、Bash、zip/unzip、指定 Blood 版本。目標 iOS 17.4+。

```sh
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-path
bash ios/blood-host/build.sh
unzip -t dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
shasum -a 256 dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa
```

**產物：** `dist/OpenDeSqueeze-iOS-Blood-native-unsigned.ipa`。未簽章，必須 Apple 簽章與 provisioning，不可直接安裝。

</details>
<details>
<summary><b>3 · Web Blood V2 WASM App（Linux/macOS）</b></summary>

安裝 Node.js 22、Python 3、Git、Bash、Clang wasm32、wasm-ld、unzip、Blood 0.0.26（Ubuntu：`sudo apt-get install clang lld`；macOS 使用相容 Clang/LLD）。務必用 V2 腳本，不要使用舊 PWA target。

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

開啟 http://127.0.0.1:8765。**產物：** `dist/OpenDeSqueeze-Web.zip`，含 `surface.wasm` 與 `desqueeze.wasm`。

</details>
<details>
<summary><b>4 · macOS ARM64 原生桌面候選</b></summary>

需要 Xcode CLT 16.3+、Git、Python 3.12、Pillow 11.3.0、FFmpeg/ffprobe、Blood 0.0.26。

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

**產物：** `desktop/ods-native`、`blood-core/out/desktop/libdesqueeze.dylib`。原生視窗／實機另待驗，下載 ZIP 以 `bash launch-native.sh` 啟動。

</details>
<details>
<summary><b>5 · Linux x86-64 原生桌面候選（Ubuntu 24.04 CI 配置）</b></summary>

安裝 Git、Bash、Python 3.12、venv、Pillow、ffmpeg、Blood 0.0.26。需官方 wgpu-native v29.0.1.1，先確認封裝與系統級安裝內容；架構必須對應。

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

**產物：** `desktop/ods-native`、`blood-core/out/desktop/libdesqueeze.so`；圖形視窗與選檔仍待實機驗證。Linux Zenity 目前單次選一檔。

</details>
<details>
<summary><b>6 · Windows x64 實驗性幾何 CLI（非原生 Blood GUI）</b></summary>

需要官方 Blood 0.0.26 相容 Windows 工具鏈（依 Blood 要求的 Clang/MSVC linker）、Git、Python 3、FFmpeg、PowerShell 7。建議先使用已封裝的 Web V2；Windows 原生工具鏈及 runtime 尚未驗證。

```powershell
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
$env:BLOOD_TOOLCHAIN = "0.0.26"
blood --version
.\scripts\build-local.ps1 blood-desktop
Get-FileHash -Algorithm SHA256 blood-core/out/desktop/desqueeze.dll
python desktop/desqueeze.py --help
# 使用備份 SDR 素材與全新的輸出路徑：
python desktop/desqueeze.py input.mp4 output.mp4 --library blood-core/out/desktop/desqueeze.dll --factor 1330 --preserve-height
```

**產物：** `blood-core/out/desktop/desqueeze.dll`，僅幾何 CLI。Linux ARM64／Termux 有條件使用，RC 未有 Windows／Linux ARM64 原生安裝包。

</details>

## 架構、驗證與限制

- [blood-ui/](blood-ui/)：共用畫面、狀態、操作事件及輸出契約，採官方 MIT `ui.kit`。
- [blood-core/](blood-core/)：統一幾何、有界 RGB/RGBA 像素重採樣與 ABI。
- [app/](app/)、[ios/](ios/)、[web/blood/](web/blood/)、[desktop/](desktop/)：各平台薄型 Host 與媒體介接。
- [架構說明](docs/BLOOD_V2.md) · [發行檢核](docs/RELEASE-CHECKLIST.md) · [CI workflow](.github/workflows/blood-v2-integrated-release.yml) · [後續工程工單 #3](https://github.com/juhjuhx/OpenDeSqueeze/issues/3)。

已知限制：手機實機操作及編碼、桌面原生視窗／執行環境、Linux ARM64／Windows 原生建置、HDR／10-bit／VFR、音畫同步、正式簽章和接案交付未因 CI 成功就獲得認證。請先用實際裝置及備份素材確認，再承接商業案件。歷史 [v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) 保留。專案授權 [LICENSE](LICENSE)，分發同時附上 Blood MIT 授權資訊。
