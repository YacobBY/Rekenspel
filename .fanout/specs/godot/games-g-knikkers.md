# Godot-spec — games G: De knikkerverzameling (`knikkers`, kamer 1)

2026-12-15, het open curriculumpunt "getallen tot 1000" (AGENTS.md §9).  Domein: **plaatswaarde
— tientallen en honderdtallen, sprongen van 10 en 100 over het tiental, het honderdtal**.  Code:
`games/knikkers/beurt.gd` (`KnikkersBeurt`), `spel.gd`, `modellen.gd`, `bord.gd` (het grote bord,
`KnikkersBord`), `test_knikkers.gd`; vorm van `groei`.  Leerlijn `getallenlijn`
(`hotel/leerlijnen.gd`, naast `oogst`, de andere plaatswaarde-game).

## 1. De kamer

Kamer 1 (etage 1, de lila slaapkamer).  Er woonde nog geen spel.  In de hoek vóór-links staan de
speelblokken (decor `blokken`, x 14 z 100).
- **In rust**: niets extra.  De ingang `💎 Knikkers` hangt aan de blokken (`hoog 18`).
- **In de beurt**: één model `knikkers_verzameling` op (28, 102): een roze kleedje (x 21..35,
  z 97..107) met een oude doos, drie kokers en losse knikkers — rechts van de blokken, vóór bed2
  (x 13..47, z 67..84), links van de vierde bedplek (x 67..101).  Pas na het laatste goede
  antwoord staat er een nieuwe gouden doos met open deksel bij.  Geen `mijd`, geen gedeeld bestand
  aangeraakt: het kleed ligt er alleen tijdens de beurt.
- Taak/prikbordkaartje `💎 Tel de knikkers` (prio 6) pas als er een gast met een bed is.  Geen
  `wens`.

## 2. De dieren

Het dier van de beurt (`ctx.speelt`, spelbalk gaat voor) is **de verzamelaar**: hij staat rechts
van het kleed (46, 101).  Bij een misser is híj sip (`Ui.misser`).  Aan het eind springt hij blij
(`bouncy`).

## 3. De beurt

1. De verzamelaar loopt naar het kleed (`ctx.wacht_op`).  Het **grote bord** (`kind: "eigen"`,
   plaatsing als `GroeiBord`) toont de verzameling netjes op een plank: dozen van 100 (karton,
   label `100`, drie per rij), kokers van 10 (glas met dop, label `10`, vijf per rij — de knikkers
   erin zijn één kleur, **niet tien om te tellen**) en losse knikkers in een schaaltje (vijf per
   rij).
2. **Kaart 1** (`goed: n`, `liever`, `min 1`, `max_getal` 100 | 1000, `spreid`, zaad = dag en
   nummer): `💎 Hoeveel knikkers zijn het?` → groep 4 67 (6 kokers, 7 los) of 52 (4 kokers, 12 los);
   groep 5 348, 306 (3 dozen, géén kokers, 6 los).
3. **Fout:** `Ui.misser` (verzamelaar sip, `🔄 Nog een keer`), `pog`/`missers + 1`; niets
   verschuift, geen doos, geen hulp, dezelfde vier getallen.
4. **Goed:** ✓, `ja`; dan **kaart 2**.  Boven de verzameling staat nu een labeltje met het totaal
   van kaart 1 (dat antwoord is net gegeven); rechts een pijl en:
   - **erbij**: wat er bijkomt, getekend als de verzameling (kokers, dozen, los), pijl naar links,
     `🎁 Hoeveel knikkers zijn het nu?`;
   - **weg**: de zak van een vriend met een getal erop (`9`, `10`, `100`), pijl naar rechts,
     `👋 Hoeveel knikkers blijven er over?`.
   Fout: als 3.
5. **Goed:** kaart `📦 De knikkers rollen in de doos` — in de wereld staat de nieuwe doos bij het
   kleed, op het bord wordt de rechterkant een gouden doos en rolt de verzameling er in vijf
   stappen in (0,35 s, `plop`, gouden spikkels bij het kleed).
6. Eindkaart `✨ Alles zit in de nieuwe doos!` met de nieuwe uitkomst, `hoera`,
   `ctx.state.tel(missers == 0, ms)` één keer, één ster (`ctx.taak_klaar("knikkers")`), 3 s later
   dicht.  Het bord gaat bij de eindkaart weg (op een liggende telefoon past de kaart er anders
   niet bij).

**R1:** elke groep reken 2, spel 0 (elke tik is een antwoord; lopen, rollen, sluiten gaan
vanzelf).  Met een misser 3/0.  **R2:** niets vóór een goed antwoord (geen nieuwe doos, geen
rollen, geen ster); een vraag met een misser (`pog > 0`) komt onveranderd terug na ⬅ Terug,
herladen, `Hotel.morgen()`, andere N of band en de dierwissel — de beurt komt uit de bewaarde N,
band, dag en nummer.  Geen `ctx.reken_goed()`: beide kaarten zijn `goed: n`-stroken.

## 4. Het rekenen

`KnikkersBeurt.maak(n, band, dag, nr)`, zaad `Sommen.Prng.new(61729 + dag·41 + n·13 + band +
nr·7919)`, N = `State.n_gasten()` 1..8, `nr` = de beurten die al af zijn (`beurt_nr`).
Schaalregel T = k·N + r: groep 4 A = 7·N + 20 + (0..11), groep 5 C = 80·N + 120 + (0..99) (het
tiental of de enen daarna eventueel bijgesteld, zie onder).

| groep | kaart 1 | kaart 2 | voorbeeld |
|---|---|---|---|
| 3 (vloer) | kokers + los ≤ 50 | één koker erbij | 34 + 10 → **44** |
| 4 | kokers + 1..9 los (A nooit op een tiental); 1 op 4 een handvol van 10..15 los (4 kokers 12 los) | **erbij**: 1–2 kokers + 2..9 los, altijd over het tiental, ≤ 99; **weg**: 3..9 los (soms + een koker), meer dan de enen van A, uitkomst ≥ 11 | 67 + 25 → **92**; 67 − 9 → **58**; 63 − 18 → **45** |
| 5 | 2..8 dozen + 0..9 kokers + 0..9 los, nooit een rond honderdtal; bij koker-weg altijd 0 kokers, anders 1 op 3 een nul | **koker erbij** (tientallen = 9, over de honderd), **koker weg** (0 kokers, onder de honderd door), **doos erbij**, **doos weg**; alles ≤ 1000 | 395 + 10 → **405**; 306 − 10 → **296**; 348 + 100 → **448**; 348 − 100 → **248** |

**Niets op het bord is het antwoord** (`test_het_bord_verklapt_niets`): bij kaart 1 alleen de
labels `10` en `100` (een totaal is nooit 10 of 100), elke doos, koker en losse knikker precies
getekend; bij kaart 2 het totaal van kaart 1 en het getal op de zak, nooit de uitkomst (het getal
op de zak is nooit de uitkomst).

**Afleiders** (`liever`, drie, > 0, ≤ plafond, nooit het antwoord, geen dubbele):
- tellen groep 4: kokers en los omgedraaid, elke koker als één, een koker te veel → 67: 76, 13,
  77; met veel los het inwisselen vergeten → 4 kokers 12 los: 42, 16, 53 (niet ook 62: 42, 52, 62
  verraadt het midden — review 2026-12-15).
- tellen groep 5: de nul vergeten, kokers en los omgedraaid, een doos, een koker → 348: 384, 448,
  338; 306: 36, 360, 406.
- erbij: het onthouden vergeten, de kokers als enen → 67 + 25: 82, 74, 93.
- weg: per kolom het kleinste van het grootste, het lenen vergeten → 67 − 9: 62, 68, 57.
- koker erbij: niet doorgeteld naar de honderd, een doos i.p.v. een koker → 395 + 10: 305, 495,
  415.  koker weg: de honderd vergeten, een doos → 702 − 10: 792, 602, 712.  doos erbij/weg: een
  koker i.p.v. een doos, twee dozen, een koker te veel/te weinig.
**De plek van het antwoord**: elke kaart zet `spreid: true`; over N 1..8 × 60 dagen staat het
antwoord per groep en kaart op elke plek in 10–45 % van de beurten
(`test_de_plek_van_het_antwoord_wisselt`).

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Hoeveel knikkers zijn het?" (💎) · "Hoeveel knikkers zijn het nu?" (🎁) · "Hoeveel knikkers
blijven er over?" (👋) · "De knikkers rollen in de doos" (📦) · "Alles zit in de nieuwe doos!" (✨)
· bord `10`, `100`, het totaal, het getal op de zak · wolk "🛏 nog geen gasten" · knop
`💎 Knikkers` · taak `💎 Tel de knikkers`.  **Geen knikker-emoji**: 🔮 🟢 🔵 🎱 ⚪ zitten niet in
`fonts/tekens.txt`; 💎 (glas) wel.  `Ui.mist_tekens` = [] voor elke zin (getest).

**Bewaren.**  `spel.knikkers.stand = {gast, dag, N, band, nr, stap: v1|v2|rol|af, rol, pog,
missers, ster}` (JSON-floats worden ints), `spel.knikkers.beurt_nr`.  Een beurt in `rol` komt ook
na een nieuwe dag, een andere N of groep terug en eindigt met haar ster.

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **Kokers zonder telbare knikkers**: een koker met tien zichtbare knikkers laat een kind één voor
  één tellen; nu staat er `10` op.  Alternatief: tien knikkers in de koker.
- **"Weg" als een zak met een getal**, niet als getekende knikkers: getekende knikkers in de zak
  zouden er bij de verzameling bij lijken te komen (67 + 9 in beeld bij 67 − 9).
- **Groep 4 soms meer dan tien los** (4 kokers, 12 los = 52): inwisselen is echt eind-groep-4-werk.
- **Leerlijn `getallenlijn`** (bij `oogst`), geen nieuwe lijn `plaatswaarde` met één spel.
- **💎 als pictogram** (glas; er is geen knikker in de font-subset).
- **Het bord gaat bij de eindkaart weg**: op 740 × 360 vond de eindkaart anders geen plek.

## 7. Tests (`games/knikkers/test_knikkers.gd`, 19)

Fase 1 (puur): `test_groep4_kokers_en_los`, `test_groep5_dozen_kokers_en_los`,
`test_groep3_een_koker_erbij` (elke N 1..8 × 60 dagen: determinisme, schaalregel, plaatswaarde,
de sprong over het tiental / honderdtal, drie afleiders, de echte strook met het antwoord precies
één keer, alles ≤ plafond), `test_de_plek_van_het_antwoord_wisselt`,
`test_een_tweede_beurt_op_een_dag_is_een_andere`, `test_het_bord_verklapt_niets`,
`test_zinnen_volgen_de_tekstregels`.
Fase 2: `test_het_kleed_bakt` (niet in bed2, de bedplek, de blokken of op de plek van de
verzamelaar), `test_aanmelding`, `test_een_beurt_in_groep_4`, `test_een_beurt_in_groep_5`,
`test_een_beurt_in_groep_3`, `test_niets_voor_een_goed_antwoord`, `test_herladen_geeft_dezelfde_vraag`
(ook midden in het rollen), `test_een_gemiste_vraag_komt_onveranderd_terug` (⬅ Terug,
`Hotel.morgen()`, band, N, dierwissel — beide vragen), `test_een_goed_antwoord_blijft_staan`,
`test_zonder_gasten`, `test_op_vier_schermen` (groep 4 en 5), `test_rekenaandeel` (echte
Rekenwacht, `Reken.beurt()`).
