import ctypes
from pathlib import Path
import os
import sys
import json
import subprocess
import tempfile
import unittest

from media_host import Options, Core, export_batch

ROOT = Path(__file__).resolve().parents[1]
LIB = ROOT / "blood-core" / "out" / "desktop" / ("libdesqueeze.dylib" if sys.platform == "darwin" else "libdesqueeze.so")
REQUIRED = os.environ.get("ODS_TEST_NATIVE_MEDIA") == "1"
DEFAULT = "2000\t1\tPNG\t95\tAUTO\t16\t1\t0"

class OptionsTests(unittest.TestCase):
    def test_contract(self):
        opts = Options.parse(DEFAULT)
        self.assertEqual(opts.factor, 2000)
        self.assertTrue(opts.height)
        self.assertTrue(opts.audio)
        self.assertEqual(opts.photo, "PNG")

    def test_invalid_flags_and_limits(self):
        for value in ("2000\t2\tPNG\t95\tAUTO\t16\t1\t0",
                      "3001\t1\tPNG\t95\tAUTO\t16\t1\t0",
                      "2000\t1\tPNG\t95\tH266\t16\t1\t0"):
            with self.assertRaises(ValueError):
                Options.parse(value)

class NativeCoreTests(unittest.TestCase):
    def setUp(self):
        try:
            self.core = Core(LIB)
        except (OSError, AttributeError) as error:
            if REQUIRED:
                raise
            self.skipTest(f"Integrated Blood core not available in this branch: {error}")

    def test_real_blood_rgba_resample(self):
        src = bytes([255, 0, 0, 255, 0, 0, 255, 0])
        got = self.core.transform(src, 2, 1, 1, 1, 4)
        self.assertEqual(got, bytes([255, 0, 0, 128]))

    def test_photo_export_and_no_overwrite(self):
        try:
            from PIL import Image
        except ImportError:
            if REQUIRED:
                raise
            self.skipTest("Pillow unavailable")
        opts = Options.parse(DEFAULT)
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            source = root / "sample.png"
            Image.new("RGBA", (4, 4), (220, 50, 30, 128)).save(source)
            self.assertEqual(export_batch([source], root, opts, LIB), 1)
            output = root / "sample-desqueezed.png"
            with Image.open(output) as rendered:
                self.assertEqual(rendered.size, (8, 4))
                self.assertEqual(rendered.getpixel((3, 2)), (220, 50, 30, 128))
            original = output.read_bytes()
            with self.assertRaises(ValueError):
                export_batch([source], root, opts, LIB)
            self.assertEqual(output.read_bytes(), original)

    def test_cfr_video_exports_real_frames_and_audio(self):
        from media_host import video_rate_and_stream
        opts = Options.parse(DEFAULT)
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            source = root / "sample.mp4"
            subprocess.run(["ffmpeg", "-v", "error", "-nostdin", "-y",
                "-f", "lavfi", "-i", "testsrc2=size=64x48:rate=10:duration=1",
                "-f", "lavfi", "-i", "sine=frequency=440:sample_rate=48000:duration=1",
                "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", "-shortest", str(source)],
                check=True)
            self.assertEqual(export_batch([source], root, opts, LIB), 1)
            output = root / "sample-desqueezed.mp4"
            stream, rate, count = video_rate_and_stream(output)
            self.assertEqual((stream["width"], stream["height"]), (128, 48))
            self.assertEqual(rate, 10)
            self.assertEqual(count, 10)
            audio = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams",
                "a:0", "-show_entries", "stream=codec_name", "-of", "json", str(output)]))
            self.assertEqual(audio["streams"][0]["codec_name"], "aac")
