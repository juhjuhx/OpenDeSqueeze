# Pixel ABI v2 (Blood 0.0.26)

The geometry exports remain compatible with the earlier experimental preview.
The new export actually transforms caller-owned RGB8/RGBA8 pixels. It does
not claim to decode video or replace an OS codec.

```c
int32_t ods_resample_u8(const uint8_t *src, size_t src_len,
                       uint8_t *dst, size_t dst_len,
                       uint64_t sw, uint64_t sh, uint64_t source_stride,
                       uint64_t dw, uint64_t dh, uint64_t dest_stride,
                       uint64_t channels);
```

- Inputs are nonoverlapping, top-down, interleaved RGB8 (3) or straight RGBA8
  (4) in an already-normalized byte color space. Do not pass platform BGRA,
  premultiplied ARGB, YUV, an opaque GPU texture or an EXIF-rotated raster
  without conversion. The caller owns the buffers and controls lifetime.
- Width, height: 1–65535; minimum stride: width × channels; valid span:
  (height − 1) × stride + width × channels; each span <= 256 MiB. Padding
  remains untouched. In-place/overlapping memory is not supported.
- Buffer lengths map to C size_t and therefore Wasm32 i32 arguments;
  geometry/stride/channel parameters are u64 and must be BigInt in
  JavaScript Wasm hosts. Return 1 success, −1 invalid geometry/stride/length,
  −2 unsupported channel count. Native ABI traps return 0 and require reading
  blood_last_trap_code() immediately, same thread; NULL with nonzero lengths
  and aliasing are caller errors, not normal validation.
- Fixed-point Q12 center-aligned, edge-clamped bilinear sampling gives a
  deterministic FAST path. RGBA weights act on premultiplied color and use the
  unrounded weighted alpha for division. Pixels with resulting alpha 0 are
  canonically black. RGB/alpha filtering is in byte space, not linear-light
  colorimetry. Strong downscale may alias; this path is not advertised as
  high-quality photographic Lanczos.
- Adapter must supply normalized orientation (apply EXIF before geometry),
  preserve source or convert color space deliberately, use grayscale→RGB/RGBA
  explicitly, and choose codec output and metadata. If exporting JPEG from
  alpha-bearing input, require explicit matte or alpha-loss policy. For video,
  maintain timestamps/audio and encode via a real platform codec; do not
  report frame transformation as a complete media export.
- For large input frames, the caller should budget both input/output sizes
  before allocating and impose its device memory ceiling. This code does not
  allocate pixels itself.

## Pinned upstream capabilities

Verified from first-party [image documentation](https://github.com/anomalyco/blood/blob/v0.0.26/pkg/image/README.md)
and [FFI guide](https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/ffi.md):

- The optional `image` package supports `decode(bytes, image.Caps.default())`,
  `resample(src,w,h,.Lanczos)`, `resize` (premultiplied Lanczos3),
  `png_encode`, `jpeg_encode` (baseline 4:4:4) and `jpeg_encode_420`.
  It explicitly does not apply EXIF orientation, gamma correction, ICC
  transforms or automatic matte. Not a video container/codec implementation.
- These APIs are candidate quality/portable image codec layers, not dependencies
  of this bounded core. Integration must verify dependency lock, compiler
  build targets, metadata behavior, output size/quality and device memory.
- Upstream states Android static-library targets are not supported, while
  wasm32-unknown-unknown cdylib and iOS arm64 staticlib are documented. The
  Android adapter should use a verified runtime boundary rather than claiming
  a native Blood Android binary. WebAssembly scratch pointers can be acquired
  through blood_alloc/blood_free; always refresh host views after memory grows.

## Validation

Existing geometry tests plus five new pixel tests cover identity with stride,
RGB center interpolation, transparent-edge alpha, untouched rejected destination,
overflow-resistant size rejection and 1.33/1.5/2.0 geometry. Run the pinned
`blood test` from blood-core/ in GitHub Actions; verify the Wasm export and
regenerate native declarations from the compiler. This branch's tests were not
locally compiled because the selected host lacks the Blood compiler and
sandbox network. No release or CI pass is asserted here.
