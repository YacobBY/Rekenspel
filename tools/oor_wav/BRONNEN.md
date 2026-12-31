# Waar de proefopnames vandaan komen

Twee opnames voor `tools/oor.js` en `tools/speel.js --mic`: de nepmicrofoon van chromium speelt ze af en het echte
oor van het spel (`godot/dierenhotel/web/oor/`) moet ze verstaan.  16 kHz, mono, 16 bit; 0,6 s stil ervoor, 2 s erna.
Er zit geen opname van een mens bij, en nooit een van een kind.

| bestand | wat er gezegd wordt | bron | licentie |
|---|---|---|---|
| `zevenentwintig.wav` | zevenentwintig | computerstem [Piper](https://huggingface.co/rhasspy/piper-voices) `nl_NL-ronnie-medium` | stem CC0 (model card) |
| `vierentwintig.wav` | vierentwintig | dezelfde stem | stem CC0 |

Gemaakt met `tmp/oor/meet/maak_wav.py` (niet in git): de stem zegt het woord, omgerekend naar 16 kHz, met een bodem van
heel zachte ruis zoals een microfoon die geeft.
