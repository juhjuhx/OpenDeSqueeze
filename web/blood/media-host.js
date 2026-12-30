// Browser-only picker, codecs and filesystem/download adapter. Product UI/settings are Blood.
import { start } from './runtime/host.js';
const MAX_PIXELS=40_000_000, MAX_SIDE=16384;
const input=document.getElementById('file-input'), downloads=document.getElementById('downloads');
const urls=new Set();
function dimensions(w,h) {
  if(!Number.isSafeInteger(w)||!Number.isSafeInteger(h)||w<2||h<2||w>MAX_SIDE||h>MAX_SIDE||w*h>MAX_PIXELS) throw Error('尺寸超過安全配置上限（40 MP / 16384 px）');
}
function parse(tsv) {
  const [factor,keep,format,quality,codec,rate,audio,hdr,...rest]=tsv.split('\t');
  let f=Number(factor),q=Number(quality),b=Number(rate);
  if(rest.length||!Number.isInteger(f)||f<1010||f>3000||!['0','1'].includes(keep)||!['JPEG','PNG','WEBP'].includes(format)||!Number.isInteger(q)||q<80||q>100||!['AUTO','AVC','HEVC','AV1'].includes(codec)||!Number.isInteger(b)||b<4||b>100||!['0','1'].includes(audio)||!['0','1'].includes(hdr))throw Error('Blood 設定資料無效');
  return {factor:f,keep:keep==='1',format,quality:q,codec,rate:b,audio:audio==='1',hdr:hdr==='1'};
}
const corePromise=fetch('./desqueeze.wasm').then(async r=>{
  if(!r.ok) throw Error('Blood 核心無法載入');
  const {instance}=await WebAssembly.instantiate(await r.arrayBuffer(),{});
  const e=instance.exports;e.__wasm_call_ctors?.();
  for(const n of ['blood_alloc','blood_free','ods_output_width','ods_output_height','ods_resample_u8']) if(typeof e[n]!=='function') throw Error('Blood ABI missing '+n);
  return e;
});
function geom(e,w,h,s){dimensions(w,h);const result=[Number(e.ods_output_width(BigInt(w),BigInt(s.factor),Number(s.keep))),Number(e.ods_output_height(BigInt(h),BigInt(s.factor),Number(s.keep)))];dimensions(...result);return result}
function canvas(w,h){const c=document.createElement('canvas');c.width=w;c.height=h;return c}
function resample(e,rgba,sw,sh,dw,dh,ctx){
  dimensions(sw,sh);dimensions(dw,dh);
  const sn=rgba.byteLength,dn=dw*dh*4;let sp=0,dp=0;
  try{
    sp=e.blood_alloc(sn,16)>>>0;if(!sp)throw Error('Blood source allocation failed');
    dp=e.blood_alloc(dn,16)>>>0;if(!dp)throw Error('Blood result allocation failed');
    new Uint8Array(e.memory.buffer,sp,sn).set(rgba);
    const code=e.ods_resample_u8(sp,sn,dp,dn,BigInt(sw),BigInt(sh),BigInt(sw*4),BigInt(dw),BigInt(dh),BigInt(dw*4),4n);
    if(code!==1)throw Error('Blood pixel transform failed: '+code);
    const pixels=new Uint8ClampedArray(new Uint8Array(e.memory.buffer,dp,dn));
    ctx.putImageData(new ImageData(pixels,dw,dh),0,0);
  }finally{if(dp)e.blood_free(dp,dn);if(sp)e.blood_free(sp,sn)}
}
function basename(f){return f.name.replace(/\.[^.]*$/,'')+'_desqueezed'}
async function photo(f,s,e){
  if(s.hdr)throw Error('瀏覽器 RGBA8 路徑無法保證保留 HDR；請關閉 Preserve HDR');
  const bmp=await createImageBitmap(f);let src,dst;
  try{
    const [dw,dh]=geom(e,bmp.width,bmp.height,s);
    src=canvas(bmp.width,bmp.height);dst=canvas(dw,dh);
    const sc=src.getContext('2d',{willReadFrequently:true}),dc=dst.getContext('2d');
    if(!sc||!dc)throw Error('瀏覽器無法配置畫布');
    sc.drawImage(bmp,0,0);
    resample(e,sc.getImageData(0,0,bmp.width,bmp.height).data,bmp.width,bmp.height,dw,dh,dc);
    const mime={JPEG:'image/jpeg',PNG:'image/png',WEBP:'image/webp'}[s.format];
    const blob=await new Promise((resolve,reject)=>dst.toBlob(b=>b?resolve(b):reject(Error('圖片編碼失敗')),mime,s.quality/100));
    if(blob.type!==mime)throw Error('所選圖片格式未受支援');
    return new File([blob],basename(f)+'.'+({JPEG:'jpg',PNG:'png',WEBP:'webp'}[s.format]),{type:mime});
  }finally{bmp.close();if(src)src.width=src.height=1;if(dst)dst.width=dst.height=1}
}
async function video(f,s,e,status){
  if(s.hdr)throw Error('此 Web RGBA8 路徑尚未認證 HDR');
  if(!('VideoEncoder'in window)||!('VideoDecoder'in window))throw Error('WebCodecs unavailable');
  const mb=await import('https://cdn.jsdelivr.net/npm/mediabunny@1.61.3/+esm');
  const input=new mb.Input({formats:mb.ALL_FORMATS,source:new mb.BlobSource(f)});
  if(!await input.canRead())throw Error('無法讀取影片');
  const tr=await input.getPrimaryVideoTrack();if(!tr||!await tr.canDecode())throw Error('影片解碼不受支援');
  const [dw,dh]=geom(e,await tr.getDisplayWidth(),await tr.getDisplayHeight(),s);
  const opts=s.codec==='AUTO'?['hevc','avc']: [s.codec.toLowerCase()];
  const codec=await mb.getFirstEncodableVideoCodec(opts,{width:dw,height:dh});
  if(!codec)throw Error('編碼器不支援所選格式／尺寸');
  const target=new mb.BufferTarget(),output=new mb.Output({format:new mb.Mp4OutputFormat(),target});
  let src,dst,sc,dc;
  const conversion=await mb.Conversion.init({input,output,tracks:'primary',
    audio:{discard:!s.audio},
    video:{codec,quality:new mb.Quality({bitrate:s.rate*1e6}),hardwareAcceleration:'prefer-hardware',forceTranscode:true,processedWidth:dw,processedHeight:dh,
    process(sample){const w=sample.displayWidth,h=sample.displayHeight;dimensions(w,h);
      if(!src||src.width!==w||src.height!==h){src=canvas(w,h);sc=src.getContext('2d',{willReadFrequently:true})}
      if(!dst){dst=canvas(dw,dh);dc=dst.getContext('2d')}
      if(!sc||!dc)throw Error('無法配置影片畫布');
      sample.draw(sc,0,0);
      resample(e,sc.getImageData(0,0,w,h).data,w,h,dw,dh,dc);
      return dst
    } }});
  if(!conversion.isValid)throw Error('影片轉換無效');
  conversion.onProgress=p=>status('Blood 影格處理 '+Math.round(p*100)+'%');
  try{await conversion.execute();if(!target.buffer)throw Error('沒有輸出資料');return new File([target.buffer],basename(f)+'.mp4',{type:'video/mp4'})}
  finally{if(src)src.width=src.height=1;if(dst)dst.width=dst.height=1}
}
let selected=[],busy=false,host=null;
function external(code,value){host?.external(code,String(value).slice(0,900))}
function selection(files){if(busy)return;selected=Array.from(files);external(101,selected.length?selected.length+' 個檔案 · '+selected.map(f=>f.name).join(', '):'')}
function result(file){const url=URL.createObjectURL(file);urls.add(url);const link=document.createElement('a');link.href=url;link.download=file.name;link.textContent='下載 '+file.name;downloads.append(link)}
async function exportBatch(tsv){
  if(busy)return;busy=true;external(103,'1');
  let ok=0,failed=0;const failures=[];
  try{const s=parse(tsv),e=await corePromise,files=selected.slice();if(!files.length)throw Error('請先選檔');
    for(const f of files){try{external(102,'處理 '+f.name);
      const out=f.type.startsWith('image/')?await photo(f,s,e):f.type.startsWith('video/')?await video(f,s,e,v=>external(102,v)):null;
      if(!out)throw Error('未知媒體類型');result(out);ok++
    }catch(err){failed++;failures.push(f.name+': '+String(err.message??err));}}
    external(102,ok+' 成功／'+failed+' 失敗'+(failures.length?' · '+failures.join('；'):''));
  }catch(err){external(102,String(err.message??err));}
  finally{busy=false;external(103,'0')}
}
input.addEventListener('change',()=>{selection(input.files);input.value=''});
document.getElementById('surface').addEventListener('dragover',e=>e.preventDefault());
document.getElementById('surface').addEventListener('drop',e=>{e.preventDefault();selection(e.dataTransfer.files)});
window.addEventListener('pagehide',e=>{if(!e.persisted)for(const u of urls)URL.revokeObjectURL(u)});
try{
  await corePromise;
  host=await start({onCommand(command,payload,api){host=api;if(command===1&&!busy){input.click()}else if(command===2)void exportBatch(payload)}});
  document.getElementById('status').textContent='Blood UI + Blood pixel engine · 裝置內處理';
  if('serviceWorker'in navigator&&location.protocol.startsWith('http'))navigator.serviceWorker.register('./sw.js').catch(()=>{});
}catch(err){document.getElementById('status').textContent='無法啟動 Blood';const el=document.getElementById('error');el.hidden=false;el.textContent=String(err.message??err)}
