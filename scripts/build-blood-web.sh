#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v blood >/dev/null
export BLOOD_TOOLCHAIN=0.0.26
blood --version
command -v node >/dev/null
command -v python3 >/dev/null
stage="$(mktemp -d)"
upstream="$(mktemp -d)"
uiwork="$(mktemp -d)"
trap 'rm -rf "$stage" "$upstream" "$uiwork"' EXIT
git -C "$upstream" init -q
git -C "$upstream" fetch -q --depth=1 https://github.com/anomalyco/blood.git 5e39bf1df33b6f948a10ad29dc8060682bf0233d
git -C "$upstream" checkout -q --detach FETCH_HEAD
test "$(git -C "$upstream" rev-parse HEAD)" = 5e39bf1df33b6f948a10ad29dc8060682bf0233d
mkdir -p "$stage/runtime" "$stage/assets" dist
cp web/blood/index.html web/blood/media-host.js "$stage/"
cp web/manifest.webmanifest web/LICENSE "$stage/"
cp web/assets/icon.svg "$stage/assets/"
python3 scripts/test-brand-icons.py --web-stage "$stage"
cp "$upstream/LICENSE" "$stage/runtime/LICENSE-Blood"
for name in abi editor host render trap window; do cp "$upstream/pkg/ui/web/js/$name.js" "$stage/runtime/"; done
shader="$(find "$upstream/pkg" -name 'ui.wgsl' -type f -print -quit)"
if [[ -n "$shader" ]]; then cp "$shader" "$stage/runtime/ui.wgsl"; fi
python3 scripts/patch-blood-web-host.py "$stage/runtime"
# Build both UI packages in an isolated workspace: .Path resolution requires a common ancestor.
cp -R blood-ui "$uiwork/"
# In a workspace toolchain belongs to its root, not member packages.
python3 - "$uiwork" <<'PYMEM'
from pathlib import Path
import sys
root=Path(sys.argv[1])
for path in [root/"blood-ui/package.blood", root/"blood-ui/web/package.blood"]:
    src=path.read_text(); pin='    toolchain: "0.0.26"\n'
    assert src.count(pin)==1, path
    path.write_text(src.replace(pin, ""))
PYMEM
cat > "$uiwork/workspace.blood" <<'BLOOD'
Workspace { members: ["blood-ui", "blood-ui/web"], toolchain: "0.0.26" }
BLOOD
(cd "$uiwork" && blood pkg lock && blood check blood-ui && blood test blood-ui && blood build ods.web --target wasm32-unknown-unknown --emit cdylib -o "$stage/surface.wasm")
bash scripts/build-local.sh blood-wasm
cp blood-core/out/wasm/desqueeze.wasm "$stage/desqueeze.wasm"
cp web/blood/sw.js "$stage/sw.js"
node scripts/check-blood-web-v2.mjs "$stage"
python3 - "$stage" <<'PY'
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import sys
root=Path(sys.argv[1])
out=Path('dist/OpenDeSqueeze-Web.zip')
with ZipFile(out,'w',compression=ZIP_DEFLATED,compresslevel=9) as z:
    for p in sorted(root.rglob('*')):
        if p.is_file(): z.write(p,p.relative_to(root))
with ZipFile(out) as z: assert z.testzip() is None
PY
