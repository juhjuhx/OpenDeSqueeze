from pathlib import Path
import sys
stage=Path(sys.argv[1])
p=stage/"runtime/render.js"
s=p.read_text()
old="    ink.fillStyle = fill\n    const tx = x + (align & 3) * w / 2"
new="""    ink.fillStyle = fill
    const tx = x + (align & 3) * w / 2
    if (['OpenDeSqueeze','1.33×','STATUS','EXPORT IN PROGRESS'].includes(text)) {
      const m=ink.measureText(text)
      const none=bounds.every(v=>v===0)
      const left=none?x:Math.max(x,bounds[0])
      const right=none?x+w:Math.min(x+w,bounds[0]+bounds[2])
      const actualLeft=tx-m.actualBoundingBoxLeft, actualRight=tx+m.actualBoundingBoxRight
      globalThis.__odsTextProbe ??= {}
      globalThis.__odsTextProbe[text]={text,font:ink.font,x,y,w,h,bounds,actualLeft,actualRight,left,right,
        canvasWidth:ink.canvas.width,scale,ok:actualLeft>=left-1&&actualRight<=right+1};
    }"""
assert s.count(old)==1
p.write_text(s.replace(old,new))
