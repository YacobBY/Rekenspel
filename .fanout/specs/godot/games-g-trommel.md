# Godot-spec — games G: De koekjestrommel (`trommel`, bakkerij)

Geschreven 2026-12-11 (golf 3).  Bron: `MINIGAMES-RESEARCH.md` §2 "De koekjestrommel" ("how many
days will the tin last?", T = k·N·D; de tijdsprong speelt alleen na een goed antwoord), opgetild
naar eind groep 4 (band 4, de vloer) en groep 5 (band 5).  De regels zijn die van games-b.md §0,
HOTEL.md §9 en AGENTS.md §1/§5: elk getal ligt in de wereld, één tik op een strook van vier, een
misser is alleen het teleurgestelde dier met `🔄 Nog een keer` (`Ui.misser`) en dezelfde vraag,
geen hulp, één ster voor meedoen.  `core/sommen.gd` blijft bevroren: de som staat in
`games/trommel/beurt.gd` (puur en statisch, alleen `Sommen.Prng` met een vast zaad).

**Domein.**  Delen als *opdelen* (hoe vaak past d in T), met en zonder rest, in een verhaal
over tijd: elke dag gaat er evenveel uit de trommel.  Niet het eerlijk verdelen van `tobbe`,
niet de rest-als-plek van `pakje`, niet de koekjesrijen (×) van `koekjes`.

## 1. De plek

- **Kamer:** de bakkerij (etage 1).  De trommel staat op de **bestaande keukentafel** (92, 82)
  vooraan rechts (geclaimd in `tmp/golf3/plekken.md`: x 82..102, z 72..92).  Geen nieuw
  decor in `rooms.gd`: de trommel is het rustspul `rust_tr_trommel` van het spel
  (`definitie().rust`, model `trommel_trommel`), de ingang `🍪 Trommel` hangt eraan.
- **Takenbriefje:** `🍪 Hoeveel dagen eten ze koekjes?` (5 woorden, bakkerij).  Unlock: N ≥ 1.

## 2. De beurt

1. De gasten van de beurt (N, hooguit 8) staan rond de tafel; elk dier heeft een bordje met
   **p koekjes** (zijn portie van één dag).  De trommel staat open met **alle T koekjes** in
   rijen erin en een etiket met het getal T.
2. Het **grote beeld** (`kind: "eigen"`, geen knop): links de trommel met T koekjes (rijen
   van tien met een spleet na vijf, getal T op het etiket), rechts de N bordjes met elk p
   koekjes (vanaf 7 één in het midden en de rest in een ring: ze liggen los).  Review
   2026-12-11: met d = 5, 10, 15, 20 (of 2) was elke (halve) rij een hele dag en het antwoord
   vóór de tik af te tellen — dan **rijen van negen zonder spleet** (`TrommelBeeld.rij`: geen
   rij, halve rij of dag is een heel aantal van de ander, getest voor elke beurt).  **Geen**
   dagvakjes vóór het antwoord (een rij van D vakjes zou het antwoord van kaart 1 tonen); ze
   komen pas in de tijdsprong, één per dag.  Alles wat het kind nodig heeft is te zien; niets
   daarvan verandert na een misser.
3. Kaart 1 (groep 4): **`📅 Na hoeveel dagen is de trommel leeg?`** (8 woorden, 38 tekens;
   "gaat mee" las een kind van zeven als "komt mee", review 2026-12-11), de
   som `72 : 8 = __`, `reken: true`, een strook van vier EIGEN keuzes (`📅 9` …).
   Groep 5: **`📅 Hoeveel hele dagen kunnen ze eten?`** met `100 : 18 = __ rest …`.
4. **Fout:** `Ui.misser` (het dier van de beurt is sip, `🔄 Nog een keer`, de strook even
   dicht, het dutje telt mee), `missers + 1`; **niets speelt**: geen dag gaat voorbij, geen
   koekje verdwijnt (commit first, then watch — een misser zou de tijdsprong niet eens mogen
   beginnen, want de eerste dag toont al d).  Dezelfde vraag, dezelfde vier, dezelfde volgorde.
5. **Goed:** `ctx.reken_goed()` (één keer), ✓ en het getal in het vakje, `ja`.  Dan pas de
   **tijdsprong** (0,45 s per dag): dag na dag gaan er d koekjes uit de trommel
   (`Beurt.verloop`: 72, 64, … 0), onder de trommel komt per dag een geel dagvakje met zijn
   nummer (1, 2, … D), het dier van de beurt neemt een hap (`hap1`/`hap2`, `knabbel`).  Het
   etiket blijft T zeggen.  Groep 4 eindigt op een lege trommel (het model `leeg`).  Groep 5:
   het **deksel gaat eerst dicht** en dan pas lopen de dagen — zo valt de rest niet af te
   tellen; hij is de vraag van kaart 2.
6. Kaart 2 (alleen groep 5): **`🍪 Hoeveel koekjes blijven er over?`** (6 woorden, 34 tekens),
   som `100 : 18 = 5 rest __`, eigen keuzes `🍪 10` ….  Fout: zelfde misser-regel, deksel
   blijft dicht — ook de trommel in de kamer is dicht zolang de rest de vraag is.  Goed:
   `ctx.reken_goed()`, het deksel gaat open op de R koekjes, en hun getal als `getal_tag` op de
   trommel in de kamer.
7. Einde: `ctx.state.tel(missers == 0, ms)` één keer, `ctx.taak_klaar(...)` (één ster),
   na 2,2 s `ctx.sluit()` vanzelf.

**R1** (zonder de openingstik): groep 4 reken 1, spel 0; groep 5 reken 2, spel 0 (elke misser
+1 reken).  Het lopen, de tijdsprong en het sluiten gaan vanzelf.  Bewezen met de echte
`Reken.beurt()` per groep, kleine en grote N (`test_rekenaandeel`).

**R2:** de beurt bewaart haar eigen `{n, band, dag, nr, stap, missers, ster, wissel}` in
`ctx.data()`; trommel, bordjes en stroken komen uit `Beurt.maak(n, band, dag, nr)`.  Een vraag
met een misser komt onveranderd terug na ⬅ Terug, herladen (JSON), `Hotel.morgen()`, een
andere groep en een gast minder.  Een goede kaart 1 in groep 5 blijft goed (`stap` 2): na
herladen komt kaart 2 terug, niet kaart 1.  Vóór het goede antwoord: geen ster, geen vinkje,
geen dag voorbij, geen getal van de rest.

## 3. De som (`beurt.gd`)

d = N·p per dag; T = d·D + R.  Eén schaalregel: **T = k·N + r** met k = p·D, r = R.

| groep | d = N·p | dagen D | rest R | T | voorbeeld |
|---|---|---|---|---|---|
| 3 (vloer, `groep3()`) | 2 … 5 (N > 5: d = N) | 2 … 5 | 0 | ≤ 20 | 3 × 1, `12 koekjes, elke dag 3` → 4 |
| 4 | 3 … 10 (een tafel) | 3 … 10 | 0 | ≤ 100 | 4 × 2 = 8, `72 : 8 = __` → **9** |
| 5 | 6 … 20 | 2 … 9 | 1 … d − 1 | ≤ 100 | 6 × 3 = 18, `100 : 18` → **5**, rest **10** |

p (per dier) is 1 … 9; bij veel gasten is p klein (groep 4, N 6–8: p = 1, d = N).  Groep 3
krijgt geen deelteken (`:` pas vanaf groep 4, HOTEL.md §9).

**De vergissingen** (`Beurt.slips`, de meest gemaakte eerst; dubbele, te kleine en te grote
vallen af):
- dagen: D + 1 (de lege dag / de rest als dag geteld), D − 1, R (groep 5: de rest als dagen),
  N·D (de trommel voor één dier: T : p), D ± 2, 2·D, d (het getal per dag — het staat in de
  som, dus laat), D ± 3 …
- rest: R + d (een dag te vroeg gestopt), d − R (wat er voor nog een dag mist), R ± 10 (een
  tiental mis), R ± 1, D (dagen als rest) …  Geen 0: in groep 5 is de rest altijd ≥ 1, een 0
  viel weg te strepen zonder te rekenen (`grenzen`: rest vanaf 1).

Op de strook (bevinding 2026-12-11: het goede getal stond in 300 van 480 band-4-beurten
tweede): de **plek** van het goede getal (1e … 4e) komt uit het zaad, elk even vaak; de strook
blijft **klein naar groot**, dus links ervan staan zoveel vergissingen kleiner dan het goede
getal, rechts de rest.  Per kant eerst de vergissingen uit de lijst (meest gemaakte eerst), dan
buren D ∓ 1, 2, … binnen de grenzen; een te korte kant (D = 1 heeft niets onder zich)
verschuift de plek.  `test_plek_van_het_goede_getal_gespreid`: over N 1..8 × 60 dagen per band
(en in groep 5 ook de restkaart) staat het goede getal op elke plek in 15–35 % van de beurten.
**De vorm verraadt niets** (review 2026-12-11, 3b: D − 1 en D + 1 stonden er altijd, dus "het
midden van drie op een rij" en "het getal met een buur" wonnen zonder som): per kant beslist het
zaad of het buurgetal (g ∓ 1) vooraan staat of pas als laatste redmiddel (dan g ∓ 2 achteraan),
en nooit twee keuzes die spiegelen om het antwoord (g − a en g + a).  Het antwoord is dus nooit
het midden van drie op een rij of halverwege twee, en heeft in ongeveer de helft van de stroken
een buur.  `test_de_vorm_van_de_strook_verraadt_niets`: over N 1..8 × 60 dagen × twee beurten
wint geen vormregel meer dan 40 % (blind tikken 25 %), ook na een dutje.
**Na een dutje** (`Beurt.keuzes(o, welke, wissel)`, wissel ≥ 1): hetzelfde goede getal en drie
NIEUWE vergissingen waar de lijst er genoeg heeft, aangevuld met de oude (`dutje_keuzes`).

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🍪 Trommel` |
| briefje | `🍪 Hoeveel dagen eten ze koekjes?` |
| kaart 1, groep 3/4 | `📅 Na hoeveel dagen is de trommel leeg?` |
| kaart 1, groep 5 | `📅 Hoeveel hele dagen kunnen ze eten?` |
| kaart 2, groep 5 | `🍪 Hoeveel koekjes blijven er over?` |
| strook | `📅 9`, `🍪 10` (titel "kies een getal") |
| zonder gasten | `🛏 nog geen gasten` (wolkje, dan dicht) |

🍪, 📅, ☀, 🛏 en `…` stonden al in `fonts/tekens.txt`; de subset is niet veranderd.

## 5. Besluiten (AGENTS.md §0 — de eigenaar kan ze terugdraaien)

- **Eigen keuzes in plaats van `goed: n`.**  Een `goed: n`-strook van `ui/afleiders.gd` kent de
  vergissingen van dit verhaal niet (de rest als dag, d − R); eigen keuzes wel.  Alternatief:
  `goed: n` met `liever`.
- **Groep 4 één kaart, groep 5 twee.**  Een extra kaart `4 × 2 = __` (per dag) in groep 4 is met
  d ≤ 10 te makkelijk; d staat in de som en op de bordjes.  Alternatief: die kaart toch.
- **Groep 5 tot d = 20** (het ontwerp noemt `100 : 18`): opdelen met sprongen van 12, 15, 18 is
  groep 5-werk; d > 20 niet.  Alternatief: alleen tafels ≤ 10 met rest (`50 : 6`).
- **De rest blijft onder het deksel** tot kaart 2 goed is: anders toont de tijdsprong het
  antwoord van kaart 2.
- **De probe-regel** (`[probe] trommel …`, voor `speel.js`) noemt `dagen=` pas als kaart 1 goed is
  en `rest=` pas aan het eind (`?` daarvoor): een blinde speeltest leest die regels.

## 6. Bestanden

`games/trommel/beurt.gd` (`TrommelBeurt`, de som, puur), `test_trommel.gd` (15 tests),
`spel.tscn`, `spel.gd`, `modellen.gd` (`TrommelModellen.trommel`: de ronde blauwe trommel, dicht,
open of leeg), `beeld.gd` (`TrommelBeeld`, het grote beeld: trommel, bordjes, dagvakjes).  Geen
gedeeld bestand veranderd: de trommel staat als rustspul op de bestaande `keukentafel`.
