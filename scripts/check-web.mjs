#!/usr/bin/env node
// Dependency-free static checks for the bundled browser application.
// Runtime conversion/codec speed must be validated separately in browsers.
import assert from 'node:assert/strict';
import vm from 'node:vm';
import { existsSync, readFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { dirname, join, resolve } from 'node:path';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const web = join(root, 'web');
const file = path => join(web, path);
const html = readFileSync(file('index.html'), 'utf8');
const worker = readFileSync(file('sw.js'), 'utf8');
const manifest = JSON.parse(readFileSync(file('manifest.webmanifest'), 'utf8'));

function checkSyntax(name, source, module = false) {
  const args = ['--check', ...(module ? ['--input-type=module'] : [])];
  const result = spawnSync(process.execPath, args, { input: source, encoding: 'utf8' });
  assert.equal(result.status, 0, name + ' failed JavaScript syntax check:\n' + result.stderr);
}

assert.match(html, /<link\b[^>]*rel=["']manifest["'][^>]*href=["']\.\/manifest\.webmanifest["']/i, 'PWA manifest link missing');
assert.match(html, /navigator\.serviceWorker\.register\(['"]\.\/sw\.js['"]\)/, 'Service Worker registration missing');
assert.match(html, /MEDIABUNNY_URL/, 'Existing video conversion path missing');
assert.match(html, /processPhoto\(/, 'Existing photo conversion path missing');
assert.match(html, /processVideo\(/, 'Existing video conversion path missing');

const scripts = [...html.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script\s*>/gi)];
assert.ok(scripts.length > 0, 'No application script found');
let inlineCount = 0;
for (const [, attributes, body] of scripts) {
  if (/\bsrc\s*=/.test(attributes)) continue;
  checkSyntax('inline script #' + (++inlineCount), body, /\btype=["']module["']/i.test(attributes));
}
assert.ok(inlineCount > 0, 'No inline application source checked');
checkSyntax('web/sw.js', worker);

assert.equal(manifest.start_url, './');
assert.equal(manifest.scope, './');
assert.equal(manifest.display, 'standalone');
assert.ok(Array.isArray(manifest.icons) && manifest.icons.length > 0, 'PWA has no icon');
for (const name of ['index.html', 'sw.js', 'manifest.webmanifest', 'LICENSE', 'assets/icon.svg']) {
  assert.ok(existsSync(file(name)), 'Missing PWA distribution file: ' + name);
}
for (const icon of manifest.icons) {
  assert.ok(icon.src.startsWith('./'), 'PWA icon must use a relative path');
  assert.ok(existsSync(file(icon.src.slice(2))), 'Missing PWA icon: ' + icon.src);
}
assert.match(worker, /['"]\.\/index\.html['"]/, 'Offline shell must include index.html');
assert.match(worker, /['"]\.\/manifest\.webmanifest['"]/, 'Offline shell must include manifest');
assert.match(worker, /['"]\.\/assets\/icon\.svg['"]/, 'Offline shell must include icon');

console.log('PASS: Web application JS syntax, PWA manifest, service worker, and release files');
console.log('NOTE: Mediabunny is loaded from a CDN; offline media processing is not yet proven.');

// Exercise the actual pure browser helpers rather than a rewritten test copy.
const core = html.slice(html.indexOf('function validatePhotoGeometry('), html.indexOf('function lockControls('));
const ctx = vm.createContext({});
vm.runInContext(core, ctx);
assert.doesNotThrow(() => ctx.validatePhotoGeometry(5320, 6000));
assert.throws(() => ctx.validatePhotoGeometry(16000, 16000), /40 MP/);
assert.throws(() => ctx.validatePhotoGeometry(NaN, 100), /40 MP/);
assert.throws(() => ctx.validatePhotoGeometry(16385, 100), /16384/);
assert.doesNotThrow(() => ctx.verifyOutputMime({type:'image/webp'}, 'image/webp'));
assert.throws(() => ctx.verifyOutputMime({type:'image/png'}, 'image/webp'), /JPEG/);
console.log('PASS: actual photo geometry and MIME guards');
