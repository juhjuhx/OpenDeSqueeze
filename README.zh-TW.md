<div align="center">

<img src="assets/opendesqueeze-banner.svg" width="780" alt="OpenDeSqueeze — Android 本機變形寬銀幕 Desqueeze">

# OpenDeSqueeze

**本機變形寬銀幕校正 · Blood 試用版 · Android／iOS／Web · 桌面原始碼建置**

[English](README.md) · [架構](docs/ARCHITECTURE.md) · [建置](BUILDING.md) · [貢獻指南](CONTRIBUTING.md)

</div>

## 下載與快速開始

[下載最新 Blood 試用版](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [舊 v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) · [所有版本](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [CI 建置狀態](https://github.com/juhjuhx/OpenDeSqueeze/actions)

安裝 APK 後，選取照片或影片、設定鏡頭倍率、確認輸出尺寸，再開始批次匯出。舊版更新前請確認簽章相容。

## Blood 試用通道

| 平台 | 交付方式 | 現有能力 |
| --- | --- | --- |
| **Android ARM64** | [GitHub 試用 APK](https://github.com/juhjuhx/OpenDeSqueeze/releases) | 照片／影片批次、Blood 幾何 JNI、MediaCodec。編碼器及 16 KiB 頁面相容性仍需依實機驗證；其他環境可能明示使用 Java 幾何。 |
| **iOS ARM64** | 同一預發行的未簽章 IPA | 原生 SwiftUI 多檔照片／影片、Blood 幾何、SDR JPEG/PNG／MP4/MOV。需 Apple 簽章才可安裝，實機播放及音畫同步未驗。 |
| **Web PWA** | 同一預發行的 Web ZIP | 瀏覽器本機照片／影片處理；影片套件目前使用 CDN，離線 App shell 不等於完全離線影片。 |
| **Windows／macOS／Linux／Mobile Linux** | [自行從原始碼建置](desktop/README.md) | Python/Tk GUI、FFmpeg SDR 單檔影片 CLI、原生 Blood 幾何。不提供安裝程式，也不假設所有平台均已試用。 |

每次整合分支的成功自動發布均使用 `preview-<來源 SHA>`，含對應產物、`SHA256SUMS`、JSON 清單。最新對應版本尚未出現在 Releases 就代表待建置，而非已交付。v0.1.1 是歷史 Java 預覽版。

**接案前試用檢核**：自有素材的直幅 4000×6000、1.33× Preserve Height → 5320×6000；另驗旋轉照片、帶聲音 SDR 影片、批次及取消、輸出尺寸／方向、正常速度播放音畫同步。iOS 照片以 SDR 輸出，能辨識的不支援／HDR 影片拒絕處理；HDR、多音軌與媒體品質另驗。請先備份客戶原始素材，勿將通過 CI 當實機或商業驗收。

### 終端機一行本地建置

以下指令都使用 `experimental/blood-rewrite` 開發分支。**Web 與 Android 是應用程式；Blood 目前產出幾何運算函式庫，不能當作完整 App 安裝。**

**Linux／macOS 建置 Web PWA**：需要 Node.js 22、Python 3。

~~~sh
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git && cd OpenDeSqueeze && bash scripts/build-local.sh web
~~~

產出 `dist/OpenDeSqueeze-Web.zip`。解壓至獨立目錄後（ZIP 根目錄就是應用檔案）執行 `python3 -m http.server 8765 --directory <解壓目錄>`，以 `http://localhost:8765` 開啟。影片轉檔仍依賴 CDN 載入 Mediabunny，目前不能宣稱完全離線轉檔。

**Linux／macOS 建置 Android APK**：需要 JDK 17、Gradle 9.5.0、Android SDK Platform 36、Build Tools 36.0.0。

~~~sh
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git && cd OpenDeSqueeze && bash scripts/build-local.sh android
~~~

產出 `app/build/outputs/apk/debug/app-debug.apk`。仍是既有 Android App 的 Debug APK；覆蓋安裝前應核對簽章。

**Windows PowerShell 7**：安裝 Git、Node.js 22 後可建置 Web；Android 另需 Gradle、SDK、JDK 與 Git Bash。

~~~powershell
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git && cd OpenDeSqueeze && .\scripts\build-local.ps1 web
~~~

如需 APK，可將末尾參數改成 `android`。

**Blood 共用核心**：需要 Blood 0.0.26。Linux／macOS 可執行 `bash scripts/build-local.sh core`；設定 `ANDROID_NDK_HOME` 後，`bash scripts/build-local.sh blood-android` 產出 Android ARM64 的 `libdesqueeze.so`。macOS＋Xcode 可用 `bash scripts/build-local.sh blood-ios` 產出 `Desqueeze.xcframework`。

**Blood 桌面幾何函式庫**：Linux x86-64／ARM64、Apple Silicon macOS 可執行 `bash scripts/build-local.sh blood-desktop`，輸出 `.so`／`.dylib`；Windows x64 可用 `./scripts/build-local.ps1 blood-desktop` 嘗試實驗性 `.dll` 建置，需有 Blood 與相容 MSVC 工具鏈。上述編譯產物是幾何函式庫；另已有 Python/Tk 桌面 GUI 與 FFmpeg SDR 單檔影片轉檔工具，依[桌面建置指南](desktop/README.md)啟動，不提供桌面安裝包。

**Blood WebAssembly 幾何模組**：安裝支援 wasm32 的 Clang、`wasm-ld` 與 Blood 後，執行 `bash scripts/build-local.sh blood-wasm`；Windows 可用 `./scripts/build-local.ps1 blood-wasm`，產出 `blood-core/out/wasm/desqueeze.wasm`。**目前 Web UI 尚未接入此模組。**

**限制**：桌面端採原始碼自行編譯與啟動，不提供安裝包；iOS 照片／影片預覽版需使用有效 Apple 簽章方能安裝；Android Termux、ARM64 Linux 的 SDK／AAPT2 主機相容性尚未驗證。完整 Blood 媒體轉檔引擎仍在開發中。詳見 [BUILDING.md](BUILDING.md)、[Web CI](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/web.yml)、[跨平台本地建置 CI](https://github.com/juhjuhx/OpenDeSqueeze/actions/workflows/local-build-matrix.yml)。

OpenDeSqueeze 是一個用途非常集中的 Android 小工具：把變形寬銀幕鏡頭拍出的 squeezed 照片與影片，在手機上直接做幾何校正。

工作流刻意保持簡單：

```text
選照片 / 影片
      ↓
選 1.33× / 1.55× / 1.8× / 2.0× / 自訂
      ↓
確認輸出尺寸與編碼
      ↓
批次 Export
```

媒體不需要上傳雲端，也不打包 FFmpeg。

## 現有功能

- Android SAF 多選照片與影片。
- 1.33×、1.50×、1.55×、1.80×、2.00× 與 1.01–3.00× 自訂倍率。
- Preserve Width：維持寬度、縮短高度，預設選項。
- Preserve Height：維持高度、增加寬度。
- JPEG / PNG / WebP Lossless 批次照片輸出。
- H.264 / AVC、H.265 / HEVC，以及平台允許時的 AV1。
- 透過 `MediaCodecList` 探測手機實際可用 Encoder。
- 不硬寫 Snapdragon / Dimensity / Exynos codec 名稱。
- 硬體編碼優先，實際 configure/start 失敗時繼續 fallback。
- 可保留原始壓縮音訊，不重新編碼。
- Foreground media-processing service 支援長時間批次工作。
- Manifest 不申請 `INTERNET`，目前沒有帳號、分析 SDK 或雲端上傳。

## 為什麼預設 Preserve Width

假設來源是：

```text
3840 × 2160
1.33× anamorphic
```

Preserve Width：

```text
3840 × 2160
      ↓
3840 × 1624
≈ 2.36:1
```

Preserve Height 則會得到約：

```text
5106 × 2160
```

兩者幾何校正方向相同，但 5106px 寬度容易超過手機硬體 Encoder 的尺寸能力，因此手機端預設 Preserve Width。

## 影片處理鏈

```text
MediaExtractor
      ↓
MediaCodec Decoder
      ↓
SurfaceTexture
      ↓
OpenGL ES Transform
      ↓
MediaCodec Encoder
      ↓
MediaMuxer
      ↓
MediaStore
```

照片走獨立的 `PhotoProcessor`；影片則由 `VideoTranscoder` 負責。

完整說明見 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

## 編碼器策略

Auto：

```text
硬體 HEVC
   ↓
硬體 AVC
   ↓
軟體 HEVC
   ↓
軟體 AVC
```

手機廠商回報 codec capability 不一定等同實際可啟動，因此 OpenDeSqueeze 還會在 runtime 真正 configure/start；失敗就換下一個候選。

NPU 並沒有一套跨 Android 廠商通用的影片編碼 API，因此本專案不做假的「NPU Encoder」按鈕，而是交給 Android MediaCodec 與 SoC vendor 的媒體堆疊處理。

## HDR

v0.1.x 的 HDR 是實驗功能。

預設會辨識常見 HDR metadata 並阻止直接處理，避免無聲地破壞 HDR。實驗模式可嘗試轉送 metadata，但目前 OpenGL ES path 還不能宣稱是完整驗證的 10-bit HDR pipeline。

## 安裝與建置

GitHub Releases 提供歷史 v0.1.1 debug preview 和後續 Blood 試用版；固定正式 release signing 尚未完成。

- 想直接測：[下載 Blood 試用 Release](https://github.com/juhjuhx/OpenDeSqueeze/releases)。
- 想自行建置：看 [BUILDING.md](BUILDING.md)。

### 舊版更新與自行編譯

舊版 Android 使用者請先完成匯出並備份資料。新版須維持 applicationId、相容簽章及適當的 versionCode，才可直接覆蓋安裝；目前 Blood 分支尚未通過此升級驗證。遇到簽章不符請勿直接解除安裝。

- [舊版升級與簽章檢查](BUILDING.md#upgrading-an-existing-android-installation)
- [Android 手機 Termux 本地建置](BUILDING.md#android-phone-termux-experimental)
- [手機 Linux 本地建置](BUILDING.md#mobile-linux-postmarketos-mobian-ubuntu-touch-and-similar)
- [iOS 核心與 Xcode 簽章限制](BUILDING.md#blood-core-and-ios)
- [Linux、macOS、Windows、Mobile Linux 桌面原始碼建置](BUILDING.md#native-desktop-source-preview)

目前 Termux／ARM64 Linux 建置仍需相容 SDK 工具，尚未實機驗證。iOS 有照片／影片預覽版原始碼，實機測試及簽章仍需驗證。桌面採自行編譯 Blood 函式庫，再啟動 Python/Tk GUI。

## 原始碼與 Fork

歡迎：

- Fork
- Issue
- 裝置相容性回報
- Pull Request
- 新 codec / 新格式 / UI 改進提案

請看 [CONTRIBUTING.md](CONTRIBUTING.md)。

### 授權

目前原始碼採自訂 MITNC-1.0 授權，包含使用者限制，並非標準 MIT 或 OSI 認可的開源授權。請閱讀 [LICENSE](LICENSE) 完整條款。歷史版本依其發布時的授權處理。

## Credits

目前專案由 `juhjuhx` 發起、整合與實機驗證。

開發過程使用 AI 工具協助架構、程式生成、除錯與文件整理；AI 工具的使用會在 [CONTRIBUTORS.md](CONTRIBUTORS.md) 中透明記錄，但合併進 repository 的程式碼責任仍由人類 maintainer 承擔。

研究過的外部開源專案與授權關係見 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。



## 桌面 CLI 預覽

[桌面轉檔工具](desktop/README.md) 使用 Blood C ABI 計算尺寸，透過 FFmpeg 輸出影片。Linux CI 包含實際轉檔測試；已有 Python/Tk GUI，尚無互動 GUI 實測及安裝包。



## 發布與本地編譯

[試用下載](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [CI 產物](https://github.com/juhjuhx/OpenDeSqueeze/actions) · [iOS 編譯](ios/README.md) · [桌面端說明](desktop/README.md)

```sh
git clone --branch experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
blood toolchain install 0.0.26
```

| 平台 | 本地指令 |
|---|---|
| Linux / ARM64 / macOS | `bash scripts/build-local.sh blood-desktop` |
| Windows | `pwsh -File scripts/build-local.ps1 blood-desktop` |
| iOS | `bash scripts/build-ios-preview.sh` |
| Web | `bash scripts/build-local.sh web` |
| Android | `bash scripts/build-local.sh android` |

桌面端需 Python 3、Tk、FFmpeg 與相容 Blood 工具鏈。執行 `python desktop/gui.py`，選擇 blood-core/out/desktop 內的原生函式庫。Windows 工具鏈仍屬實驗性；Mobile Linux 需自行確認 Tk 與 FFmpeg 套件相容性。iOS IPA 未簽章，目前支援 SDR 照片與影片匯出。正式下載以 Releases 實際存在的資產為準。
