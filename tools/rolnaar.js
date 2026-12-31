// tools/rolnaar.js — veeg iets in beeld voordat het getikt wordt (2026-12-31).
//
// Met 25 kamers staan niet alle kamers meer op het glas: de toren op de kaart en
// op het liftblad rolt in een venster van zijn eigen (`[probe] toren venster=`), en
// de kamerbalk van een liggend scherm is een rij die rolt (`[probe] kamerbalk
// vak=`).  Een kamer die buiten zijn venster ligt meldt wel zijn plek, maar een
// tik daar raakt iets anders.  Dit veegt als een vinger tot hij in beeld staat;
// na elke veeg meldt het spel alles opnieuw.
//   const rolNaar = require('./rolnaar.js')(page, logs, zoom);
//   const regel = await rolNaar('[probe] bladknop kamer_raketbasis=');
// Geeft de jongste regel terug (in beeld, of waar geen venster gemeld is), null
// als het spel de sleutel niet meldt of het na 16 vegen nog niet lukt.
const RECHT = /\[P: \((-?[\d.]+), (-?[\d.]+)\), S: \((-?[\d.]+), (-?[\d.]+)\)\]/;
module.exports = function metRollen(page, logs, zoom) {
  const laatste = (s) => [...logs].reverse().find((l) => l.includes(s)) || null;
  const recht = (l) => { const m = l && l.match(RECHT); return m ? m.slice(1).map(Number) : null; };
  return async function rolNaar(sleutel) {
    const toren = sleutel.includes('bladknop kamer_');
    const balk = /\[probe\] chip (?!kaart)/.test(sleutel);
    for (let poging = 0; poging < 16; poging++) {
      const regel = laatste(sleutel);
      const r = recht(regel);
      if (!r) return null;
      if (!toren && !balk) return regel;
      const v = recht(laatste(toren ? '[probe] toren venster=' : '[probe] kamerbalk vak='));
      if (!v) return regel;
      // de as waarlangs het venster rolt; de rand: het waas, of de vaste kaartchip
      const kaart = balk ? recht(laatste('[probe] chip kaart=')) : null;
      const as = toren || v[3] > v[2] ? 1 : 0;
      const voor = v[as] + (kaart ? kaart[2 + as] + 2 : 20);
      const na = v[as] + v[2 + as] - (toren ? 20 : 0);
      const midden = r[as] + r[2 + as] / 2;
      if (midden - r[2 + as] / 3 >= voor && midden + r[2 + as] / 3 <= na) return regel;
      const wil = (voor + na) / 2 - midden;
      const dx = Math.sign(wil) * Math.min(Math.abs(wil), (na - voor) * 0.7);
      const punt = [v[0] + v[2] / 2, v[1] + v[3] / 2];
      punt[as] = (voor + na) / 2 - dx / 2;
      const cdp = await page.context().newCDPSession(page);
      const vinger = (d) => { const p = [...punt]; p[as] += d; const z = zoom(); return [{ x: Math.round(p[0] * z), y: Math.round(p[1] * z), id: 1 }]; };
      const begin = logs.length;
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: vinger(0) });
      for (let i = 1; i <= 14; i++) {
        await page.waitForTimeout(16);
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: vinger((dx + Math.sign(dx) * 10) * i / 14) });
      }
      for (let i = 0; i < 6; i++) {            // stilhouden: geen vaart meegeven
        await page.waitForTimeout(30);
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: vinger(dx + Math.sign(dx) * 10) });
      }
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      for (let i = 0; i < 24 && !logs.slice(begin).some((l) => l.includes(sleutel)); i++) await page.waitForTimeout(125);
      if (!logs.slice(begin).some((l) => l.includes(sleutel))) return null;
    }
    return null;
  };
};
