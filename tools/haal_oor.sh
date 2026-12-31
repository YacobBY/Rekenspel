#!/usr/bin/env bash
# tools/haal_oor.sh — haalt het Nederlandse spraakmodel voor het oor van het spel ("Zeggen": godot/dierenhotel/web/oor/)
# op, op een vaste versie en met controle, naar godot/dierenhotel/web/oor/modellen/ (40 MB, niet in git).  Staat het er al
# goed, dan gebeurt er niets.  tools/export.sh roept dit aan.
#
#   vosk-model-small-nl-0.22.zip   https://alphacephei.com/vosk/models  (Apache-2.0; zie oor/BRON.txt)
#
# Het bestand gaat ONGEWIJZIGD mee met de export: het oor pakt de zip zelf uit op het toestel en controleert dezelfde sha256
# (`MODEL` in oor/oor-werker.js).  Een andere versie = hier en daar het getal veranderen.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../godot/dierenhotel/web/oor"; mkdir -p modellen
NAAM=vosk-model-small-nl-0.22.zip
SHA=039811c3b829de64e4f123a9f684a53784005b212a346ac0b899dc7efce2ed0a
VAN="${DH_OOR_MODEL_URL:-https://alphacephei.com/vosk/models/$NAAM}"
goed() { echo "$SHA  $1" | sha256sum -c --status 2>/dev/null; }
goed "modellen/$NAAM" && exit 0
echo "ophalen: $NAAM"
curl -fL --retry 3 --no-progress-meter -o "modellen/$NAAM.deel" "$VAN"
goed "modellen/$NAAM.deel" || { rm -f "modellen/$NAAM.deel"; echo "FOUT: $NAAM heeft niet de verwachte inhoud" >&2; exit 1; }
mv "modellen/$NAAM.deel" "modellen/$NAAM"
