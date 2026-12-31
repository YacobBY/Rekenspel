// tools/nep_oor.js — een nep-oor voor de browser van de gereedschappen
// (`speel.js --oor`, `oor.js`).  Het echte oor van het spel draait op het
// toestel zelf (godot/dierenhotel/web/oor/: Vosk met een model van 40 MB en
// de microfoon); headless chromium heeft geen microfoon waar iemand in praat, en
// een gereedschap dat een spel speelt wil geen 40 MB laden en geen stem maken.
// Dit zet vóór het laden van de pagina `window.dhOor` neer — dezelfde aansluiting
// als oor/oor.js — dat "hoort" wat het gereedschap klaarzet.  De deur van de
// pagina (`dhShell.oor` in shell.html) haalt het echte oor dan nooit op.
//
//   await page.addInitScript(require('./nep_oor.js'));
//   await page.evaluate((t) => window.__dhNepOor.zeg(t), 'zevenentwintig|27');
//   ... en dan de tik op de microfoon (of `dhShell.oor.luister()`)
//
// Wat er klaargezet kan worden (één uiting per keer luisteren, in volgorde):
//   'zevenentwintig'      wat de herkenner aan het slot verstond, met zekerheid 1
//                         (het echte oor schrijft alleen telwoorden, en "iets"
//                         waar iets anders klonk; cijfers leest het spel ook)
//   'zevenentwintig|zeventien'   … en na de | wat er vlak daarvoor stond (zijn
//                         eerste indruk); het echte oor geeft nooit meer dan die twee
//   '24@0.6'              een eigen zekerheid achter @ (0..1; onder 0.95 is het
//                         oor niet zeker: dan is een ander getal nooit een misser)
//   'stil'                niemand zegt iets
//   'fout:laden'          een fout met die code (laden, not-allowed, audio-capture,
//                         bezet, microfoon, herkenner)
//   'hang'                het oor antwoordt nooit (alleen `stop()` maakt het vrij)
// Staat er niets klaar, dan is luisteren stilte.  Vóór de uitslag meldt het de
// standen van het echte oor: 'luistert', en bij tekst 'stem'.
//
// `window.__dhNepOor.laad(ms)` laat de eerste keer luisteren eerst `ms` lang
// "laden" (de standen 'laden' met een deel van 0 tot 1), zoals het echte oor de
// eerste keer zijn model ophaalt.
//
// Elke keer luisteren staat als `[probe] nep-oor start …` in de console, elke
// `stop()` die een lopende uiting afbreekt als `[probe] nep-oor afgebroken`.
// `window.__dhNepOor.stand()` geeft {starts, loopt, klaar}.
//
// De functie wordt door playwright als TEKST naar de pagina gestuurd: alles wat
// hij nodig heeft staat erin.
'use strict';

module.exports = function nepOor() {
  const DUUR_MS = 900;      // zo lang "luistert" het voor het antwoordt (een foto ertussen kan)
  const klaar = [];
  let starts = 0;
  let loopt = null;         // {klokken: []}
  let laadMs = 0, geladen = true;
  const laat = (b) => { b.klokken.forEach(clearTimeout); if (loopt === b) loopt = null; };
  window.dhOor = {
    nep: true,
    zet() {},
    geladen: () => geladen,
    laad(voortgang) {
      if (geladen) return Promise.resolve({ uitOpslag: true });
      return new Promise((ok) => {
        const stappen = 10;
        for (let i = 1; i <= stappen; i++) {
          setTimeout(() => {
            if (voortgang) voortgang(i / stappen);
            if (i === stappen) { geladen = true; ok({ uitOpslag: false }); }
          }, laadMs * i / stappen);
        }
      });
    },
    luister({ opStand, opKlaar } = {}) {
      if (loopt) { console.log('[probe] nep-oor afgebroken'); laat(loopt); }
      const b = loopt = { klokken: [] };
      starts++;
      const wat = klaar.length ? klaar.shift() : 'stil';
      console.log(`[probe] nep-oor start nr=${starts} hoort="${wat}"`);
      const na = (ms, fn) => b.klokken.push(setTimeout(() => { if (loopt === b) fn(); }, ms));
      const begin = () => {
        na(20, () => { if (opStand) opStand('luistert'); });
        if (wat === 'hang') return;
        const fout = wat.match(/^fout:(.+)$/);
        if (!fout && wat !== 'stil') na(300, () => { if (opStand) opStand('stem'); });
        na(DUUR_MS, () => {
          laat(b);
          if (wat === 'stil') opKlaar({ soort: 'stil', reden: 'stil' });
          else if (fout) opKlaar({ soort: 'fout', code: fout[1].trim() });
          else {
            const alternatieven = wat.split('|').slice(0, 2).map((a) => {
              const m = a.match(/^(.*)@([\d.]+)$/);
              return { tekst: (m ? m[1] : a).trim(), zeker: m ? +m[2] : 1 };
            });
            if (alternatieven[1]) alternatieven[1].zeker = 0;
            opKlaar({ soort: 'tekst', alternatieven, onbekend: /\biets\b/.test(alternatieven[0].tekst), reden: 'getal' });
          }
        });
      };
      if (geladen) begin();
      else { if (opStand) opStand('laden', 0); this.laad((d) => { if (loopt === b && opStand) opStand('laden', d); }).then(() => { if (loopt === b) begin(); }); }
      return starts;
    },
    stop() {
      if (!loopt) return;
      console.log('[probe] nep-oor afgebroken');
      laat(loopt);
    },
    bezig: () => !!loopt,
  };
  window.__dhNepOor = {
    zeg: (tekst) => { klaar.push(String(tekst)); return klaar.length; },
    laad: (ms) => { laadMs = Math.max(0, +ms || 0); geladen = laadMs === 0; },
    stand: () => ({ starts, loopt: !!loopt, klaar: klaar.slice() }),
  };
};
