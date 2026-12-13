# Godot-spec — games G: De poortjes (`poortjes`, tuin)

Geschreven 2026-12-11 (golf3).  Bron: `MINIGAMES-RESEARCH.md` §1 #10 "Pups door de poortjes" (het
poortendeel; de Raadmachine is een eigen spel, `machine`).  De regels zijn die van games-b.md §0,
HOTEL.md §9 en AGENTS.md §1/§5: elk getal ligt in de wereld, één tik op een strook van vier, een
misser is alleen het teleurgestelde dier met `🔄 Nog een keer` (`Ui.misser`) en dezelfde vraag,
geen hulp, één ster voor meedoen.  `core/sommen.gd` blijft bevroren: de som staat in
`games/poortjes/beurt.gd` (`PoortjesBeurt`, puur en statisch, leest alleen `Sommen.Prng`).

**Domein.**  Een bewerking als ding: een poort in een heg draagt `× 7`, `+ 7` of `− 2`; wie erdoor
gaat, komt er veranderd uit.  Vooruit (welke poort maakt het doel?) en terug (welk getal hoort in de
poort?), in groep 5 een keten van twee poorten — dat IS de schaalregel T = k·S + r.

## 1. De plek

- **Kamer:** de tuin (etage 0), rechts achter de tobbe: een lage heg met één poortje,
  `poortjes_heg`, x 72 … 104, z 100 … 118 (geclaimd in `tmp/golf3/plekken.md`; los van de tobbe
  (32, 94), de bal (120, 76), de boom en de hinkelzone).  Rustspul zolang er niet gespeeld wordt;
  de ingang `🚪 Poortjes` hangt eraan.  Unlock: N ≥ 1.
- **Takenbriefje:** `🚪 Stuur de pups door de poort` (tuin).
- **Het grote beeld** (`PoortjesBord`, `kind: "eigen"`, vast, geen knop): links de groep van S
  pups (in rijen van vijf, met het getal S op een bordje), in het midden de heg met de poorten
  (elk met haar bordje: `× 7`), rechts de feesttafel met een vlag T.  Het beeld bedekt nooit het
  dier van de beurt, de kaart of de strook.

## 2. De beurt

1. Het dier van de beurt (een gast met een bed; het dier van de spelbalk gaat voor) loopt naar de
   heg (`ctx.wacht_op`).  Dan komt het grote beeld.
2. Eén kaart, `reken: true`, met de vraag en de som op regel 2 (het gat is `__`):
   - **kies** (even dag + nr): `🚪 Welke poort maakt er 42 van?` · `6 __ = 42` — een strook van
     vier EIGEN keuzes, de poorten (`🚪 × 7`), in de volgorde van de beurt; dezelfde vier poorten
     staan als bordjes in de heg.  `dutje_keuzes`: na een dutje drie nieuwe foute poorten
     (`Beurt.strook_na_dutje`) — en de heg in het grote beeld toont DIE poorten, in de volgorde
     van de strook, ook na ⬅ Terug of herladen (review golf3: de heg hield de oude vier, en de
     goede poort was de enige die op allebei stond).  Na een dutje komen eerst de buurtafels
     (`× (k ± 1)`, `× (k ± 2)`), pas daarna de verre slips.
   - **getal** (oneven): `🚪 Welk getal hoort in de poort?` · `6 × __ = 42` — de heg heeft één
     poort met `× __`; een `goed: n` strook met `spreid: true` (`ui/afleiders.gd::_gespreid`): de
     plus-slip staat altijd ver boven het antwoord, zonder spreid was het goede getal NOOIT het
     grootste.  Test: elke plek 10–45 % over N 1 … 8 × dag 1 … 60.
3. **Fout:** niets beweegt, geen getal, geen kanteling: `Ui.misser` (het dier is sip,
   `🔄 Nog een keer`, de strook even dicht; het dutje telt mee), `missers + 1`; dezelfde vraag met
   dezelfde vier keuzes in dezelfde volgorde.  De pups blijven staan: de keuze speelt NIETS af
   (commit first, then watch — een misser mag het antwoord niet laten zien).
4. **Goed:** `ctx.reken_goed()` (alleen bij de eigen keuzes; de `goed: n` strook betaalt centraal),
   ✓, `ja`, `ctx.state.tel(missers == 0, ms)`.  Dan pas: de pups lopen door de goede poort en
   komen eruit als T (`× k`: elke pup wordt k pups, in S rijen van k; `+ a`: a pups springen uit
   de heg; groep 5 eerst `× k`, dan `+ r`), de vlag krijgt het getal als `getal_tag`, iedereen
   aan de feesttafel: `🎉 42 pups vieren feest!`.  Eén ster per beurt (`ctx.taak_klaar`), dan
   `ctx.sluit()` na 2,4 s.

**R1:** reken 1 (of meer met missers), spel 0 in elke groep en bij elke N — de opening niet
meegeteld; lopen, de pups, het feest en sluiten gaan vanzelf (`test_rekenaandeel`, echte
`Reken.beurt()`, per groep een kleine en een grote N).

**R2 / `ctx.data()`:** de beurt bewaart alleen haar zaad: `stand {gast, dag, n, band, nr, stap,
missers}`; alles komt uit `Beurt.maak(n, band, dag, nr)`.  Een vraag met een misser komt onveranderd
terug na ⬅ Terug, herladen, `Hotel.morgen()`, een andere groep of N.  Vóór het goede antwoord: geen
ster, geen vinkje, geen getal op de vlag, geen pup door een poort.

## 3. De som (`beurt.gd`)

S = de pups bij de heg = N + 0 … 2 (zaad), tussen 3 en 9.  Een poort is `{op, n}`.

| groep | kies (`S __ = T`) | getal | voorbeeld |
|---|---|---|---|
| 3 (vloer) | `+ a`, a 2 … 9, T ≤ 18 | `7 + __ = 12` → 5 | `7 __ = 12`: + 5 ✓, + 3, + 4, − 5 |
| 4 | `× k`, k 3 … 9 (alle tafels) | `6 × __ = 42` → 7 | `6 __ = 48`: × 8 ✓, × 9, × 10, + 10 |
| 5 | keten `× k` open, dan `+ r` gevraagd (r 1 … 9) | `6 × __ + 3 = 27` → 4 | `6 × 4 __ = 27`: + 3 ✓, + 9, − 3, + 4 |

**Afleiders (de echte slips):**
- groep 4: twee buurtafels aan één kant OF eromheen (`zijde` uit het zaad: −2/−1, −1/+1, +1/+2 —
  zo is de middelste ×-poort niet altijd de goede), en de plus voor de keer met een getal dat óók
  op een foute ×-poort kan staan (`+ 7`, `+ 8`): het dubbele getal verraadt niets.
- groep 5: een tafel te laag gerekend (`+ 9`: 6 × 3 = 18, 27 − 18), te hoog (`− 3`: 6 × 5 = 30),
  één ernaast (`+ 4` / `+ 2`).
- groep 3: de buren (`+ 3`, `+ 4`) en de verkeerde kant (`− 5`).
- getal: de som als plus gelezen (42 − 6 = **36**; groep 5 27 − 3 − 6 = 18; groep 3 het doel
  zelf) en twee buren aan de kant van het zaad; `min 1, max 99`.
- Precies één poort maakt T; geen poort stuurt meer pups terug dan er zijn
  (`test_precies_een_poort_klopt`, N 1 … 8, 60 dagen, drie groepen).

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🚪 Poortjes` |
| briefje | `🚪 Stuur de pups door de poort` (6 woorden) |
| kaart kies | `🚪 Welke poort maakt er 42 van?` (7 woorden, ≤ 32 tekens; "maakt er 42" alleen las raar) |
| kaart getal | `🚪 Welk getal hoort in de poort?` (7 woorden, 31 tekens) |
| regel 2 | `6 __ = 42` · `6 × __ = 42` · `6 × 4 __ = 27` · `6 × __ + 3 = 27` |
| strook | `🚪 × 7`, `🚪 + 7`, `🚪 − 2` (titel "kies een poort") |
| slot | `🎉 42 pups vieren feest!` |
| zonder gasten | `🛏 nog geen gasten` |

🚪 🐶 🎉 🛏 stonden al in `fonts/tekens.txt`; `−` is U+2212, `×` U+00D7.

## 5. Beslissingen (en het alternatief)

- **Eén vraag per beurt, kies en getal om en om** (dag + nr).  Alternatief: beide in één beurt
  (twee kaarten) — langer dan 3 minuten met de optocht, en R1 is zo ook gehaald.
- **De pups zijn bezoekers, niet de gasten**: S = N + 0 … 2 houdt de schaalregel en laat ook bij
  N = 1 een echte tafel zien (S ≥ 3).  Alternatief S = N: bij N 1 of 2 is `× k` triviaal.
- **De poorten in het grote beeld, niet in de tuin**: vier poorten met leesbare bordjes en tot 90
  pups passen niet tussen tobbe, hinkelpad en de andere spellen van de tuin.  In de tuin staat
  alleen de heg met één poortje (rustspul + ingang).
- **Groep 4 k 3 … 9**: × 2 en × 10 zijn te makkelijk als gevraagde tafel; × 10 mag wel als foute
  poort.  Groep 5 hetzelfde bereik, met de + r erachter (T ≤ 90).
- **Een misser speelt niets af**, ook niet "de pups trekken zich terug achter de heg" uit het
  onderzoek: zelfs dat verraadt welke poorten niet kloppen.
- **De `[probe] poortjes`-regel** noemt het antwoord (`goed=`) pas als de vraag af is.
- **Groep 5 loopt in twee stappen**: eerst door de open `× k`-poort onderaan, dan naar de gevraagde
  poort (niet schuin door de onderste heg).

## 6. Bestanden

`games/poortjes/spel.tscn`, `spel.gd` (het spel), `beurt.gd` (`PoortjesBeurt`, de som, puur),
`bord.gd` (`PoortjesBord`, het grote beeld: tafel en vlag boven, de heg met de poorten en hun
bordjes in de volgorde van de strook, de pups onder; groep 5 twee heggen), `modellen.gd`
(`PoortjesModellen.heg`, het voxelmodel `poortjes_heg`), `test_poortjes.gd` (19 tests).  Geen
gedeeld bestand veranderd: de heg is een rustspul van het spel zelf (`definitie().rust`).

De `kies`-kaart heeft eigen keuzes: haar som `6 __ = 48` staat met het gat als lijntje op de kaart
(een vakje tekent `ui/kaart.gd` alleen bij een `goed: n` kaart); de `getal`-kaart tekent het vakje
in het gat: `6 × [ ] = 42`.
