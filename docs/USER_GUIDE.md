# OpenDeSqueeze Blood V2 — photo & video handbook / 照片與影片操作手冊

[Download](https://github.com/juhjuhx/OpenDeSqueeze/releases) · [English README](../README.md) · [繁體中文 README](../README.zh-TW.md) · [Build from source](../BUILDING.md)

This handbook documents the shared UI and actual adapter contracts at source `22f7e05f8b15cfce8f7b09dcdda76cd117b34c6e`. The diagrams below are synthetic vector illustrations, not photographs, product screenshots or physical-device evidence. A CI build is not a device or commercial acceptance.

本手冊依上述原始碼實際操作元件與平台介接條件撰寫。向量示意圖為自行製作的教學圖，不是實拍照片、真實畫面截圖或真機通過證據。裝置與編碼功能依實測為準。

## 1. The operation screen / 操作介面

![Labelled source-based control map, not a screenshot](assets/shared-ui-control-map.svg)

*Illustrative map derived from the shared Blood UI. Layout, scrolling and typography can differ by host. The shared screen shows the selection summary, settings and status; it does not display a live visual before/after preview.*  
*依 Blood 原始控制元件繪製的操作示意，各平台實際排版、滑動與字型可能不同。這個版本只有選檔摘要、參數和狀態，沒有即時照片前後比較預覽。*

| Section | What to do / 操作 |
| --- | --- |
| **01 Source media** | `Choose / replace media` opens the system picker. Select a copied photo or video; the source summary becomes ready. Web also accepts drag/drop; Linux Zenity currently selects one file at a time. ／ 選檔後顯示摘要；Web 可拖放，Linux Zenity 目前一次一檔。 |
| **02 Lens factor** | Presets 1.25× / 1.33× / 1.50× / 1.55× / 1.80× / 2.00×; custom slider 1.01–3.00× with 0.01 increments. Default 1.33×. `Preserve height` OFF = Keep width • reduce height. ON = Keep height • expand width. ／ 倍率依鏡頭，預設 1.33×；切換保持高度才會擴張寬度。 |
| **03 Photo output** | JPEG / PNG / WebP, quality slider 80–100% (default 95%, presets 80/95/100). Format/alpha/quality support is adapter-specific; PNG is lossless, quality is not the same as lossless JPEG. iOS rejects WebP. ／ 照片格式與品質，不能把 100% JPEG 當無損。 |
| **04 Video output** | Auto / H.264 / HEVC / AV1, bitrate slider 4–100 Mbps (default 16, presets 8/16/40), Retain audio on by default; HDR off. Host may reject unsupported requests, especially iOS. ／ 編碼器、位元率、保留音軌；HDR 預設關閉，不能視為已支援。 |
| **STATUS / Export** | `Export selected media` enabled only after selection and no active/pending command. During export controls lock. Read the final status and retrieve successful outputs; partial failures are not a full pass. ／ 選檔後才可匯出；施工時鎖定控制；檢查實際完成與失敗數。 |

Sources: [shared component code and reducer](https://github.com/juhjuhx/OpenDeSqueeze/blob/22f7e05f8b15cfce8f7b09dcdda76cd117b34c6e/blood-ui/ui.blood), [browser adapter](https://github.com/juhjuhx/OpenDeSqueeze/blob/22f7e05f8b15cfce8f7b09dcdda76cd117b34c6e/web/blood/media-host.js), [native desktop host](https://github.com/juhjuhx/OpenDeSqueeze/blob/22f7e05f8b15cfce8f7b09dcdda76cd117b34c6e/desktop/blood-native/main.blood).

## 2. Choosing an anamorphic ratio / 變形鏡頭倍率

A squeezed recording compresses horizontal content. Desqueezing restores the horizontal proportions. It is a raster geometry transform, not a crop to an arbitrary cinema aspect ratio or a promise of increased real captured detail. Choose the physical lens's squeeze factor rather than the desired final aspect ratio.

變形鏡頭將水平影像壓縮；還原是恢復物體比例，不是任意裁切成電影畫面，不會增加實際拍攝細節。先選鏡頭本身的倍率，結果比例隨原始畫幅而定。

![Synthetic geometry example with two output modes](assets/desqueeze-geometry.svg)

The authoritative [Blood geometry](https://github.com/juhjuhx/OpenDeSqueeze/blob/22f7e05f8b15cfce8f7b09dcdda76cd117b34c6e/blood-core/geometry.blood) uses integer thousandths and rounds output dimensions down to even pixels. With factor F:

- **Preserve height**: output ≈ (W × F, H), even-aligned.
- **Preserve width**: output ≈ (W, H ÷ F), even-aligned.

| Source displayed dimensions | Factor | Preserve height (expand W) | Preserve width (reduce H) |
| --- | ---: | ---: | ---: |
| 4000 × 6000 portrait | 1.33× | 5320 × 6000 | 4000 × 4510 |
| 1920 × 1080 | 1.33× | 2552 × 1080 | 1920 × 812 |
| 1920 × 1080 | 2.00× | 3840 × 1080 | 1920 × 540 |
| 3840 × 2160 | 1.33× | 5106 × 2160 | 3840 × 1624 |
| 3840 × 2160 | 1.50× | 5760 × 2160 | 3840 × 1440 |

These are arithmetic examples from the code; successful encoding also requires the real media adapter's maximum dimensions, memory and codec support. Rotation/EXIF displayed dimensions are the relevant inputs. Odd sizes can round down by one pixel; the encoder can impose stricter limits. Browser Web RGBA buffers have an explicit 40 MP / 16384 px cap. Desktop buffers are individually bounded at 128 MiB. Mobile limits vary.

上表為依程式公式計算的預期值，非每種裝置均已真實輸出。Web 路徑限制 40MP／16384px，桌面個別 buffer 128MiB，手機依實際記憶體與編碼能力。若裝置拒絕放大，先用保持寬度或低倍率；不要默默降畫質。

## 3. Walkthrough: portrait JPEG / 直幅照片

1. Make a copy of a squeezed 4000 × 6000 portrait (no personal material is supplied in this repo). Choose it via **01 Source media**.
2. Select **1.33×** in **02 Lens factor**, then turn **Preserve height ON**. Expect 5320 × 6000 after normalized orientation if the adapter accepts it.
3. Choose **JPEG** and **95%**; leave HDR off. For alpha use PNG where supported. PNG and WebP capabilities differ by adapter.
4. Scroll if needed; press **Export selected media**. Wait for completion, then retrieve the newly named output (see platform destinations below).
5. Open both files in your photo viewer; check the target dimensions and that a known circular subject is actually round. Inspect EXIF rotation, color and transparency. If export errors, keep original and retry with a smaller geometry or supported format.

中文操作：
1. 備份直幅照片，選 `Choose / replace media`。
2. 選 1.33×，打開 Preserve height，使寬度增加至 5320，高度維持 6000。
3. JPEG / 95%，HDR 關。透明素材應選 PNG 並檢查 alpha；iOS 不支援 WebP。
4. 點 Export selected media，等狀態完成，從平台輸出位置拿新檔。
5. 比對原片和尺寸，檢查物體比例、EXIF、色彩與透明度；失敗時保留原片。

**Existing real browser smoke:** the repository's [Chromium test](https://github.com/juhjuhx/OpenDeSqueeze/blob/22f7e05f8b15cfce8f7b09dcdda76cd117b34c6e/scripts/check-blood-browser.mjs) creates a synthetic 16 × 16 PNG, clicks the actual Blood-projected Choose button, uploads through the system picker, clicks Export, downloads a JPEG and asserts 16 × 12 dimensions (default 1.33× Preserve width). No user photos or audio are involved. The reference release's [integrated CI](https://github.com/juhjuhx/OpenDeSqueeze/actions/runs/52705234164) passed.


**Additional artifact verification (2026-12-30):** downloaded the immutable [Web candidate](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/preview-bloodv2-b2d2a687df812c52bc458a37f049c3cfa422de70), checked ZIP integrity and SHA256 `c001c24309c2d960a210d48dba1f7e809e6258bda046416febca0799c01c16a0`, loaded the archive's actual `surface.wasm` and `desqueeze.wasm` in Node, checked all five table examples in both modes (20 real ABI assertions), RGBA identity and UI's default export payload `1330 · 0 · JPEG · 95 · AUTO · 16 · 1 · 0`. All passed. A fresh runtime screenshot was not captured; the labelled diagrams are intentionally illustrative. Existing Chromium evidence remains the real UI click/export test, not this new WASM-only check.

**額外實物驗證：** 2026-12-30 實際重下載既有 Web ZIP，驗 SHA256／ZIP 完整性並以 Node 載入原本的兩個 WASM 模組；上表 5 組兩模式共 20 項 ABI 斷言、RGBA identity 和實際 UI 預設輸出 payload 全數 PASS。此次未取得新的真實 UI 截圖，示意圖不會冒充；先前 Chromium smoke 仍是實際 UI 點擊與下載證據。

## 4. Walkthrough: video with sound / 影片與聲音

Select a **short SDR 8-bit CFR** test clip (e.g. 1920 × 1080 with audio). Keep the original and use a new destination. Start with **1.33×**, **Preserve height OFF** (Keep width • reduce height) → expected 1920 × 812. For a 2× lens choose 2×, and choose the height-preserving mode only if the device can encode the larger 3840 × 1080 frame.

Choose **H.264** and **16 Mbps** or **Auto** where needed, Retain audio on and HDR off. On iOS the native video adapter specifically accepts **Auto codec, default bitrate control 16 (platform chooses actual bitrate), Retain audio ON, HDR OFF**; H.264/HEVC/AV1 buttons and other custom rates are rejected. Web needs compatible WebCodecs plus the pinned CDN dependency; desktop SDR path rejects HDR/VFR/high bit depth. Android queries supported encoders; HEVC/AV1 are not universally available.

Export, wait until status reports completion; open the file, confirm output dimensions, duration, frame rate, audio track presence, actual playback at the beginning/middle/end and lip-sync where applicable. Check in player or:

```sh
ffprobe -v error -show_entries stream=index,codec_type,codec_name,width,height,pix_fmt,avg_frame_rate:format=duration -of json output.mp4
ffmpeg -v error -i output.mp4 -f null -
```

No test clip is provided as a real product video. The walkthrough is an intended workflow, not a claim of tested physical devices or video quality. If unsupported, keep originals and either try a supported codec/geometry or use another approved conversion workflow.

中文操作：先用含聲音的短 SDR 8-bit CFR 影片，選實際鏡頭倍率、保持寬度或高度。Android／桌面可先 H.264、16Mbps，音軌 ON、HDR OFF；**iOS 必須 Auto、預設 16 控制值（非保證實際位元率）、音軌 ON、HDR OFF**。Web 須支援 WebCodecs 及 CDN 相依套件。匯出後檢查寬高、時長、FPS、音軌與從頭到尾播放、音畫同步；任何失敗都保留原片、不要假稱已轉完。

## 5. Where files go / 輸出位置

| Host | Result location and actual limitations |
| --- | --- |
| Android | Gallery/files in `Pictures/OpenDeSqueeze` or `Movies/OpenDeSqueeze` via MediaStore; progress/cancel action in media processing notification. Batch summary reports errors. Native device interaction/upgrade still pending. ／ 相簿與影片目錄；通知可取消，真機與升級待驗。 |
| iOS | System Files picker; after successful native conversion the app opens a share-results sheet, then save/share the files. JPEG and PNG only; unsigned IPA requires Apple signing. ／ 系統分享表單保存成果，非已簽署可直接安裝版。 |
| Web | Download links appear below the Blood surface, e.g. `下載 name_desqueezed.jpg`; click to save to browser download location. Batch status lists successes/failures; browser video depends on WebCodecs/CDN. ／ 網頁下方下載相應檔案。 |
| macOS | Native file picker and export directory selection through the host; supply Python/Pillow/FFmpeg runtime. Native GUI actual execution is pending. ／ 原生選檔及選出目錄，視窗仍待真機驗證。 |
| Linux x64 | Native UI candidate with Zenity file and directory picker; current fallback selects single file at a time. Require official renderer and codec dependencies. ／ Zenity 一次選一檔與輸出資料夾；視窗待驗。 |
| Windows / other desktop | Web client or explicitly experimental geometry CLI; not a native Blood Windows installer. ／ 使用 Web 或實驗性 CLI，不是 Windows 原生完整軟體。 |

## 6. Quality checklist / 使用前檢核

- [ ] Lens ratio and intended geometry correct; view transformed circular reference or vertical/horizontal lines.
- [ ] EXIF/orientation and displayed dimensions correct.
- [ ] Output photo format matches requested format; alpha and ICC/color are acceptable for your workflow.
- [ ] Output video plays, duration/frame cadence and audio sync acceptable; no missing frames/track.
- [ ] No accidental source overwrite, no success claim for partial failure, retain originals.
- [ ] For paid jobs: use verified device/codec & update/signing channel, test a representative copy first.

中文：確認倍率／方向與像素尺寸、EXIF、格式和顏色、影片可播放及音軌、原片沒有覆蓋，實際接案先用相同裝置與真實代表性備份素材驗過。

For platform installation and full compilation instructions, use the [README](../README.md) / [繁中 README](../README.zh-TW.md), [BUILDING.md](../BUILDING.md), and [release acceptance checklist](RELEASE-CHECKLIST.md). 
