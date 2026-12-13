# Godot-spec — games F: Pakje doorgeven (`pakje`, muziekkamer)

Geschreven 2026-11-19 bij de bouw (keuze van de eigenaar uit `docs/SPELLEN-ONDERZOEK-2026-11.md`
§A1).  Code: `games/pakje/spel.gd`, `beurt.gd` (de som, de kring, de zinnen; zuiver en statisch),
`modellen.gd` (pakje, open pakje, kussen, vloerpijl), `test_pakje.gd`.  Hergebruikt:
`BandNotenbalk` (`games/band/notenbalk.gd`), de modellen `band_standaard` en `band_xylofoon`
(`art/decor_muziek.gd`), `ui/afleiders.gd` (alleen de tweede kaart van groep 5).  Geen gedeeld
bestand gewijzigd.

**Het idee.**  Delen met rest, als **plek**: P tikken bij N dieren in een kring is k hele rondjes en
r plekken verder (P = k·N + r — de schaalregel letterlijk).  Een kring dus alleen voor
rest-als-plek; getallenlijnen blijven recht (Siegler & Ramani, zie het onderzoek).

## 1. De kamer en de ingang

- Zolang er niet gespeeld wordt ligt er een **pakje op de kussenhoek** (86, 78), hoog 12
  (`rust_pakje_pakje`, `definitie().rust`); de knop `🎁 Pakje` hangt eraan (`hotspot.obj`
  kussenhoek, `hotspot.rust` het pakje).  De rustspullen van `band` staan er dan ook gewoon.
- Vrij vanaf **N ≥ 4** (`unlock`), en alleen als minstens vier gasten een bed hebben (`kan`): de
  strook heeft vier dieren.  Taak `🎁 Geef het pakje door` (prio 5).
- Tijdens het spel (alle rustspullen weg, `Games.start`): de muziekstandaard in de vrije hoek
  rechts (92, 14) met de wolk `🎵 15 tikken`, de xylofoon tegen de achterwand (60, 1), een rond
  kussen per plek (acht kleuren) en **gouden pijlen op de vloer** binnen de kring, met de klok mee.
- De kring: een ellips om (44, 40), rx 30, rz 27 (`Beurt.plek(i, n)`); plek 0 bovenaan het
  scherm, de plekken volgen elkaar **met de klok mee op het scherm**.  Het midden blijft leeg (een
  standaard daar verstopte het bovenste dier — gevonden bij het spelen).

## 2. De beurt

1. Elke gast met een bed (in incheckvolgorde, hooguit 8) loopt naar zijn kussen
   (`ctx.wacht_op`, de "komt eraan"-wolken van het hotel) en gaat zitten (pose `zit`, gezicht naar
   het midden).  Eén dier (de **houder**) heeft het pakje op zijn rug.  Niemand staat op de
   spelbalk: de kring speelt, er valt niet te wisselen (`spelers()` leeg).
2. Als iedereen zit springt het pakje **één keer naar de buurman en terug** (`plop`): zo gaat het.
   De pijlen op de vloer blijven liggen (een kind dat de sprong mist, ziet de richting toch).
3. Kaart `🎁 Wie krijgt het pakje?` (`reken: true`, eigen `keuzes`): vier dieren, elk `🐶 Boef`
   (pictogram per soort + naam), in de volgorde van de beurt.  Geen getallenregel op deze kaart:
   het getal staat op de standaard (op een lage telefoon 740 × 360 maakte de regel de kaart zo hoog
   dat hij het voorste dier verborg).
4. **Groep 5:** na het goede dier een tweede kaart `🎁 Hoeveel rondjes gaat het pakje?` met
   `goed: k` (strook van `ui/afleiders.gd`, regel `🎵 43`).
5. **Fout:** `Ui.misser` op de houder (sip, `🔄 Nog een keer`, strook even op slot), `zacht`,
   `missers + 1`, verder niets.  **Het pakje vliegt niet**: waar het landt zou het antwoord
   verraden.  Dezelfde vraag, dezelfde vier keuzes in dezelfde volgorde.
6. **Goed:** `ja` (bij de dierenkaart ook `ctx.reken_goed()`; de getallenstrook betaalt centraal
   terug), `tel(missers == 0)` één keer per beurt, één ster (`ctx.taak_klaar("pakje")`) — pas na
   de laatste goede vraag.  0,6 s later **speelt de band**: de notenbalk van de band staat groot in
   de vrije ruimte boven of onder de kring, met **één maat per heel rondje (N noten, rood) en één
   maat voor de rest (r noten, blauw)**.  Per tik: een noot licht op, `plop(plek in het rondje)`, het
   pakje springt één dier verder (een boogje over de ruggen); na elk heel rondje `ding`.  Hele
   rondjes gaan vlot (`ROND_S` 1,2 s per rondje, alle rondjes samen hooguit `RONDEN_MAX_S`
   7,2 s — tien rondjes van vier gaan dus sneller), de rest langzaam (0,45 s per tik): daar zit de
   spanning.
7. Het pakje landt; 0,5 s later **pakt het dier het uit**: het open pakje met confetti, deeltjes
   in vijf kleuren, `hoera`, de hele kring juicht (`bouncy`), de balk gloeit, wolk `🥳 Hoera!` en
   de slotkaart `🎉 Vlam pakt het pakje uit!` met regel 2 `38 tikken: 9 rondjes en 2` (groep 3:
   `3 tikken, 3 plekken verder`).  3,6 s later dicht.
   **Het cadeau is het feestje** — geen kledingstuk: de winkels verkopen kleren voor rekengeld, een
   gratis stuk zou dat ondergraven.

## 3. Het rekenen

`Beurt.opzet(n, band, dag, nr, regel)`, zaad `51151 + dag·7919 + N·131 + band·17 + nr·104729` (alleen
`Sommen.Prng` gelezen; `core/sommen.gd` onaangeroerd).  N = de kring (4..8).

**Regel 2 (2026-12-11, `Beurt.REGEL`; audit golf 3: natellen moet langer duren dan rekenen).**
Eerst r (1 .. N−1, een echte plek), dan k zo dat P = k·N + r in het venster van de band valt —
elke N van 4..8 laat dat toe:

| groep | P (tikken) | k (rondjes) | r | voorbeeld | kaarten |
|---|---|---|---|---|---|
| 3 (alleen terugval, `groep3()`) | 2 .. N−1 | 0 | 2 .. N−1 | N 4, 3 tikken → plek 3 | wie |
| 4 (eind groep 4, de vloer) | 21 .. 40 | ≥ 2 (N 4: 5..9, N 8: 2..4) | 1 .. N−1 | dag 1: N 4 `🎵 38` = 9 × 4 + 2, N 5 `🎵 39` = 7 × 5 + 4, N 8 `🎵 36` = 4 × 8 + 4 | wie |
| 5 | 31 .. 70 | 3 .. 10 (≤ 10: de rondjes blijven in de tafels) | 1 .. N−1 | dag 1: N 5 `🎵 54` = 10 × 5 + 4 (rondjes 10), dag 2: N 5 `🎵 43` = 8 × 5 + 3, N 8 `🎵 49` = 6 × 8 + 1 | wie + rondjes |

Groep 5 is nooit makkelijker: zijn venster begint hoger (31 ≥ 21) en reikt verder (tot 70), en
het vraagt ook de rondjes.  **Regel 1** (2026-11-19: groep 4 k 2 of 3, groep 5 k 4, 5 of 6,
rondjes `max` 9) blijft voor een beurt die een oudere save al heeft: zo'n `stand` heeft geen
`regel`, `_normaliseer` maakt er 1 van, en `opzet(..., 1)` geeft dezelfde getallen (R2).

Doel = (houder + P) mod N = (houder + r) mod N.  **Afleiders** (plekken, in deze volgorde, dubbele en
het goede dier vallen weg, tot er drie zijn; `Beurt.afleiders`): de houder als tik 1 geteld
(r − 1), de andere kant op (r terug = N − r), het aantal rondjes als plek (k — rondjes en rest
verwisseld; zo is "de rondjes vergeten" uitgewerkt), één te ver (r + 1), de houder zelf (de rest
vergeten), dan r ± 2, r ± 3.  De volgorde op de strook schudt met het zaad van de beurt.
Tweede kaart groep 5: `goed` k, `min` 1, `max` 12 (regel 1: 9), zaad van de beurt zelf
(`hash + dag·17 + nr·7`).  `liever` (regel 1: [k − 1, k + 1, r]) komt sinds de fix-ronde van
2026-12-13 uit `Beurt.strook_rond` (verify-w2: met k − 1 én k + 1 stond het antwoord bijna altijd
in het midden van drie op een rij): met het zaad van de beurt meestal een RIJ van vier
opeenvolgende getallen met k op plek 0 … 3, één beurt op drie twee PAREN — k met k ± 1 en een
slip met zijn buur: de rest i.p.v. de rondjes (r), delen door één dier meer of minder
(P div (N ± 1)).  Getoetst over N 1..8 × 60 dagen (`test_de_rondjes_zijn_niet_te_raden`): elke
plek 10–45 %, "het middelste van drie op een rij" en "de enige even/oneven" ≤ 35 %.

## 4. Rekenen gaat voor

- **R1:** reken 1 (groep 5: 2), spel 0, ook met een misser (een misser is ook reken).  Zitten,
  de sprong, de band en het uitpakken gaan vanzelf.  `test_rekenaandeel` toetst het met
  `Reken.beurt()` voor groep 3 (N 4), 4 (N 4 en 6) en 5 (N 7 en 8).
- **R2:** niets vóór het goede antwoord (geen ster, geen pakje dat vliegt, geen band).  De beurt
  staat in `ctx.data()["stand"] = {kring: [ids], dag, band, nr, regel, stap: wie|rondjes|speel|af,
  pog, missers, ster}`; de getallen komen bij elke start opnieuw uit `opzet` (met de `regel` van de
  beurt zelf; zonder `regel` = 1).  Een vraag met een misser
  komt **onveranderd** terug na ⬅ Terug, herladen (JSON-floats), `Hotel.morgen()`, een andere
  groep en een gast meer — met dezelfde kring (de nieuwe gast zit pas in de volgende beurt).
  Alleen als een dier uit de kring het hotel verlaat (geen bed meer) kan de vraag niet blijven:
  dan een nieuwe beurt.  Een beurt in `speel` (al goed) speelt na herladen de band opnieuw af.
  Zonder misser: zelfde dag, groep en kring → hervatten; anders nieuw.  Na `af` op dezelfde dag
  → `nr + 1`.
- **R4:** de dierenkaart `reken: true` + `ctx.reken_goed()` bij goed; de rondjeskaart is een
  `goed: n`-strook.

## 5. Kindtekst, letterlijk (`beurt.gd`)

taak "Geef het pakje door" · knop "Pakje" · "Wie krijgt het pakje?" · "Hoeveel rondjes gaat het
pakje?" · wolk standaard "🎵 %d tikken" · slot "%s pakt het pakje uit!" · regel 2 "%d tikken: %d
rondjes en %d" / "%d tikken, %d plekken verder" · wolk "🥳 Hoera!" · wolk "🛏 nog te weinig
gasten".  Pictogrammen 🎁 🎵 🎉 🥳 🛏 en 🐶 🐱 🐰 🦆 🦊 🐷 (allemaal in `fonts/tekens.txt`).  Elke zin
≤ 8 woorden en ≤ 40 tekens mét pictogram (langste: "🎉 Stampertje pakt het pakje uit!", 32).

## 6. Bekend en open

- Met 7–8 dieren is de kring vol: lijven en naambordjes raken elkaar; de pijlen liggen deels
  onder de dieren.  Leesbaar, maar krap (de kamer is 100 × 90).
- Het binnenlopen kost tijd (tot ±10 s van de slaapkamers met de lift); zo werkt elk spel ("pas
  beginnen als het dier er is").
- Op de tablet (1024 × 768), met de kaart in de rekenbalk, waren de mokwolk `🔄 Nog een keer` en de
  grijze strook 0,5–0,9 s na een misser niet te zien in de schermafdruk — bij `band` precies zo.
  Het dier mokt wel.  Centraal (`Ui.misser` / de balk), niet nagezocht.
