# Godot-spec — games G: De wip (`wip`, speelzaal)

Geschreven 2026-12-11 (golf 3).  Bron: `MINIGAMES-RESEARCH.md` §1 #3 "De wip", opgetild naar band 4
(eind groep 4, de vloer) en band 5.  De regels zijn die van AGENTS.md §1/§5 en HOTEL.md §9: elk getal
ligt in de wereld, één tik op een strook van vier, een misser is alleen het teleurgestelde dier
(`Ui.misser`, `🔄 Nog een keer`) en dezelfde vraag, geen hulp, één ster voor meedoen.
`core/sommen.gd` blijft bevroren: de som staat in `games/wip/beurt.gd` (`WipBeurt`, puur en statisch,
leest alleen `Sommen.Prng` en `Afleiders.vier`).  Vorm gekopieerd van `weeg` (de balans in de kas).

**Domein.**  Gelijkheid: "=" betekent "weegt even zwaar", niet "schrijf de uitkomst op".  Ontbrekende
term (`28 = 19 + __`) en, in groep 5, compenseren met keer (`6 × 8 = 4 × __`).  `weeg` laat het kind
gewichten LEGGEN tot de balk recht hangt; de wip laat het kind de ontbrekende kilo's KIEZEN, de wip
kantelt nooit tijdens het denken.

## 1. De plek

- **Kamer:** de speelzaal (etage 3).  Een houten wip (`wip_wip`, eigen voxelmodel in
  `games/wip/modellen.gd`) staat als decor van het spel; geclaimd in `tmp/golf3/plekken.md`
  vóór hij geplaatst wordt.  Geen gedeeld bestand nodig voor de wip zelf (decor via `ctx.wereld`).
- **Ingang:** `⚖️ Wip` aan de wip (hotspot, `unlock: N ≥ 1`).  **Takenbriefje:** `⚖️ Maak de wip
  gelijk` (prio 6, speelzaal).

## 2. De beurt (`spel.gd`, `beurt.gd`)

1. Het dier van de beurt (een gast met een bed; het dier van de spelbalk gaat voor) loopt naar de wip
   en staat vóór de wip (62, 60), laag genoeg dat het de plank nooit bedekt; de wip draait om (48, 32), armen 20 (`ctx.wacht_op`).
2. Op de LINKERarm liggen m zandzakken (etiket `4 × 7 kg`: de linkerkant van de som), op de
   RECHTERarm een kist (etiket `19 kg`) en een lege plek; groep 5 "keer": rechts a blauwe zakken
   (etiket `4 × ? kg`).  Review 2026-12-11: één `7 kg` boven een hoop van vier zakken zei
   "links weegt 7".  De wip
   staat **stil en recht** op twee speelblokken: hij kantelt NIET vóór het antwoord (een kanteling
   zou zeggen welke kant op te corrigeren).  Alles op de plank hoort bij één model (`wip_wip`,
   `params` l/r/kist/x/kant/blok), zoals de gewichten op de schalen van `weeg`.
3. Eén kaart, `reken`: **`⚖️ Hoeveel kilo moet erbij?`** (plus; groep 5 "keer": **`⚖️ Hoeveel
   kilo weegt één blauwe zak?`**; groep 3 `⚖️ Hoeveel moet erbij?`).  Review 2026-12-11: "Hoeveel
   kilo maakt de wip gelijk?" had twee goede lezingen (de zak erbij, 9, of de hele rechterkant,
   28 — en 28 staat als slip op de strook); in "keer" één zak (10) of alle blauwe samen (40).
   Somregel `4 × 7 = 19 + __`, en een `goed: n` strook van vier
   getallen (`ui/afleiders.gd`, met het EIGEN zaad van de beurt, `liever`, `spreid: true`, `min` 1, `max_getal` 99; de beurt bewaart hetzelfde als `max_getal`).
4. **Fout:** de wip **wiebelt symmetrisch op zijn plek** (links-rechts-links even ver, terug naar
   recht — nooit een kanteling naar het antwoord), `Ui.misser` (het dier sip, de strook even dicht,
   het dutje telt mee), `missers + 1`; dezelfde vraag, dezelfde vier getallen in dezelfde volgorde.
   Er komt niets op het zitje, er verschijnt geen getal.
5. **Goed** (eerst kiezen, dan kijken): ✓ en het getal in het gat, `ja`, een groene zak ploft naast
   de kist (het etiket rechts wordt `19 kg + 9 kg`; groep 5 "keer": de `?`-zakken worden groen,
   etiket `4 × 10 kg`), de blokken gaan weg, de plank zwaait één keer en hangt **recht**, `hup`, hartjes,
   het dier blij; `ctx.state.tel(missers == 0, ms)`, één ster
   (`ctx.taak_klaar`), na 2 s sluit het spel zichzelf.

**R1:** reken 1 (+1 per misser), spel 0 — de opening niet meegeteld; lopen, zitten, wiebelen en
sluiten gaan vanzelf.  Groep 3, 4 en 5, kleine en grote N: bewezen met de echte `Reken.beurt()`.

**R2:** de beurt bewaart haar stand in `ctx.data()`: gast, n, band, dag, nr, stap, missers, ster.
De som en de strook komen uit `WipBeurt.maak(n, band, dag, nr)` met die bewaarde n/band/dag/nr en
het zaad van de beurt (nr = `beurt_nr`, na een AFGERONDE beurt + 1: review 2026-12-11, een tweede
beurt op één dag was dezelfde som en werd uit het hoofd getikt) (`zaad` gaat als `o.zaad` naar de kaart, dus `Hotel.morgen()` verandert de strook
niet).  Een vraag met een misser komt onveranderd terug na ⬅ Terug, herladen, `Hotel.morgen()`,
een andere groep, een gast minder en de dierwissel.  Vóór het goede antwoord: geen ster, geen
vinkje, geen zak op het zitje, geen rechte wip.

## 3. De som (`beurt.gd`)

Links m zakken van k kilo (k = de tafel van de dag, 6 … 9), rechts het dier (W) en het gat.

| groep | m | soort | voorbeeld | antwoord |
|---|---|---|---|---|
| 3 (vloer) | N, 2 … 4 | plus, k 2 … 5, ≤ 20, herhaald optellen | `2 + 2 + 2 + 2 = 7 + __` | 1 |
| 4 | N, 3 … 8 | plus, gat 4 … 29, over het tiental | `4 × 7 = 19 + __` · `8 × 7 = 29 + __` | 9 · 27 |
| 5 | N + 1, 4 … 9 | "keer": a zakken rechts, a ≠ m, a ≠ k | `5 × 8 = 4 × __` · `4 × 9 = 3 × __` | 10 · 12 |
| 5 | N + 1, 4 … 9 | "plus": een groter gat 12 … 49 | `9 × 9 = 58 + __` | 23 |

- **Schaalregel** (AGENTS.md §1): links = k·m met m die meegroeit met N.  Groep 5 wisselt per dag
  en per beurt (`(dag + N + nr) % 2 == 0` → keer); heeft geen tafel 6 … 9 een passende a, dan plus.
- **Over het tiental:** groep 4 kiest W zo dat de eenheden van W groter zijn dan die van k·m (28 − 19);
  alleen 7 × 7 = 49 kan dat niet (≥ 90 % van alle beurten kruist, getest).  Nooit een ronde W of gat.
- **De slips** (`liever`, de klassieke fouten):
  - plus: het totaal links (28: "=" gelezen als "schrijf de uitkomst"), het geleende tiental vergeten
    (19), kleinste-van-grootste per cijfer (11), een tiental te veel eraf, één te ver geteld;
  - keer: optellend compenseren (`6 × 8 = 4 × __`: "6 is 2 meer dan 4, dus 8 + 2" → 10), de factor
    overgeschreven (8), het totaal links (48), de andere factor, één ernaast;
  - groep 3: het totaal links, het getal rechts overgeschreven, één ernaast.
- **Plek op de strook** (blinde controle 2026-12-11, major: in groep 4 stond het antwoord in een derde
  van de stroken BOVENAAN drie getallen op een rij): de kaart vraagt een `spreid: true` strook
  (`Afleiders.vier`); het zaad kiest de plek van het goede antwoord (1e … 4e, elk even vaak) en de
  slips worden per kant genomen, in de volgorde van `liever` (beide kanten: het totaal links en
  kleinste-van-grootste, ± 10, ± 1; geen ± 2 meer).  Getest over N 1 … 8 × 60 dagen per groep: elke
  plek 15–35 %, en geen plek in een rij van drie wint vaker dan 15 %; geen regel op de vorm van de
  strook alleen (een buurgetal, een eenling, het midden van drie op een rij of met hetzelfde
  eindcijfer, halverwege twee) wint vaker dan 40 % (`test_de_vorm_van_de_strook_verraadt_niets`).
- **Groep 3:** het goede antwoord is nooit het getal rechts (`5 + 5 + 5 + 5 = 10 + __` kan niet meer:
  overschrijven zou goed zijn).
- **Kleine N:** groep 4 heeft m = 3 bij N 1 … 3, groep 5 m = 4 bij N 1 … 3 — bewust: minder dan drie
  zakken van een tafel 6 … 9 is geen eind-groep-4-som; de som verschilt per dag (k en W uit het zaad).

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `⚖️ Wip` |
| briefje | `⚖️ Maak de wip gelijk` |
| kaart, plus | `⚖️ Hoeveel kilo moet erbij?` (groep 3 `⚖️ Hoeveel moet erbij?`) |
| kaart, keer | `⚖️ Hoeveel kilo weegt één blauwe zak?` |
| somregel | `4 × 7 = 19 + __`, `5 × 8 = 4 × __`, `2 + 2 + 2 + 2 = 7 + __` |
| klaar | `⚖️ De wip hangt recht!` |
| etiket links | `4 × 7 kg` (groep 3 `2 + 2 + 2 + 2`) |
| etiket rechts | `19 kg`, na goed `19 kg + 9 kg`; keer `4 × ? kg`, na goed `4 × 10 kg` |
| zonder gasten | `nog geen gasten` (wolkje, dan dicht) |

⚖️ staat al in de fonts (het pictogram van `weeg`); geen nieuw teken.

## 5. Besluiten (AGENTS.md §0) en het alternatief

- **Strook van getallen (`goed: n`), geen strook van vier vriendjes met gewichten** (het onderzoek).
  Getallen houden de som zichtbaar en laten de centrale misser en het dutje hun werk doen; dieren met
  een kilo-etiket zijn leuker maar vragen eigen `keuzes` + `dutje_keuzes`.  Terug te draaien.
- **Zandzakken links, niet N gasten** — zes soorten dieren van precies 7 kilo is onwaar, en bij N = 1
  is er maar één dier.  Alternatief: knuffels.
- **Een kist rechts, het dier ernaast in plaats van óp de wip** (het onderzoek zet het dier op het
  zitje).  Een dier kan in deze wereld niet op hoogte staan (dieren lopen op de vloer); het in het
  model tekenen zou een tweede, stilstaand dier geven.  Alternatief: een dier-plaat in het model.
- **Groep 5 "keer" en "plus" wisselen per dag**, niet twee kaarten per beurt (een beurt blijft 1–3
  minuten, R1 blijft ruim).
- **Geen kanteling vóór het antwoord**, ook niet "zwaar links": de wip rust op een blok.

## 6. Bestanden

`games/wip/beurt.gd` (de som, puur), `spel.tscn`, `spel.gd` (het spel), `modellen.gd`
(`WipModellen`: `wip_wip`), `test_wip.gd` (20 tests: de som, het model, een beurt per groep met
misser, meteen goed, zonder gasten, herladen, R1 met `Reken.beurt()`, R2, vier schermen).  Geen
gedeeld bestand veranderd: de wip is rustspul (`definitie().rust`) en spel-decor.
