#!/usr/bin/env node
// tools/oor_firefox.js — het oor van het spel (godot/dierenhotel/web/oor/) in de ECHTE Firefox (geckodriver, WebDriver,
// zoals tools/firefox.js).  De herkenner van de browser, die er tot 2026-12-28 achter zat, bestond in Firefox niet; het
// oor op het toestel moet er wel werken.  Het spel zelf hoeft niet te starten (headless Firefox heeft hier geen WebGL 2):
// de deur `window.dhShell.oor` staat in de pagina.
//
//   node tools/serve.sh &            # of een andere server op de export
//   node tools/oor_firefox.js http://127.0.0.1:8642/index.html
//   DOOS=rkn-oor tools/amd.sh 'node tools/oor_firefox.js'          # serveert build/web zelf
//
// Wat het nagaat: `kan()` is ja; `bereid()` haalt de rekenkern en het model op, pakt de zip uit en laadt het model
// ("geladen"); en `luister()` opent de microfoon (de nepmicrofoon van Firefox: een pieptoon, geen stem), het geluid komt
// op het tempo van Firefox binnen en wordt omgerekend, en er komt precies een uitkomst — stilte of een (onzinnig) getal,
// nooit een fout.  Een echte stem in Firefox kan alleen een mens proberen.
// De laatste regel is "FIREFOX OK" of "FIREFOX FOUT: n".
'use strict';
const { spawn } = require('child_process');
const http = require('http'), fs = require('fs'), path = require('path');
const BUILD = path.join(__dirname, '..', 'godot', 'dierenhotel', 'build', 'web');
const poort = 4455 + Math.floor(Math.random() * 200);
let fouten = 0;
const keur = (waar, wat, anders) => { if (waar) console.log('ok    ' + wat); else { fouten++; console.log('FOUT  ' + wat + (anders ? ' — ' + anders : '')); } };
(async () => {
  let url = process.argv[2], srv = null;
  if (!url) {
    srv = http.createServer((req, res) => {
      const f = path.join(BUILD, decodeURIComponent(new URL(req.url, 'http://x').pathname).replace(/^\/$/, '/index.html'));
      if (!f.startsWith(BUILD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); res.end(); return; }
      res.writeHead(200, { 'Content-Type': f.endsWith('.html') ? 'text/html' : f.endsWith('.js') ? 'text/javascript' : f.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream', 'Cache-Control': 'no-store' });
      fs.createReadStream(f).pipe(res);
    });
    await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
    url = `http://127.0.0.1:${srv.address().port}/index.html`;
  }
  const gd = spawn('geckodriver', ['--port', String(poort)], { stdio: 'ignore' });
  const api = async (m, pad, body) => (await (await fetch(`http://127.0.0.1:${poort}${pad}`, { method: m, headers: { 'content-type': 'application/json' }, body: body ? JSON.stringify(body) : undefined })).json()).value;
  await new Promise((r) => setTimeout(r, 1500));
  let sid = null;
  try {
    const s = await api('POST', '/session', { capabilities: { alwaysMatch: { pageLoadStrategy: 'none', timeouts: { script: 30000 },
      'moz:firefoxOptions': { args: ['-headless'], prefs: { 'media.navigator.streams.fake': true, 'media.navigator.permission.disabled': true } } } } });
    sid = s.sessionId;
    if (!sid) { console.log('FIREFOX FOUT: geen sessie: ' + JSON.stringify(s).slice(0, 300)); process.exitCode = 1; return; }
    const js = (script) => api('POST', `/session/${sid}/execute/sync`, { script, args: [] });
    const wacht = async (script, s) => { for (let i = 0; i < s * 2; i++) { const r = await js(script); if (r) return r; await new Promise((ok) => setTimeout(ok, 500)); } return null; };
    await api('POST', `/session/${sid}/url`, { url });
    const deur = await wacht('return !!(window.dhShell && window.dhShell.oor && window.dhShell.oor.luister) && navigator.userAgent;', 30);
    console.log('info  ' + deur);
    keur(!!deur && /Firefox/.test(deur), 'de pagina staat er in Firefox, met de deur dhShell.oor');
    keur(await js('return window.dhShell.oor.kan();') === true, 'dhShell.oor.kan() is ja: Firefox kan het oor draaien');
    const t0 = Date.now();
    await js('window.dhShell.oor.bereid(); return 1;');
    const geladen = await wacht('return window.dhShell.oor.stand().geladen;', 180);
    keur(geladen === true, `bereid(): de rekenkern en het model zijn opgehaald, uitgepakt en geladen (${((Date.now() - t0) / 1000).toFixed(1)} s)`);
    // een echte tik op de pagina, zoals het kind op de microfoon tikt: zonder die tik laat Firefox geen geluid lopen
    await api('POST', `/session/${sid}/actions`, { actions: [{ type: 'pointer', id: 'vinger', parameters: { pointerType: 'mouse' },
      actions: [{ type: 'pointerMove', duration: 0, x: 40, y: 40 }, { type: 'pointerDown', button: 0 }, { type: 'pointerUp', button: 0 }] }] });
    await js('window.dhShell.oor.haal(); window.__nr = window.dhShell.oor.luister(); return 1;');
    const uit = await wacht('const r = JSON.parse(window.dhShell.oor.haal()); if (r.length) window.__uit = (window.__uit || []).concat(r); return window.__uit ? JSON.stringify(window.__uit) : null;', 40);
    console.log('info  uitkomst: ' + uit);
    const lijst = uit ? JSON.parse(uit) : [];
    keur(lijst.length === 1 && (lijst[0].soort === 'stil' || lijst[0].soort === 'tekst'),
      'luister(): de microfoon ging open, het geluid kwam binnen op het tempo van Firefox, en er kwam één uitkomst (stilte of telwoorden, geen fout)', uit || 'niets binnen 40 s');
    const tempo = await js('return window.dhOor ? window.dhOor.tempo : 0;');
    console.log(`info  de microfoon van Firefox gaf ${tempo} Hz` + (tempo && tempo !== 16000 ? ' (omgerekend naar 16000)' : ''));
    keur(await js('return window.dhShell.oor.stand().bezig;') === false, 'en daarna luistert het niet meer');
  } catch (e) { fouten++; console.log('FOUT  ' + e.message); } finally {
    if (sid) await api('DELETE', `/session/${sid}`).catch(() => {});
    gd.kill(); if (srv) srv.close();
  }
  console.log(fouten ? `FIREFOX FOUT: ${fouten}` : 'FIREFOX OK');
  process.exit(fouten ? 1 : 0);
})();
