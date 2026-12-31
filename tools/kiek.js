#!/usr/bin/env node
// tools/kiek.js — one screenshot of one room of the exported web build, in one
// command.  "Kiek" is a snapshot.
//
// It serves build/web itself (or uses --url), seeds a save through the shell's
// own `index.html?opslag=<base64url JSON>` hook (scenes/main.gd, I2) so the
// camera starts in the room you ask for, waits for "[probe] klaar", presses
// "Verder spelen", and writes PNGs.  Optionally it then taps one hotspot
// (`--tik spel_zwembad`) and takes a third picture.  Same chromium/swiftshader
// flags and the same `[probe]` lines as tools/probe.js (architecture.md §14.4).
//
//   node tools/kiek.js --kamer zwembad
//   node tools/kiek.js --kamer zwembad --tik spel_zwembad --wacht 4000
//   node tools/kiek.js --kamer tuin --band 4 --viewport 360x740@3:telefoon
//   node tools/kiek.js --kamer receptie --viewport pixel7        # an Android phone
//
// Needs a fresh export first: tools/export.sh (about 60–90 s).  The script
// refuses to run when build/web/index.html is missing and warns when it is
// older than the newest .gd file.
//
// Output (default /tmp/dierenhotel-log/kiek/): <profiel>-1-blad.png (start
// sheet), <profiel>-2-<kamer>.png (the room), <profiel>-3-<tik>.png (after the
// tap), log.txt (every console line).  The last stdout line is "KIEK OK" or
// "KIEK FOUT: <reason>"; exit code 0 only on OK.
'use strict';
const fs = require('fs');
const path = require('path');
const http = require('http');

const REPO = path.resolve(__dirname, '..');
const BUILD = path.join(REPO, 'godot', 'dierenhotel', 'build', 'web');

function hulp() {
  console.log(`gebruik: node tools/kiek.js [opties]

  --kamer ID          receptie | tuin | zwembad | kas | postkamer | gang | kamer1 | kamer2 |
                      keuken | bakkerij | winkels | speelzaal | muziekkamer | dakterras |
                      kermis | circus | glijbaan | klokzolder | berghut | raketbasis |
                      wasserij | kelder | badhuis | liftkamer | aquarium  (standaard receptie)
  --tik HOTSPOT       tik deze hotspot aan na aankomst (bv. spel_zwembad, bel, prikbord) en maak nog een foto
  --chip NAAM         tik een chip van de kamerbalk aan (kaart = de plattegrond, of een kamer-id) en maak nog een foto
  --wacht MS          wachttijd na de tik voor de derde foto (standaard 2500)
  --band 3|4|5        aantal gasten/kunnen dat die band oplevert (standaard 3)
  --gasten N          eigen gastenaantal (overschrijft --band; max 7)
  --dag N             dagnummer in de opslag (standaard 1)
  --antwoord WIJZE    knop (standaard), schrijf of zeg: hoe een getalkaart beantwoord wordt
  --avontuur          het echte avontuur (hotel/avontuur.gd): laat het veld "avontuur" uit de
                      opslag, dan zijn alleen de kamers open die de sterren en het gebruik van
                      die opslag openen.  Standaard: {vrij: true}, alle kamers open.
  --kleding           kleed elke gast aan uit de winkelstraat (een vaste set per gast)
  --stijl pixel|voxel  de art-stijl (standaard voxel; pixel = de pixelart-backup, om te vergelijken)
  --hotels N          zet ook hotel 2..N (max 3) op de tablet: kopieën met een andere dag,
                      zodat het startblad meer hotels toont
  --startblad IDS     tik op het startblad deze knoppen (bv. "Knieuw; Khotel2"), maak na elke
                      tik een foto en stop dan, zonder "Verder spelen"
  --opslag BESTAND    een eigen opslag (JSON: {v, s} of alleen s) in plaats van de gezaaide;
                      --kamer zet er kamerNu in (bv. een hotel vol gekochte bedden)
  --uit MAP           uitvoermap (standaard $DH_LOG_DIR/kiek of /tmp/dierenhotel-log/kiek)
  --viewport BxH[@dpr][:naam]   standaard s23 (de Samsung S23 rechtop, 360x780: het toestel
                                waar het spel voor gemaakt is, eigenaar 2026-12-28; in een Chrome-tab
                                met adresbalk is dat 360x660@3:s23-tab; liggende tablet:
                                1024x768@2:ipad-land, staande tablet: 768x1024@2:ipad)
  --viewport TOESTEL  een Android-toestel: ${Object.keys(APPARATEN).join(' | ')}
                      (aanraakscherm, Android-Chrome als user agent)
  --url URL           bestaande server gebruiken in plaats van build/web zelf te serveren
  --playwright PAD    map van de playwright-module`);
}

// Android devices (W2, 2026-10-09): `--viewport pixel7` and friends.  Each is
// a touch screen with the user agent Chrome on Android sends today (reduced:
// "Android 10; K"; a tablet has no "Mobile"); the BxH[@dpr][:naam] form and the
// default stay as they were.  Keep this table the same in kiek.js, speel.js
// and probe.js.  [breed, hoog, dpr, telefoon]
const APPARATEN = {
  pixel7: [412, 915, 2.625, true],
  'pixel7-land': [915, 412, 2.625, true],
  s23: [360, 780, 3, true],
  'galaxy-a': [360, 800, 3, true],
  'galaxy-tab': [1280, 800, 1.5, false],
  'galaxy-tab-staand': [800, 1280, 1.5, false],
};
const androidUA = (telefoon, versie) => 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 '
  + `(KHTML, like Gecko) Chrome/${String(versie).split('.')[0]}.0.0.0 ${telefoon ? 'Mobile ' : ''}Safari/537.36`;

// ---------------------------------------------------------------- argumenten
const argv = process.argv.slice(2);
const opt = {
  kamer: 'receptie', tik: null, chip: null, wacht: 2500, band: 3, gasten: null, dag: 1, kleding: false,
  uit: path.join(process.env.DH_LOG_DIR || '/tmp/dierenhotel-log', 'kiek'),
  viewport: 's23', url: null, opslag: null, hotels: 1, startblad: null, stijl: null,
  playwright: process.env.PLAYWRIGHT_PAD || null,
};
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  const v = () => argv[++i];
  if (a === '--help' || a === '-h') { hulp(); process.exit(0); }
  else if (a === '--kamer') opt.kamer = v();
  else if (a === '--tik') opt.tik = v();
  else if (a === '--chip') opt.chip = v();
  else if (a === '--wacht') opt.wacht = parseInt(v(), 10);
  else if (a === '--band') opt.band = parseInt(v(), 10);
  else if (a === '--gasten') opt.gasten = parseInt(v(), 10);
  else if (a === '--dag') opt.dag = parseInt(v(), 10);
  else if (a === '--kleding') opt.kleding = true;
  else if (a === '--opslag') opt.opslag = v();
  else if (a === '--antwoord') opt.antwoord = v();
  else if (a === '--stijl') opt.stijl = v();
  else if (a === '--avontuur') opt.avontuur = true;   // het avontuur (hotel/avontuur.gd)
  else if (a === '--hotels') opt.hotels = Math.max(1, Math.min(3, parseInt(v(), 10)));
  else if (a === '--startblad') opt.startblad = v();
  else if (a === '--uit') opt.uit = v();
  else if (a === '--viewport') opt.viewport = v();
  else if (a === '--url') opt.url = v();
  else if (a === '--playwright') opt.playwright = v();
  else { console.error(`onbekende optie: ${a}`); hulp(); process.exit(2); }
}
const toestel = APPARATEN[opt.viewport];
const vm = toestel ? null : opt.viewport.match(/^(\d+)x(\d+)(?:@([\d.]+))?(?::(.+))?$/);
if (!toestel && !vm) {
  console.error(`FOUT: viewport "${opt.viewport}" moet BxH[@dpr][:naam] zijn, of een toestel: ${Object.keys(APPARATEN).join(', ')}`);
  process.exit(2);
}
const PROFIEL = toestel
  ? { naam: opt.viewport, viewport: { width: toestel[0], height: toestel[1] }, dsf: toestel[2], android: { telefoon: toestel[3] } }
  : { naam: vm[4] || `${vm[1]}x${vm[2]}`, viewport: { width: +vm[1], height: +vm[2] }, dsf: vm[3] ? +vm[3] : 2, android: null };

function laadChromium() {
  const kandidaten = [];
  if (opt.playwright) kandidaten.push(opt.playwright);
  kandidaten.push('playwright', '/home/pc/work/ergomouse/node_modules/playwright');
  for (const k of kandidaten) {
    try { return require(k).chromium; } catch (e) { /* volgende */ }
  }
  console.error(`KIEK FOUT: playwright niet gevonden (gezocht: ${kandidaten.join(', ')})`);
  process.exit(2);
}

// ---------------------------------------------------------------- de opslag
// The same shape .fanout/scratch/godot-g-zwembad/probe-zwembad.js proved
// against the real build: one save, `kamerNu` puts the camera in the room.
// The whole State.gasten_pool() (autoload/state.gd), in its order: Vlam the fox
// 4th and Knor the pig 7th (2026-10-07), so `--gasten 7` seeds both.  Keep this
// copy in step with state.gd (and with the one in tools/speel.js).
// [id, naam, kind, soort, scoops, act, mins]
const POOL = [
  ['boef', 'Boef', 'hond', 'puppy', 2, 'Wandeling', 30], ['muis', 'Muis', 'poes', 'poes', 1, 'Spelen', 15],
  ['wolkje', 'Wolkje', 'konijn', 'konijn', 1, 'Bad', 15], ['vlam', 'Vlam', 'vos', 'vos', 2, 'Wandeling', 30],
  ['gerrit', 'Gerrit', 'gans', 'gans', 2, 'Plonzen', 15], ['bruin', 'Bruin', 'beer', 'beer', 3, 'Wandeling', 30],
  ['knor', 'Knor', 'varken', 'varken', 3, 'Bad', 15], ['olli', 'Olli', 'olifant', 'olifant', 2, 'Spelen', 15],
  // the four kinds of 2026-12-28: Bruin 6th and Olli 8th (above), then the frog and the penguin
  ['kiki', 'Kiki', 'kikker', 'kikker', 1, 'Plonzen', 15], ['flip', 'Flip', 'pinguin', 'pinguïn', 2, 'Plonzen', 15],
  ['pip', 'Pip', 'hond', 'puppy', 3, 'Wandeling', 30], ['vlok', 'Vlok', 'poes', 'poes', 2, 'Spelen', 15],
  ['stamp', 'Stampertje', 'konijn', 'konijn', 1, 'Bad', 15],
  ['bikkel', 'Bikkel', 'hond', 'puppy', 2, 'Wandeling', 30], ['pluis', 'Pluis', 'poes', 'poes', 1, 'Spelen', 15],
];
const BEDDEN = [['kamer1', 'bed1'], ['kamer1', 'bed2'], ['kamer2', 'bed1'], ['kamer2', 'bed2']];
// The waiting list after the first `n` guests: the rest of the pool, in its
// order and in the shape of State.mk_gast, so the bell brings the pool's
// (n+1)th guest (`--gasten 3`, then the bell: Vlam).  Until 2026-10-08 it was
// empty: the game refilled it from Boef and the bell brought a second Boef.
function wachtlijstNa(n) {
  return POOL.slice(n).map(([id, naam, kind, soort, scoops, act, mins]) => ({
    id, naam, name: naam, kind, soort, scoops, act, mins,
    kamer: '', bed: '', waar: 'receptie',
    nachten: 2, geslapen: 0, prijs: 1, behoefte: 'kamer',
    dagIn: 1, accessoires: [], aai: 3,
  }));
}
// `--kleding`: what each guest wears (ArtGasten.KLEDING, one piece per slot)
const KLEDING = [
  ['pet', 'sjaaltje', 'gympjes'], ['strohoed', 'parels'], ['strik', 'sokjes'],
  ['kroon', 'zonnebril', 'laarsjes'], ['hoedje', 'das'], ['streepsjaal', 'slofjes'],
  ['pet', 'zonnebril', 'bal'],
];
// A guest past the four fixed beds gets a bed of his own: a bought bed in the
// save (`meubels`).  Its x/z do not matter — the game puts every bed of a
// bedroom on the room's next free bed place (Rooms.meubel_zet).  Until
// 2026-09-24 guest 5 got bed1 again: two animals in one bed.
function bedVan(i, meubels) {
  if (i < BEDDEN.length) return BEDDEN[i];
  const kamer = i % 2 === 0 ? 'kamer1' : 'kamer2';
  const id = `m${meubels.length + 1}_bed`;
  meubels.push({ id, kamer, type: 'bed', x: 57, z: 57, rot: 0, soort: 'bed' });
  return [kamer, id];
}

// Het avontuur (hotel/avontuur.gd, 2026-12-28): standaard alle kamers open, zoals
// dit gereedschap het hotel altijd zag; `--avontuur` laat het veld weg.
const AVONTUUR_VRIJ = { ster: 0, open: [], vrij: true, nieuw: '' };
function maakOpslag() {
  if (opt.opslag) {
    const doc = JSON.parse(fs.readFileSync(opt.opslag, 'utf8'));
    const eigen = doc.s ? doc : { v: 1, s: doc };
    eigen.s.kamerNu = opt.kamer;
    if (!opt.avontuur && eigen.s.avontuur === undefined) eigen.s.avontuur = AVONTUUR_VRIJ;
    return JSON.stringify(eigen);
  }
  const n = Math.min(7, opt.gasten != null ? opt.gasten : (opt.band === 3 ? 1 : (opt.band === 4 ? 4 : 7)));
  const kunnen = opt.band === 5 ? 5 : 3;
  const gasten = [];
  const meubels = [];
  for (let i = 0; i < n; i++) {
    const [id, naam, kind, soort, scoops] = POOL[i];
    const bed = bedVan(i, meubels);
    gasten.push({
      id, naam, name: naam, kind, soort, scoops, act: 'Wandeling', mins: 30,
      kamer: bed[0], bed: bed[1], waar: bed[0],
      nachten: 100, geslapen: 0, prijs: 1, betaald: 0, dagIn: 1,
      behoefte: i === 0 ? (opt.kamer === 'zwembad' ? 'zwemmen' : 'eten') : 'eten',
      blij: false, gegeten: false,
      accessoires: opt.kleding ? KLEDING[i % KLEDING.length] : [],
      kast: opt.kleding ? KLEDING[i % KLEDING.length] : [],
    });
  }
  const s = {
    dag: opt.dag, ronde: 'vrij', munten: 4, sterren: 0, band: opt.band, kunnen,
    signaal: [], gasten, wachtlijst: wachtlijstNa(n), famIdx: 0,
    meubels, meubelNr: meubels.length, taken: [], brieven: [],
    scoops: 40, levering: 4, snoeppot: 0,
    kar: null, spel: {}, gezien: {},
    kamerNu: opt.kamer, uitcheck: [], nieuweGast: null,
    checkin: null, rekening: null, geluid: true,
    antwoord: opt.antwoord || 'knop',   // hotel/antwoord.gd; `--antwoord schrijf` = het krijtbord
  };
  if (!opt.avontuur) s.avontuur = AVONTUUR_VRIJ;
  return JSON.stringify({ v: 1, s });
}
// `--hotels N`: hotel 2 and 3 are the seeded hotel on another day, with other
// numbers, so the three tiles on the start sheet can be told apart
function maakHotel(n) {
  const doc = JSON.parse(maakOpslag());
  doc.s.dag = doc.s.dag + 6 * (n - 1);
  doc.s.sterren = doc.s.sterren + 7 * (n - 1);
  doc.s.gasten = doc.s.gasten.slice(0, Math.max(0, doc.s.gasten.length - (n - 1)));
  doc.s.wachtlijst = wachtlijstNa(doc.s.gasten.length);
  return JSON.stringify(doc);
}
const base64url = (s) => Buffer.from(s, 'utf8').toString('base64')
  .replace(/\+/g, '-').replace(/\//g, '_');   // keep the '=' padding: Marshalls needs it

// ---------------------------------------------------------------- server
const MIME = {
  '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.json': 'application/json',
  '.txt': 'text/plain', '.css': 'text/css',
};
function serveer() {
  return new Promise((klaar) => {
    const srv = http.createServer((req, res) => {
      const p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
      const f = path.join(BUILD, p === '/' ? 'index.html' : p);
      if (!f.startsWith(BUILD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) {
        res.writeHead(404); res.end('niet gevonden'); return;
      }
      res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream' });
      fs.createReadStream(f).pipe(res);
    });
    srv.listen(0, '127.0.0.1', () => klaar({ srv, url: `http://127.0.0.1:${srv.address().port}/index.html` }));
  });
}

const RECHTHOEK = /\[P: \(([-\d.]+), ([-\d.]+)\), S: \(([-\d.]+), ([-\d.]+)\)\]/;
const midden = (l) => {
  const m = l.match(RECHTHOEK);
  return m ? { x: +m[1] + (+m[3]) / 2, y: +m[2] + (+m[4]) / 2 } : null;
};

(async () => {
  if (!fs.existsSync(path.join(BUILD, 'index.html'))) {
    console.log('KIEK FOUT: geen export in godot/dierenhotel/build/web — draai eerst tools/export.sh');
    process.exit(2);
  }
  // warn when the build is older than the newest script
  const bouw = fs.statSync(path.join(BUILD, 'index.html')).mtimeMs;
  let nieuwste = 0;
  const loop = (d) => {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      if (e.name.startsWith('.') || e.name === 'build') continue;
      const p = path.join(d, e.name);
      if (e.isDirectory()) loop(p);
      else if (e.name.endsWith('.gd')) nieuwste = Math.max(nieuwste, fs.statSync(p).mtimeMs);
    }
  };
  loop(path.join(REPO, 'godot', 'dierenhotel'));
  if (nieuwste > bouw) console.log('LET OP: de export is ouder dan de nieuwste .gd — draai tools/export.sh voor een actuele foto');

  fs.mkdirSync(opt.uit, { recursive: true });
  const chromium = laadChromium();
  let server = null;
  let url = opt.url;
  if (!url) { server = await serveer(); url = server.url; }

  const browser = await chromium.launch({
    headless: true,
    args: ['--enable-unsafe-swiftshader', '--use-gl=angle', '--use-angle=swiftshader'],
  });
  const ctxOpties = {
    viewport: PROFIEL.viewport, deviceScaleFactor: PROFIEL.dsf, hasTouch: true, isMobile: true,
  };
  if (PROFIEL.android) {
    ctxOpties.screen = { ...PROFIEL.viewport };
    ctxOpties.userAgent = androidUA(PROFIEL.android.telefoon, browser.version());
  }
  const ctx = await browser.newContext(ctxOpties);
  const page = await ctx.newPage();
  const logs = [], errors = [];
  const zoom = require('./eenheid.js')(page, logs);   // een eenheid is op een staande tablet meer dan een CSS-pixel
  const rolNaar = require('./rolnaar.js')(page, logs, zoom);
  page.on('console', (m) => { logs.push(`${m.type()}: ${m.text()}`); if (m.type() === 'error') errors.push(m.text()); });
  page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
  const wacht = async (test, ms) => {
    for (let i = 0; i * 250 < ms; i++) {
      const r = test();
      if (r) return r;
      await page.waitForTimeout(250);
    }
    return null;
  };
  const laatste = (sleutel) => [...logs].reverse().find((l) => l.includes(sleutel)) || null;
  const fotos = [];
  const foto = async (naam) => {
    const p = path.join(opt.uit, `${PROFIEL.naam}-${naam}.png`);
    await page.screenshot({ path: p });
    fotos.push(p);
  };
  const stop = async (reden) => {
    fs.writeFileSync(path.join(opt.uit, 'log.txt'), logs.join('\n'));
    await browser.close();
    if (server) server.srv.close();
    for (const f of fotos) console.log('foto: ' + f);
    if (errors.length) console.log(`console-fouten: ${errors.length} — eerste: ${errors[0]}`);
    console.log(reden ? `KIEK FOUT: ${reden}` : 'KIEK OK');
    process.exit(reden ? 1 : 0);
  };

  let extra = '';
  for (let n = 2; n <= opt.hotels; n++) extra += `&hotel${n}=${base64url(maakHotel(n))}`;
  if (opt.stijl) extra += `&stijl=${encodeURIComponent(opt.stijl)}`;
  await page.goto(`${url}?opslag=${base64url(maakOpslag())}${extra}`, { waitUntil: 'load' });
  if (!await wacht(() => laatste('[probe] klaar'), 90000)) { await foto('0-geen-boot'); await stop('"[probe] klaar" bleef uit (log.txt)'); }
  if (!laatste('[probe] opslag_uit_url=')) console.log('LET OP: de opslag-hook meldde niets; de kamer is dan de receptie');
  await foto('1-blad');

  // `--startblad`: the start sheet's own questions (a new hotel when all three
  // are taken, which one may go, are you sure), one picture per tap
  if (opt.startblad) {
    let nr = 0;
    for (const id of opt.startblad.split(';').map((x) => x.trim()).filter(Boolean)) {
      const regel = await wacht(() => laatste(`[probe] bladknop ${id}=`), 10000);
      if (!regel) await stop(`startbladknop "${id}" is niet gemeld`);
      const p = midden(regel);
      const voor = logs.length;
      await page.touchscreen.tap(p.x, p.y);
      await wacht(() => logs.slice(voor).find((l) => l.includes('[probe] blad')), 5000);
      await page.waitForTimeout(800);
      await foto(`1${String.fromCharCode(98 + nr++)}-${id}`);
    }
    await stop(null);
  }

  // "Verder spelen": the seeded day, in the room the save names
  const verder = laatste('[probe] bladknop Kverder=');
  if (verder) {
    const p = midden(verder);
    await page.touchscreen.tap(p.x, p.y);
    await page.waitForTimeout(2000);
  } else {
    console.log('LET OP: geen "Verder spelen"-knop gemeld; de foto toont wat er nu staat');
  }
  await foto(`2-${opt.kamer}`);
  const knoppen = [...new Set(logs.map((l) => (l.match(/\[probe\] knop (\S+)=/) || [])[1]).filter(Boolean))];
  console.log('hotspots gemeld: ' + (knoppen.join(' ') || 'geen'));

  if (opt.tik) {
    const regel = await wacht(() => laatste(`[probe] knop ${opt.tik}=`), 20000);
    if (!regel) await stop(`hotspot "${opt.tik}" is niet gemeld in deze kamer (wel: ${knoppen.join(' ') || 'geen'})`);
    const p = midden(regel);
    await page.touchscreen.tap(p.x, p.y);
    await page.waitForTimeout(opt.wacht);
    await foto(`3-${opt.tik}`);
  }
  if (opt.chip) {
    const regel = await wacht(() => laatste(`[probe] chip ${opt.chip}=`), 20000)
      && await rolNaar(`[probe] chip ${opt.chip}=`);
    if (!regel) await stop(`chip "${opt.chip}" is niet gemeld (kaart of een kamer-id)`);
    const p = midden(regel);
    await page.touchscreen.tap(p.x, p.y);
    await page.waitForTimeout(opt.wacht);
    await foto(`${opt.tik ? 4 : 3}-chip-${opt.chip}`);
  }
  await stop(null);
})().catch(async (e) => { console.log('KIEK FOUT: ' + e.message); process.exit(1); });
