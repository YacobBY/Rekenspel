# Spellenonderzoek november 2026: nieuwe minigames en een dutje tegen gokken

Geschreven op 2026-11-19 tegen `main` @ `198a1ca` (Claude Opus 5.5, één onderzoeksagent, 21 webzoekopdrachten).
Er is geen code veranderd; dit is het enige nieuwe bestand.

**Wat erin staat.** Deel A: twaalf nieuwe minigames, elk in dezelfde vorm, met een top 5. Deel B: wat apps en onderzoek
doen tegen snel gokken, en een concreet voorstel voor de wens van de eigenaar: *"als een gebruiker te vaak fout drukt
gaat het dier slapen"*. §4 noemt de besluiten die bij de eigenaar liggen.

**Labels bij bronnen.** `[gelezen]` betekent dat ik de tekst zelf heb geopend. `[zoekresultaat]` betekent dat ik alleen de
samenvatting van de zoekmachine zag. `[onzeker]` betekent niet nagekeken. `[eigen redenering]` is mijn eigen afleiding.
Bronnen staan in §5 als [W1]…[W29]. Projectstukken noem ik bij hun pad.

**Twee feiten die alles hieronder kleuren.**
1. De hotelband zakt nooit meer onder 4 (`State.BAND_MIN = 4`, sinds 2026-11-15, "eind groep 4"). Het hotel speelt dus
   alleen **groep 4 (eind)** en **groep 5**. De kolom "groep 3" bij elk idee is de vloervariant voor `Proef.groep3()` of
   voor als de vloer ooit teruggaat. Eind groep 4 is: + en − t/m 100 over het tiental, alle tafels t/m 10 × 10,
   eerlijk verdelen ≤ 100 zonder rest, halveren en verdubbelen t/m 100, hele euro's t/m €100, hele, halve en kwartieren
   plus tijdsduur in hele en halve uren, hele kg (`IDEAS.md`, `PLAN.md` §7 regel 2026-11-15).
2. Het lettertype heeft een kleine emoji-set (`fonts/tekens.txt`). Elk pictogram in de kaartzinnen hieronder is met
   `fontTools` tegen `Emoji.ttf`, `Symbolen.ttf` en `Nunito-Bold.ttf` gecontroleerd. Elke zin is geteld zoals
   `Ui.keur_regel` telt: woorden = stukken tussen spaties (het pictogram telt mee), tekens = codepunten. Niet in het
   font zitten bijvoorbeeld 🎂 🍕 📏 🧱 🎳 🔍 🧳 🥕 🍦 😴 ➖. Ik heb ze dus niet gebruikt.

---

## 1. Wat er al is en wat nog openstaat

### 1.1 Dekking van de 23 gebouwde spellen per domein (AGENTS.md §6)

| domein | gebouwd | dun of afwezig |
|---|---|---|
| getallenlijn, telrij | zwembad, hinkel, sleutels, post | globaal plaatsen, schatten |
| + en − | bedden, oogst, koekjes, tobbe, post | aanvullen als strategie ("hoeveel zijn er weg") |
| tafels, delen | voerkar, koekjes, band, foto, schoenen, sterren, tobbe | delen met rest als **plek** |
| geld | 5 winkels, kraam, meubels, rekening | (genoeg) |
| tijd | wekker (klok lezen, "uur erbij") | **tijdsduur**, **kalender** |
| meten | weeg (kg) | **lengte, omtrek, oppervlakte, inhoud** |
| breuken | tobbe (helft van een hoeveelheid) | **kwart**, helft van een geheel |
| meetkunde | spiegel (symmetrie) | **bouwsels, aanzichten**, route |
| data | was (staafdiagram) | **legenda**, tabel |

### 1.2 Status van de ideeën uit `MINIGAMES-RESEARCH.md` (2026-09-30)

Sinds dat stuk zijn `koekjes`, `band`, `sterren`, `post`, `spiegel` en `foto` gebouwd. Zo staan de ideeën er nu voor:

| idee (2026-09-30) | status 2026-11-19 | nog goed? | hier |
|---|---|---|---|
| #1 Taartpunten | open | ja: een kwart is nog nergens | A2 `taart` |
| #2 Pakjes doorgeven | open | ja, en het past nu in de muziekkamer | A1 `pakje` |
| #3 De wip | open | ja, maar overlapt met `weeg` | A10 `wip` |
| #4 Recept voor de hele groep | **deels** in `koekjes` (dubbel recept `4 + 4`, eieren `3 + 2`, rij per gast) | alleen als extra kaart in `koekjes`, geen nieuw spel | — |
| #5 Het bouwplan | open | ja | A9 `zandkasteel` |
| #6 Sjoelbak | open | ja (Nederlands, leuk); gewogen sommen zitten al in veel tafelspellen | reserve |
| #7 Het boekingsbord | open | ja: de kalender is nog nergens | A6 `logeerbord` |
| #8 Pootjessalon / Laarsjes | **deels** in `schoenen` (poten × prijs) | nee, levert te weinig nieuws | — |
| #9 Wie heeft er gesnoept? / Verstoppertje | open | ja | A11 `verstoppertje` |
| #10 Pups door de poortjes / Raadmachine | open | ja (bewerking als voorwerp, kerndoel algoritmes); vermijd het woord "raad" | reserve |
| #11 Stip controleert de nota | open | ja als proef; de komma bij groep 5 is nog steeds een open vraag | reserve |
| #12 De kegelbaan | open | matig: vooral splitsen, en dat overlapt | — |
| Koekjestrommel ("hoeveel dagen gaat dit mee?") | open | ja, klein; als tweede kaart in `koekjes` | — |
| Groepsfoto (even lange rijen) | open; `foto` gaat over prijs, niet over rijen | ja, als tweede kaart in `foto` | — |
| Schatpot | open | ja: schatten ontbreekt helemaal | A5 `snoeppot` |
| Alle lichtjes aan / Kijkluikje | **deels** in `sterren` (tienvakken, patronen) | nee | — |
| Torenwedstrijd | open | deels opgenomen | A12 `groeimeter` (tassenstapel) |
| Tafels bij elkaar (2t + 2) | open | ja, klein; groeipatroon | reserve |
| Melkrondje / Ranja-tap | open | ja: inhoud ontbreekt | A7 `ranja` |
| Modeshow / Verkleedfeest | **deels**: `paskamer` (verkleden zonder rekenen) | nee (combinatoriek staat niet in SLO) | — |
| Bello's schatkaart (route) | open | ja, maar groot (L) | reserve |
| Eendjes vissen, Dierenshow, Trapje, Lapjesdeken, Luikjes dicht, Hotelbus | open | lage prioriteit (zie de redenen in het oude stuk §3) | — |
| Pony als vijfde dier | niet gebouwd; vos en varken kwamen in de plaats (2026-10-07) | eigenaarskeuze | — |

Uit het overzicht van 2026-10-08 (`docs/onderzoek/2026-10-08-0-overzicht.md`) zijn de verjaardagstaart (B12), het
verblijfsbord (B5) en de meetlint- en trimsalonideeën (C1, C4) hier uitgewerkt als A2, A6, A4 en A12. "Is dit geld
genoeg?" (A7 daar) is een extra kaart in `WinkelSpel` en geen nieuw spel. Eierdozen via de 10 (B2) blijft goed, maar
met de vloer op band 4 is het voor het hotel minder dringend. De oude catalogus (polonaise, bellensprint, poetskar,
bagagelift, feestzaal, bus van tien uur, dagplanner, tot je schouders, rijtjes in de moestuin) is niet gebouwd. Alleen
`spiegel` kwam eruit. `[onzeker]`: per idee niet nagelopen.

---

## 2. Deel A: twaalf nieuwe minigames

**Wat voor elk idee geldt**, zodat het niet twaalf keer herhaald hoeft:
- **Beantwoorden** gebeurt met één tik op een strook van hooguit vier keuzes (`ctx.ui.somkaart` met `goed: n` of
  `keuzes`). Er is geen toetsenblok. De afleiders zijn bekende vergissingen (diagnostisch, zoals in
  `docs/onderzoek/2026-10-08-1-rekendidactiek.md` §5), geen willekeurige getallen.
- **Een misser** krijgt de gewone `Ui.misser`: het dier is sip, `🔄 Nog een keer`, de strook gaat even op slot, dezelfde
  vraag blijft, en er komt geen hulp. Daarbovenop komt het dutje uit deel B. Wat een goed antwoord laat zien (tellen,
  uitschenken, de tijd die verloopt) speelt **alleen ná goed**. Bij een misser gebeurt alleen het eerste stukje, zodat
  er nooit uitkomt waar het eindigt.
- **R1** telt de tikken binnen één beurt, zonder de tik die het spel opent: `reken ≥ spel + 1`. Bijna elk spel hieronder
  laat het spelelement vanzelf afspelen (0 spel-tikken), zodat R1 op elke band klopt, ook bij N = 1.
- **R2**: er komt geen ster, voorwerp, decoratie of vinkje vóór een goed antwoord. Beurt, N, band en dag staan in
  `ctx.data()`.
- **Nooit straffen**: geen timer, geen rood kruis, geen boos of ziek dier.
- **N** = het aantal gasten (1..8). "Groep 4" betekent eind groep 4.

### A1. Pakje doorgeven: `pakje`, muziekkamer

- **Dieren.** Alle gasten zitten in een kring op kussens. De band (het spel `band`) speelt.
- **De beurt.** (1) Eén dier houdt het pakje (groene strik). Op de muziekstandaard staat het aantal tikken als
  getal: `🎵 13`. Het pakje springt één keer naar de buurman en terug, zodat je de richting ziet. (2) Kaart:
  `🎁 Wie krijgt het pakje?` met een strook van vier dieren (`🐶 Pip`, `🐱 Muis` …). (3) Goed: de band speelt 13 tikken
  (`BandNotenbalk` licht per tik een noot op), het pakje springt per tik, na elk rondje klinkt `Snd.ding`, en het
  gekozen dier pakt het uit. Er zit een kledingstuk in uit de winkelstraat (🎀, 👓) dat het dier draagt tot het
  uitcheckt. (4) Bij een misser vliegt het pakje **niet**, anders verraadt de landing het antwoord.
- **De som.** Groep 3: N = 4, 3 tikken → plek 3, nog geen rondje. Groep 4: N = 6, 15 tikken = 2 rondjes + 3
  (`15 : 6 = 2 rest 3`). Groep 5: N = 8, 37 tikken = 4 × 8 + 5 → plek 5 (`37 : 8`). Afleiders: het startdier als tik 1
  geteld (r − 1), de andere kant op (N − r), de rondjes vergeten.
- **Schaal.** Het aantal tikken is P = k·N + r, met k = 0 (groep 3), 2–3 (groep 4) of 4–6 (groep 5), en 1 ≤ r < N. Dit
  is de schaalregel letterlijk: k rondjes plus r. Het spel komt pas vrij bij N ≥ 4, zodat de strook vier dieren heeft.
- **Spelelement.** Muziek, een springend pakje, uitpakken, en een cadeautje dat in de kast komt (verzamelen).
- **Kaartzin.** `🎁 Wie krijgt het pakje?` (5 woorden, 23 tekens). Groep 5 kan een tweede kaart krijgen:
  `🎁 Hoeveel rondjes gaat het pakje?` (6 woorden, 33 tekens).
- **R1.** reken 1 (groep 5: 2), spel 0. Uitpakken gaat vanzelf: een "tik om uit te pakken" zou R1 breken.
- **Domein.** Delen met rest (als plek), tafels.
- **Contract.** Het getal staat op de standaard en de kring is te tellen. Antwoorden is één tik op een dier. Het
  cadeau komt pas na goed.
- **Inspiratie.** Het pakjesspel van Nederlandse verjaardagen en Sinterklaas `[eigen kennis]`; kalaha-zaaien [W24]; vijf
  onafhankelijke vondsten in `MINIGAMES-RESEARCH.md` #2. Volgens Siegler & Ramani [W25] bouwt een rond bord geen gevoel
  voor grootte op. Een kring dus alleen voor rest-als-plek, en getallenlijnen blijven recht.
- **Bouwkosten: M.** Nieuw: `Kring(n)` (N plekken op een ellips) en een springend pakje. Hergebruik: `BandNotenbalk`, de
  klanken van de band, `World.accessoire` (het cadeau), `ui/afleiders.gd`.

### A2. De verjaardagstaart: `taart`, bakkerij

- **Dieren.** De jarige gast (een nieuwe wens `🎉`, één keer per verblijf) en alle andere gasten aan de bakkerstafel.
- **De beurt.** (1) Boven elk dier hangt een bordje met een getekend taartpunt: een halve taart (groep 4) of een
  kwart (groep 5). De breuk is een plaatje en geen teken, want breuknotatie is groep 6+. (2) Kaart 1:
  `🍰 Hoeveel taarten moeten we bakken?` (3) Goed: de oven bakt (bestaand in `koekjes`), de bakker snijdt elke taart
  in helften of kwarten (`zwiep`), elk dier krijgt zijn stuk, en het stuk dat overblijft gaat zichtbaar naar de bakker.
  (4) Kaart 2: een bakplaat met cupcakes in rijen van tien. (5) De jarige blaast de kaarsjes uit (vanzelf, 🎉,
  `Snd.hoera`).
- **De som.** Groep 3: de helft van 8 cupcakes → 4. Groep 4, kaart 1: N = 7, ieder een halve → 4 taarten (afleiders
  7, 3, 14). Groep 4, kaart 2: T = 46 → de helft is 23 (afleiders 22, 32, 92). Groep 5, kaart 1: N = 7, ieder een
  kwart → 2 taarten (afleiders 1, 4, 7). Groep 5, kaart 2: een kwart van 56 → 14 (afleiders 28, 12, 16).
- **Schaal.** Taarten = ⌈N/2⌉ (groep 4) of ⌈N/4⌉ (groep 5). Cupcakes: T = 6·N + 4 (groep 4) of T = 8·N (groep 5).
- **Spelelement.** Een feest met kaarsjes, taart snijden, en een rest die je ziet.
- **Kaartzinnen.** `🍰 Hoeveel taarten moeten we bakken?` (6 woorden, 35 tekens);
  `🧁 Hoeveel is de helft van de cupcakes?` (8 woorden, 38 tekens);
  `🧁 Een kwart gaat mee. Hoeveel is dat?` (8 woorden, 37 tekens).
- **R1.** reken 2, spel 0.
- **Domein.** Breuken: de helft en het kwart, van een geheel en van een hoeveelheid. Delen met naar boven afronden.
- **Contract.** De breuk is een plaatje boven het dier en de cupcakes zijn te tellen. Taart pas na goed. Bij een misser
  blijft het mes stil.
- **Inspiratie.** De SLO-voorbeelden "12 pannenkoeken, de helft" (groep 4) en "een kwart van een klas van 20" (groep 5),
  via `MINIGAMES-RESEARCH.md` #1 [W26]; `docs/onderzoek/2026-10-08-1-rekendidactiek.md` §3.7; Papa's Pizzeria en Webkinz
  Pizza Palace (bronnen in het oude stuk).
- **Bouwkosten: M.** Nieuw: een taartmodel met drie snijstanden, puntbordjes, en de verjaardagswens (klein, in `Hotel`).
  Hergebruik: de bakkerij, de oven, de grote weergave `KoekjesBord`, rijen van tien. Er bestaat nog geen `taart`-model
  (gezocht in `art/`).

### A3. Zomerbioscoop op het dak: `film`, dakterras

- **Dieren.** Alle gasten in ligstoelen onder de sterren.
- **De beurt.** (1) Tussen de lampjes hangt een laken. Naast het laken hangt de grote wekker van voren (`WekkerKlok`,
  `kind: "eigen"`) en wijst de begintijd aan. (2) Op de affiche staat hoe lang de film duurt. Groep 4 ziet blokjes: een
  heel klokje voor een uur en een half klokje voor een half uur. Groep 5 ziet "1 uur 50 min". (3) Kaart:
  `🎞 Hoe laat is de film uit?` met vier tijden als knop met klokje en cijfers (`🕤 9:30`). (4) Goed: de film speelt
  kort, een voxeltekenfilmpje van drie beelden van ongeveer 5 s met muziek. Daarna draaien de wijzers vooruit naar de
  eindtijd. Je ziet de tijdsduur dus pas na het goede antwoord. De dieren klappen (`blij`).
- **De som.** Groep 3: begin 7 uur, 2 uur lang → 9 uur. Groep 4: begin 8 uur, anderhalf uur → 9:30 (afleiders 9:00,
  10:00, 10:30). Groep 5: begin 19:45, 1 uur 50 min → 21:35 (afleiders 20:35, 22:35, 21:25). Groep 5, kaart 2, omgekeerd:
  van 18:50 tot 20:25, hoe lang duurde hij? → 1 uur 35 min. Een slimme afleider voor groep 5: "1,5 uur = 1:50"
  `[eigen redenering]`.
- **Schaal.** Groep 4: duur = 30·⌈N/2⌉ minuten (hele en halve uren). Groep 5: duur = 15·N + 5 minuten.
- **Spelelement.** Een echt filmpje op het dak, en een klok die de tijd laat verlopen.
- **Kaartzinnen.** `🎞 Hoe laat is de film uit?` (7 woorden, 26 tekens); `🎞 Hoe lang duurt de film?` (6 woorden, 25
  tekens). Variant waarin het kind zelf kiest: `🎞 Welke film is uit voor bedtijd?` (7 woorden, 33 tekens). Dan kiest
  het kind uit drie affiches, en de keuze van de film ís de som.
- **R1.** reken 1 (groep 4) of 2 (groep 5), spel 0.
- **Domein.** Tijd: tijdsduur, analoog en digitaal. Dit is uitdrukkelijk eind-groep-4-stof.
- **Contract.** De begintijd staat op de klok en de duur op de affiche. De film draait pas na goed. Geen aftelklok.
- **Inspiratie.** De openluchtbioscoop; `docs/onderzoek/2026-10-08-1-rekendidactiek.md` §3.4 (tijdsduur, de badwekker);
  Burny e.a. (klokkijken is moeilijk, via dat rapport [S17]).
- **Bouwkosten: M.** Nieuw: laken, ligstoelen, een filmpje van drie voxelbeelden. Hergebruik: `WekkerKlok` (de wijzers
  bewegen al), de nachtscène van het dakterras, de klokpictogrammen 🕐–🕧. Voor groep 5 met 5 minuten: ⌚ met cijfers.

### A4. Hekjes om de aardbeien: `hekjes`, kas

- **Dieren.** Een konijn (Wolkje of Stampertje) dat steeds van de aardbeien snoept. Zonder konijn in het hotel wroet
  Knor. Een andere gast is de tuinier.
- **De beurt.** (1) Er ligt een nieuwe aardbeienbak van a × b grondtegels, met een stapel hekjes ernaast (één hekje per
  tegelzijde). Het konijn snuffelt eraan (`snuif`). (2) Kaart 1: `🍓 Hoeveel hekjes moeten eromheen?` (3) Goed: de tuinier
  zet de hekjes één voor één en telt hoorbaar mee. Het konijn hupt ertegen, botst zachtjes, gaat zitten (`zit`) en krijgt
  één aardbei. (4) Groep 5 krijgt kaart 2: `🍓 Hoeveel plantjes passen in de bak?` Daarna groeit op elke tegel een plantje
  (`moesinhoud`).
- **De som.** Groep 3: een strook van 1 × 4 → 10 hekjes, rondom geteld. Groep 4: 7 × 3, de tegels te zien → 20 hekjes.
  Afleiders: 10 (a + b), 24 (de hoeken dubbel), 21 (de oppervlakte). Groep 5: 8 × 4, met de tegels onder stro en alleen
  de zijden `8` en `4` als getallabel → omtrek 24, oppervlakte 32 (afleiders 24, 12, 36). Omtrek en oppervlakte in
  dezelfde beurt verwarren is de bekende fout.
- **Schaal.** a = N (elke gast krijgt een rij aardbeien), b = 3 (groep 4) of 4 (groep 5). De omtrek is 2·N + 2b: dat is
  T = k·N + r met k = 2 en r = 6 of 8. De oppervlakte is b·N.
- **Spelelement.** Een brutaal konijn dat tegen het hek opbotst. Het hek en de aardbeien blijven staan.
- **Kaartzinnen.** `🍓 Hoeveel hekjes moeten eromheen?` (5 woorden, 33 tekens);
  `🍓 Hoeveel plantjes passen in de bak?` (7 woorden, 36 tekens).
- **R1.** reken 1 (groep 4) of 2 (groep 5), spel 0.
- **Domein.** Meten en meetkunde: omtrek en oppervlakte. Geen enkel spel meet nu lengte of oppervlakte.
- **Contract.** De bak is te tellen (groep 4) of draagt zijn maten (groep 5). Het hek komt pas na goed.
- **Inspiratie.** `docs/onderzoek/2026-10-08-1-rekendidactiek.md` §3.9–3.10 (hekjes om de moestuin, het vloerkleed);
  "Moth & Lantern" in `IDEAS.md` (een hek kost per omtrek); SLO: omtrek in groep 4–5 (via dat rapport [S1]).
- **Bouwkosten: M.** Nieuw: een hekje, een moesbak met variabele a × b (`params`), stro over de tegels. Hergebruik: de
  moesbakken en `moesinhoud` in de kas, `getal_tag`, de afleiders.

### A5. De snoeppot: `snoeppot`, receptie (op de balie)

- **Dieren.** De gasten van de dag. Elke vertrekkende gast krijgt een snoepje.
- **De beurt.** (1) Op de balie staat een glazen pot snoep, met als maat één bekertje van precies 10 ernaast (groep 4)
  of een zakje van 100 (groep 5). (2) Kaart: `🍬 Hoeveel snoepjes zijn het ongeveer?` met vier getallen die elk ×2
  verschillen, zodat precies één het dichtst bij het echte aantal ligt. (3) Goed: de pot gaat om, de snoepjes rollen in
  rijen van tien (groep 5: blokken van honderd), het precieze aantal verschijnt als `getal_tag` (pas nu), en elke gast
  krijgt er een (`hap1`/`hap2`).
- **De som.** Groep 3: bekertje van 5, echt 11 → 5 / **10** / 20 / 40. Groep 4: echt 43 → 20 / **40** / 80 / 160.
  Groep 5: echt 317 → 75 / 150 / **300** / 600.
- **Schaal.** T = 10·N + r (groep 4, r = 1..9) of T = 50·N + r (groep 5, r ≤ 30). Bij N = 6 is dat 317.
- **Spelelement.** Uitstorten, rijen die vanzelf ontstaan, en uitdelen. De pot heeft elke dag een andere vorm (hoog of
  breed), zodat het kind geen plek op de strook kan onthouden.
- **Kaartzin.** `🍬 Hoeveel snoepjes zijn het ongeveer?` (6 woorden, 37 tekens). Noem het nooit "raden": het is schatten
  met een maat.
- **R1.** reken 1, spel 0.
- **Domein.** Schatten (globaal tellen met een maat). Dat zit nu nergens in het spel.
- **Contract.** De maat staat naast de pot. Het precieze getal komt pas na goed. De afstand van ×2 maakt één antwoord
  eerlijk het beste.
- **Inspiratie.** "Schatpot" (vier vondsten in `MINIGAMES-RESEARCH.md` §2, regel §7.5 "×2 uit elkaar");
  `docs/onderzoek/2026-10-08-1-rekendidactiek.md` §3.3.
- **Bouwkosten: S.** Nieuw: een pot met vulhoogte. Hergebruik: de rijen van `sterren`/`koekjes`, en in `ui/afleiders.gd`
  een kleine nieuwe regel "elke keuze ×2".

### A6. Het logeerbord: `logeerbord`, receptie

- **Dieren.** De gast die incheckt, en later dezelfde gast bij het uitchecken.
- **De beurt.** (1) Achter de balie hangt een weekbord met zeven kolommen (`ma di wo do vr za zo`, elk met een eigen
  kleur). Groep 5 krijgt een bord van twee weken met datums. Boven vandaag staat een ☀. (2) Op het kaartje van de gast
  staan maantjes: één 🌙 per nacht, in groep 4 met het getal erbij. (3) Kaart 1: `📅 Op welke dag gaat Stampertje weg?`
  met vier dagen als knop (`📅 donderdag`). (4) Goed: de maantjes worden één voor één tússen de kolommen geplakt. Zo zie
  je na het goede antwoord dat nachten tussen de dagen zitten. De balk van de gast schuift in de rij van zijn kamer.
  (5) Bij het uitchecken komt kaart 2: `🌙 Hoeveel nachten was Stampertje hier?` Dat getal gaat de rekening in
  (`hotel/rekening.gd`, nachten × prijs).
- **De som.** Groep 3: komt maandag, 1 nacht → dinsdag. Groep 4: komt maandag, 3 nachten → donderdag (afleiders
  woensdag, want dagen in plaats van nachten, vrijdag, dinsdag). Groep 5: komt 29 mei, 6 nachten → 4 juni (afleiders
  3 juni, 5 juni, en "35 mei", want de maandwissel vergeten).
- **Schaal.** Nachten = 1 + (N mod 5) in groep 4 (≤ 6, binnen één week) en 2·N + 1 in groep 5 (bij N = 7: 15 nachten,
  over een maandgrens). De velden `nachten`, `geslapen` en `dagIn` staan al in de save (`autoload/state.gd`). Een
  weekdag bestaat nog niet.
- **Spelelement.** Maantjes plakken, en de balk van je gast op het grote bord.
- **Kaartzinnen.** `📅 Op welke dag gaat Stampertje weg?` (7 woorden, 35 tekens);
  `🌙 Hoeveel nachten was Stampertje hier?` (6 woorden, 38 tekens). Beide geteld met de langste naam.
- **R1.** reken 1 tot 2, spel 0.
- **Domein.** Tijd: kalender, weekdagen, datums, nachten tegenover dagen.
- **Contract.** Het bord en de maantjes staan in de receptie. De dagwoorden zijn licht leeswerk (SLO groep 3: dagen van
  de week) en elk woord heeft een kleur en een pictogram. De stickers komen pas na goed.
- **Inspiratie.** De tape chart van een echt hotel [W27]; `MINIGAMES-RESEARCH.md` #7; `2026-10-08-1-rekendidactiek.md`
  §3.5.
- **Bouwkosten: M.** Nieuw: het bord als één vlak (geen 31 knoppen, want het antwoord loopt via de strook), een
  weekdag in `State` (nieuwe sleutel met migratie), maantjesstickers, en voor groep 5 maandbladen.

### A7. De ranjatap: `ranja`, zwembad (terras)

- **Dieren.** Natte gasten na het zwemmen. Gerrit de gans plonst graag.
- **De beurt.** (1) Op de kiosk staat een kan met streepjes: in groep 4 is elk streepje één beker, in groep 5 is het een
  maatbeker met 250, 500, 750 en 1000 ml. Bij de opening doet de ober het één keer voor: één kan is vijf bekers. Dat is
  voordoen bij het begin, geen hulp na een misser. (2) Boven elk dier hangt `🫗 2` (twee bekers). Kaart:
  `🫗 Hoeveel kannen moeten we vullen?` (3) Goed: de ober schenkt, iedereen drinkt (`hap`), het klinkt "proost"
  (`Snd.tik`), en Gerrit duikt het water in (`World.spetter`).
- **De som.** Groep 3: drie glazen (hoog en smal, laag en breed, gewoon): `Welk glas heeft het meest?`, met overschenken
  na goed. Groep 4: N = 7, 14 bekers, een kan = 5 → 3 kannen (afleiders 2, want naar beneden afgerond, 14 en 4). Groep 5,
  kaart 1: elke beker is 250 ml, N = 6 → 1500 ml (afleiders 150, 1250, 1000). Kaart 2: kannen van 1 liter → 2.
- **Schaal.** Bekers T = 2·N + 1 (de ober drinkt mee). Kannen = ⌈T/5⌉. Groep 5: 250·N ml.
- **Spelelement.** Schenken, proosten, een plons.
- **Kaartzinnen.** `🫗 Hoeveel kannen moeten we vullen?` (6 woorden, 34 tekens);
  `🫗 Hoeveel ml ranja is dat samen?` (7 woorden, 32 tekens).
- **R1.** reken 1 (groep 4) of 2 (groep 5), spel 0.
- **Domein.** Meten: inhoud, van een natuurlijke maat naar liter en ml. Delen met naar boven afronden.
- **Contract.** De kan en de bordjes staan in de wereld. Pas na goed wordt er geschonken.
- **Inspiratie.** "Melkrondje / Ranja-tap" in `MINIGAMES-RESEARCH.md` §3; `2026-10-08-1-rekendidactiek.md` §3.11 (met de
  SLO-misvatting "een hoog glas bevat meer"). Dat maar ongeveer 1 op de 5 kinderen naar boven afrondt (het NAEP-busitem)
  komt uit het oude stuk `[onzeker]`.
- **Bouwkosten: M.** Nieuw: kiosk, kan met vulstand, bekers. Hergebruik: de zwembadkamer, `World.spetter`, de eetposes.

### A8. Wat eten we vanavond?: `stemming`, keuken

- **Dieren.** Alle gasten stemmen. De kok is een gast.
- **De beurt.** (1) In de keuken hangt een menubord met drie gerechten (`🍉 meloen`, `🍪 koekjes`, `🥐 croissant`). (2)
  Elk dier loopt naar het bord met zijn stemfiches in zijn poot en plakt ze. Dat gaat vanzelf: de optocht is het feest.
  (3) Het bord groeit uit tot een beelddiagram. Onderaan staat een legenda als plaatje met getal: `🐾 = 5` in groep 4,
  `🐾 = 10` in groep 5. (4) Kaart 1: `📊 Hoeveel stemmen kreeg de meloen?` Kaart 2:
  `📊 Hoeveel meer dan de koekjes?` (5) Goed: de winnaar wordt gekookt, en de gasten eten bij hun bakjes
  (`World.eet_bij`).
- **De som.** Groep 3 (zonder legenda): 6 dieren, één stem elk: 3 / 2 / 1. Groep 4: N = 6 met 5 stemmen elk = 30
  stemmen: 🍉 3 plaatjes = **15**, 🍪 2 = 10, 🥐 1 = 5 (afleiders 3, want de plaatjes geteld, 8 en 30). Kaart 2: 15 − 10 =
  5. Groep 5: N = 8 met 10 stemmen elk = 80: 🍉 4 plaatjes = **40**, 🍪 3 = 30 (afleiders 4, 14, 80). Kaart 2: 10.
- **Schaal.** Totaal T = k·N stemmen, met k = 1/5/10 per band, over drie gerechten volgens een vast dagzaad.
- **Spelelement.** De stemoptocht en het gerecht dat wint. Is het gelijk, dan mag het kind de beslissende stem geven
  (spel 1, dan nog steeds R1 2 ≥ 2).
- **Kaartzinnen.** `📊 Hoeveel stemmen kreeg de meloen?` (6 woorden, 34 tekens); `📊 Hoeveel meer dan de koekjes?` (6
  woorden, 30 tekens).
- **R1.** reken 2, spel 0 of 1.
- **Domein.** Data: beelddiagram met legenda. SLO: tabel en legenda in groep 4–5, en dat zit nog nergens. Daarbij
  tafels en verschil.
- **Contract.** De fiches zie je plakken, en de legenda is een plaatje met een getal. Er wordt pas gekookt na goed.
- **Inspiratie.** `2026-10-08-1-rekendidactiek.md` §3.15 (het wensenbord als tabel, `was` met een legenda); "Tallybird" in
  `IDEAS.md`.
- **Bouwkosten: M.** Nieuw: menubord en fiches. Hergebruik: het staafdiagram van `was`, het eten bij de bakjes, en
  🍉 🍪 🥐 📊 die al in het font zitten.

### A9. Zandkastelen: `zandkasteel`, tuin (nieuwe zandbak)

- **Dieren.** Elke gast bouwt één torentje van het kasteel.
- **De beurt.** (1) Naast de zandbak is in het zand een bouwtekening getekend: een rooster van N vakjes met in elk vakje
  een hoogtegetal (`getal_tag`). (2) Kaart 1: `📋 Hoeveel emmers zand moeten erin?` Eén emmer is één blokje. (3) Goed: de
  gasten scheppen en keren emmertjes om, en het kasteel groeit blokje voor blokje (hoorbaar geteld). Er komt een vlag
  op. (4) Kaart 2: `👀 Welk plaatje is van bovenaf?` met vier kleine bovenaanzichten als `beeld` op de knoppen, elk met
  een nummer als woord. (5) Het kasteel blijft tot de volgende ochtend staan, en de gans maakt er een foto van.
- **De som.** Groep 3: hoogten 2, 2, 3 → 7. Groep 4: N = 6, met 3, 4, 4, 5, 5, 6 → 27 (afleiders 6, want de vakjes
  geteld, 26 en 37). Groep 5: N = 8, met 6, 7, 7, 8, 8, 9, 9, 9 → 63. Variant voor groep 5: het kasteel staat er al in
  iso-zicht en een deel van de blokjes zit erachter: `📋 Hoeveel blokjes heeft dit kasteel?` (6 woorden, 36 tekens).
  Verborgen blokjes tellen is een SLO-doel van groep 5.
- **Schaal.** N vakjes. De hoogten liggen rond k, zodat T = k·N + r, met k ≈ 4–5 (groep 4) en 7–8 (groep 5).
- **Spelelement.** Bouwen, een kasteel dat blijft staan, een foto.
- **Kaartzinnen.** `📋 Hoeveel emmers zand moeten erin?` (6 woorden, 34 tekens); `👀 Welk plaatje is van bovenaf?` (6
  woorden, 30 tekens).
- **R1.** reken 2, spel 0.
- **Domein.** Meetkunde (bouwplan, bouwsels, aanzichten) en optellen van veel getallen.
- **Contract.** Het plan ligt in het zand. Het kasteel komt pas na goed. Een plaatjesknop krijgt ook een nummer, omdat
  het contract pictogram én woord vraagt.
- **Inspiratie.** "Het bouwplan" in `MINIGAMES-RESEARCH.md` #5 (RekenWeb groep 4, De Wereld in Getallen 4B p. 68, via
  het oude stuk); het past van nature bij voxels.
- **Bouwkosten: M–L.** Een kasteel uit een hoogtekaart is in deze engine goedkoop (`Art.registreer_model` met een
  functie over de hoogten). Bovenaanzichten als 2D-`beeld`, en een zandbak in de tuin. Er is geen `Rooster` nodig,
  want de getallen zijn alleen labels (≤ 9 labels, onder de grens van ongeveer 16 knoppen per kamer).

### A10. De wip: `wip`, tuin (speelhoek)

- **Dieren.** Links zitten twee of drie gasten, rechts het dier van de beurt. Daarna springt er een vriendje op.
- **De beurt.** (1) Elk dier heeft een vast hotelgewicht dat bij de gast hoort, als bordje: Boef 18, Muis 9, Wolkje 6,
  Pip 16, Gerrit 11, Knor 27 … (een nieuw veld). De wip helt naar links. (2) Kaart: `⚖ Hoeveel kilo moet er nog bij?`
  met een strook van vier getallen. (3) Goed: het vriendje met precies dat gewicht springt erop ("Wie is 11 kilo?
  Gerrit!"). De wip komt recht, er klinkt "boing", en ze wippen drie keer samen. (4) Bij een misser schudt de wip even
  op zijn plek, gelijk naar beide kanten. Hij kantelt nooit naar het antwoord toe, want dat zou zeggen welke kant je op
  moet.
- **De som.** Groep 3: links 5 + 3, rechts 6 + ? → 2. Groep 4: links Boef 18 + Muis 9 = 27, rechts Pip 16 + ? → **11**
  (over het tiental; afleiders 43, want opgeteld, 21 en 12). Groep 5: links Knor 27 + Bikkel 21 + Muis 9 = 57, rechts
  Boef 18 + Pip 16 + ? → 23. De generator kiest eerst het vriendje en zoekt daar de beide kanten bij.
- **Schaal.** Links zitten ⌈N/2⌉ gasten: T ≈ 13·⌈N/2⌉ + r.
- **Spelelement.** De verrassing wie erop springt, en samen wippen.
- **Kaartzin.** `⚖ Hoeveel kilo moet er nog bij?` (7 woorden, 31 tekens). ⚖ zonder FE0F, want dat is één teken.
- **R1.** reken 1, spel 0.
- **Domein.** Optellen en aftrekken (gelijkheid, de ontbrekende term) en gewicht in kg.
- **Contract.** De gewichten hangen aan de dieren. Pas na goed springt er iemand op. Bij een misser schudt de wip
  neutraal.
- **Inspiratie.** Hands-On Equations en DragonBox Algebra (via `MINIGAMES-RESEARCH.md` #3).
- **Let op.** Dit overlapt met `weeg` (de balans in de kas). Bouw het alleen als de eigenaar meer oefening in
  gelijkheid wil.
- **Bouwkosten: M.** Nieuw: een wip met drie standen en een schud, en een gewicht per gast. Hergebruik: de kg-logica
  van `weeg`, de afleiders.

### A11. Verstoppertje: `verstoppertje`, speelzaal

- **Dieren.** Het dier van de beurt is "hem". De andere gasten verstoppen de knuffels.
- **De beurt.** (1) Het dier van de beurt doet zijn ogen dicht (`knipper`-ogen, vastgehouden) en telt hoorbaar tot tien.
  Intussen rennen de anderen rond met knuffels (🧸). (2) De speelkist zegt `🧸 50`: zoveel knuffels horen er. Wat nog te
  zien is, ligt op de plank in rijen van tien, dus niet één voor één te tellen. (3) Kaart 1:
  `🧸 Hoeveel knuffels zijn er verstopt?` (4) Goed: de kastdeur gaat open en toont zijn deel. Kaart 2:
  `🧸 Hoeveel zitten er in de ballenbak?` (5) Goed: één tik op `👀 Zoek`, en alle verstopte knuffels springen uit de
  ballenbak, de kussens en de kast. De verstoppers lachen (`blij`).
- **De som.** Groep 3: 6 gasten verstoppen zichzelf, er zijn er 4 te zien → 2. Groep 4: 50, er zijn er 38 te zien → **12**
  (aanvullen over het tiental: 38 + 2 + 10; afleiders 22, 88, 13). Kaart 2: 5 in de kast → 7. Groep 5: 100, er zijn er 63
  te zien → **37** (afleiders 47, 43, 163). Kaart 2: 12 in de kast → 25.
- **Schaal.** T = 10·N (+ r) op de kist. Het verstopte deel h hangt af van de band: 11–19 in groep 4 en 23–47 in groep 5.
- **Spelelement.** Verstoppertje en kiekeboe: het zoeken en vinden.
- **Kaartzinnen.** `🧸 Hoeveel knuffels zijn er verstopt?` (6 woorden, 36 tekens);
  `🧸 Hoeveel zitten er in de ballenbak?` (7 woorden, 36 tekens).
- **R1.** reken 2, spel 1 (de tik op `👀 Zoek`): 2 ≥ 1 + 1.
- **Domein.** Aftrekken en aanvullen (tot 50 en 100), structuur in tientallen.
- **Contract.** Het totaal staat op de kist en wat te zien is ligt in tientallen. Het zoeken komt pas na twee goede
  antwoorden. Bij een misser blijft wat er ligt gewoon liggen: niet opnieuw tellen, niets oplichten.
- **Inspiratie.** Freudenthal, "Structureren helpt" (Robbie de Rover), via `MINIGAMES-RESEARCH.md` #9; Numberblocks Hide
  and Seek (alleen de app-winkeltekst) `[onzeker]`.
- **Bouwkosten: S–M.** Nieuw: knuffelmodel, kastdeur. Hergebruik: de ballenbak en de kussens in de speelzaal, rijen van
  tien.

### A12. De groeimeter: `groeimeter`, gang (deurpost van kamer 1)

- **Dieren.** De nieuwste gast. In groep 4 en 5 klimt hij daarna op de reistassen van alle gasten.
- **De beurt.** (1) Op de deurpost staat een meetlat: een streepje per cm en een getal per 10. Groep 5 heeft een getal
  per 20 en een rode streep bij 1 meter. Hij komt groot in beeld in een eigen weergave, zoals `SpiegelBord`, anders
  zijn de streepjes op een telefoon niet te lezen. (2) De gast gaat ertegen staan en een winkelhaakje zakt op zijn
  kop. Kaart 1: `🐾 Hoe lang is Stampertje?` (3) Goed: er komt een potloodstreep met zijn sticker en het getal. De
  deurpost verzamelt de strepen van alle gasten, zoals thuis. (4) Kaart 2: de gast wil bij de hoogste streep en klimt
  op N reistassen: `🎒 Hoe hoog is Stampertje nu?` (5) Goed: hij staat wiebelend op de stapel, rekt zich uit (`strek`,
  bestaat al) en tikt de streep aan.
- **De som.** Groep 3: lengte in blokjes (een natuurlijke maat) → 7. Groep 4, kaart 1: 64 cm (afleiders 46, want
  omgedraaid, 54, 74). Kaart 2: 4 tassen × 10 cm + 38 → 78 cm. Groep 5, kaart 1: 1 m 12 cm (afleiders 1 m 2 cm, 1 m 21
  cm, 112 m). Kaart 2: 6 × 15 cm + 47 → 1 m 37 cm.
- **Schaal.** Kaart 2 is T = h·N + r (h = de hoogte van een tas, r = de eigen lengte), dus k·N + r letterlijk.
- **Spelelement.** Je eigen streep op de deurpost (die blijft), en een wiebelende tassentoren.
- **Kaartzinnen.** `🐾 Hoe lang is Stampertje?` (5 woorden, 25 tekens); `🎒 Hoe hoog is Stampertje nu?` (6 woorden, 28
  tekens), geteld met de langste naam.
- **R1.** reken 2, spel 0.
- **Domein.** Meten: lengte in cm en m, een schaal aflezen, een maat herhalen.
- **Contract.** De lat hangt aan de deur. De streep komt pas na goed.
- **Inspiratie.** Groeistrepen op een deurpost thuis; `2026-10-08-1-rekendidactiek.md` §3.9 (het meetlint); de Bremer
  stadsmuzikanten (een stapel dieren).
- **Bouwkosten: M.** Nieuw: een meetlat met grote weergave, een tasmodel, de strepen in de save. Hergebruik: `strek`, de
  afleiders.

### 2.13 Top 5

| # | spel | waarom eerst |
|---|---|---|
| 1 | **A1 `pakje`** | Het leukste idee (een verjaardagsspel dat iedereen kent), een nieuw domein (rest als plek), P = k·N + r letterlijk, en het hergebruikt de muziekkamer en `BandNotenbalk`. Het cadeau gaat de kast in, dus je verzamelt. M. |
| 2 | **A2 `taart`** | Een kwart is het enige groep-5-gat waar SLO zelf een voorbeeld bij geeft. Het hergebruikt de oven en het bord van de bakkerij. Een verjaardag is voor 6–9 jaar het grootste feest. M. |
| 3 | **A3 `film`** | Tijdsduur hoort uitdrukkelijk bij eind groep 4 en het spel heeft alleen "uur erbij". `WekkerKlok` bestaat al. De wijzers die doordraaien zijn uitleg ná goed. Er is nog geen tweede spel op het dakterras. M. |
| 4 | **A4 `hekjes`** | Geen enkel spel meet lengte of oppervlakte. Het brutale konijn is grappig. De omtrek is 2·N + r letterlijk, en omtrek naast oppervlakte vangt een bekende fout. M. |
| 5 | **A5 `snoeppot`** | Schatten ontbreekt helemaal. Dit is het goedkoopste idee (S), en tellen ná goed in rijen van tien bouwt structuur op. |

Daarna: A6 `logeerbord` (het grootste leergat, de kalender, maar minder spel), A12 `groeimeter` en A7 `ranja` (meten,
allebei M). A10 `wip` alleen als er meer gelijkheid gewenst is, want het overlapt met `weeg`.

---

## 3. Deel B: gokken tegengaan, "het dier gaat slapen"

### 3.1 Het probleem in dít spel

- **Gokken loont nu altijd.** Na een misser komt dezelfde strook terug, met dezelfde vier keuzes in dezelfde volgorde
  (R2). Wie 1-2-3-4 tikt, is dus **binnen vier tikken zeker goed**, en gemiddeld na 2,5. Een misser kost ongeveer 2 s
  sip (`SIP_TIKKEN` 30) en 1,2 s een dichte strook (`MIS_PAUZE`). Een hele gokronde kost dus ongeveer 4–6 s. Een kind
  in groep 4 doet al ongeveer 2 s over één som die het uit het hoofd kent, en ongeveer 3–4 s als het moet tellen
  [W28]. Een som in de wereld duurt langer. Gokken is dus sneller dan denken `[eigen redenering]`.
- **De Rekenwacht ziet het verschil niet.** Een tik op een rekenstrook telt als `reken`, ook als hij fout is, en een
  goed antwoord betaalt ook de missers terug. Gokken maakt het rekenaandeel (R1) dus juist hoger. De Rekenwacht telt
  tikken, geen denkwerk.
- **De band vangt het niet op.** `State.tel` noteert de beurt als "niet goed" en de band zakt, maar nooit onder 4
  (`BAND_MIN`). Een gokker houdt groep-4-sommen en blijft gokken.
- **De winkels hebben al een tijdkost.** Daar wordt het dier bij een fout bedrag de winkel uit gestuurd, juist "om te
  voorkomen dat de speler probeert snel een van de knoppen als resultaat te gokken" (eigenaar, 2026-09-24,
  `games/_winkel/winkel.gd`). Dezelfde vraag komt terug, dus na drie keer naar binnen tikken is hij toch op te lossen,
  maar het kost tijd. Het dutje trekt dat idee zachter door naar alle spellen.
- **Voor jonge kinderen is gokken vooral een ontwerpprobleem.** In toetsen gokken kinderen van groep 4 weinig: 0,8 % van
  de rekenantwoorden in de Duitse klas 2, ongeveer groep 4 (NEPS-onderzoek) [W23]. Hier gokken ze, omdat het loont.

### 3.2 Wat andere apps en systemen doen

| systeem | wat er gebeurt bij snel of fout tikken | wat het opleverde | bron |
|---|---|---|---|
| **Rekentuin** (Oefenweb) | Munten = de resterende tijd. Goed: je krijgt ze. Fout: ze gaan eraf (de regel "High Speed High Stakes"). Niets doen of de **vraagteken**-knop kost niets. "Ze snappen dat gokken riskant is." | Eerlijk en begrijpelijk voor kinderen. Een kanttekening: de hoge inzet kan minder zekere, wel bekwame kinderen afschrikken. | [W1] gelezen, [W2] |
| Rekentuin, uitloggen | Een kind wordt **uit een domein uitgelogd** na x foute of ?-antwoorden **binnen 3,5 s**, met x = het aantal opgaven in de set gedeeld door 3 (minstens 3, hooguit 9). | Een harde rem op snel gokken die al bestaat (genoemd als bestaande maatregel). | [W3] gelezen, voetnoot 1 |
| Rekentuin, vraagteken later | A/B-test met meer dan 150.000 kinderen: de ?-knop verschijnt pas na 0, 3, 6 of 9 s. | Overslaan bij optellen daalde van ongeveer 10–12 % naar 3–4 %, **zonder verlies aan betrokkenheid**. Er kwam geen snel gokken voor in de plaats. Na 14 weken was er **geen meetbare leerwinst** (een nauwkeurige nulvondst). | [W3] [W4] gelezen |
| **NWEA MAP Growth** (kleuterklas t/m grade 12 in de VS) | Een snelle gok = sneller dan 10 % van de gemiddelde antwoordtijd. Na een **patroon van snelle gokken** pauzeert de toets, verschijnt een vriendelijke **"Slow Down Sloth"** (een luiaard die zegt dat je de tijd mag nemen) en krijgt de toezichthouder een melding. Hooguit 2–3 pauzes. Boven 30 % snelle gokken: opnieuw toetsen. | Na de melding aan de toezichthouder stegen betrokkenheid en scores (sterker bij lezen dan bij rekenen). | [W10] [W11] gelezen, [W9] |
| Effort-monitoring CBT | Een waarschuwing op het scherm na **3 snelle gokken op rij**. | Meer inzet en geldigere scores. | [W8] |
| **Cognitive Tutor** | 2 s wachten tussen hintniveaus, en een verplichte hint na meer dan 3 fouten op één stap. | Leerlingen leerden **snel dezelfde fout te herhalen** om de gratis hint te krijgen. Blokkades worden omzeild. | [W12] gelezen |
| **Scooter the Tutor** | Een geanimeerd hondje: blij, dan boos, dan extra oefeningen op precies de stap die werd overgeslagen. | Gokkende leerlingen: van 33 % naar 18 % (marginaal significant). Gokkers met veel extra oefeningen leerden 46 punten tegen 20. **De boosheid zelf deed niets.** Leerlingen vonden Scooter vervelend (volgens een samenvatting zetten scholen hem daarna uit, `[zoekresultaat]`). In de Filipijnen gokten ze juist **méér, om Scooters oefeningen te krijgen**. | [W12] [W13] gelezen |
| Wayang Outpost (Arroyo 2007) | Tussen twee opgaven een overzicht van hoe snel je klikte, plus tips. | Minder gokken, beter leren, en een betere houding tegenover het programma. | [W13] gelezen |
| **Khan Academy Kids** | Kodi Bear moedigt aan "probeer opnieuw", met een zacht "bong". **Glitters alleen bij goed in één keer**; die brengen een vrachtwagen met cadeautjes naar het dorp. | Een beloning die gokken niet loont, zonder straf. | [W15] gelezen |
| **Duolingo** | Hartjes: één eraf per fout, en op is op. In 2025 vervangen door "energie". | Beginners liepen **2× zo vaak** midden in een les zonder hartjes. Gebruikers voelen ook energie als straf. | [W16] gelezen, [W17] |
| **Snappet** | Een groen vinkje of een rode streep, één nieuwe poging, en na twee keer fout gaat het verder. | Een criticus ziet "proberen tot het goed is" bij de tweede poging. | [W18] `[zoekresultaat]` |
| **Prodigy** | Fout = je spreuk mislukt en de tegenstander is aan de beurt. | Waarnemers zagen leerlingen gokken en doorklikken. | [W19] `[onzeker]` |
| **DragonBox** | Geen quiz: het gevolg zit in het speelgoed zelf. Er zijn geen gegevens over fouten gevonden. | — | [W20] `[onzeker]` |

### 3.3 Wat werkt en wat averechts werkt bij 6–9 jaar

**Wat werkt**
1. **Snel én fout is het signaal, niet fout alleen.** Alle systemen die werken meten de tijd: Wise & Kong [W6] en de
   grens van 10 % [W7], NWEA, de 3,5 s van Rekentuin. **Snel goed is vaardigheid**: in Rekentuin scoren de snelle
   antwoorders boven het gemiddelde bij optellen en delen [W4].
2. **Een kleine, voorspelbare tijdkost** werkt zonder dat de betrokkenheid zakt (Rekentuin [W3]).
3. **Een rustig personage dat pauzeert** in plaats van te mopperen (NWEA's luiaard [W11]).
4. **Extra oefening op precies die stap.** Het sterkste effect bij Scooter [W12]. In het hotel bestaat dat al: dezelfde
   vraag blijft (R2).
5. **Een grens van drie pogingen.** Antwoorden tot het goed is werkt het best met een directe reactie en hooguit drie
   pogingen (Dihoff, Brosvic & Epstein, via [W29] `[zoekresultaat]`). In het lab was "probeer tot het goed is" niet beter
   dan het antwoord tonen [W29].
6. **Goed in één keer belonen zonder straf** (Khan Kids [W15]). Dat botst wel met "geen prestaties voor goed of snel"
   (`2026-10-08-2-spelmechanieken.md` §2.6), dus hooguit klein (§4).

**Wat averechts werkt**
1. **Een boos of verdrietig personage als drukmiddel.** Het hielp niet tegen gokken en kinderen vonden het vervelend
   (Scooter [W12] [W13]). In 25 % van de apps voor jonge kinderen zetten personages het kind onder druk (Radesky 2022
   [W21]: "parasocial relationship pressure"). **Het dier mag dus niet zielig zijn of het kind iets verwijten.**
2. **Een gevolg dat leuk is** wordt opgezocht (Scooter in de Filipijnen [W13]). **Het dutje moet saai zijn**: geen grappig
   gesnurk, niets om op te tikken.
3. **Levens en harde blokkades** treffen beginners het hardst (Duolingo [W16]). **Lang wachten** maakt kinderen
   gefrustreerd, langer wachten meer [W22] (kleuters, `[zoekresultaat]`).
4. **Een blokkade met een gat** wordt gevonden (Cognitive Tutor [W12]). Denk aan herladen, ⬅ Terug, een ander
   taakkaartje.
5. **Een hoge inzet** maakt onzekere kinderen banger [W2]. Rekenangst bestaat al in groep 3–4 en treft juist sterke
   kinderen [W5]. Angstige kinderen stoppen in Rekentuin eerder na een fout [W26] `[zoekresultaat]`.
6. **Gokken is vaak "te moeilijk" en niet "stout".** Leerlingen gokken vooral op de stappen die ze het minst beheersen
   [W12]. Een langzame, eerlijke misser is dus geen gok. En gokken zelf schaadt het leren niet, zolang het een poging is
   [W14] (Kornell 2011, bij studenten, `[zoekresultaat]`).

### 3.4 Voorstel: het dutje

**Kern** `[eigen redenering, gebouwd op 3.2–3.3]`. Per vraag tellen we *raadpunten*. Bij 3 punten valt het dier van de
beurt even in slaap. Daarna komt dezelfde som terug. Een snelle foute tik telt dubbel, een snelle goede tik nooit. Drie
langzame missers op een strook van vier zijn precies het moment waarop het vierde antwoord door wegstrepen vastligt.
Het dutje haalt dus de garantie weg waardoor gokken nu loont.

| wat | voorstel | waarom |
|---|---|---|
| raadpunt | een misser telt **1**, een **snelle** misser telt **2** | Snel en fout is het signaal (3.3, punt 1). |
| "snel" | fout binnen **1,5 s** nadat de strook tikbaar werd: na het verschijnen, of na het einde van de 1,2 s slot | Een kind in groep 4 doet ongeveer 2 s over een som die het kent [W28]. Rekentuin hanteert 3,5 s [W3]. 1,5 s geeft weinig vals alarm. |
| dutje | bij **≥ 3 raadpunten** op dezelfde vraag, **of** zodra er nog maar één keuze ongeprobeerd is (strook van 3: na 2 missers) | Haalt de eliminatiegarantie weg, en sluit aan bij "hooguit drie pogingen" [W29]. |
| sleep- en bouwantwoorden (`reken: true`-manipulatieven) | 1 punt per misser, geen snelheidsbonus, dutje bij 3 | De antwoordruimte is groot, dus wegstrepen werkt daar niet. |
| goed antwoord | punten terug naar 0. Snel goed telt nooit. | Snel goed is vaardigheid [W4]. |
| duur | 1e dutje **8 s**, 2e in dezelfde beurt **15 s**, bij het 3e gaat het dier naar zijn bed, het spel sluit (zoals de winkel) en de vraag wacht tot het kind terugkomt. Nooit langer dan 30 s. | Kort genoeg tegen frustratie [W22], duurder dan een gokronde (4–6 s). Opbouwen zoals NWEA (2–3 pauzes) en Rekentuin (uitloggen). |
| wat het kind ziet | Het dier gaapt (een nieuw getekend beeld `gaap`, of `strek` omgekeerd), gaat liggen (`lig`, ogen dicht) waar het staat, met 💤. De kaart vervaagt en de strook is weg. Er zit **geen knop op het slapende dier**. Zonder dier in beeld (was, meubelboek, wekker) hangt het 💤 aan de kaart. | Saai en rustig (3.3, averechts 2). |
| wolkje | bij inslapen `💤 Even een dutje` (4 woorden, 16 tekens), bij wakker worden `☀ Weer wakker!` (3 woorden, 14 tekens) | Geen schuld en geen "jij". Advies over wat je anders moet doen is een eigenaarskeuze (§4). |
| geluid | een zachte geeuw (een nieuwe korte klank `gaap`, twee dalende tonen), daarna stilte of hooguit zacht ademen. Wakker: `Snd.zacht()`. **Nooit** `dier_sip`, en geen snurkgrap. | Het dutje is geen verdriet, en geen beloning. |
| de rest van het hotel | blijft bespeelbaar: ⬅ Terug en andere taakkaartjes werken. `Reken.doe_rekenen()` (de grote ➕-knop) **slaat de slapende vraag over** en kiest het volgende (de gast aan de balie, een snelle som). | Geen doodlopende weg. Let op: `_kies_rekenwerk` start nu het rekenspel in deze kamer (`autoload/reken.gd`), en dat zou het slapende spel zijn. |
| na het dutje | **dezelfde som** (R2) met 0 punten. De strook is een eigenaarskeuze (§4): **A** (aanbevolen): hetzelfde goede antwoord met drie **nieuwe** afleiders uit dezelfde foutenlijst, gezaaid met dag + aantal dutjes. **B**: dezelfde vier in dezelfde volgorde. | Bij B onthoudt het kind welke drie fout waren, en dan is het dutje alleen een tijdkost. |
| herladen | **het dutje blijft**: `ctx.data()` bewaart `dutje_tot` (Unix-tijd), `raadpunten`, de geprobeerde keuzes en `dutjes`. Na herladen slaapt het dier de resttijd uit. Liep de klok terug of zit er meer dan 30 s tussen, dan is het wakker. `Hotel.morgen()` maakt iedereen wakker, maar de vraag blijft. | Anders is herladen een manier om het dutje over te slaan, en de punten moeten mee omdat de vraag (en de volgorde) ook meegaat. |
| winkels | het wegsturen blijft zoals het is. Wel tellen de raadpunten door over het opnieuw binnenkomen: bij de 3e keer wegsturen voor dezelfde vraag doet het dier eerst 15 s een dutje in zijn kamer. | De bestaande eigenaarsregel blijft heel. |
| spellen die een misser uitspelen (zwembad, hinkel, bedden) | punten zoals gewoonlijk, maar geen snelheidsbonus | De strook gaat pas na de animatie open, dus "snel" is daar niets waard. |
| band | een beurt met een dutje telt als `tel(false, ms)` (gebeurt al). Nieuw: `State.s.dutjes` per dag, voor de ouderhoek en de probe. | Zie hieronder. |

**Wat het oplevert (rekenvoorbeeld,** `[eigen redenering]`**).** Een kind dat puur en snel gokt op een strook van vier
heeft 2 punten na de eerste misser en 4 na de tweede. Het slaapt dus bij de helft van de vragen
(¾ × ⅔ = ½), en zijn gemiddelde tijd per vraag gaat ruwweg van 3 naar 9 s. Een eerlijk kind dat 75 % in één keer goed
heeft (het doel van Rekentuin [W1]) en daarna ongeveer 60 %, mist dezelfde vraag zelden drie keer: ongeveer
0,25 × 0,4 × 0,4 ≈ 4 %, dus **één dutje per 25 vragen**. Slaapt een kind vaker dan eens per 10 vragen **na langzame
missers**, dan zijn de sommen te moeilijk. Dat is een signaal over de band, niet over gokken.

**Haakjes in de code** (voor wie het bouwt). Elke kaartmisser loopt door `Ui.misser(kaart, dier, door)` in
`autoload/ui.gd`, daar horen de punten. De openingstijd van de strook komt bij `_strook_slot(kaart, false)` en bij het
bouwen van de strook. De winkels hebben hun eigen pad (`games/_winkel/winkel.gd`). Een eigen spelknop (`Reken.laat_door`)
moet tijdens het dutje geweigerd worden. De probe-regel wordt `[probe] dutje wie=<id> spel=<id> punten=3 snel=2`. De
R2-toetsen in elk spel ("dezelfde vier, dezelfde volgorde na herladen") hebben bij keuze A een uitzondering "na een
dutje" nodig, en `test_rekenaandeel` blijft gewoon geldig (een dutje is geen tik).

### 3.5 Wat we bewust niet doen

- **Geen ?- of ik-weet-het-niet-knop.** R2 verbiedt overslaan. In Rekentuin toont de ? het antwoord, en dat is hulp. En
  kinderen gebruiken hem strategisch om snel moeilijke sommen te ontlopen [W3].
- **Geen munten of sterren eraf.** Dat botst met contractregel 3, en een hoge inzet maakt onzekere kinderen bang [W2].
- **Geen zichtbare aftelklok tijdens het dutje.** Geen timers.
- **Geen boos, ziek of verdrietig dier, en geen zin die het kind de schuld geeft** ("Boef is moe van jóu") [W21] [W12].
- **Geen blokkade van het hele hotel** zoals de hartjes van Duolingo [W16]. Alleen dat ene dier en die ene vraag slapen.
- **Geen strafgeheugen.** De punten gelden per vraag, en het aantal dutjes begint elke dag opnieuw.

### 3.6 Meten na het bouwen

- Speel met `tools/speel.js` een "gokker" (`ci_som_keuzes#1/4`, `#2/4` …, zo snel mogelijk) en een "denker" (4 s wachten
  per kaart). Tel de `dutje`-regels in de probe: de gokker moet bij ongeveer de helft van de vragen slapen, de denker
  bijna nooit.
- Kijk met een echt kind: valt het dier in slaap terwijl het kind eerlijk zat te denken? Dan moet "snel" omhoog naar 2 s,
  of moeten langzame missers niet meetellen (§4, besluit 2).

---

## 4. Eigenaarsbesluiten

Elk besluit hieronder heeft een aanbevolen keuze. Zonder antwoord bouwt een volgende ronde die aanbeveling.

1. **De strook na een dutje.** *Aanbevolen: A*, dezelfde som met drie nieuwe afleiders. B is dezelfde vier in dezelfde
   volgorde, letterlijk R2, en dan is het dutje alleen een tijdkost. A verandert de letter van R2 maar niet het doel
   ervan: geen makkelijkere vraag, niets overslaan, geen hulp.
2. **Langzame missers ook laten tellen.** *Aanbevolen: ja*, want anders blijft wegstrepen werken. Alternatief: alleen
   snelle missers, en dan het dutje bij 2 snelle.
3. **De zin bij wakker worden.** *Aanbevolen: neutraal* (`☀ Weer wakker!`). Alternatief: `👀 Eerst goed kijken, dan tikken`
   (6 woorden, 31 tekens). Bij Arroyo hielp zo'n procestip [W13], maar het is een nieuwe zin na een misser, en dat
   verbiedt HOTEL.md §9.
4. **Een klein extraatje bij goed in één keer** (zoals de glitters van Khan Kids [W15], hier een kwispel en 💛 boven het
   dier). *Aanbevolen: nee, niet nu.* Het staat op de "niet doen"-lijst van 2026-10-08.
5. **De bandvloer en het dutje.** Met `BAND_MIN = 4` kan een zwakker kind vaak in slaap vallen na langzame missers.
   *Aanbevolen:* eerst meten (3.6). Is het vaker dan eens per 10 vragen, dan de vloer per hotel laten zakken.
6. **Welk spel eerst.** *Aanbevolen:* `pakje`, daarna `taart` en `film` (§2.13).

---

## 5. Bronnen

Webbronnen, bekeken op 2026-11-19:

- [W1] Klinkenberg, Straatemeier & Van der Maas, *Serious gaming in de Rekentuin* (Panama-cursusboek 27, pp. 161–174) —
  http://www.fisme.science.uu.nl/publicaties/literatuur/panama_cursusboek/pcb_27_161-174_Klinkenberg.pdf — gelezen
  (munten per seconde, fout = munten eraf, de ?-knop, 75 % goed).
- [W2] Maris & Van der Maas (2012), *Speed-accuracy response models*, Psychometrika 77 — de regel "High Speed High Stakes" —
  https://www.surf.nl/files/2019-04/Artikel%20High%20Speed%20High%20Stakes%20Scoring%20Rule.pdf — zoekresultaat (de formule
  en de kanttekening dat hoge inzet onzekere kinderen afschrikt).
- [W3] Savi, Ruijs, Maris & Van der Maas (2018), *Delaying access to a problem-skipping option increases effortful
  practice*, Computers & Education 119, 84–94 — https://pure.uva.nl/ws/files/30748931/1_s2.0_S0360131517302737_main.pdf —
  gelezen (de uitlogregel in voetnoot 1, de vertraging van 0/3/6/9 s, van 10–12 % naar 3–4 %).
- [W4] Savi, Van Klaveren & Cornelisz (2023), *Combating effort avoidance in computer adaptive practicing*, Computers &
  Education — https://pure.uva.nl/ws/files/176874173/1-s2.0-S0360131523001859-main.pdf — gelezen (samenvatting: geen
  leerwinst na 14 weken; snelle antwoorders scoren boven het gemiddelde bij optellen en delen).
- [W5] Ramirez, Gunderson, Levine & Beilock (2013), *Math anxiety, working memory, and math achievement in early
  elementary school*, J. Cognition and Development 14(2) — https://eric.ed.gov/?id=EJ1011797 — zoekresultaat.
- [W6] Wise & Kong (2005), *Response time effort*, Applied Measurement in Education 18(2) — via
  https://onlinelibrary.wiley.com/doi/10.1111/emip.12165 (Wise 2017, overzicht) — zoekresultaat.
- [W7] Wise & Ma (2012), de normatieve grens (10 % van de gemiddelde tijd, hooguit 10 s) — via
  https://link.springer.com/article/10.1186/s40536-021-00100-w — zoekresultaat.
- [W8] Wise, Bhola & Yang (2006), *The effort-monitoring CBT*, EM:IP — https://onlinelibrary.wiley.com/doi/abs/10.1111/j.1745-3992.2006.00054.x
  — zoekresultaat (waarschuwing na 3 snelle gokken op rij).
- [W9] Wise, Kuhfeld & Soland (2019), *Effort monitoring with proctor notification*, AME 32(2) —
  https://nceo.info/references/2nksQJXSTjSOZoHjaN8hqw — zoekresultaat.
- [W10] NWEA, *FAQ: MAP Growth student test engagement features* — https://cdn.nwea.org/docs/student+test+engagement+faq.pdf
  — gelezen (pauze 2–3 keer, groep K–12, grens van 30 %).
- [W11] NWEA, *MAP Growth and rapid guessing: 5 things to know* (2025) —
  https://www.nwea.org/blog/2025/map-growth-and-rapid-guessing-5-things-to-know/ — gelezen (Slow Down Sloth, 3 snelle gokken
  op rij).
- [W12] Baker e.a. (2006), *Adapting to when students game an intelligent tutoring system* —
  https://www.cs.cmu.edu/~listen/pdfs/Baker175.pdf — gelezen (Scooter; 33 % → 18 %; 46 tegen 20 punten; de boosheid zonder
  effect; snel dezelfde fout herhalen).
- [W13] DeFalco, Baker & D'Mello (2014), *Addressing behavioral disengagement in online learning* —
  https://learninganalytics.upenn.edu/ryanbaker/DeFalco_Baker_DMello_v13.pdf — gelezen (Rodrigo 2012: Scooter niet geliefd,
  in de Filipijnen meer gokken; Roll 2007; Arroyo 2007).
- [W14] Kornell e.a. (2011), *Does incorrect guessing impair fact learning?* — http://www.yorku.ca/ncepeda/publications/KPCRCM2011.pdf
  — zoekresultaat (bij studenten schaadde gokken de feitenkennis niet).
- [W15] Khan Academy, *Supporting English language acquisition with Khan Academy Kids* —
  https://blog.khanacademy.org/supporting-english-language-acquisition-with-khan-academy-kids/ — gelezen (Kodi, het zachte
  "bong", glitters bij goed in één keer).
- [W16] Duolingo, *Duolingo energy* — https://blog.duolingo.com/duolingo-energy/ — gelezen (beginners 2× vaker zonder
  hartjes).
- [W17] Class Central, *Duolingo breaks hearts for energy* — https://www.classcentral.com/report/duolingo-breaks-hearts-for-energy/
  — zoekresultaat.
- [W18] Snappet, handleiding leerlingomgeving — https://info.snappet.org/wp-content/uploads/2021/07/Snappet-handleiding-Leerlingomgeving.pdf
  en de blog https://mijnsuperkracht.nl/blogs/snap-et-dan — zoekresultaat.
- [W19] Prodigy for Educators — https://www.prodigygame.com/main-en/teachers ; JHU-casestudie —
  https://jscholarship.library.jhu.edu/server/api/core/bitstreams/c38fbad0-2746-4c00-8654-5d0854d2a99c/content — zoekresultaat
  (alleen fragmenten).
- [W20] Common Sense Media, *Kahoot! Big Numbers: DragonBox* — https://www.commonsensemedia.org/app-reviews/kahoot-big-numbers-dragonbox
  — zoekresultaat.
- [W21] Radesky e.a. (2022), *Prevalence and characteristics of manipulative design in mobile applications used by
  children*, JAMA Netw Open 5(6):e2217641 — https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9206186/ — zoekresultaat (24,8 % van
  de apps zet personages in om langer te laten spelen).
- [W22] Chan, Shum, Downs & Sonuga-Barke (2024), *Preschool Delay Frustration Task*, J. Exp. Child Psychology —
  https://www.sciencedirect.com/science/article/pii/S002209652300139X — zoekresultaat.
- [W23] *Prevalence, predictors, and consequences of rapid guessing among children in elementary school* (2026), Large-scale
  Assessments in Education — https://link.springer.com/article/10.1186/s40536-026-00319-5 — zoekresultaat (groep 2 rekenen
  0,8 %).
- [W24] Kalah — https://en.wikipedia.org/wiki/Kalah — via `MINIGAMES-RESEARCH.md`, niet opnieuw geopend.
- [W25] Siegler & Ramani (2009) — https://siegler.tc.columbia.edu/wp-content/uploads/2019/02/sieg-ram09.pdf — via
  `MINIGAMES-RESEARCH.md`, niet opnieuw geopend.
- [W26] *Tracing students' practice behavior in an adaptive math learning program* (2025, rekenangst en stoppen in
  Rekentuin) — https://sciencedirect.com/science/article/pii/S0959475225000374 — zoekresultaat. Daarbij: Mooij e.a. (2022),
  post-error slowing in Rekentuin, Developmental Science — https://onlinelibrary.wiley.com/doi/10.1111/desc.13174 —
  zoekresultaat (na een langzame fout vertragen kinderen meer, 276 ms, dan na een snelle, 147 ms).
- [W27] WebRezPro, *interactive tape chart* — https://webrezpro.com/getting-know-webrezpro-interactive-tape-chart — via
  `MINIGAMES-RESEARCH.md`, niet opnieuw geopend.
- [W28] Siegler (1987) via *Psychology Science* 47 (2005) — https://research.dial.uclouvain.be/server/api/core/bitstreams/e6511bac-b59b-4717-8c4f-daccd507987f/content
  — zoekresultaat (groep 4 (VS grade 2): ongeveer 2 s uit het hoofd, ongeveer 3 s tellend).
- [W29] Butler, Karpicke & Roediger (2007), *The effect of type and timing of feedback on learning from multiple-choice
  tests* — https://learninglab.psych.purdue.edu/downloads/2007/2007_Butler_Karpicke_Roediger_JEPA.pdf — zoekresultaat; en
  Dihoff, Brosvic & Epstein (2003), via https://medicine.wright.edu/sites/medicine.wright.edu/files/page/attachments/RoleFeedback.pdf
  — zoekresultaat.

Projectstukken: `AGENTS.md` §1, §4–§6; `HOTEL.md` §9; `IDEAS.md`; `PLAN.md` §7 (2026-11-15);
`MINIGAMES-RESEARCH.md` (2026-09-30); `docs/onderzoek/2026-10-08-*.md`; de code die genoemd wordt:
`godot/dierenhotel/autoload/ui.gd` (`misser`, `MIS_PAUZE`, `SIP_TIKKEN`, `keur_regel`),
`autoload/reken.gd` (`doe_rekenen`), `autoload/state.gd` (`BAND_MIN`, `tel`, de gastenpool),
`games/_winkel/winkel.gd` (het wegsturen), `art/gasten.gd` (poses `lig`, `strek`, `knipper`),
`fonts/tekens.txt`.
