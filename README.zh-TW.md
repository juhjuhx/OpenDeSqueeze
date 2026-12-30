<div align="center">
<img src="assets/opendesqueeze-banner.svg" width="780" alt="OpenDeSqueeze 變形鏡頭工具">
<h1>OpenDeSqueeze · Blood V2</h1>
<p>本機處理的變形鏡頭照片及影片還原 · 共用 Blood 介面與像素核心</p>
<p><a href="README.md">English</a> · <a href="BUILDING.md">原始碼建置</a> · <a href="https://github.com/juhjuhx/OpenDeSqueeze/releases">下載</a></p>
</div>

使用變形鏡頭拍攝後，選擇倍率、保持寬度或高度並匯出新檔案，無需將媒體上傳到伺服器。V2 的共用畫面、狀態、畫幅及有邊界檢查的 RGB/RGBA 像素重採樣以 Blood 實作；選檔、影音解碼與編碼仍由各平台原生 API 負責。

## 下載與安裝

到 [GitHub Releases](https://github.com/juhjuhx/OpenDeSqueeze/releases) 選最新版 **Blood V2 發行候選**（`v0.2.0-rc.*`）與同一版本的 `manifest.json`、`SHA256SUMS`。既有驗過的版本：[Blood V2 b2d2a68](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/preview-bloodv2-b2d2a687df812c52bc458a37f049c3cfa422de70)。版本化 RC 由同一份原始碼於 GitHub 建置；綠色 CI 不代表真機、商業驗收已過。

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

**Android 更新注意：** 不要為了強制更新而解除安裝。先備份匯出圖像、影片及應用設定。套件 ID `io.opendesqueeze`，versionCode 2 / versionName 0.2.0-preview。用 `apksigner verify --print-certs file.apk` 核對新舊簽章；不同 debug 金鑰不能覆蓋安裝。正式更新管道需要固定簽章金鑰與真實舊版本升級測試。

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
git switch --detach <release-tag>  # 從 Releases 選擇已存在的 tag，開發 main 時略過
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

## 架構、驗證與限制

- [blood-ui/](blood-ui/)：共用畫面、狀態、操作事件及輸出契約，採官方 MIT `ui.kit`。
- [blood-core/](blood-core/)：統一幾何、有界 RGB/RGBA 像素重採樣與 ABI。
- [app/](app/)、[ios/](ios/)、[web/blood/](web/blood/)、[desktop/](desktop/)：各平台薄型 Host 與媒體介接。
- [架構說明](docs/BLOOD_V2.md) · [發行檢核](docs/RELEASE-CHECKLIST.md) · [CI workflow](.github/workflows/blood-v2-integrated-release.yml) · [後續工程工單 #3](https://github.com/juhjuhx/OpenDeSqueeze/issues/3)。

已知限制：手機實機操作及編碼、桌面原生視窗／執行環境、Linux ARM64／Windows 原生建置、HDR／10-bit／VFR、音畫同步、正式簽章和接案交付未因 CI 成功就獲得認證。請先用實際裝置及備份素材確認，再承接商業案件。歷史 [v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) 保留。專案授權 [LICENSE](LICENSE)，分發同時附上 Blood MIT 授權資訊。
