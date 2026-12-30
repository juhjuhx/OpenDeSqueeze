# Native Blood iOS host candidate (not yet release-qualified)

The default `scripts/build-ios-preview.sh` remains the previously verified
SwiftUI/AVFoundation path. This isolated work integrates a real Blood
`ui.ios.Surface<ods.Msg>` and the upstream UIKit/Metal host for the shared
`blood-ui` package, but has not been compiled or exercised on iOS yet. Do not
label the fallback as native Blood UI or promote the candidate without evidence.

After shared UI and resample core are integrated, run **in macOS GitHub CI**:
`bash ios/blood-host/build.sh`. It emits a separately named unsigned IPA.
Blood upstream is pinned to v0.0.26 commit
`5e39bf1df33b6f948a10ad29dc8060682bf0233d`, MIT;
`patch-host.py` adds bounded main-thread external-event delivery (101 selection,
102 status, 103 busy) without altering upstream drawing or input handling.
Host command callbacks are copied asynchronously and never reenter the renderer.

The Blood state owns controls and dispatch; system file selection, scoped URL
copies, AVFoundation video resampling/encoding, and the actual platform share
sheet stay native. The photo candidate normalizes orientation, converts
premultiplied RGBA to straight-alpha, calls the shared pixel ABI, and restores
premultiplication before encoding JPEG/PNG. Photo cap is 20 MP for memory safety.
Video uses platform-selected codec/bitrate and retains audio; reject explicit
unsupported codec, alternate bitrate, HDR or audio-discard requests. No WebP
encoder. No original is overwritten. Native output share sheet appears on
successful export.

Release gates: compile/link all native exports against actual iPhone SDK,
assert device IPA symbols and archive, signed physical install, UI controls
with VoiceOver/touch/rotation, input selection and preservation of originals,
JPEG quality, upright mirrored/rotated alpha PNG, audio-bearing rotated video,
partial failures, busy clearing, repeated share and background/foreground
external event delivery. No full rewrite claim before those gates.
