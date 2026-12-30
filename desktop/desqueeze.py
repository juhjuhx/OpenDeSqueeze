"""Source-distributed, local Blood geometry + FFmpeg SDR video converter."""
import argparse
import ctypes
import json
import os
import pathlib
import subprocess
import tempfile


def display_dimensions(stream):
    """Represent display dimensions after FFmpeg autorotation."""
    width, height = int(stream["width"]), int(stream["height"])
    rotation = next((entry["rotation"] for entry in stream.get("side_data_list", [])
                     if "rotation" in entry), stream.get("tags", {}).get("rotate", 0))
    rotation = float(rotation)
    if not rotation.is_integer() or int(rotation) % 90:
        raise ValueError("Unsupported non-right-angle rotation")
    if width < 1 or height < 1:
        raise ValueError("Invalid source dimensions")
    return (height, width) if int(rotation) % 180 else (width, height)


def probe_video(path):
    result = subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0",
        "-show_entries", "stream=width,height,color_transfer:stream_tags=rotate:stream_side_data=rotation",
        "-of", "json", str(path)
    ])
    streams = json.loads(result)["streams"]
    if not streams:
        raise ValueError("Input has no video stream")
    return streams[0]


def convert(source, output, factor, preserve_height, library):
    source, output = pathlib.Path(source).resolve(), pathlib.Path(output).resolve()
    if source == output or output.exists():
        raise ValueError("Choose a new output path")
    if not source.is_file() or not output.parent.is_dir() or output.suffix.lower() != ".mp4":
        raise ValueError("Use an existing video, existing output directory and a new .mp4 path")
    if not 1010 <= factor <= 3000:
        raise ValueError("Factor must be between 1010 and 3000")
    stream = probe_video(source)
    if stream.get("color_transfer") in ("smpte2084", "arib-std-b67"):
        raise ValueError("HDR source detected; this desktop preview only supports SDR")
    source_width, source_height = display_dimensions(stream)
    core = ctypes.CDLL(str(pathlib.Path(library).resolve()))
    dims = []
    for axis, value in (("width", source_width), ("height", source_height)):
        fn = getattr(core, "ods_output_" + axis)
        fn.argtypes = [ctypes.c_uint64, ctypes.c_uint64, ctypes.c_bool]
        fn.restype = ctypes.c_uint64
        dims.append(fn(value, factor, preserve_height))
    w, h = dims
    if min(w, h) < 2 or max(w, h) > 16384 or w * h > 80_000_000:
        raise ValueError("Invalid or oversized output dimensions")
    # FFmpeg's default autorotation normalizes input before scaling to display geometry.
    # Encode a private same-directory temporary file; publish only after validation.
    fd, temp_name = tempfile.mkstemp(prefix=".ods-", suffix=".mp4", dir=output.parent)
    os.close(fd)
    temp = pathlib.Path(temp_name)
    try:
        subprocess.run([
            "ffmpeg", "-nostdin", "-y", "-i", str(source), "-map", "0:v:0", "-map", "0:a?",
            "-vf", f"scale={w}:{h},setsar=1", "-metadata:s:v:0", "rotate=0",
            "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac",
            "-movflags", "+faststart", str(temp)
        ], check=True)
        verified = probe_video(temp)
        if (int(verified["width"]), int(verified["height"])) != (w, h) or display_dimensions(verified) != (w, h):
            raise ValueError("Unexpected output geometry/rotation; conversion not published")
        if temp.stat().st_size <= 0:
            raise ValueError("Empty output")
        # Atomic no-clobber publication. If destination filesystem cannot hardlink,
        # report failure instead of overwriting; private temporary file is cleaned.
        os.link(temp, output)
    finally:
        temp.unlink(missing_ok=True)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source")
    p.add_argument("output")
    p.add_argument("--library", required=True)
    p.add_argument("--factor", type=int, default=1330)
    p.add_argument("--preserve-height", action="store_true")
    a = p.parse_args()
    try:
        convert(a.source, a.output, a.factor, a.preserve_height, a.library)
    except (ValueError, OSError, subprocess.SubprocessError, KeyError, IndexError, AttributeError) as e:
        p.exit(1, f"{e}\n")


if __name__ == "__main__":
    main()
