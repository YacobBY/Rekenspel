#!/usr/bin/env node
// tools/oor.js — controleer het OOR van het spel (zeggen, 2026-12-28) in de echte
// export, zonder een spel te spelen: de deur van de pagina (`window.dhShell.oor`
// in godot/dierenhotel/web/shell.html), het oor zelf dat op het toestel draait
// (godot/dierenhotel/web/oor/: Vosk met een Nederlands model en een vaste lijst
// telwoorden) en de weg terug naar GDScript (`Ui.spraak`, ui/spraak.gd).
//
//   node tools/oor.js --uit tmp/oor
//   DOOS=rkn-oor HAAL=tmp/oor/proef tools/amd.sh 'tools/import.sh && tools/export.sh && node tools/oor.js --uit tmp/oor/proef'
//
// Vier rondes in headless chromium:
//   1. `nep`  met het nep-oor van tools/nep_oor.js: het spel meldt `[probe] oor
//      klaar kan=1`; de pagina vraagt het SPEL te luisteren (`dhShell.oor.spel()`,
//      wat een tik op de microfoon doet) en de uitkomst komt in GDScript aan als
//      `[probe] oor gehoord …` — telwoorden met hun zekerheid, de eerste indruk
//      erbij, stilte, een fout, een oor dat nooit antwoordt en `stop()`, het
//      geluid van het spel dat slaapt terwijl het oor luistert, twee verzoeken na
//      elkaar, een weigering die blijft (`not-allowed`), en `luister` zonder een
//      enkel argument;
//   2. `rust` een oor dat niet binnenkomt (`laden`): het spel laat het oor rusten
//      en vraagt de pagina even niet meer;
//   3. `geen` zonder microfoon-API: `kan()` is nee, het spel meldt `kan=0`;
//   4. `echt` het ECHTE oor met een nepmicrofoon die tools/oor_wav/*.wav afspeelt:
//      een hotel dat schrijft haalt niets van het oor op; `bereid()` haalt het
//      model op met voortgang; "zevenentwintig" komt als telwoord in GDScript aan
//      en "vierentwintig" ook (elk in een eigen browser: de opname hoort bij de
//      start); er gaat geen bericht naar de rekendraad waarin een antwoord past
//      (alleen laad, begin {nr}, geluid {nr, pcm}, einde, stop); daarna ZONDER
//      net voor de map oor/: alles komt uit de opslag van het toestel; en hoe lang
//      het duurt van het eind van het woord tot de uitslag, ook op een toestel
//      dat 4 en 6 keer zo traag rekent (`?oorrem=`), en wat het aan geheugen kost.
//
// Uitvoer: per controle een regel "ok …" of "FOUT …", metingen als "meet …", in
// --uit een log.txt per ronde.  De laatste regel is "OOR OK" of "OOR FOUT: n";
// exitcode 0 alleen bij OK.  Verse export nodig (tools/export.sh).  Geen echte
// microfoon, geen echte stem, geen kind: dat kan alleen een mens op een echt
// toestel.  `--snel` slaat de trage toestellen over.
'use strict';
const fs = require('fs');
const path = require('path');
const http = require('http');
const { execSync } = require('child_process');

const REPO = path.resolve(__dirname, '..');
const BUILD = path.join(REPO, 'godot', 'dierenhotel', 'build', 'web');
const WAV = path.join(__dirname, 'oor_wav');
const opt = {
  uit: path.join(process.env.DH_LOG_DIR || path.join(REPO, 'tmp', 'log'), 'oor'),
  url: null, playwright: process.env.PLAYWRIGHT_PAD || null, snel: false,
};
const argv = process.argv.slice(2);
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  if (a === '--uit') opt.uit = argv[++i];
  else if (a === '--url') opt.url = argv[++i];
  else if (a === '--playwright') opt.playwright = argv[++i];
  else if (a === '--snel') opt.snel = true;
  else { console.error('gebruik: node tools/oor.js [--uit MAP] [--url URL] [--playwright PAD] [--snel]'); process.exit(2); }
}

function laadChromium() {
  const kandidaten = [];
  if (opt.playwright) kandidaten.push(opt.playwright);
  kandidaten.push('playwright', '/home/pc/work/ergomouse/node_modules/playwright');
  for (const k of kandidaten) {
    try { return require(k).chromium; } catch (e) { /* volgende */ }
  }
  console.error(`OOR FOUT: playwright niet gevonden (gezocht: ${kandidaten.join(', ')})`);
  process.exit(2);
}

const MIME = {
  '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.json': 'application/json', '.txt': 'text/plain',
};
function serveer() {
  return new Promise((klaar) => {
    const srv = http.createServer((req, res) => {
      const p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
      const f = path.join(BUILD, p === '/' ? 'index.html' : p);
      if (!f.startsWith(BUILD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) {
        res.writeHead(404); res.end('niet gevonden'); return;
      }
      res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream',
        'Cache-Control': 'no-store' });
      fs.createReadStream(f).pipe(res);
    });
    srv.listen(0, '127.0.0.1', () => klaar({ srv, url: `http://127.0.0.1:${srv.address().port}/index.html` }));
  });
}

let fouten = 0;
const goed = (wat) => console.log('ok    ' + wat);
const mis = (wat) => { fouten++; console.log('FOUT  ' + wat); };
const keur = (waar, wat, anders) => (waar ? goed(wat) : mis(wat + (anders ? ` — ${anders}` : '')));
const meet = (wat) => console.log('meet  ' + wat);

// Geen microfoon-API: zo kan het oor niet draaien.
function geenOor() {
  try { Object.defineProperty(navigator, 'mediaDevices', { configurable: true, value: undefined }); } catch (e) { /* niet te wissen */ }
}
// Elk bericht naar een rekendraad, zoals het oor ze stuurt: de vorm (soort, sleutels) en elke waarde die geen geluid is.
function luisterMee() {
  const echt = Worker.prototype.postMessage;
  window.__naarDraad = [];
  Worker.prototype.postMessage = function (m, ...rest) {
    try {
      if (m && typeof m === 'object' && typeof m.soort === 'string') {
        const vorm = { soort: m.soort, sleutels: Object.keys(m).sort().join(',') };
        for (const k of Object.keys(m)) if (k !== 'soort' && k !== 'pcm') vorm[k] = typeof m[k] === 'object' ? JSON.stringify(m[k]) : m[k];
        if (m.soort === 'geluid') { vorm.monsters = m.pcm && m.pcm.length; }
        window.__naarDraad.push(vorm);
      }
    } catch (e) { /* meeluisteren mag niets breken */ }
    return echt.call(this, m, ...rest);
  };
}

/** Waar de spraak in een wav ophoudt (s vanaf het begin): het laatste monster boven de ruis. */
function eindSpraak(wav) {
  const b = fs.readFileSync(wav), data = b.indexOf('data') + 8;
  const a = new Int16Array(b.buffer.slice(b.byteOffset + data, b.byteOffset + data + ((b.length - data) & ~1)));
  let laatste = 0;
  for (let i = 0; i < a.length; i++) if (Math.abs(a[i]) > 1500) laatste = i;
  return laatste / 16000;
}

(async () => {
  if (!opt.url && !fs.existsSync(path.join(BUILD, 'index.html'))) {
    console.log('OOR FOUT: geen export in godot/dierenhotel/build/web — draai eerst tools/export.sh');
    process.exit(2);
  }
  fs.mkdirSync(opt.uit, { recursive: true });
  const chromium = laadChromium();
  const server = opt.url ? null : await serveer();
  const url = opt.url || server.url;
  const GL = ['--enable-unsafe-swiftshader', '--use-gl=angle', '--use-angle=swiftshader'];

  // Eén ronde: een verse pagina met `voor` als init-scripts; `doe` krijgt de pagina en wat erbij hoort.
  const ronde = async (browser, naam, voor, doe, o = {}) => {
    console.log(`\n== ${naam}`);
    const ctx = o.ctx || await browser.newContext({ viewport: { width: 1024, height: 768 }, deviceScaleFactor: 1,
      hasTouch: true, permissions: o.mic ? ['microphone'] : [] });
    const page = await ctx.newPage();
    for (const v of [].concat(voor || [])) await page.addInitScript(v);
    const logs = [], tijden = [], verzoeken = [];
    page.on('console', (m) => { logs.push(m.text()); tijden.push(Date.now()); });
    page.on('pageerror', (e) => { logs.push('PAGEERROR ' + e.message); tijden.push(Date.now()); });
    page.on('request', (r) => verzoeken.push(r.url()));
    const wacht = async (test, ms) => {
      for (let i = 0; i * 100 < ms; i++) {
        const r = test();
        if (r) return r;
        await page.waitForTimeout(100);
      }
      return null;
    };
    const sinds = (vanaf, sleutel) => logs.slice(vanaf).find((l) => l.includes(sleutel)) || null;
    const tijdVan = (vanaf, sleutel) => { const i = logs.findIndex((l, k) => k >= vanaf && l.includes(sleutel)); return i < 0 ? null : tijden[i]; };
    await page.goto(url + (o.vraag || ''), { waitUntil: 'load' });
    const boot = await wacht(() => sinds(0, '[probe] klaar'), 90000);
    if (!boot) {
      mis(`${naam}: "[probe] klaar" bleef uit`);
    } else {
      await doe({ page, ctx, logs, wacht, sinds, tijdVan, verzoeken });
    }
    await page.screenshot({ path: path.join(opt.uit, `${naam}.png`) }).catch(() => null);
    fs.writeFileSync(path.join(opt.uit, `${naam}.log.txt`), logs.join('\n'));
    const breuk = logs.filter((l) => l.startsWith('PAGEERROR') || /SCRIPT ERROR|USER SCRIPT ERROR/.test(l));
    keur(breuk.length === 0, `${naam}: geen fout van de pagina of van een script`, breuk[0]);
    await page.close();
    if (!o.ctx) await ctx.close();
  };
  // de pagina vraagt het spel te luisteren en wacht op wat GDScript ervan meldt
  const maakSpel = ({ page, logs, wacht, sinds }) => async (uiting, sleutel, ms) => {
    const vanaf = logs.length;
    if (uiting) await page.evaluate((t) => window.__dhNepOor.zeg(t), uiting);
    const kon = await page.evaluate(() => window.dhShell.oor.spel());
    if (!kon) return { vanaf, regel: null, kon };
    const regel = await wacht(() => sinds(vanaf, sleutel), ms || 5000);
    return { vanaf, regel, kon };
  };

  let browser = await chromium.launch({ headless: true, args: GL });

  // ------------------------------------------------------------ 1. het nep-oor
  await ronde(browser, 'nep', require('./nep_oor.js'), async (r0) => {
    const { page, logs, wacht, sinds, verzoeken } = r0, spel = maakSpel(r0);
    keur(!!sinds(0, '[probe] oor klaar kan=1'), 'het spel vond het oor van de pagina: "[probe] oor klaar kan=1"',
      sinds(0, '[probe] oor klaar') || 'geen "[probe] oor klaar"-regel');
    const stand = await page.evaluate(() => window.dhShell.oor.stand());
    keur(stand.kan && stand.spel && !stand.bezig, `dhShell.oor.stand(): ${JSON.stringify(stand)}`);
    const args = await page.evaluate(() => window.dhShell.oor.luister.length);
    keur(args === 0, 'dhShell.oor.luister neemt geen enkel argument: er is geen plek voor een antwoord');

    let r = await spel('zevenentwintig', '[probe] oor gehoord');
    keur(!!r.regel && /soort=tekst "zevenentwintig" zeker=1\.00/.test(r.regel),
      'een getal: pagina → GDScript als telwoord met de zekerheid', r.regel || 'geen "[probe] oor gehoord"');
    keur(!!sinds(r.vanaf, 'fase=luistert'), 'de pagina meldt dat het luistert ("fase=luistert")', sinds(r.vanaf, 'stand nr='));
    keur(!!sinds(r.vanaf, '[probe] oor luister nr='), 'het verzoek staat als "[probe] oor luister" in de meldingen');

    r = await spel('zevenentwintig|zeventien', '[probe] oor gehoord');
    keur(!!r.regel && /soort=tekst "zevenentwintig\|zeventien"/.test(r.regel),
      'de eerste indruk van de herkenner komt als tweede mee', r.regel);

    r = await spel('24@0.6', '[probe] oor gehoord');
    keur(!!r.regel && /soort=tekst "24" zeker=0\.60/.test(r.regel), 'een lage zekerheid komt zo aan (0.60)', r.regel);

    r = await spel('stil', '[probe] oor gehoord');
    keur(!!r.regel && /soort=stil/.test(r.regel), 'niemand zegt iets: soort=stil', r.regel);

    r = await spel('fout:bezet', '[probe] oor gehoord');
    keur(!!r.regel && /soort=fout code=bezet/.test(r.regel), 'de microfoon is bezet: soort=fout code=bezet', r.regel);

    // het geluid van het spel slaapt terwijl het oor luistert (alleen te zien als het aan stond)
    await page.touchscreen.tap(5, 5);            // een gebaar: de browser laat het geluid toe
    await page.waitForTimeout(600);
    const voor = await page.evaluate(() => window.dhShell.geluid());
    let vanaf = logs.length;
    await page.evaluate(() => { window.__dhNepOor.zeg('hang'); window.dhShell.oor.luister(); });
    await page.waitForTimeout(500);
    const tijdens = await page.evaluate(() => window.dhShell.geluid());
    const bezig = await page.evaluate(() => window.dhShell.oor.bezig());
    keur(bezig, 'een oor dat niet antwoordt: het verzoek loopt nog');
    await page.evaluate(() => window.dhShell.oor.stop());
    await page.waitForTimeout(500);
    const na = await page.evaluate(() => window.dhShell.geluid());
    const naStop = await page.evaluate(() => window.dhShell.oor.stand());
    keur(!naStop.bezig && !sinds(vanaf, '[probe] web oor nr='), 'stop(): het luistert niet meer en meldt niets',
      JSON.stringify(naStop) + ' ' + (sinds(vanaf, '[probe] web oor nr=') || ''));
    keur(!!sinds(vanaf, '[probe] nep-oor afgebroken'), 'stop() breekt het oor zelf af');
    if (/running/.test(voor)) {
      keur(!/running/.test(tijdens) && /running/.test(na),
        `het geluid slaapt tijdens het luisteren en is daarna terug (${voor} → ${tijdens} → ${na})`);
    } else {
      console.log(`info  het geluid stond niet aan (${voor} → ${tijdens} → ${na}): slapen niet te zien`);
    }

    // een nieuw verzoek breekt het oude af: precies één uitkomst, van het nieuwe
    vanaf = logs.length;
    await page.evaluate(() => { window.__dhNepOor.zeg('twaalf'); });
    const tweeNrs = await page.evaluate(() => [window.dhShell.oor.luister(), window.dhShell.oor.luister()]);
    await page.waitForTimeout(2500);
    const uitkomsten = logs.slice(vanaf).filter((l) => l.includes('[probe] web oor nr='));
    keur(uitkomsten.length === 1 && uitkomsten[0].includes(`nr=${tweeNrs[1]} soort=tekst`),
      'twee verzoeken na elkaar: één uitkomst, van het tweede (het eerste bereikt het oor niet eens)', uitkomsten.join(' / '));
    keur((await page.evaluate(() => window.__dhNepOor.stand())).klaar.length === 0, '… en dat tweede hoorde wat er klaarstond');

    // het laden van het model: de standen komen in het spel aan
    vanaf = logs.length;
    keur(!verzoeken.some((u) => /\/oor\//.test(u)), 'met het nep-oor haalt de pagina niets uit de map oor/ op',
      verzoeken.filter((u) => /\/oor\//.test(u)).join(' '));

    // een weigering blijft: daarna kan het spel niet meer luisteren
    r = await spel('fout:not-allowed', '[probe] oor gehoord');
    keur(!!r.regel && /soort=fout code=not-allowed/.test(r.regel), 'de microfoon geweigerd: code=not-allowed', r.regel);
    r = await spel(null, '[probe] oor gehoord');
    const zonder = sinds(r.vanaf, '[probe] oor luister nr=');
    keur(!!zonder && /kan=0/.test(zonder) && !!r.regel && /code=not-allowed/.test(r.regel)
      && !sinds(r.vanaf, '[probe] nep-oor start'),
      'daarna vraagt het spel het oor niet meer en meldt het meteen dezelfde fout',
      `${zonder} / ${r.regel}`);
  });

  // ------------------------------------------------------------ 2. een oor dat niet binnenkomt
  await ronde(browser, 'rust', require('./nep_oor.js'), async (r0) => {
    const { sinds } = r0, spel = maakSpel(r0);
    let r = await spel('fout:laden', '[probe] oor gehoord');
    keur(!!r.regel && /soort=fout code=laden/.test(r.regel), 'het model komt niet binnen: soort=fout code=laden', r.regel);
    r = await spel('twaalf', '[probe] oor gehoord');
    const zonder = sinds(r.vanaf, '[probe] oor luister nr=');
    keur(!!zonder && /kan=0/.test(zonder) && !sinds(r.vanaf, '[probe] nep-oor start') && !!r.regel && /code=laden/.test(r.regel),
      'daarna rust het oor: het spel vraagt de pagina even niet en meldt dezelfde fout (de kaart krijgt het krijtbord)',
      `${zonder} / ${r.regel}`);
  });

  // ------------------------------------------------------------ 3. geen microfoon-API
  await ronde(browser, 'geen', geenOor, async ({ page, logs, wacht, sinds }) => {
    const kan = await page.evaluate(() => window.dhShell.oor.kan());
    keur(kan === false, 'zonder microfoon-API: dhShell.oor.kan() is nee');
    keur(!!sinds(0, '[probe] oor klaar kan=0'), 'het spel weet het: "[probe] oor klaar kan=0"',
      sinds(0, '[probe] oor klaar') || 'geen "[probe] oor klaar"-regel');
    let vanaf = logs.length;
    await page.evaluate(() => window.dhShell.oor.luister());
    const regel = await wacht(() => sinds(vanaf, '[probe] web oor nr='), 2000);
    keur(!!regel && /soort=fout geen-api/.test(regel), 'luisteren op de pagina geeft meteen de fout geen-api', regel);
    vanaf = logs.length;
    await page.evaluate(() => window.dhShell.oor.spel());
    const spel = await wacht(() => sinds(vanaf, '[probe] oor gehoord'), 3000);
    keur(!!spel && /soort=fout code=geen-api/.test(spel), '… en in het spel ook, zonder de pagina te vragen', spel);
  });
  await browser.close();

  // ------------------------------------------------------------ 4. het echte oor, met een nepmicrofoon
  const metMic = (wav) => chromium.launch({ headless: true, args: [...GL, '--use-fake-device-for-media-stream',
    '--use-fake-ui-for-media-stream', `--use-file-for-fake-audio-capture=${wav}%noloop`] });
  const geheugen = async (b) => {
    // alle processen van deze browser (de pagina, de rekendraad zit in die van de pagina), in MB
    try {
      const cdp = await b.newBrowserCDPSession();
      const { processInfo } = await cdp.send('SystemInfo.getProcessInfo');
      let kb = 0;
      for (const p of processInfo) { try { kb += +execSync(`ps -o rss= -p ${p.id}`).toString().trim() || 0; } catch (e) { /* weg */ } }
      return Math.round(kb / 1024);
    } catch (e) { return -1; }
  };
  const wav27 = path.join(WAV, 'zevenentwintig.wav'), wav24 = path.join(WAV, 'vierentwintig.wav');
  browser = await metMic(wav27);
  const ctx = await browser.newContext({ viewport: { width: 1024, height: 768 }, deviceScaleFactor: 1, hasTouch: true, permissions: ['microphone'] });
  const eind27 = eindSpraak(wav27);
  await ronde(browser, 'echt', luisterMee, async (r0) => {
    const { page, logs, wacht, sinds, verzoeken } = r0;
    keur(!!sinds(0, '[probe] oor klaar kan=1'), 'chromium kan het oor draaien: "[probe] oor klaar kan=1"', sinds(0, '[probe] oor klaar'));
    await page.waitForTimeout(2500);
    const voorOor = verzoeken.filter((u) => /\/oor\//.test(u));
    keur(voorOor.length === 0, 'een hotel dat schrijft haalt NIETS van het oor op (geen verzoek naar oor/)', voorOor.join(' '));
    const mbVoor = await geheugen(browser);

    // bereid(): het model komt binnen, met voortgang
    let vanaf = logs.length;
    const t0 = Date.now();
    await page.evaluate(() => window.dhShell.oor.bereid());
    const klaar = await wacht(() => sinds(vanaf, 'fase=klaar') || sinds(vanaf, 'fase=mis'), 180000);
    keur(!!klaar && /fase=klaar/.test(klaar), 'bereid(): het oor en zijn model zijn binnen ("fase=klaar")', klaar || 'niets binnen 180 s');
    meet(`het oor ophalen en klaarzetten, de eerste keer, van deze machine zelf: ${((Date.now() - t0) / 1000).toFixed(1)} s`);
    keur(!!sinds(vanaf, 'fase=laden'), 'onderweg meldt de pagina de voortgang ("fase=laden deel=…")');
    const opgehaald = verzoeken.filter((u) => /\/oor\//.test(u)).map((u) => u.split('/oor/')[1].split('?')[0]);
    keur(['oor.js', 'oor-werker.js', 'lib/vosk-kern.js', 'modellen/vosk-model-small-nl-0.22.zip'].every((n) => opgehaald.includes(n)),
      `opgehaald uit oor/: ${[...new Set(opgehaald)].join(', ')}`);

    // een uiting: "zevenentwintig" uit de nepmicrofoon, door het echte oor, in GDScript
    const een = async (kop) => {
      const v = logs.length, tTik = Date.now();
      await page.evaluate(() => window.dhShell.oor.spel());
      const tL = await wacht(() => (sinds(v, 'fase=luistert') ? Date.now() : null), 60000);
      const regel = await wacht(() => sinds(v, '[probe] oor gehoord'), 60000);
      const tUit = Date.now();
      const web = logs.slice(v).find((l) => l.includes('[probe] web oor nr=') && !l.includes(' stand ')) || '';
      const tekst = regel && (regel.match(/soort=tekst "([^"]*)"/) || [])[1];
      // de opname begint als de microfoon opengaat (iets voor "luistert"); het woord eindigt `eind27` s later
      const naWoord = tL ? (tUit - tL) / 1000 - eind27 : NaN;
      console.log(`info  ${kop}: ${regel || 'geen uitslag'}  |  ${web.replace('[probe] web oor ', '')}`);
      return { regel, tekst, naWoord, web, opent: tL ? (tL - tTik) / 1000 : NaN };
    };
    let u = await een('eerste uiting');
    keur(u.tekst === 'zevenentwintig', 'het echte oor verstaat de opname "zevenentwintig" en GDScript krijgt dat telwoord', u.regel || 'geen uitslag');
    const mbNa = await geheugen(browser);
    meet(`van het eind van het woord tot de uitslag in het spel (een draad, deze machine): ${u.naWoord.toFixed(2)} s; de microfoon ging open in ${u.opent.toFixed(2)} s`);
    meet(`geheugen van de hele browser: ${mbVoor} MB met alleen het spel, ${mbNa} MB met het oor geladen en een uiting verstaan (+${mbNa - mbVoor} MB)`);
    u = await een('tweede uiting');
    keur(u.tekst === 'zevenentwintig', 'nog een keer luisteren: weer "zevenentwintig" (de microfoon ging dicht en weer open)', u.regel || 'geen uitslag');
    meet(`tweede keer: ${u.naWoord.toFixed(2)} s na het woord`);

    // wat er naar de rekendraad ging: geen bericht waarin een antwoord past
    const naar = await page.evaluate(() => window.__naarDraad);
    const soorten = {};
    for (const m of naar) soorten[m.soort] = (soorten[m.soort] || 0) + 1;
    const vreemd = naar.filter((m) => !(
      (m.soort === 'laad' && /^(modellen,rem,soort|modellen,soort)$/.test(m.sleutels)) ||
      (m.soort === 'begin' && m.sleutels === 'nr,soort') ||
      (m.soort === 'geluid' && m.sleutels === 'nr,pcm,soort') ||
      (m.soort === 'einde' && m.sleutels === 'nr,soort') ||
      (m.soort === 'stop' && m.sleutels === 'soort')));
    keur(naar.length > 20 && vreemd.length === 0 && soorten.begin === 2,
      `naar de rekendraad gingen alleen laad, begin {nr}, geluid {nr, pcm} en stop (${JSON.stringify(soorten)}): nergens een antwoord, een som of een tekst`,
      JSON.stringify(vreemd.slice(0, 3)));
    const nrs = naar.filter((m) => m.soort === 'begin').map((m) => m.nr);
    keur(nrs.every((n) => Number.isInteger(n) && n >= 1 && n <= 3), `het enige getal in een "begin" is het volgnummer van het verzoek (${nrs.join(', ')})`);
  }, { ctx, mic: true });

  // zonder net voor de map oor/: alles komt uit de opslag van het toestel
  await ctx.route('**/oor/**', (route) => route.abort());
  await ronde(browser, 'zonder-net', null, async ({ page, logs, wacht, sinds }) => {
    let vanaf = logs.length;
    const t0 = Date.now();
    await page.evaluate(() => window.dhShell.oor.bereid());
    const klaar = await wacht(() => sinds(vanaf, 'fase=klaar') || sinds(vanaf, 'fase=mis'), 120000);
    keur(!!klaar && /fase=klaar/.test(klaar), 'ZONDER net voor oor/: het oor komt uit de opslag van het toestel ("fase=klaar")', klaar || 'niets');
    meet(`het oor klaarzetten uit de opslag (elk volgend bezoek): ${((Date.now() - t0) / 1000).toFixed(1)} s`);
    vanaf = logs.length;
    await page.evaluate(() => window.dhShell.oor.spel());
    const regel = await wacht(() => sinds(vanaf, '[probe] oor gehoord'), 60000);
    keur(!!regel && /soort=tekst "zevenentwintig"/.test(regel), '… en verstaat zonder net "zevenentwintig"', regel || 'geen uitslag');
  }, { ctx, mic: true });
  await ctx.unroute('**/oor/**');

  // een toestel dat trager rekent
  if (!opt.snel) {
    for (const rem of [4, 6]) {
      await ronde(browser, `traag-${rem}x`, null, async ({ page, logs, wacht, sinds }) => {
        let vanaf = logs.length;
        await page.evaluate(() => window.dhShell.oor.bereid());
        await wacht(() => sinds(vanaf, 'fase=klaar') || sinds(vanaf, 'fase=mis'), 240000);
        const tijden = [];
        for (let k = 0; k < 2; k++) {
          vanaf = logs.length;
          await page.evaluate(() => window.dhShell.oor.spel());
          const tL = await wacht(() => (sinds(vanaf, 'fase=luistert') ? Date.now() : null), 60000);
          const regel = await wacht(() => sinds(vanaf, '[probe] oor gehoord'), 90000);
          const web = logs.slice(vanaf).find((l) => l.includes('[probe] web oor nr=') && !l.includes(' stand ')) || '';
          if (k === 0) keur(!!regel && /soort=tekst "zevenentwintig"/.test(regel), `${rem} keer trager: nog steeds "zevenentwintig"`, regel || 'geen uitslag');
          if (tL && regel) tijden.push(((Date.now() - tL) / 1000 - eind27).toFixed(2) + ' s (' + (web.match(/reken=\d+ms geluid=[\d.]+s/) || [''])[0] + ')');
        }
        meet(`een rekendraad die ${rem} keer trager is: van het eind van het woord tot de uitslag ${tijden.join(', ')}`);
      }, { ctx, mic: true, vraag: `?oorrem=${rem}` });
    }
  }
  await ctx.close();
  await browser.close();

  // de andere opname: "vierentwintig" is niet "zevenentwintig"
  browser = await metMic(wav24);
  await ronde(browser, 'echt-24', null, async ({ page, logs, wacht, sinds }) => {
    const vanaf = logs.length;
    await page.evaluate(() => window.dhShell.oor.spel());
    const regel = await wacht(() => sinds(vanaf, '[probe] oor gehoord'), 180000);
    keur(!!regel && /soort=tekst "vierentwintig"/.test(regel), 'de opname "vierentwintig" komt als "vierentwintig" aan, niet als een ander getal', regel || 'geen uitslag');
  }, { mic: true });
  await browser.close();

  if (server) server.srv.close();
  console.log('\nlogs: ' + opt.uit);
  console.log(fouten ? `OOR FOUT: ${fouten}` : 'OOR OK');
  process.exit(fouten ? 1 : 0);
})().catch((e) => { console.log('OOR FOUT: ' + e.message + '\n' + e.stack); process.exit(1); });
