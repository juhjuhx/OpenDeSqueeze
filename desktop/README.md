# Desktop conversion preview

Requires Python 3, FFmpeg/ffprobe with libx264, and a compatible Blood shared library. Build the library with the existing blood-desktop target.

```sh
python3 desktop/desqueeze.py input.mp4 output.mp4 --library blood-core/out/desktop/libdesqueeze.so --factor 1330
```

Use the platform-specific DLL or dylib on Windows or macOS. The CLI uses the actual Blood C ABI for geometry and FFmpeg for SDR H.264/AAC output. No hardware acceleration, HDR preservation, rotation correction or signed installer is claimed. Existing output files are never overwritten.

## Graphical preview

Run `python3 desktop/gui.py` with Tk installed. Select the input, output and compiled Blood library. FFmpeg and ffprobe must be on PATH. The GUI is source-distributed; signed installers and interactive GUI testing remain pending.
