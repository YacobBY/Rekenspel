# Godot-spec — games G: Pannenkoeken delen (`taart`, keuken)

Geschreven 2026-12-11 (golf3).  Bron: `MINIGAMES-RESEARCH.md` §1 #1 "Taartpunten" (SLO groep 4:
"12 pannenkoeken, de helft is voor de tafel"; groep 5: "een kwart van een klas van 20"),
opgetild naar eind groep 4 (band 4, de vloer) en groep 5.  De regels zijn die van AGENTS.md §1/§5
en HOTEL.md §9: elk getal ligt in de wereld, één tik op een strook van vier, een misser is alleen
het teleurgestelde dier (`Ui.misser`) en dezelfde vraag, geen hulp, één ster voor meedoen.
`core/sommen.gd` blijft bevroren: de som staat in `games/taart/beurt.gd` (`TaartBeurt`, puur en
statisch, leest alleen `Sommen.Prng`).

**Domein.**  Breuken als delen van een geheel: **alleen ½ en ¼**, als taartpunt-plaatje op een
bordje — nooit derden, nooit "driekwart" als woord.  Overlap: `tobbe` (eerlijk delen als getal; groep 4 `helft` herhaalt tobbe's `T : 2 =` en
zijn cijferhelft-vergissing — wat taart toevoegt is ¼ / de helft van de rest en groep 5) en
`koekjes` (`verdeel`, delen met rest); hier is het deel van ÉÉN plaat het punt.

## 1. De plek

- **Kamer:** de keuken (etage 1).  De bakplaat (`taart_plaat`, `games/taart/modellen.gd`) staat
  OP het fornuis (80, 6), y 12 (de kookplaat); de bordjes aan de voorrand.  Het model telt
  PRECIES wat het grote bord telt: de stapels van tien in twee rijen van vijf achter, de losse in
  twee rijen van vijf voor (review 2026-12-13: 38 werd 3 stapels + 6 los).  De kok (het dier van
  de beurt) staat ervoor op (80, 24).  Geclaimd in `tmp/golf3/plekken.md` (x 70..90, z 2..30);
  `snoeper` heeft de keukentafel (104, 98).  **Geen rustspul:** de ingang hangt aan het fornuis
  zelf en de plaat staat er alleen tijdens een beurt — `test_voerkar`
  (`test_stop_laat_de_wereld_schoon`) wil geen los decor in de keuken als niemand speelt
  (alternatief: een rustende plaat + die test aanpassen; niet gedaan, andermans test).
  Geen gedeeld bestand veranderd.
- **Ingang:** `🍽 Pannenkoeken` (pictogram + woord), `unlock: N ≥ 1`.  **Takenbriefje:**
  `🍽 Deel de pannenkoeken`.
- **Pictogram:** 🥞 staat NIET in de lettertypen (`fonts/tekens.txt`); het spel gebruikt 🍽 (een
  bord), dat er al in staat.  ½ en ¼ zijn Latin-1 en staan in Nunito.

## 2. De beurt (`spel.gd`)

1. Het dier van de beurt loopt naar het fornuis (vanzelf).  De bakplaat komt **groot** in beeld
   (`kind: "eigen"`, zoals `KoekjesBord`): T pannenkoeken in **stapels van tien** en de losse
   (`Beurt.stapels`: 36 → 3 stapels + 6), met het getal T als label.  Ernaast de bordjes, elk met
   zijn taartpunt-plaatje (½ = een halve cirkel, ¼ = een kwart cirkel; getekend, geen glyph).
2. **Kaart 1** (rekenbalk): de vraag + de som, strook van vier (`goed: n` + `liever` +
   `spreid: true`, `ui/afleiders.gd`, dus het dutje geeft vanzelf nieuwe foute keuzes).
3. **Fout:** `Ui.misser` (centraal bij een `goed: n` strook): het dier is sip, `🔄 Nog een
   keer`, de strook even dicht, dezelfde som met dezelfde vier getallen.  Er beweegt NIETS op de
   plaat: geen pannenkoek gaat naar een bordje, niets wordt gesneden (commit first, then watch).
4. **Goed:** de kok schuift precies dat aantal op het bordje (½ of ¼), het getal komt als label
   op het bordje.  Heeft de beurt twee kaarten, dan komt kaart 2.
5. **Einde** (na het LAATSTE goede antwoord): `ctx.state.tel(missers == 0, ms)` één keer per
   beurt, `ctx.taak_klaar` (één ster), de slotkaart `✨ Eerlijk gedeeld!` onder de som met het
   antwoord, `hoera`, de kok proeft (`knabbel`, `😋 lekker!`), `ctx.sluit()` vanzelf na 3,2 s.
   Na kaart 1 van een beurt met twee kaarten: nog geen ster, geen signaal.

## 3. De som per band (`beurt.gd`)

Eén schaalregel: **T = k·N + r** (k = T div N, r = T mod N).  T loopt een dagcyclus langs ELKE
toegestane waarde van het bereik (even; `helft`: T ≡ 2 mod 4, de helft is oneven; anders een
viervoud), met een stap die geen deler deelt met het aantal waarden en een verschuiving per N en
band: op één N komt geen plaat vaker dan ⌈60 / aantal⌉ keer in 60 dagen terug (golf3-fix,
bevinding 3; `test_variatie_per_aantal_gasten`).  Zaad (groep 4: welke soort): `ZAAD + dag·31 +
N·7 + band`.  Open: N maakt de som niet groter (het bereik is voor elke N hetzelfde).

| groep | soort | T | kaart 1 | kaart 2 |
|---|---|---|---|---|
| 3 (vloer, `groep3()`) | `helft3` | even, 4 … 18 | `helft van 8 =` → 4 | — |
| 4 | `helft` | ≡ 2 (mod 4), 22 … 98 | `70 : 2 =` → 35, `38 : 2 =` → 19 | — |
| 4 | `kwart` | viervoud, 20 … 100 | `36 : 2 =` → 18 (bordje ½) | `18 : 2 =` → 9 (bordje **¼**) |
| 5 | `kwart5` | viervoud, 40 … 100 | `60 : 4 =` → 15 | `60 − 15 =` → 45 (bordje ¼, rest onder het deksel) |

- Groep 4: HOTEL.md §9 wil `50 : 2 =` vanaf groep 4, niet "helft van".  De tweede kaart vraagt
  "de helft van de rest"; dat het een KWART van de plaat is, laat het bordje ¼ zien na het goede
  antwoord ("shown as such").  Groep 4 deelt nooit door 4.
- Groep 5: na kaart 1 legt de kok ¼ (15) op zijn bordje en de rest gaat **onder een
  deksel**: de rest is niet te tellen tot kaart 2 goed is (anders telt het kind in plaats van te
  rekenen).  Het deksel ligt over DRIE kwart van de plaat (twee naden), het vierde kwart is een
  lege plek: driekwart is te zien, niet te lezen (review 2026-12-13).  Kaart 2: `T − ¼ =`
  (60 − 15 → 45, driekwart van de plaat, zonder het woord).
- **Gewijzigd** (golf3-fix, blinde controle bevinding 1): eerst was kaart 2 `60 − 30 − 15 =` → 15,
  hetzelfde getal als kaart 1 en het laatste getal van de eigen somregel: af te lezen zonder
  te rekenen (AGENTS.md §1 regel 6).  Nu is het antwoord nooit dat van kaart 1 en staat het nooit
  in de somregel (`test_groep5_kwart_en_wat_er_over_is`).
- **Plek op de strook:** elke kaart gaat met `spreid: true` naar `Afleiders.vier`: de plek van het
  goede antwoord (1e … 4e) volgt uit het zaad van de kaart, elk even vaak (15–35 % per plek per
  band, `test_plek_van_het_antwoord_verspreid`); hetzelfde zaad geeft dezelfde strook (R2).
  Ook gekozen: groep 4 kent twee soorten per dag (½ alleen, of ½
  en dan ½ van de rest), zodat 70 → 35 en 90 → 45 (oneven helften) ook voorkomen.
- **Beurtnummer** (review 2026-12-13): `ctx.data()["beurt_nr"]` telt de AFGERONDE beurten en
  zit in het zaad (`Beurt.maak(n, band, dag, nr)`, de strook `+ nr·3`): wie twee keer op één
  dag speelt krijgt een andere plaat; een open gemiste vraag houdt haar nummer (R2).

**Afleiders** (`liever`, in deze volgorde, 1 … 99, geen dubbele; ÉÉN tiental ernaast — +10 of
−10 uit het zaad, nooit beide: dan was het antwoord "de middelste van drie met hetzelfde
eindcijfer"; daarna ±1, ±2 … tot er aan elke kant drie zijn, zodat `spreid` nooit de ±10-buren
hoeft te halen — review 2026-12-13):

| kaart | vergissingen |
|---|---|
| helft van T | elk cijfer apart gehalveerd (70 → 30, 36 → 13, `cijferhelft`), één tiental ernaast, het halve tiental naar boven (70 → 40, `half_tien_op`), de eenheden niet gehalveerd (48 → 28, `eenheden_heel`), T zelf |
| helft van de rest h | cijferhelft(h), h zelf (vergeten te halveren), één tiental ernaast, half_tien_op(h), eenheden_heel(h) |
| kwart van T (g5) | de helft (gevraagd ¼, gegeven ½), één tiental ernaast, ±5 |
| wat over is (g5) | ¼ (wat weg is in plaats van over), de helft, één tiental ernaast, T zelf |

## 4. R1, R2, R4

- **R1** (zonder de openingstik): `helft`/`helft3` reken 1, spel 0; `kwart`/`kwart5` reken 2,
  spel 0.  Lopen, schuiven, uitdelen en sluiten gaan vanzelf.  Een misser is ook een reken-tik.
- **R2:** `ctx.data()` bewaart `{gast, dag, n, band, nr, stap, missers, t0}`; de plaat en de kaarten
  komen uit `Beurt.maak(n, band, dag, nr)` van de BEURT (niet van vandaag).  Na ⬅ Terug, herladen,
  `Hotel.morgen()`, een andere N of band: dezelfde kaart (stap), dezelfde vier getallen in
  dezelfde volgorde.  Vóór het goede antwoord: geen ster, geen bordje, geen getal.
- **R4:** `goed: n` stroken betalen centraal terug (geen eigen `ctx.reken_goed()`).

## 5. Teksten (`beurt.gd`, met 🍽 ervoor op de kaart)

| wat | tekst |
|---|---|
| kaart ½ | `🍽 Hoeveel is de helft?` (5 woorden, 22 tekens) |
| kaart ½ van de rest | `🍽 Wat is de helft van de rest?` (8 woorden, 30 tekens) |
| kaart ¼ | `🍽 Hoeveel is een kwart?` (5 woorden, 23 tekens) |
| kaart over | `🍽 Hoeveel blijven er over?` (5 woorden, 26 tekens) |
| klaar | `✨ Eerlijk gedeeld!`, `😋 Smullen maar!` |
| ingang / briefje | `🍽 Pannenkoeken` / `🍽 Deel de pannenkoeken` |
| zonder gasten | `nog geen gasten` |

Eén regel per kaart plus de som (geen tweede regel: die houdt een kaart op een telefoon soms
tegen).  **Gekozen:** de zinnen zonder "pannenkoeken" (≤ 30 tekens met 🍽): met het woord erin
(35–39 tekens) dokte de kaart op 360×740 niet in de rekenbalk (`test_op_vier_schermen`); de
plaat in beeld zegt wat er geteld wordt.  Elk teken staat in de fonts (`test_zinnen_volgen_de_tekstregels`).

## 6. Bestanden en tests

`games/taart/beurt.gd` (`TaartBeurt`, de som), `spel.tscn` + `spel.gd` (het spel),
`bord.gd` (`TaartBord`, de plaat groot: stapels van tien, het getal T, twee bordjes met hun
taartpunt), `modellen.gd` (`TaartModellen`, het voxelmodel `taart_plaat`), `test_taart.gd`
(18 tests: de sommen voor groep 3/4/5 × N 1 … 8 × 60 dagen, determinisme, één goed antwoord
tussen vier, de vergissingen, plaat en bordjes per stap, tekstregels, aanmelding, een hele beurt
per soort met een misser, zonder gasten, herladen, R2 na Terug/dag/band/N/dierwissel op kaart 2,
`test_rekenaandeel` met de echte `Reken.beurt()`, vier schermen, de ingang in de keuken).
