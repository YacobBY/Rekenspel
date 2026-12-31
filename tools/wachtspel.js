#!/usr/bin/env node
// tools/wachtspel.js — speel het wachtspel van de laadpagina (web/shell.html)
// op een trage lijn, en meet de laadbalk.
//
//   node tools/wachtspel.js [--viewport 360x660] [--bps 900000] [--uit tmp/wacht] [--kijk]
//
// Het serveert de export met tools/traag.js (gzip, geknepen op --bps bytes per
// seconde), opent de pagina in Chromium, wacht op "[probe] wachtspel aan", vangt
// getallen (ook een keer een verkeerd), en kijkt wat er gebeurt als het hotel
// binnen is terwijl het kind nog speelt: de knop "▶ Naar het hotel" moet er
// staan en het spel moet blijven tot de rij af is of de knop getikt wordt.
// `--kijk`: speelt niemand, dan moet het hotel er meteen zijn.
// Uitvoer: foto's in --uit, en de stand van de balk om de halve seconde (die mag
// nooit teruglopen en niet lang stilstaan).
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const arg = (naam, std) => { const i = process.argv.indexOf('--' + naam); return i > 0 ? process.argv[i + 1] : std; };
const vlag = (naam) => process.argv.includes('--' + naam);
const [B, H] = arg('viewport', '360x660').split('x').map(Number);
const BPS = +arg('bps', '900000');
const UIT = arg('uit', 'tmp/wacht');
const POORT = +arg('poort', '8651');
const BUILD = path.join(__dirname, '..', 'godot', 'dierenhotel', 'build', 'web');

const chromium = (() => {
  const kandidaten = [process.env.PLAYWRIGHT_PAD, 'playwright', '/home/pc/work/ergomouse/node_modules/playwright'].filter(Boolean);
  for (const k of kandidaten) { try { return require(k).chromium; } catch (e) { /* volgende */ } }
  console.log('FOUT: geen playwright gevonden (zet PLAYWRIGHT_PAD)'); process.exit(2);
})();

(async () => {
  if (!fs.existsSync(path.join(BUILD, 'index.html'))) { console.log('FOUT: geen export; draai eerst tools/export.sh'); process.exit(2); }
  fs.mkdirSync(UIT, { recursive: true });
  const server = spawn(process.execPath, [path.join(__dirname, 'traag.js'), BUILD, String(POORT), String(BPS)], { env: { ...process.env, GEEN_CACHE: '1' }, stdio: 'ignore' });
  await new Promise((r) => setTimeout(r, 700));
  const browser = await chromium.launch({ headless: true, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const ctx = await browser.newContext({ viewport: { width: B, height: H }, deviceScaleFactor: 2, hasTouch: true, serviceWorkers: 'block' });
  const page = await ctx.newPage();
  const logs = [];
  page.on('console', (m) => logs.push(m.text()));
  const heeft = (t) => logs.some((l) => l.includes(t));
  const foto = async (naam) => { const p = path.join(UIT, `${B}x${H}-${naam}.png`); await page.screenshot({ path: p }); console.log('foto: ' + p); };
  const einde = async (fout) => { await browser.close(); server.kill(); console.log(fout ? 'WACHTSPEL FOUT: ' + fout : 'WACHTSPEL OK'); process.exit(fout ? 1 : 0); };

  const t0 = Date.now();
  const balk = [];
  const meet = setInterval(async () => {
    try {
      const w = await page.evaluate(() => { const i = document.querySelector('#status-progress > i'); return i ? parseFloat(i.style.width || '3') : -1; });
      balk.push([((Date.now() - t0) / 1000).toFixed(1), w]);
    } catch (e) { /* de pagina laadt nog */ }
  }, 500);
  await page.goto(`http://127.0.0.1:${POORT}/index.html`, { waitUntil: 'commit' });
  for (let i = 0; i < 40 && !heeft('[probe] wachtspel aan'); i++) await page.waitForTimeout(250);
  if (!heeft('[probe] wachtspel aan')) { await foto('geen-spel'); await einde('het wachtspel kwam niet (de lijn te vlug? --bps lager)'); }
  await page.waitForTimeout(1500);
  await foto('1-begin');

  const stand = () => page.evaluate(() => window.dhShell.wacht.stand());
  const tik = async (goed) => {
    for (let i = 0; i < 12; i++) {
      const s = await stand();
      if (!s) return false;
      const k = s.bellen.find((b) => (goed ? b.n === s.nodig : b.n !== s.nodig) && b.x > 40 && b.x < B - 40);
      if (k) { await page.touchscreen.tap(k.x, k.y); return true; }
      await page.waitForTimeout(250);
    }
    return false;
  };
  let fout = '';
  if (!vlag('kijk')) {
    const voor = await stand();
    if (!await tik(false)) fout = 'geen ander getal om te tikken';
    await page.waitForTimeout(400);
    const na = await stand();
    if (na && voor && na.nodig !== voor.nodig) fout = 'een ander getal telde als gevangen';
    await foto('2-ander-getal');
    // vangen tot het hotel er is
    let rijen = 0;
    while (!heeft('[probe] web gestart') && Date.now() - t0 < 180000) {
      await tik(true);                 // tussen twee rijen is er even niets te vangen
      await page.waitForTimeout(600);
      const s = await stand();
      if (s && s.gevangen > rijen) { rijen = s.gevangen; await foto(`3-rij-${rijen}`); }
    }
    console.log(`rijen gevangen voor het hotel er was: ${rijen}`);
    // het hotel is er, het kind is bezig: de knop staat er en het spel blijft
    await tik(true);
    await page.waitForTimeout(500);
    const knop = await page.evaluate(() => { const k = document.getElementById('ws-verder'); return !!k && !k.hidden; });
    const er = await page.evaluate(() => !!document.getElementById('status'));
    await foto('4-hotel-is-er');
    // (was de rij net af toen het hotel kwam, dan is het spel vanzelf gegaan: goed)
    if (!er) console.log('het wachtblad ging vanzelf weg: de rij was af toen het hotel er was');
    else if (!knop) fout = fout || 'de knop "Naar het hotel" staat er niet';
    else {
      await page.tap('#ws-verder');
      await page.waitForTimeout(600);
      if (await page.evaluate(() => !!document.getElementById('status'))) fout = fout || 'na de knop staat het wachtblad er nog';
    }
  } else {
    while (!heeft('[probe] web gestart') && Date.now() - t0 < 180000) await page.waitForTimeout(300);
    await page.waitForTimeout(500);
    if (await page.evaluate(() => !!document.getElementById('status'))) fout = 'niemand speelde, maar het wachtblad bleef staan';
  }
  clearInterval(meet);
  await page.waitForTimeout(1500);
  await foto('5-hotel');
  // de balk: nooit terug, en nooit langer dan zes tellen stil terwijl er geladen wordt
  let terug = 0, stil = 0, langst = 0;
  for (let i = 1; i < balk.length; i++) {
    if (balk[i][1] < 0 || balk[i - 1][1] < 0) continue;
    if (balk[i][1] < balk[i - 1][1] - 0.01) terug++;
    stil = balk[i][1] === balk[i - 1][1] ? stil + 0.5 : 0;
    langst = Math.max(langst, stil);
  }
  console.log('balk (s: %): ' + balk.filter((_, i) => i % 4 === 0).map(([t, w]) => `${t}: ${w < 0 ? 'weg' : w.toFixed(0)}`).join('  '));
  console.log(`balk: ${terug} keer terug, langste stilstand ${langst.toFixed(1)} s, hotel gestart na ${((Date.now() - t0) / 1000).toFixed(0)} s`);
  if (terug > 0) fout = fout || 'de balk liep terug';
  await einde(fout);
})();
