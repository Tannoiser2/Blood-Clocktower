// Fotografie delle schermate di aiuto (TV a varie risoluzioni e telefono), per controllarle a occhio.
// node tests/foto_aiuto.mjs [cartella build] [cartella foto]
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PW || 'playwright');
import http from 'http';
import fs from 'fs';
import path from 'path';
const dir = path.resolve(process.argv[2] || 'build/web');
const out = path.resolve(process.argv[3] || '/tmp/foto_aiuto');
fs.mkdirSync(out, { recursive: true });
const tipi = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.css': 'text/css', '.ttf': 'font/ttf', '.webp': 'image/webp', '.json': 'application/json' };
const srv = http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html';
  const f = path.join(dir, p); if (!fs.existsSync(f)) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': tipi[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(res);
}).listen(8766);
const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const errori = [];
for (const [w, h] of (process.env.RIS || '1920x1080,1180x820').split(',').map((x) => x.split('x').map(Number))) {
  for (const [sez, pag] of [['tutorial', 0], ['tutorial', 5], ['regole', 1], ['personaggi', 0], ['notte', 0], ['eventi', 0], ['glossario', 0]]) {
    const tv = await browser.newPage();
    await tv.setViewportSize({ width: w, height: h });
    tv.on('pageerror', (e) => errori.push(e.message));
    await tv.goto(`http://localhost:8766/index.html?rete=locale&auto=1&noschermo&muto=1&aiuto=${sez}&pag=${pag}`);
    await tv.waitForFunction(() => !document.getElementById('avvio'), null, { timeout: 120000 });
    await tv.waitForTimeout(2500);
    await tv.screenshot({ path: `${out}/tv_${w}_${sez}_${pag}.png` });
    await tv.close();
  }
}
// telefono: sala con aiuto
const p = await browser.newPage();
await p.setViewportSize({ width: 390, height: 844 });
await p.goto('http://localhost:8766/telefono.html');
await p.waitForTimeout(800);
console.log('errori:', errori.length ? errori.join('\n') : 'nessuno');
await browser.close(); srv.close();
