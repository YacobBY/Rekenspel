# Godot-spec — games G: De luchtballon (`ballon`, kamer 2)

2026-12-15, het open curriculumpunt "getallen tot 1000" (AGENTS.md §9).  Domein: **de getallenlijn
— plekken tussen de streepjes aflezen tot 100 en tot 1000, sprongen over het tiental en het
honderdtal, aanvullen tot 1000**.  Code: `games/ballon/beurt.gd` (`BallonBeurt`), `spel.gd`,
`modellen.gd`, `bord.gd` (het grote bord, `BallonBord`), `test_ballon.gd`; vorm van `knikkers`.
Leerlijn `getallenlijn` (`hotel/leerlijnen.gd`, naast `knikkers`).

## 1. De kamer

Kamer 2 (etage 1, de mintgroene slaapkamer).  Er woonde nog geen spel.  Op de linkermuur hangt het
raam (decor `raamz`, x 1 z 72 y 25; het glas loopt van z 59 tot 85).
- **In rust**: niets extra.  De ingang `🎈 Ballon` hangt aan het raam (`hoog 34`).
- **In de beurt**: één model `ballon_ballon` (`ver`: in de laag van de muur) op x 4, z 64, hoogte
  28: een kleine luchtballon, wat plat langs x (5 voxels diep), vlak vóór het glas, zodat hij leest
  als de ballon buiten.  Pas na het laatste goede antwoord zweeft hij in zes stappen langs het glas
  (per stap z + 3) en is daarna weg (de kaart hangt aan het raam, niet aan de ballon).  Geen `mijd`, geen gedeeld bestand aangeraakt: de ballon hangt er
  alleen tijdens de beurt.
- Taak/prikbordkaartje `🎈 Meet de luchtballon` (prio 6) pas als er een gast met een bed is.
  Geen `wens`.

## 2. De dieren

Het dier van de beurt (`ctx.speelt`, spelbalk gaat voor) is **de kijker**: hij staat in het
looppad tussen de bedplekken (35, 66) — bed 3 x 10..27, bed 4 x 44..61 — en kijkt naar het raam.
Bij een misser is híj sip (`Ui.misser`).  Als de ballon langs het raam zweeft, zwaaien hij en
elke gast in de kamer die stilstaat (`World.pose(id, "zwaai")`, 36 tikken); aan het eind springt
hij blij (`bouncy`).

## 3. De beurt

1. De kijker loopt naar het raam (`ctx.wacht_op`).  Het **grote bord** (`kind: "eigen"`,
   plaatsing als `KnikkersBord`) toont de lucht: een hoge **hoogtemeter** (een staande
   getallenlijn) met de ballon ernaast en een stippellijn van de onderkant van het mandje naar de
   meter.
   - groep 4: meter 0 … 100 m, een getal per 10 (bij weinig plek per 20), een streepje per 5.
     Hangt de ballon niet op een streepje, dan staat er een **vergroting** naast: van het tiental
     eronder tot het tiental erboven, een streepje per meter, het halve streepje langer, **alleen
     de twee tientallen hebben een getal**.
   - groep 5: meter 0 … 1000 m, een getal per 100, een streepje per 50; de vergroting gaat van
     honderd tot honderd met een streepje per 10.
2. **Kaart 1** (`goed: n`, `liever`, `min` 1 | 10, `max_getal` 100 | 1000, `spreid`, zaad = dag en
   nummer): `🎈 Hoe hoog is de ballon?` → groep 4 37 (vergroting 30 … 40) of 65 (op het halve
   streepje); groep 5 380 of 450.
3. **Fout:** `Ui.misser` (kijker sip, `🔄 Nog een keer`), `pog`/`missers + 1`; niets verschuift,
   de ballon vliegt niet, geen hulp, dezelfde vier getallen.
4. **Goed:** ✓, `ja`; dan **kaart 2**.  De vergroting gaat weg; de ballon draagt zijn hoogte
   (`37 m`) en direct daaronder (dalen) of daarboven (stijgen) een tweede label met een **pijltje
   erin** en het getal van de sprong (`⬆ 25 m`) — niets wijst een hoogte op de meter aan, dus het
   eind is niet af te lezen, alleen uit te rekenen:
   - `⬆️ Hoe hoog is de ballon nu?` (stijgen, over het tiental / honderdtal),
   - `⬇️ Hoe hoog is de ballon nu?` (dalen),
   - groep 5 ook `🎈 Hoeveel meter nog tot 1000?` (geen pijl, alleen `380 m`).
   Fout: als 3.
5. **Goed:** kaart `👋 De ballon zweeft langs het raam` — op het bord glijdt de ballon in zes
   stappen (0,4 s, `plop`) naar zijn nieuwe hoogte (bij "tot 1000" naar de top) en zijn label zegt
   die hoogte; in de wereld zweeft hij langs het raam en de gasten zwaaien.
6. Eindkaart `✨ Wat een mooie ballonvaart!`, `hoera`, `ctx.state.tel(missers == 0, ms)` één
   keer, één ster (`ctx.taak_klaar("ballon")`), het bord gaat weg, 3,2 s later dicht.

**R1:** elke groep reken 2, spel 0 (elke tik is een antwoord; lopen, vliegen, zwaaien, sluiten gaan
vanzelf).  Met een misser 3/0.  **R2:** niets vóór een goed antwoord (de ballon vliegt niet, geen
ster); een vraag met een misser (`pog > 0`) komt onveranderd terug na ⬅ Terug, herladen,
`Hotel.morgen()`, andere N of band en de dierwissel — de beurt komt uit de bewaarde N, band, dag
en nummer.  Een beurt die al vliegt, vliegt na elke uitgang verder en eindigt met haar ster.
Geen `ctx.reken_goed()`: beide kaarten zijn `goed: n`-stroken.

## 4. Het rekenen

`BallonBeurt.maak(n, band, dag, nr)`, zaad `Sommen.Prng.new(38861 + dag·29 + n·23 + band +
nr·7919)`, N = `State.n_gasten()` 1..8, `nr` = de beurten die al af zijn (`beurt_nr`).
De schaalregel T = k·N + r: groep 4 H = 6·N + 25 + (0..11), groep 5 H = 80·N + 100 + 10·(0..14);
een tiental (honderdtal) schuift 3 (30) op; één beurt op de drie schuift H naar het halve streepje
van zijn tiental (honderdtal).

| groep | meter | kaart 1 | kaart 2 | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | 100 | aflezen, H = 3·N + 20 + r | stijgen of dalen binnen het tiental | 23 + 4 → **27** |
| 4 | 100 | aflezen, nooit op een tiental | stijgen of dalen 11..39, over het tiental, uitkomst 11..95, nooit op een tiental, nooit de sprong zelf | 37 + 25 → **62**, 62 − 25 → **37** |
| 5 | 1000 | aflezen in tientallen, nooit op een honderdtal | stijgen of dalen 110..290 over het honderdtal (uitkomst 100..950), of tot 1000 | 380 + 150 → **530**, 720 − 250 → **470**, 1000 − 380 → **620** |

**Niets op het bord is het antwoord** (`test_het_bord_verklapt_niets`): bij kaart 1 geen label; H
is nooit een getal van de meter en de vergroting noemt alleen de twee tientallen (honderdtallen)
eromheen; bij kaart 2 staan H en de sprong erop, nooit de uitkomst, en de uitkomst is nooit een
getal van de meter; het pijltje zit in het label en wijst geen hoogte aan.

**Afleiders** (`liever`, de genoemde fouten eerst, dan de opvulling — eronder de oneven, erboven
de even stappen —, alles door `zonder_spiegel`: een fout op afstand d onder het antwoord houdt d
erboven van de lijst; aan beide kanten minstens drie, zodat de strook nooit met de buren van
`Afleiders` aanvult):
- aflezen met vergroting: teruggeteld vanaf het verkeerde getal, het tiental van het getal
  erboven, één streepje mis → 37: 33, 47, 36; groep 5 eerst de streepjes van 10 als enen
  → 380: 308, 320, 480, 370.
- aflezen op het halve streepje: het halve streepje als één stap, het tiental erboven, het getal
  eronder → 65: 61, 75, 60; 450: 410, 550, 400.
- stijgen: het onthouden vergeten, de verkeerde kant op, één mis → 37 + 25: 52, 12, 63.
- dalen: per kolom het kleinste van het grootste, het lenen vergeten, de verkeerde kant op, één
  mis → 62 − 25: 43, 47, 87, 36; 720 − 250: 530, 570, 970, 460.
- tot 1000: elk cijfer aangevuld tot tien, het getal dat je ziet, één mis → 620: 720, 380, 610.

**Het midden van drie** (review 2026-12-15): over N 1..8 × 120 dagen × twee beurten per dag staat
het antwoord op de echte strook in groep 3, 4 en 5 en op beide kaarten **nooit** midden tussen
twee getallen op gelijke afstand (`test_nooit_het_midden_van_drie`: 0 van 1920 per kaart).
**De plek van het antwoord**: elke kaart zet `spreid: true`; over N 1..8 × 60 dagen staat het
antwoord per groep en kaart op elke plek in 22–29 % van de beurten
(`test_de_plek_van_het_antwoord_wisselt`).

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Hoe hoog is de ballon?" (🎈) · "Hoe hoog is de ballon nu?" (⬆️ / ⬇️) · "Hoeveel meter nog tot
1000?" (🎈) · "De ballon zweeft langs het raam" (👋) · "Wat een mooie ballonvaart!" (✨) · bord
`%d m` en de getallen van de meter · wolk "🛏 nog geen gasten" · knop `🎈 Ballon` · taak
`🎈 Meet de luchtballon`.  Alle pictogrammen staan in `fonts/tekens.txt` (🎈 1F388, ⬆ 2B06,
⬇ 2B07, 👋 1F44B, ✨ 2728); `Ui.mist_tekens` = [] voor elke zin (getest).

**Bewaren.**  `spel.ballon.stand = {gast, dag, N, band, nr, stap: v1|v2|vlieg|af, vlieg, pog,
missers, ster}` (JSON-floats worden ints), `spel.ballon.beurt_nr`.

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **Een vergroting alleen tussen twee getallen**, met alleen die twee getallen erin: het kind moet
  vanaf een getal tellen (of terugtellen), niet een getal aflezen.  Alternatief: getallen per 5.
- **Eén op de drie beurten op het halve streepje, zonder vergroting**: dan is de grote meter zelf
  de vraag (65 tussen 60 en 70).
- **De sprong staat in een label met een pijltje erin**, tegen het hoogtelabel aan: een pijl
  langs de meter wijst het antwoord aan, en ook een losse pijl van vaste lengte naast de meter
  wees een (verkeerde) hoogte aan (gezien in `speel.js`: 58 − 39 met een pijlpunt bij 25).
- **De ballon buiten is plat en hangt vóór het glas** (`ver`-laag): een ronde ballon in de kamer
  las als speelgoed.  Alternatief: een gat in de muur (raakt `scenes/vloer.gd`).
- **Groep 5 kaart 2 ook "tot 1000"**: aanvullen tot het volgende duizendtal is het andere kernpunt
  van de getallenlijn tot 1000.
- **Dalen in groep 5 eindigt op ≥ 100, in groep 4 op ≥ 11**: daaronder is er onder het antwoord
  geen ruimte voor drie fouten en vult de strook aan met buren (tellen op 1 in een strook van
  tientallen verraadt het antwoord).

## 7. Tests (`games/ballon/test_ballon.gd`, 20)

Fase 1 (puur): `test_groep4_tussen_de_streepjes`, `test_groep5_tot_duizend`,
`test_groep3_binnen_het_tiental` (elke N 1..8 × 60 dagen: determinisme, schaalregel, afleiders
zonder spiegelparen en met drie aan elke kant, de echte strook met het antwoord precies één keer
en alleen genoemde fouten), `test_de_plek_van_het_antwoord_wisselt`,
`test_nooit_het_midden_van_drie`, `test_een_tweede_beurt_op_een_dag_is_een_andere`,
`test_het_bord_verklapt_niets`, `test_zinnen_volgen_de_tekstregels`.
Fase 2: `test_de_ballon_bakt` (in het raam, binnen de kamer, de kijker niet op een bedplek),
`test_aanmelding`, `test_een_beurt_in_groep_4` (misser: sip, 🔄, niets erbij; goed: `ja`, de
kijker zwaait, de ballon vliegt langs, `hoera`, één ster, één `tel`, dicht),
`test_een_beurt_in_groep_5`, `test_een_beurt_in_groep_3`, `test_niets_voor_een_goed_antwoord`,
`test_herladen_geeft_dezelfde_vraag` (ook midden in de vlucht),
`test_een_gemiste_vraag_komt_onveranderd_terug` (⬅ Terug, `Hotel.morgen()`, band, N, dierwissel —
beide vragen), `test_een_goed_antwoord_blijft_staan`, `test_zonder_gasten`,
`test_op_vier_schermen` (groep 4 en 5: bord groot genoeg, niet over kijker, kaart of strook),
`test_rekenaandeel` (echte Rekenwacht, `Reken.beurt()`).
