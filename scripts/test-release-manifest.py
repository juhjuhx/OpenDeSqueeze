"""Synthetic archive fixtures: validates the actual release gate, not actual APK/IPA."""
import importlib.util
from pathlib import Path
import tempfile
import unittest
from zipfile import ZipFile

spec = importlib.util.spec_from_file_location("release_manifest", Path(__file__).with_name("release-manifest.py"))
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
SHA = "a" * 40

def fixture(root, name, omit=None, extra=None):
    with ZipFile(root / name, "w") as archive:
        for entry in sorted(mod.EXPECTED[name][2]):
            if entry != omit:
                archive.writestr(entry, b"synthetic fixture")
        if extra:
            archive.writestr(extra, b"bad")

class ManifestTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)

    def populate(self):
        for name in mod.PROFILES["mobile-web"]:
            fixture(self.root, name)

    def test_full_exact_inventory(self):
        self.populate()
        inv = mod.create_inventory(self.root, "mobile-web", SHA)
        self.assertEqual(inv["commit"], SHA)
        self.assertEqual(len(inv["assets"]), 3)
        self.assertEqual(len((self.root/"SHA256SUMS").read_text().splitlines()), 3)
        self.assertEqual(mod.create_inventory(self.root,"mobile-web",SHA), inv)

    def test_missing_platform_fails(self):
        fixture(self.root, "OpenDeSqueeze-Web.zip")
        with self.assertRaisesRegex(ValueError, "missing"):
            mod.create_inventory(self.root, "mobile-web", SHA)

    def test_web_profile(self):
        fixture(self.root, "OpenDeSqueeze-Web.zip")
        inv = mod.create_inventory(self.root, "web", SHA)
        self.assertEqual(len(inv["assets"]), 1)

    def test_missing_native_library_fails(self):
        self.populate()
        fixture(self.root, "OpenDeSqueeze-Android-debug.apk", omit="lib/arm64-v8a/libdesqueeze_jni.so")
        with self.assertRaisesRegex(ValueError, "missing members"):
            mod.create_inventory(self.root, "mobile-web", SHA)

    def test_corrupt_zip_fails(self):
        self.populate()
        (self.root / "OpenDeSqueeze-iOS-unsigned.ipa").write_bytes(b"broken")
        with self.assertRaisesRegex(ValueError, "valid ZIP"):
            mod.create_inventory(self.root, "mobile-web", SHA)

    def test_extra_file_fails(self):
        self.populate()
        (self.root / "unknown.zip").write_bytes(b"unexpected")
        with self.assertRaisesRegex(ValueError, "extra"):
            mod.create_inventory(self.root, "mobile-web", SHA)

    def test_unsafe_zip_member_fails(self):
        fixture(self.root, "OpenDeSqueeze-Web.zip", extra="../secret")
        with self.assertRaisesRegex(ValueError,"unsafe ZIP member"):
            mod.create_inventory(self.root,"web",SHA)

    def test_missing_source_fails(self):
        self.populate()
        with self.assertRaisesRegex(ValueError, "GITHUB_SHA"):
            mod.create_inventory(self.root,"mobile-web","")

if __name__ == "__main__":
    unittest.main()
