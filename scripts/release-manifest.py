"""Create an exact, immutable release inventory from same-run artifacts.
This verifies package structure, not device behavior or production signing.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
from zipfile import ZipFile, BadZipFile

EXPECTED = {
    "OpenDeSqueeze-Android-debug.apk": (
        "android-arm64", "debug-signed",
        {"AndroidManifest.xml", "classes.dex",
         "lib/arm64-v8a/libdesqueeze_jni.so", "lib/arm64-v8a/libdesqueeze.so"}
    ),
    "OpenDeSqueeze-iOS-unsigned.ipa": (
        "ios-arm64", "unsigned",
        {"Payload/OpenDeSqueeze.app/Info.plist", "Payload/OpenDeSqueeze.app/OpenDeSqueeze"}
    ),
    "OpenDeSqueeze-Web.zip": (
        "web", "not-applicable",
        {"index.html", "manifest.webmanifest", "sw.js", "assets/icon.svg"}
    ),
}

PROFILES = {
    "mobile-web": set(EXPECTED),
    "web": {"OpenDeSqueeze-Web.zip"},
}
OUTPUTS = {"manifest.json", "SHA256SUMS"}

def check_zip(path: Path, required: set[str]) -> None:
    try:
        with ZipFile(path) as archive:
            names = archive.namelist()
            if len(set(names)) != len(names):
                raise ValueError(f"{path.name}: duplicate ZIP member")
            for name in names:
                parts = PurePosixPath(name).parts
                if not parts or name.startswith("/") or ".." in parts or "\\" in name:
                    raise ValueError(f"{path.name}: unsafe ZIP member")
            missing = required.difference(names)
            if missing:
                raise ValueError(f"{path.name}: missing members {sorted(missing)}")
            for name in required:
                if archive.getinfo(name).file_size <= 0:
                    raise ValueError(f"{path.name}: empty member {name}")
            bad = archive.testzip()
            if bad is not None:
                raise ValueError(f"{path.name}: corrupt member {bad}")
    except BadZipFile as exc:
        raise ValueError(f"{path.name}: not a valid ZIP archive") from exc

def create_inventory(root: Path, profile: str, commit: str) -> dict:
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        raise ValueError("Missing exact GITHUB_SHA")
    if not root.is_dir():
        raise ValueError("Missing release directory")
    entries = [p for p in root.iterdir() if p.name not in OUTPUTS]
    if any(not p.is_file() or p.is_symlink() for p in entries):
        raise ValueError("Unexpected artifact directory or symlink")
    names = {p.name for p in entries}
    wanted = PROFILES[profile]
    if names != wanted:
        raise ValueError(f"Unexpected release set: missing={sorted(wanted-names)}, extra={sorted(names-wanted)}")
    assets = []
    for path in sorted(entries):
        platform, signing, required = EXPECTED[path.name]
        check_zip(path, required)
        with path.open("rb") as stream:
            checksum = hashlib.file_digest(stream, "sha256").hexdigest()
        assets.append({
            "name": path.name,
            "size": path.stat().st_size,
            "sha256": checksum,
            "platform": platform,
            "signing": signing,
        })
    inventory = {
        "schema": 2, "commit": commit, "channel": "preview",
        "profile": profile, "physical_device_acceptance": "NOT_VERIFIED_BY_MANIFEST",
        "assets": assets,
    }
    (root / "SHA256SUMS").write_text("".join(a["sha256"] + "  " + a["name"] + "\n" for a in assets), encoding="utf-8")
    (root / "manifest.json").write_text(json.dumps(inventory, indent=2) + "\n", encoding="utf-8")
    return inventory

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--profile", choices=PROFILES, required=True)
    parser.add_argument("--root", type=Path, default=Path("release"))
    args = parser.parse_args()
    try:
        inventory = create_inventory(args.root, args.profile, os.environ.get("GITHUB_SHA", ""))
    except (ValueError, OSError) as exc:
        raise SystemExit(str(exc)) from exc
    print(f"Verified {len(inventory['assets'])} package structures for {inventory['commit']}")

if __name__ == "__main__":
    main()
