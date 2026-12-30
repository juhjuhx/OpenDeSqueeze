import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import http from 'node:http';
import path from 'node:path';
import {pathToFileURL} from 'node:url';

const root=path.resolve(process.argv[2]), modulePath=process.env.BLOOD_PLAYWRIGHT;
assert(modulePath,'BLOOD_PLAYWRIGHT must reference pinned Playwright index.mjs');
const {chromium}=await import(pathToFileURL(modulePath));
const mime={'.html':'text/html; charset=utf-8','.js':'application/javascript','.wasm':'application/wasm','.json':'application/json','.webmanifest':'application/manifest+json','.svg':'image/svg+xml','.wgsl':'text/plain'};
const server=http.createServer(async (req,res)=>{
  try{
    const pathname=decodeURIComponent(new URL(req.url,'http://localhost').pathname);
    const file=path.resolve(root,'.'+(pathname==='/'?'/index.html':pathname));
    if(!file.startsWith(root+path.sep))throw new Error('escape');
    const data=await fs.readFile(file);
    res.writeHead(200,{'Content-Type':mime[path.extname(file)]||'application/octet-stream','Cache-Control':'no-store'});res.end(data);
  }catch{res.writeHead(404);res.end('not found')}
});
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
let browser;
try{
  browser=await chromium.launch({headless:true});
  const page=await browser.newPage({viewport:{width:440,height:850},acceptDownloads:true});
  const errors=[];
  page.on('pageerror',e=>errors.push(String(e)));
  await page.goto('http://127.0.0.1:'+server.address().port,{waitUntil:'networkidle'});
  await page.waitForFunction(()=>document.querySelector('#status')?.textContent.includes('Blood UI + Blood pixel engine'),{},{timeout:30000});
  assert.equal(await page.locator('#error').isVisible(),false,'startup must not report error');
  const choose=page.getByRole('button',{name:'Choose / replace media'}).first();
  await choose.waitFor({state:'visible',timeout:15000});
  // Generate a deterministic synthetic 16x16 image. This is not user media.
  const png=await page.evaluate(()=>{
    const c=document.createElement('canvas');c.width=c.height=16;
    const x=c.getContext('2d');x.fillStyle='#b71c1c';x.fillRect(0,0,8,16);x.fillStyle='#1976d2';x.fillRect(8,0,8,16);
    return c.toDataURL('image/png').split(',')[1];
  });
  const b=await choose.boundingBox();assert(b);
  const chooserPromise=page.waitForEvent('filechooser',{timeout:15000});
  // Click the Blood-projected native control's screen coordinates, not the hidden HTML input.
  await page.mouse.click(b.x+b.width/2,b.y+b.height/2);
  const chooser=await chooserPromise;
  await chooser.setFiles({name:'synthetic-16.png',mimeType:'image/png',buffer:Buffer.from(png,'base64')});
  const exportBtn=page.getByRole('button',{name:'Export selected media'}).first();
  await exportBtn.waitFor({state:'visible',timeout:15000});
  const eb=await exportBtn.boundingBox();assert(eb);
  await page.mouse.click(eb.x+eb.width/2,eb.y+eb.height/2);
  const link=page.getByRole('link',{name:'下載 synthetic-16_desqueezed.jpg'});
  await link.waitFor({state:'visible',timeout:30000});
  const downloadPromise=page.waitForEvent('download',{timeout:15000});
  await link.click();
  const download=await downloadPromise;
  assert.equal(download.suggestedFilename(),'synthetic-16_desqueezed.jpg');
  const data=await fs.readFile(await download.path());
  assert.equal(data[0],255);assert.equal(data[1],216);
  const [w,h]=await page.evaluate(async b64=>{
    const bytes=Uint8Array.from(atob(b64),c=>c.charCodeAt(0));
    const image=await createImageBitmap(new Blob([bytes],{type:'image/jpeg'}));
    const out=[image.width,image.height];image.close();return out;
  },data.toString('base64'));
  assert.deepEqual([w,h],[16,12]);
  assert.equal(await page.locator('#error').isVisible(),false);
  assert.deepEqual(errors,[]);
  console.log('Chromium: actual Blood controls → system picker → Blood pixel export → downloaded JPEG 16×12 PASS');
}finally{
  await browser?.close();
  await new Promise(resolve=>server.close(resolve));
}
