#!/usr/bin/env python3
"""Pack the web export into ONE html file that runs from file:// (offline, on a phone).

    python3 tools/los_html.py [build/web dir] [out.html]

The wasm and the pck go in gzipped + base64 and are unpacked in the browser
(DecompressionStream); a fetch() wrapper hands them to Godot's loader, the two
audio worklets data: URLs (a Blob URL is refused on file://), the icons data URIs.  No service worker, no
manifest.  Run tools/export.sh first.
"""
import base64, gzip, json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
web = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "godot/dierenhotel/build/web"
uit = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "tmp/dierenhotel-offline.html"

def b64(p, zip_=False):
    data = (web / p).read_bytes()
    if zip_:
        data = gzip.compress(data, 9)
    return base64.b64encode(data).decode("ascii")

html = (web / "index.html").read_text(encoding="utf-8")
js = (web / "index.js").read_text(encoding="utf-8")
assert "</script" not in js

icoon = "data:image/png;base64," + b64("index.icon.png")
appel = "data:image/png;base64," + b64("index.apple-touch-icon.png")

html = html.replace('href="index.icon.png"', 'href="%s"' % icoon)
html = html.replace('href="index.apple-touch-icon.png"', 'href="%s"' % appel)
html = re.sub(r'<link rel="manifest"[^>]*>\n?', "", html)
html = html.replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""')
html = html.replace("GODOT_CONFIG['executable'] + '.apple-touch-icon.png'", "'%s'" % appel)
# file:// or content:// is not always a "secure context"; without threads the
# game does not need one (audio falls back to the script processor).
html = html.replace(
    "var missing = window.Engine.getMissingFeatures({\n\t\tthreads: GODOT_THREADS_ENABLED,\n\t});",
    "var missing = window.Engine.getMissingFeatures({\n\t\tthreads: GODOT_THREADS_ENABLED,\n\t})"
    ".filter(function (m) { return m.indexOf('Secure Context') !== 0; });")
assert "Secure Context') !== 0" in html, "shell changed: feature filter not applied"

lader = """<script type="application/octet-stream" id="dh-wasm">%s</script>
<script type="application/octet-stream" id="dh-pck">%s</script>
<script>
(function () {
	'use strict';
	function bytes(id) {
		var s = document.getElementById(id).textContent.trim();
		document.getElementById(id).textContent = '';
		if (Uint8Array.fromBase64) { return Uint8Array.fromBase64(s); }
		var bin = atob(s), u = new Uint8Array(bin.length);
		for (var i = 0; i < bin.length; i++) { u[i] = bin.charCodeAt(i); }
		return u;
	}
	function uitpakken(id) {
		var ds = new DecompressionStream('gzip');
		return new Response(new Blob([bytes(id)]).stream().pipeThrough(ds)).arrayBuffer();
	}
	var inhoud = {
		'index.wasm': uitpakken('dh-wasm'),
		'index.pck': uitpakken('dh-pck'),
	};
	var soort = { 'index.wasm': 'application/wasm', 'index.pck': 'application/octet-stream' };
	var echteFetch = window.fetch.bind(window);
	window.fetch = function (bron, init) {
		var url = (typeof bron === 'string') ? bron : (bron && bron.url) || '';
		var naam = url.split('?')[0].split('/').pop();
		if (inhoud[naam]) {
			return inhoud[naam].then(function (buf) {
				return new Response(buf.slice(0), { status: 200, headers: {
					'Content-Type': soort[naam], 'Content-Length': String(buf.byteLength) } });
			});
		}
		return echteFetch(bron, init);
	};
	var worklets = {
		'index.audio.worklet.js': %s,
		'index.audio.position.worklet.js': %s,
	};
	if (window.AudioWorklet && AudioWorklet.prototype.addModule) {
		var echtAdd = AudioWorklet.prototype.addModule;
		AudioWorklet.prototype.addModule = function (url, o) {
			var naam = String(url).split('?')[0].split('/').pop();
			if (worklets[naam]) {
				url = 'data:text/javascript;base64,' + btoa(unescape(encodeURIComponent(worklets[naam])));
			}
			return echtAdd.call(this, url, o);
		};
	}
}());
</script>
<script>
%s
</script>""" % (
    b64("index.wasm", True),
    b64("index.pck", True),
    json.dumps((web / "index.audio.worklet.js").read_text()),
    json.dumps((web / "index.audio.position.worklet.js").read_text()),
    js,
)

oud = '<script src="index.js"></script>'
assert html.count(oud) == 1
html = html.replace(oud, lader)
uit.parent.mkdir(parents=True, exist_ok=True)
uit.write_text(html, encoding="utf-8")
print("%s  %.1f MB" % (uit, uit.stat().st_size / 1e6))
