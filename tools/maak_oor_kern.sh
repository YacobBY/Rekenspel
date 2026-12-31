#!/usr/bin/env bash
# tools/maak_oor_kern.sh — maakt godot/dierenhotel/web/oor/lib/vosk-kern.js opnieuw: de rekenkern van het oor van het spel.
# Alleen nodig bij een andere versie; het gemaakte bestand staat in git.
#
# De kern is de WebAssembly-bouw van Vosk (Kaldi) uit het npm-pakket vosk-browser 0.0.8 (Ciaran O'Reilly, Apache-2.0,
# https://github.com/ccoreilly/vosk-browser), ongewijzigd op EEN regel na.  Dat pakket is een bestand, vosk.js, met daarin als
# base64 de tekst van zijn rekendraad, en daarin de wasm.  Wij nemen de tekst van die rekendraad en vervangen de regel die
# zijn eigen berichtenafhandeling start (`new RecognizerWorker();`) door een die alleen de lader vrijgeeft
# (`self.DhVosk = LoadVosk;`): het ophalen en bewaren van het model, de voortgang, de controle en wanneer een uiting
# voorbij is doet het oor zelf (oor/oor-werker.js).  De pagina zet de kern en oor-werker.js achter elkaar in een rekendraad.
#
#   tools/maak_oor_kern.sh            maakt het bestand
#   tools/maak_oor_kern.sh --toets    maakt het en vergelijkt: komt er byte voor byte uit wat er staat?
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOEL="$ROOT/godot/dierenhotel/web/oor/lib/vosk-kern.js"
PAKKET=https://registry.npmjs.org/vosk-browser/-/vosk-browser-0.0.8.tgz
SHA=fd16fc7e64c935d7a79cf07c8f67d84232b6485376a59144af8a234979a9a4b4
W="$ROOT/tmp/oor/kern"; mkdir -p "$W"
if ! echo "$SHA  $W/vosk-browser.tgz" | sha256sum -c --status 2>/dev/null; then
  curl -fL --retry 3 --no-progress-meter -o "$W/vosk-browser.tgz" "$PAKKET"
  echo "$SHA  $W/vosk-browser.tgz" | sha256sum -c --status || { echo "FOUT: vosk-browser heeft niet de verwachte inhoud" >&2; exit 1; }
fi
tar -xzOf "$W/vosk-browser.tgz" package/dist/vosk.js > "$W/vosk.js"
python3 - "$W/vosk.js" "$W/vosk-kern.js" <<'PY'
import base64, re, sys
bron, doel = sys.argv[1], sys.argv[2]
s = open(bron, encoding="utf-8").read()
m = re.findall(r"createBase64WorkerFactory\('([A-Za-z0-9+/=]{100000,})'", s)
assert len(m) == 1, "de rekendraad staat er niet een keer in"
draad = base64.b64decode(m[0]).decode("utf-8")
START = "    new RecognizerWorker();\n"
assert draad.count(START) == 1, "de startregel staat er niet een keer in"
kern = draad.replace(START, "    self.DhVosk = LoadVosk;\n")
kop = ("// vosk-kern.js — de rekenkern van het oor van Dierenhotel Kwispelsteeg: de WebAssembly-bouw van Vosk (Kaldi).\n"
       "// GEMAAKT door tools/maak_oor_kern.sh uit het npm-pakket vosk-browser 0.0.8 (Apache-2.0, Ciaran O'Reilly,\n"
       "// https://github.com/ccoreilly/vosk-browser): de tekst van zijn rekendraad, met EEN regel veranderd —\n"
       "// `new RecognizerWorker();` is `self.DhVosk = LoadVosk;` geworden.  Niet met de hand wijzigen.\n"
       "// Licenties en bron: BRON.txt in de map erboven.\n")
open(doel, "w", encoding="utf-8").write(kop + kern)
print("vosk-kern.js: %d bytes" % len((kop + kern).encode("utf-8")))
PY
if [ "${1:-}" = --toets ]; then
  cmp -s "$W/vosk-kern.js" "$DOEL" && echo "vosk-kern.js: gelijk aan wat er staat" || { echo "vosk-kern.js: ANDERS dan wat er staat"; exit 1; }
else
  mkdir -p "$(dirname "$DOEL")"; install -m 644 "$W/vosk-kern.js" "$DOEL"; sha256sum "$DOEL"
fi
