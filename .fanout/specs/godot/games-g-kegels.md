# Godot-spec — games G: De kegelbaan (`kegels`, gang)

Geschreven 2026-12-11 bij de bouw (golf3; `MINIGAMES-RESEARCH.md` §1 #12, daar in de speelzaal —
de tabel van golf3 zet hem in de **gang**: de gang is 120 lang, een baan past er in de lengte).
Code: `games/kegels/beurt.gd` (`KegelsBeurt`: de som, de kegels, de zinnen; zuiver en statisch),
`spel.gd` + `spel.tscn` (fase 2), `test_kegels.gd`.  Vorm gekopieerd van `pakje`.

**Het idee.**  Tien kegels in een driehoek 4-3-2-1 (Freudenthal, "Kegelen": één blijft staan = negen
vielen).  Een gast rolt de bal **vanzelf** (geen tik: R1), de omgevallen kegels worden meteen
weggeveegd (`🧹 Weg ermee!`) — alleen de staande blijven, dus wat viel is niet te tellen op de vloer.
Elke kegel draagt hetzelfde waardeplaatje v; punten = gevallen × v.

## 1. De gang en de ingang

- Rust: een **rekje met kegels en een bal** tegen de voorrand van de gang, de knop `⚽ Kegels`
  hangt eraan.  Taak `⚽ Gooi de kegels om`.  Vrij vanaf N ≥ 1 (één gast kan gooien).
- Tijdens het spel: een **baan in de lengte van de gang** (x), de kegeldriehoek aan het rechter
  eind, de werper links; een **scorebord** (`📋`) achter de kegels tegen de achterwand met de
  eerste worp (band 5 "samen") of het puntental (band 5 "terug").  Wolk bij de kegels `🎈 elk 8`
  (de waarde, zichtbaar zolang de vraag staat — niets verdwijnt dat de som nodig heeft).
- Plek geclaimd in `tmp/golf3/plekken.md` (gang).

## 2. De beurt

1. De werper (gast nummer `werper` uit de gasten met een bed; incheckvolgorde) loopt naar het begin
   van de baan.  De bal rolt, `plof`, de kegels die vallen vallen; de veger veegt ze weg (`🧹`).
   Band 5 "terug": hier rolt er nog niets — het bord zegt al `📋 63 punten`, alle tien staan.
2. Kaarten, één voor één, met `goed: n` (strook van `ui/afleiders.gd`, zaad van de beurt zelf):
   - `⚽ Hoeveel kegels vielen om?` som `10 − 3 =`
   - `📋 Hoeveel punten is deze worp waard?` som `7 × 8 =`
   - (band 5 samen) `📋 Hoeveel punten zijn het samen?` som `56 + 40 =`
   - (band 5 terug) `⚽ Hoeveel kegels moeten er om?` som `__ × 9 = 63` (vakje in het gat)
   Regel 2 (`T_REGEL_*`, bv. "7 kegels, elk 8 punten") staat in de data maar het spel toont hem
   **niet**: één regel + de som, want een tweede regel houdt de kaart op een telefoon van de balk
   (HOTEL.md §9).  Alternatief: regel 2 tonen op de tablet alleen — niet gedaan, de som noemt al
   alle getallen.
3. **Fout:** de centrale misser van de strook (`Ui.misser` op de werper: sip, `🔄 Nog een keer`,
   strook even op slot), `missers + 1`, verder niets.  Geen kegel komt terug, geen tel-hulp, geen
   lichtje op een kegel.  Bij "terug" rolt de bal **niet** (de worp zou het antwoord tonen).
4. **Goed** (na de laatste kaart): `ja`, `tel(missers == 0)` één keer, één ster
   (`ctx.taak_klaar("kegels")`).  Pas dan: de punten op het bord (getal_tag), bij "terug" rolt nu
   de bal en vallen er precies f (de gevallen blijven weg tot het spel sluit: het kind ziet de
   worp); het bord `📋 56 punten` (groep 3 `📋 6 kegels`); de werper juicht (`🥳 Hoera!`,
   sterretjes, `hoera`).  3,6 s later dicht.  Geen aparte slotkaart: het bord zegt het al
   (`Beurt.af` staat klaar voor wie er toch een wil).

## 3. Het rekenen

`KegelsBeurt.maak(n, band, dag, nr)`, zaad `61331 + dag·7919 + N·131 + band·17 + nr·104729` (alleen
`Sommen.Prng`).  Tien kegels altijd: de schaalregel T = k·N + r past hier niet letterlijk (de
driehoek is het punt); N zit in het zaad en kiest de werper.  Alternatief: N kegels — verworpen,
met 1–3 gasten is er dan niets te rekenen en de driehoek 4-3-2-1 is weg.

| groep | soort | getallen | voorbeeld (vast in de test) | kaarten |
|---|---|---|---|---|
| 3 (terugval, `groep3()`) | tellen | f 4..8 vallen | N 4, dag 2: `10 − 2 =` → 8 | vallen |
| 4 (eind groep 4) | punten | v 6..9, f 3..9, ≤ 81 | N 4, dag 2: `10 − 2 =` 8, `8 × 8 =` 64 | vallen, punten |
| 5 | samen (½) | eerste worp f1·v (f1 4..9, nooit f of f ± 1) op het bord | N 6, dag 1: `10 − 3`, `7 × 7 = 49`, `35 + 49 = 84` | vallen, punten, samen |
| 5 | terug (½) | P = f·v op het bord | N 6, dag 2: `__ × 8 = 48` → 6 | terug |

De koppen valt altijd (de bal raakt eerst de voorste); welke andere vallen komt uit het zaad
(`staat`, tien booleans).  Het hoogste totaal is 162 (81 + 81).

**Het bord verklapt niets** (review 2026-12-11, fix-ronde 2026-12-13): het bord toont de eerste
worp de hele beurt.  Met f1 = f stond het antwoord van de puntenkaart erop (`📋 49 punten` boven
"Hoeveel punten is deze worp waard?"), met f1 = f ± 1 een foute knop van die strook (p ± v).  Dus
|f1 − f| ≥ 2: valt de trekking te dichtbij, dan f1 = f − 2 (of f + 2 als dat onder 4 komt) — het
voorbeeld N 6 dag 1 blijft.  Het bord zegt bovendien `📋 Eerst 35 punten` (T_BORD_EERST); het doel
van "terug" en de uitslag blijven `📋 63 punten` (T_BORD).  Getest over N 1..8 × 60 dagen × nr 0..2
(`test_het_bord_verklapt_niets`: nooit het antwoord, nooit op de strook).

**Afleiders** (`liever`, in deze volgorde, ≠ goed, > 0, geen dubbele; `Afleiders.vier` vult aan):
- vallen: de staande geteld (s = 10 − f), f + 1, f − 1.
- punten: de buurtafel (f·v + v, f·v − v: een kegel te veel/te weinig), + in plaats van × (f + v).
- samen: het tiental vergeten of dubbel (t − 10, t + 10), één te veel (t + 1).
- terug: de buurtafel (f ± 1), de waarde zelf (v), de staande kegels (10 − f).
Elke kaart vraagt de strook met `spreid: true` (blinde controle 2026-12-11: met drie vaste
vergissingen stond het goede antwoord altijd op dezelfde knop — punten altijd de 3e, samen altijd
de 2e — en kon een kind de som overslaan).  `Afleiders.vier` trekt dan de plek van het goede
antwoord uit het zaad (eerste … laatste, even vaak) en neemt per kant eerst de genoemde
vergissingen; de genoemde vergissingen liggen aan beide kanten van het antwoord.  Vallen heeft
`min` 1 (0 is geen antwoord: de koppen valt altijd).
De test eist per kaart: vier verschillende, precies één goed, binnen min..max, minstens één van
de genoemde vergissingen op de strook (N 1/4/8, 60 dagen, groep 3/4/5); en over N 1..8 × 60
dagen per band staat het goede antwoord op elk van de vier plekken in 15–35 % van de kaarten,
op elke soort kaart soms eerst en soms laatst (`test_de_plek_van_het_goede_antwoord`).

## 4. Rekenen gaat voor

- **R1:** groep 3: reken 1, spel 0; groep 4: reken 2, spel 0; groep 5 samen: reken 3, spel 0;
  terug: reken 1, spel 0.  Een misser is ook reken.  Lopen, rollen, vegen en het feestje gaan
  vanzelf.  `test_rekenaandeel` toetst het met `Reken.beurt()`: groep 4 N 1 (reken 2, spel 0) en
  N 6 met misser (3, 0), groep 5 N 7 samen (3, 0) en N 8 terug met misser (2, 0), groep 3 N 2
  met misser (2, 0).
- **R2:** niets vóór het goede antwoord (geen ster, geen punten op het bord).  De beurt staat in
  `ctx.data()["stand"] = {dag, band, n, nr, stap, missers, ster}`; de getallen komen bij elke
  start opnieuw uit `maak(n, band, dag, nr)` met de EIGEN n/band/dag van de beurt, dus een vraag
  met een misser komt onveranderd terug (zelfde som, zelfde vier in dezelfde volgorde) na ⬅ Terug,
  herladen, `Hotel.morgen()`, een andere groep en een gast meer.  Zonder misser: zelfde dag en
  groep → hervatten; anders nieuw.  Na `af` op dezelfde dag → `nr + 1`.  Een ander dier op de
  spelbalk neemt de beurt over zoals hij staat (review: hij ging terug naar kaart 1 en vroeg een
  goed antwoord opnieuw; `test_een_ander_dier_neemt_de_beurt_over`).
- **R4:** alle kaarten zijn `goed: n`-stroken (centraal terugbetaald, geen `reken_goed`); geen
  eigen keuzes, dus geen `dutje_keuzes` nodig (na een dutje maakt `Ui` zelf drie nieuwe foute).

## 5. Kindtekst, letterlijk (`beurt.gd`)

taak "Gooi de kegels om" · knop "Kegels" · "Hoeveel kegels vielen om?" · "Hoeveel punten is deze
worp waard?" · "Hoeveel punten zijn het samen?" · "Hoeveel kegels moeten er om?" · wolk "🎈 elk %d" ·
bord "📋 Eerst %d punten" (samen) / "📋 %d punten" (terug, uitslag) · slot "%s gooit %d punten!" / "%s gooit %d kegels om!" · "🥳 Hoera!" ·
"🧹 Weg ermee!".  Pictogrammen ⚽ 📋 🎉 🥳 🧹 🎈 — **er is geen 🎳 in de fontsubset**: ⚽ (de bal)
staat voor het spel, 📋 voor het scorebord.  Elke zin ≤ 8 woorden en ≤ 40 tekens mét pictogram
(langste: "🎉 Stampertje gooit 162 punten!", 31).

## 6. Bekend en open

- De gang is maar 36 diep: de baan ligt in de lengte; een gast die door de gang loopt, loopt om de
  baan heen (looppad) of erachter langs.
- Groep 3 heeft alleen de telvraag; punten met kegels van 1 zou dezelfde vraag zijn.
- Gespeeld (speel.js, band 4, tablet + galaxy-a): de kegels stonden eerst rechts achter de plant op
  (108, 30) en waren onzichtbaar → de baan schoof naar x 38..78 (kegels tussen de twee planten); de
  wolk `🎈 elk 6` dekte een staande kegel → hij hangt nu rechts achter de achterste rij.
- Open: na een misser loopt het sippe dier (centrale `Ui.misser`) even over de baan en staat 1–2 s
  voor de kegels; `_houd_bij_de_baan` haalt hem terug.  Niet verholpen (geen tijd meer).
