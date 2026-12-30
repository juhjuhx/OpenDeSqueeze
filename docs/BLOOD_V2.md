# Blood V2: one product interface and pixel pipeline

This document defines the candidate delivery contract. A source commit or successful build is not device or commercial acceptance.

## Shared layers

- **Blood UI:** `blood-ui` defines model, screen, controls, reducer, export protocol. Official Blood v0.0.26 `ui.kit`, MIT, intentionally reused rather than recreating device-specific controls or adding unverified component packages. `blood-ui/web` exports the browser Surface API.
- **Blood engine:** `blood-core` owns fixed-point output geometry and alpha-aware bounded RGB/RGBA pixel resampling. Host codecs remain at the platform boundary, including file access, EXIF/orientation, color encoding, compressed audio, video mux and hardware acceleration. No project uploads media.
- **Android:** native Blood Android surface, thin Java/JNI OS adapter, pixel engine for decoded photos, MediaCodec for supported video. Android ARM64/API28+ for native surface; compatibility is distinctly labelled. Signatures and actual device acceptance separate.
- **iOS:** Blood UIKit/Metal surface with native picker/share, ImageIO and AVFoundation. IPA unsigned; no assertion of Apple-device installation.
- **Web:** same Blood Surface runs in WASM, and another WASM module performs geometry and RGB(A) resampling; browser WebCodecs/Canvas decode/encode and local download, pinned Mediabunny dependency for video. Explicitly reject HDR or unsupported codec rather than silently downgrade.
- **Desktop:** same Blood native UI, bounded media worker; platform dialogs, Pillow and FFmpeg codec I/O. Linux native rendering requires official upstream dependencies; Windows native toolkit remains experimental, not represented as verified. Legacy CLI preserved.

## Release gates

1. Pin compiler 0.0.26 and upstream UI host source at `5e39bf1df33b6f948a10ad29dc8060682bf0233d`; resolve package locks, preserve MIT notices. Source comparison of community bloodcn identified useful components but official UI kit avoids a second incompatible renderer.
2. Independently compile, run core/shared tests, validate actual platform artifact members. Web additionally exercises WASM pixel identity + actual UI ABI. Native device runtime, touch, codec and audio regressions remain separate.
3. Blood V2 integrated UI is on main. Preserve previous immutable geometry-only and native previews; do not confuse a legacy package with the V2 RC.
4. PR verifies the five-package inventory without publishing. Main publishes a versioned v0.2.0-rc.* pre-release from an exact SHA after all five jobs and inventory validation succeed. The draft's uploaded bytes must be re-downloaded and matched before publication; previous tags/assets remain immutable. List physical tests explicitly as pending unless independently performed.
5. Owner acceptance: 1.33× portrait photo, rotated JPEG, transparent PNG, batch photos, short SDR video with sound, audio sync and selectable ratios; assert actual new UI loads. Do not use original client files for destructive testing.

## Build commands

See the branch's actual GitHub Actions run and platform scripts. The following commands build candidates, not device certification:

- Android: `bash scripts/build-blood-ui-android.sh`, then `ODS_REQUIRE_BLOOD_UI=1 ODS_REQUIRE_BLOOD_PIXELS=1 ODS_REQUIRE_BLOOD_ANDROID=1 ODS_REQUIRE_16K_ANDROID=1 bash scripts/build-local.sh android`. See [BUILDING.md](../BUILDING.md#android) for JDK/SDK/NDK setup.
- iOS: `bash ios/blood-host/build.sh`
- Web: `bash scripts/build-blood-web.sh`
- macOS/Linux desktop: `bash scripts/build-blood-desktop-ui.sh --build-only`

Pixel path for Android/iOS video may remain platform-native in this candidate; show what is and is not migrated rather than conceal it. No claim of complete source-language replacement: platform bootstraps/codecs still need native adapter code.
