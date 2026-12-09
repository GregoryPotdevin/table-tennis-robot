// Test de la vue 3D (site/index.html) dans Chromium : aucune erreur JS, les 6 modèles (v0.5 à v0.9 + v0.9 gouttière) se chargent,
// chaque version s'affiche (image non vide). Captures dans outils/captures/.
// Usage : node test_page.mjs   (depuis outils/ ; THREE_DIR=…/node_modules/three pour se passer du CDN)
import { chromium } from 'playwright';
import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url';
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.join(ROOT, 'outils', 'captures'); fs.mkdirSync(OUT, { recursive: true });
const THREE = process.env.THREE_DIR;
const MIME = { '.html': 'text/html', '.json': 'application/json', '.js': 'text/javascript' };
const serve = (route, f) => fs.existsSync(f)
  ? route.fulfill({ path: f, contentType: MIME[path.extname(f)] || 'application/octet-stream' })
  : route.fulfill({ status: 404, body: '' });

const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const pg = await (await b.newContext({ acceptDownloads: true })).newPage({ viewport: { width: 1100, height: 900 } });
const errs = [];
pg.on('pageerror', e => errs.push('JS : ' + e.message));
pg.on('console', m => { if (m.type() === 'error') errs.push('console : ' + m.text()); });
pg.on('requestfailed', r => errs.push('requête : ' + r.url()));
pg.on('response', r => { if (r.status() >= 400) errs.push(`HTTP ${r.status()} : ${r.url()}`); });
await pg.context().route('http://loc/**', r => serve(r, path.join(ROOT, 'site', new URL(r.request().url()).pathname)));
if (THREE) await pg.route('https://cdn.jsdelivr.net/npm/three@0.160.0/**', r =>
  serve(r, path.join(THREE, new URL(r.request().url()).pathname.split('three@0.160.0/')[1])));

const res = [];
const t0 = Date.now();
await pg.goto('http://loc/index.html');
let ok = true;
try { await pg.waitForSelector('#load', { state: 'detached', timeout: 90000 }); }
catch { ok = false; errs.push('les modèles ne se sont pas chargés en 90 s : ' + await pg.textContent('#load').catch(() => '?')); }
res.push({ test: 'chargement des 6 modèles', ok, detail: ok ? `${((Date.now() - t0) / 1000).toFixed(1)} s` : '' });

// écart-type des pixels d'une capture : ~0 si le canvas est vide
const spread = async png => pg.evaluate(async b64 => {
  const im = new Image(); im.src = 'data:image/png;base64,' + b64; await im.decode();
  const c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
  const x = c.getContext('2d'); x.drawImage(im, 0, 0); const d = x.getImageData(0, 0, c.width, c.height).data;
  let s = 0, s2 = 0, n = d.length / 4; for (let i = 0; i < d.length; i += 4) { const v = d[i] + d[i + 1] + d[i + 2]; s += v; s2 += v * v; }
  return Math.sqrt(s2 / n - (s / n) ** 2);
}, png.toString('base64'));

if (ok) {   // ouverture : v0.9 active, anciennes versions repliées dans « Autres modèles »
  const st = await pg.evaluate(() => ({ v9: document.querySelector('#v9').getAttribute('aria-pressed'),
    open: document.querySelector('details.vold').open }));
  st.vis = await pg.locator('#v5').isVisible(); st.v9g = await pg.locator('#v9g').isVisible();
  res.push({ test: 'ouverture sur v0.9, v0.9 gouttière visible, autres modèles repliés', ok: st.v9 === 'true' && !st.open && !st.vis && st.v9g, detail: JSON.stringify(st) });
  await pg.click('details.vold > summary');   // déplie l'accordéon pour cliquer les anciennes versions
}
if (ok) for (const v of ['v5', 'v6', 'v7', 'v8', 'v9', 'v9g']) {
  const n0 = errs.length;
  await pg.click('#' + v); await pg.waitForTimeout(1000);   // 1 s : l'image est stable (contraste identique à 2,5 s), la capture prend encore ~1,5 s
  const png = await pg.locator('#cv').screenshot();
  fs.writeFileSync(path.join(OUT, `${v}.png`), png);
  const sd = await spread(png);
  res.push({ test: `affichage ${v}`, ok: sd > 8 && errs.length === n0, detail: `contraste ${sd.toFixed(0)}` });
}
if (ok) {   // animation + câblage en v9
  const n0 = errs.length;
  await pg.click('#v9'); await pg.click('#play'); await pg.waitForTimeout(1000);
  await pg.check('#wires'); await pg.waitForTimeout(600);
  fs.writeFileSync(path.join(OUT, 'v9_fonctionnement.png'), await pg.screenshot());
  res.push({ test: 'animation et câblage v9', ok: errs.length === n0, detail: '' });
}
if (ok) {   // variante gouttière : animation, câblage désactivé (pas de câbles tracés), pas de faux contrôles
  const n0 = errs.length;
  await pg.click('#v9g'); await pg.waitForTimeout(1200);
  const g = await pg.evaluate(() => ({ wires: document.querySelector('#wires').disabled, note: !document.querySelector('#wno').hidden,
    verif: document.querySelector('#verif').textContent.includes('ramp9g'), tc: !!document.querySelector('#tc'), chips: document.querySelectorAll('.chip').length,
    fiche: [...document.querySelectorAll('.chip b')].some(b => b.textContent.includes('Gouttière')) }));
  fs.writeFileSync(path.join(OUT, 'v9g_fonctionnement.png'), await pg.screenshot());
  const sd = await spread(await pg.locator('#cv').screenshot());
  res.push({ test: 'v0.9 gouttière : animation, fiches, câblage désactivé', ok: errs.length === n0 && g.wires && g.note && g.verif && g.tc && g.fiche && sd > 8, detail: JSON.stringify(g) + ` contraste ${sd.toFixed(0)}` });
  await pg.click('#v9'); await pg.waitForTimeout(500);
  const w9 = await pg.evaluate(() => !document.querySelector('#wires').disabled && document.querySelector('#wno').hidden);
  res.push({ test: 'retour en v0.9 : câblage réactivé', ok: w9 && errs.length === n0, detail: '' });
}
res.push({ test: 'aucune erreur dans la page 3D', ok: errs.length === 0, detail: errs.slice(0, 5).join(' | ') });

// notice statique (site/notice/, générée par notice_statique.py) : téléchargements directs + progression en localStorage
if (fs.existsSync(path.join(ROOT, 'site', 'notice', 'index.html'))) {
  errs.length = 0;
  await pg.route('https://fonts.**', r => r.fulfill({ status: 200, body: '' }));
  await pg.setViewportSize({ width: 430, height: 900 });
  await pg.goto('http://loc/notice/index.html'); await pg.waitForTimeout(1500);
  const nv = await pg.evaluate(() => ({ v9: document.querySelector('[data-ver="v9"]').getAttribute('aria-pressed'), open: document.querySelector('.vsel details').open }));
  res.push({ test: 'notice : ouverture sur v0.9, autres modèles repliés', ok: nv.v9 === 'true' && !nv.open, detail: JSON.stringify(nv) });
  await pg.click('#t-imprimer'); await pg.waitForTimeout(500);
  const dls = await pg.$$eval('[data-dl]', bs => bs.map(b => b.dataset.dl));
  let okDl = 0, ko = [];
  for (const f of dls) {
    const btn = pg.locator(`[data-dl="${f}"]`).first();
    if (!await btn.isVisible()) continue;
    const ext = f.endsWith('.zip') ? '.zip' : '.stl';
    if (!(await btn.textContent()).includes(ext)) ko.push(f + ' (étiquette)');
    const dp = pg.waitForEvent('download', { timeout: 8000 }).catch(() => null);
    await btn.click(); const d = await dp; await pg.waitForTimeout(200);
    if (d && d.suggestedFilename() === f.replace(/\.(zip|stl)$/, ext) && fs.statSync(await d.path()).size > 1000) okDl++;
    else ko.push(f);
  }
  res.push({ test: 'notice : téléchargements directs', ok: okDl > 0 && !ko.length, detail: `${okDl} fichiers` + (ko.length ? ', échecs : ' + ko.join(', ') : '') });
  await pg.locator('[data-p][data-v="1"]').first().click(); await pg.waitForTimeout(300);
  await pg.reload(); await pg.waitForTimeout(1200);
  const st = await pg.evaluate(() => localStorage.getItem('notice-robot-ping-pong'));
  const compte = await pg.locator('#t-imprimer').textContent();
  res.push({ test: 'notice : progression gardée après rechargement', ok: !!st && /\D1\//.test(compte), detail: compte.replace(/\s+/g, ' ').trim() });
  fs.writeFileSync(path.join(OUT, 'notice.png'), await pg.screenshot());
  res.push({ test: 'aucune erreur dans la notice', ok: errs.length === 0, detail: errs.slice(0, 5).join(' | ') });
}
await b.close();
for (const r of res) console.log(r.ok ? 'OK ' : 'ÉCHEC', r.test, r.detail);
fs.writeFileSync(path.join(ROOT, 'outils', 'test_page.json'), JSON.stringify(res));
process.exit(res.every(r => r.ok) ? 0 : 1);
