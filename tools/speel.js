#!/usr/bin/env node
// tools/speel.js — SPEEL het spel zelf, stap voor stap, en zie na elke tik wat
// er verandert.  Waar `kiek.js` één plaatje maakt, tikt dit gereedschap een
// hele reeks knoppen aan en schrijft na ELKE stap een foto plus de meldingen
// die het spel zelf doet.  Zo kun je als agent ondervinden waar een kind
// vastloopt in plaats van het te raden.
//
//   node tools/speel.js --kamer kamer1 --band 4 --toon
//   node tools/speel.js --kamer kamer1 --band 4 --doe "spel_bedden; wacht 2000; bd_som_keuze0"
//   node tools/speel.js --kamer gang --band 4 --doe "spel_wekker; wk_uur; wk_uur; wk_klaar" --uit tmp/speel
//   node tools/speel.js --viewport galaxy-a --band 4 --doe "bel; wacht 4500; terug; herlaad; Kverder; draai"
//
// `--toon` speelt niets: het komt de kamer binnen en drukt af wat er te tikken
// valt.  Begin daarmee; de id's uit die lijst zijn de stappen van `--doe`.
//
// Een stap is een knop-id (`bd_som_keuze0`), een chip van de kamerbalk
// (`chip:kaart`) of een pauze (`wacht 2500`).  De lift heeft één bordje per
// kamer, `lift_<kamer>`; `lift` tikt dat van de kamer waar je NU bent en opent
// het liftblad (eigenaar 2026-11-19: de trap weg, weer een keuzemenu), en
// `lift:<kamer>` tikt daarna meteen die kamer op het blad aan, dus
// `--doe "lift:winkels; lift:dakterras; lift:wasserij"` rijdt de toren door.
// Onbekende id's stoppen de reeks
// met een foutmelding én de lijst van wat er wél gemeld is — dat is zelf al een
// bevinding: een knop die je verwacht en die er niet is.
//
// Uitvoer (standaard $DH_LOG_DIR/speel of tmp/log/speel): per stap
// <profiel>-<nr>-<stap>.png, plus log.txt met elke consoleregel.  De laatste
// regel is "SPEEL OK" of "SPEEL FOUT: <reden>"; exitcode 0 alleen bij OK.
//
// Verse export nodig: tools/export.sh.  Zelfde chromium/swiftshader-vlaggen en
// dezelfde `[probe]`-regels als tools/kiek.js en tools/probe.js.
'use strict';
const fs = require('fs');
const path = require('path');
const http = require('http');

const REPO = path.resolve(__dirname, '..');
const BUILD = path.join(REPO, 'godot', 'dierenhotel', 'build', 'web');

function hulp() {
  console.log(`gebruik: node tools/speel.js [opties]

  --kamer ID          receptie | tuin | zwembad | kas | winkels | speelzaal | gang | kamer1 |
                      kamer2 | keuken | wasserij  (standaard receptie)
  --doe "a; b; c"     de reeks stappen: een knop-id, chip:<naam>,
                      lift (het liftbordje in de kamer van nu: het liftblad),
                      lift:<kamer> (de lift en dan die kamer op het blad),
                      "veeg chip:<naam> <dx>" (een vinger veegt de kamerbalk),
                      "rol <dy>" (een vinger veegt midden in beeld: een blad bladeren;
                      "rol <dy> @fx,fy" begint de veeg op die plek, delen van het beeld),
                      chroom:<naam> (Munt/Ster/Brieven/Geluid/Prikbord/Avond;
                      Ster opent het plakboek, Ksluit sluit het weer),
                      vw:<id> (het voorwerp van een geleende hotelknop: het
                      bakje of de deuropening zelf, niet de knop),
                      of "wacht <ms>"
                      en de browser zelf: "terug" (de terugknop/-veeg van de
                      browser), "herlaad" (de pagina opnieuw, ZONDER de gezaaide
                      opslag: wat bewaard is moet terugkomen), "draai" (het
                      scherm een kwartslag: breedte en hoogte wisselen)
  --toon              speel niets; meld alleen wat er in deze kamer te tikken valt
  --stap-wacht MS     wachttijd na elke tik voor de foto (standaard 1800)
  --band 3|4|5        aantal gasten/kunnen dat die band oplevert (standaard 3)
  --gasten N          eigen gastenaantal (overschrijft --band; max 7)
  --dag N             dagnummer in de opslag (standaard 1)
  --zet JSON          velden die over de gezaaide opslag heen gaan, bv.
                      '{"plakboek":{"spel":{"zwembad":6},"gast":{},"nieuw":[]}}'
  --nachten N         zoveel nachten blijft elke gezaaide gast (standaard 100: nooit
                      uitchecken); met 1 gaat hij na één 🌙 Avond + Morgen ▸ naar huis
                      en komt de rekening aan de balie
  --prijs N           euro per nacht van elke gezaaide gast (standaard 1; groep 4 rekent
                      in het spel met 4..10, dus samen met --nachten bv. --prijs 8)
  --munten N          munten in de gezaaide opslag (standaard 4)
  --vers              zaai GEEN opslag: een nieuw hotel zoals een kind het eerst ziet
                      (startblad → stap Knieuw, het welkom, de eerste bel)
  --profiel MAP       houd de browser (en dus de bewaarde hotels) in MAP en serveer op
                      een vaste poort; bestaat MAP al, dan zaait de run niets en speelt
                      hij verder waar de vorige run ophield (Verder spelen)
  --poort P           vaste poort voor de eigen server (standaard 8657 met --profiel)
  --uit MAP           uitvoermap (standaard $DH_LOG_DIR/speel of tmp/log/speel)
  --viewport BxH[@dpr][:naam]   standaard 1024x768@2:ipad-land
  --viewport TOESTEL  een Android-toestel: ${Object.keys(APPARATEN).join(' | ')}
                      (aanraakscherm, Android-Chrome als user agent)
  --url URL           bestaande server gebruiken in plaats van build/web zelf te serveren
  --stem              een nep-stem nl-NL in de browser (headless chromium heeft er geen):
                      de kaarten tonen 🔊, een tik op de zin leest voor, en elke
                      uitspraak staat als "stem spreek \"<tekst>\"" in de meldingen
  --playwright PAD    map van de playwright-module`);
}

// Android-toestellen (W2, 2026-10-09): `--viewport pixel7` enzovoort.  Elk is
// een aanraakscherm met de user agent die Chrome op Android nu stuurt (ingekort:
// "Android 10; K"; een tablet zonder "Mobile"); de vorm BxH[@dpr][:naam] en de
// standaard blijven zoals ze waren.  Houd deze tabel gelijk in kiek.js, speel.js
// en probe.js.  [breed, hoog, dpr, telefoon]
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
  kamer: 'receptie', doe: '', toon: false, stapWacht: 1800,
  band: 3, gasten: null, dag: 1, zet: null, stem: false,
  nachten: 100, prijs: 1, munten: 4, vers: false,
  profiel: null, poort: null,
  uit: path.join(process.env.DH_LOG_DIR || path.join(REPO, 'tmp', 'log'), 'speel'),
  viewport: '1024x768@2:ipad-land', url: null,
  playwright: process.env.PLAYWRIGHT_PAD || null,
};
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  const v = () => argv[++i];
  if (a === '--help' || a === '-h') { hulp(); process.exit(0); }
  else if (a === '--kamer') opt.kamer = v();
  else if (a === '--doe') opt.doe = v();
  else if (a === '--toon') opt.toon = true;
  else if (a === '--stap-wacht') opt.stapWacht = parseInt(v(), 10);
  else if (a === '--band') opt.band = parseInt(v(), 10);
  else if (a === '--gasten') opt.gasten = parseInt(v(), 10);
  else if (a === '--dag') opt.dag = parseInt(v(), 10);
  else if (a === '--zet') opt.zet = v();
  else if (a === '--nachten') opt.nachten = parseInt(v(), 10);
  else if (a === '--munten') opt.munten = parseInt(v(), 10);
  else if (a === '--prijs') opt.prijs = parseInt(v(), 10);
  else if (a === '--vers') opt.vers = true;
  else if (a === '--profiel') opt.profiel = path.resolve(v());
  else if (a === '--poort') opt.poort = parseInt(v(), 10);
  else if (a === '--uit') opt.uit = v();
  else if (a === '--viewport') opt.viewport = v();
  else if (a === '--url') opt.url = v();
  else if (a === '--playwright') opt.playwright = v();
  else if (a === '--stem') opt.stem = true;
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
// a comma before a digit belongs to a step (`id@0.5,0.2`), never splits two
const STAPPEN = opt.doe.split(/;|,(?![\d.])/).map((s) => s.trim()).filter(Boolean);

// --stem (voorlezen, 2026-12-17): headless chromium heeft `speechSynthesis`
// maar geen stemmen, dus het spel ziet geen Nederlandse stem en toont geen 🔊.
// Dit zet er vóór het laden één nep-stem nl-NL in, en schrijft elke
// `speak()` (en elke `cancel()` die iets afbreekt) als probe-regel naar de console.
function nepStem() {
  const stem = { name: 'Nep Nederlands', lang: 'nl-NL', localService: true,
    voiceURI: 'Nep Nederlands', default: true };
  class Uiting extends EventTarget {
    constructor(text) { super(); this.text = text; this.rate = 1; this.pitch = 1;
      this.volume = 1; this.voice = null; this.lang = ''; }
  }
  if (!window.speechSynthesis) Object.defineProperty(window, 'speechSynthesis', { value: {} });
  const ss = window.speechSynthesis;
  const zet = (k, v) => Object.defineProperty(ss, k, { configurable: true, value: v });
  let bezig = null;
  window.SpeechSynthesisUtterance = Uiting;
  zet('getVoices', () => [stem]);
  zet('speak', (u) => {
    bezig = u;
    console.log(`[probe] stem spreek "${u.text}" stem=${u.voice ? u.voice.name : 'geen'}` +
      ` taal=${u.voice ? u.voice.lang : '-'} tempo=${u.rate} volume=${u.volume}`);
    setTimeout(() => u.dispatchEvent(new Event('start')), 10);
    setTimeout(() => { if (bezig === u) bezig = null; u.dispatchEvent(new Event('end')); },
      400 + 70 * u.text.length);
  });
  zet('cancel', () => { if (bezig) console.log('[probe] stem stil'); bezig = null; });
  zet('pause', () => {});
  zet('resume', () => {});
  Object.defineProperty(ss, 'speaking', { configurable: true, get: () => !!bezig });
  Object.defineProperty(ss, 'paused', { configurable: true, get: () => false });
}

function laadChromium() {
  const kandidaten = [];
  if (opt.playwright) kandidaten.push(opt.playwright);
  kandidaten.push('playwright', '/home/pc/work/ergomouse/node_modules/playwright');
  for (const k of kandidaten) {
    try { return require(k).chromium; } catch (e) { /* volgende */ }
  }
  console.error(`SPEEL FOUT: playwright niet gevonden (gezocht: ${kandidaten.join(', ')})`);
  process.exit(2);
}

// ---------------------------------------------------------------- de opslag
// Zelfde vorm als tools/kiek.js: één save, `kamerNu` zet de camera in de kamer.
// De hele State.gasten_pool() (autoload/state.gd), in zijn volgorde: Vlam de vos
// 4e en Knor het varken 7e (2026-10-07), dus `--gasten 7` zet ze allebei neer.
// Houd deze kopie gelijk met state.gd (en met die in tools/kiek.js).
// [id, naam, kind, soort, scoops, act, mins]
const POOL = [
  ['boef', 'Boef', 'hond', 'puppy', 2, 'Wandeling', 30], ['muis', 'Muis', 'poes', 'poes', 1, 'Spelen', 15],
  ['wolkje', 'Wolkje', 'konijn', 'konijn', 1, 'Bad', 15], ['vlam', 'Vlam', 'vos', 'vos', 2, 'Wandeling', 30],
  ['gerrit', 'Gerrit', 'gans', 'gans', 2, 'Plonzen', 15], ['pip', 'Pip', 'hond', 'puppy', 3, 'Wandeling', 30],
  ['knor', 'Knor', 'varken', 'varken', 3, 'Bad', 15], ['vlok', 'Vlok', 'poes', 'poes', 2, 'Spelen', 15],
  ['stamp', 'Stampertje', 'konijn', 'konijn', 1, 'Bad', 15],
  ['bikkel', 'Bikkel', 'hond', 'puppy', 2, 'Wandeling', 30], ['pluis', 'Pluis', 'poes', 'poes', 1, 'Spelen', 15],
];
const BEDDEN = [['kamer1', 'bed1'], ['kamer1', 'bed2'], ['kamer2', 'bed1'], ['kamer2', 'bed2']];
// De wachtlijst na de eerste `n` gasten: de rest van de pool, in zijn volgorde en
// in de vorm van State.mk_gast, zodat de bel de (n+1)e gast van de pool haalt
// (`--gasten 3 --doe bel` brengt Vlam).  Tot 2026-10-08 was hij leeg: het spel
// vulde hem dan weer vanaf Boef en de bel bracht een tweede Boef.
function wachtlijstNa(n) {
  return POOL.slice(n).map(([id, naam, kind, soort, scoops, act, mins]) => ({
    id, naam, name: naam, kind, soort, scoops, act, mins,
    kamer: '', bed: '', waar: 'receptie',
    nachten: 2, geslapen: 0, prijs: 1, behoefte: 'kamer',
    dagIn: 1, accessoires: [], aai: 3,
  }));
}
// Een gast na de vier vaste bedden krijgt een eigen bed: een gekocht bed in de
// save (`meubels`).  Waar het staat maakt niet uit: het spel zet elk bed van een
// slaapkamer op de eerstvolgende vrije bedplek (Rooms.meubel_zet).  Tot
// 2026-09-24 kreeg gast 5 weer bed1: twee dieren in één bed (zoals kiek.js).
function bedVan(i, meubels) {
  if (i < BEDDEN.length) return BEDDEN[i];
  const kamer = i % 2 === 0 ? 'kamer1' : 'kamer2';
  const id = `m${meubels.length + 1}_bed`;
  meubels.push({ id, kamer, type: 'bed', x: 57, z: 57, rot: 0, soort: 'bed' });
  return [kamer, id];
}

function maakOpslag() {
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
      nachten: opt.nachten, geslapen: 0, prijs: opt.prijs, betaald: 0, dagIn: 1,
      behoefte: i === 0 ? (opt.kamer === 'zwembad' ? 'zwemmen' : 'eten') : 'eten',
      blij: false, gegeten: false, accessoires: [],
    });
  }
  const s = {
    dag: opt.dag, ronde: 'vrij', munten: opt.munten, sterren: 0, band: opt.band, kunnen,
    signaal: [], gasten, wachtlijst: wachtlijstNa(n), famIdx: 0,
    meubels, meubelNr: meubels.length, taken: [], brieven: [],
    scoops: 40, levering: 4, snoeppot: 0,
    kar: null, spel: {}, gezien: {},
    kamerNu: opt.kamer, uitcheck: [], nieuweGast: null,
    checkin: null, rekening: null, geluid: true,
  };
  // `--zet`: eigen velden over de save heen (het plakboek, `gespeeld`, …)
  if (opt.zet) Object.assign(s, JSON.parse(opt.zet));
  return JSON.stringify({ v: 1, s });
}
const base64url = (s) => Buffer.from(s, 'utf8').toString('base64')
  .replace(/\+/g, '-').replace(/\//g, '_');   // de '='-vulling blijft staan: Marshalls heeft hem nodig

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
      res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream',
        'Cache-Control': 'no-store' });   // een blijvend profiel mag geen oude export bewaren
      fs.createReadStream(f).pipe(res);
    });
    srv.listen(opt.poort || (opt.profiel ? 8657 : 0), '127.0.0.1', () => klaar({ srv, url: `http://127.0.0.1:${srv.address().port}/index.html` }));
  });
}

const RECHTHOEK = /\[P: \(([-\d.]+), ([-\d.]+)\), S: \(([-\d.]+), ([-\d.]+)\)\]/;
const midden = (l) => {
  const m = l.match(RECHTHOEK);
  return m ? { x: +m[1] + (+m[3]) / 2, y: +m[2] + (+m[4]) / 2 } : null;
};

(async () => {
  if (!fs.existsSync(path.join(BUILD, 'index.html'))) {
    console.log('SPEEL FOUT: geen export in godot/dierenhotel/build/web — draai eerst tools/export.sh');
    process.exit(2);
  }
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
  if (nieuwste > bouw) console.log('LET OP: de export is ouder dan de nieuwste .gd — draai tools/export.sh voor een eerlijk spel');

  fs.mkdirSync(opt.uit, { recursive: true });
  const chromium = laadChromium();
  let server = null;
  let url = opt.url;
  if (!url) { server = await serveer(); url = server.url; }

  const startArgs = ['--enable-unsafe-swiftshader', '--use-gl=angle', '--use-angle=swiftshader'];
  const ctxOpties = {
    viewport: PROFIEL.viewport, deviceScaleFactor: PROFIEL.dsf, hasTouch: true, isMobile: true,
  };
  // `--profiel MAP`: een blijvend browserprofiel, zodat de volgende run met
  // dezelfde MAP het bewaarde hotel terugvindt (IndexedDB hoort bij de
  // oorsprong, vandaar de vaste poort).  Een MAP die al bestaat zaait niets.
  const voortzet = !!(opt.profiel && fs.existsSync(opt.profiel));
  let browser, ctx;
  if (opt.profiel) {
    // de service worker van de export houdt de vorige build in zijn cache en
    // serveert die ook als build/web nieuw is: weg ermee (de opslag in
    // IndexedDB blijft staan)
    fs.rmSync(path.join(opt.profiel, 'Default', 'Service Worker'), { recursive: true, force: true });
    if (PROFIEL.android) {
      ctxOpties.screen = { ...PROFIEL.viewport };
      ctxOpties.userAgent = androidUA(PROFIEL.android.telefoon, '140');
    }
    // zonder service worker: die zou in een blijvend profiel de VORIGE export
    // uit zijn cache blijven serveren na een nieuwe tools/export.sh
    ctx = await chromium.launchPersistentContext(opt.profiel,
      { headless: true, args: startArgs, serviceWorkers: 'block', ...ctxOpties });
    browser = ctx;
  } else {
    browser = await chromium.launch({ headless: true, args: startArgs });
    if (PROFIEL.android) {
      ctxOpties.screen = { ...PROFIEL.viewport };
      ctxOpties.userAgent = androidUA(PROFIEL.android.telefoon, browser.version());
    }
    ctx = await browser.newContext(ctxOpties);
  }
  const page = ctx.pages()[0] || await ctx.newPage();
  if (opt.profiel) {           // wat een vorige run nog in de cache had: weg
    const cdp = await ctx.newCDPSession(page);
    await cdp.send('Network.clearBrowserCache');
  }
  if (opt.stem) await page.addInitScript(nepStem);
  // `tijden[i]`: wanneer regel i binnenkwam; log.txt zet de seconden sinds de
  // start ervoor, en elke stap staat erin als "stap: <stap>" — zo meet je hoe
  // lang een kind na een tik wacht tot er iets te doen is.
  const logs = [], errors = [], tijden = [], tStart = Date.now();
  const noteer = (regel) => { logs.push(regel); tijden.push(Date.now()); };
  page.on('console', (m) => { noteer(`${m.type()}: ${m.text()}`); if (m.type() === 'error') errors.push(m.text()); });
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
    return p;
  };
  const stop = async (reden) => {
    fs.writeFileSync(path.join(opt.uit, 'log.txt'), logs
      .map((l, i) => `${((tijden[i] - tStart) / 1000).toFixed(2).padStart(7)}s ${l}`).join('\n'));
    if (opt.profiel) await page.waitForTimeout(1500);   // IDBFS schrijft de opslag na
    await browser.close();
    if (server) server.srv.close();
    console.log('');
    for (const f of fotos) console.log('foto: ' + f);
    console.log('log: ' + path.join(opt.uit, 'log.txt'));
    if (errors.length) console.log(`console-fouten: ${errors.length} — eerste: ${errors[0]}`);
    console.log(reden ? `SPEEL FOUT: ${reden}` : 'SPEEL OK');
    process.exit(reden ? 1 : 0);
  };

  // welke knoppen/chips staan er, en wat meldde het spel, sinds regel `vanaf`?
  const idsSinds = (vanaf, soort) => [...new Set(logs.slice(vanaf)
    .map((l) => (l.match(new RegExp(`\\[probe\\] ${soort} (\\S+)=`)) || [])[1]).filter(Boolean))];
  const meldingenSinds = (vanaf) => logs.slice(vanaf)
    .filter((l) => l.includes('[probe] ') && !/\[probe\] (knop|chip|bladknop) /.test(l))
    .map((l) => l.replace(/^[a-z]+: /, '').replace('[probe] ', '').trim());

  const zaai = !(opt.vers || voortzet);
  if (voortzet) console.log(`verder in profiel ${opt.profiel} (niets gezaaid)`);
  else if (opt.vers) console.log('vers hotel: niets gezaaid');
  await page.goto(zaai ? `${url}?opslag=${base64url(maakOpslag())}` : url, { waitUntil: 'load' });
  if (!await wacht(() => laatste('[probe] klaar'), 90000)) { await foto('0-geen-boot'); await stop('"[probe] klaar" bleef uit (log.txt)'); }
  await foto('1-blad');

  const verder = laatste('[probe] bladknop Kverder=');
  if (verder) {
    const p = midden(verder);
    await page.touchscreen.tap(p.x, p.y);
    await page.waitForTimeout(2000);
  } else {
    console.log('LET OP: geen "Verder spelen"-knop gemeld; het spel begint waar het staat');
  }
  let merk = logs.length;
  await foto(`2-${opt.kamer}`);

  console.log(`kamer ${opt.kamer}, band ${opt.band}`);
  console.log('te tikken: ' + (idsSinds(0, 'knop').join(' ') || 'geen'));
  const chips = idsSinds(0, 'chip');
  if (chips.length) console.log('chips: ' + chips.join(' '));

  if (opt.toon || STAPPEN.length === 0) {
    const m = meldingenSinds(0);
    if (m.length) console.log('meldingen:\n  ' + m.slice(-12).join('\n  '));
    if (!opt.toon) console.log('(geen --doe opgegeven; niets gespeeld)');
    await stop(null);
  }

  // ------------------------------------------------------------- spelen
  let nr = 2;
  for (let si = 0; si < STAPPEN.length; si++) {
    // Een staande telefoon heeft geen rij kamers (2026-12-22): `chip:<kamer>`
    // wordt daar de kaart openen en de kamer op het blad tikken.
    const kamerchip = STAPPEN[si].match(/^chip[:\s]+(?!kaart$)(\S+)$/i);
    if (kamerchip && logs.some((l) => l.includes('[probe] staand=true'))) {
      STAPPEN.splice(si, 1, 'chip:kaart', 'wacht 500', `kamer_${kamerchip[1]}`);
    }
    const stap = STAPPEN[si];
    nr++;
    noteer(`stap: ${stap}`);
    const pauze = stap.match(/^wacht[:\s]+(\d+)$/i);
    if (pauze) {
      await page.waitForTimeout(parseInt(pauze[1], 10));
      console.log(`\nstap ${nr - 2}: wacht ${pauze[1]} ms`);
      await foto(`${nr}-wacht`);
      continue;
    }
    // De browser zelf (W2, 2026-10-09).  `terug`: de terugknop of -veeg van
    // Android, ⬅ van een desktopbrowser.  Het spel moet blijven staan en doen
    // wat ⬅ Terug doet; ui/web.gd meldt `[probe] web terug=<actie>`.
    if (/^terug$/i.test(stap)) {
      await page.goBack({ waitUntil: 'commit', timeout: 4000 }).catch(() => null);
      await page.waitForTimeout(opt.stapWacht);
      const f = await foto(`${nr}-terug`);
      console.log(`\nstap ${nr - 2}: terug (de terugknop van de browser)  →  ${path.basename(f)}`);
      if (!page.url().startsWith(url)) {
        await stop(`stap ${nr - 2} "terug": de browser verliet het spel (nu op ${page.url()})`);
      }
      const stand = await page.evaluate(() => (window.dhWeb ? window.dhWeb.stand() : 'geen dhWeb'));
      console.log('  browser: ' + stand);
      const m = meldingenSinds(merk);
      if (m.length) console.log('  meldingen:\n    ' + m.slice(-8).join('\n    '));
      merk = logs.length;
      continue;
    }
    // `herlaad`: de pagina opnieuw, ZONDER de gezaaide `?opslag=` — wat het
    // spel bewaarde moet uit de opslag van de browser terugkomen (startblad).
    if (/^herlaad$/i.test(stap)) {
      const voor = logs.length;
      await page.goto(url, { waitUntil: 'load' });
      const klaar = await wacht(() => logs.slice(voor).find((l) => l.includes('[probe] klaar')), 90000);
      const f = await foto(`${nr}-herlaad`);
      console.log(`\nstap ${nr - 2}: herlaad zonder gezaaide opslag  →  ${path.basename(f)}`);
      if (!klaar) await stop(`stap ${nr - 2} "herlaad": "[probe] klaar" bleef uit na de herlaad`);
      const m = meldingenSinds(voor).filter((l) => /^(opslag=|hotels=|stand=|web )/.test(l));
      if (m.length) console.log('  meldingen:\n    ' + m.slice(-8).join('\n    '));
      merk = logs.length;
      continue;
    }
    // `draai`: het toestel een kwartslag (breedte en hoogte wisselen; een
    // mobiel profiel krijgt ook de schermstand mee).
    if (/^draai$/i.test(stap)) {
      const vp = page.viewportSize();
      await page.setViewportSize({ width: vp.height, height: vp.width });
      await page.waitForTimeout(opt.stapWacht);
      const f = await foto(`${nr}-draai-${vp.height}x${vp.width}`);
      const canvas = await page.evaluate(() => {
        const c = document.querySelector('canvas');
        const r = c.getBoundingClientRect();
        return `${c.width}x${c.height} (css ${Math.round(r.width)}x${Math.round(r.height)}),`
          + ` venster ${innerWidth}x${innerHeight}, ${screen.orientation ? screen.orientation.type : '?'}`;
      });
      console.log(`\nstap ${nr - 2}: draai naar ${vp.height}x${vp.width}  →  ${path.basename(f)}`);
      console.log('  canvas: ' + canvas);
      const m = meldingenSinds(merk);
      if (m.length) console.log('  meldingen:\n    ' + m.slice(-8).join('\n    '));
      merk = logs.length;
      continue;
    }
    // `veeg chip:<naam> <dx>`: een echte vinger die vanaf die chip dx
    // eenheden opzij veegt (touchStart, tien touchMoves, touchEnd) — de
    // kamerbalk van een staande telefoon is één rij die je moet kunnen vegen
    // (eigenaar 2026-09-24).  Daarna meldt de balk zijn chips opnieuw.
    const veeg = stap.match(/^veeg\s+chip[:\s]+(\S+)\s+(-?\d+)$/i);
    if (veeg) {
      const regel = await wacht(() => laatste(`[probe] chip ${veeg[1]}=`), 8000);
      if (!regel) await stop(`stap ${nr - 2}: chip "${veeg[1]}" wordt niet gemeld`);
      const p0 = midden(regel);
      const dx = +veeg[2];
      const cdp = await page.context().newCDPSession(page);
      const punt = (x) => [{ x: Math.round(x), y: Math.round(p0.y), id: 1 }];
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: punt(p0.x) });
      for (let i = 1; i <= 10; i++) {
        await page.waitForTimeout(16);
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: punt(p0.x + dx * i / 10) });
      }
      await page.waitForTimeout(16);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await page.waitForTimeout(opt.stapWacht);
      const f = await foto(`${nr}-veeg-${veeg[1]}`);
      console.log(`\nstap ${nr - 2}: veeg vanaf chip ${veeg[1]} ${dx}  →  ${path.basename(f)}`);
      const m = meldingenSinds(merk);
      if (m.length) console.log('  meldingen:\n    ' + m.slice(-20).join('\n    '));
      merk = logs.length;
      continue;
    }
    // `rol <dy>`: een vinger veegt midden in beeld omhoog (dy < 0) of omlaag —
    // zo bladert een kind door een lang blad (het plakboek, 2026-12-17).
    // `rol <dy> @fx,fy` begint de veeg op die plek (delen van het beeld), bv. op
    // een knop: een veeg die op een knop begint mag die knop niet indrukken.
    const rol = stap.match(/^rol\s+(-?\d+)(?:\s*@\s*([\d.]+),([\d.]+))?$/i);
    if (rol) {
      const vp = page.viewportSize();
      const x = Math.round(vp.width * (rol[2] != null ? +rol[2] : 0.5));
      const y0 = Math.round(vp.height * (rol[3] != null ? +rol[3] : 0.6));
      const dy = +rol[1];
      const cdp = await page.context().newCDPSession(page);
      const punt = (y) => [{ x, y: Math.round(y), id: 1 }];
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: punt(y0) });
      for (let i = 1; i <= 12; i++) {
        await page.waitForTimeout(16);
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: punt(y0 + dy * i / 12) });
      }
      await page.waitForTimeout(16);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await page.waitForTimeout(opt.stapWacht);
      const f = await foto(`${nr}-rol`);
      console.log(`\nstap ${nr - 2}: rol ${dy}  →  ${path.basename(f)}`);
      merk = logs.length;
      continue;
    }
    const chip = stap.match(/^chip[:\s]+(\S+)$/i);
    // De chroomknoppen bovenin (Munt, Ster, Brieven, Geluid, Prikbord, Avond) melden
    // zich als `[probe] chroomknop <naam>=` en zijn géén hotspot, dus zonder
    // eigen stapsoort was de hele dagcyclus onbespeelbaar (eigenaarsvraag
    // 2026-09-22: "speel de lus, dag na dag").
    const chroom = stap.match(/^chroom[:\s]+(\S+)$/i);
    // `vw:<id>` tikt het VOORWERP van een geleende hotelknop, niet de knop: het
    // bakje of de deuropening zelf (`[probe] vk doel <id>=<voorwerp> knop=…`),
    // zoals een kind op het getekende bakje tikt (eigenaar, 2026-09-25: "wanneer
    // ik op het bakje tik gebeurt er niks").
    const vw = stap.match(/^vw[:\s]+(\S+)$/i);
    // `lift` / `lift:<kamer>`: het liftbordje van de kamer waar je nu bent.  Na
    // elke rit meldt het spel `[probe] kamer_nu=<kamer>` en daarna de knoppen
    // van die kamer; het bordje moet ná die regel gemeld zijn, anders is het
    // nog dat van de vorige verdieping.  Met een kamer erachter tikt de stap
    // daarna die kamer op het liftblad aan (`[probe] bladknop kamer_<id>=`).
    const lift = stap.match(/^lift(?:[:\s]+(\S+))?$/i);
    if (lift) {
      const doel = lift[1] ? lift[1].toLowerCase() : '';
      const zoekLift = () => {
        let i = logs.length - 1;
        while (i >= 0 && !logs[i].includes('[probe] kamer_nu=')) i--;
        if (i < 0) return null;
        const kamer = (logs[i].match(/kamer_nu=(\S+)/) || [])[1];
        const id = `lift_${kamer}`;
        for (let j = logs.length - 1; j > i; j--) {
          if (logs[j].includes(`[probe] knop ${id}=`)) return { id, regel: logs[j] };
        }
        return null;
      };
      const gevonden = await wacht(zoekLift, 8000);
      if (!gevonden) {
        await foto(`${nr}-lift-ONBEKEND`);
        await stop(`stap ${nr - 2} "${stap}": geen lift in deze kamer`
          + ` — wel gemeld sinds de vorige stap: ${idsSinds(merk, 'knop').join(' ') || 'niets'}`);
      }
      const p = midden(gevonden.regel);
      const blad = logs.length;
      await page.touchscreen.tap(p.x, p.y);
      await page.waitForTimeout(opt.stapWacht);
      let f = await foto(`${nr}-${gevonden.id}`);
      console.log(`\nstap ${nr - 2}: tik ${gevonden.id}  →  ${path.basename(f)}`);
      if (doel) {
        const zoekKamer = () => {
          for (let j = logs.length - 1; j >= blad; j--) {
            if (logs[j].includes(`[probe] bladknop kamer_${doel}=`)) return logs[j];
          }
          return null;
        };
        const regel = await wacht(zoekKamer, 8000);
        if (!regel) {
          await foto(`${nr}-lift-${doel}-ONBEKEND`);
          await stop(`stap ${nr - 2} "${stap}": het liftblad meldt geen kamer_${doel}`);
        }
        const q = midden(regel);
        await page.touchscreen.tap(q.x, q.y);
        await page.waitForTimeout(opt.stapWacht);
        f = await foto(`${nr}-lift-${doel}`);
        console.log(`  en op het liftblad: kamer_${doel}  →  ${path.basename(f)}`);
      }
      console.log('  knoppen: ' + (idsSinds(merk, 'knop').join(' ') || 'niets nieuws gemeld'));
      const m = meldingenSinds(merk);
      if (m.length) console.log('  meldingen:\n    ' + m.slice(-8).join('\n    '));
      merk = logs.length;
      continue;
    }
    if (vw) {
      const regel = await wacht(() => laatste(`[probe] vk doel ${vw[1]}=`), 8000);
      if (!regel) {
        await foto(`${nr}-${vw[1]}-ONBEKEND`);
        await stop(`stap ${nr - 2} "vw:${vw[1]}": het spel meldt dat voorwerp niet (vk doel)`);
      }
      const p = midden(regel);
      await page.touchscreen.tap(p.x, p.y);
      await page.waitForTimeout(opt.stapWacht);
      const f = await foto(`${nr}-vw-${vw[1]}`);
      console.log(`\nstap ${nr - 2}: tik het voorwerp van ${vw[1]} (${Math.round(p.x)}, ${Math.round(p.y)})  →  ${path.basename(f)}`);
      const m = meldingenSinds(merk);
      if (m.length) console.log('  meldingen:\n    ' + m.slice(-8).join('\n    '));
      merk = logs.length;
      continue;
    }
    const soort = chip ? 'chip' : (chroom ? 'chroomknop' : 'knop');
    // Een strook meldt zichzelf als één rechthoek (bv. `bd_som_keuzes`), niet
    // als vier knoppen.  Met `id#2/4` tik je het tweede van vier vakjes erin,
    // met `id@0.5,0.8` op een eigen plek (breuk van breedte, hoogte).
    const kaal = chip ? chip[1] : (chroom ? chroom[1] : stap);
    const vak = kaal.match(/^([^#@]+)(?:#(\d+)\/(\d+))?(?:@([\d.]+),([\d.]+))?$/);
    const id = vak ? vak[1] : kaal;
    // Een hotspot meldt zich als `knop <id>=`, een chip als `chip <id>=`; een
    // strook of kaart meldt zich kaal als `<id>=[P: ...]`.  Alle drie mogen.
    // Een spel dat zijn eigen knoppen meldt (de voerkar: `[probe] vk knop karhot=`)
    // mag ook.
    // Een geleend doel (`[probe] vk doel deur_gang_kamer1=<opening> knop=<knop>`)
    // wordt op zijn knop getikt, niet op de opening.
    const doel = () => {
      const r = laatste(`[probe] vk doel ${id}=`);
      const k = r && r.match(/knop=(\[P: [^\]]*\])/);
      return k ? `[probe] ${id}=${k[1]}` : null;
    };
    // De JONGSTE melding wint: een strook die opnieuw opkwam (de kamervraag na
    // een som) meldt zich kaal als `<id>=`, terwijl de `knop <id>=`-regel van
    // de kamerlijst nog de oude rechthoek draagt.
    const jongste = (...regels) => regels.filter(Boolean)
      .sort((a, b) => logs.lastIndexOf(b) - logs.lastIndexOf(a))[0] || null;
    const zoek = () => chip ? laatste(`[probe] ${soort} ${id}=`)
      : (jongste(laatste(`[probe] ${soort} ${id}=`), laatste(`[probe] bladknop ${id}=`),
        laatste(`[probe] ${id}=`), laatste(`[probe] vk knop ${id}=`))
        || doel()
        // a sum card reports itself as `kaart <id>=` (`id@0.5,0.15`: its sentence)
        || laatste(`[probe] kaart ${id}=`));
    const regel = await wacht(zoek, 8000);
    if (!regel) {
      const nu = idsSinds(merk, soort);
      await foto(`${nr}-${id}-ONBEKEND`);
      await stop(`stap ${nr - 2} "${id}" is geen ${soort} die het spel nu meldt` +
        ` — wel gemeld sinds de vorige stap: ${nu.join(' ') || 'niets'}`);
    }
    let p = midden(regel);
    const rh = regel.match(RECHTHOEK);
    if (vak && vak[2] && rh) {            // id#k/n — het k-de van n vakjes
      const k = +vak[2], n = +vak[3];
      // De zijbalk van een liggende telefoon zet de strook in twee rijen van
      // twee (`kolommen=2` op de probe-regel): het k-de vakje in leesvolgorde.
      // De `knop <id>=`-regel van de kamerlijst draagt geen kolommen; dan
      // telt de kale strookregel `<id>=… kolommen=2` (na een herlaad of
      // `Verder spelen` staat de knopregel als laatste, en tikte #4/4 tussen
      // de twee rijen in).
      const vlak = (regel.match(/\[P: [^\]]*\]/) || [''])[0];
      const kol = regel.match(/ kolommen=(\d+)/)
        || (([...logs].reverse().find((l) => l.includes(`[probe] ${id}=${vlak} kolommen=`))
          || '').match(/ kolommen=(\d+)/));
      const c = kol ? Math.max(1, +kol[1]) : n;
      const rijen = Math.ceil(n / c);
      p = { x: +rh[1] + (+rh[3]) * (((k - 1) % c) + 0.5) / Math.min(c, n),
            y: +rh[2] + (+rh[4]) * (Math.floor((k - 1) / c) + 0.5) / rijen };
    } else if (vak && vak[4] && rh) {     // id@x,y — eigen plek in de rechthoek
      p = { x: +rh[1] + (+rh[3]) * +vak[4], y: +rh[2] + (+rh[4]) * +vak[5] };
    }
    await page.touchscreen.tap(p.x, p.y);
    await page.waitForTimeout(opt.stapWacht);
    const f = await foto(`${nr}-${stap.replace(/[^\w.-]/g, '_')}`);
    const nieuw = idsSinds(merk, 'knop');
    const m = meldingenSinds(merk);
    console.log(`\nstap ${nr - 2}: tik ${id}  →  ${path.basename(f)}`);
    console.log('  knoppen: ' + (nieuw.join(' ') || 'niets nieuws gemeld'));
    if (m.length) console.log('  meldingen:\n    ' + m.slice(-8).join('\n    '));
    merk = logs.length;
  }
  await stop(null);
})().catch(async (e) => { console.log('SPEEL FOUT: ' + e.message); process.exit(1); });
