"""Local desktop converter using FFmpeg and the Blood geometry C ABI."""
import argparse
import ctypes
import json
import pathlib
import subprocess
import sys

def convert(source, output, factor, preserve_height, library):
    source, output = pathlib.Path(source), pathlib.Path(output)
    if source.resolve() == output.resolve() or output.exists():
        raise ValueError("Choose a new output path")
    if not 1010 <= factor <= 3000:
        raise ValueError("Factor must be between 1010 and 3000")
    probe = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "json", str(source.resolve())]))
    stream = probe["streams"][0]
    core = ctypes.CDLL(str(pathlib.Path(library).resolve()))
    dims = []
    for axis in ("width", "height"):
        fn = getattr(core, "ods_output_" + axis)
        fn.argtypes = [ctypes.c_uint64, ctypes.c_uint64, ctypes.c_bool]
        fn.restype = ctypes.c_uint64
        dims.append(fn(stream[axis], factor, preserve_height))
    w, h = dims
    if min(w,h) < 2:
        raise ValueError("Invalid output dimensions")
    subprocess.run(["ffmpeg", "-nostdin", "-n", "-noautorotate", "-i", str(source.resolve()), "-map", "0:v:0", "-map", "0:a?", "-vf", f"scale={w}:{h},setsar=1", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", str(output.resolve())], check=True)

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
    except (ValueError, OSError, subprocess.SubprocessError, KeyError, IndexError) as e:
        p.exit(1, f"{e}\n")

if __name__ == "__main__":
    main()
