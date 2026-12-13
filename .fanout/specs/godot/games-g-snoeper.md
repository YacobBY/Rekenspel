# Godot-spec — games G: Wie heeft er gesnoept? (`snoeper`, keuken)

Geschreven 2026-12-11 (golf3).  Bron: `MINIGAMES-RESEARCH.md` §1 #9 ("Wie heeft er gesnoept?",
Freudenthal "Robbie de Rover": rijen zó leggen dat je in één oogopslag ziet wat er weg is),
opgetild naar eind groep 4 (band 4, de vloer) en groep 5 (band 5).  De regels zijn die van
games-b.md §0, HOTEL.md §9 en AGENTS.md §1/§5: elk getal ligt in de wereld, één tik op een strook
van vier, een misser is alleen het teleurgestelde dier met `🔄 Nog een keer` en dezelfde vraag,
geen hulp, één ster voor meedoen.  `core/sommen.gd` blijft bevroren: de som staat in
`games/snoeper/beurt.gd` (`SnoeperBeurt`, puur en statisch, een `RandomNumberGenerator` met een
vast zaad).  Vorm gekopieerd van `snoeppot` (games-f-snoeppot.md).

**Domein.**  Aftrekken als "hoeveel is er weg?": het verschil T − over, over het tiental.  Anders
dan `bedden`/`oogst` (daar staan beide getallen zichtbaar en tel je erbij): hier gebeurt de
verandering terwijl het kind niet kijkt, en wat over is ligt in één dicht blok, dus de gaten
vallen niet na te tellen.  Groep 5 doet er een stap voor: de plaat als rijen (een keersom).

## 1. De plek

- **Kamer:** de keuken (etage 1).  De bakplaat staat op de **bestaande keukentafel** (104, 98),
  de hoek vooraan rechts (geclaimd in `tmp/golf3/plekken.md`: x 94…116, z 88…110).  Geen nieuw
  meubel, geen gedeeld bestand: de plaat (`snoeper_plaat`) is decor van de beurt
  (`ctx.wereld.decor`) en ligt er alleen tijdens het spel.  Gekozen boven een rustende plaat als
  los decor: de voerkar wil een lege keukenvloer zonder los decor (`test_voerkar`).
- **Ingang:** `😋 Snoeper` aan de keukentafel (`hotspot.obj = "keukentafel"`), unlock N ≥ 1.  **Briefje:**
  `😋 Wie heeft er gesnoept?` (prio 6, keuken).  😋 en niet 🍪: 🍪 is al het teken van de keuken
  en de voerkar.  De knop past op de vier schermen naast de voerkar-knop en de deurborden.

## 2. De beurt (`spel.gd`, `beurt.gd`, `plaat.gd`)

1. Het dier van de beurt (een gast met een bed, `ctx.voorkeur` gaat voor) loopt naar de tafel
   (98, 88) en zet de plaat neer.  **Groot** in beeld (`SnoeperPlaat`, `kind: "eigen"`, geen
   knop): de bakplaat met ELK koekje — groep 4: rijen van tien (een spleet na vijf), de laatste
   rij half, en een **bordje met T** op de plaat; groep 5: a rijen van b, GEEN bordje; groep 3:
   rijen van vijf, bordje T.  De bakplaat OP TAFEL (`snoeper_plaat`) draagt tijdens de beurt een
   **hoop** koekjes zonder telbaar koekje (groot; na het licht klein met kruimels) — het grote
   beeld telt, de kamer vertelt geen eigen getal (review 2026-12-13: eerst 12, dan 5 zei "7 weg").
2. **Groep 5 eerst:** kaart `🍪 Hoeveel koekjes liggen op de plaat?`, somregel `6 × 9 = __`,
   strook van vier.  Pas na goed komt het bordje 54 op de plaat.
3. **Licht uit** (`🌙 Licht uit!`, het scherm 2 s donker, `knabbel` ×3, geen tijdsdruk: het kind
   hoeft niets te doen).  **Licht aan** (`💡 Licht aan!`): er zijn koekjes weg en wat over is
   ligt in één dicht blok links op de plaat (rijen van tien, spleet na vijf: 38 = 3 rijen + 8).
   Groep 3: de over-koekjes blijven op hun plek, de gaten zijn te zien.  Het bordje T blijft.
4. Kaart `🍪 Hoeveel koekjes zijn er weg?`, somregel `85 − __ = 38`, `goed: 47`, strook.
5. **Fout:** de centrale misser van de `goed: n`-strook (dier sip, `🔄 Nog een keer`, strook even
   dicht, het dutje telt mee); niets beweegt, geen koekje terug, geen dader; dezelfde vraag met
   dezelfde vier getallen.  **Eerst kiezen, dan kijken:** het blok en het bordje blijven precies
   zoals ze waren.
6. **Goed:** de hele som blijft op de kaart (`70 − 19 = 51`), `ctx.state.tel(missers == 0, ms)`
   (één keer per beurt), ster (`ctx.taak_klaar`).
   **Pas dan:** de dader stapt naar voren met kruimels (`😋 Boef heeft gesnoept!`; gekozen bij het
   begin van de beurt en bewaard in de stand: een vrije gast in de keuken, anders een andere gast
   met een bed, alleen zonder andere gast het dier van de beurt zelf; staat hij niet vrij in de
   keuken, dan hangt het wolkje bij de plaat), de weg-koekjes komen terug in rijen van tien naast
   het blok (`getal_tag` 47 erop), en na 2,4 s sluit het spel zichzelf.

**R1** (de opening niet meegeteld; lopen, licht uit/aan, dader en sluiten gaan vanzelf):
groep 3/4 reken 1, spel 0; groep 5 reken 2, spel 0 (+1 reken per misser).  Bewezen met de echte
`Reken.beurt()` per groep, N 1 en N 8 (`test_rekenaandeel`).

**R2:** `ctx.data()` bewaart `{n, band, dag, nr, stap, missers, ster, t0}`; de plaat en de stroken
komen uit `SnoeperBeurt.maak(n, band, dag, nr)`.  Elke strook krijgt haar eigen `zaad` uit de
beurt (niet uit de dag van nu), dus na ⬅ Terug, herladen, `Hotel.morgen()`, een andere N of groep
komt dezelfde vraag met dezelfde vier getallen in dezelfde volgorde.  Na een goed antwoord op
stap 1 (groep 5) begint de beurt bij stap 2 (licht uit speelt dan opnieuw, dezelfde koekjes weg).

## 3. De som (`beurt.gd`)

| groep | T | weg | voorbeeld (N, dag) |
|---|---|---|---|
| 3 (vloer) | 2·N + 4…6, ≤ 20 | 2 … 9, gaten blijven | N 5, dag 2: `15 − __ = 8` → **7**; strook 6 / 7 / 13 / 17 |
| 4 | 7·N + 35…44 (42 … 100, eenheden ≤ 6) | 12 … 49, over het tiental | N 6, dag 2: `85 − __ = 38` → **47**; 38 / 47 / 53 / 57 |
| 5 | a = N+2 (5…9) rijen van b = 6…9 | 11 … 49, over het tiental | N 4, dag 2: `6 × 9 = __` → **54** (15 / 45 / 48 / 54), dan `54 − __ = 29` → **25** (22 / 23 / 24 / 25) |

- **Over het tiental:** de eenheden van `weg` zijn groter dan die van T (85 − 38: 5 < 8).  Een T
  met eenheden 9 (7 × 7 = 49) kan dat niet: groep 4 kiest alleen T met eenheden ≤ 6, groep 5
  neemt dan de volgende b.
- **Afleiders = echte slips** (`liever` van `ui/afleiders.gd`, dat niet verandert):
  kleiner-van-groter per cijfer (85 − 38 → 53), een tiental verkeerd (het tiental niet
  afgehaald 57, of er één te veel af: per beurt uit het zaad, zodat "de lagere van twee met
  dezelfde eenheden" geen regel is om te leren), en **wat over is** in plaats van wat weg is (38).
  Keersom: twee van (a−1)·b, (a+1)·b, a·(b−1), a·(b+1) (het paar uit het zaad), de andere twee
  en a + b.  Daarna ±1, ±2 (±3): minstens drie per kant.  **`spreid: true`** (review 2026-12-13):
  de plek van het goede getal komt uit het zaad (eerste … laatste elk 15–35 %, getest over 8 N ×
  60 dagen; daarvoor stond het op de weg-kaart nooit achteraan en op de keerkaart nooit vooraan),
  en hooguit één van weg − 10 en weg + 10 staat op de strook (`liever_min`, `liever_keer`,
  `_een_tiental`): "de middelste van drie met dezelfde eenheden" is geen regel.
- Gekozen en verworpen: één kaart met beide stappen in het hoofd (groep 5) — verworpen, info moet
  blijven staan (research §7.6); een eigen strook met `keuzes` — verworpen, `goed: n` + `liever`
  + een vast `zaad` doet hetzelfde en krijgt de misser en het dutje centraal.  De research-muis
  (🐭) staat niet in de fonts: de dader is een gast.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang / briefje | `😋 Snoeper` / `😋 Wie heeft er gesnoept?` |
| kaart weg | `🍪 Hoeveel koekjes zijn er weg?` (6 woorden, 30 tekens) + somregel `85 − __ = 38` |
| kaart plaat (groep 5) | `🍪 Hoeveel koekjes liggen op de plaat?` (7 woorden, 37 tekens) + `6 × 9 = __` |
| wolkjes | `🌙 Licht uit!`, `💡 Licht aan!`, na goed `😋 Boef heeft gesnoept!` |
| zonder gasten | `🛏 nog geen gasten` |

Elk teken staat in `fonts/tekens.txt` (😋 🍪 🌙 💡 🛏, − U+2212, × in Latin-1).

## 5. Bestanden

`games/snoeper/beurt.gd` (de som, puur), `test_snoeper.gd`; fase 2: `spel.tscn`, `spel.gd`,
`plaat.gd` (`SnoeperPlaat`, de grote plaat), `modellen.gd` (`SnoeperModellen`, `snoeper_plaat`).  Geen gedeeld
bestand nodig: de tafel bestaat al.

## 6. Open

- Groep 3 is alleen vloer (`groep3()`); daar blijven de gaten, zoals de research het wil.
- De dader is een gast met kruimels; een eigen voxelmuis kan later (geen 🐭 in de fonts).
