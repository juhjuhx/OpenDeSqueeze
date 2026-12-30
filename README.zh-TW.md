<div align="center">
<img src="assets/opendesqueeze-banner.svg" width="780" alt="OpenDeSqueeze 變形鏡頭工具">
<h1>OpenDeSqueeze · Blood V2</h1>
<p>同一套 Blood 介面與影像核心 · 本機變形鏡頭還原</p>
<p><a href="README.md">English</a> · <a href="docs/BLOOD_V2.md">架構與限制</a> · <a href="https://github.com/juhjuhx/OpenDeSqueeze/releases">下載</a></p>
</div>

## V2 重寫內容

這一版不只是把畫幅公式改為 Blood，而是將產品的操作介面、狀態、工單派發以及像素重採樣都抽成共用 Blood 程式。系統選檔、硬體解碼／編碼與容器等仍由各平台 API 負責，不能假稱全部系統層程式都改成 Blood。

| 平台 | 候選交付 | 注意事項 |
| --- | --- | --- |
| Android ARM64 | 原生 Blood View + JNI 核心 | Debug APK；原生 UI API 28+，影片使用系統 MediaCodec，實機待驗。 |
| iOS ARM64 | 原生 UIKit／Metal Blood UI | IPA 未簽章，需要 Apple 簽章才能安裝。 |
| Web | 共用 Blood WASM UI、像素 WASM | 透過 HTTP(S) 啟用；影片需要 WebCodecs 與有版本鎖定的 Mediabunny。 |
| macOS / Linux | 共用 Blood 桌面 UI | 需要對應系統圖形／媒體依賴，編譯成功不等於已實機操作。 |
| Windows | 相容 CLI、上游原生 UI 實驗性 | 本輪不聲稱已提供原生 Blood 安裝器。 |

只有整合版同一 SHA 的必要 GitHub Actions 全數通過，才建立不可覆寫的預覽 Release，包含 SHA256SUMS 和 manifest。舊的 [幾何核心試用版](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/preview-367b041a5f2cb13e4d3b62adc49c4478e934e255) 與 [歷史 v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) 仍保留。

## 使用方式

1. 選擇一張或多張照片／影片。
2. 選擇你的變形鏡頭倍率（常見預設、1.01–3.00× 自訂）。
3. 保持寬度縮短高度，或保持高度增加寬度。
4. 設置照片格式／品質、影片編碼／位元率、是否保留音軌。
5. 本機匯出，先用備份的照片、短 SDR 影片測試實際輸出。

Web 版解壓後可使用 `python3 -m http.server 8765 --directory <解壓目錄>`。桌面版請參照 `desktop/BLOOD_NATIVE.md` 與 ZIP 內建置回執。媒體在本機處理，不上傳。

## 工程架構

- `blood-ui/`：畫面、控制元件、狀態以及共用事件／匯出契約。採官方 MIT `ui.kit`，編譯器固定 0.0.26。
- `blood-core/`：統一畫幅計算與有邊界檢查的 RGB/RGBA 重採樣。
- `app/`、`ios/`、`web/blood/`、`desktop/`：各平台薄型 UI Host／媒體介接。
- [V2 工程詳細說明](docs/BLOOD_V2.md)；專案授權見 [LICENSE](LICENSE)。

正式接案使用前須另外驗證實際照片與影片、音畫同步、HDR、裝置編碼能力、真機交互和簽章。不同平台不會因共享 UI 就自動具有相同硬體功能。
