#!/usr/bin/env node
// A static server for the web export that gzips and THROTTLES, to act like a
// phone on a slow line:  node tools/traag.js <map> <poort> <bytes per seconde>
// (0 = unthrottled; GEEN_CACHE=1 sends Cache-Control: no-store).  See tools/firefox.js.
const http = require('http'), fs = require('fs'), path = require('path'), zlib = require('zlib');
const map = process.argv[2], poort = +process.argv[3], bps = +process.argv[4];   // bytes per second
const soort = { '.html': 'text/html; charset=utf-8', '.js': 'application/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png', '.json': 'application/json' };
const gz = {};
http.createServer((req, res) => {
  let naam = decodeURIComponent(req.url.split('?')[0]); if (naam.endsWith('/')) naam += 'index.html';
  const pad = path.join(map, naam);
  if (!pad.startsWith(map) || !fs.existsSync(pad)) { res.writeHead(404); res.end(); return; }
  let data = fs.readFileSync(pad);
  const ext = path.extname(pad), kop = { 'Content-Type': soort[ext] || 'application/octet-stream', 'Cache-Control': process.env.GEEN_CACHE ? 'no-store' : 'max-age=600' };
  if (['.wasm', '.pck', '.js', '.html'].includes(ext)) { gz[pad] = gz[pad] || zlib.gzipSync(data); data = gz[pad]; kop['Content-Encoding'] = 'gzip'; }
  kop['Content-Length'] = data.length;
  res.writeHead(200, kop);
  if (!bps || data.length < 200000) { res.end(data); return; }
  let i = 0; const stuk = Math.max(1024, Math.floor(bps / 10));
  const t = setInterval(() => { if (res.destroyed) { clearInterval(t); return; }
    res.write(data.subarray(i, i + stuk)); i += stuk; if (i >= data.length) { clearInterval(t); res.end(); } }, 100);
}).listen(poort, '127.0.0.1', () => console.log('traag op', poort, bps, 'B/s'));
