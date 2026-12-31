// SPDX-License-Identifier: GPL-3.0-or-later
// Het oor van het Dierenhotel, de kant van de pagina: de microfoon (16 kHz mono, in stukjes van een tiende seconde) en de
// rekendraad (lib/vosk-kern.js + oor-werker.js) die EEN uiting verstaat.  Alles gebeurt op het toestel; het geluid gaat
// nergens heen.
// De microfoon en het omrekenen zijn naar oor/oor.js, oor/microfoon.js, oor/omreken.js en oor/opname-worklet.js van
// Leesspel (zelfde eigenaar, GPL-3.0-or-later); bron en licenties: BRON.txt.
//
// Een gewoon script (geen module): de pagina (`dhShell.oor` in shell.html) haalt de tekst zelf op, bewaart hem voor zonder
// internet en zet hem neer.  Het zet `window.dhOor`:
//   dhOor.zet({basis, haalTekst})   het adres van de map oor/ (met / erachter) en hoe de pagina een tekst daaruit haalt
//   dhOor.laad(voortgang)        haalt de rekenkern (4 MB) en het model (40 MB), de eerste keer van het net en daarna uit de
//                                opslag van dit toestel -> belofte {uitOpslag}; mag vaker, doet het werk een keer
//   dhOor.geladen()              staat alles klaar?
//   dhOor.luister({opStand, opKlaar}) -> nr     een uiting.  opStand(fase[, deel]): 'laden' (0..1), 'vraagt' (de browser
//                                vraagt of de microfoon mag), 'luistert' (zeg het maar), 'stem' (het kind praat).  opKlaar
//                                precies een keer: {soort: 'tekst', tekst, voor, zeker, onbekend} | {soort: 'stil', reden} |
//                                {soort: 'fout', code}     code = not-allowed | audio-capture | bezet | microfoon | laden |
//                                herkenner | weg
//   dhOor.stop()                 breek af, zonder uitslag
// `luister` krijgt geen tekst en geen getal mee: de herkenner kan het antwoord van de som niet kennen (zie oor-werker.js).
// De microfoon gaat open bij `luister` en dicht bij de uitslag: het oor luistert nooit uit zichzelf.
(function () {
  'use strict';
  const HZ = 16000;

  // ------------------------------------------------------------------ omrekenen naar 16 kHz (Leesspel, oor/omreken.js)
  // Voor browsers en telefoons die de microfoon niet zelf op 16 kHz geven (Firefox, sommige Android-telefoons). Eerst alles
  // boven de 7,5 kHz eruit: anders klapt de s om naar lagere tonen.
  const ggd = (a, b) => (b ? ggd(b, a % b) : a);
  const FASEN = 1024;
  class Omreken {
    constructor(van, naar = HZ) {
      const d = ggd(Math.round(van), naar);
      this.stap = van / naar;
      this.fasen = Math.min(FASEN, naar / d);
      const laag = Math.min(1, naar / van) * 0.94;
      this.half = Math.ceil(16 / laag);
      const n = 2 * this.half;
      this.tabel = Array.from({ length: this.fasen + 1 }, (_, f) => {
        const rij = new Float32Array(n);
        let som = 0;
        for (let k = 0; k < n; k++) {
          const x = k - this.half + 1 - f / this.fasen, u = x / this.half;
          const sinc = x === 0 ? 1 : Math.sin(Math.PI * x * laag) / (Math.PI * x * laag);
          rij[k] = Math.abs(u) >= 1 ? 0 : sinc * (0.42 + 0.5 * Math.cos(Math.PI * u) + 0.08 * Math.cos(2 * Math.PI * u));    // Blackman
          som += rij[k];
        }
        for (let k = 0; k < n; k++) rij[k] /= som;
        return rij;
      });
      this.rest = new Float32Array(this.half - 1);
      this.plek = this.half - 1;
    }

    voed(stuk) {
      const x = new Float32Array(this.rest.length + stuk.length);
      x.set(this.rest); x.set(stuk, this.rest.length);
      const uit = [], n = 2 * this.half;
      let p = this.plek;
      for (;;) {
        const i = Math.floor(p), f = Math.round((p - i) * this.fasen);
        const a = i - this.half + 1;
        if (a + n > x.length) break;
        const rij = this.tabel[f];
        let som = 0;
        for (let k = 0; k < n; k++) som += x[a + k] * rij[k];
        uit.push(som);
        p += this.stap;
      }
      const weg = Math.min(x.length, Math.floor(p) - this.half + 1);
      this.rest = x.slice(weg);
      this.plek = p - weg;
      return Float32Array.from(uit);
    }
  }

  // ------------------------------------------------------------------ de microfoon (Leesspel, oor/microfoon.js en opname-worklet.js)
  // Geeft het geluid van de microfoon door aan de pagina, in stukjes van een tiende seconde, op het tempo van de AudioContext.
  const WORKLET = `class Opname extends AudioWorkletProcessor {
  constructor() { super(); this.buf = new Float32Array(Math.round(sampleRate / 10)); this.n = 0; }
  process(inputs) {
    const kanaal = inputs[0] && inputs[0][0];
    if (!kanaal) return true;
    for (let i = 0; i < kanaal.length;) {
      const k = Math.min(kanaal.length - i, this.buf.length - this.n);
      this.buf.set(kanaal.subarray(i, i + k), this.n);
      this.n += k; i += k;
      if (this.n === this.buf.length) {
        this.port.postMessage(this.buf, [this.buf.buffer]);
        this.buf = new Float32Array(Math.round(sampleRate / 10));
        this.n = 0;
      }
    }
    return true;
  }
}
registerProcessor('opname', Opname);`;
  // De pagina houdt elke AudioContext van het spel bij om het geluid te laten slapen (shell.html); die van de microfoon hoort
  // daar niet bij, anders slaapt het oor mee.  Vandaar de echte bouwer, niet de omgebouwde `window.AudioContext`.
  const Ctx = (window.AudioContext && window.AudioContext.prototype && window.AudioContext.prototype.constructor) || window.AudioContext || window.webkitAudioContext;
  const WENS = { audio: { channelCount: 1, echoCancellation: false, noiseSuppression: false, autoGainControl: true } };
  class MicrofoonFout extends Error {
    /** @param {'geweigerd'|'geen microfoon'|'bezet'|'kan niet'} soort */
    constructor(soort, e) {
      super((e && e.message) || String(e || soort));
      this.name = (e && e.name) || 'MicrofoonFout';
      this.soort = soort;
    }
  }
  const SOORT = { NotAllowedError: 'geweigerd', SecurityError: 'geweigerd', NotFoundError: 'geen microfoon', OverconstrainedError: 'geen microfoon',
    NotReadableError: 'bezet', AbortError: 'bezet' };
  const LAAT_MS = 250, BEZET_MS = 400;
  const wacht = (ms) => new Promise((ok) => { setTimeout(ok, ms); });

  class Microfoon {
    /** @param {(pcm: Float32Array) => void} opStuk */
    constructor(opStuk) {
      this.opStuk = opStuk;
      this.hz = 0;
      this._ctx = null; this._knoop = null; this._bron = null; this._stroom = null;
      this._opent = null; this._opentVoor = 0;
      this._beurt = 0;
    }

    get weg() { const t = this._stroom && this._stroom.getAudioTracks()[0]; return !t || t.readyState !== 'live'; }
    get bezig() { return !!this._opent; }
    get gedempt() { const t = this._stroom && this._stroom.getAudioTracks()[0]; return !!(t && t.muted); }

    /** Open de microfoon, of zorg dat hij weer loopt. */
    open() {
      if (this._opent && this._opentVoor === this._beurt) return this._opent;
      if (!this._opent && !this.weg) return this.wek();
      const eerder = this._opent, mijn = this._opentVoor = ++this._beurt;
      const p = (eerder ? Promise.race([eerder.catch(() => {}), wacht(LAAT_MS)]) : Promise.resolve()).then(() => this._open(mijn)).finally(() => { if (this._opent === p) this._opent = null; });
      return this._opent = p;
    }

    async _open(mijn) {
      if (mijn !== this._beurt) throw new MicrofoonFout('kan niet', 'de microfoon is alweer gesloten');
      if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) throw new MicrofoonFout('kan niet', 'deze pagina mag de microfoon niet gebruiken (geen https?)');
      let stroom;
      for (let keer = 1; !stroom; keer++) {
        try { stroom = await navigator.mediaDevices.getUserMedia(WENS); }
        catch (e) {
          const soort = SOORT[e && e.name] || 'kan niet';
          if (soort !== 'bezet' || keer > 1 || mijn !== this._beurt) throw new MicrofoonFout(soort, e);
          await wacht(BEZET_MS);
        }
      }
      try {
        if (mijn === this._beurt) await this._sluitAan(stroom);
        if (mijn !== this._beurt) throw new MicrofoonFout('kan niet', 'de microfoon is alweer gesloten');
      } catch (e) {
        stroom.getTracks().forEach((t) => t.stop());
        if (this._stroom === stroom) this._stroom = null;
        throw e instanceof MicrofoonFout ? e : new MicrofoonFout('kan niet', e);
      }
      await this.wek();
    }

    /** De eerste AudioContext die deze microfoon aanneemt. Firefox weigert een ander tempo dan dat van de microfoon. */
    async _sluitAan(stroom) {
      const spoor = stroom.getAudioTracks()[0];
      const eigen = spoor && spoor.getSettings && spoor.getSettings().sampleRate;
      let fout;
      for (const hz of [null, HZ, undefined, eigen]) {      // null = de context die er nog is van de vorige keer
        if (hz === null && !this._ctx) continue;
        try {
          if (hz !== null) await this._maak(hz);
          if (this._bron) this._bron.disconnect();
          this._bron = this._ctx.createMediaStreamSource(stroom);
          this._bron.connect(this._knoop);
          this._stroom = stroom;
          return;
        } catch (e) { fout = e; }
      }
      throw fout;
    }

    async _maak(hz) {
      if (this._ctx) this._ctx.close().catch(() => {});
      this._ctx = this._bron = null;
      const ctx = new Ctx(hz ? { sampleRate: hz } : {});
      const adres = URL.createObjectURL(new Blob([WORKLET], { type: 'text/javascript' }));
      try {
        await ctx.audioWorklet.addModule(adres);
        const knoop = new AudioWorkletNode(ctx, 'opname', { numberOfOutputs: 1, channelCount: 1, channelCountMode: 'explicit' });
        const stil = ctx.createGain();
        stil.gain.value = 0;                       // niets terug naar de luidspreker; zonder uitgang rekent de browser de knoop niet uit
        knoop.connect(stil).connect(ctx.destination);
        const om = ctx.sampleRate === HZ ? null : new Omreken(ctx.sampleRate);
        knoop.port.onmessage = (e) => { if (this._ctx === ctx && !this.weg) this.opStuk(om ? om.voed(e.data) : e.data); };
        this._ctx = ctx; this._knoop = knoop; this.hz = ctx.sampleRate;
      } catch (e) { ctx.close().catch(() => {}); throw e; } finally { URL.revokeObjectURL(adres); }
    }

    /** Zet de AudioContext weer aan als de browser hem heeft opgeschort. Blijft nooit hangen: buiten een tik mag hij soms niet. */
    async wek() {
      const ctx = this._ctx;
      if (ctx && ctx.state !== 'running') await Promise.race([ctx.resume().catch(() => {}), wacht(1500)]);
    }

    /** Laat de microfoon los: het lampje gaat uit. De AudioContext blijft bewaard, dan is de volgende keer openen snel. */
    sluit() {
      this._beurt++;
      if (this._bron) this._bron.disconnect();
      if (this._stroom) this._stroom.getTracks().forEach((t) => t.stop());
      this._bron = this._stroom = null;
      if (this._ctx && this._ctx.state === 'running') this._ctx.suspend().catch(() => {});
    }
  }

  // ------------------------------------------------------------------ het oor
  /** Zo lang mag de grote mens doen over "mag de microfoon?". */
  const VRAAG_MS = 45000;
  /** Zo lang zonder geluid uit een open microfoon: hij doet het niet. */
  const DOOF_MS = 6000;
  /** Langer luistert het oor nooit (de rekendraad rondt zelf af na 10 s geluid); daarna nog zo lang voor het slot. */
  const MAX_MS = 13000, SLOT_MS = 6000;
  const CODE = { geweigerd: 'not-allowed', 'geen microfoon': 'audio-capture', bezet: 'bezet', 'kan niet': 'microfoon' };

  let stel = null;                                 // {basis, haalTekst}
  let werker = null, laden = null, klaar = false, deel = 0;
  let beurt = null, teller = 0;
  const luisteraars = new Set();                   // wie de voortgang van het laden wil horen
  const mic = new Microfoon((pcm) => stukje(pcm));

  function bel(fn, a, b) { try { if (fn) fn(a, b); } catch (e) { console.error(e); } }

  // De rekenkern: groot (4 MB) en altijd dezelfde, dus uit de opslag van dit toestel als hij daar ligt, op naam en inhoud.
  // tools/maak_oor_kern.sh maakt het bestand; tools/export.sh kijkt of deze sha256 nog klopt.
  const KERN = { naam: 'lib/vosk-kern.js', bytes: 4331059, sha: '18aeada9c38ee81f433b1fd7c88c1b7252b62e65cba13e50b024e54d0a96ef46' };
  const KAS = 'dierenhotel-oor';
  // Alleen om te meten (tools/oor.js): `?oorrem=4` laat de rekendraad doen alsof het toestel vier keer zo traag rekent.
  const REM = Math.max(1, Math.min(16, +new URLSearchParams(location.search).get('oorrem') || 1));
  async function klopt(bytes, sha) {
    if (!window.crypto || !crypto.subtle) return true;
    const h = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
    return [...h].map((x) => x.toString(16).padStart(2, '0')).join('') === sha;
  }
  async function haalKern() {
    const kas = window.caches ? await caches.open(KAS).catch(() => null) : null;
    const sleutel = new URL(`/dierenhotel-oor/vosk-kern.js?${KERN.sha}`, location.origin).href;
    const ligt = kas ? await kas.match(sleutel).catch(() => null) : null;
    if (ligt) {
      const bytes = new Uint8Array(await ligt.arrayBuffer());
      if (bytes.length === KERN.bytes) return bytes;
    }
    for (const vers of [false, true]) {
      const r = await fetch(`${stel.basis}${KERN.naam}?${KERN.sha.slice(0, 12)}`, { cache: vers ? 'reload' : 'no-store' });
      if (!r.ok) throw new Error(`${KERN.naam}: ${r.status}`);
      const bytes = new Uint8Array(await r.arrayBuffer());
      if (bytes.length === KERN.bytes && await klopt(bytes, KERN.sha)) {
        if (kas) {
          await kas.put(sleutel, new Response(bytes, { headers: { 'Content-Type': 'text/javascript' } })).catch(() => {});
          for (const k of await kas.keys()) if (new URL(k.url).pathname === new URL(sleutel).pathname && k.url !== sleutel) kas.delete(k);
        }
        return bytes;
      }
    }
    throw new Error(`${KERN.naam} komt beschadigd binnen`);
  }

  function laad(voortgang) {
    if (klaar) return laden;
    if (voortgang) luisteraars.add(voortgang);
    if (laden) { if (voortgang) bel(voortgang, deel); return laden; }
    if (!stel) return Promise.reject(new Error('eerst dhOor.zet()'));
    const mijnLaden = laden = (async () => {
      let adres = null, mijn = null;
      try {
        // de kern en de eigen rekendraad achter elkaar in een rekendraad: een bestand, dus ook zonder internet te starten
        const [kern, draad] = await Promise.all([haalKern(), stel.haalTekst('oor-werker.js')]);
        adres = URL.createObjectURL(new Blob([kern, '\n', draad], { type: 'text/javascript' }));
        mijn = werker = new Worker(adres);
        const uit = await new Promise((ok, mis) => {
          mijn.onerror = (e) => { e.preventDefault(); mis(new Error(e.message || 'de rekendraad start niet')); };
          mijn.onmessage = ({ data: m }) => {
            if (m.soort === 'voortgang') { deel = m.totaal ? 0.97 * m.binnen / m.totaal : 0; luisteraars.forEach((f) => bel(f, deel)); }
            else if (m.soort === 'geladen') ok({ uitOpslag: m.uitOpslag });
            else if (m.soort === 'fout') mis(new Error(m.fout));
          };
          mijn.postMessage({ soort: 'laad', modellen: stel.basis + 'modellen/', rem: REM });
        });
        // geladen: van nu af komen hier de berichten van een beurt binnen
        mijn.onerror = (e) => { e.preventDefault(); stuk(mijn, e.message || 'de rekendraad is gestopt'); };
        mijn.onmessage = ({ data: m }) => {
          if (m.soort === 'fout') { console.warn('oor: ' + m.fout); rond({ soort: 'fout', code: 'herkenner' }); }
          else if (beurt && m.nr === beurt.nr) hoor(m);
        };
        klaar = true; deel = 1;
        luisteraars.forEach((f) => bel(f, 1)); luisteraars.clear();
        return uit;
      } catch (e) {
        if (mijn) mijn.terminate();
        if (werker === mijn) werker = null;
        if (laden === mijnLaden) laden = null;     // de volgende laad() begint opnieuw; wat al binnen was ligt in de opslag
        klaar = false; deel = 0;
        luisteraars.clear();
        throw e;
      } finally { if (adres) URL.revokeObjectURL(adres); }
    })();
    return laden;
  }
  /** De rekendraad is er na het laden mee opgehouden: de volgende laad() begint opnieuw, uit de opslag. */
  function stuk(mijn, fout) {
    if (werker !== mijn) return;
    console.warn('oor: ' + fout);
    mijn.terminate();
    werker = laden = null; klaar = false; deel = 0;
    rond({ soort: 'fout', code: 'herkenner' });
  }

  /** Vraagt de browser nu of de microfoon mag?  Zegt hij dat niet, dan is een halve seconde wachten het antwoord. */
  function alsHijVraagt(vraagt) {
    const p = navigator.permissions && navigator.permissions.query ? navigator.permissions.query({ name: 'microphone' }).then((m) => m.state, () => '') : Promise.resolve('');
    p.then((m) => { if (m === 'prompt') vraagt(); else if (!m) setTimeout(vraagt, 500); });
  }

  function luister({ opStand, opKlaar } = {}) {
    stop();
    const mijn = beurt = { nr: ++teller, opStand, opKlaar, loopt: false, af: false, hoorde: false, laatst: 0, klok: null, slot: null };
    (async () => {
      if (!klaar) bel(opStand, 'laden', deel);
      try { await laad((d) => { if (beurt === mijn && !mijn.loopt) bel(opStand, 'laden', d); }); }
      catch (e) { console.warn('oor laadt niet:', e); if (beurt === mijn) rond({ soort: 'fout', code: 'laden' }); return; }
      if (beurt !== mijn) return;
      let open = false;
      alsHijVraagt(() => { if (beurt === mijn && !open) bel(opStand, 'vraagt'); });
      const teLang = setTimeout(() => { if (beurt === mijn && !open) rond({ soort: 'fout', code: 'microfoon' }); }, VRAAG_MS);
      try { await mic.open(); open = true; }
      catch (e) {
        open = true;
        console.info('[probe] web oor microfoon: ' + ((e && e.name) || '') + ' ' + ((e && e.message) || e));
        if (beurt === mijn) rond({ soort: 'fout', code: CODE[e && e.soort] || 'microfoon' });
        return;
      } finally { clearTimeout(teLang); }
      if (beurt !== mijn) { if (!beurt) mic.sluit(); return; }
      werker.postMessage({ soort: 'begin', nr: mijn.nr });
      mijn.loopt = true; mijn.laatst = performance.now(); mijn.begin = mijn.laatst;
      mijn.klok = setInterval(() => waak(mijn), 500);
    })();
    return mijn.nr;
  }

  /** Een tiende seconde geluid van de microfoon. */
  function stukje(pcm) {
    const n = beurt;
    if (!n || !n.loopt || n.af || document.hidden || mic.gedempt) return;
    n.laatst = performance.now();
    if (!n.hoorde) { n.hoorde = true; bel(n.opStand, 'luistert'); }
    werker.postMessage({ soort: 'geluid', nr: n.nr, pcm }, [pcm.buffer]);
  }

  function hoor(m) {
    const n = beurt;
    if (m.soort === 'stem') { bel(n.opStand, 'stem'); return; }
    if (m.soort !== 'uit') return;
    if (m.uit === 'tekst') rond({ soort: 'tekst', tekst: m.tekst, voor: m.voor, zeker: m.zeker, onbekend: !!m.onbekend, reden: m.reden, rekenMs: m.rekenMs, audioS: m.audioS });
    else rond({ soort: 'stil', reden: m.reden });
  }

  /** Twee keer per seconde: komt er nog geluid, en duurt het niet te lang? */
  function waak(n) {
    if (beurt !== n || n.af) return;
    const nu = performance.now();
    // er hoort tien keer per seconde geluid te komen: blijft dat weg, dan eerst de AudioContext wekken (de browser kan hem
    // hebben opgeschort), en pas daarna opgeven
    if (nu - n.laatst > 2000 && !n.gewekt) { n.gewekt = true; mic.wek(); }
    if (nu - n.laatst > DOOF_MS) { rond({ soort: 'fout', code: 'microfoon' }); return; }
    if (nu - n.begin > MAX_MS) {
      n.af = true;
      werker.postMessage({ soort: 'einde', nr: n.nr });
      n.slot = setTimeout(() => { if (beurt === n) rond({ soort: 'stil', reden: 'slot' }); }, SLOT_MS);
    }
  }

  function los(n) {
    clearInterval(n.klok); clearTimeout(n.slot);
    if (werker) werker.postMessage({ soort: 'stop' });
    mic.sluit();
  }

  function rond(uit) {
    const n = beurt;
    if (!n) return;
    beurt = null;
    los(n);
    bel(n.opKlaar, uit);
  }

  function stop() {
    const n = beurt;
    if (!n) return;
    beurt = null;
    los(n);
  }

  // De app gaat naar de achtergrond: het lampje van de microfoon gaat uit, en deze uiting telt niet.
  document.addEventListener('visibilitychange', () => { if (document.hidden && beurt) rond({ soort: 'fout', code: 'weg' }); });

  window.dhOor = {
    zet(o) { stel = o; },
    laad,
    geladen: () => klaar,
    luister,
    stop,
    bezig: () => !!beurt,
    /** Het tempo waarop de browser de microfoon geeft; 16000 = hij rekent zelf om. */
    get tempo() { return mic.hz; },
  };
}());
