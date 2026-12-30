"""Small, fail-closed patch against official v0.0.26; no product widgets in JS."""
from pathlib import Path
import sys
p=Path(sys.argv[1])
def edit(file, old, new):
    f=p/file
    s=f.read_text()
    if s.count(old)!=1: raise SystemExit(f"Blood host ABI drift: {file}: {old[:70]}")
    f.write_text(s.replace(old,new))
edit("window.js", "    get dead() { return dead },", """    get dead() { return dead },
    takeCommand() { return guard(() => e.ods_command(handle)) },
    exportPayload() { return guard(() => {
      const n = e.ods_export_payload(handle, 0, 0)
      if (n <= 0 || n > 4096) throw Error('Invalid Blood payload length')
      const ptr = alloc(n)
      try {
        if (e.ods_export_payload(handle, ptr, n) !== n) throw Error('Blood payload changed')
        return decoder.decode(new Uint8Array(e.memory.buffer, ptr, n))
      } finally { e.blood_free(ptr, n) }
    }) },
    external(code, value) { return guard(() => {
      const bytes = encoder.encode(value)
      if (bytes.length > 4096) throw Error('External payload too large')
      const n = Math.max(1, bytes.length), ptr = alloc(n)
      try {
        new Uint8Array(e.memory.buffer, ptr, bytes.length).set(bytes)
        if (e.ods_external(handle, code, ptr, bytes.length) !== 1) throw Error('Blood rejected external event')
      } finally { e.blood_free(ptr, n) }
    }) },
""")
edit("host.js", "    return frame\n  }\n\n  function repaintIfInterleaved", """    const command = ui.takeCommand()
    if (command !== 0 && opts.onCommand) {
      try { opts.onCommand(command, command === 2 ? ui.exportPayload() : '', bridge) }
      catch (err) { failRuntime(err) }
    }
    return frame
  }

  const bridge = {
    external(code, value) {
      if (tornDown || ui.dead) throw Error('Blood window closed')
      ui.external(code, value)
      if (!raf) raf = requestAnimationFrame(() => { raf=0; send() })
    }
  }

  function repaintIfInterleaved""")
edit("host.js","    return teardown\n  } catch (err) {", "    return bridge\n  } catch (err) {")
edit("host.js", """if (typeof document !== 'undefined' && document.getElementById('surface')) {
  start().catch(fail)
}""", "// Application starts the official host explicitly, after its media ABI is ready.")
