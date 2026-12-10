// Prova completa nel browser: tavolo (Godot web) + telefoni, collegati con la rete "locale" (BroadcastChannel).
// node tests/browser.mjs [cartella build] [cartella foto] [copione tb|bmr|sv] [telefoni] [finti] [secondi]
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PW || 'playwright');
import http from 'http';
import fs from 'fs';
import path from 'path';

const dir = path.resolve(process.argv[2] || 'build/web');
const out = path.resolve(process.argv[3] || '/tmp/prova_web');
const GIOCO = process.argv[4] || 'tb';
const NT = Number(process.argv[5] || 5);
const FINTI = Number(process.argv[6] || 0);
const DURATA = Number(process.argv[7] || 240) * 1000;
const LARG = Number(process.env.LARG || 1920), ALT = Number(process.env.ALT || 1080);
fs.mkdirSync(out, { recursive: true });
const tipi = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream',
  '.css': 'text/css', '.ttf': 'font/ttf', '.woff2': 'font/woff2', '.webp': 'image/webp', '.png': 'image/png' };
const srv = http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]);
  if (p.endsWith('/')) p += 'index.html';
  const f = path.join(dir, p);
  if (!fs.existsSync(f)) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': tipi[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(res);
}).listen(8765);

const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const ctx = await browser.newContext();
const errori = [];
const tv = await ctx.newPage();
await tv.setViewportSize({ width: LARG, height: ALT });
tv.setDefaultTimeout(180000);
const P = `${GIOCO}_${LARG}`;
async function foto_tv(n) { try { await tv.screenshot({ path: `${out}/${P}_tv_${n}.png`, timeout: 180000 }); } catch (e) { console.log('foto TV non riuscita', n); } }
tv.on('console', (m) => { if (m.type() === 'error') errori.push('TV: ' + m.text()); });
tv.on('pageerror', (e) => errori.push('TV pageerror: ' + e.message));
if (process.env.MENU) {
  await tv.goto('http://localhost:8765/index.html?rete=locale&noschermo');
  await tv.waitForTimeout(1500);
  await foto_tv('avvio');
  await tv.click('#apri');
  await tv.waitForTimeout(12000);
  await foto_tv('menu');
}
await tv.goto(`http://localhost:8765/index.html?rete=locale&auto=1&veloce&noschermo&ed=${GIOCO}&finti=${FINTI}&muto=1`);
let codice = '';
for (let i = 0; i < 240 && !codice; i++) {
  await tv.waitForTimeout(1000);
  codice = await tv.evaluate(() => window.FR?.codice?.() || '');
}
console.log('codice stanza', codice);
await tv.waitForTimeout(2500);
const nomi = ['Stefano', 'Lina', 'Gigi', 'Chiara', 'Marco', 'Anna', 'Piero', 'Sara', 'Tommaso', 'Elena'];
const tel = [];
for (let i = 0; i < NT; i++) {
  const p = await ctx.newPage();
  await p.setViewportSize(i === 1 ? { width: 360, height: 640 } : { width: 390, height: 844 });
  p.on('pageerror', (e) => errori.push(`tel${i} pageerror: ` + e.message));
  p.on('console', (m) => { if (m.type() === 'error') errori.push(`tel${i}: ` + m.text()); });
  await p.goto(`http://localhost:8765/telefono.html?s=${codice}&rete=locale`);
  try { await p.waitForSelector('#nome', { timeout: 60000 }); } catch (e) { await p.screenshot({ path: `${out}/${P}_tel${i}_errore.png` }); throw e; }
  if (i === 0) await p.screenshot({ path: `${out}/${P}_tel_nome.png` });
  await p.fill('#nome', nomi[i]);
  if (i < 4 && process.env.FACCE) { await p.setInputFiles('#scatto', `${process.env.FACCE}/f${i}.jpg`); await p.waitForTimeout(400); if (i === 0) await p.screenshot({ path: `${out}/${P}_tel_selfie.png` }); }
  await p.click('#entra');
  tel.push(p);
  await tv.waitForTimeout(700);
}
await tv.waitForTimeout(2500);
await foto_tv('sala');
await tel[0].screenshot({ path: `${out}/${P}_tel0_sala.png` });
await tel[1].screenshot({ path: `${out}/${P}_tel1_sala.png` });
await tel[0].click('[data-k="via"]');
const t0 = Date.now();
const visti = {};
const dichiarato = {};
let fine = false;
let scorre = 0;
while (Date.now() - t0 < DURATA && !fine) {
  for (let i = 0; i < tel.length; i++) {
    const p = tel[i];
    const st = await p.evaluate(() => {
      const scorre = document.documentElement.scrollHeight > window.innerHeight + 2 || document.documentElement.scrollWidth > window.innerWidth + 2;
      const d = document.querySelector('.domanda, .voto');
      return { ok: !!document.querySelector('[data-ok]'), titolo: d ? (d.querySelector('h2')?.textContent || '') : '', fine: !!document.querySelector('.fine'), scorre,
        fase: document.querySelector('.fase .t')?.textContent || '', azioni: !!document.querySelector('[data-tab="azioni"]:not([disabled])') };
    });
    if (st.scorre) { scorre++; if (!visti['scorre' + i]) { visti['scorre' + i] = 1; await p.screenshot({ path: `${out}/${P}_tel${i}_SCORRE.png` }); } }
    if (st.fine) { fine = true; continue; }
    if (st.ok) {
      if (!visti['visto' + (i % 2)]) { visti['visto' + (i % 2)] = 1; await p.screenshot({ path: `${out}/${P}_tel${i}_personaggio.png` }); await foto_tv('rivela'); }
      try { await p.click('[data-ok]', { timeout: 2000 }); } catch (e) { /* ok */ }
      continue;
    }
    if (st.titolo) {
      const chiave = st.titolo.replace(/[^A-Za-zàèéìòù]/g, '').slice(0, 14);
      try {
        const quanti = await p.evaluate(() => { const m = document.querySelector('#conferma')?.textContent.match(/\/ (\d+)/); return m ? Number(m[1]) : 1; });
        const chiavi = await p.evaluate(() => [...document.querySelectorAll('[data-s]:not([disabled])')].map((b) => b.dataset.s));
        const scelte = chiavi.sort(() => Math.random() - 0.5).slice(0, quanti);
        for (const k of scelte) await p.click(`[data-s="${k}"]`, { timeout: 2000 });
        if (!visti[chiave + (i % 2)]) { visti[chiave + (i % 2)] = 1; await p.screenshot({ path: `${out}/${P}_tel${i}_${chiave}.png` }); await foto_tv('dom_' + chiave); }
        await p.click('#conferma:not([disabled])', { timeout: 2000 });
      } catch (e) { /* cambiata */ }
      continue;
    }
    const fase = st.fase;
    if (!visti['fase_' + fase.split(' ')[0]]) { visti['fase_' + fase.split(' ')[0]] = 1; await foto_tv('fase_' + fase.replace(/\s+/g, '_')); await p.screenshot({ path: `${out}/${P}_tel${i}_fase_${fase.replace(/\s+/g, '_')}.png` }); }
    // di giorno: dichiara un personaggio e, quando si può, accusa
    if (st.azioni && /Giorno|Accuse/.test(fase)) {
      try {
        if (!dichiarato[i]) {
          await p.click('[data-tab="azioni"]', { timeout: 2000 });
          if (!visti.azioni) { visti.azioni = 1; await p.screenshot({ path: `${out}/${P}_tel${i}_azioni.png` }); }
          await p.click('[data-az="dichiara"]:not([disabled])', { timeout: 2000 });
          if (!visti.dichiara) { visti.dichiara = 1; await p.screenshot({ path: `${out}/${P}_tel${i}_dichiara.png` }); }
          const ids = await p.evaluate(() => [...document.querySelectorAll('[data-ap]')].map((b) => b.dataset.ap));
          await p.click(`[data-ap="${ids[Math.floor(Math.random() * ids.length)]}"]`, { timeout: 2000 });
          dichiarato[i] = 1;
          if (!visti.annuncio) { visti.annuncio = 1; await tv.waitForTimeout(1200); await foto_tv('annuncio'); }
          else if (!visti.tavolo2) { visti.tavolo2 = 1; await tv.waitForTimeout(9000); await foto_tv('tavolo'); }
        } else if (/Accuse/.test(fase) && Math.random() < 0.15) {
          await p.click('[data-tab="azioni"]', { timeout: 2000 });
          await p.click('[data-az="nomina"]:not([disabled])', { timeout: 1500 });
          const ids = await p.evaluate(() => [...document.querySelectorAll('[data-ag]')].map((b) => b.dataset.ag));
          await p.click(`[data-ag="${ids[Math.floor(Math.random() * ids.length)]}"]`, { timeout: 2000 });
        } else if (!visti['dich' + i] && i < 2 && Math.random() < 0.3) {
          await p.click('[data-tab="io"]', { timeout: 2000 });
          if (await p.$('.io.velato')) await p.click('#tocca-io', { timeout: 1500 });
          await p.click('#vn-dich:not([disabled])', { timeout: 1500 });
          visti['dich' + i] = 1;
          await p.screenshot({ path: `${out}/${P}_tel${i}_dichiarati.png` });
        } else if (Math.random() < 0.2) {
          await p.click('[data-tab="piazza"]', { timeout: 2000 });
          if (!visti.piazza) { visti.piazza = 1; await p.screenshot({ path: `${out}/${P}_tel${i}_piazza.png` }); }
        }
      } catch (e) { /* ok */ }
    }
  }
  if (!visti.tv_voto) {
    const v = await tel[0].evaluate(() => document.querySelector('.fase .t')?.textContent || '');
    if (/Votazione/.test(v)) { visti.tv_voto = 1; await foto_tv('voto'); }
  }
  await new Promise((r) => setTimeout(r, 200));
}
await tv.waitForTimeout(2500);
await foto_tv('fine');
await tel[0].screenshot({ path: `${out}/${P}_tel0_fine.png` });
console.log('schermate viste:', Object.keys(visti).join(', '));
console.log('partita finita:', fine, '- volte con pagina che scorre:', scorre);
console.log('errori:', errori.length ? errori.slice(0, 15).join('\n') : 'nessuno');
await browser.close();
srv.close();
process.exit(fine && !errori.length && !scorre ? 0 : 1);
