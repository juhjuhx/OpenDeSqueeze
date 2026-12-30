# OpenDeSqueeze shared Blood UI

The current candidate uses English UI labels; Traditional Chinese localization is not yet implemented.

This package owns the product screen, controls, model, reducer, and outbound commands for every host. It uses the official Blood 0.0.26 native UI toolkit (`ui.kit`), not a Java/Swift/HTML recreation. The package is a library, not a separate application. Each platform bootstraps the very same `ods.draw` and `ods.on` functions. Native media/browser APIs remain host adapters.

## API

```blood
Dep { name: "ods", source: .Path { path: "../blood-ui" } }
```

Initialize `ods.State {}`. Draw through `ods.draw`; route normal UI messages through `ods.on`. Hosts call `ods.take_command(mut state)` after processing a UI event. 0 means no work, 1 asks for the native media picker (multiple files), 2 submits one export batch using the UTF-8 payload from `ods.export_payload(state)`. No local paths, URI grants or bytes enter this model. Keep file handles in the trusted host. Commands are consumed exactly once. Host owns selection IDs, file authorization, progress, cancellation policy and failure handling.

Export TSV, in strict order:
1. Integer factor ×1000 (1010–3000).
2. Preserve height 0/1 (0 keeps width and reduces height).
3. Photo JPEG/PNG/WEBP.
4. Quality 80–100.
5. Video AUTO/AVC/HEVC/AV1.
6. Video bitrate 4–100 Mbps.
7. Retain audio 0/1.
8. Preserve HDR 0/1.

On picker return (including file drops where supported), call `ods.external(mut state, 101u32, summary)`. Empty string clears selection. 102 updates visible status text, and 103 accepts exactly ASCII "1" (busy) / "0" (terminal idle). The exporter sets busy immediately; a host must always send a terminal failure/status and 103=0 on errors, no silent fallback, no fake completion. Do not report unavailable encoders or HDR as passed. Android/Apple hosts post these through the native event loop and invalidate the scene. Web and desktop hosts must apply the same protocol. Native host controls must not duplicate this screen.

## Validation

From this directory: `blood check` and `blood test` with compiler 0.0.26. Headless tests cover the UI action, exact payload, invalid settings, one-shot dispatch, and busy guard. Device/emulator/browser runtime and actual media export are separate integration gates; never infer them from source or headless tests alone.

## Dependency provenance

Official [Blood v0.0.26 UI](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/ui) and [kit](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/ui/kit) are the only UI dependencies. The first-party package source `.Blood` resolves to the toolchain tag. We do not vendor the third-party bloodcn library without a verified compatible release lock.
