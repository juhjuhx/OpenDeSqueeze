# Native iOS trial

Requires Apple Silicon, Xcode with iOS 17 SDK or newer, and Blood 0.0.26.
From the repository root:

```sh
bash scripts/build-ios-preview.sh
```

Produces `dist/OpenDeSqueeze-iOS-unsigned.ipa`. This is an unsigned build;
Apple signing and provisioning are required before installation on a physical
device. The script runs macOS affine geometry tests, builds the Blood device and
simulator libraries, compiles the SwiftUI app, and verifies archive integrity.
CI upload alone does not verify actual iPhone playback or encoding.

Use Files to select multiple photos/videos, select squeeze factor and preserve
height/width, choose PNG/JPEG or MP4/MOV, then run the batch. Successful
results are presented individually, with Quick Look/share via the system share
sheet. Originals are copied into app temporary storage without modification.
Photo geometry respects EXIF orientation and writes upright SDR results; Blood aligns dimensions to even pixels. Video
uses AVFoundation's actual display-space transform, Blood C ABI dimensions,
even-pixel output and platform-native re-encoding; successful exports are
checked for display size and audio track retention. Unsupported HDR/wide-gamut
or codec/container/export failures are reported, not silently converted.
Variable-frame-rate sources may become constant-frame-rate; no HDR metadata or
lossless video export promise. File output is not a professional master until
same-device source/result checks confirm image and sound.

Device acceptance before use on client footage: signed install on a test device,
portrait 4000×6000 at 1.33× preserve height → 5320×6000, two differently oriented
photos, a rotated video with audio, both containers, batch partial failures,
output playback and share, and HDR failure with original preserved.
