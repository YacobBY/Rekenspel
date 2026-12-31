// SPDX-License-Identifier: GPL-3.0-or-later
// Het oor van het Dierenhotel, de rekendraad: verstaat op het toestel zelf EEN uiting van een kind dat het antwoord van een
// som zegt.  Er gaat geen geluid en geen tekst het toestel af.
//
// De herkenner is Vosk (Kaldi) met het kleine Nederlandse model (Apache-2.0; lib/vosk-kern.js, dat de pagina voor dit
// bestand in dezelfde rekendraad zet, en modellen/vosk-model-small-nl-0.22.zip).  Hij mag alleen TELWOORDEN verstaan: een
// vaste woordenlijst (`LIJST`), voor elke som dezelfde.  Gemeten met kunstmatige stemmen (tools/oor_meet.mjs) leest hij
// losse getallen daarmee veel vaker goed dan een herkenner die alles mag schrijven; de cijfers staan in AGENTS.md "Zeggen".
//
// DE HERKENNER KENT HET ANTWOORD NIET.  Een beurt krijgt alleen een nummer; er is geen bericht waarin een antwoord of iets
// anders van de som past.  (Het oor van Leesspel krijgt de zinnen op het scherm mee: goed voor voorlezen, fataal voor een
// som — een kind dat een ander getal zegt zou als het antwoord verstaan worden.)
//
// Het ophalen met controle en bewaren, en de regel "wanneer is het kind uitgesproken" zijn naar oor/tinyasr-werker.js en
// oor/beurt.js van Leesspel (zelfde eigenaar, GPL-3.0-or-later); bron en licenties: BRON.txt.
//
// Berichten naar hier:   laad {modellen[, rem]}   begin {nr}   geluid {nr, pcm}   einde {nr}   stop
//   (rem: alleen om te meten — doe alsof dit toestel zoveel keer trager rekent)
// Berichten terug:       voortgang {binnen, totaal}   geladen {uitOpslag}   stem {nr}   (het kind praat: een keer per beurt)
//                        uit {nr, uit: 'tekst'|'stil', tekst, voor, zeker, onbekend, reden, rekenMs, audioS}   fout {fout, bij}
//   tekst = de telwoorden die de herkenner aan het slot verstond, met het woord "iets" waar iets anders klonk ("zes iets
//   zeven": een som hardop);  voor = wat er stond vlak voor het slot;  zeker = de laagste zekerheid (0..1) die de herkenner
//   aan een van de telwoorden geeft;  onbekend = er klonk ook iets dat geen telwoord is
//   reden = getal | stem | stil | lang | knop     (zie Beurt)
'use strict';
const HZ = 16000;

// ------------------------------------------------------------------ een beurt: wanneer is het kind uitgesproken?
// Geen browser, geen klok: de tijd is het geluid dat binnenkwam.
/** Zo lang stil na een getal: het kind is klaar.  Korter knipt "zeven ... entwintig" door, langer laat het kind wachten. */
const NA_S = 0.8;
/** Er klonk iets, maar er staat (nog) geen getal: zo lang stil, dan rondt de herkenner af op wat er is. */
const ZOEK_S = 2.2;
/** Niemand zegt iets. */
const STIL_S = 6;
/** Het is nooit stil in de kamer, maar het getal staat er al zo lang onveranderd. */
const LAWAAI_S = 2.5;
/** Langer luistert het oor nooit. */
const MAX_S = 10;

class Beurt {
  constructor(nr) {
    this.nr = nr;
    this.tijd = 0;                 // s geluid tot nu toe
    this.tekst = '';               // de telwoorden tot nu toe
    this.reden = null;
    this.stem = false;             // klonk er al iets
    this._ruis = 0.01;             // een gok: harder dan dit is meteen praten, ook in het eerste stukje
    this._laatst = null;           // het laatste moment (s) met stem; null = nog niets gezegd
    this._sinds = 0;               // sinds wanneer staat deze tekst er
  }

  /** Een stukje geluid (16 kHz). Geeft de reden als de beurt daarmee voorbij is, anders null. */
  geluid(pcm) {
    let som = 0;
    for (let i = 0; i < pcm.length; i++) som += pcm[i] * pcm[i];
    const kracht = pcm.length ? Math.sqrt(som / pcm.length) : 0;
    this.tijd += pcm.length / HZ;
    // De ruis van de kamer is het zachtste van de laatste tijd. Hij kruipt omhoog, zodat een kind dat meteen begint te praten de
    // drempel niet bederft. Echt niets (een microfoon die nog opstart, een ruisfilter) zegt niets over de kamer: vandaar de bodem.
    this._ruis = Math.max(0.0006, Math.min(this._ruis * 1.02, kracht));
    if (kracht > Math.max(0.002, this._ruis * 3.5)) { this._laatst = this.tijd; this.stem = true; }
    return this._kijk();
  }

  /** Wat de herkenner tot nu toe verstond (alleen telwoorden). */
  hoor(tekst) {
    if (tekst !== this.tekst) {
      // Een zacht pratend kind komt soms niet boven de ruis uit, maar de herkenner verstaat het wel: dat telt ook als praten.
      if (tekst.length > this.tekst.length && this._laatst === null) { this._laatst = this.tijd; this.stem = true; }
      this.tekst = tekst; this._sinds = this.tijd;
    }
    return this._kijk();
  }

  _kijk() {
    if (this.reden) return this.reden;
    const t = this.tijd;
    if (this._laatst === null) { if (t >= STIL_S) this.reden = 'stil'; }
    else {
      const stil = t - this._laatst;
      if (this.tekst) { if (stil >= NA_S - 1e-6 || t - this._sinds >= LAWAAI_S) this.reden = 'getal'; }
      else if (stil >= ZOEK_S - 1e-6) this.reden = 'stem';
    }
    if (!this.reden && t >= MAX_S) this.reden = 'lang';
    return this.reden;
  }
}

// ------------------------------------------------------------------ de woordenlijst
// Alles wat de herkenner mag schrijven: de telwoorden waar een Nederlands getal uit bestaat, elk getal van 21 tot en met 99 ook
// als een woord ("zevenentwintig", zo kent het model ze), de honderdtallen als een woord, en "[unk]" voor al het andere.
// Voor elke som dezelfde lijst: het antwoord krijgt niets extra.  Een woord dat het model niet kent slaat Vosk zelf over.
const EEN = ['nul', 'een', 'twee', 'drie', 'vier', 'vijf', 'zes', 'zeven', 'acht', 'negen', 'tien', 'elf', 'twaalf', 'dertien', 'veertien',
  'vijftien', 'zestien', 'zeventien', 'achttien', 'negentien'];
const TIEN = ['twintig', 'dertig', 'veertig', 'vijftig', 'zestig', 'zeventig', 'tachtig', 'negentig'];
const LIJST = (() => {
  const w = [...EEN, 'één', ...TIEN, 'honderd', 'duizend', 'en'];
  for (let e = 1; e <= 9; e++) for (const t of TIEN) w.push(EEN[e] + (EEN[e].endsWith('e') ? 'ën' : 'en') + t);
  for (let h = 2; h <= 9; h++) w.push(EEN[h] + 'honderd');
  w.push('[unk]');
  return JSON.stringify(w);
})();

// ------------------------------------------------------------------ het model, met de vaste versie en de controle erbij
// Grootte en sha256 van wat het oor ophaalt: de zip van alphacephei.com, ongewijzigd (tools/haal_oor.sh haalt dezelfde).
const MODEL = { naam: 'vosk-model-small-nl-0.22.zip', bytes: 40441176, sha: '039811c3b829de64e4f123a9f684a53784005b212a346ac0b899dc7efce2ed0a' };
// De opslag van dit toestel.  Het model gaat nooit door de service worker van het spel (die antwoordt alleen op zijn eigen
// lijst, en Firefox breekt een worker na 30 s af): het komt hier rechtstreeks van het net en wordt hier zelf bewaard.
const KAS = 'dierenhotel-oor';
const slaap = (ms) => new Promise((ok) => { setTimeout(ok, ms); });
async function klopt(bytes, sha) {
  if (!self.crypto || !self.crypto.subtle) return true;
  const h = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
  return [...h].map((b) => b.toString(16).padStart(2, '0')).join('') === sha;
}
// Het model is 40 MB. Zulke stukken zijn weg zodra ze niet meer nodig zijn: de browser ruimt ze anders pas minuten later op, en
// dan zit er op een telefoon tientallen MB te veel in het geheugen.
const laatLos = (bytes) => { try { if (bytes.buffer.transfer) bytes.buffer.transfer(0); } catch (e) { /* dan ruimt de browser hem later op */ } };

// Hoe ver het laden is: bytes die binnenkwamen, van het net of uit de opslag van dit toestel.
let teGaan = 0, binnen = 0, uitOpslag = true, gemeld = 0;
function meldVer() {
  if (Date.now() - gemeld < 80 && binnen < teGaan) return;
  gemeld = Date.now();
  postMessage({ soort: 'voortgang', binnen: Math.max(0, Math.min(binnen, teGaan)), totaal: teGaan });
}
/** Haalt een bestand van het net. Valt de lijn weg, dan gaat hij verder waar hij was. */
async function download(url, bytes, vers) {
  const uit = new Uint8Array(bytes);
  let n = 0, fout;
  for (let keer = 0; keer < 4; keer++) {
    if (keer) await slaap(500 * 3 ** (keer - 1));
    const af = new AbortController();
    let wekker = setTimeout(() => af.abort(), 30000);
    try {
      // 'no-store': het bestand ligt straks in onze eigen opslag; in de http-opslag van de browser erbij zou het er twee keer liggen
      const r = await fetch(url, { signal: af.signal, cache: vers ? 'reload' : 'no-store', headers: n ? { Range: `bytes=${n}-` } : {} });
      if (!r.ok) { const e = new Error(`${url.split('/').pop()}: ${r.status}`); e.vast = r.status === 404; throw e; }
      if (n && r.status !== 206) { binnen -= n; n = 0; }
      const lezer = r.body.getReader();
      for (;;) {
        const { done, value } = await lezer.read();
        clearTimeout(wekker);
        if (done) break;
        wekker = setTimeout(() => af.abort(), 30000);        // een halve minuut niets: opnieuw proberen
        if (n + value.length > bytes) { af.abort(); return uit.subarray(0, n); }      // een ander bestand; dat ziet de controle van haal()
        uit.set(value, n); n += value.length; binnen += value.length;
        meldVer();
      }
      if (n < bytes) throw new Error(`${url.split('/').pop()}: ${n} van ${bytes} bytes`);
      return uit;
    } catch (e) { fout = e; if (e.vast) break; } finally { clearTimeout(wekker); }
  }
  throw fout;
}
/** b = {naam, bytes, sha}: uit de opslag van dit toestel, anders van het net (en dan bewaard). */
async function haal(map, b) {
  const kas = self.caches ? await self.caches.open(KAS).catch(() => null) : null;
  // Op naam en inhoud, niet op adres: een nieuwe versie komt altijd binnen, en een oude ruimt zichzelf op.
  const sleutel = kas ? new URL(`/dierenhotel-oor/${b.naam}?${b.sha}`, new URL(map).origin).href : '';
  const ligt = kas ? await kas.match(sleutel).catch(() => null) : null;
  if (ligt) {
    const bytes = new Uint8Array(await ligt.arrayBuffer());
    if (bytes.length === b.bytes) { binnen += b.bytes; meldVer(); return bytes; }
  }
  uitOpslag = false;
  for (const vers of [false, true]) {
    const bytes = await download(`${map}${b.naam}?${b.sha.slice(0, 12)}`, b.bytes, vers);
    if (bytes.length === b.bytes && await klopt(bytes, b.sha)) {
      if (kas) {
        await kas.put(sleutel, new Response(bytes)).catch(() => {});       // geen plek: dan de volgende keer opnieuw ophalen
        for (const k of await kas.keys()) if (new URL(k.url).pathname === new URL(sleutel).pathname && k.url !== sleutel) kas.delete(k);
      }
      return bytes;
    }
    binnen -= bytes.length;
  }
  throw new Error(`${b.naam} komt beschadigd binnen`);
}

/** Pakt een zip uit in het bestandssysteem van de herkenner (dat in het geheugen staat), zonder de bovenste map. */
async function pakUit(zip, doel) {
  const dv = new DataView(zip.buffer, zip.byteOffset, zip.byteLength), tekst = new TextDecoder();
  let e = zip.length - 22;
  while (e >= 0 && dv.getUint32(e, true) !== 0x06054b50) e--;
  if (e < 0) throw new Error('het model is geen zip');
  const aantal = dv.getUint16(e + 10, true);
  let p = dv.getUint32(e + 16, true), bestanden = 0;
  for (let i = 0; i < aantal; i++) {
    if (dv.getUint32(p, true) !== 0x02014b50) throw new Error('de zip van het model is kapot');
    const manier = dv.getUint16(p + 10, true), in_ = dv.getUint32(p + 20, true), uit = dv.getUint32(p + 24, true);
    const nl = dv.getUint16(p + 28, true), el = dv.getUint16(p + 30, true), cl = dv.getUint16(p + 32, true), kop = dv.getUint32(p + 42, true);
    const naam = tekst.decode(zip.subarray(p + 46, p + 46 + nl));
    p += 46 + nl + el + cl;
    const pad = doel + '/' + naam.split('/').slice(1).join('/');
    if (naam.endsWith('/')) { V.FS.mkdirTree(pad); continue; }
    const begin = kop + 30 + dv.getUint16(kop + 26, true) + dv.getUint16(kop + 28, true), data = zip.subarray(begin, begin + in_);
    let bytes = data;
    if (manier === 8) bytes = new Uint8Array(await new Response(new Response(data).body.pipeThrough(new DecompressionStream('deflate-raw'))).arrayBuffer());
    else if (manier !== 0) throw new Error(`de zip van het model is op een onbekende manier ingepakt (${manier})`);
    if (bytes.length !== uit) throw new Error(`${naam}: ${bytes.length} van ${uit} bytes`);
    V.FS.mkdirTree(pad.slice(0, pad.lastIndexOf('/')));
    V.FS.writeFile(pad, bytes);
    bestanden++;
  }
  return bestanden;
}
function ruimOp(pad) {
  for (const n of V.FS.readdir(pad)) {
    if (n === '.' || n === '..') continue;
    const p = pad + '/' + n;
    if (V.FS.isDir(V.FS.stat(p).mode)) { ruimOp(p); V.FS.rmdir(p); } else V.FS.unlink(p);
  }
}

let V = null, model = null, rem = 1;
/** Alleen om te meten: wacht tot er `rem` keer zoveel tijd voorbij is als het rekenen sinds `t0` kostte. */
function traag(t0) { if (rem > 1) { const tot = t0 + (performance.now() - t0) * rem; while (performance.now() < tot) { /* wachten */ } } }
async function laad(m) {
  rem = Math.max(1, +m.rem || 1);
  if (typeof WebAssembly !== 'object') throw new Error('deze browser is te oud (geen WebAssembly)');
  if (typeof self.DhVosk !== 'function') throw new Error('de rekenkern ontbreekt');
  binnen = 0; uitOpslag = true; teGaan = MODEL.bytes;
  const [zip, v] = await Promise.all([haal(m.modellen, MODEL), self.DhVosk()]);
  V = v;
  V.SetLogLevel(-1);
  V.FS.mkdirTree('/model');
  await pakUit(zip, '/model');
  laatLos(zip);
  model = new V.Model('/model');
  ruimOp('/model');                                // het model staat nu in het geheugen van de herkenner: de bestanden kunnen weg
  binnen = teGaan; meldVer();
  postMessage({ soort: 'geladen', uitOpslag });
}

// ------------------------------------------------------------------ luisteren
let beurt = null, rec = null, buf = 0, bufN = 0, rekenMs = 0, monsters = 0;
let vast = [], los = '';                           // wat de herkenner zelf al afrondde (hij knipt bij een stilte), en wat er nu staat
const ruw = () => [...vast.map((r) => r.text || ''), los].join(' ');
/** Alleen de telwoorden: staat er al een getal? */
const schoon = (t) => String(t || '').replace(/\[unk\]/g, ' ').replace(/\s+/g, ' ').trim();
/** Zoals het spel het krijgt: wat geen telwoord was staat er als het woord "iets" (een keer per plek). */
const metIets = (t) => schoon(String(t || '').replace(/(\[unk\]\s*)+/g, ' iets '));
const tekstNu = () => schoon(ruw());

function weg() {
  if (rec) { try { rec.delete(); } catch (e) { /* al weg */ } rec = null; }
  beurt = null; vast = []; los = '';
}

/** Het slot: wat de herkenner van de hele uiting maakt, en dat is de uitslag. */
function rond(reden) {
  const b = beurt, voor = metIets(ruw()), t = performance.now();
  if (reden !== 'stil') vast.push(JSON.parse(rec.FinalResult()));
  los = '';
  traag(t);
  rekenMs += performance.now() - t;
  const tekst = tekstNu() ? metIets(ruw()) : '', audioS = monsters / HZ;
  let zeker = 1, onbekend = false;
  for (const r of vast) {
    if (/\[unk\]/.test(r.text || '')) onbekend = true;
    for (const w of r.result || []) if (w.word !== '[unk]' && typeof w.conf === 'number') zeker = Math.min(zeker, w.conf);
  }
  const nr = b.nr;
  weg();
  postMessage({ soort: 'uit', nr, uit: tekst ? 'tekst' : 'stil', tekst, voor: tekst ? voor : '', zeker: tekst ? zeker : 0, onbekend, reden, rekenMs: Math.round(rekenMs), audioS });
}

const doe = {
  laad,
  begin(m) {
    if (!model) throw new Error('niet geladen');
    weg();
    beurt = new Beurt(m.nr); rekenMs = 0; monsters = 0;
    // Alleen de vaste woordenlijst.  Hier komt nooit iets van de som (zie boven).
    rec = new V.Recognizer(model, HZ, LIJST);
    rec.SetWords(true);
  },
  geluid(m) {
    const b = beurt, pcm = m.pcm;
    if (!rec || !b || m.nr !== b.nr) return;
    const had = b.stem;
    let reden = b.geluid(pcm);
    const t = performance.now();
    if (bufN < pcm.length) { if (buf) V._free(buf); buf = V._malloc(pcm.length * 4); bufN = pcm.length; }
    // Kaldi rekent met monsters van -32768 tot 32767, de microfoon geeft -1 tot 1
    const heap = V.HEAPF32, van = buf / 4;
    for (let i = 0; i < pcm.length; i++) heap[van + i] = pcm[i] * 32768;
    if (rec.AcceptWaveform(buf, pcm.length)) { vast.push(JSON.parse(rec.Result())); los = ''; }
    else los = JSON.parse(rec.PartialResult()).partial || '';
    traag(t);
    rekenMs += performance.now() - t; monsters += pcm.length;
    reden = b.hoor(tekstNu()) || reden;
    if (b.stem && !had) postMessage({ soort: 'stem', nr: b.nr });
    if (reden) rond(reden);
  },
  einde(m) {
    if (!rec || !beurt || m.nr !== beurt.nr) return;
    rond('knop');
  },
  stop() { weg(); },
};

// Een voor een, en tussendoor kijken of er iets nieuws is: na "stop" of een nieuwe beurt hoeft het oude geluid niet meer.
const rij = [], tik = new MessageChannel();
let bezig = false;
onmessage = ({ data: m }) => {
  if (m.soort === 'stop' || m.soort === 'begin') for (let i = rij.length; i--;) if (rij[i].soort === 'geluid' || rij[i].soort === 'einde') rij.splice(i, 1);
  rij.push(m);
  if (!bezig) { bezig = true; tik.port2.postMessage(0); }
};
tik.port1.onmessage = async () => {
  const m = rij.shift();
  try { if (m) await doe[m.soort](m); }
  catch (e) { postMessage({ soort: 'fout', fout: String((e && e.message) || e), bij: (m && m.soort) || '' }); }
  if (rij.length) tik.port2.postMessage(0); else bezig = false;
};
