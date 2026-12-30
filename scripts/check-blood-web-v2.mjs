import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
const root=process.argv[2];assert(root);
const load=async name=>{const m=await WebAssembly.compile(fs.readFileSync(path.join(root,name)));assert.deepEqual(WebAssembly.Module.imports(m),[]);const obj=await WebAssembly.instantiate(m,{});obj.exports.__wasm_call_ctors?.();return obj.exports};
const core=await load('desqueeze.wasm');
assert.equal(core.ods_output_width(1920n,2000n,1),3840n);assert.equal(core.ods_output_height(2160n,1330n,0),1624n);
const src=core.blood_alloc(16,16)>>>0,dst=core.blood_alloc(16,16)>>>0;assert(src&&dst);
const rgba=Uint8Array.from([1,2,3,255,10,20,30,255,40,50,60,255,70,80,90,255]);
try{new Uint8Array(core.memory.buffer,src,16).set(rgba);assert.equal(core.ods_resample_u8(src,16,dst,16,2n,2n,8n,2n,2n,8n,4n),1);assert.deepEqual(new Uint8Array(core.memory.buffer,dst,16),rgba)}finally{core.blood_free(src,16);core.blood_free(dst,16)}
const ui=await load('surface.wasm');
for(const x of ['open_surface','close_surface','step_surface','edit_surface','ods_command','ods_export_payload','ods_external','read_surface_names','read_surface_controls','read_surface_surfaces'])assert.equal(typeof ui[x],'function',x);
const h=ui.open_surface(390,780,1);assert(h);assert.equal(ui.ods_command(h),0);const n=ui.ods_export_payload(h,0,0);assert(n>0&&n<128);const ptr=ui.blood_alloc(n,16)>>>0;
try{assert.equal(ui.ods_export_payload(h,ptr,n),n);assert.equal(new TextDecoder().decode(new Uint8Array(ui.memory.buffer,ptr,n)),'1330\t0\tJPEG\t95\tAUTO\t16\t1\t0')}finally{ui.blood_free(ptr,n);ui.close_surface(h)}
console.log('Blood UI ABI and Blood pixel WASM identity PASS');
