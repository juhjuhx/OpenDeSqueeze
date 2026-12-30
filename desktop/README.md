# Desktop source preview

The desktop client is a Python/Tk application with a real Blood shared-library geometry backend and system FFmpeg video processing. It is source-distributed: no desktop installer is published. It currently exports one video at a time to SDR H.264/AAC MP4; photo/batch export, hardware acceleration, and HDR are not supported here.

## Build + launch locally

Prerequisites: Git; Python 3.9+ with Tk; FFmpeg and ffprobe with libx264; Blood compiler 0.0.26; native C/linker toolchain. Install these from trusted upstream or distribution packages. Select the source revision you intend to test.

~~~sh
git clone -b experimental/blood-rewrite https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
blood toolchain install 0.0.26
bash scripts/build-local.sh blood-desktop
python3 desktop/gui.py
~~~

| Host | Native library and requirements |
|---|---|
| Linux x86-64 or ARM64 | Clang/linker, Python/Tk (e.g. Debian-based `python3-tk`), FFmpeg; select `blood-core/out/desktop/libdesqueeze.so` |
| Apple Silicon macOS | Xcode Command Line Tools, Python with Tk, FFmpeg; select `blood-core/out/desktop/libdesqueeze.dylib` |
| Windows x64 | PowerShell 7, Blood-compatible MSVC/LLVM tools available in PATH, Python with Tcl/Tk, FFmpeg on PATH. Run `pwsh -File scripts/build-local.ps1 blood-desktop`, then `python desktop/gui.py`. Select the resulting DLL. |
| Mobile Linux (ARM64, e.g. postmarketOS/Mobian) | Use the Linux commands where Blood has a compatible compiler and the distro supplies Python/Tk, FFmpeg, Clang/linker. Desktop GUI usability and packaging on these devices are not verified; CLI remains an option. |

The GUI asks for the input, a new output path and the compiled library. The output filesystem must support same-directory hard links for non-overwriting final publication (e.g. standard local NTFS/APFS/ext4).

## CLI + acceptance

~~~sh
python3 desktop/desqueeze.py input.mp4 output.mp4 --library blood-core/out/desktop/libdesqueeze.so --factor 1330
python3 -m unittest discover -s desktop -p 'test_*.py'
~~~

Factor is in thousandths (1330 = 1.33×); add `--preserve-height` to expand horizontal resolution. The converter probes display rotation, declines known HDR sources, normalizes right-angle rotation and validates final dimensions before publishing. It refuses to replace an existing output. Do not delete originals until opening the exported file and checking geometry, audio and duration. Real device, rotated-media runtime and interactive GUI checks remain pending; Linux CI has exercised a basic landscape conversion on an earlier revision.

[Troubleshooting and platform builds](../BUILDING.md) · [CI runs](https://github.com/juhjuhx/OpenDeSqueeze/actions)
