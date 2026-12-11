# Godot-spec — games F: de Zomerbioscoop (`film`, dakterras)

Gebouwd 2026-11-19 op de keuze van de eigenaar uit `docs/SPELLEN-ONDERZOEK-2026-11.md` §A3.
Bestanden: `games/film/spel.gd` (de beurt), `beurt.gd` (de tijden en de zinnen, puur en
statisch), `bord.gd` (`FilmBord`: de grote klok en de affiche), `modellen.gd` (het scherm en de
ligstoel), `test_film.gd`.  Geen gedeeld bestand gewijzigd; `core/sommen.gd` onaangeroerd.

**Domein.** Tijd: tijdsduur, analoog en digitaal (eind groep 4; groep 5 met de 24-uursklok en
vijf minuten).

**De kamer.**  Het dakterras (nacht, etage 4).  Tegen de achterreling (z = 0), links van het
lifthuis en onder de slinger lampjes die van het lifthuis naar de hoek loopt, staat het **scherm**
(`film_scherm`, x = 28, z = 2, `ver`): twee palen met een lampje erop en een opgerold laken, boven
de bloembak.  Zolang er niet gespeeld wordt staat het opgerold als rustspul (`rust_fi_scherm`) en
hangt de knop `🎬 Bioscoop` eraan (vanaf één gast).  Taak `🎬 Kijk een film op het dak` (prio 7).
Het lifthuis en de hoek van de telescoop (zone `sterren`) blijven vrij; het dek heeft geen nieuwe
`mijd` of zone nodig, want de stoelen bestaan alleen tijdens een beurt.

**De beurt** (`spel.gd`):

1. Het laken gaat omlaag (leeg, licht).  Er komen N **ligstoelen** (`film_stoel`, de ligstoel van
   het dak met zijn anker achter de rugleuning, zodat hij vóór zijn dier sorteert), drie per rij
   recht voor het scherm: (33,34) (44,34) (22,34), dan z = 52 en z = 70.  Het dier van de beurt
   komt met de lift ("komt eraan", `ctx.wacht_op`) en gaat vooraan in het midden zitten (`zit`,
   neus naar het scherm).  Elke andere gast met een bed die **wakker** is krijgt een stoel en komt
   ook naar boven; wie slaapt blijft in bed (zie "Open").  Wie tijdens de beurt wegloopt wordt
   elke 1,5 s teruggestuurd en gaat weer zitten — nooit midden in een sip of een juich.
2. Het **bord** komt groot naar voren (`FilmBord`, `kind: "eigen"`, vast, prio 20): links de wekker
   van voren (`WekkerKlok`, dezelfde als in de wekkerdienst) op de **begintijd**, rechts de
   **affiche** met een filmstrook langs de randen, bovenaan het plaatje van de film (de raket of de
   vis) en daaronder hoe lang hij duurt:
   * groep 3 en 4: **klokjes** — een heel klokje is een uur, een driekwart, half of kwart klokje is
     45, 30 of 15 minuten (het stuk dat de grote wijzer aflegt is oranje, vanaf de 12);
   * groep 5: "1 uur" boven "50 min".
   Het bord staat in de hoek linksboven of rechtsboven, welke hem groter laat, en bedekt nooit het
   laken, het dier van de beurt of een stoel waar iemand in zit, de rekenbalk of de zwevende kaart.
   Het meet zich bij elke plaatsing opnieuw en mag ook krimpen (`inhoud_maat` haalt de maat weg die
   `Hits` erop pinde).
3. De kaart `🎞 Hoe laat is de film uit?` met vier tijden als knop: klokje + cijfers
   (`🕘 9:00`, `🕤 9:30`; een tijd die niet op het hele of halve uur valt krijgt `⌚`).  Eigen
   `keuzes`, `reken: true`, in een vaste volgorde per beurt.
4. **Fout:** `Ui.misser` (het dier sip, `🔄 Nog een keer`, de strook even op slot), de misser telt
   (`missers`, `mis_open`); verder niets: geen film, de wijzers blijven staan.
5. **Goed:** `ctx.reken_goed()`, de kaart groen, `ja`, en de **film**: drie voxelbeelden op het
   laken (1,7 s elk, met een deuntje van `plop`-tonen en `tover` vooraf) en tegelijk groot op de
   affiche, zodat een telefoon de film ook ziet.  Daarna draaien de wijzers van de grote klok in
   1,8 s vooruit naar de eindtijd (een heel rondje van de grote wijzer per uur, `klok`), en het
   publiek klapt (`blij`, `hoera`, vonken boven het laken).  Groep 3/4: `tel`, één ster per dag
   (`taak_klaar("film")`), na 1 s dicht.
6. **Groep 5, de tweede kaart:** de tweede film begint als de eerste uit is (de wijzers staan er
   al), de affiche toont de finishvlag en wanneer hij uit is (`🏁 22:10`, getekend), de kaart vraagt
   `🎞 Hoe lang duurt de film?` met vier tijdsduren (`🎞 1 uur 45 min`; op een smalle strook
   `1u45`).  Fout: `Ui.misser`.  Goed: de tweede film (de vis), de wijzers naar het eind, klappen,
   `tel` (eerste keer goed = geen misser op beide kaarten), één ster, dicht.

**Het rekenen** (`beurt.gd` `maak(band, n, nr, zaad, regel)`, zaad `61871 + dag`).  Een tijd is
minuten sinds middernacht.

**Regel 2 (2026-12-11, nieuwe beurten; audit `tmp/golf3/audit-niveau.md` §0 bevinding 4).**  De
duur komt uit het zaad van de beurt (de dag), N is alleen de bovengrens (`Beurt.duren`): groep 4
30 … 150 min per kwartier, tot 60 + 15·N (N 2: 30 … 90, N ≥ 6: 30 … 150); groep 5 25 … 145 min per
vijf minuten, nooit een heel uur (60, 120), tot 55 + 15·N — beide kaarten, de tweede film ook vóór
middernacht uit.  Groep 4 begint op het hele uur (`heel`), het halve (`half`) of kwart over/voor
(`kwart`), tussen 6 en 9 uur, een uur vroeger zolang de film na 11:00 uit zou zijn.  Groep 5 begint
als in regel 1.  Afleiders als in de tabel; daarna zorgt `Beurt.eenheden` dat minstens twee van de
drie foute tijden op hetzelfde cijfer eindigen als het goede (een uur of half uur te veel/te weinig
schuift naar voren), zodat alleen de minuten uitrekenen niet wint.  Voorbeelden: `8:00 + 1 uur 15 min
→ 9:15` (9:15 / 10:15 / 8:15 / 10:00), `6:15 + 30 min → 6:45`, groep 5 `18:05 + 1 uur 15 min →
19:20`, kaart 2 `19:20 → 20:45 = 1 uur 25 min` (2u25 / 2u05 / 25 min).  Groep 3 (terugval) is in
beide regels gelijk.  De stand bewaart `regel`; een beurt zonder `regel` (een oudere save) is regel
1 en komt met regel 1 terug (R2).

**Regel 1 (2026-11-19, beurten uit een oudere save).**  T = k·N + r:

| groep | duur | begin | voorbeeld | afleiders |
|---|---|---|---|---|
| 3 (terugval) | 60·⌈N/3⌉ | 6, 7 of 8 uur | 7:00 + 2 uur → 9:00 | een uur te veel, te weinig, twee te veel, de begintijd |
| 4 `heel` | 30·⌈N/2⌉ | hele uur | 8:00 + ●◐ → 9:30 | elk klokje een uur (10:00), alleen het hele uur (9:00), een uur te veel (10:30), te weinig, ±30, de begintijd |
| 4 `half` | 30·⌈N/2⌉ | halve uur | 7:30 + ●◐ → 9:00 | idem |
| 4 `kwart` | 30·⌈N/2⌉, of + 15 | kwart over/voor, of hel/half | 7:00 + ●◕ → 8:45 | idem, ±15 |
| 5 kaart 1 | 15·N + 5 | 18:05 … 19:55, twee van de drie beurten over het uur | 18:35 + 1 uur 50 min → 20:25 | het vergeten uur (19:25), een uur te veel (21:25), "1 uur 50 min = 1,5 uur" (20:05), alleen de uren, ±10 |
| 5 kaart 2 | 10·N + 35 | het eind van film 1 | 20:25 → 22:10: 1 uur 45 min | uren − uren en minuten − minuten (2 uur 15 min), een uur te veel (2 uur 45 min), te weinig (45 min), als gewone getallen (2210 − 2025), ±10 |

Groep 3/4 lezen 12-uurs (9:30, nooit na 12:00), groep 5 24-uurs (de klok wijst 8:25, de knop zegt
20:25).  Soort groep 4: `heel → half → kwart` over `nr + zaad`.  De hotel speelt groep 5 pas vanaf
zeven gasten (`Sommen.band_van_n`), dus de films van groep 5 duren 1 uur 50 of 2 uur 5.  (Regel 1;
regel 2 hierboven.)

**Kindtekst, letterlijk** (`beurt.gd`; de kaart zet 🎞 ervoor): "Hoe laat is de film uit?" ·
"Hoe lang duurt de film?" · knop "Bioscoop" (🎬) · taak "Kijk een film op het dak" · wolk
"🛏 nog geen gasten" · naam "Zomerbioscoop".  Geen tijd in woorden, geen aftelklok.

**R1.** Groep 3/4: reken 1, spel 0; groep 5: reken 2, spel 0 (de film speelt vanzelf, het spel
sluit vanzelf).  **R2.** `stand = {gast, dag, N, band, nr, zaad, stap: uit|duur|af, missers,
mis_open, ster, regel}` en `beurt_nr` (`regel` ontbreekt = 1).  Een vraag met een misser (`mis_open > 0`) komt onveranderd terug na
⬅ Terug, herladen, `Hotel.morgen()`, een andere band of N en het dier op de spelbalk; de tweede kaart
wordt bewaard vóór de film, dus herladen tijdens de film gaat verder met kaart 2.  **R4.** Eigen
`keuzes` met `reken: true`, `ctx.reken_goed()` precies één keer per goed antwoord.

**Probe** (alleen web): `[probe] film stap=… band=… N=… soort=… begin=… duur=… eind=… goed=k/4
missers=… ster=… publiek=…`.  Speel: `node tools/speel.js --kamer dakterras --band 4 --doe
"spel_film; wacht 7000; fi_uit_keuzes#3/4"` (groep 5 daarna `fi_duur_keuzes#k/4`).

**Tests** (`games/film/test_film.gd`, 23; 2026-12-11 erbij: de duur uit de dag — groep 4/5 ×
N 2, 5, 8 × 30 dagen: niveau, variatie, precies één goed antwoord, twee van de drie foute op
hetzelfde laatste cijfer — en een oude beurt blijft regel 1; de schaaltest rekent regel 1): de voorbeelden van het ontwerp, de schaal, elke groep ×
N 1..8 × 12 beurten × 3 zaden, groep 5 over het uur, de definitie, scherm en stoelen vrij van bank,
lift en telescoop, de modellen bakken (zeven beelden), het bord (maat, draaien, regels), de zinnen
en elk klokje in de letters, een hele beurt groep 4 en 3 met misser (niets erbij, geen film, de
wijzers stil) en film en wijzers na goed, groep 5 met twee kaarten en een misser op kaart 2, het
publiek (wakker in de stoel, wie slaapt blijft liggen, iedereen klapt), weglopen en terug, meteen
goed, zonder gasten, het opgerolde scherm, vier schermen × groep 4/5 (ook kaart 2), R1 met
`Reken.beurt()`, R2 na zes uitgangen, R2 op kaart 2.

**Open.**  (1) Alleen wakkere gasten komen kijken; 's ochtends slaapt in een vers hotel bijna
iedereen, dan zit alleen het dier van de beurt (wakker maken zou de wekkerdienst zijn taak
afnemen).  (2) Op een telefoon is het laken op het dak klein; daarom speelt de film ook op de
affiche.  (3) De variant "Welke film is uit voor bedtijd?" (drie affiches kiezen) is niet gebouwd.
