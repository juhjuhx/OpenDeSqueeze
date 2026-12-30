<div align="center">
<img src="assets/opendesqueeze-banner.svg" width="780" alt="OpenDeSqueeze local anamorphic media">
<h1>OpenDeSqueeze · Blood V2</h1>
<p>One shared Blood interface · local-first anamorphic photos and video</p>
<p><a href="README.zh-TW.md">繁體中文</a> · <a href="docs/BLOOD_V2.md">Architecture & limits</a> · <a href="https://github.com/juhjuhx/OpenDeSqueeze/releases">Downloads</a></p>
</div>

## What is different

Blood V2 refactors the application around **one product screen and reducer**, not separate Java, Swift, HTML and Tk copies of the controls. The Blood core also performs deterministic geometry and bounded RGB/RGBA pixel resampling. Native platform codecs and file pickers remain necessary adapters.

| Target | Candidate | Notes |
| --- | --- | --- |
| Android ARM64 | Native Blood View + JNI core | Debug APK; Android API 28+ native UI, platform MediaCodec video; physical device pending. |
| iOS ARM64 | Shared Blood UIKit/Metal host | Unsigned IPA, Apple signing required; no physical device claim. |
| Web | Shared Blood WASM Surface + pixel WASM | Run over HTTP(S); browser codecs, video dependency from pinned CDN. |
| macOS / Linux | Shared Blood desktop native UI | External system/codec/renderer prerequisites; GUI runtime not certified by build. |
| Windows | Legacy CLI / experimental upstream native UI | No verified native Blood installer in this candidate. |

A candidate release exists only when all same-commit required build gates pass. It includes SHA256SUMS and an exact manifest. **A green build is not device acceptance.** Previous [verified geometry-only trial](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/preview-367b041a5f2cb13e4d3b62adc49c4478e934e255) and [legacy v0.1.1](https://github.com/juhjuhx/OpenDeSqueeze/releases/tag/v0.1.1) remain available.

## Use

1. Select one or more photos or videos.
2. Choose the anamorphic lens factor (1.01–3.00×, common presets).
3. Preserve width (reduce height) or preserve height (expand width).
4. Select photo format and quality, codec, video bitrate and audio retention; unsupported options produce an explicit failure.
5. Export locally and compare output with an original sample.

For Web, unpack the candidate ZIP and serve it with `python3 -m http.server 8765 --directory <extracted-folder>`. Do not open only the file itself. Video requires WebCodecs and the pinned Mediabunny module. No media is uploaded. For desktop, consult `desktop/BLOOD_NATIVE.md` and the build receipt inside the ZIP.

## Engineering

- Blood 0.0.26, official MIT `ui.kit` shared package: `blood-ui/`.
- Portable geometry/pixel functions and ABI: `blood-core/`.
- Platform-specific native host and codec adapters: `app/`, `ios/`, `web/blood/`, `desktop/`.
- Build, manifest and source boundaries: [Blood V2 dossier](docs/BLOOD_V2.md).
- Project licensing: [LICENSE](LICENSE). Upstream Blood MIT notices accompany distributed host code.

The previous application remains a compatibility and rollback reference, not a substitute for validating the new UI. HDR, native device behavior, output quality, audio synchronization, HEVC/AV1 availability and production signing require device-specific validation.
