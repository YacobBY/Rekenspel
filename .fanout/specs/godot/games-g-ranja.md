# Godot-spec — games G: De ranjakraan (`ranja`, zwembad)

Geschreven 2026-12-11 (golf3).  Bron: MINIGAMES-RESEARCH.md §3 "Melkrondje / Ranja-tap", opgehoogd
naar eind groep 4 (band 4, de vloer) en groep 5 (band 5).  De regels zijn die van games-b.md §0,
HOTEL.md §9 en AGENTS.md §1/§5: elk getal ligt in de wereld, één tik op een strook van vier, een
misser is alleen het teleurgestelde dier met `🔄 Nog een keer` en dezelfde vraag, geen hulp, één ster
voor meedoen.  `core/sommen.gd` blijft bevroren: de som staat in `games/ranja/beurt.gd`
(`RanjaBeurt`, puur en statisch, leest alleen `Sommen.Prng`).

**Domein.**  Inhoud meten met een maat: hoeveel kannen vult de kraan voor alle bekers?  Delen als
**opdelen** (hoe vaak past 5 in 24?) met **naar boven afronden** als het niet past — de laatste kan is
niet vol, maar je moet hem wel vullen.  Groep 5: liter en milliliter (1 l = 1000 ml, geen dl, geen
komma).  Dat zat nog nergens in het spel (weeg meet kg, snoeppot schat, koekjes deelt met rest
"voor de kok" — hier gaat de rest juist in een kan EXTRA).

## 1. De plek

- **Kamer:** het zwembad (etage 0, buiten).  Een **ranjatafel** (een vat met een kraan op een
  tafel, midden (34, 70)) op het gras **links voor**, los van het bad (x 18…134, z 12…44), van de
  eendjesplank (x 62…78, z 66…76, golf3 `eendjes`) en van de poort naar de tuin; het dier van de
  beurt rechts ervan (50, 76), de kannen ervoor (z 84): x 22…56, z 58…84 (geclaimd in
  `tmp/golf3/plekken.md`).  Rustspul `rust_ranja_tafel` zolang er niet gespeeld wordt; de ingang
  `🥤 Ranja` hangt eraan.  `unlock: N ≥ 1`.
- **Takenbriefje:** `🥤 Schenk ranja bij het zwembad` (zwembad).

## 2. De beurt (`spel.gd`, `beurt.gd`)

1. Het dier van de beurt (een gast met een bed; `ctx.voorkeur` gaat voor) loopt naar de kraan.
2. Op de tafel staan **alle bekers** van de beurt, één rij per gast (groep 4: N rijen van k; groep 5:
   B bekers met hun maat "250 ml" op een etiket), ernaast **één lege kan** met haar maat (links van
   de tafel, `ranja_kan_maat`, vanaf het begin van de beurt; 2026-12-13): één streepje = één beker,
   groep 4 de kan (4/5/6/8/10 streepjes), groep 5 de bekers in één liter (1000 : 250 = 4 streepjes).
   De volle kannen na het goede antwoord hebben dezelfde streepjes.
3. **Kaart 1 — hoeveel samen** (`goed: n`, Afleiders, eigen `liever`):
   - groep 4: `🥤 Hoeveel bekers ranja samen?` / `6 × 4 =` → 24;
   - groep 5: `🥤 Hoeveel milliliter ranja samen?` / `16 × 200 ml =` → 3200;
   - groep 3 (vloer, alleen via `groep3()`): `4 + 4 =` → 8.
4. **Kaart 2 — hoeveel kannen** (`goed: n`): `🥤 Hoeveel kannen heb je nodig?`, regel 2
   `24 bekers, 1 kan = 5 bekers` (groep 5 `3200 ml, kannen van 1 liter`).  Tot 2026-12-13 stond er
   "moet je vullen" en "5 in een kan": twee lezingen (7 kannen worden vol, de 8e niet; bekers gaan
   niet IN een kan).  Bewust GEEN `24 : 5 =`: met
   afronden naar boven klopt het is-teken niet (alternatief `24 : 5 = 4 rest 4` en dan nog een vraag
   — te veel stappen op één kaart).
5. **Fout** (op elke kaart): de centrale misser van de strook (het dier sip, `🔄 Nog een keer`, de
   strook even dicht; het dutje telt mee), `missers + 1`, dezelfde vraag met dezelfde vier keuzes.
   Er wordt NIETS geschonken bij een misser: de kraan blijft dicht (commit first, then watch).
6. **Goed op kaart 2:** pas dan draait de kraan open en vult kan na kan (`Beurt.vulling`:
   `[5, 5, 5, 5, 4]`), de bekers worden gevuld en elke gast aan het zwembad drinkt (`knabbel`, blij).
   De laatste kan houdt `over` over (1 beker / 800 ml) — dat ziet het kind pas NA het goede antwoord.
   `ctx.state.tel(missers == 0, ms)`, `ctx.taak_klaar`, `ctx.sluit()`.

**R1** (zonder de openingstik): reken 2 (+1 per misser), spel 0 in elke groep en bij elke N — lopen,
schenken, drinken en sluiten gaan vanzelf.  Bewezen met de echte `Reken.beurt()` (`test_rekenaandeel`).

**R2:** `ctx.data()` bewaart `{n, band, dag, nr, stap, missers, ster}`; de beurt komt uit
`Beurt.maak(n, band, dag, nr)` met die eigen waarden, dus herladen, ⬅ Terug, `Hotel.morgen()`, een
andere N of groep veranderen een open vraag niet.  De strook zaait met de eigen `dag` en `nr` van de
beurt.  `nr` = `ctx.data()["beurt_nr"]`, opgehoogd na een AFGERONDE beurt: een tweede beurt op één dag
vraagt een andere som (2026-12-13; daarvoor was het de hele dag dezelfde som, twee onthouden tikken).

## 3. De som (`beurt.gd`)

Eén schaalregel: **T = k·N** bekers (één rij van k per gast), kannen **J = ⌈inhoud : kan⌉**.

| groep | k (bekers per gast) | kan | voorbeeld |
|---|---|---|---|
| 3 (vloer) | 2 | 5 bekers | N 4: `4 + 4 = 8` → 2 kannen |
| 4 | N 1 → 9, N 2 → 6…9, N 3 → 4…9, N 4…5 → 3…9, vanaf N 6 → 2…9 (alle tafels tot 9, 2026-12-11) | 4, 5 (×2), 6, 8, 10 bekers; nooit N of k | N 6: `6 × 6 = 36` → kan 5 → **8** kannen (laatste 1 beker) |
| 5 | zo dat 6…20 bekers samen (N 1 → 6…8, N 8 → 1…2) | 1 liter; beker 250 (×2), 200 of 500 ml | N 8: `16 × 200 ml = 3200 ml` → **4** kannen |

- Groep 4: T ≤ 72, J 2…9 (delen binnen de tafels 4, 5, 6, 8, 10).  De kan is nooit N (dan is het
  antwoord k, het getal van kaart 1) en nooit k (dan is het antwoord het aantal rijen); de kan van 10
  maakt 7 × 8, 8 × 8 en 8 × 9 mogelijk.  Groep 5: 6…20 bekers, ml ≤ 8000, J 3…8, altijd hele ml.
- Hooguit 9 kannen (groep 5: 8): ze staan in één rij vóór de tafel, x 14…54 (2026-12-13; met J tot 18
  liep de rij van x −8 tot 77, door de muur).
- Elke `goed: n`-kaart vraagt `spreid: true`: de plek van het goede antwoord op de strook komt uit het
  zaad (2026-12-11).  Over N 1…8 × 60 dagen staat het goede antwoord per kaart op elke plek in 10…45 %
  van de beurten (kaart 2 groep 5 daarom minstens 3 kannen).
- Ongeveer de helft van de beurten past precies, de andere helft niet: het zaad
  (`ZAAD + dag·7919 + N·131 + band·17 + nr·1009`) kiest eerst "past/past niet", dan één van ALLE
  paren (k, kan) — groep 5 (k, beker) — die dat geven, elk even vaak.
- **Foute keuzes (klassieke slips)**, drie eigen `liever` per kaart, `Afleiders.vier` vult niets bij:
  - kaart 1 groep 4: een rij te weinig `T − k`, een rij te veel `T + k`, opgeteld i.p.v. keer `N + k`;
  - kaart 1 groep 5: een beker te weinig/te veel `ml ± c`, een nul vergeten `B × c : 10`;
  - kaart 2: de rest vergeten (naar beneden afgerond, `J − 1`) of één te veel, de overgebleven bekers
    als antwoord, de maat van de kan; groep 5: `1 l = 100 ml` (`ml : 100`, 3200 → 32) en het aantal
    bekers.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🥤 Ranja` |
| briefje | `🥤 Schenk ranja bij het zwembad` |
| kaart 1 | `🥤 Hoeveel bekers ranja samen?` (groep 3/4) · `🥤 Hoeveel milliliter ranja samen?` (groep 5) |
| kaart 2 | `🥤 Hoeveel kannen heb je nodig?` |
| regel 2 | `6 × 4 =` · `4 + 4 =` · `16 × 200 ml =` · `24 bekers, 1 kan = 5 bekers` · `3200 ml, kannen van 1 liter` |
| klaar | `✅ Iedereen heeft ranja!` |
| zonder gasten | `nog geen gasten` (wolkje, dan dicht) |

🥤 is het enige drinkteken in `fonts/tekens.txt` (geen kan, fles of druppel): de kaart zegt "kannen"
in woorden; de fontsubset is niet veranderd.

## 5. Beslissingen (AGENTS.md §0) en alternatieven

- Twee kaarten per beurt (eerst samen, dan kannen) i.p.v. alleen de kannen: het totaal moet het kind
  zelf maken (de tafels), en R1 heeft zo 2 tegen 0.  Alternatief: alleen kaart 2 met T als getal op
  de tafel.
- De kan van groep 4 wisselt (4/5/6/8/10) zodat "kannen = gasten" geen truc wordt; 5 komt het vaakst.
- Groep 5 meet in ml met een kan van precies 1 liter; de bekermaat wisselt (250/200/500 ml).

## 6. Bestanden

`games/ranja/beurt.gd` (`RanjaBeurt`, de som), `spel.tscn` + `spel.gd` (het spel), `modellen.gd`
(`RanjaModellen`: `ranja_tafel` = tafel met vat, kraan en de bekers in rijen, param `vol`;
`ranja_kan` = een kan met streepjes, param `streep`/`vul`), `test_ranja.gd` (16 tests; 2026-12-11: 11 — 6 voor de som,
5 voor het spel — definitie, een beurt per groep met een misser op elke kaart, R2 na ⬅ Terug /
herladen / nieuwe dag / andere groep / gast minder, `test_rekenaandeel` met de echte
`Reken.beurt()`, vier schermen).  Geen gedeeld bestand veranderd: de tafel is rustspul van het spel
zelf (`definitie().rust`), geen `rooms.gd`- of `decor_*.gd`-wijziging.

## 7. Open

- Niet gespeeld in de export (`speel.js`): de tijd van golf3 was op.  Te kijken: past de tafel van
  9 × 8 bekers (21 × 21 voxels) tussen het dek en de eendjesplank; staan de kannen (z 84) nog in
  beeld op 740 × 360.
- Groep 5 laat de bekers als bekers zien, niet hun ml; het etiket "250 ml" staat alleen in regel 2
  (`16 × 200 ml =`).
