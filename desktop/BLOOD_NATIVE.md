# Native desktop UI (experimental Blood v2)

Use the unified Blood UI and reducer supplied by `blood-ui`, not the old tkinter GUI.
No media paths enter the shared model. This host holds selected paths and passes an
argument vector to a local codec process, with **actual `ods_resample_u8` calls**.

## Build and launch

Requires the pinned Blood 0.0.26 compiler, Python 3 + Pillow for still-image codecs,
FFmpeg/ffprobe for video, and the [official Blood UI prerequisites](https://github.com/anomalyco/blood/blob/v0.0.26/pkg/ui/README.md).
macOS needs Command Line Tools 16.3+. Linux native windows need the Vulkan/wgpu-native
v29 and Clang 19+, plus Wayland/XCB/font development dependencies. Headless compilation
does not certify a usable native window.

```sh
bash scripts/build-blood-desktop-ui.sh --build-only # native executable desktop/ods-native
bash scripts/build-blood-desktop-ui.sh              # launch
ODS_TEST_NATIVE_MEDIA=1 python3 -m unittest discover -s desktop -p 'test_blood_media_host.py'
```

Use current main or a Blood V2 release tag containing both the shared UI and pixel core. Do not launch an old geometry-only library with this host. Exact setup and build commands are in [BUILDING.md](../BUILDING.md#desktop).

Native Mac picks files and an output folder using `ui.desktop`. Official upstream
Linux desktop dialog implementation is Unsupported. Therefore Linux uses Zenity
(single-file selection and directory); if not installed, the UI reports picker
unavailability and the existing CLI remains available. Windows has a documented
experimental upstream native toolkit and COM picker, but this launcher is
macOS/Linux only; Windows is not runtime-verified.

## Media gates

- Photo: RGB/RGBA palette/gray input where appropriate, EXIF orientation normalized,
  optional RGB ICC profile retained, JPEG explicit white matte, PNG and WebP. Output
  dimensions validated, no-clobber publication.
- Video: SDR 8-bit CFR only, right-angle source autorotation, frame cadence proven
  with ffprobe before processing and verified again after encoding, raw RGB frames
  individually processed by the Blood core with output geometry verified. H.264,
  HEVC or AV1 chosen explicitly; installed FFmpeg encoder must work or export fails.
  Audio is retained via AAC re-encoding when enabled. HDR / VFR / high bit depth / 
  nonzero video start time are explicitly rejected; no unsupported feature presented
  as complete. Legacy `desktop/desqueeze.py` remains unchanged.
- Status updates from real process output, one command consumed at a time. Polling
  waits are bounded (40ms); closing the window aborts the media child group. Batch
  outputs already individually published before a failure may remain, no silent
  overwrite, no success claimed for partial batch.

Blood V2 b2d2a68 integrated CI built native Linux x64/macOS ARM64 binaries and ran photo/video native codec tests. See the current exact release's build receipt and manifest. Native graphical window, picker, hardware codec and physical device acceptance remain unverified.
