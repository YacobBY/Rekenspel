# Godot-spec — games G: Tafels aan elkaar (`feesttafel`, dakterras)

Golf3, 2026-12-11, uit `MINIGAMES-RESEARCH.md` §2 "Tafels bij elkaar" (NRICH "Arranging the
Tables").  Domein: **patronen en verbanden — een groeiend patroon** (tot nu toe rekent geen
spel met een regel die doorloopt).  Code: `games/feesttafel/beurt.gd` (`FeesttafelBeurt`),
`spel.gd`, `modellen.gd`, `bord.gd` (het grote bord), `test_feesttafel.gd`; vorm van `hekjes`.

## 1. De kamer

Het dakterras (etage 4), 's nachts, met lampjes.  Rechtsachter, tussen de lifthuis-opening
(x ≤ 57), de bloembak en lantaarn (z ≤ 10) en de telescoophoek van `sterren` (z ≥ 60), is de
**feestvloer**: x 56..112, z 16..56 (regel in `tmp/golf3/plekken.md`).
- **In rust**: een stapel klaptafels met een stapeltje krukjes (`feesttafel_stapel`), tegen
  de reling rechts (x ≈ 104, z ≈ 24).  Ingang `🥳 Feesttafel` op de stapel.
- **In de beurt**: één model `feesttafel_rij` (midden (82, 36); stapel, tafels, krukjes en
  cakejes in één plaat): pas na het laatste goede antwoord komen de t tafels er één voor één
  bij (tafel 4 voxels), dan de krukjes in de telvolgorde `FeesttafelBeurt.stoel`; de stapel
  krimpt mee.  Geen `mijd` in `rooms.gd` (geen gedeeld bestand aangeraakt): de rij staat er
  alleen tijdens de beurt.
- Taak/prikbordkaartje `🥳 Zet de feesttafel klaar` (prio 6) pas als er een gast met een bed
  is.  Geen `wens`.

## 2. De dieren

Het dier van de beurt (`ctx.speelt`, spelbalk gaat voor) is **de gastheer**: hij staat rechts
naast de stapel (110, 28), nooit vóór de rij.  Bij een misser is híj sip (`Ui.misser`).  Aan
het eind springt hij blij (`bouncy`).  (Andere gasten laten aanschuiven is uitgesteld: zie §6.)

## 3. De beurt

1. De gastheer loopt naar de stapel (`ctx.wacht_op`).  Het **grote bord** (`kind: "eigen"`,
   plaatsing als `HekjesPlan`) toont van boven het patroon: 1 tafel, 2 tafels, 3 tafels tegen
   elkaar, met hun krukjes (groep 4: onder elk het getal 4, 6, 8 — of 6, 10, 14 bij lange
   tafels).  Groep 5 ook een vierde vak: een lange rij met het bordje `10 tafels: 22 stoelen`.
2. **Kaart 1** (`goed: n`, `liever`, `min 1`, zaad = dag en nummer van de beurt):
   groep 4 `🥳 Hoeveel stoelen bij 4 tafels?` → 4k + 2 (de rij na het bord: 10 of 18);
   groep 3 `🥳 Hoeveel stoelen komen erbij per tafel?` → k;
   groep 5 `🥳 Hoeveel stoelen bij 20 tafels?` → 42.
3. **Fout:** `Ui.misser` (gastheer sip, `🔄 Nog een keer`), `pog`/`missers + 1`; niets
   verschuift, geen tafel, geen hulp, dezelfde vier getallen.
4. **Goed:** ✓, `ja`; op het bord licht bij elke stap van het patroon "+k" op (groep 3/4) of
   het vierde vak de 20-rij (groep 5).  Dan **kaart 2**:
   groep 3/4 `🥳 Hoeveel stoelen bij 7 tafels?` → 16;
   groep 5 `🥳 Hoeveel tafels voor 20 dieren?` → 9.  Fout: als 3.
5. **Goed:** kaart `🧁 Tel de stoelen mee` — de tafels schuiven in de wereld en op het bord
   één voor één tegen elkaar (0,2 s per tafel, `plop`), dan verschijnen de krukjes in
   telvolgorde (0,12 s, `plop` stijgend), het vakje telt mee 1, 2, 3 … tot het aantal
   stoelen.  Op elke tafel een cakeje (`knabbel`).
6. Eindkaart `✨ Het feest kan beginnen!`, `hoera`, `ctx.state.tel(missers == 0, ms)` één
   keer, één ster (`ctx.taak_klaar("feesttafel")`), 3 s later dicht.

**R1:** elke groep reken 2, spel 0 (elke tik is een antwoord; schuiven, tellen, zitten gaan
vanzelf).  Met een misser 3/0.  **R2:** niets vóór een goed antwoord (geen tafel in de
wereld, geen kruk, geen ster); een vraag met een misser (`pog > 0`) komt onveranderd terug na
⬅ Terug, herladen, `Hotel.morgen()`, andere N of band en de dierwissel — de beurt komt uit de
bewaarde N, band en dag.  Geen `ctx.reken_goed()`: beide kaarten zijn `goed: n`-stroken.
**Eerst kiezen, dan kijken:** de rij in de wereld en het tellen komen pas na het goede
antwoord op kaart 2; bij een misser schuift er niets.

## 4. Het rekenen

`FeesttafelBeurt.maak(n, band, dag, nr)`, zaad `Sommen.Prng.new(71809 + dag·37 + n·11 + band +
nr·7919)`, N = `State.n_gasten()` 1..8, `nr` = de beurten die al af zijn (`beurt_nr` in de
spellade; een tweede beurt op één dag is een andere, een open vraag houdt haar eigen nr).  Stoelen bij t tafels = **k·t + 2** (k = 2 vierkant: één per
lange kant; k = 4 lang: twee per lange kant; één aan elke kop).  t = N + 3 + (0..2): het aantal
stoelen is k·N + r — de schaalregel T = k·N + r.  Groep 4/5: de dag kiest k = 2 of 4 (½–½).

| groep | k | vraag 1 | vraag 2 | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | 2 | erbij per tafel → 2 | stoelen bij t = 4..6 | 5 tafels → **12** |
| 4 | 2/4 | stoelen bij 4 tafels → 4k + 2 (10 of 18) | stoelen bij t = 5..12 (≤ 50) | 7 vierkant → **16**, 7 lang → **30** |
| 5 | 2/4 | stoelen bij 20 (of 30) tafels, het bord zegt 10 → 22 | tafels voor d = k·t + 2 dieren, t ≠ 10 | 20 → **42**; 20 dieren → **9** |

**Nooit t = 10 in groep 5** (fix-ronde 2026-12-13): het bordje `10 tafels: 22 stoelen` staat bij
kaart 2 op het bord, dus "tafels voor 22 dieren?" was af te lezen.  Valt t op 10, dan wordt het
9 of 11 (de dag + het nummer kiest).

**Afleiders** (`liever`, de echte fouten, drie, > 0, nooit het antwoord, geen dubbele):
- erbij: de stoelen van één tafel (k + 2), alleen de kop (2), de buren → k 2: 4, 1, 3.
- stoelen: de koppen vergeten (k·t), elke tafel al zijn stoelen ((k + 2)·t), de koppen dubbel
  (k·t + 4) → 7 vierkant: 14, 28, 18; 7 lang: 28, 42, 32.
- ver: het dubbele van de tien (22 → 44, de klassieke "evenredig"-fout), de koppen vergeten
  (40), elke tafel vier (80) → 44, 40, 80.  `max` groeit mee (de strook komt anders niet boven 99).
**De plek van het antwoord** (blinde controle 2026-12-11): met drie genoemde fouten kreeg elke
strook dezelfde vorm, en stond het antwoord op groep-4 kaart 2 en groep-5 kaart 1 ALTIJD op de
tweede knop.  Elke `goed: n`-kaart zet daarom `spreid: true` (`Afleiders.vier`): de plek
(eerste … laatste) komt uit het zaad van de kaart (`FeesttafelBeurt.kaart_zaad`:
`hash(ft_kaart + stap) % 100003 + dag·17 + nr·7`), de genoemde fouten gaan per kant voor.  Per
groep en kaart — ook groep-4 kaart 1 sinds die naar 4 tafels vraagt — staat het antwoord over
N 1..8 × 60 dagen op elke plek in 15–35 % van de beurten (`test_de_plek_van_het_antwoord_wisselt`).
Het plafond van de strook gaat als `max_getal` naar de kaart; `max` op een kaart is het aantal
cijfers van het vakje.
- tafels: d : k (de koppen vergeten), d : (k + 2), een tafel meer/minder → 20 dieren: 10, 5, 8.

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Hoeveel stoelen komen erbij per tafel?" · "Hoeveel stoelen bij %d tafels?" · "Hoeveel tafels voor %d
dieren?" (🥳) · "Tel de stoelen mee" (🧁) · "Het feest kan beginnen!" (✨) · bordje
"%d tafels: %d stoelen" · wolk "🛏 nog geen gasten" · knop `🥳 Feesttafel` · taak
`🥳 Zet de feesttafel klaar`.  **Geen 🪑 in `fonts/tekens.txt`**: het feest is 🥳, de traktatie
🧁 (beide al in de lettertypen); `Ui.mist_tekens` = [] voor elke zin (getest).

**Bewaren.**  `spel.feesttafel.stand = {gast, dag, N, band, nr, stap: v1|v2|tel|af, pog,
missers, gezet, kruk, ster}` (JSON-floats worden ints), `spel.feesttafel.beurt_nr`.  Het bestand
wordt geschreven bij het begin van het tellen, bij `stop()` en aan het eind — niet per tafel en
kruk (review: tot 62 schrijfbeurten in 8 s).  Een beurt in `tel` (beide antwoorden goed) komt
ook na een nieuwe dag, een andere N of groep terug en eindigt met haar ster; een ander dier op
de spelbalk neemt de beurt over zoals hij staat (een goed antwoord wordt niet opnieuw gevraagd).

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **Eerst "stoelen bij 4 tafels", dan "stoelen bij t"** (groep 4; fix-ronde 2026-12-13): de
  rij die na het bord komt is de opstap naar de regel (8 + k).  Eerder vroeg kaart 1 "erbij per
  tafel?" (k = 2 of 4): af te lezen als het verschil van de getallen op het bord, en antwoord 2
  kon boven `min 1` nooit derde of laatste op de strook staan (52 % op plek 2).  Groep 3 (alleen
  de vloer) houdt "erbij per tafel".  Alternatief: "erbij" met `min 0` (dan staat 0 als keuze).
- **Lange tafels (k = 4) naast vierkante** in groep 4/5: zonder dat is het hele spel de tafel
  van 2; zo telt ook 4·t + 2 (tafel van 4) mee.  Terugzetten: `k := 2` in `maak`.
- **Groep 5 vraagt 20 of 30 tafels met de regel voor 10 op het bord**, zodat het verdubbelen
  van 22 (de evenredigheidsfout) een echte afleider is; dan omgekeerd.  Alternatief: "tafels
  voor 20 dieren" alleen.
- **Pictogram 🥳 i.p.v. 🪑** (niet in de font-subset; die bouwen we niet opnieuw).
- **Het bord laat de getallen 4, 6, 8 zien** (groep 4): de vraag is de regel, niet het tellen.
- **De gasten schuiven (nog) niet aan**: alleen de gastheer staat erbij; krukjes en cakejes
  tonen het feest.  Later: `World.ga` per gast naar `Modellen.kruk_plek`.

## 7. Tests (`games/feesttafel/test_feesttafel.gd`, 16)

Fase 1 (puur): `test_groep4_stoelen_bij_t_tafels`, `test_groep5_ver_en_omgekeerd`,
`test_groep3_kleine_rij`, `test_de_stoelen_rond_de_rij`, `test_zinnen_volgen_de_tekstregels`
(elke N 1..8 × 60 dagen: determinisme, k·t + 2, drie afleiders, de echte strook van
`Afleiders.vier` met het antwoord precies één keer en dezelfde strook na een misser).
Fase 2: `test_de_rij_bakt` (een kruk per stoel, geen dubbele voxel, op de feestvloer),
`test_aanmelding`, `test_een_beurt_in_groep_4` (misser: sip, 🔄, niets erbij, geen tafel; goed:
`plop1..16`, `hoera`, 7 tafels, 16 krukjes, één ster, één `tel`, dicht),
`test_een_beurt_in_groep_5` (bord met de rij van tien; 22 dieren → 10, misser 11),
`test_een_beurt_in_groep_3`, `test_niets_voor_een_goed_antwoord`,
`test_herladen_geeft_dezelfde_vraag` (ook midden in het tellen),
`test_een_gemiste_vraag_komt_onveranderd_terug` (⬅ Terug, `Hotel.morgen()`, band, N,
dierwissel — beide vragen), `test_zonder_gasten`, `test_op_vier_schermen` (groep 4 en 5),
`test_rekenaandeel` (`Reken.beurt()`: groep 3 3/0, groep 4 3/0 en 2/0, groep 5 2/0 en 3/0).
