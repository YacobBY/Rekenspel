# Godot-spec — games G: De zonnebloem (`groei`, kas)

2026-12-15, het open curriculumpunt "lengtes" (IDEAS.md, AGENTS.md §9).  Domein: **meten — lengte
aflezen in cm, verschil van twee lengtes, meters en centimeters**.  Code:
`games/groei/beurt.gd` (`GroeiBeurt`), `spel.gd`, `modellen.gd`, `bord.gd` (het grote bord,
`GroeiBord`), `test_groei.gd`; vorm van `feesttafel`.  Leerlijn `meten` (`hotel/leerlijnen.gd`).

## 1. De kamer

De kas (etage 0).  In de achterhoek staat al de grote pot zonnebloemen (decor `zonnebloem`,
x 6 z 6, pot x 2..9).
- **In rust**: niets extra.  De ingang `📏 Zonnebloem` hangt aan de pot zelf (`hoog 30`).
- **In de beurt**: één model `groei_lat` op (11, 2): een rood-wit gestreepte meetlat van 36
  voxels tegen de achterwand, tussen de pot en de eerste moesbak (x 13..43).  Pas na het laatste
  goede antwoord staat er een gieter bij, vóór de pot (rond (5, 12)).  Geen `mijd`, geen gedeeld
  bestand aangeraakt: de lat staat er alleen tijdens de beurt.
- Taak/prikbordkaartje `📏 Meet de zonnebloem` (prio 6) pas als er een gast met een bed is.
  Geen `wens`.

## 2. De dieren

Het dier van de beurt (`ctx.speelt`, spelbalk gaat voor) is **de tuinier**: hij staat rechts
vóór de pot (18, 18), voor het linkereind van de moesbak, nooit vóór de bloem.  Bij een misser
is híj sip (`Ui.misser`).  Aan het eind springt hij blij (`bouncy`).

## 3. De beurt

1. De tuinier loopt naar de pot (`ctx.wacht_op`).  Het **grote bord** (`kind: "eigen"`,
   plaatsing als `FeesttafelBord`) toont de lat van voren, met de bloem ernaast en een lijn van
   de bovenkant van de kop naar de lat.
   - groep 4: lat tot 100 cm, een getal per 10 (bij weinig plek per 20), een streepje per 5, en
     een **vergroting** van 30 cm rond de kop (begint op een tiental) met een streepje per cm en
     een getal per tiental.
   - groep 5: lat tot 2 m, alleen `0`, `1 m`, `2 m` als getal, streepjes per 10 en 50 cm, een
     **bordje in de grond** onder de bloem: `1 m 35 cm`.
2. **Kaart 1** (`goed: n`, `liever`, `min 1`, `max_getal`, `spreid`, zaad = dag en nummer):
   groep 4 `📏 Hoe lang is de zonnebloem?` → H (47); groep 5 `📏 Hoeveel cm is 1 m 35 cm?` → 135.
3. **Fout:** `Ui.misser` (tuinier sip, `🔄 Nog een keer`), `pog`/`missers + 1`; niets verschuift,
   geen gieter, geen hulp, dezelfde vier getallen.
4. **Goed:** ✓, `ja`; dan **kaart 2**:
   groep 4: de vergroting gaat weg; het streepje van eerder komt erbij (gestippelde lijn) en
   twee labels `eerst 47` en `nu 63` — **geen cm-streepjes**, dus het verschil is niet te tellen,
   alleen uit te rekenen: `🌱 Hoeveel cm is hij gegroeid?` → 16.
   groep 5: een tweede, kleinere bloem met een eigen bordje (`48 cm` of `1 m 12 cm`), het
   bordje van de grote zegt nu `135 cm`: `📏 Hoeveel cm is de grote langer?` → 87.
   Fout: als 3.
5. **Goed:** kaart `💦 De zonnebloem krijgt water` — in de wereld staat de gieter bij de lat,
   op het bord giet hij vier keer (0,45 s, `plop`, blauwe spetters bij de pot) en de kop wordt
   iets groter.
6. Eindkaart `✨ De zonnebloem groeit flink!`, `hoera`, `ctx.state.tel(missers == 0, ms)` één
   keer, één ster (`ctx.taak_klaar("groei")`), 3 s later dicht.

**R1:** elke groep reken 2, spel 0 (elke tik is een antwoord; lopen, gieten, sluiten gaan
vanzelf).  Met een misser 3/0.  **R2:** niets vóór een goed antwoord (geen gieter, geen water,
geen ster); een vraag met een misser (`pog > 0`) komt onveranderd terug na ⬅ Terug, herladen,
`Hotel.morgen()`, andere N of band en de dierwissel — de beurt komt uit de bewaarde N, band, dag
en nummer.  Geen `ctx.reken_goed()`: beide kaarten zijn `goed: n`-stroken.

## 4. Het rekenen

`GroeiBeurt.maak(n, band, dag, nr)`, zaad `Sommen.Prng.new(52817 + dag·37 + n·11 + band +
nr·7919)`, N = `State.n_gasten()` 1..8, `nr` = de beurten die al af zijn (`beurt_nr`).
De schaalregel T = k·N + r: groep 4 H = 6·N + 30 + (0..9), groep 5 H = 8·N + 100 + (0..19).

| groep | lat | kaart 1 | kaart 2 | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | 100 | aflezen, H = 3·N + 20 + r | groei binnen het tiental | 38 − 35 → **3** |
| 4 | 100 | aflezen, H nooit op een tiental (en geen 9: er moet geleend kunnen worden) | H − G over het tiental, 11..29, G ≥ 10, nooit op een tiental | 63 − 47 → **16** |
| 5 | 200 | `1 m 35 cm` in cm | H − K, K 30..H − 11 (onder of boven de meter), lenen waar het kan | 135 − 48 → **87** |

**Niets op het bord is het antwoord** (`test_het_bord_verklapt_niets`): bij kaart 1 staat er geen
getal bij de kop (H is nooit een tiental; groep 5 schrijft m en cm, nooit `135`); bij kaart 2
nooit G = H − G (38 − 19: het label `eerst 19` was het antwoord) en in groep 5 nooit K = H − K of
een getal op een bordje dat het verschil is (`1 m 19 cm` bij 138 − 119).  Past bij een hoogte
geen groei (38 heeft alleen 19), dan wordt de bloem een cm kleiner.

**Afleiders** (`liever`, drie, > 0, ≤ 199, nooit het antwoord, geen dubbele):
- aflezen: een tiental te veel, terugtellen vanaf het volgende tiental, één streepje mis →
  47: 57, 43, 46.
- gegroeid: per kolom het kleinste van het grootste, het lenen vergeten, de buur →
  63 − 47: 24, 26, 15.
- in cm: de meter als 1 (1 + 35), een tiental te veel, de meter vergeten → 135: 36, 145, 35 (niet ook
  125: 125, 135, 145 verraadt het midden — review 2026-12-15); bij `1 m 8 cm`:
  9, 18, 180.
- langer: het lenen vergeten, de meter vergeten (35 − 48 → 13) of per kolom (boven de meter),
  de buren → 135 − 48: 97, 13, 86 (niet ook 77: 77, 87, 97 verraadt het midden —
  review 2026-12-15).
**De plek van het antwoord**: elke kaart zet `spreid: true`; over N 1..8 × 60 dagen staat het
antwoord per groep en kaart op elke plek in 10–45 % van de beurten
(`test_de_plek_van_het_antwoord_wisselt`).  Het plafond (`max_getal`) gaat nooit boven 200.

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Hoe lang is de zonnebloem?" (📏) · "Hoeveel cm is hij gegroeid?" (🌱) · "Hoeveel cm is %s?"
(📏, met `1 m 35 cm`) · "Hoeveel cm is de grote langer?" (📏) · "De zonnebloem krijgt water"
(💦) · "De zonnebloem groeit flink!" (✨) · bord `eerst %d`, `nu %d`, `%d m`, bordjes `48 cm`,
`1 m 35 cm`, `135 cm` · wolk "🛏 nog geen gasten" · knop `📏 Zonnebloem` · taak
`📏 Meet de zonnebloem`.  **Geen 🌻 in `fonts/tekens.txt`**: de meetvraag is 📏, het groeien 🌱
(beide al in de lettertypen); `Ui.mist_tekens` = [] voor elke zin (getest).

**Bewaren.**  `spel.groei.stand = {gast, dag, N, band, nr, stap: v1|v2|giet|af, giet, pog,
missers, ster}` (JSON-floats worden ints), `spel.groei.beurt_nr`.  Een beurt in `giet` komt ook
na een nieuwe dag, een andere N of groep terug en eindigt met haar ster.

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **Een vergroting naast de lat** (groep 4): een lat van 100 cm met een streepje per cm is op een
  telefoon 2 px per cm; in de vergroting is een cm 6–15 px.  Alternatief: alleen een stuk lat.
- **Kaart 2 zonder cm-streepjes**: anders telt een kind 16 streepjes en rekent niet.
- **Groep 5 "hoeveel langer"**, niet "samen": twee bloemen naast elkaar optellen is geen echte
  vraag.  Alternatief: een bloem op een kist (`samen`), ≤ 200.
- **📏 i.p.v. 🌻** (niet in de font-subset; die bouwen we niet opnieuw).
- **De bloem wordt na het water niet langer, alleen voller** (een grotere kop): een nieuwe hoogte
  zou de labels `nu 63` / `135 cm` laten liegen.

## 7. Tests (`games/groei/test_groei.gd`, 19)

Fase 1 (puur): `test_groep4_aflezen_en_groeien`, `test_groep5_meters_en_centimeters`,
`test_groep3_binnen_het_tiental` (elke N 1..8 × 60 dagen: determinisme, schaalregel, drie
afleiders, de echte strook met het antwoord precies één keer, alles ≤ 200),
`test_de_plek_van_het_antwoord_wisselt`, `test_een_tweede_beurt_op_een_dag_is_een_andere`,
`test_het_bord_verklapt_niets`, `test_zinnen_volgen_de_tekstregels`.
Fase 2: `test_de_lat_bakt` (niet in de pot of de moesbak), `test_aanmelding`,
`test_een_beurt_in_groep_4` (misser: sip, 🔄, niets erbij; goed: `ja`, gieter, vier keer water,
`hoera`, één ster, één `tel`, dicht), `test_een_beurt_in_groep_5`, `test_een_beurt_in_groep_3`,
`test_niets_voor_een_goed_antwoord`, `test_herladen_geeft_dezelfde_vraag` (ook midden in het
gieten), `test_een_gemiste_vraag_komt_onveranderd_terug` (⬅ Terug, `Hotel.morgen()`, band, N,
dierwissel — beide vragen), `test_een_goed_antwoord_blijft_staan`, `test_zonder_gasten`,
`test_op_vier_schermen` (groep 4 en 5: bord groot genoeg, niet over tuinier, kaart of strook),
`test_rekenaandeel` (echte Rekenwacht, `Reken.beurt()`).
