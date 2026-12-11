# Godot-spec — games F: De snoeppot (`snoeppot`, receptie)

Geschreven 2026-11-19.  De eigenaar koos dit spel uit `docs/SPELLEN-ONDERZOEK-2026-11.md` §A5
("De snoeppot: schatten met een maat").  Net als games-e is dit geen port: alles is nieuw.  De
regels zijn die van games-b.md §0, HOTEL.md §9 en AGENTS.md §1/§5: elk getal ligt in de wereld,
één tik op een strook van vier, een misser is alleen het teleurgestelde dier met `🔄 Nog een
keer` (`Ui.misser`) en dezelfde vraag, geen hulp, één ster voor meedoen.  `core/sommen.gd` blijft
bevroren: de som staat in `games/snoeppot/beurt.gd` (puur en statisch, een
`RandomNumberGenerator` met een vast zaad).

**Domein.**  Schatten: globaal tellen met een maat.  Dat zat nog nergens in het spel.  Het heet
nooit "raden" of "gokken": het kind vergelijkt de pot met een maat waarvan het de inhoud kent.

## 1. De plek

- **Kamer:** de receptie (etage 0).  De pot staat **op de balie**, tussen de bel (x 36) en de
  kassa (x 60): decor (46, 20), hoogte 14 (het blad van `Kamer.balie`).  Het model
  `snoeppot_pot` (`games/snoeppot/modellen.gd`, `SnoeppotModellen.pot`) blijft in elke vorm
  binnen x 41 … 52 en z 14 … 26: los van bel en kassa, op het blad.
- **Rustspul** `rust_sp_pot` (vorm `hoog`, vol) zolang er niet gespeeld wordt en er minstens één
  gast is (`unlock: N ≥ 1`); de ingang `🍬 Snoeppot` hangt eraan (`hotspot.rust`, hoogte 28).
  Een ander spel dat loopt neemt hem weg, zoals elk rustspul.
- **Takenbriefje:** `🍬 Schat de snoeppot` (prio 6, receptie).
- **De volle receptie** (Sleutels, Bel, Prikbord, Boek, Lift, Tuin, de voordeur): de knop past op
  alle vier schermen (1024×768, 768×1024, 360×740, 740×360) zonder overlap, binnen het kader, bij
  zijn pot (`test_de_ingang_past_in_de_volle_receptie`).  Op 360×740 gaat hij een band lager
  (`gestapeld`), zoals Hits dat doet als de banden rond het voorwerp vol zijn.  Geen andere kamer
  nodig, geen gedeeld bestand aangeraakt.

## 2. De beurt (`spel.gd`, `beurt.gd`, `glas.gd`)

1. Het dier van de beurt (een gast met een bed; het dier van de spelbalk gaat voor,
   `ctx.voorkeur`) loopt naar de balie, links voor de pot (42, 44) (`ctx.wacht_op`, het hotel
   toont "komt eraan").  Een ander dier dat daar staat stapt opzij (`World.solo`).
2. Staat het er, dan komt de pot **groot** in beeld (`SnoeppotGlas`, `kind: "eigen"`, vast,
   prio 20, geen knop): de glazen pot met ELK snoepje van de beurt erin (het echte aantal T),
   en ernaast de **maat** met haar getal op een etiket — even grote snoepjes, even dicht
   gestapeld:
   - groep 4: een **bekertje van 10** (2 rijen van 5, tot de rand vol);
   - groep 5: een **zakje van 100** (10 × 10);
   - groep 3 (vloer, alleen via `groep3()`): een **bakje van 5**.
   Het glas bedekt nooit het dier, de pot op de balie, de kaart of de strook.  Drie plekken
   worden gewogen — links naast dier en pot, erboven, eronder (tussen de poten van het dier en
   de kaart) — en de plek met de grootste snoepjes wint.
3. Eén kaart (in de rekenbalk of zwevend bij de pot): **`🍬 Hoeveel snoepjes zijn het
   ongeveer?`** (6 woorden, 37 tekens), `reken: true`, en een strook van vier EIGEN keuzes
   (`ui/afleiders.gd` is niet veranderd): vier getallen die elk ×2 van elkaar liggen, klein naar
   groot, elk met 🍬 en het getal.
4. **Fout:** niets valt om, geen getal: `Ui.misser` (het dier is sip, `🔄 Nog een keer`, de
   strook even dicht; het dutje telt mee), `zacht`, `missers + 1`; dezelfde vraag met dezelfde
   vier getallen in dezelfde volgorde.
5. **Goed:** `ctx.reken_goed()` (één keer), ✓ en de gekozen schatting blijft op de kaart
   (`som`), `ja`, `ctx.state.tel(missers == 0, ms)`, één ster per dag (`ctx.taak_klaar`).  Dan:
   - de pot in het glas **kantelt om** en de snoepjes rollen in **rijen van tien** (met een
     spleet na vijf); groep 5 eerst **blokken van honderd** (10 × 10), dan rijen, dan de losse
     (`Beurt.rijen`: 43 → 4 rijen + 3; 317 → 3 blokken + 1 rij + 7).  1,6 s, in rustmodus
     meteen.  De pot op de balie ligt nu om (`params.om`), met wat snoepjes ervoor;
   - **pas dan** het precieze getal als `getal_tag` op de pot (`sp_tal`);
   - **elke gast in de receptie krijgt een snoepje**: `knabbel`, een wolkje snoepkleur, vier
     happen (`hap1`/`hap2`), dan blij.  Wie op weg is (een check-in, iemand op doorreis, een dier
     met een opdracht) of slaapt, wordt overgeslagen;
   - het glas blijft staan waar het stond (ook als de dieren weglopen), en na 2,4 s sluit het
     spel zichzelf.

**R1:** reken 1 (of 2 met een misser), spel 0 — de opening niet meegeteld, het lopen, omvallen,
uitdelen en sluiten gaan vanzelf.  Bewezen met de echte `Reken.beurt()` per groep, kleine en grote
N (`test_rekenaandeel`).

**R2:** de beurt bewaart alleen haar zaad (`stand`: gast, dag, N, band, nr, zaad, per, stap,
missers, ster); pot en strook komen uit `Beurt.maak(band, N, nr, zaad, per)` (`per` 0 of afwezig =
de oude vaste k).  Een vraag met een misser komt
onveranderd terug na ⬅ Terug, herladen (JSON), `Hotel.morgen()`, een andere groep, een gast
minder en de dierwissel op de spelbalk (`test_een_gemiste_vraag_komt_onveranderd_terug`).  Vóór
het goede antwoord: geen ster, geen vinkje, geen getal, geen omgevallen pot.

## 3. De som (`beurt.gd`)

Eén schaalregel: **T = k·N + r**, goed antwoord **R = k·N**.

**De dagregel (2026-12-11, audit golf 3 §0 bevinding 4).**  Met een vaste k hing het antwoord
alleen aan N (30 van 30 dagen "50" bij vijf gasten).  Een NIEUWE beurt trekt k per gast uit het
dagzaad en het beurtnummer (`Beurt.per_van_dag(band, N, ZAAD + dag, nr)`), en bewaart die k in
`stand.per`:

| groep | maat | k (per gast) | R = k·N | r | plafond ladder | voorbeeld |
|---|---|---|---|---|---|---|
| 3 (vloer) | bakje van 5 | 5 (vast) | — | 1 … min(2, R/4) | 320 | N 2: echt 11 → 5 / **10** / 20 / 40 |
| 4 | bekertje van 10 | 10 … 25 | ≤ 200 | 1 … min(9, R/4) | 400 | N 5, k 16: echt 85 → 20 / 40 / **80** / 160 |
| 5 | zakje van 100 | 30 … 90 | ≤ 500 | 1 … min(30, R/4) | 1000 | N 4, k 60: echt 255 → 30 / 60 / 120 / **240** |

- Alleen de k waarvoor R ≤ R_MAX (de pot die het glas nog tekent: ≤ 209 resp. ≤ 530 snoepjes) én
  R op minstens **twee** plekken van de strook kan staan (alle sporten heel, de bovenste onder het
  plafond — zo kan het dutje R verplaatsen) worden getrokken (`Beurt.per_kandidaten`).  Bij een
  oneven N valt een deel af (een oneven R kan alleen onderaan staan): groep 4 N 7 houdt 12, 16,
  24 (R 84, 112, 168).
- Groep 5 ligt altijd boven groep 4: k ≥ 30 > 25.  Alle getallen ≤ 1000, geen komma's.
- Variatie over 30 dagen (gemeten, `test_de_dagregel_over_dertig_dagen`): groep 4 N 2/5/8 →
  15 / 5 / 13 verschillende antwoorden, groep 5 → 23 / 10 / 22 (was 1 / 1 / 1).
- **R2 over de regelwissel heen:** een beurt zonder `per` (bewaard vóór 2026-12-11) houdt de oude
  regel — groep 4 k = 10, groep 5 k = 50, het oude plafond (groep 5: 1600) — dus dezelfde pot en
  dezelfde strook (`test_een_oude_open_vraag_blijft_de_oude`).  Pas de volgende beurt volgt de
  dagregel.

De oude regel (vóór 2026-12-11, geldt nog voor bewaarde beurten zonder `per`):

| groep | maat | k | r | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | bakje van 5 | 5 | 1 … min(2, 5N/4) | N 2: echt 11 → 5 / **10** / 20 / 40 |
| 4 | bekertje van 10 | 10 | 1 … min(9, 10N/4) | N 4: echt 43 → 20 / **40** / 80 / 160 |
| 5 | zakje van 100 | 50 | 1 … min(30, 50N/4) | N 6: echt 317 → 75 / 150 / **300** / 600 |

- **Eerlijk het beste.**  r ≤ R/4, dus R < T ≤ 1,25·R: R ligt het dichtst bij T, en elk ander
  getal van de ladder ligt minstens R/2 verder (de buren R/2 en 2R liggen pas bij 0,75·R en
  1,5·R even ver).  Bij N = 1 is r dus klein (groep 4: 11 of 12, groep 5: 51 … 62).
- **De ladder.**  R/2^p, …, R·2^(3−p): R staat op plek p (1e … 4e).  Alleen plekken waar alle
  vier getallen heel zijn en het grootste onder het plafond blijft (groep 3: 320, groep 4: 400,
  groep 5: 1600 — zo heeft ook groep 5 met N 7 een ladder: 175 / 350 / 700 / 1400; voor een
  nieuwe beurt van de dagregel groep 5: 1000, `PLAFOND_DAG`).  De plek
  wordt per beurt uit het zaad gekozen: in groep 4 en 5 komt het goede getal op elke plek voor.
- **De vorm** van de pot (`hoog`: smal en hoog, `breed`: laag en breed) komt ook uit het zaad
  (zaad = `ZAAD + dag`): elke dag een andere pot, zodat er geen plek te onthouden is.
- Het zaad, N en de groep van de beurt staan in `stand`, dus een nieuwe dag of een andere N
  verandert een open vraag niet.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🍬 Snoeppot` |
| briefje | `🍬 Schat de snoeppot` |
| kaart | `🍬 Hoeveel snoepjes zijn het ongeveer?` |
| strook | `🍬 20`, `🍬 40`, … (titel "kies een getal") |
| zonder gasten | `🛏 nog geen gasten` (wolkje, dan dicht) |

Elk teken staat in de fonts (`Ui.mist_tekens`); 🍬 stond al in `fonts/tekens.txt`.

## 5. Bestanden

`games/snoeppot/spel.tscn`, `spel.gd` (het spel), `beurt.gd` (de som, puur), `glas.gd`
(`SnoeppotGlas`, de grote pot, de maat en de rijen), `modellen.gd` (`SnoeppotModellen`, het
voxelmodel `snoeppot_pot`), `test_snoeppot.gd` (22 tests).  Geen gedeeld bestand veranderd.

## 6. Open

- Groep 5 op een kleine telefoon: met 400+ snoepjes en een zak van 100 in één glas is een
  snoepje 4–5 eenheden breed (360×740, 740×360).  De massa's zijn goed te vergelijken ("ongeveer
  3½ zak"), de snoepjes zelf zijn spikkels.  Op een tablet ≥ 10 eenheden.
- `dag` in het zaad: de vorm wisselt per dag én per beurt; twee beurten op één dag kunnen dezelfde
  vorm hebben.
