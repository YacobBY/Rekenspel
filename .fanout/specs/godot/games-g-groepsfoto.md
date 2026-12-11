# Godot-spec — games G: De groepsfoto (`groepsfoto`, dakterras)

Geschreven 2026-12-11 (golf3).  Uit `MINIGAMES-RESEARCH.md` §2 "Groepsfoto", opgetild naar eind
groep 4 (band 4, de vloer) en groep 5.  De regels zijn die van HOTEL.md §9 en AGENTS.md §1/§5:
elk getal staat in de wereld, één tik op een strook van vier, een misser is alleen het sippe
dier met `🔄 Nog een keer` en dezelfde vraag, geen hulp, één ster voor meedoen.
`core/sommen.gd` blijft bevroren: de som staat in `games/groepsfoto/beurt.gd`
(`GroepsfotoBeurt`, puur en statisch, een `RandomNumberGenerator` met een vast zaad).

**Domein.**  Delen als verdelen en als opdelen: de deeltafels tot 10 × 10 (eind groep 4), delen
met rest en "gaat (niet) op" (groep 5).  Geen ander spel vraagt de deling zonder verhaal eromheen
(`tobbe` verdeelt scheppen over dieren, `koekjes` g5 deelt met rest voor de kok; hier is de
VORM het verhaal: even lange rijen, een rooster).

## 1. De plek

- **Kamer:** het dakterras (etage 4).  De **camera op een statief** (`groepsfoto_camera`) staat
  vooraan in het midden, x 52 … 72, z 78 … 96 (geclaimd in `tmp/golf3/plekken.md`): los van de
  telescoop (zone `sterren`, x ≥ 78), de kussenhoek (16, 84), de bioscoopstoelen (x ≤ 44) en de
  klaptafels van `feesttafel` (z ≤ 56).  Zolang er niet gespeeld wordt is hij het rustspul
  `rust_gf_camera`; de ingang `📸 Groepsfoto` hangt eraan (unlock N ≥ 1).
- **Takenbriefje:** `📸 Maak de groepsfoto` (receptie-prikbord, dakterras).
- Besluit: de rijen dieren staan NIET op het dek (acht gasten + tientallen knuffels passen er
  niet en zouden de deur/lift dichtzetten) maar in het **grote beeld** (`GroepsfotoBeeld`,
  `kind: "eigen"`, vast, geen knop).  Alternatief: echte voxelknuffels op het dek — verworpen.

## 2. De beurt (`spel.gd`)

1. Het dier van de beurt (gast met bed, `ctx.voorkeur` gaat voor) loopt naar de camera
   (`ctx.wacht_op`); het is de fotograaf.
2. Het **grote beeld** komt naar voren: links de **wachtende groep** — alle T dieren (de N gasten
   in hun eigen soort, de rest knuffels) in blokken van tien (2 × 5) en losse
   (`Beurt.wachtrij`): zo is T te zien zonder één voor één te tellen.  Rechts het **fotovlak**
   met de rijen als lege bankjes:
   - `per_rij`, `rest`, `half`: d lege bankjes onder elkaar (het aantal rijen is te zien);
   - `rijen`: één bankje met q plekken (de lengte van een rij is te zien).
   - `niet`: alleen de groep; de strook draagt de delingen.
3. Eén kaart (rekenbalk of bij de camera), `reken: true`, strook van vier (zie §3).
4. **Fout:** niets beweegt, geen getal, geen dier gaat zitten: `Ui.misser` (sip, `🔄 Nog een
   keer`, de strook even dicht, het dutje telt mee), `missers + 1`, dezelfde vraag met dezelfde
   vier keuzes in dezelfde volgorde.  Commit eerst, dan kijken: bij een misser NIET het begin
   van de opstelling (dat zou de rijlengte tonen).
5. **Goed:** `ctx.reken_goed()` alleen voor de eigen-keuzekaart (`niet`; `goed: n` betaalt
   centraal), ✓, `ja`.  Pas dan schuiven de dieren in de rijen (`Beurt.opstelling`), bij `rest`
   blijven er r **naast** de foto staan — en pas daarna komt kaart 2.  Na de laatste goede:
   `flits` (wit beeld 0,2 s, `Snd.klik`), de foto hangt even groot in beeld, `tel(missers == 0, ms)`,
   `ctx.taak_klaar`, `ctx.sluit()` na 2,4 s.

**R1:** `per_rij`/`rijen`/`half`/`niet` reken 1, spel 0; `rest` reken 2, spel 0 (de opening niet
meegeteld; lopen, opstellen, flitsen en sluiten gaan vanzelf).  Bewezen met de echte
`Reken.beurt()` per groep, N 1 en N 8 (`test_rekenaandeel`).

**R2:** `ctx.data()` bewaart `stand`: gast, n, band, dag (het zaad), stap (`vraag`, `rest`, `af`),
missers, `t0`.  Alles komt uit `Beurt.maak(n, band, dag)`: na ⬅ Terug, herladen, `Hotel.morgen()`,
een andere N of groep dezelfde vraag.  Vóór het goede antwoord: geen ster, geen vinkje, geen
opstelling, geen foto.

## 3. De som (`beurt.gd`)

T = N gasten + K knuffels (elk dier neemt knuffels mee): N schaalt de rijlengte
(`q_min`: N 1–3 → 3, N 4–7 → 4, N 8 → 5; groep 5 één meer), de deling gaat op zoals de vraag zegt.

| groep | soort (dag even / oneven) | kaart | som | voorbeeld |
|---|---|---|---|---|
| 3 (vloer) | `half` | `📸 Hoeveel dieren per rij bij 2 rijen?` | — | 14 dieren → **7** |
| 4 | `per_rij` | `📸 Hoeveel dieren per rij bij 7 rijen?` | `56 : 7 =` | **8** (N 8, dag 0: `49 : 7` → 7) |
| 4 | `rijen` | `📸 Hoeveel rijen van 7 dieren?` | `42 : 7 =` | **6** |
| 5 | `rest` kaart 1 | `📸 Hoeveel dieren per rij bij 6 rijen?` | `50 : 6 = __ rest` | **8** |
| 5 | `rest` kaart 2 | `📸 Hoeveel staan er naast de foto?` | `50 : 6 = 8 rest __` | **2** |
| 5 | `niet` | `📸 Welke rijen worden niet even lang?` | knoppen `36 : 4`, `36 : 5`, … | **36 : 5** |

- Groep 4: d en q alle tafels 2 … 10, T = d × q, 12 ≤ T ≤ 100.  Groep 5 `rest`: d 3 … 10,
  r 1 … d − 1, 18 ≤ d × q, T ≤ 100.  `niet`: T ≤ 100 met minstens drie delers 3 … 10 (`rijk`),
  drie delers + één niet-deler x (3 … 10, rijen van 2 … 10), klein naar groot.
- **Afleiders (de echte slips):** `per_rij` het aantal rijen i.p.v. de lengte (d), de buurtafel
  q ± 1; `rijen` andersom (q, d ± 1); `half` ± 1 en het totaal; `rest` kaart 2 de aanvulling tot
  een rij (d − r), r ± 1; `niet` de niet-deler naast een deler (36 : 5 naast 36 : 4 en 36 : 6).
  De `goed: n`-stroken bouwt `ui/afleiders.gd` met `liever`; precies één goed.
- **Dutje:** `niet` is een eigen-keuzekaart: `dutje_keuzes` → `Beurt.keuzes_na_dutje(b, wissel)`:
  dezelfde niet-deler, drie ándere delers waar T ze heeft.  De `goed: n`-kaarten wisselen centraal.
- Besluit: groep 4 ook `rijen` (opdelen), niet alleen `per_rij` (verdelen) — beide deeltafels.
  Alternatief: alleen `per_rij` zoals de rij in de brief; verworpen, te eentonig.
- Besluit: `rest` als twee kaarten met de schoolnotatie `50 : 6 = 8 rest 2`; het antwoordvakje
  staat in het gat (`__`).  Alternatief: één kaart "hoeveel blijven er over" — dan is het quotiënt
  nergens gevraagd.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `📸 Groepsfoto` |
| briefje | `📸 Maak de groepsfoto` |
| kaarten | zie §3 (elk ≤ 8 woorden, ≤ 40 tekens, 📸 voorop) |
| `niet`-knoppen | `📸` + `36 : 5` (de deling zelf) |
| zonder gasten | `🛏 nog geen gasten` (wolkje, dan dicht) |

📸 stond al in `fonts/tekens.txt`; geen nieuw teken nodig.

## 5. Bestanden

`games/groepsfoto/spel.tscn`, `spel.gd` (het spel), `beurt.gd` (`GroepsfotoBeurt`, de som,
puur), `beeld.gd` (`GroepsfotoBeeld`: de wachtende groep in tientallen, het fotovlak met de
bankjes, de opstelling en de flits), `modellen.gd` (het voxelmodel `groepsfoto_camera`: camera
op een houten statief), `test_groepsfoto.gd` (14 tests: de som per groep over N 1 … 8 en 60
dagen, de afleiders, het dutje, de teksten, de definitie, een hele beurt per soort met een
misser, herladen, R1 met de echte `Reken.beurt()` per groep en N, R2 na ⬅ Terug /
`Hotel.morgen()` / andere groep / gast minder / spelbalk, vier schermen).
Gedeeld bestand: geen (de camera is een rustspul uit `definitie().rust`, geen `rooms.gd`).

## 6. Open

- De gasten in het grote beeld zijn getekende kopjes in de kleur van hun soort (geen gebakken
  voxelplaat); de knuffels teddybruin.  Een echte plaat per soort zou mooier zijn.
- Spelen in de export (`tools/speel.js`) zie het verslag `tmp/golf3/groepsfoto.verslag.md`.
