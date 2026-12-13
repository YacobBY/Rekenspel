# Godot-spec — games G: Eendjes vissen (`eendjes`, zwembad)

Geschreven 2026-12-11 (golf3).  Bron: `MINIGAMES-RESEARCH.md` §3 "Eendjes vissen" (de kermis:
elk dier vist een eendje met een getal eronder, tel de getallen op, een prijzenplank per niveau),
opgetild naar **eind groep 4** (band 4, de vloer) en **groep 5** (band 5).  Geen port: alles is
nieuw.  De regels zijn die van AGENTS.md §1/§5 en HOTEL.md §9: elk getal ligt in de wereld, één
tik op een strook van vier, een misser is alleen het teleurgestelde dier met `🔄 Nog een keer`
(`Ui.misser`) en dezelfde vraag, geen hulp, één ster voor meedoen.  `core/sommen.gd` blijft
bevroren: de som staat in `games/eendjes/beurt.gd` (`EendjesBeurt`, puur en statisch, alleen
`Sommen.Prng`).

**Domein.**  Meer dan twee getallen optellen met **handige paren** (27 + 13 = 40) en, in groep 5,
verdubbelen over de tien (2 × 37 = 74).  Het zwembadspel zelf is een getallenlijn; de post sorteert
tientallen; sterren telt patronen.  Optellen van drie of vier getallen zat nog nergens in.

## 1. De plek

- **Kamer:** het zwembad (etage 0).  **Rustspul** `rust_ee_plank` (model `eendjes_plank`): de
  **prijzenplank** op het gras rechtsvoor, (112, 82), in `plekken.md` geclaimd als x 105..119,
  z 79..85 — los van de start (12, 56), de finish (116, 56), het hek en de rozenboog.  Op de plank
  de drie prijzen: 🎈 ballon, 🧸 beer, 👑 kroon.  De ingang `🦆 Eendjes vissen` hangt eraan
  (`hotspot.rust`), `unlock: N ≥ 1`.
- **Takenbriefje:** `🦆 Vis de eendjes` (prio 6, zwembad).
- Tijdens de beurt drijven 3–4 badeendjes (`eendjes_eend`, geel; één goud in groep 5) in het bad,
  rechts van het dier (x 50, 64, 78, 92; in het water z 28..36, gevist op het dek z 49).  Ze gaan weg bij `stop()` (decor van het spel).
- Geen gedeeld bestand: de plank komt via `definitie().rust` en `modellen` (zoals de snoeppot).

## 2. De beurt (`spel.gd`, `beurt.gd`)

1. Het dier van de beurt (een gast met een bed; het dier van de spelbalk gaat voor,
   `ctx.voorkeur`) loopt naar de rand van het bad (36, 53) (`ctx.wacht_op`).  Vanzelf: geen tik.
2. Het dier **vist** de eendjes één voor één (`kijk`): het eendje springt op de rand voor zijn poten en het
   getal onder het eendje komt erbij (`getal_tag`, groep 5 het gouden eendje als `✨ 23`).  0,6 s
   per eendje, in rustmodus meteen.  Pas als ALLE eendjes liggen komt de kaart.
3. **Groep 5 eerst:** kaart `✨ Gouden eend telt dubbel: hoeveel?` met somregel `2 × 23 =`,
   strook van vier (`goed: 46`).  Goed: het label van het gouden eendje wordt `46`.
4. **Kaart:** `🦆 Hoeveel punten zijn het samen?` (6 woorden, 32 tekens), somregel met de getallen
   in de volgorde van het vissen (`13 + 17 + 34 =`; groep 5 met het dubbele erin:
   `14 + 46 + 76 + 12 =`), strook van vier (`goed: T`, `ui/afleiders.gd` met `liever`).  Het zaad
   van de strook is `hash("ee_" + kaart-id) % 100003 + dag·17 + nr·29` met de EIGEN dag en het
   EIGEN beurtnummer van de beurt.
5. **Fout:** de centrale misser van de `goed`-strook (het dier sip, `🔄 Nog een keer`, de strook
   even dicht, het dutje telt mee), `missers + 1` in `ctx.data()`.  Er gebeurt niets anders:
   geen eendje beweegt, geen prijs, geen getal.  Dezelfde kaart, dezelfde vier getallen.
6. **Goed (laatste kaart):** ✓, `ja`, `ctx.state.tel(missers == 0, ms)`.  Dan pas de
   **prijzenplank**: het dier van de beurt krijgt de prijs van zijn niveau (wolkje
   `🎈 Een ballon!` / `🧸 Een knuffelbeer!` / `👑 De gouden kroon!`, `hoera`), de vissers zijn
   blij, de eendjes springen terug in het bad.  `ctx.taak_klaar` (één ster per dag), na 2,4 s
   `ctx.sluit()`.  De prijs is een feestje, geen kledingstuk (geen opslag, geen winkelitem).

**R1** (de opening niet meegeteld; lopen, vissen, prijs en sluiten gaan vanzelf):

| groep | reken | spel |
|---|---|---|
| 3, 4 | 1 (+1 per misser) | 0 |
| 5 | 2 (+1 per misser) | 0 |

Bewezen met de echte `Reken.beurt()` per groep, N = 1 en N = 8 (`test_rekenaandeel`).

**R2:** `ctx.data()` bewaart `stand`: gasten (de vissers), dag, N, band, stap (`vis`/`dubbel`/
`samen`/`klaar`), missers, t0, ster, nr.  De eendjes en de kaarten komen uit
`Beurt.maak(N, band, dag, nr)` met de EIGEN N/band/dag van de beurt, dus herladen, ⬅ Terug, een andere
taakkaart, `Hotel.morgen()`, een andere groep of een gast minder veranderen een open vraag niet.
`nr` = de hoeveelste beurt van die dag (`beurt_nr` in `ctx.data()`, opgehoogd na een afgeronde
beurt; review golf3: een tweede beurt op één dag was dezelfde som met dezelfde strook — onthouden,
niet opgeteld, en dat voedde het adaptieve signaal met een nep-snelle goede beurt).
Vóór het goede antwoord: geen ster, geen vinkje, geen prijs.  Een goed dubbel (groep 5) blijft
staan: na herladen komt meteen de tweede kaart.

## 3. De som (`beurt.gd`)

Eén schaalregel: N geeft het aantal eendjes en de grootte van het totaal.

| groep | eendjes | totaal | opbouw | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | 3 | 10 + c, 12..19 | paar tot 10 + los getal 2..9 | `7 + 5 + 3 = 15` |
| 4, N ≤ 3 | 3 | 7·N + 36 + r (r 0..8) | paar tot 30/40/50 + los getal (nooit een heel tiental) | N 3, dag 5: `13 + 17 + 34 = 64` |
| 4, N ≥ 4 | 4 | 3·N + 50 + 3·r (r 0..9, over drie tientallen), ≤ 100, nooit een heel tiental | één paar + twee losse eendjes | N 6, dag 5: `23 + 16 + 17 + 21 = 77` |
| 5 | 3–4 | 14·N + 86 + r, ≤ 200 | paar + (los) + goud ×2 | N 6, dag 5: `2 × 23`, `14 + 46 + 76 + 12 = 148` |

- Elk handig paar: twee getallen van twee cijfers waarvan de enen samen 10 zijn (over de tien:
  17 + 23).  Alle eendjes van één beurt hebben een eigen getal, 11..89 (groep 3: 1..9).
- De volgorde van het vissen is geschud: een paar ligt niet altijd naast elkaar — het kind zoekt het.
- Het gouden eendje is nooit een tiental (verdubbelen gaat dan vaak over de tien: 2 × 37 = 74).
- **Afleiders (`liever`, de klassieke fouten):** samen: ÉÉN tien, T − 10 of T + 10 (de tien van
  een paar vergeten of dubbel; de dag kiest), T − het laatste of het eerste eendje (een eendje
  vergeten), T + het kleinste eendje (een eendje dubbel geteld); groep 5: T − g (goud maar één keer
  geteld).  Dubbel: g (niet verdubbeld), alleen de tientallen verdubbeld (2 × 23 → 43), alleen de
  enen (→ 26), en ÉÉN tien: 2g − 10 (de tien vergeten, enen ≥ 5) of 2g + 10.  Er liggen missers aan
  BEIDE kanten van het antwoord, maar **nooit T − 10 én T + 10 op één strook** (review golf3: dan
  is het antwoord "het middelste van drie met dezelfde eindcijfers"): de kant zonder de tien krijgt
  eerst twee eigen missers (zo nodig een stap 1..9 uit het zaad van de beurt), zodat
  `Afleiders._gespreid` daar pas aan de andere tien toekomt als de hele strook aan die kant ligt
  (`EendjesBeurt._een_tien`, `test_nooit_beide_tientallen_op_de_strook`).
  Elke kaart vraagt `spreid: true` (blinde controle 2026-12-11: zonder stond het antwoord nooit
  links en in 52–56 % op het derde vakje): de plek van het goede getal op de strook komt uit het
  zaad (eerste/tweede/derde/laatste, elk even vaak, 15–35 % in de test over N 1..8 × 60 dagen),
  per kant eerst de genoemde missers, dan buren.  Zelfde zaad, zelfde strook (R2).  Strook binnen
  1..100 (groep 4), 1..299 (groep 5).  `aantal` in de beurt = het aantal eendjes dat echt gemaakt
  is (groep 3 maakt er altijd drie).
- **Prijs** (altijd één, hoger = mooier): groep 4 < 60 🎈, < 80 🧸, anders 👑; groep 5 < 120, < 160;
  groep 3 < 14, < 17.  Meer gasten → groter totaal → een mooiere prijs.  Bij de prijs vonkt de
  prijzenplank even (de prijs komt van de plank, review golf3).
- **Vier eendjes (groep 4, N ≥ 4):** één handig paar en twee losse eendjes waarvan de som zijn
  enen houdt, dus het totaal is nooit een heel tiental (review golf3: met twee paren was het totaal
  altijd een tiental, bij N 5 elke dag 70); per N over 60 dagen minstens 8 verschillende totalen
  over minstens drie tientallen (`test_groep4_het_totaal_wisselt_per_n`).

**Beslissingen (eigenaar kan overrulen):** (a) groep 5 krijgt het dubbele als EIGEN kaart vóór het
totaal, i.p.v. `14 + 2 × 23 + 76 + 12` op één regel: zo geen voorrangsregel en één rekenstap meer
(R1 ruimer).  (b) Het vissen gaat vanzelf (geen tik per eendje): een tik per eendje zou 4 spel-tikken
tegen 1 reken-tik zijn (R1); en ÉÉN dier vist alle eendjes i.p.v. elke gast één (de research):
vier dieren laten lopen en wachten is breekbaar en voegt geen rekenen toe.  (c) De prijs is alleen een feestje, geen item in de kast: een item zou
de winkels en de kast raken.  (d) De ingang hangt aan een eigen rustspul (de prijzenplank), niet
aan het startblok van `zwembad`, zodat het zwembadspel onaangeroerd blijft.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🦆 Eendjes vissen` |
| briefje | `🦆 Vis de eendjes` |
| kaart groep 5 | `✨ Gouden eend telt dubbel: hoeveel?` + `2 × 23 =` |
| kaart | `🦆 Hoeveel punten zijn het samen?` + `13 + 17 + 34 =` |
| strook | `🦆 60`, … (titel "de eendjes") |
| prijs | `🎈 Een ballon!` · `🧸 Een knuffelbeer!` · `👑 De gouden kroon!` (`🎁 Een prijs van de plank!`) |
| zonder gasten | `🛏 nog geen gasten` (wolkje, dan dicht) |

Elk teken staat in `fonts/tekens.txt` (🦆 1F986, ✨ 2728, 🎁 🎈 🧸 👑 🛏).  🎣 en 🏆 staan er NIET
in: het spel gebruikt ze niet.

## 5. Bestanden

`games/eendjes/beurt.gd` (de som, puur), `test_eendjes.gd`; fase 2: `spel.tscn`, `spel.gd`,
`modellen.gd` (`EendjesModellen`: `eendjes_eend`, `eendjes_plank`).

## 6. Open

- De eendjes zijn klein in het brede bad op een telefoon; de getallen staan als `getal_tag` erboven.
- Twee beurten op één dag geven dezelfde eendjes (het zaad is N/band/dag); de ster telt één keer.
