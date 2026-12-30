"""Regression checks for actual desktop source (no Blood installation required)."""
import pathlib
import tempfile
import unittest
from unittest.mock import patch
from desqueeze import display_dimensions, convert


class GeometryTest(unittest.TestCase):
    def test_rotated_portrait(self):
        self.assertEqual(display_dimensions({"width": 6000, "height": 4000, "side_data_list": [{"rotation": -90}]}), (4000, 6000))

    def test_180_and_legacy_tag(self):
        self.assertEqual(display_dimensions({"width": 4000, "height": 6000, "tags":{"rotate":"180"}}), (4000, 6000))
        self.assertEqual(display_dimensions({"width": 6000, "height": 4000, "tags":{"rotate":"270"}}), (4000, 6000))

    def test_invalid_rotation(self):
        with self.assertRaises(ValueError):
            display_dimensions({"width": 4000, "height": 6000, "side_data_list":[{"rotation":45}]})

    def test_existing_output_never_touched(self):
        with tempfile.TemporaryDirectory() as d:
            source, output = pathlib.Path(d)/"in.mp4", pathlib.Path(d)/"out.mp4"
            source.write_bytes(b"source")
            output.write_bytes(b"old")
            with self.assertRaises(ValueError):
                convert(source, output, 1330, True, "unused")
            self.assertEqual(output.read_bytes(), b"old")

    def test_hdr_declines_before_loading_library(self):
        with tempfile.TemporaryDirectory() as d:
            source, output = pathlib.Path(d)/"in.mp4", pathlib.Path(d)/"out.mp4"
            source.write_bytes(b"source")
            with patch("desqueeze.probe_video", return_value={"width":4000,"height":6000,"color_transfer":"smpte2084"}):
                with self.assertRaisesRegex(ValueError, "HDR"):
                    convert(source, output, 1330, True, "unused")
            self.assertFalse(output.exists())


if __name__ == "__main__":
    unittest.main()
