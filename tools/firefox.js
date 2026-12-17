#!/usr/bin/env node
// Load a page of the web export in the REAL Firefox (geckodriver, WebDriver —
// no selenium, no Playwright build) and report whether the game started or the
// shell shows "Het hotel laadt niet".  Headless Firefox has no WebGL 2 here, so
// run it on a virtual display:
//
//   node tools/traag.js "$PWD/godot/dierenhotel/build/web" 8733 250000 &     # 250 kB/s
//   GEEN_CACHE=1 … (the server sends no-store)   FF_WIS=1 … (wipe .wasm/.pck from the cache after each round)
//   FF_KOP=1 xvfb-run -a -s "-screen 0 1280x800x24" node tools/firefox.js http://127.0.0.1:8733/index.html 150 2
//
// Arguments: url, seconds to wait per round, extra reloads.  This is how the
// 30 s service-worker cut of 2026-12-17 ("Error in input stream") was reproduced.
const { spawn } = require('child_process');
const url = process.argv[2], wachtS = +(process.argv[3] || 60), herlaad = +(process.argv[4] || 0);
const poort = 4455 + Math.floor(Math.random() * 200);
(async () => {
  const gd = spawn("geckodriver", ["--port", String(poort)], { stdio: "ignore" }); console.log("driver", poort);
  const api = async (m, pad, body) => {
    const r = await fetch(`http://127.0.0.1:${poort}${pad}`, { method: m, headers: { 'content-type': 'application/json' }, body: body ? JSON.stringify(body) : undefined });
    return (await r.json()).value;
  };
  await new Promise(r => setTimeout(r, 1500));
  let sid = null;
  try {
    const s = await api('POST', '/session', { capabilities: { alwaysMatch: { acceptInsecureCerts: true, pageLoadStrategy: 'none', timeouts: { script: 20000, pageLoad: 60000 },
      'moz:firefoxOptions': { args: process.env.FF_KOP ? [] : ['-headless'], prefs: { 'dom.serviceWorkers.testing.enabled': true, 'webgl.force-enabled': true } } } } });
    sid = s.sessionId;
    if (!sid) { console.log('geen sessie:', JSON.stringify(s).slice(0, 400)); return; }
    const kijk = `const m = document.querySelector('[id^=dh-]'); const t = document.body.innerText || ''; 
      return { titel: document.title, laadt_niet: /laadt niet/.test(t), tekst: t.replace(/\\s+/g,' ').slice(0, 160),
        canvas: !!document.querySelector('canvas'), status: !!document.getElementById('status') };`;
    for (let ronde = 0; ronde <= herlaad; ronde++) {
      await api('POST', `/session/${sid}/url`, { url });
      const t0 = Date.now(); let laatst = null;
      while (Date.now() - t0 < wachtS * 1000) {
        laatst = await api('POST', `/session/${sid}/execute/sync`, { script: kijk, args: [] });
        if (laatst && (laatst.laadt_niet || (laatst.canvas && !laatst.status))) break;
        await new Promise(r => setTimeout(r, 1000));
      }
      console.log(`ronde ${ronde}: ${Math.round((Date.now() - t0) / 1000)} s`, JSON.stringify(laatst));
      const sw = await api('POST', `/session/${sid}/execute/async`, { script: `const klaar = arguments[arguments.length-1];
        (async () => { try { const r = await navigator.serviceWorker.getRegistration(); const k = await caches.keys();
          const inhoud = {}; for (const n of k) { const c = await caches.open(n); inhoud[n] = (await c.keys()).map(q => q.url.split('/').pop()); }
          klaar({ sw: !!r, actief: !!(r && r.active), caches: inhoud }); } catch (e) { klaar(String(e)); } })();`, args: [] });
      console.log('   ', JSON.stringify(sw));
      if (process.env.FF_WIS) {
        const w = await api('POST', `/session/${sid}/execute/async`, { script: `const klaar = arguments[arguments.length-1];
          (async () => { let n = 0; for (const k of await caches.keys()) { const c = await caches.open(k); for (const f of ['index.wasm','index.pck']) if (await c.delete(f)) n++; } klaar(n); })();`, args: [] });
        console.log('    gewist uit de cache:', w);
      }
      await new Promise(r => setTimeout(r, 4000));
    }
  } catch (e) { console.log('FOUT', e.message); }
  finally { if (sid) await api('DELETE', `/session/${sid}`).catch(() => {}); gd.kill(); }
})();
