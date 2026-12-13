# Godot-spec — games F: Hekjes om de aardbeien (`hekjes`, kas)

Gebouwd 2026-11-19 uit `docs/SPELLEN-ONDERZOEK-2026-11.md` §A4 (keuze van de eigenaar uit deel A).
Domein: **meten en meetkunde — omtrek en oppervlakte** (tot nu toe mat geen spel lengte of
oppervlakte).  Code: `games/hekjes/spel.gd`, `beurt.gd` (`HekjesBeurt`), `modellen.gd`,
`plan.gd` (`HekjesPlan`), `test_hekjes.gd`.

## 1. De kamer

De kas (etage 0).  Linksvoor, tussen de pluktafel van `oogst` (z ≤ 57), de gieter (x ≤ 22),
de kruiwagen (z ≥ 100) en het terracotta pad (x ≥ 50), ligt een **nieuwe aardbeienbak**
(midden (37, 78)).  Eén extra `mijd`-rechthoek in `autoload/rooms.gd` (achteraan de lijst van
de kas: x 22..56, z 58..98) houdt die vloer vrij van dwalende gasten en gekochte meubels;
`tests/test_rooms.gd` telt nu vier `mijd`-vlakken in de kas.

- **Het model** (`hekjes_bak`, één stuk los decor, zodat de bakker de voxels zelf sorteert): een
  vierkante-meter-bak van a × b grondtegels van 3 voxels, met een houten latje op elke
  tegellijn (de tegels zijn te tellen), een rand van drie hoog, in groep 5 **stro** over de
  tegels (de latjes verdwijnen), het **hek** op de rand (een wit paaltje op elke tegelhoek,
  twee latten ertussen: elk hekje is precies één tegelzijde), de **plantjes** (twee blaadjes en
  een rode aardbei per tegel) en rechtsachter de **stapel hekjes** (0–4 lagen, krimpt terwijl
  het hek groeit; geen getal: de stapel verklapt het antwoord niet).
- **In rust** (`definitie().rust` + `rust_nu`, id `rust_hk_bak`): de tuin van de laatste
  afgemaakte beurt (`hekjes_tuin`: het hek rond, op elke tegel een plantje — "het hek en de
  aardbeien blijven staan"), anders een lege bak van 4 × 3 met de volle stapel.  De tuin komt
  pas in de opslag (`spel.hekjes.tuin = {a, b, stro}`) na het laatste goede antwoord (R2).
  Twee modelnamen, zodat `Games._rust_anders` de wissel van leeg naar tuin ziet.
- **Ingang** `🪵 Hekjes`, verankerd aan de kruiwagen en op de rustende bak gehangen
  (`hotspot.rust`); knop en prikbordkaartje `🪵 Zet hekjes om de aardbeien` (prio 6) pas als
  er een gast met een bed is (`kan`).  Geen `wens`.

## 2. De dieren

- **De tuinier** = het dier van de beurt (`ctx.speelt`, op de spelbalk; het dier van de
  spelbalk gaat voor, `ctx.voorkeur`).  Kiest het spel zelf, dan nooit een konijn zolang er
  een ander is.  Hij staat op het pad achter de rechterhoek van de bak (56, 60), bij de
  stapel, dus nooit vóór de bak in beeld.  Bij een misser is híj sip.
- **Het brutale konijn**: een konijn-gast (Wolkje, Stampertje), anders Knor het varken, anders
  de eerste andere gast; alleen in het hotel → geen konijn (de beurt loopt gewoon).  Het spel
  roept hem (ook uit een dutje in zijn bed, zoals `wacht_op` de tuinier roept) naar de
  lange zijde aan de wandkant; daar snuffelt hij (`snuif`) tot het hek staat, en zit (`zit`)
  daarna.  De beurt wacht niet op hem.  Elke 1,5 s wordt hij bekeken: een wandeling die niet
  bij de bak eindigt wordt teruggedraaid (eindstand `wacht`), zijn pose steeds verlengd.

## 3. De beurt

1. De tuinier loopt naar de stapel (`ctx.wacht_op`, "komt eraan"); de bak ligt er meteen.
2. Staat hij er: de **plattegrond** (`HekjesPlan`, `kind: "eigen"`, vast, prio 20, zelfde
   plaatsing als `KoekjesBord`) toont de bak groot van boven naast hem — groep 4 de tegels,
   groep 5 stro met de zijden als getal (lang boven, kort links).  Groep 5 ook twee
   getallabels (`getal_tag`) op de bak in de wereld.  Eén kaart:
   `🍓 Hoeveel hekjes moeten eromheen?` met een strook van vier (`goed`, `liever`, `min 1`,
   zaad = de dag van de beurt).
3. **Fout:** `Ui.misser` (de tuinier sip, `🔄 Nog een keer`), `zacht`, `pog`/`missers + 1`; geen
   hek, geen hulp, dezelfde vier getallen.
4. **Goed:** ✓, `ja`; kaart `🪵 Tel mee met de tuinier`: het hek gaat stuk voor stuk erom
   (0,16 s per hekje, `plop(1..16)` stijgend), het vakje telt mee (1, 2, 3 …), wereld en plan
   groeien in dezelfde volgorde (`HekjesBeurt.zijde`: met de klok mee vanaf linksboven).  De
   tuinier is blij; het konijn hupt tegen het hek, botst zachtjes (`au`), stapt terug, gaat
   zitten en krijgt één aardbei (`knabbel`, rode spetters, `😋 lekker!`).
5. **Groep 5:** kaart `🍓 Hoeveel plantjes passen in de bak?` (de oppervlakte; de omtrek van
   net staat tussen de afleiders).  Fout: als 3; het verdiende hek blijft staan.
6. Kaart `🌱 Tel de plantjes mee`: op elke tegel groeit een plantje, kolom na kolom (`pluk`),
   het vakje telt in sprongen van b (3, 6, 9 … of 4, 8, 12 …).  Groep 4 krijgt dit als het
   kleine spelelement van de beurt, zonder vraag.
7. Eindkaart `✨ Het hek staat!` (groep 4, vakje = de omtrek) of `✨ Het hek en de plantjes
   staan!` (groep 5, vakje = de oppervlakte), `hoera`, `ctx.state.tel(missers == 0, ms)` één
   keer, één ster (`ctx.taak_klaar("hekjes")`), de tuin bewaard, 3,4 s later dicht.

**R1:** groep 4 reken 1, spel 0; groep 5 reken 2, spel 0 (elke tik is een antwoord; hek,
konijn en plantjes spelen vanzelf).  **R2:** niets vóór een goed antwoord (geen hek, geen
plantje, geen ster, geen tuin in de opslag); een vraag met een misser (`pog > 0` in stap `hek`
of `plant`) komt onveranderd terug na ⬅ Terug, herladen, `Hotel.morgen()`, een andere band of
N en de dierwissel — de bak komt uit de bewaarde N, band en dag.  Geen `ctx.reken_goed()`:
beide kaarten zijn `goed: n`-stroken (`Ui` betaalt centraal terug).

## 4. Het rekenen

`HekjesBeurt.maak(n, band, dag)`, zaad `Sommen.Prng.new(61403 + dag·31 + n·7 + band)`,
N = `State.n_gasten()` begrensd 1..8.  **Sinds 2026-12-11 komt de bak uit het dagzaad** (audit
`tmp/golf3/audit-niveau.md` §0.4: met ≥ 6 gasten was het elke dag `8 × 3` / `8 × 4`):
**a = 4..9** (de dag kiest; N alleen als ondergrens: a ≥ clamp(N, 4, 7), groep 5 a ≥ 5), dan
**b = 3..6** (groep 5: **4..6**), altijd korter dan a (lang boven, kort links; b ≤ a − 1).  Omtrek
2a + 2b = 2·N + r (T = k·N + r, k = 2; r uit de dag), oppervlakte a·b; hoogstens 9 × 6 → 30
hekjes en 54 plantjes.  Een nieuwe beurt bewaart **a en b in zijn stand**; een beurt uit een
oudere opslag (zonder `a`/`b`) wordt met de oude regel herbouwd (`HekjesBeurt.maak_oud`: a =
clamp(N + 0..2, 2, 8), b = 3 of 4, met de oude afleiders), zodat een gemiste vraag daar
onveranderd terugkomt (R2).  Groep 3 houdt de oude strook.

| groep | bak | vraag | voorbeeld | afleiders (`liever`) |
|---|---|---|---|---|
| 3 (vloer, `Proef.groep3()`) | strook 1 × a, a 2..6 | omtrek | 1 × 4 → 10 | a + b, +4, a·b, −4, ±2 |
| 4 | a × b, b 3..6, tegels te zien | omtrek | 7 × 3 → **20**, 9 × 5 → **28**, 4 × 3 → **14** | 20: 10 (a + b), 30 (tiental te veel), 24 (hoeken dubbel); 28: 14, 18, 38; 14: 7, 18, 12 |
| 5 | a × b, b 4..6, onder stro, zijden als getal | omtrek | 8 × 4 → **24**, 8 × 5 → **26** | 24: 12, 14, 34; 26: 13, 16, 36 |
| 5 | (zelfde bak, hek staat) | oppervlakte | 8 × 4 → **32**, 9 × 6 → **54** | 32: 24 (de omtrek), 22, 42; 54: 30, 44, 64 |

Afleiders: altijd > 0, nooit het antwoord, geen dubbele, drie.  De voorbeelden in de tabel zijn
die van groep 3 en van regel `maak_oud`; **groep 4 en 5** (fix-ronde 2026-12-13, verify-w2: het
antwoord stond bijna altijd derde van vier, tussen t − 10 en t + 10) nemen ze uit
`Beurt.strook_rond`, met het zaad van de bak en de dag (`bak_van(a, b, band, dag)`): meestal een
RIJ van vier — vanaf 20 tientallen (t − 10, t + 10, …), daaronder stappen van twee (een hek om
een bak is altijd even) — met het antwoord op plek 0 … 3; één beurt op drie twee PAREN: het
antwoord met een tien ernaast en een bekende fout (t ± 2, t ± 4; bij de plantjes een rij te
weinig of te veel, t ± b) met de zijne.  Past de rij niet (onder 1), dan neemt een bekende fout
van die kant (a + b, t − 4; de omtrek) de plaats in.  Getoetst over N 1..8 × 60 dagen
(`test_de_strook_is_niet_te_raden`): elke plek 10–45 %, "het middelste van drie op hetzelfde
cijfer", "tien onder het grootste", "de enige even/oneven" en "het middelste van drie op een
rij" ≤ 35 %, alleen de eenheden ≤ 50 %.

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Hoeveel hekjes moeten eromheen?" (🍓) · "Hoeveel plantjes passen in de bak?" (🍓) ·
"Tel mee met de tuinier" (🪵) · "Tel de plantjes mee" (🌱) · "Het hek staat!" (✨) ·
"Het hek en de plantjes staan!" (✨) · wolk "😋 lekker!" · wolk "🛏 nog geen gasten" ·
knop `🪵 Hekjes` · taak `🪵 Zet hekjes om de aardbeien`.  Alle pictogrammen staan al in
`fonts/tekens.txt` (🍓 sinds de kas, 🪵 🌱 sinds 2026-11-19); `Ui.mist_tekens` = [] voor elke zin.

**Bewaren.**  `spel.hekjes.stand = {gast, konijn, dag, N, band, a, b, stap: hek|zet|plant|groei|af,
hek, plant, pog, missers, ster}` (JSON-floats worden ints; `a`/`b` sinds 2026-12-11); `spel.hekjes.tuin` na de beurt.
Herladen midden in het hek of het groeien gaat verder vanaf wat er staat.

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **a = N + 0..2 in plaats van a = N** (ontwerp §A4): met een vast hotel kreeg een kind anders
  elke dag precies dezelfde bak.  **Vervangen 2026-12-11** door a = 4..9 en b = 3..6 uit de dag
  (zie §4): met ≥ 6 gasten bleef het anders `8 × 3` / `8 × 4`.  Groep 5 krijgt b ≥ 4 en a ≥ 5,
  zodat hij nergens makkelijker is dan groep 4.  De stapel hekjes schuift naast een bak van 5
  of 6 breed (`Modellen.bak`: x ≥ de rand + 2); de grootste bak (9 × 6 met stapel) past nog in
  de `mijd` van de kas.
- **Een grote plattegrond** naast de bak: op een telefoon is een tegel in de kas ±6 px (niet te
  tellen).  Het referentiespel `oogst` heeft er geen; `koekjes` wel, die vorm is gekopieerd.
- **Groep 4 krijgt de plantjes ook** (zonder vraag), zodat "het hek en de aardbeien blijven
  staan" ook daar waar is; ze tellen in sprongen van 3 mee.
- De tuinier is geen konijn zolang er een ander is; het konijn zit aan de wandkant, de tuinier
  achter de bak: geen van beiden verbergt de bak.

## 7. Tests (`games/hekjes/test_hekjes.gd`, 23)

`test_de_bak_komt_uit_de_dag` (N 2/5/8 × 30 dagen: a 4..9, b < a, ≥ 6 bakken en ≥ 4 omtrekken),
`test_groep5_nooit_makkelijker_dan_groep4`, `test_een_oude_beurt_houdt_de_oude_bak` (R2: een
stand zonder a/b), `test_groep4_telt_de_hekjes_om_een_bak_van_a_bij_b` (elke N, 30 dagen, de
afleiders vanaf 20 met twee keer het eenhedencijfer), `test_groep5_omtrek_en_dan_oppervlakte`,
`test_groep3_telt_rond_een_strook`, `test_de_rand_en_de_tegels` (elk hekje één tegelzijde, het
hek sluit rond, elke tegel één plantje), `test_zinnen_volgen_de_tekstregels`, `test_de_bak_bakt`
(paaltjes, aardbeien, geen dubbele voxel, past in de `mijd` van de kas),
`test_de_plattegrond_meet_zich`, `test_aanmelding`, `test_het_brutale_konijn`,
`test_de_rustende_bak` (leeg → spel → afgemaakte tuin), `test_een_beurt_in_groep_4` (misser:
sip, 🔄, niets erbij, geen hek; goed: `plop1..16`, `au`, `knabbel`, `pluk`, `hoera`, één ster,
één `tel`, konijn zit, dicht), `test_een_beurt_in_groep_5` (stro, maten, tags; misser 24 bij de
plantjes), `test_een_beurt_in_groep_3`, `test_niets_voor_een_goed_antwoord`,
`test_herladen_geeft_dezelfde_vraag` (ook midden in het hek), `test_een_gemiste_vraag_komt_onveranderd_terug`
(⬅ Terug, `Hotel.morgen()`, band, N, dierwissel — voor beide vragen), `test_zonder_gasten`,
`test_alleen_een_tuinier`, `test_op_vier_schermen` (groep 4 en 5, vraag, tweede vraag en eind),
`test_rekenaandeel` (met `Reken.beurt()`: groep 3 2/0, groep 4 1/0 en 2/0 met misser, groep 5
2/0 en 3/0).
