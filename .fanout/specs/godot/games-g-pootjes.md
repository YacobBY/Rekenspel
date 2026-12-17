# Godot-spec — games G: Laarsjes voor alle poten (`pootjes`, tuin)

Geschreven 2026-12-11 (golf 3).  Bron: `MINIGAMES-RESEARCH.md` §1 #8 "Pootjessalon / Laarsjes",
opgetild naar eind groep 4 (band 4, de vloer) en groep 5.  De regels zijn die van HOTEL.md §9 en
AGENTS.md §1/§5: elk getal staat in de wereld, één tik op een strook van vier, een misser is alleen
het teleurgestelde dier met `🔄 Nog een keer` (`Ui.misser`) en dezelfde vraag, geen hulp, één ster
voor meedoen.  `core/sommen.gd` blijft bevroren: de som staat in `games/pootjes/beurt.gd`
(`PootjesBeurt`, puur en statisch, een `RandomNumberGenerator` met een vast zaad).

**Domein.**  Een som van twee producten (×4 en ×2) uit een echte groep, en in groep 5 delen met
naar boven afronden of een prijs buiten de tafels.  Alleen een DIERENhotel kan dit: de getallen
staan op de lijven van de dieren (een gans en een eend hebben 2 poten, hond, poes, konijn, vos en
varken 4).  `schoenen` rekent al poten × prijs voor ÉÉN dier (en verkoopt 👢); nieuw hier is de
som van twee producten over de hele groep.  `tobbe`/`voerkar` delen of vermenigvuldigen per gast.

## 1. De plek

- **Kamer:** de tuin (etage 0), het **laarzenrek** onder een blauw afdakje op het vrije gras rechts
  van het hinkelpad: decor (108, 58), model `pootjes_rek` (x −8 … 8, z −4 … 4).  In de beurt staan
  de dieren in rijen dwars over het scherm (gelijke x + z; speeltest 2026-12-17: de oude rij op
  z 80, 10 voxels uit elkaar, was één kluwen): tot vier grote dieren (viervoeters, dan de ganzen)
  een gastbreedte uit elkaar (x − z 30) op x + z 170; vanaf vijf vier achteraan op x + z 145 en
  de rest op x + z 190 in de gaten ertussen; de eendjes klein vooraan (x + z + 28, x − z 9 uit
  elkaar).  Acht grote gasten passen niet zonder wat overlap op het gras (`Spel.plekken`,
  `test_de_dieren_staan_los_van_elkaar`).  Wie tijdens de vraag wegwandelt, wordt teruggeroepen; groep 5's doosjes
  op (94, 60).  Geclaimd in `tmp/golf3/plekken.md` (`poortjes` staat op z 100 … 118, vrij).
  Rustspul `rust_pj_rek` (het rek vol laarsjes); de ingang `👢 Laarsjes` hangt eraan.  `unlock: N ≥ 1`.
  Geen gedeeld bestand aangeraakt (`rooms.gd`, `decor_*.gd` onveranderd).
- **Takenbriefje:** `👢 Laarsjes voor alle poten` (tuin).

## 2. De beurt

1. Het regent in de tuin (een wolkje druppels boven het rek).  De gasten van de beurt (elke gast
   met een bed die niet op weg is) lopen naar het rek en staan in een rij: eerst de viervoeters,
   dan de ganzen, dan de **bezoekende eendjes** (kleine gele eendjes die door het hek komen
   waggelen).  Elk dier staat in de staande pose: alle poten zichtbaar en echt (een gans en een
   eend tonen twee voeten).  Groep 4 en 5: geen pootlabels (regel 2 noemt v en w al).
   De kaart komt als de hele rij staat, of uiterlijk `KAART_NA_S` = 4 s na de start; wie dan nog
   onderweg is (de gasten van boven komen met de lift) loopt door naar zijn plek (review golf3: met
   gasten boven duurde het een halve minuut voor er een som kwam).  De rij ligt vast per start.
2. Eén kaart bij het rek: **`👢 Hoeveel laarsjes voor alle poten?`** (6 woorden, 35 tekens), regel
   2 de som in de volgorde van de rij: **`6 × 4 + 3 × 2 =`** (groep 3: `4 + 4 + 2 + 2 =`), `goed: T`
   met `liever` (de klassieke vergissingen hieronder), strook van vier onder de kaart.
3. **Fout:** de laarsjes blijven in het rek, niemand beweegt, geen getal: `Ui.misser` (het dier
   van de beurt is sip, `🔄 Nog een keer`, de strook even dicht, het dutje telt mee), dezelfde
   vraag met dezelfde vier getallen in dezelfde volgorde.  Er wordt NIETS uitgedeeld bij een
   misser (dat zou tonen hoeveel er over of te kort zijn).
4. **Goed:** ✓, `ja`; dan pas vliegen de laarsjes per dier uit het rek op de poten (een `plop` per
   dier), het getal T als tag op het rek, en de dieren springen door de plassen.  Groep 4:
   `ctx.state.tel(missers == 0, ms)`, `ctx.taak_klaar`, sluiten.
5. **Groep 5, kaart 2** — na een goed antwoord op kaart 1 en VÓÓR de laarsjes uitgedeeld worden
   (review golf3: kaart 2 kwam toen iedereen ze al aanhad, 8 en €3 stonden alleen als tekst): T als
   tag op het rek, en het getal van kaart 2 in de wereld, naast het rek (`pj_voorbeeld`):
   - even dag (+ nr) — een **open doosje met zijn 6 of 8 laarsjes** erin, kaart
     **`📦 Hoeveel doosjes voor alle laarsjes?`**, regel 2 `30 laarsjes, 8 per doosje`, goed = 30 : 8
     naar boven = **4** ("van 8 zijn nodig" had twee lezingen: drie VOLLE doosjes of genoeg voor
     elk laarsje; "voor alle laarsjes" vraagt het afronden, zoals kaart 1 "voor alle poten");
   - oneven dag (+ nr) — **één laarsje met een prijskaartje `€3`**, kaart
     **`💶 Wat kosten alle laarsjes samen?`**, regel 2 **`28 × €3 =`** → €84 (de prijs €3, of €2
     als €3 boven €100 komt; komt ook €2 erboven, dan doosjes).
   Het voorbeeld toont `per`, nooit het antwoord.  Goed → de doosjes komen (de stapel, zoveel als
   het antwoord) / de munten rinkelen (`munt`), DAN de laarsjes op de poten, tel, ster, sluiten.

**R1:** groep 3/4: reken 1 (+ missers), spel 0 · groep 5: reken 2 (+ missers), spel 0 — de opening
niet meegeteld; lopen, laarsjes aantrekken, springen en sluiten gaan vanzelf.  Bewezen met de echte
`Reken.beurt()` per groep, N klein en groot (`test_rekenaandeel`).

**R2:** `ctx.data()` bewaart `stand` = {gast, groep, dag, N, band, ganzen, nr, stap
("som" | "kaart2" | "af"), missers, ster}; de beurt komt uit `PootjesBeurt.maak(N, band, dag,
ganzen, ZAAD, nr)` met de BEWAARDE waarden en de strook zaait op de eigen dag en `nr` van de beurt, dus
⬅ Terug, herladen, `Hotel.morgen()`, een andere N of groep veranderen een open vraag niet.  `nr`
(`beurt_nr`, +1 na een afgeronde beurt) zit ook in de som: de eendjes schuiven per beurt één op, dus
een tweede beurt op één dag vraagt nooit de som die net op het rek stond (review golf3).  Vóór het
goede antwoord: geen ster, geen vinkje, geen laarsjes, geen T-tag.  Na een goede kaart 1 in groep 5
blijft `stap: "kaart2"` bewaard: na herladen staat kaart 2 er (T op het rek, het voorbeeld ernaast,
de laarsjes nog in het rek).  Het dier op de spelbalk neemt een lopende vraag over (de vraag blijft).
De `[probe]`-regels noemen het antwoord pas als de beurt af is.

## 3. De som (`beurt.gd`)

Eén schaalregel: **T = 4·N + 2·(e − g)** — k = 4 (elke gast vier laarsjes), r = 2·(e − g) met g
ganzen onder de gasten en e bezoekende eendjes.  Viervoeters v = N − g, tweevoeters w = g + e.

| groep | wie bij het rek | e | som | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | ≤ 3 viervoeters + ganzen | 1–2 | `4 + 4 + 2 =` | N 2: `4 + 4 + 2 =` → 10 (T ≤ 18) |
| 4 | alle gasten | 1–5 | `v × 4 + w × 2 =` | N 6 (Gerrit de gans): `5 × 4 + 3 × 2 =` → 26; `6 × 4 + 3 × 2 =` → 30 |
| 5 | alle gasten | 2–6 | idem, dan kaart 2 | `6 × 4 + 4 × 2 = 32` → 32 in doosjes van 6 → **6**; of `28 × €3 =` → **84** |

- T ≤ 44 (0 ganzen, N 8, e 6; met de pool 42), hoogstens 14 dieren bij het rek (8 gasten + 6
  eendjes).
- `ganzen` komt in het spel uit het echte hotel (het aantal gasten van soort `gans`); zonder dat
  getal geldt de pool (`ganzen_in_pool`: Gerrit is de vijfde gast).
- **Doosjes** (groep 5): 6 of 8 uit het zaad; past T precies, dan de andere maat als die niet past
  (zo moet er bijna altijd naar boven worden afgerond).  **Prijs**: €3 als T·3 ≤ 100, anders €2.

**Afleiders (`liever`, in deze volgorde) met `spreid: true`** (fix 2026-12-11 na de blinde
controle: met drie vaste vergissingen stond het goede antwoord nooit vooraan of achteraan, en op de
prijskaart altijd op de derde knop): `Afleiders.vier` trekt de PLEK van het goede antwoord uit het
zaad (eerste … laatste, elk ≈ even vaak, `test_het_goede_antwoord_staat_overal`: elke plek 15–35 %
over N 1..8 × 60 dagen per groep) en neemt per kant eerst de vergissingen hieronder, dan buren.
kaart 1 — de tafels verwisseld (`2·v + 4·w`), de tweevoeters vergeten (`4·v`), één dier te veel of
te weinig (T + 4, T − 2, T + 2, T − 4), iedereen vier of twee poten (`4·(v+w)`, `2·(v+w)`), een
tiental ernaast.  Doosjes — de rest vergeten (T : per naar beneden), één te veel, de andere
doosmaat, ± 2.  Prijs — het onthouden vergeten (`28 × 3` → 64), ± p (één laarsje te weinig/veel),
T + p (opgeteld in plaats van keer), T × (p + 1), pas dan ± €10.  Na een dutje: hetzelfde goede
antwoord en drie nieuwe foute; `Ui` laat dan `liever` weg (nieuw zaad, buren, `mijd`), dus de
vergissingen van deze lijst komen na een dutje niet terug.

**Besluiten (AGENTS.md §0).**  (1) Regel 2 toont de som (`6 × 4 + 3 × 2 =`), zoals HOTEL.md §9
("Wat moet ik doen?") vraagt; alternatief was alleen de rij dieren (modelleren zonder som) — dat
maakt de kaart onduidelijk, dus niet.  (2) `goed: n` + `liever` in plaats van eigen `keuzes`: de
strook en het dutje lopen dan centraal (`Ui`), geen eigen `dutje_keuzes` nodig.  (3) Groep 5's
tweede kaart wisselt per dag (doosjes / prijs) in plaats van beide: één beurt blijft 1–3 minuten.
(5) De doosjeskaart toont regel 2 in woorden (`30 laarsjes, 8 per doosje`) en NIET als
`30 : 8 =`: dat is 3 rest 6, terwijl het antwoord 4 doosjes is (naar boven afronden) — een
`=` met 4 erachter zou een foute som tonen.  (Open na de blinde controle van 2026-12-11; besluit
van de fixer: zo laten.)  (4) Laarsjes, geen strikjes: 👢 staat in de fonts, 🥾 niet; regen + plassen maakt de laarsjes echt.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `👢 Laarsjes` |
| briefje | `👢 Laarsjes voor alle poten` |
| kaart 1 | `👢 Hoeveel laarsjes voor alle poten?` |
| kaart 2 | `📦 Hoeveel doosjes voor alle laarsjes?` (37 tekens) · `💶 Wat kosten alle laarsjes samen?` |
| regel 2 | `6 × 4 + 3 × 2 =` · `30 laarsjes, 8 per doosje` · `28 × €3 =` |
| zonder gasten | `🛏 nog geen gasten` (wolkje, dan dicht) |

👢 1F462, 📦 1F4E6, 💶 1F4B6 staan al in `fonts/tekens.txt`; de subset is niet veranderd.

## 5. Bestanden

`games/pootjes/beurt.gd` (`PootjesBeurt`, de som), `spel.tscn` + `spel.gd` (het spel), `modellen.gd`
(`PootjesModellen`: `pootjes_rek`, `pootjes_eend`, `pootjes_laars` — laarsjes rond de poten van een
staand dier, 4 of 2, of één laarsje met `n: 1` —, `pootjes_doos` — een stapel, of met `per` één open
doosje met zijn laarsjes), `test_pootjes.gd` (18 tests).

## 6. Open

- De laarsjes zijn los decor op de plek van elk dier (geen nieuw accessoire in `ArtGasten.KLEDING`):
  ze blijven staan waar het dier stond, ook als het na de beurt wegloopt.
- Een open vraag (misser) blijft dezelfde als er een gast vertrekt; de rij toont dan de gasten die er
  nog zijn, dus de poten op het scherm kunnen een dier afwijken van de som tot de vraag goed is.
- Geen groot beeld (`kind: "eigen"`): de rij dieren in de tuin IS de som (zoals `voerkar`).
- Een gast die in bed SLAAPT wordt voor de beurt nog steeds gewekt en naar het rek gestuurd (hij
  telt mee in de som); met `KAART_NA_S` wacht de kaart niet meer op hem.
