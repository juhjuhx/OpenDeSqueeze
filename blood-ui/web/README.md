# Browser surface adapter

Build from this directory with:

```sh
blood build ods.web --target wasm32-unknown-unknown --emit cdylib -o ods-ui.wasm
```

The implementation exports the exact official ui.web protocol (12 planes, edits,
open/close/step). Use the matching Blood v0.0.26 `pkg/ui/web/js` modules in the browser
shell. Extend their returned `openWindow` object with:

- `ods_command(handle)`: consume pending picker/export once (0, 1, 2).
- `ods_export_payload(handle, ptr, cap)`: ASCII TSV, returns required bytes; call
  with ptr=0/cap=0 for size or provide 128 bytes.
- `ods_external(handle, code, ptr, len)`: UTF8 event, 1 accepted, 0 rejected.
  Call with bytes from the existing native file input/drop/media APIs and then
  request another render tick, so changes are rendered by the Blood scene.

The host retains selected files and uses authorized local browser APIs for the
actual export. All clickable controls and their appearance are declared in the
shared Blood module; the official JS host mirrors semantic accessibility only.
