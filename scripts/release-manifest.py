import hashlib, json, pathlib, os
root = pathlib.Path("release")
assets = []
for p in sorted(root.iterdir()):
    if p.is_file() and p.name not in ("SHA256SUMS", "manifest.json"):
        assets.append({"name": p.name, "size": p.stat().st_size, "sha256": hashlib.file_digest(p.open("rb"), "sha256").hexdigest()})
if not assets:
    raise SystemExit("No release assets")
(root / "SHA256SUMS").write_text("".join(a["sha256"]+"  "+a["name"]+"\n" for a in assets))
(root / "manifest.json").write_text(json.dumps({"commit": os.environ.get("GITHUB_SHA"), "channel": "preview", "assets": assets}, indent=2)+"\n")
