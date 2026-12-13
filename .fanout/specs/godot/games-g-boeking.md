# Godot-spec — games G: het boekingsbord (`boeking`, gang)

Gebouwd 2026-12-11 (golf 3) op `MINIGAMES-RESEARCH.md` §1 #7 "Het boekingsbord", op het niveau
eind groep 4 / begin groep 5.  Bestanden: `games/boeking/beurt.gd` (`BoekingBeurt`: de data, de
nachten, de afleiders en de zinnen, puur en statisch), `spel.gd` (de beurt), `modellen.gd` (het
bord aan de muur), `bord.gd` (het grote maandbord), `spel.tscn`, `test_boeking.gd`.  Geen gedeeld bestand gewijzigd.  `core/sommen.gd` onaangeroerd.

**Domein.** Kalender: datums lezen in een maand, nachten tellen (het hekpaaltje), weekdagen na
meer dan een week; groep 5 over het eind van de maand heen (30 of 31 dagen) en "over twee weken".

**Keuze: de gang, niet de receptie.**  De rij van golf 3 zet het bord in de gang (het onderzoek zei
receptie); de receptie heeft al de bel, het sleutelbord, de snoeppot en het meubelboek.  In de gang
hangt het bord tegen de achterwand (z = 1), net als de posters, zodat het geen looptegel kost.

**Wat het kind ziet en doet** (`spel.gd`, gebouwd):

1. Het bord (`boeking_bord`, `modellen.gd`) hangt in rust (`rust_bo_bord`) tegen de achterwand op
   x = 112, z = 1, y 22 … 38, boven de kist, tussen de keukendeur en de rechterwand (vrij van de
   kegelbaan van `kegels`, z 10 … 20; `tmp/golf3/plekken.md`).  De knop `📅 Boekingen` hangt eraan
   (vanaf één gast).  Taak `📅 Zet de gasten op het bord` (prio 7).
2. Het dier van de beurt komt de gang in ("komt eraan", `ctx.wacht_op`) en gaat voor het bord
   staan (106, 24).  Op het bord komt een vlaggetje op de aankomstdag.
3. De kaart (eigen `keuzes`, `reken: true`, vaste volgorde per beurt, `dutje_keuzes`):
   regel `📅 Op welke datum gaat de gast weg?` (of `… op welke dag …`), tweede regel met de getallen
   `🛎 Komt 16 mei, slaapt 5 nachten`.  Vier knoppen `📅 21 mei` (smal: `21 mei`), of weekdagen
   `📅 woensdag` (smal `wo`).  **Alles wat het kind nodig heeft staat op de kaart.**
4. **Fout:** `Ui.misser` (het dier sip, `🔄 Nog een keer`, strook even op slot), de misser telt.
   Verder niets: er komt geen balk op het bord.
5. **Goed** (eerst kiezen, dan kijken): `ctx.reken_goed()`, de kaart groen, `ja`; dan pas komt de
   gekleurde balk van de gast op het bord, `klik`, het dier juicht, vonkjes.  Groep 3/4: `tel`, één
   ster (`taak_klaar("boeking")`), na 0,7 s dicht.
6. **Groep 5, kaart 2** (omgekeerd), na het goede antwoord op kaart 1 (vóór de balk bewaard):
   `🌙 Hoeveel nachten slaapt de gast hier?` met `🛎 Komt 27 april, tot 3 mei` en vier knoppen
   `🌙 6 nachten` (smal `6`).  Fout: `Ui.misser`.  Goed: de balk, `tel` (eerste keer goed = geen
   misser op beide), één ster, dicht.

**Het grote maandbord** (`bord.gd`, `BoekingBord`, `kind: "eigen"`, vast, prio 20, id `bo_groot`):
zeven kolommen `ma … zo`, de naam van de maand erboven, de datums erin.  Groep 3/4: de hele maand.
Groep 5: de laatste twee weken van de maand en de eerste twee van de volgende (lichtblauw, een
blauw randje bij de 1e, titel `mei / juni`), zodat te zien is waar de maand ophoudt.  Vóór het
antwoord alleen de vlag op de aankomstdag, en op kaart 1 de nachten in de kop van het bord (een
maantje en het getal, `5`; twee weken `7 + 7`): het getal van de som staat zo in de wereld en niet
alleen in de tweede regel (review golf3).  **Groep 5:** vóór het antwoord is de volgende maand een
DICHTE bladzijde (lichtblauw, één band per rij, de naam van de maand erin, geen vakjes en geen
datums), zodat een kind niet vanaf de vlag de vakjes doortelt maar de lengte van de maand moet
gebruiken (review golf3); kaart 2 tekent op die bladzijde de deur met de vertrekdag (`🚪 3`), die
hoort bij de vraag.  Pas na het goede antwoord gaat de bladzijde open en komt de balk van aankomst
tot vertrek met een maantje per nacht OP DE LIJN tussen twee dagen.  Het bord staat linksboven of rechtsboven (wat groter is) en bedekt het
dier, de kaart met strook en de rekenbalk niet (de plaatsing van `FilmBord`).  **Keuze:** in groep
3/4 is het bord een rooster waarop het kind mag tellen (een manipulatief, zoals de stenen van
`hinkel`): doortellen op de kalender IS de vaardigheid van eind groep 4, en wie de aankomstdag
meetelt komt op "een dag te vroeg" uit — de vergissing waar het spel om draait.  Alternatief: ook in
groep 4 het deel na de vlag dicht (dan wordt het een kale optelsom; aan de eigenaar).

**Het rekenen** (`beurt.gd` `maak(n, band, dag, nr)`; zaad `52817`, de dag en het beurtnummer).
Een datum is `maand * 100 + dag` (4 juni = 604).  Vertrek = aankomst + nachten.  T = N + r:

| groep | soort | nachten | voorbeeld | afleiders (de vergissingen) |
|---|---|---|---|---|
| 3 (terugval) | `week` | 2 + N mod 3 | komt dinsdag, 4 nachten → zaterdag | de dag ervoor (dagen geteld), erna, de aankomstdag |
| 4 | `datum` (2 van 3) | N + 1..4, over het tiental | 15 februari + 9 → 24 februari; 5 mei + 6 → 11 mei | een dag te vroeg (de dagen geteld), een te laat, ±10 (het tiental), ±2 |
| 4 | `dag` (1 van 3) | 8 … 13 (meer dan een week) | komt dinsdag, 10 nachten → vrijdag | de dag ervoor, erna, de aankomstdag, ±2 |
| 5 kaart 1 | `maand` (2 van 3) | N + 3..5, over het maandeinde | 29 november + 7 → 6 december | een dag te vroeg, de maand als 30/31 dagen, de maand niet omgeslagen ("36 november"; februari: na "als 30 dagen", vóór "als 31"), vanaf de 1e geteld ("7 december"), +1, +2 |
| 5 kaart 1 | `weken` (1 van 3) | 14 ("twee weken") | 27 september → 11 oktober | een dag te vroeg, "41 september", één week (4 oktober), vanaf de 1e geteld, +1 |
| 5 kaart 2 | `nachten` | N + 2..5 | 29 mei → 4 juni: 6 nachten | de dagen geteld (7), het aftreksommetje 29 − 4 (25), 30/31 verwisseld, alleen de nieuwe maand (4), alleen de oude maand (2), ±1, ±2 |

**Nooit beide buren, en geen vaste vorm (verificatie en review 2026-12-11).**  De lijsten
hierboven zijn de volgorde waarin de vergissingen worden gekozen.  De strook toont NOOIT de dag
(of het getal) vóór én de dag ná het goede antwoord samen — dan is het antwoord "het middelste van
drie op een rij".  Maar ook een VASTE buur verraadt het: met "een dag te vroeg" altijd erbij en
"een dag te laat" nooit was het antwoord altijd de latere van de enige twee dagen op een rij, en op
kaart 2 altijd het kleinste getal.  Daarom kiest het zaad van de beurt (`Beurt.afleiders`): de
bekende buur (40 %: kaart 1 de dag ervoor = de dagen geteld; kaart 2 één nacht meer = beide
kanten geteld), de andere buur (30 %) of geen van beide (30 %), en hoeveel van de drie onder het
antwoord liggen; aan elke kant schuiven de vergissingen in hun volgorde door.  Over N = 1..8 × 60
dagen × 3 beurten per dag is het antwoord per kaart en groep in 10–45 % het kleinste, het tweede,
het derde of het grootste, en wint geen vorm ("die met de dag ervoor erbij", "die met de dag erna",
"die alleen staat") vaker dan 45 % (`test_geen_vorm_verraadt_het_antwoord`).  Na een dutje geldt
het ook (`na_dutje` vult nooit de tweede buur aan).  De plek van het goede antwoord op de strook
komt uit het zaad van de beurt (Fisher–Yates, `Beurt.schud`): elk van de vier plekken in 15–35 %.

Groep 4 blijft binnen één maand en laat twee dagen achter het vertrek vrij (zodat "een dag te laat"
op het bord bestaat); groep 5 gaat altijd over het eind van de maand (december → januari).
Februari heeft altijd 28 dagen (geen schrikkeljaar).  **Keuze:** de weekdag van de 1e komt uit het
zaad, niet uit een echte kalender (alternatief: een vast jaar; niet nodig, het bord toont het).
**Keuze:** eigen `keuzes` (zoals `film`), geen `goed: n`-strook: een datum is een getal mét maand en
een weekdag is een woord; zo staat de volgorde vast per beurt en werkt `na_dutje` op elke kaart.

**Kindtekst, letterlijk** (`beurt.gd`): "📅 Op welke datum gaat de gast weg?" ·
"📅 Op welke dag gaat de gast weg?" · "🌙 Hoeveel nachten slaapt de gast hier?" ·
"🛎 Komt 16 mei, slaapt 5 nachten" · "🛎 Komt 25 mei, blijft twee weken" ·
"🛎 Komt 27 april, tot 3 mei" · knop "📅 Boekingen" · taak "Zet de gasten op het bord" ·
wolk "🛏 nog geen gasten" · naam "Het boekingsbord".  Alle tekens in `fonts/tekens.txt`
(📅 🌙 🛎 🚪); de langste tweede regel is 38 tekens.  Weekdagen voluit, op een smalle strook `ma … zo`.

**R1.** Groep 3/4: reken 1, spel 0 (het dier loopt vanzelf, de balk schuift vanzelf, het spel
sluit vanzelf).  Groep 5: reken 2, spel 0.  **R2.** `stand = {gast, dag, N, band, nr, stap:
vertrek|nachten|af, missers, mis_open, wissel, ster}` en `beurt_nr` in `ctx.data()`; de beurt wordt
uit die eigen N/band/dag opnieuw gemaakt (`maak` is deterministisch), dus een vraag met een misser
komt onveranderd terug na ⬅ Terug, herladen, `Hotel.morgen()`, een andere band of N.  Kaart 2 wordt
bewaard vóór de balk schuift.  **R4.** Eigen `keuzes` met `reken: true`, `ctx.reken_goed()` precies
één keer per goed antwoord, `dutje_keuzes` → `BoekingBeurt.na_dutje`.

**Probe** (alleen web): `[probe] boeking stap=… band=… N=… soort=… aankomst=… nachten=… goed=k/4
missers=… ster=…`.  Speel: `node tools/speel.js --kamer gang --band 4 --doe "spel_boeking; wacht
6000; bo_vertrek_keuzes#k/4"` (groep 5 daarna `bo_nachten_keuzes#k/4`).

**Tests** (`games/boeking/test_boeking.gd`).  Fase 1 (8): de voorbeelden van dit ontwerp, dezelfde
beurt bij dezelfde dag, elke groep × N 1..8 × 60 dagen × 3 beurten (één goed antwoord, vier
verschillende keuzes, binnen de maand / over het maandeinde, kaart 2), groep 4 over het tiental
(≥ 90 %), de afleiders zijn de vergissingen (een dag te vroeg staat er altijd bij), nieuwe foute
keuzes na een dutje, elke zin en elke knop past.  Fase 2 (8): de definitie en het model, een hele
beurt groep 4 (5 en 2 gasten) en groep 3 met misser (niets erbij, geen balk, dezelfde keuzes) en
goed (ster, `tel`, balk, dicht), groep 5 twee kaarten met een misser op kaart 2, zonder gasten,
R1 met `Reken.beurt()` (groep 3/4/5, N 1 … 8), R2 na zes uitgangen, R2 op kaart 2, vier schermen ×
groep 4/5 (ook kaart 2; binnen het kader, tikdoel, geen overlap).

**Open.**  (1) Het bord laat geen echte kalender zien (de weekdag van de 1e is willekeurig).
(2) De afrekening ("× nachten op de rekening", onderzoek) is niet gekoppeld; de echte `nachten`
van de gasten worden niet gebruikt, de beurt heeft zijn eigen boeking.
