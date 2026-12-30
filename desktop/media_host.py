"""Thin desktop codecs for the experimental shared Blood screen.

Pixels are transformed by the Blood ABI, not Pillow/FFmpeg resize. The codecs
are local-only and use argument vectors. Legacy desqueeze.py remains unchanged.
"""
import argparse
import ctypes as C
from dataclasses import dataclass
from fractions import Fraction
import json
import os
from pathlib import Path
import subprocess as S
import tempfile

from desqueeze import display_dimensions, probe_video

CAP_BYTES = 134_217_728  # per buffer: conservative desktop policy
PHOTO_SUFFIX = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".tiff", ".tif"}
VIDEO_SUFFIX = {".mp4", ".mov", ".mkv", ".webm", ".m4v", ".avi"}

@dataclass(frozen=True)
class Options:
    factor: int
    height: bool
    photo: str
    quality: int
    codec: str
    bitrate: int
    audio: bool
    hdr: bool

    @classmethod
    def parse(cls, text):
        f, h, photo, q, codec, rate, audio, hdr = text.split("\t")
        if h not in ("0", "1") or audio not in ("0", "1") or hdr not in ("0", "1"):
            raise ValueError("Invalid boolean setting")
        obj = cls(int(f), h == "1", photo, int(q), codec, int(rate), audio == "1", hdr == "1")
        if not 1010 <= obj.factor <= 3000 or obj.photo not in {"JPEG", "PNG", "WEBP"}:
            raise ValueError("Invalid geometry or photo format")
        if not 80 <= obj.quality <= 100 or obj.codec not in {"AUTO", "AVC", "HEVC", "AV1"}:
            raise ValueError("Invalid quality or codec")
        if not 4 <= obj.bitrate <= 100:
            raise ValueError("Invalid bitrate")
        return obj

class Core:
    def __init__(self, library):
        self.lib = C.CDLL(str(Path(library).resolve(strict=True)))
        for axis in ("width", "height"):
            fn = getattr(self.lib, "ods_output_" + axis)
            fn.argtypes = [C.c_uint64, C.c_uint64, C.c_bool]
            fn.restype = C.c_uint64
        self.resize = self.lib.ods_resample_u8
        self.resize.argtypes = [C.c_void_p, C.c_size_t, C.c_void_p, C.c_size_t] + [C.c_uint64] * 7
        self.resize.restype = C.c_int32

    def geometry(self, w, h, options, channels):
        dw = self.lib.ods_output_width(w, options.factor, options.height)
        dh = self.lib.ods_output_height(h, options.factor, options.height)
        if min(w, h, dw, dh) < 2 or max(w, h, dw, dh) > 16384 or max(w*h, dw*dh)*channels > CAP_BYTES:
            raise ValueError("Raster exceeds safe desktop buffer limits")
        return dw, dh

    def transform(self, data, w, h, dw, dh, channels):
        sn, dn = w*h*channels, dw*dh*channels
        if len(data) != sn or sn > CAP_BYTES or dn > CAP_BYTES:
            raise ValueError("Unexpected raster length")
        src = (C.c_uint8 * sn).from_buffer_copy(data)
        dest = (C.c_uint8 * dn)()
        result = self.resize(src, sn, dest, dn, w, h, w*channels, dw, dh, dw*channels, channels)
        if result != 1:
            raise RuntimeError(f"Blood resampling failed ({result})")
        return bytes(dest)

def photo(source, temp, opts, core):
    from PIL import Image, ImageOps
    # Verify dimensions before decoding; normalize orientation while metadata is still available.
    with Image.open(source) as raw:
        if getattr(raw, "n_frames", 1) != 1:
            raise ValueError("Animated photos are not supported by this desktop adapter")
        if raw.mode not in {"RGB", "RGBA", "P", "L", "LA"}:
            raise ValueError(f"Unsupported photo pixel mode: {raw.mode}")
        if raw.width * raw.height * 4 > CAP_BYTES:
            raise ValueError("Source photo exceeds safe desktop buffer limit")
        icc = raw.info.get("icc_profile")
        if icc and raw.mode not in {"RGB", "RGBA"}:
            raise ValueError("Non-RGB ICC profile requires explicit color conversion")
        normalized = ImageOps.exif_transpose(raw).convert("RGBA")
        w, h = normalized.size
        dw, dh = core.geometry(w, h, opts, 4)
        rendered = core.transform(normalized.tobytes(), w, h, dw, dh, 4)
    image = Image.frombytes("RGBA", (dw, dh), rendered)
    kwargs = {"icc_profile": icc} if icc else {}
    if opts.photo == "JPEG":
        # Explicit white matte; alpha isn't silently discarded.
        out = Image.new("RGB", image.size, "white")
        out.paste(image, mask=image.getchannel("A"))
        image = out
        kwargs["quality"] = opts.quality
    elif opts.photo == "WEBP":
        kwargs["quality"] = opts.quality
    image.save(temp, format=opts.photo, **kwargs)
    with Image.open(temp) as verify:
        if verify.size != (dw, dh):
            raise ValueError("Output photo geometry verification failed")
        verify.verify()

def video_rate_and_stream(path):
    raw = S.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0",
        "-show_entries", "stream=width,height,color_transfer,color_space,color_primaries,color_range,pix_fmt,avg_frame_rate,time_base,start_time,r_frame_rate:stream_tags=rotate:stream_side_data=rotation",
        "-of", "json", str(path)])
    stream = json.loads(raw)["streams"][0]
    rate = Fraction(stream["avg_frame_rate"])
    tick = Fraction(stream["time_base"])
    if rate <= 0 or rate > 240 or tick <= 0 or Fraction(stream["r_frame_rate"]) != rate:
        raise ValueError("Unsupported/variable frame rate; use legacy CLI explicitly")
    if abs(Fraction(stream.get("start_time", "0"))) > tick:
        raise ValueError("Non-zero video start time is unsupported by this CFR preview adapter")
    # Rawvideo pipes have no per-frame timestamps. Prove frame cadence before using them,
    # preserving the legacy CLI for variable-rate media rather than silently retiming it.
    count = 0
    prev = None
    first = None
    with S.Popen(["ffprobe", "-v", "error", "-select_streams", "v:0",
                 "-show_entries", "frame=best_effort_timestamp", "-of", "csv=p=0", str(path)],
                 stdout=S.PIPE, stderr=S.DEVNULL, text=True) as proc:
        try:
            for line in proc.stdout:
                field = line.strip().split(",")[0]
                if not field:
                    continue
                pts = int(field)
                if first is None:
                    first = pts
                # Allow one source clock tick of quantization, not missing/duplicate frames.
                if prev is not None and (pts <= prev or abs((pts-first)*tick - Fraction(count, 1)/rate) > tick):
                    raise ValueError("Variable/missing video frame timestamps; not exporting")
                count += 1
                prev = pts
            if proc.wait() != 0 or count < 1:
                raise ValueError("Frame cadence inspection failed")
        finally:
            if proc.poll() is None:
                proc.kill()
    return stream, rate, count

def read_exact(pipe, size):
    data = bytearray()
    while len(data) < size:
        chunk = pipe.read(size - len(data))
        if not chunk:
            break
        data.extend(chunk)
    if data and len(data) != size:
        raise ValueError("Truncated decoded frame")
    return data

def video(source, temp, opts, core):
    stream, rate, expected = video_rate_and_stream(source)
    if opts.hdr or stream.get("color_transfer") in {"smpte2084", "arib-std-b67"}:
        raise ValueError("HDR preservation is unavailable; no SDR fallback applied")
    pix_fmt = stream.get("pix_fmt", "")
    if any(marker in pix_fmt for marker in ("10", "12", "16", "p010", "p012")):
        raise ValueError("High-bit-depth video needs a higher precision pipeline")
    w, h = display_dimensions(stream)
    dw, dh = core.geometry(w, h, opts, 3)
    encoder = {"AUTO": "libx264", "AVC": "libx264", "HEVC": "libx265", "AV1": "libaom-av1"}[opts.codec]
    decode = ["ffmpeg", "-v", "error", "-nostdin", "-i", str(source), "-map", "0:v:0",
              "-an", "-sn", "-dn", "-fps_mode", "passthrough", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    encode = ["ffmpeg", "-v", "error", "-nostdin", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
              "-s", f"{dw}x{dh}", "-framerate", str(rate), "-i", "pipe:0"]
    if opts.audio:
        encode += ["-i", str(source), "-map", "0:v:0", "-map", "1:a?", "-c:a", "aac"]
    else:
        encode += ["-map", "0:v:0", "-an"]
    encode += ["-c:v", encoder, "-b:v", f"{opts.bitrate}M", "-pix_fmt", "yuv420p",
               "-vf", "setsar=1", "-metadata:s:v:0", "rotate=0", "-movflags", "+faststart", str(temp)]
    # Private stderr files prevent deadlock while retaining actual codec errors.
    with tempfile.TemporaryFile() as decerr, tempfile.TemporaryFile() as encerr:
        with S.Popen(decode, stdout=S.PIPE, stderr=decerr) as reader, S.Popen(encode, stdin=S.PIPE, stderr=encerr) as writer:
            count = 0
            try:
                while True:
                    frame = read_exact(reader.stdout, w*h*3)
                    if not frame:
                        break
                    writer.stdin.write(core.transform(frame, w, h, dw, dh, 3))
                    count += 1
                writer.stdin.close()
                if reader.wait() != 0 or writer.wait() != 0 or count != expected:
                    raise ValueError("Decode/encode or frame count verification failed")
            finally:
                for proc in (reader, writer):
                    if proc.poll() is None:
                        proc.kill()
    verified, out_rate, out_count = video_rate_and_stream(temp)
    if display_dimensions(verified) != (dw, dh) or out_rate != rate or out_count != expected:
        raise ValueError("Output video dimensions/cadence verification failed")

def export_batch(paths, output_dir, options, library):
    directory = Path(output_dir).resolve(strict=True)
    if not directory.is_dir() or not paths:
        raise ValueError("Choose an existing output directory and media")
    core = Core(library)
    completed = 0
    for path in paths:
        source = Path(path).resolve(strict=True)
        if not source.is_file():
            raise ValueError("Selection is not a regular media file")
        ext = source.suffix.lower()
        if ext in PHOTO_SUFFIX:
            suffix = {"JPEG": ".jpg", "PNG": ".png", "WEBP": ".webp"}[options.photo]
            handler = photo
        elif ext in VIDEO_SUFFIX:
            suffix, handler = ".mp4", video
        else:
            raise ValueError(f"Unsupported extension {ext}")
        destination = directory / (source.stem + "-desqueezed" + suffix)
        if destination.exists() or destination == source:
            raise ValueError("Destination already exists; no files overwritten")
        fd, tmp = tempfile.mkstemp(prefix=".ods-", suffix=suffix, dir=directory)
        os.close(fd)
        temp = Path(tmp)
        try:
            handler(source, temp, options, core)
            if temp.stat().st_size <= 0:
                raise ValueError("Encoder produced an empty output")
            os.link(temp, destination)
            completed += 1
        finally:
            temp.unlink(missing_ok=True)
    return completed

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--payload", required=True)
    p.add_argument("--library", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("sources", nargs="+")
    a = p.parse_args()
    try:
        count = export_batch(a.sources, a.output, Options.parse(a.payload), a.library)
        print(f"Exported {count} file(s).", flush=True)
    except Exception as error:
        p.exit(1, f"Export stopped: {error}\n")

if __name__ == "__main__":
    main()
