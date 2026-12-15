# Godot-spec — games G: De pakjesweger (`weegpost`, postkamer)

2026-12-15, het open curriculumpunt "grammen" (AGENTS.md §9).  Domein: **meten — gewicht aflezen
op een ronde wijzerplaat, hele kilo's (eind groep 4) en grammen (groep 5), 1 kg = 1000 g**.  Code:
`games/weegpost/beurt.gd` (`WeegpostBeurt`), `spel.gd`, `modellen.gd`, `bord.gd` (het grote bord,
`WeegpostBord`), `test_weegpost.gd`; vorm van `groei`.  Leerlijn `meten` (`hotel/leerlijnen.gd`).
Niet hetzelfde als `weeg` (kas): daar een balans met gewichten (splitsen, kg); hier een
wijzerplaat met een schaalverdeling (aflezen tussen de getallen) en grammen.

## 1. De kamer

De postkamer (etage 0, 96 × 88).  Vóór de rechterhelft van de vakkenkast (x 7..89, z 1..11) is de
vloer vrij; daar staat de **pakjesweger** (model `weegpost_weger`, anker (70, 24)): een grijs
plateau (x 65..75, z 19..29) met een pakje erop, achteraan een paaltje met een grote ronde
wijzerplaat die naar de kamer kijkt (z 17..18, tot y 23).
- **In rust**: de weger staat er als rustspul (`definitie().rust`, id `rust_wp_weger`, zoals de
  lessenaar van `nota`); de ingang `📦 Pakjes` hangt eraan (`hoog 26`).
- **In de beurt**: dezelfde weger als eigen decor `wp_weger` (params `pakje`, `zegel`, `kar`).
  Pas na het laatste goede antwoord: een rode zegel op het pakje, rechts komt het postkarretje
  (x 78..93), het pakje gaat erop en het rijdt een stukje weg.
- `rooms.gd`: één `mijd` erbij, `{x 63..95, z 15..31}` (plateau + de rijbaan van de kar), achter
  de bestaande; geen andere kamerdata veranderd.
- Taak/prikbordkaartje `📦 Weeg de pakjes` (prio 6) pas als er een gast met een bed is.  Geen
  `wens`.

## 2. De dieren

Het dier van de beurt (`ctx.speelt`, spelbalk gaat voor) is **de klerk**: hij staat links van de
weger (56, 28), nooit vóór de wijzerplaat.  Bij een misser is híj sip (`Ui.misser`).  Aan het
eind springt hij blij (`bouncy`).

## 3. De beurt

1. De klerk loopt naar de weger (`ctx.wacht_op`).  Het **grote bord** (`kind: "eigen"`, plaatsing
   als `GroeiBord`) toont de weger van voren: rood lijf, grijs plateau met het pakje, een ronde
   wijzerplaat van 270° (0 linksonder, het maximum rechtsonder), een rode wijzer.
   - groep 4: 0 … 20 kg, getallen `0 5 10 15 20`, een lang streepje per kilo, een kort per halve.
   - groep 5: 0 … 2000 g, getallen `0 500 1000 1500 2000`, een streepje per 100 g, een kort per
     50 g.  Onder de as staat de eenheid (`kg`, `g`).
2. **Kaart 1** (`goed: n`, `liever`, `min` 1 | 50, `max_getal` 20 | 2000, `spreid`, zaad = dag en
   nummer): `⚖️ Hoeveel kilo is het pakje?` → 13 / `⚖️ Hoeveel gram is het pakje?` → 1350.
3. **Fout:** `Ui.misser` (klerk sip, `🔄 Nog een keer`), `pog`/`missers + 1`; niets verschuift,
   geen zegel, geen kar, geen hulp, dezelfde vier getallen.
4. **Goed:** ✓, `ja`; dan **kaart 2**.  Op het bord zijn de fijne streepjes weg (alleen de
   getallen blijven: tellen kan niet, rekenen wel), het pakje draagt nu een kaartje met wat
   kaart 1 vond (`13 kg`, `1350 g`), en rechts staat:
   - groep 4 **samen**: een tweede pakje `8 kg` — `📦 Hoeveel kilo zijn ze samen?` → 21;
   - groep 4 **zwaarder**: een lichter pakje `6 kg` — `📦 Hoeveel kilo is het grote zwaarder?` → 7;
   - groep 5 **tot**: een posttarief-bordje `tot 2 kg` — `📦 Hoeveel gram nog tot 2 kg?` → 650
     (onder de 850 g: `tot 1 kg`);
   - groep 5 **gram**: een tweede pakje `1 kg 300 g` — `📦 Hoeveel gram is 1 kg 300 g?` → 1300.
   Fout: als 3.
5. **Goed:** kaart `🛒 Het karretje haalt het pakje` — vijf stappen van 0,45 s: (1) de zegel
   (`sticker`, rode spikkels), (2) het karretje komt (`kar`), (3) het pakje gaat erop en de
   wijzer valt terug op 0, (4–5) het rijdt weg (`plop`).  In de wereld en op het bord tegelijk.
6. Eindkaart `✨ Het pakje gaat op reis!`, `hoera`, `ctx.state.tel(missers == 0, ms)` één keer,
   één ster (`ctx.taak_klaar("weegpost")`), 3 s later dicht.  Het bord gaat bij de eindkaart weg
   (zoals `knikkers`: op een liggende telefoon is er geen plek voor beide).

**R1:** elke groep reken 2, spel 0 (elke tik is een antwoord; lopen, zegel, kar, sluiten gaan
vanzelf).  Met een misser 3/0.  **R2:** niets vóór een goed antwoord (geen zegel, geen kar, geen
ster); een vraag met een misser (`pog > 0`) komt onveranderd terug na ⬅ Terug, herladen,
`Hotel.morgen()`, andere N of band en de dierwissel — de beurt komt uit de bewaarde N, band, dag
en nummer.  Geen `ctx.reken_goed()`: beide kaarten zijn `goed: n`-stroken.

## 4. Het rekenen

`WeegpostBeurt.maak(n, band, dag, nr)`, zaad `Sommen.Prng.new(47353 + dag·43 + n·17 + band +
nr·7919)`, N = `State.n_gasten()` 1..8, `nr` = de beurten die al af zijn (`beurt_nr`).
Schaalregel T = k·N + r: groep 4 W = N + 6 + (0..4), groep 5 W = 150·N + 250 + 50·(0..7).

| groep | plaat | kaart 1 | kaart 2 | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | 10 kg | hele kilo's, nooit 5 | samen binnen de tien | 4 + 3 → **7** |
| 4 | 20 kg | hele kilo's 7..18, nooit op een getal van de plaat (5, 10, 15) | **samen** over het tiental, tweede pakje 3..9 + N kg (tot 19), som ≤ 39; **zwaarder** over het tiental terug, tweede pakje 2..9, verschil ≥ 2 | 13 + 8 → **21**; 13 − 6 → **7** |
| 5 | 2000 g | per 50 g, 400..1800, nooit 500/1000/1500 | **tot**: 1000 − W (W < 850) of 2000 − W; **gram**: `1 kg x g`, x = 50..850 per 50, nooit 1500 en nooit W | 2000 − 1350 → **650**; 1 kg 300 g → **1300** |

IDEAS.md (curriculum): eind groep 4 = "whole kg", de grammen horen bij groep 5 — dus groep 4
blijft in hele kilo's.  De halve-kilostreepjes van groep 4 zijn er om tussen twee getallen af te
lezen; een halve kilo wordt nooit gevraagd.

**Niets op het bord is het antwoord** (`test_het_bord_verklapt_niets`): bij kaart 1 geen
kaartjes, en W staat nooit als getal op de plaat; bij kaart 2 geen fijne streepjes, en het
antwoord is geen getal van de plaat (groep 4 samen/zwaarder ≤ 20 nooit een vijfvoud), niet het
kaartje van het pakje (W) en niet het kaartje rechts (Q, `x` van `1 kg x g`, `2` van `tot 2 kg`).

**Afleiders** (`liever`, drie tot acht, in bereik, nooit het antwoord, geen dubbele; groep 5 zo
dat er aan elke kant drie veelvouden van 50 zijn — anders vult de `spreid`-strook aan met 1349,
en dan verraadt het enige ronde getal het antwoord; `test_de_grammenstrook_is_per_50`):
- aflezen kg: de halve streepjes als kilo's geteld, terug vanaf het volgende getal, één streepje,
  een getal mis → 13: 16, 12, 8, 15, 9 — nooit een fout op w − d én w + d (review 2026-12-15:
  12, 13, 14 zette het antwoord in een derde van de beurten in het midden van drie op een rij).
- aflezen g: elk streepje van 50 als 100, terug vanaf het volgende getal, één streepje, honderd,
  een getal → 1350: 1700, 1150, 1300, 1400, 1250, 1450, 850, 1850.
- samen: het tiental vergeten, de buren (niet ook een tiental te veel: 20, 30, 40 zet het antwoord
  in het midden van drie met dezelfde eenheid) → 13 + 8: 11, 20, 23, 24 (de buren nooit aan
  beide kanten op dezelfde afstand: 20, 21, 22 — review 2026-12-15).
- zwaarder: per kolom het kleinste van het grootste, erbij in plaats van eraf, de buren →
  13 − 6: 13, 19, 6, 9 (nooit 6 én 8).
- tot: het lenen vergeten, een streepje, een kilo vergeten → 2000 − 1350: 750, 600, 700, 1650.
- gram: de nul verkeerd (1030), de kilo als 1 (301), de kilo vergeten (300), de buren; bij
  `1 kg 50 g` de 50 als 500 (1500).
**De plek van het antwoord**: elke kaart zet `spreid: true`; over N 1..8 × 60 dagen staat het
antwoord per groep en kaart op elke plek in 10–45 % van de beurten
(`test_de_plek_van_het_antwoord_wisselt`).

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Hoeveel kilo is het pakje?" (⚖️) · "Hoeveel gram is het pakje?" (⚖️) · "Hoeveel kilo zijn ze
samen?" (📦) · "Hoeveel kilo is het grote zwaarder?" (📦) · "Hoeveel gram nog tot %d kg?" (📦) ·
"Hoeveel gram is %s?" (📦, met `1 kg 300 g`) · "Het karretje haalt het pakje" (🛒) · "Het pakje
gaat op reis!" (✨) · bord `%d kg`, `%d g`, `1 kg 300 g`, `tot %d kg`, de getallen van de plaat,
`kg`/`g` · wolk "🛏 nog geen gasten" · knop `📦 Pakjes` · taak `📦 Weeg de pakjes`.  "is" in
plaats van "weegt" (zoals `weeg`: korter in de rekenbalk van een telefoon).  `Ui.mist_tekens` = []
voor elke zin (getest; ⚖ 2696, 📦, 🛒 1F6D2, ✨ staan in `fonts/tekens.txt`).

**Bewaren.**  `spel.weegpost.stand = {gast, dag, N, band, nr, stap: v1|v2|kar|af, kar, pog,
missers, ster}` (JSON-floats worden ints), `spel.weegpost.beurt_nr`.  Een beurt in `kar` komt ook
na een nieuwe dag, een andere N of groep terug en eindigt met haar ster.

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **Een eigen weger op de vloer**, niet de kleine weegschaal op de zegelbalie van `post`: die is
  rustspul van een ander spel (weg zodra een spel start) en staat tegen de linkerwand; een eigen
  rustspul met een eigen `mijd` is los van `post`.  Alternatief: de ingang op de balie.
- **Groep 4 in hele kilo's** (IDEAS.md); de halve streepjes alleen om tussen getallen te lezen.
- **Kaart 2 zonder fijne streepjes**: anders telt een kind 13 streepjes van 50 en rekent niet.
- **Groep 5 "tot de posttrap"** (1 kg / 2 kg) als echte postvraag; de andere dag de omrekening
  `1 kg 300 g` → gram, met de klassieke 1030.
- **Het bord gaat bij de eindkaart weg** (als `knikkers`).

## 7. Tests (`games/weegpost/test_weegpost.gd`, 22)

Fase 1 (puur): `test_groep4_hele_kilos`, `test_groep5_grammen`, `test_groep3_binnen_de_tien`
(elke N 1..8 × 60 dagen: determinisme, schaalregel, de sprong over het tiental, afleiders, de
echte strook met het antwoord precies één keer, alles in bereik), `test_de_grammenstrook_is_per_50`,
`test_de_plek_van_het_antwoord_wisselt`, `test_een_tweede_beurt_op_een_dag_is_een_andere`,
`test_het_bord_verklapt_niets`, `test_zinnen_volgen_de_tekstregels`.
Fase 2: `test_de_weger_bakt` (binnen de eigen `mijd`, niet in de kast, de zak, de lessenaar of op
de plek van de klerk, geen dubbele voxel), `test_aanmelding`, `test_de_ingang_hangt_aan_de_weger`,
`test_een_beurt_in_groep_4` (misser: sip, 🔄, niets erbij; goed: `ja`, zegel, kar, `hoera`, één
ster, één `tel`, bord weg, dicht), `test_een_beurt_in_groep_5`, `test_beide_soorten_in_groep_5`,
`test_een_beurt_in_groep_3`, `test_niets_voor_een_goed_antwoord`,
`test_herladen_geeft_dezelfde_vraag` (ook met de kar onderweg),
`test_een_gemiste_vraag_komt_onveranderd_terug` (⬅ Terug, `Hotel.morgen()`, band, N, dierwissel —
beide vragen), `test_een_goed_antwoord_blijft_staan`, `test_zonder_gasten`, `test_op_vier_schermen`
(groep 4 en 5), `test_rekenaandeel` (echte Rekenwacht, `Reken.beurt()`).
