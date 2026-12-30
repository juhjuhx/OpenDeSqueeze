"""Verify candidate assets without accepting legacy artifacts as a Blood V2 build."""
import hashlib,json,os,re
from pathlib import Path,PurePosixPath
from zipfile import ZipFile
root=Path("release")
sha=os.environ.get("GITHUB_SHA","")
if not re.fullmatch(r"[0-9a-f]{40}",sha): raise SystemExit("Exact commit required")
expected={
 "OpenDeSqueeze-Android-Blood-native-debug.apk":{"AndroidManifest.xml","classes.dex","lib/arm64-v8a/libdesqueeze.so","lib/arm64-v8a/libdesqueeze_jni.so","lib/arm64-v8a/libods_android.so","lib/arm64-v8a/libods_pixels_jni.so","assets/licenses/Blood-MIT.txt"},
 "OpenDeSqueeze-iOS-Blood-native-unsigned.ipa":{"Payload/OpenDeSqueeze.app/Info.plist","Payload/OpenDeSqueeze.app/OpenDeSqueeze","Payload/OpenDeSqueeze.app/ThirdPartyLicenses/Blood-MIT.txt"},
 "OpenDeSqueeze-Web.zip":{"index.html","surface.wasm","desqueeze.wasm","media-host.js","runtime/host.js","runtime/LICENSE-Blood"},
 "OpenDeSqueeze-Blood-v2-desktop-linux-x64.zip":{"OpenDeSqueeze-Blood-v2-desktop-linux-x64/ods-native","OpenDeSqueeze-Blood-v2-desktop-linux-x64/libdesqueeze.so","OpenDeSqueeze-Blood-v2-desktop-linux-x64/launch-native.sh","OpenDeSqueeze-Blood-v2-desktop-linux-x64/BUILD-RECEIPT.txt"},
 "OpenDeSqueeze-Blood-v2-desktop-macos-arm64.zip":{"OpenDeSqueeze-Blood-v2-desktop-macos-arm64/ods-native","OpenDeSqueeze-Blood-v2-desktop-macos-arm64/libdesqueeze.dylib","OpenDeSqueeze-Blood-v2-desktop-macos-arm64/launch-native.sh","OpenDeSqueeze-Blood-v2-desktop-macos-arm64/BUILD-RECEIPT.txt"},
}
if set(p.name for p in root.iterdir())!=set(expected): raise SystemExit("Unexpected asset set")
assets=[]
for p in sorted(root.iterdir()):
 if not p.is_file() or p.is_symlink(): raise SystemExit("Invalid artifact")
 with ZipFile(p) as z:
  names=z.namelist()
  assert len(set(names))==len(names)
  for n in names:
   assert not n.startswith("/") and ".." not in PurePosixPath(n).parts and "\\" not in n
  assert expected[p.name].issubset(names), f"{p}: missing {expected[p.name]-set(names)}"
  assert all(z.getinfo(n).file_size>0 for n in expected[p.name])
  assert z.testzip() is None
 with p.open("rb") as fil: digest=hashlib.file_digest(fil,"sha256").hexdigest()
 assets.append({"name":p.name,"bytes":p.stat().st_size,"sha256":digest})
(root/"SHA256SUMS").write_text("".join(f'{x["sha256"]}  {x["name"]}\n' for x in assets))
(root/"manifest.json").write_text(json.dumps({"schema":3,"commit":sha,"profile":"blood-v2-native-preview","physical_device_acceptance":"NOT_VERIFIED","assets":assets},indent=2)+"\n")
