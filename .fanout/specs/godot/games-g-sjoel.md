# Godot-spec — games G: De sjoelbak (`sjoel`, speelzaal)

Geschreven 2026-12-11 (golf3).  Bron: `MINIGAMES-RESEARCH.md` §1 #6 "Sjoelbak met de gasten",
opgetild naar eind groep 4 (band 4, de vloer) en groep 5 (band 5).  De regels zijn die van
games-b.md §0, HOTEL.md §9 en AGENTS.md §1/§5: elk getal ligt in de wereld, één tik op een strook
van vier, een misser is alleen het teleurgestelde dier met `🔄 Nog een keer` (`Ui.misser`) en
dezelfde vraag, geen hulp, één ster voor meedoen.  `core/sommen.gd` blijft bevroren: de som staat
in `games/sjoel/beurt.gd` (`SjoelBeurt`, puur en statisch, een eigen `RandomNumberGenerator`).

**Domein.**  Gewogen tellen: aantal × waarde per vakje (tafels 2, 3, 4), optellen over het tiental
tot 100; in groep 5 de rijtjesbonus (een schijf in elk vakje = 20) en totalen tot ≈ 150.  Nog in
geen ander spel: sterren telt patronen, voerkar k·N, hier tellen dingen elk iets anders.

## 1. De plek

- **Kamer:** de speelzaal (etage 3), rechts, lang langs z: x 90 … 112, z 30 … 74 (geclaimd in
  `tmp/golf3/plekken.md`; los van de ballenbak, de kussenhoek, de bouwplan-hoek x 66 … 86 en de
  ezel van `spiegel`).  Achteraan (z ≈ 32) de vier poortjes **2 · 3 · 4 · 1** (de echte
  Nederlandse sjoelbak), vooraan de schuiver (z 70 … 76).
- **Ingang:** `🪵 Sjoelbak` op de bak (🥏 staat niet in de fonts; 🪵 = hout, de bak is van hout).
- **Takenbriefje:** `🪵 Sjoel met de gasten` (speelzaal, `unlock: N ≥ 1`).

## 2. De beurt

1. Het dier van de beurt loopt naar de schuiver.  Zijn schijven liggen al geschoven (geschreven,
   geen natuurkunde): de meeste in de vakjes, 1 … 3 gleden terug en liggen voor de poortjes
   (`terug`, tellen niet).
2. **Groot beeld** (`kind: "eigen"`, `SjoelBord`): de bak van boven, de vier vakjes met hun getal
   erboven, de schijven per vakje in kolommen van vijf (zo telt een kind in één oogopslag), de
   teruggegleden schijven los op de bak.  Groep 5: onderaan het **bordje 20** met één rijtje van
   vier schijven erop (een uit elk vakje, op elke schijf de waarde 2 3 4 1), en op de bak is ÉÉN
   rijtje met goud omlijnd: de onderste schijf van elk vakje (review 2026-12-13: de regel zonder
   lezen; er liggen altijd minstens twee rijtjes, dus het omlijnde verraadt niets).  Het wolkje
   `🪵 Een rijtje is 20 punten` blijft staan zolang kaart 1 open is, ook na een misser.
   Het model in de kamer (`sjoel_bak`) toont ELKE schijf, klein, in kolommen van vijf.
3. **Kaart 1** (rekenbalk of zwevend bij de bak, `goed: n`, strook van vier):
   - groep 4 `vak`: **`🪵 Hoeveel punten in het vak van 4?`** (of van 3; the gate named by its VALUE, not its place — the gates stand 2·3·4·1) → c × v.
   - groep 5 `rijtjes`: **`🪵 Hoeveel punten voor de rijtjes?`** → 20 × s.
   - groep 3 (vloer, alleen `groep3()`): meteen kaart 2.
4. Goed → pas DAN: groep 4: onder elk vakje komt zijn puntental; groep 5: de s
   rijtjes schuiven naar het bordje, het bordje toont 20 × s, de rest blijft in de vakjes en
   onder elk vakje staan de punten van wat er over is (review 2026-12-13).
5. **Kaart 2** `samen`: **`🪵 Hoeveel punten samen?`**, groep 3/4 met de som eronder
   (`10 + 12 + 16 + 4 =`), groep 5 zonder (de 120 staat op het bordje, de rest onder de vakjes).
6. **Fout** (elke kaart): `Ui.misser` (dier sip, `🔄 Nog een keer`, strook even dicht, het dutje
   telt mee), `missers + 1`; dezelfde vraag, dezelfde vier getallen in dezelfde volgorde.  Geen
   schijf beweegt, geen getal verschijnt, het bordje blijft leeg.
7. **Goed op kaart 2:** de score komt op een rozet boven de bak, `hoera`, het dier blij,
   `ctx.state.tel(missers == 0, ms)`, `ctx.taak_klaar` (één ster), na 2 s dicht.

## 3. De som (`beurt.gd`)

Poortjes `WAARDEN = [2, 3, 4, 1]`; schijven in de vakjes **S = k·N + r**; elk vakje ≤ 10.

| groep | S | kaarten | voorbeeld (N, dag 2) |
|---|---|---|---|
| 3 (vloer) | 3 + N/3, ≤ 3 per vakje, totaal ≤ 20 | `samen` | N 3: 0 / 2 / 1 / 1 → 6 + 4 + 1 = **11** |
| 4 | 2·N + 4 … 6, elk vakje ≥ 1, vraagvakje 3 … 9 | `vak`, `samen` (≤ 100) | N 6: 5 / 4 / 4 / 4 → vakje 3: 4 × 3 = **12**; 10 + 12 + 16 + 4 = **42** |
| 5 | 3·N + 3 … 6 (minstens 4·s + 2), s = 2 … 6 rijtjes (ook bij N 1–2 tot 3), ≥ 2 over | `rijtjes`, `samen` (≤ 150) | N 8: 6 / 6 / 9 / 7 → 6 rijtjes = **120**; 120 + 12 + 1 = **133** |

Onderzoeksvoorbeelden als vaste toets: 4 / 3 / 5 / 2 → zonder bonus 39, met 59; 8 / 7 / 9 / 4 → 117.

**Afleiders** (`liever`, vooraan wat een kind echt doet; `Afleiders.vier` vult aan):
- `vak`: c + v (plus in plaats van keer), c·v − v en c·v + v (een schijf mis/te veel), c (alleen geteld).
- `samen` groep 4: ÉÉN tiental ernaast (+10 of −10, uit het zaad: nooit −10, goed en +10 samen
  op de strook — "de middelste van drie" is geen regel), totaal ∓ de twee kleinste delen (een
  vakje vergeten / dubbel geteld), ±1, ±2 — minstens drie per kant (`slips_optellen`).
- `rijtjes`: 10·s (2 + 3 + 4 + 1 zonder bonus), 20·(s ± 1), 4·s (de schijven geteld).
- `samen` groep 5: als groep 4 over het bordje en de punten onder de vakjes, plus zonder bonus
  en het bordje vergeten.
- `samen` groep 3: alleen de schijven geteld, ±1.

**Plek van het goede antwoord** (blinde check 2026-12-11): elke `goed: n`-kaart geeft
`spreid: true` mee, zodat `Afleiders.vier` de plek van het goede antwoord uit het zaad
trekt (eerste/tweede/derde/laatste even vaak) en de genoemde slips per kant neemt;
zonder dat stond het antwoord in groep 4 ALTIJD op de derde knop.  Groep 5 vraagt
minstens TWEE rijtjes: het bordje toont al dat één rijtje 20 is, dus s = 1 zou het
getal van het bordje vragen.  `test_de_plek_van_het_goede_antwoord_wisselt`,
`test_groep_5_vraagt_minstens_twee_rijtjes`.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🪵 Sjoelbak` |
| briefje | `🪵 Sjoel met de gasten` |
| kaart | `🪵 Hoeveel punten in het vak van 4?` · `🪵 Hoeveel punten voor de rijtjes?` · `🪵 Hoeveel punten samen?` |
| regel (groep 5) | `🪵 Een rijtje is 20 punten` |
| zonder gasten | `nog geen gasten` |

## 5. R1, R2, R4

- **R1:** groep 3: reken 1, spel 0; groep 4 en 5: reken 2, spel 0 (een misser telt reken + 1).  Het
  lopen, voordoen, schuiven en sluiten gaan vanzelf.  Bewezen met de echte `Reken.beurt()`.
- **R2:** `ctx.data()` bewaart `stand`: gast, dag, N, band, nr, stap (0/1/2), missers, ster.  De bak
  en de kaarten komen uit `SjoelBeurt.maak(N, band, dag, nr)` — een andere dag, N of groep
  verandert een open beurt niet; de strook is gezaaid met de dag van de beurt.
- **R4:** alleen `goed: n`-stroken (het centrale `Reken.goed` en dutje); geen eigen keuzes.

## 6. Bestanden

`games/sjoel/spel.tscn`, `spel.gd` (het spel), `beurt.gd` (`SjoelBeurt`, de som, puur), `bord.gd`
(`SjoelBord`, het grote bord van boven), `modellen.gd` (`SjoelModellen.bak`, model `sjoel_bak`, ook
het rustmodel waar de ingang aan hangt), `test_sjoel.gd` (13 tests).  Geen gedeeld bestand
veranderd (geen `mijd` in `rooms.gd`: de bak is decor, geen meubelplek; zie §7).

## 7. Besluiten (eigenaar kan terugdraaien)

- **Groep 4 zonder rijtjesbonus** (de rij van het briefje), de bonus pas in groep 5.  Alternatief:
  bonus al in groep 4 zoals het onderzoek (59), te veel stappen voor eind groep 4.
- **Kaart 1 vraagt één vakje** (`goed: n`), niet "welk vakje geeft de meeste punten" met eigen
  keuzes: dat zou vier tafels plus vergelijken in één tik zijn, en eigen keuzes kunnen na een
  dutje geen nieuwe foute vakjes tonen (er zijn er maar vier).
- **De puntentallen per vakje verschijnen pas na kaart 1 goed** en staan dan als som onder kaart 2
  (groep 4): het optellen over het tiental is de tweede stap.  Groep 5 krijgt geen somregel: de
  rest per vakje uitrekenen is daar het werk.
- **Pictogram 🪵** in plaats van 🥏 (niet in de fonts).
- **Regel "voorgedaan" als vast bordje + wolkje**, geen schuif-animatie heen en terug (die zou
  op een telefoon de kaart vertragen).  Alternatief: de animatie, later toe te voegen in `SjoelBord`.
- **Geen `mijd` in `rooms.gd`** (de bouwplan- en wip-werkers bouwen in dezelfde kamer: één
  gedeeld bestand minder om samen te voegen).  Gevolg: een gekocht meubel of een dwalende gast kan
  op de plek van de bak komen; de lead kan `{"x0": 90, "x1": 112, "z0": 30, "z1": 74}` toevoegen.
