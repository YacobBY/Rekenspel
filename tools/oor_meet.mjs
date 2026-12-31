#!/usr/bin/env node
// SPDX-License-Identifier: GPL-3.0-or-later
// tools/oor_meet.mjs — laat het OOR van het spel (godot/dierenhotel/web/oor/: lib/vosk-kern.js + oor-werker.js, de echte
// rekendraad, onveranderd) opnames verstaan zoals het spel dat doet: het geluid komt in stukjes van een tiende seconde, de
// draad beslist zelf wanneer het kind is uitgesproken en rondt af.  Zonder browser: de draad draait hier in node, met een
// eigen kleine server voor het model (eerst tools/haal_oor.sh).  Er gaat niets over het antwoord naar de draad: dat kan
// ook niet.
//
//   ls tmp/oor/wav/*.f32 | node tools/oor_meet.mjs > uit.jsonl
//
// Invoer: paden van stdin, een per regel: 16 kHz mono float32 zonder kop (tmp/oor/meet/maak.py maakt ze van kunstmatige
// stemmen).  Uitvoer: per pad een regel JSON {id, uit, tekst, voor, zeker, onbekend, reden, naS, audioS, rekenMs}
//   tekst = wat de herkenner aan het slot verstond, voor = zijn indruk vlak daarvoor, zeker = zijn laagste zekerheid over een
//   woord, onbekend = er klonk ook iets dat geen telwoord is, reden = waarom de beurt eindigde,
//   naS = tellen geluid tussen het eind van de opname en de uitslag (wat het kind wacht, zonder het rekenen),
//   rekenMs = echt rekenwerk van de draad op deze machine (een draad).
// Het oordeel (goed, mis, niet verstaan) velt het spel: `Getalwoord` en `Zegregel`; godot/dierenhotel/tools/oor_keur.gd legt
// deze uitvoer daar doorheen.
import fs from 'node:fs'; import http from 'node:http'; import path from 'node:path'; import vm from 'node:vm'; import readline from 'node:readline';

const HIER = path.dirname(new URL(import.meta.url).pathname), OOR = path.join(HIER, '..', 'godot', 'dierenhotel', 'web', 'oor');
const opt = { voor: 0.4, vloer: 0.0005 };
const argv = process.argv.slice(2);
for (let i = 0; i < argv.length; i += 2) {
  const k = argv[i].replace(/^--/, '');
  if (!(k in opt)) { console.error(`onbekend: ${argv[i]}`); process.exit(2); }
  opt[k] = Number(argv[i + 1]);
}

const srv = http.createServer((req, res) => {
  const f = path.join(OOR, decodeURIComponent(new URL(req.url, 'http://x').pathname));
  if (!f.startsWith(OOR) || !fs.existsSync(f)) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': 'application/octet-stream' });
  fs.createReadStream(f).pipe(res);
});
await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
const basis = `http://127.0.0.1:${srv.address().port}/`;

// De draad, zoals de browser hem draait: dezelfde tekst (de rekenkern en daarachter oor-werker.js), met `postMessage` naar
// ons en `onmessage` van ons.  De rekenkern (emscripten) wil weten dat hij in een rekendraad zit: vandaar `importScripts`.
const wacht = [], los = [];
const post = (m) => { const w = wacht.shift(); if (w) w(m); else los.push(m); };
const volgende = () => new Promise((ok) => { if (los.length) ok(los.shift()); else wacht.push(ok); });
globalThis.self = globalThis;
globalThis.postMessage = post;
globalThis.onmessage = null;
globalThis.importScripts = () => { throw new Error('geen importScripts in de meting'); };
globalThis.location = { href: basis + 'oor-werker.js', origin: basis.slice(0, -1) };
vm.runInThisContext(fs.readFileSync(path.join(OOR, 'lib', 'vosk-kern.js'), 'utf8') + '\n' + fs.readFileSync(path.join(OOR, 'oor-werker.js'), 'utf8'), { filename: 'oor-werker.js' });
const stuur = (m) => globalThis.onmessage({ data: m });
const echt = () => performance.now();

stuur({ soort: 'laad', modellen: basis + 'modellen/' });
for (;;) {
  const m = await volgende();
  if (m.soort === 'fout') { console.error('het oor laadt niet: ' + m.fout); process.exit(1); }
  if (m.soort === 'geladen') { console.error('geladen'); break; }
}

// Een microfoon is nooit helemaal stil: een bodem van heel zachte ruis onder alles (vast zaad, dus herhaalbaar).
let zaad = 12345;
const ruis = () => { zaad = (zaad * 1103515245 + 12345) & 0x7fffffff; return (zaad / 0x3fffffff - 1) * opt.vloer * 1.7; };
let nr = 0, somReken = 0, somGeluid = 0;
for await (const regel of readline.createInterface({ input: process.stdin })) {
  const pad = regel.trim();
  if (!pad) continue;
  const b = fs.readFileSync(pad), a = new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + (b.length & ~3)));
  const voor = Math.round(opt.voor * 16000), eindOpname = (voor + a.length) / 16000;
  stuur({ soort: 'begin', nr: ++nr });
  let uit = null, i = 0, reken = 0;
  while (!uit) {
    const pcm = new Float32Array(1600);
    for (let k = 0; k < 1600; k++) { const p = i + k - voor; pcm[k] = (p >= 0 && p < a.length ? a[p] : 0) + ruis(); }
    i += 1600;
    const t = echt();
    stuur({ soort: 'geluid', nr, pcm });
    // de draad werkt zijn rij af in een volgende beurt van de lus: wacht tot hij leeg is
    await new Promise((ok) => setImmediate(ok));
    await new Promise((ok) => setImmediate(ok));
    reken += echt() - t;
    while (los.length) { const m = los.shift(); if (m.soort === 'uit' && m.nr === nr) uit = m; else if (m.soort === 'fout') { console.error('fout: ' + m.fout); process.exit(1); } }
    if (i > 16000 * 30) { uit = { uit: 'hangt', tekst: '', voor: '', reden: 'hangt', audioS: i / 16000 }; stuur({ soort: 'stop' }); }
  }
  somReken += reken; somGeluid += uit.audioS;
  process.stdout.write(JSON.stringify({ id: path.basename(pad).replace(/\.f32$/, ''), uit: uit.uit, tekst: uit.tekst, voor: uit.voor, zeker: uit.zeker ?? 0, onbekend: !!uit.onbekend, reden: uit.reden,
    naS: +(uit.audioS - eindOpname).toFixed(2), audioS: +uit.audioS.toFixed(2), rekenMs: Math.round(reken) }) + '\n');
}
console.error(`${nr} uitingen, ${somGeluid.toFixed(0)} s geluid, ${(somReken / 1000).toFixed(0)} s rekenen op een draad = ${(somReken / 1000 / Math.max(1, somGeluid)).toFixed(2)} s per s geluid`);
process.exit(0);
