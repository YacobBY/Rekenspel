# Godot-spec — games G: De gekke wasmachine (`machine`, wasserij)

Geschreven 2026-12-11 (golf 3).  Bron: `MINIGAMES-RESEARCH.md` §1 #10, het deel "De Raadmachine"
(een functiemachine), opgetild naar eind groep 4 (band 4, de vloer) en groep 5 (band 5).  De regels
zijn die van games-b.md §0, HOTEL.md §9 en AGENTS.md §1/§5: elk getal ligt in de wereld, één tik op
een strook van vier, een misser is alleen het teleurgestelde dier met `🔄 Nog een keer`
(`Ui.misser`) en dezelfde vraag, geen hulp, één ster voor meedoen.  `core/sommen.gd` blijft bevroren:
de som staat in `games/machine/beurt.gd` (`MachineBeurt`, puur en statisch, leest alleen
`Sommen.Prng`).  Vorm gekopieerd van `snoeppot` (games-f-snoeppot.md).

**Domein.**  Een regel afleiden en toepassen ("pijlentaal", de functiemachine; kerndoel 15C
algoritmisch denken).  Dat zat nog nergens: de andere spellen geven de bewerking, hier zoekt het kind
haar zelf.  Het grapje: een wasmachine "eet sokken" — bij `− k` komen er minder uit, bij `× k` meer.

## 1. De plek

- **Kamer:** de wasserij (etage −1).  De eerste wasmachine van de kamer (decor `wasmachine` op
  x 14, z 7, tegen de achterwand; `World.mik("wasmachine")` vindt die) is de gekke machine: geen
  nieuw meubel, geen gedeeld bestand.  Het dier van de beurt staat op (24, 22), rechts voor de
  machine, zodat het de deur niet bedekt.
  Besluit: de bestaande machine gebruiken; alternatief was een eigen rustspul op de tegelvloer
  (dan een regel in `tmp/golf3/plekken.md` en een `mijd` in `rooms.gd`).
- **Ingang:** `🧦 Wasmachine` op die machine; `unlock: N ≥ 1`.  **Taakbriefje:**
  `🧦 Ontdek de regel van de wasmachine` (5 woorden, prio 6, wasserij).

## 2. De beurt (wat het kind ziet en doet)

1. Het dier van de beurt (een gast met een bed; het dier van de spelbalk gaat voor) loopt naar de
   machine (`ctx.wacht_op`).
2. De machine komt **groot** in beeld (`kind: "eigen"`, geen knop): een wasmachine met een trechter
   bovenop (IN) en een bak ervoor (UIT).  Op de zijkant hangen **twee briefjes die blijven staan**
   (de voorbeelden): `3 🧦 → 21 🧦` en `5 🧦 → 35 🧦` — een stapeltje met zijn getal erin, een
   stapeltje met zijn getal eruit.  Het bord met de regel op de machine is een **?**.
3. De derde stapel ligt in de trechter met zijn getal (vraag "uit"), of de bak staat vol met een
   getal en de trechter is leeg met `?` (vraag "in", groep 5).
4. Eén kaart, `reken: true`, met vier EIGEN keuzes (`beurt.keuzes`, `dutje_keuzes`):
   - vraag uit: **`🧦 Wat komt eruit als er 8 ingaan?`** (8 woorden, de vraag eerst; fix 2026-12-11);
   - vraag in: **`🧦 Wat gaat erin als er 56 uitkomen?`** (8 woorden, de vraag eerst).
5. **Fout:** de machine trilt één tel symmetrisch (geen kant, geen getal), stopt, niets komt eruit.
   `Ui.misser` (dier sip, `🔄 Nog een keer`, strook even dicht, het dutje telt mee), `missers + 1`;
   dezelfde vraag met dezelfde vier getallen in dezelfde volgorde.
6. **Goed:** `ctx.reken_goed()` (één keer), ✓, `ja`, `ctx.state.tel(missers == 0, ms)`, dan pas:
   de machine draait (sop, bubbels), de stapel komt eruit met zijn getal, het bord toont de regel
   (`regel_bord`: `× 7`, `+ 17`, `− 13`, `× 7 + 3`), het dier krijgt zijn schone sokken (blij);
   `ctx.taak_klaar` (één ster per dag), na 2,4 s sluit het spel zich.

**R1:** reken 1 (of 1 + missers), spel 0 per groep 3/4/5 en elke N — de opening niet meegeteld;
lopen, draaien en sluiten gaan vanzelf (`test_rekenaandeel`, echte `Reken.beurt()`).

**R2 / `ctx.data()`:** de beurt bewaart alleen haar stand: `{gast, n, band, dag, nr, missers, ster,
klaar}`; de machine, de voorbeelden en de strook komen uit `MachineBeurt.maak(n, band, dag, nr)`.
Een vraag met een misser komt onveranderd terug na ⬅ Terug, herladen (JSON), `Hotel.morgen()`, een
andere groep of N en de dierwissel.  Vóór het goede antwoord: geen ster, geen vinkje, geen regel op
het bord, geen uitkomst.

## 3. De som (`beurt.gd`)

`maak(n, band, dag, nr = 0)`; het zaad is `ZAAD·31 + dag·977 + nr·7919 + band·53 + N·7`.

| groep | soort | regel | in | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | plus | + k, k 2 … 5 | N + 5 … N + 7 | 2 → 6, 6 → 10; **8 → 12** |
| 4 | keer (½) | × k, k 2 … 10 (alle tafels) | 2 + N div 2 … +4 (≤ 10), de dag kiest | 3 → 21, 5 → 35; **8 → 56** |
| 4 | plus (¼) | + k, k 6 … 19 (geen 10), over het tiental | 7N + 10 … 7N + 19 | 4 → 21, 15 → 32; **47 → 64** |
| 4 | min (¼) | − k, k 6 … 19 (geen 10), met lenen | 7N + 20 … 7N + 29 | 25 → 12, 38 → 25; **52 → 39** |
| 5 | twee (½) | × k + r, k 2 … 9, r 1 … 9 | idem | 2 → 17, 4 → 31 (voorbeelden 1 of 2 uit elkaar); **6 → 45** |
| 5 | terug (½) | × k, k 3 … 9, omgekeerd | idem (dus het antwoord wisselt per dag) | 3 → 21, 5 → 35; **56 → 8** |

- **Schaalregel:** bij keer/twee/terug is de ingang `min(10, 2 + N div 2 + 0 … 4)` (fix 2026-12-11:
  was N + 2, zodat "terug" bij vijf gasten altijd 7 gaf); bij plus/min groeit de ingang met 7·N.
  Geen som vaker dan 6 keer in 60 dagen bij een vaste N (`test_de_dag_kiest_de_invoer`).  Alle antwoorden en keuzes 1 … 100 (groep 3: … 30).
- **Eén regel:** twee voorbeelden leggen de regel vast — onder `× m`, `+ d`, `− d` (groep 5 ook
  `× m + s`) past precies één (`test_de_twee_voorbeelden_leggen_de_regel_vast`).  × k past nooit
  ook als + d (alleen bij × 1); twee punten bepalen × k + r helemaal.
- **De afleiders (klassieke vergissingen, in deze volgorde, ≥ 1, ≤ plafond, verschillend):**
  - keer: opgeteld i.p.v. keer (8 + 7 = 15), een rij te veel (63) of te weinig (49), het eerste
    voorbeeld als "+ d" gelezen (8 + 18 = 26), ±10, ±1;
  - plus: het tiental vergeten (54), verkeerd om (47 − 17 = 30), ±1, +10;
  - min: niet geleend (49), per cijfer de kleinste van de grootste (52 − 13 → 41), verkeerd om
    (65), −10, ±1;
  - twee: + r vergeten (42), een rij te veel (52) of te weinig (38), "+ d" gelezen, ±10, ±1;
  - terug: de buren in de tafel (9, 7), het regelgetal k zelf, het eerste voorbeeld als "+ d"
    teruggerekend (56 − 18 = 38), ±2, ±3.
  Bijvullen met buren met hetzelfde laatste cijfer (± 10, 20, 30), dan ± 1 … 24.
  **Plek (fix 2026-12-11):** hoeveel van de drie foute getallen ONDER het antwoord liggen (0 … 3,
  elk even vaak) komt uit het zaad van de beurt (`plek_onder`); per kant de vergissingen eerst, en
  nooit een getal waarvan het spiegelbeeld rond het antwoord al gekozen is — het antwoord ligt dus
  nooit precies midden tussen twee keuzes en zijn rang onder de vier verraadt niets
  (`test_de_plek_verraadt_het_antwoord_niet`: elke plek en elke rang 15–35 %).  Het voorbeeld
  hierboven (× 7, 8 in) geeft dus niet meer altijd [15, 63, 49]: 63 en 49 samen kan niet.
  **Niets van de machine** (review 2026-12-11): een fout getal is nooit een getal dat al op de
  machine staat (`op_het_bord`: de voorbeelden in en uit, en het gegeven getal) — een foute 35
  naast het briefje `5 ▸ 35` viel weg te strepen zonder de regel te zoeken.  Getest voor elke beurt
  en na een dutje (`test_geen_foute_keuze_staat_op_de_machine`); geen vormregel van de strook alleen
  wint meer dan 40 % (`test_de_vorm_van_de_strook_verraadt_niets`, ook na een dutje).
- **Strook:** de vier getallen in een vaste volgorde uit het zaad (`schud`); het goede getal staat in
  groep 4 op elke plek.  Na een dutje (`keuzes_na_dutje(b, wissel)`): het antwoord met de volgende
  drie vergissingen (oneven aantal dutjes) of de oude drie (even), in een eigen vaste volgorde.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🧦 Wasmachine` |
| briefje | `🧦 Ontdek de regel van de wasmachine` |
| kaart (uit) | `🧦 Wat komt eruit als er %d ingaan?` |
| kaart (in) | `🧦 Wat gaat erin als er %d uitkomen?` |
| strook | `🧦 56`, … (titel "kies een getal") |
| bord na goed | `× 7`, `+ 17`, `− 13`, `× 7 + 3` |
| zonder gasten | `🛏 nog geen gasten` |

🧦 (1F9E6) stond al in `fonts/tekens.txt`; × en − zijn Nunito.  Nooit "raden": het kind ontdekt.

## 5. Bestanden

`games/machine/beurt.gd` (de som, puur), `spel.tscn` + `spel.gd` (het spel), `bord.gd`
(`MachineBord`, het grote beeld, `kind: "eigen"`, vast, prio 20, geen knop: alles getekend —
sokken en pijlen zijn vormen, alleen de getallen zijn tekst), `test_machine.gd` (16 tests).
Geen eigen voxelmodel nodig (de kamer heeft de machine al).  Het bord staat naast (rechts van)
dier en machine, erboven of eronder — de grootste plek wint, nooit over de kaart of de strook
(gemeten: 1024×768 427×316, 768×1024 384×284, 360×740 299×222, 740×360 229×170).

## 6. Besluiten en open punten

- Eigen keuzes i.p.v. `goed: n` (`ui/afleiders.gd`): de vergissingen zijn per regel anders
  (opgeteld i.p.v. keer, niet geleend); `afleiders.vier` kent alleen buren.  Alternatief: `goed: n`
  met `liever` — dan kan het dutje-mechaniek de vergissingen niet sturen.
- Groep 5 "terug": antwoord 3 … 10, de strook dicht bij elkaar (buren in de tafel).  Alternatief:
  slepen van precies zoveel sokken in de trechter (productie i.p.v. strook, research §7.4) — te
  groot voor deze golf.
- Groep 4 × k kiest ook × 2 en × 10 ("alle tafels"); × 1 nooit (dan past ook + 0).
