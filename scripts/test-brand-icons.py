#!/usr/bin/env python3
"""Verify coherent source geometry and actual loose iOS icon resources.

Uses only the standard library: iOS builders do not need PIL/actool.
"""
import argparse
import json
import plistlib
import struct
import re
import subprocess
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
ICONS = {
    "AppIcon60x60@2x.png": 120,
    "AppIcon60x60@3x.png": 180,
    "AppIcon76x76.png": 76,
    "AppIcon76x76@2x.png": 152,
    "AppIcon83.5x83.5@2x.png": 167,
}
ANDROID = "{http://schemas.android.com/apk/res/android}"
SVG = "{http://www.w3.org/2000/svg}"


def png_rgb(data, width, height):
    assert data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR"
    w, h, depth, color = struct.unpack(">IIBB", data[16:26])
    assert (w, h, depth, color) == (width, height, 8, 2), (w, h, depth, color)
    assert b"tRNS" not in data, "PNG contains transparency"


def check_plist_and_icons(read):
    plist = plistlib.loads(read("Info.plist"))
    assert plist["CFBundleIdentifier"] == "org.opendesqueeze.preview"
    assert plist["CFBundleShortVersionString"] == "0.2.1"
    assert plist["CFBundleVersion"] == "2"
    for key, bases in (
        ("CFBundleIcons", ["AppIcon60x60"]),
        ("CFBundleIcons~ipad", ["AppIcon76x76", "AppIcon83.5x83.5"]),
    ):
        assert plist[key]["CFBundlePrimaryIcon"]["CFBundleIconFiles"] == bases
        for base in bases:
            assert any(name.startswith(base) for name in ICONS)
    for name, size in ICONS.items():
        data = read(name)
        png_rgb(data, size, size)
        assert data == (ROOT / "ios/AppIcons" / name).read_bytes(), name


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ipa", type=Path)
    ap.add_argument("--apk", type=Path)
    ap.add_argument("--aapt", type=Path)
    ap.add_argument("--web-stage", type=Path)
    args = ap.parse_args()

    mark = (ROOT / "assets/opendesqueeze-mark.svg").read_bytes()
    assert mark == (ROOT / "web/assets/icon.svg").read_bytes()
    manifest = json.loads((ROOT / "web/manifest.webmanifest").read_text())
    assert any(i["src"] == "./assets/icon.svg" for i in manifest["icons"])
    svg_paths = ET.fromstring(mark).findall(SVG + "path")
    vector = ET.parse(ROOT / "app/src/main/res/drawable/ic_launcher.xml").getroot()
    android_paths = vector.findall("path")
    assert len(svg_paths) == len(android_paths) == 3
    assert vector.attrib[ANDROID + "viewportWidth"] == vector.attrib[ANDROID + "viewportHeight"] == "1024"
    for s, a in zip(svg_paths, android_paths):
        assert s.attrib["d"] == a.attrib[ANDROID + "pathData"]
        assert s.attrib["fill"] == a.attrib[ANDROID + "fillColor"]
    assert android_paths[-1].attrib[ANDROID + "fillType"] == "evenOdd"
    manifest = ET.parse(ROOT / "app/src/main/AndroidManifest.xml").getroot()
    assert manifest.find("application").attrib[ANDROID + "icon"] == "@drawable/ic_launcher"
    png_rgb((ROOT / "assets/opendesqueeze-mark.png").read_bytes(), 1024, 1024)
    banner = ET.parse(ROOT / "assets/opendesqueeze-banner.svg").getroot()
    assert banner.attrib["viewBox"] == "0 0 1500 640"
    check_plist_and_icons(lambda name: (ROOT / ("ios/Info.plist" if name == "Info.plist" else "ios/AppIcons/" + name)).read_bytes())
    if args.web_stage:
        assert (args.web_stage / "assets/icon.svg").read_bytes() == mark
        manifest = json.loads((args.web_stage / "manifest.webmanifest").read_text())
        assert any(i["src"] == "./assets/icon.svg" for i in manifest["icons"])
        print("Staged Web PWA icon byte identity PASS")
    if args.apk:
        assert args.aapt, "--aapt required with --apk"
        badging = subprocess.check_output([str(args.aapt), "dump", "badging", str(args.apk)], text=True)
        assert "versionCode='3'" in badging and "versionName='0.2.1'" in badging
        paths = re.findall(r"^application-icon-\d+:'([^']+)'", badging, re.MULTILINE)
        assert paths, "No resolved application icon in compiled APK"
        with ZipFile(args.apk) as archive:
            for name in set(paths):
                assert archive.getinfo(name).file_size > 0
        print("APK resolved launcher icon and version PASS")
    if args.ipa:
        with ZipFile(args.ipa) as archive:
            prefix = "Payload/OpenDeSqueeze.app/"
            check_plist_and_icons(lambda name: archive.read(prefix + name))
            assert archive.testzip() is None
        print("IPA icon references, payload bytes, RGB sizes and ZIP integrity PASS")
    print("Brand source, Android vector, Web icon and iOS icon references PASS")


if __name__ == "__main__":
    main()
