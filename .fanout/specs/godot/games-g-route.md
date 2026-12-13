# Godot-spec — games G: De bezorgroute (`route`, postkamer)

Gebouwd 2026-12-11 (golf 3) uit `MINIGAMES-RESEARCH.md` §3 "Bello's schatkaart", als de route
van de postkar.  Domein: **meetkunde — een route lezen en beschrijven** (SLO groep 4 "route
beschrijven", kerndoel 14A/15C) plus **herhaald optellen als keer** (`3 × 3`, een stuk van
2 ▸ 1 ▴ is 3 stappen; tot 2026-12-13 `3 × (2 + 1)`: haakjes zijn groep 6).  Alleen
RELATIEVE pijlen: letter-cijfercoördinaten zijn SLO groep 7 en komen er niet in.
Code: `games/route/beurt.gd` (`RouteBeurt`), `spel.gd`, `modellen.gd`, `kaart.gd` (`RouteKaart`,
het grote beeld), `test_route.gd`.

## 1. De kamer

De postkamer (etage 0).  Vooraan links, tussen de zegelbalie (z ≤ 49), de deur in de
linkerwand (z 54..66, x 0) en Stips lessenaar van `nota` (x ≥ 62), ligt de **routemat**: een
speelmat van 13 × 9 tegels van 2 voxels (x 24..50, z 66..84; geclaimd in
`tmp/golf3/plekken.md`), met tegellijnen, een houten rand en een speelgoedpostkar op de
starttegel.  Eén extra `mijd` achteraan de lijst van de postkamer houdt de mat vrij.
- **In rust** (`rust_ro_mat`): de lege mat met de kar in de linkerhoek voor.  De ingang
  `🗺 Route` hangt op de mat; knop en prikbordkaartje `🗺 Rij de postkar langs de route`
  (prio 6) pas als er een gast met een bed is.  Geen `wens`.
- **De bezorger** = het dier van de beurt (`ctx.speelt`), rechts naast de mat op (54, 80).

## 2. Wat het kind ziet

Het grote beeld (`RouteKaart`, `kind: "eigen"`, zelfde plaatsing als `HekjesPlan`): de mat van
boven, 13 × 9 tegels, de kar op de start, op vier tegels een merkteken (⭐ 🌸 🎈 🍉), en
ernaast de **pijlkaarten**: elke kaart een getekende pijl (geen glyph: ➡ staat niet in de
lettertypen) met het aantal stappen.  Groep 4: het stuk **uitgeschreven**, k keer twee kaarten
na elkaar (`2 ▸ 1 ▴ 2 ▸ 1 ▴ 2 ▸ 1 ▴`).  Groep 5: één **luskaart** `4 ×` met het stuk erin
(`4 × (3 ▸ 2 ▴)`) — het kind moet de herhaling zelf uitvoeren.

## 3. De beurt

1. De bezorger loopt naar de mat (`ctx.wacht_op`); het beeld gaat open.
2. Kaart `📬 Waar komt de postkar uit?`, eigen `keuzes` (vier knoppen `⭐ Ster`, `🌸 Bloem`,
   `🎈 Ballon`, `🍉 Meloen`; knop i = merk i op de vloer), `reken: true`, `dutje_keuzes`.
3. **Fout:** `Ui.misser` (de bezorger sip, `🔄 Nog een keer`), de kar blijft staan (geen eerste
   stap: elke stap zou de richting verklappen), dezelfde vier knoppen in dezelfde volgorde.
4. **Goed:** ✓, `ctx.reken_goed()`; kaart `📦 Kijk, de kar rijdt de route`: de kar rijdt per
   pijlkaart (een glijbeweging per kaart, de kaart licht op), op de mat en in het beeld, naar
   het goede merk.  Geen spoor, geen teller: de stappen blijven de volgende vraag.
5. Kaart `📮 Hoeveel stappen reed de kar samen?`, tweede regel de som `3 × 3 =` (k keer de
   stappen van één stuk; groep 3 `2 + 3 =`), strook `goed: n` met `liever`, `min 1`,
   `spreid: true`, zaad = de dag en het beurtnummer.  Fout: als 3.  Tot 2026-12-13 "rijdt de
   kar?" — gevraagd als de kar al stilstaat, en in groep 5 met een pijl terug ook te lezen als
   "hoe ver van de start"; "reed … samen" vraagt alle stappen.
6. **Goed:** kaart `📮 Tel de stappen mee`: het spoor licht tegel voor tegel op met 1, 2, 3 …
   (`plop` stijgend, 0,12 s per stap) — de telling verschijnt pas NA het goede antwoord.
7. Eindkaart `✨ De post is bezorgd!`, `hoera`, `ctx.state.tel(missers == 0, ms)` één keer, één
   ster (`ctx.taak_klaar("route")`), 3 s later dicht.

**R1:** groep 3, 4 en 5: reken 2, spel 0 (beide tikken zijn antwoorden; lopen, rijden en tellen
gaan vanzelf).  **R2:** niets vóór een goed antwoord (de kar rijdt pas na vraag 1, het spoor
pas na vraag 2, geen ster, geen `taak_af`).  De beurt komt uit de bewaarde N, band, dag en `nr`:
een vraag met een misser komt onveranderd terug na ⬅ Terug, herladen, `Hotel.morgen()`, een
andere band of N (getest via het eigen bewaarpad, voor beide vragen).  `nr` =
`ctx.data()["beurt_nr"]`, opgehoogd na een afgeronde beurt: een tweede beurt op één dag rijdt een
andere route (2026-12-13).  **R4:** vraag 1 is een eigen-keuzekaart: `reken: true`, `ctx.reken_goed()` één keer;
vraag 2 is een `goed: n`-strook (`Ui` betaalt centraal terug).

## 4. Het rekenen

`RouteBeurt.maak(n, band, dag, nr)`, zaad `Sommen.Prng.new(73517 + dag·7919 + N·131 + band·17 + nr·1009)`,
N begrensd 1..8.  De vloer is 13 × 9 tegels; de route past er altijd op (de start schuift
mee).  **k groeit met N:** groep 4 k = clamp(2 + (N − 1) / 3 + 0..1, 2, 4), groep 5
clamp(3 + (N − 1) / 3 + 0..1, 3, 5).  Stappen T = k · p (p = de stappen van één stuk).

| groep | stuk | som op de kaart | T | afleiders stappen (`liever`, tot vijf) |
|---|---|---|---|---|
| 3 (vloer) | k = 1, twee pijlen | `2 + 3 =` | 5 | 6, 10, 7 |
| 4 | k 2..4 × (a ▸ b ▴), a ≠ b, uitgeschreven | `3 × 3 =` (3 × 2 ▸ 1 ▴) | **9** | 6 (3 + 3), 10 (start meegeteld), 12 (keer te veel) |
| 4 | | `4 × 5 =` (4 × 3 ▸ 2 ▴) | **20** | 9, 21, 15, 25 |
| 5 | luskaart k 3..5 × (a ▸ b ▴) | `4 × 5 =` | **20** | 9, 21, 15, 25 |
| 5 | luskaart met een pijl terug | `4 × 6 =` (4 × 3 ▸ 2 ▴ 1 ◂) | **24** (maar 8 tegels opzij) | 10, 16 (terug afgetrokken), 25 |
| 5 | de slang (k = 5) | `5 × 12 =` | **60** | 17, 10, 61 |

De strook is gespreid (`spreid: true`, 2026-12-13): de plek van het goede antwoord komt uit het zaad
en per kant gaan de slips voor (`t − p` en `k + p` onder, `t + 1` en `t + p` boven).  Over N 1..8 ×
60 dagen staat het goede antwoord op elke plek in 10..45 % van de beurten (gemeten groep 4 [129, 115,
127, 109], groep 5 [114, 113, 128, 125]; daarvoor groep 4 altijd knop 2).

Bereik (N 1..8, 60 dagen): groep 3 3..7, groep 4 6..20, groep 5 9..60 stappen.  Groep 5 heeft
meestal (bij k = 5 altijd) een derde pijl terug: "stappen" en "hoe ver" verschillen dan — dat is
het punt (zoals nachten tegen dagen).

**Afleiders eindtegel** (de klassieke fouten, als tegels die op de vloer liggen en niet de start
of het doel zijn): één keer te weinig `(k − 1)·D`, alleen de eerste pijl k keer, de terugpijl
vergeten (groep 5), de assen verwisseld, één keer te veel, alleen de laatste pijl k keer, elke
pijl één stap te veel, op/neer of links/rechts verwisseld, dan de buurtegels van het doel.  Per
beurt loot het zaad `verder` (0..3, 0 één keer op zeven): zoveel foute tegels liggen verder van de
start dan het doel (of even ver), de rest dichterbij — elk deel in de volgorde hierboven.  Zo is
"tik het verste merk" geen regel meer (blinde controle: 65 % in groep 4; nu groep 4 130, groep 5
91 van 480 = 27 % en 19 %; kans 25 %).  Een doel in een hoek van de vloer blijft het verste.
Volgorde van de vier knoppen: geschud met de dag.
**Na een dutje** (`doelen_na_dutje(o, wissel)`): het doel plus drie NIEUWE foute tegels, een
eigen volgorde, na herladen dezelfde.

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Waar komt de postkar uit?" (📬) · "Hoeveel stappen reed de kar samen?" (📮) · "Kijk, de kar rijdt
de route" (📦) · "Tel de stappen mee" (📮) · "De post is bezorgd!" (✨) · wolk "🛏 nog geen
gasten" · knoppen `⭐ Ster` `🌸 Bloem` `🎈 Ballon` `🍉 Meloen` · ingang `🗺 Route` · taak
`🗺 Rij de postkar langs de route`.  Alle pictogrammen staan al in `fonts/tekens.txt`;
`Ui.mist_tekens` = [] voor elke zin en elke som.

**Bewaren.**  `spel.route.stand = {gast, dag, N, band, nr, stap: waar|rijden|stappen|tel|af, pog,
missers, ster, ms, wissel}`; de route zelf wordt uit N/band/dag/nr opnieuw gemaakt (Vector2i
overleeft JSON niet).  `wissel` = de dutjes van vraag 1 op het moment van het goede antwoord: de
merken blijven daarna staan waar het kind ze zag (`Kaart.klaar()` vergeet het dutje).  `ms` = de
denktijd op de twee vragen, over bezoeken heen (voor `state.tel`).  Herladen midden in het rijden of tellen gaat verder vanaf de volgende vraag of het eind.

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **Merktekens als antwoord** in plaats van tegels aantikken: een strook van vier knoppen met
  pictogram en woord (regel 4), en op een telefoon is een tegel van het beeld te klein om
  precies te tikken.  Alternatief: tikbare tegels als `reken: true`-hotspots.
- **Getekende pijlen** op de kaarten (geen glyph): ➡ 27A1 en → 2192 staan niet in de
  lettertypen; ⬅ ⬆ ⬇ wel, maar een halve set leest slecht.  De font-subset is niet opnieuw
  gebouwd.
- **De kar rijdt zonder spoor of teller** na vraag 1, zodat vraag 2 een keersom blijft en geen
  telopdracht; het tellen komt als beloning ná het goede antwoord.
- **Groep 4 krijgt maximaal 20 stappen** (de vloer van 13 × 9 begrenst k · a); de tafels zitten
  in groep 5 (tot 5 × 12 = 60).  Alternatief: een grotere vloer, maar dan wordt een tegel op een
  telefoon kleiner dan 20 px.
- **Geen derde pijl in groep 4** (net als het onderzoek: lussen zijn groep 5).

## 7. Tests (`games/route/test_route.gd`)

Fase 1 (8): `test_groep4_drie_keer_twee_en_een`, `test_groep5_de_luskaart`,
`test_groep3_een_korte_route`, `test_groep4_bereik_voor_n_1_tot_8`,
`test_groep5_bereik_voor_n_1_tot_8` (route op de vloer, één goede tegel, vier verschillende,
T = k · p, k groeit met N), `test_dezelfde_dag_dezelfde_route`,
`test_na_een_dutje_nieuwe_foute_tegels`, `test_zinnen_volgen_de_tekstregels`.
Fase 2: aanmelding, mat bakt, beeld meet zich, een beurt per groep (misser: sip, 🔄, kar staat
stil, niets erbij; goed: rijden, tellen, `hoera`, één ster, één `tel`), herladen, ⬅ Terug,
`Hotel.morgen()`, band/N-wissel, vier schermen, `test_rekenaandeel` met `Reken.beurt()`.
