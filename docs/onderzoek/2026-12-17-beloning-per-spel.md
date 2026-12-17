# Beloning per spel — wat doet de wereld na het goede antwoord?

Onderzoek van 2026-12-17, op de vraag van de eigenaar om "extra animaties en geluid om het
allemaal levendig te laten voelen".  Het hotel om de spellen heen leeft al (AGENTS.md §4
"Levendig": sfeer per kamer, het sprongetje bij elk goed antwoord, confetti bij een ster,
vliegende munten, het uitchecken, de ochtend).  Wat nog niemand had nagekeken is het
**moment van belonen BINNEN elk spel**: laat de wereld van dat spel na het goede antwoord
zien waar de som over ging (het kasteel groeit, de ballon zweeft voorbij, de borden vullen
zich), met geluid — of krijgt de kaart alleen een vinkje en gaat het spel dicht?

## Hoe gemeten

Per spel gelezen in `games/<id>/spel.gd` van het goede antwoord tot `ctx.taak_klaar` /
`ctx.sluit()`; de twijfelgevallen zijn in de echte export gespeeld met `tools/speel.js`
(was, weeg, nota, kegels, eendjes, recept, wekker, boeking, met foto's na het antwoord).
Overgeslagen: `_voorbeeld` (stub) en `paskamer` (geen som).  De vijf kramen delen één spel
(`games/_winkel`), maar staan hieronder elk op een eigen regel.

Wat elk spel al krijgt van het hotel, en hier dus NIET meetelt: het sprongetje en de
fonkels van het dier van de beurt bij `ja()` (`Ui._dier_zegt` → `World.juich`), de
confetti bij de ster (`Econ` → `World.feestje`) en het `✨ Nieuwe sticker!`-wolkje.

**Score** (het moment na het LAATSTE goede antwoord):

- **0** — alleen het vinkje, de ster en een algemeen geluid (`ja`/`hoera`); in de wereld
  verandert niets.
- **1** — een algemeen feestje (fonkels op een vaste plek, de stemming of pose van het
  dier, een wolkje of toast), of het antwoord dat nog eens op een bord staat; de wereld van
  het spel laat niet zien waar de som over ging.
- **2** — de wereld van het spel verandert één keer naar haar "klaar"-stand en dat laat de
  uitkomst zien (een model, een bord), met geluid — maar stil, in één klap.
- **3** — een klein tafereel: de wereld speelt de som stap voor stap na, of dieren doen
  waar de som over ging (lopen, eten, dragen, zwemmen), met geluid, minstens ongeveer een
  seconde.

"In beeld" = hoe lang het spel na dat antwoord nog open staat (de constante in de code).

## De tabel (vóór deze ronde)

| spel | kamer | wat beweegt er na het goede antwoord | geluid | in beeld | score |
|---|---|---|---|---|---|
| `bedden` | receptie → kamer | de gast loopt met de camera naar zijn kamer en gaat in zijn bed liggen, `💤`-wolkje | `plop` (nieuw bed) | tot hij ligt + 3,2 s | 3 |
| `sleutels` | receptie | de sleutel hangt aan zijn haakje, de gast loopt naar zijn kamer (`💤 naar mijn kamer`); aan het eind naar de gang, "alle sleutels hangen" | `sleutel`, `ja`, `tover` | 2,6 s per gast, eind 3,4 s | 3 |
| `meubels` | receptie → kamer | betaald: `💰`/`✅`-wolkje bij de kassa, dan komt het gekochte stuk in de kamer (het kind zet het neer) en blijft staan | `tover`, `ja` | 1,2 s, dan plaatsen | 3 |
| `snoeppot` | receptie | de pot kiept om, de snoepjes rollen in rijen, het echte aantal, elke gast in de receptie krijgt een snoepje (happen) | `ja`, `plop`, `knabbel` | ±1 s + 2,4 s | 3 |
| `knikkers` | kamer1 | de verzameling rolt in stappen in de nieuwe doos, fonkels | `plop` oplopend, `hoera` | ±1,5 s + 3,2 s | 3 |
| `ballon` | kamer2 | de ballon zweeft in stappen langs het raam, alle gasten zwaaien | `plop` oplopend, `hoera` | ±2 s + 3,2 s | 3 |
| `voerkar` | keuken → kamers | elke bak krijgt zijn koekjes, de gasten lopen naar de bak en eten | `plop`, `hoera`, `kar` | per bak | 3 |
| `taart` | keuken | de pannenkoeken schuiven op de borden, kruimels, de gast is blij | `plop`, `hoera` | 3,2 s | 3 |
| `snoeper` | keuken | het licht gaat uit en aan, de opgegeten koekjes komen terug met een hap, de snoeper hapt | `knabbel`, `plop` | 2,4 s | 3 |
| `tobbe` | tuin | de dieren gaan één voor één in bad, bubbels | `bubbel`, `tover`, `hoera` | per bad + 3,2 s | 3 |
| `hinkel` | tuin | het dier springt de trap op en danst, `⭐ op de trap` | `hup` per sprong, `hoera` | 4,6 s | 3 |
| `pootjes` | tuin | de laarsjes gaan aan bij elk dier, spetters, iedereen blij | `plop` per dier, `plons` | 2,2 s | 3 |
| `poortjes` | tuin | de pups lopen door het goede poortje op het bord, getal op de heg | `hup`, `ja` | ±1 s + 2,4 s | 3 |
| `wekker` | gang → kamer | camera naar de slaapkamer; de slaper staat in één klap in een blije pose, `☀ goedemorgen` | gong (`klok`), `ja` | 2,2 s | 2 |
| `kegels` | gang | wolkje met de punten bij het bord, `blij`-wolkje, goud bij de werper; de baan zelf doet niets ("terug": de bal rolt pas na het antwoord) | `hoera` | 3,6 s | 1 |
| `boeking` | gang | de balk van de gast staat in één keer op het maandbord, goud, het dier blij | `klik` | 1,2 + 1,4 s | 2 |
| `zwembad` | zwembad | het dier zwemt de meters, klimt eruit, glanst bij precies | `plons`, `ja` | zwemmen + toast | 3 |
| `eendjes` | zwembad | prijswolkje, goud bij de plank en het dier; de eendjes liggen stil | `ja`, `hoera` | 2,4 s | 1 |
| `ranja` | zwembad | de kannen vullen zich één voor één, de bekers worden oranje, iedereen drinkt | `plop`, `knabbel` | ±2 s + 2,0 s | 3 |
| `oogst` | kas | de bakjes vullen zich bes voor bes (groep 5 hele bakjes), rode spetters | `pluk` per stap, `hoera` | ±2 s + 3,4 s | 3 |
| `weeg` | kas | de balans staat recht (dat ÍS het antwoord); daarna alleen `hoera`, de gast blij, wolkje "37 kilo" | `ja`, `hoera` | 0,9 + 3,4 s | 1 |
| `hekjes` | kas | een plant per tegel, kolom voor kolom, de kaart telt mee | `pluk` per kolom, `hoera` | ±2 s + 3,4 s | 3 |
| `groei` | kas | de gieter giet, de bloem groeit bij elke plens, blauwe spetters | `plop` oplopend, `hoera` | ±2 s + 3,2 s | 3 |
| `post` | postkamer | elke brief vliegt in zijn vakje (al per antwoord), aan het eind goud in alle vakjes | `brief`, `hoera` | 3,4 s | 2 |
| `nota` | postkamer | het bedrag op de grote nota doorgestreept en herschreven (het antwoord), een stempel op het lessenaartje, een toast | `ja`, `plop` | 0,6 + 2,2 s | 1 |
| `route` | postkamer | het spoor licht tegel voor tegel op, de kaart telt mee | `plop` oplopend, `hoera` | ±1,5 s + 3,0 s | 3 |
| `weegpost` | postkamer | zegel, de kar komt, het pakje gaat erop, de kar rijdt weg | `sticker`, `kar`, `plop` | ±2 s + 3,2 s | 3 |
| `was` | wasserij | niets: `hoera` en de eindkaart (het sorteren zelf is een tafereel, maar dat komt na de EERSTE vraag) | `hoera` | 3,4 s | 0 |
| `machine` | wasserij | de trommel op het bord draait en het antwoord valt eruit, bubbels, het dier blij | `bubbel`, `ja` | ±1 s + 2,4 s | 2 |
| `hoeden` | winkels | het dier draagt het gekochte stuk, goud, `tover`/`hoera`, wolkje; het GELD (waar de som over ging) is nergens te zien | `munt`, `tover`, `hoera` | 3,4 s | 2 |
| `sjaals` | winkels | idem (`WinkelSpel`) | idem | 3,4 s | 2 |
| `schoenen` | winkels | idem | idem | 3,4 s | 2 |
| `luxe` | winkels | idem | idem | 3,4 s | 2 |
| `kraam` | winkels | idem, en de 🎁-wens is vervuld | idem | 3,4 s | 2 |
| `foto` | winkels | aftellen 3-2-1, de sluiter klikt en flitst, de foto ontwikkelt, de dieren komen blij naar buiten | `tik`, `klik`, `hoera` | ±4 s + 3,5 s | 3 |
| `spiegel` | speelzaal | de laatste stip landt (elke stip al per antwoord), goud bij de ezel, het dier blij | `sticker`, `hoera` | 3,4 s | 2 |
| `wip` | speelzaal | de zak op de zitting, de plank zwaait uit tot hij RECHT hangt, hartjes | `plof`, `hup` | ±1 s + 2,2 s | 3 |
| `bouwplan` | speelzaal | het kasteel groeit blokje voor blokje (of toren voor toren), de kaart telt mee | `plop` oplopend, `hoera` | ±2 s + 3,4 s | 3 |
| `sjoel` | speelzaal | het bord toont de punten per poortje en juicht met het totaal, goud, het dier blij | `hoera` | 2,4 s | 2 |
| `koekjes` | bakkerij | de plaat de oven in, de oven gloeit, belletje, gouden koekjes, de bakker proeft | `deur`, `ding`, `knabbel`, `hoera` | 1,6 + 3,6 s | 3 |
| `recept` | bakkerij | het getal geel in het vakje (het antwoord); na 1,2 s stilte `ding`/`hoera`, fonkels, de bakker proeft | `ding`, `hoera`, `knabbel` | 1,2 + 3,4 s | 1 |
| `trommel` | bakkerij | dag na dag gaan er koekjes uit de trommel (timelapse), het dier hapt, het restgetal | `knabbel`, `ja` | ±2 s + 2,2 s | 3 |
| `band` | muziekkamer | de band speelt: notenbalk gloeit, vonken van de trom, alle dieren juichen | `hoera`, `tover` | 0,5 + 3,4 s | 3 |
| `pakje` | muziekkamer | de band speelt, het pakje gaat tik voor tik de kring rond, het dier pakt uit | `plop` per tik, `ding`, `hoera` | ±3 s + 3,6 s | 3 |
| `sterren` | dakterras | de sterren in de kijker lichten op, goud bij kijker en dier, iedereen kijkt omhoog | `ja` | 2,6 s | 3 |
| `film` | dakterras | de film speelt (drie beelden met een deuntje), de wijzers lopen de duur af, applaus | `tover`, `klok`, `hoera` | ±3 s + 1,0 s | 3 |
| `groepsfoto` | dakterras | het grote beeld zet de dieren in hun rijen, klik, goud bij de camera | `klik` | 2,6 s | 2 |
| `feesttafel` | dakterras | de tafels gaan één voor één neer, dan de krukjes, een taartje op elke tafel | `plop` oplopend, `knabbel`, `hoera` | ±3 s + 3,2 s | 3 |

**Totaal (48 spellen): 0 → 1 spel, 1 → 5, 2 → 12, 3 → 30.**

## De keuze: de acht laagste

De zes onder 2: `was` (0), `weeg`, `nota`, `kegels`, `eendjes`, `recept` (1).  Bij gelijke
stand eerst de kamers die een kind het eerst ziet (receptie, kamer1/2, keuken, tuin; daarna
de begane grond en de eerste verdieping vóór de hogere): van de 2-en staan alleen `wekker`
en `boeking` (gang, eerste verdieping) en `post` (postkamer) zo laag; `post` zet bij elk
goed antwoord al zichtbaar een brief in zijn vakje, `wekker` en `boeking` hadden alleen een
eindstand.  `meubels` (receptie) telde eerst als 2 maar het gekochte stuk komt echt in de
kamer te staan: 3.

## Wat er nu gebeurt (na deze ronde)

Regels voor elke beloning: alleen na het goede antwoord, nooit na een misser; 0,8–1,6 s en
**binnen de wachttijd die er al was** — geen enkel spel sluit later dan vroeger; elke wacht
`na()` met `actief`-controle; alles via het eigen decor of de eigen hotspots van het spel of
via `World.sfeer` (dus weg bij `stop()`); geen nieuwe tekst, tik, som, zaad of opslagveld;
met `World.levendig()` uit (testloper, rustmodus) precies als vroeger.  Geen nieuwe
geluiden en geen nieuwe deeltjessoorten nodig gehad.

| spel | de beloning | na |
|---|---|---|
| `was` | de kratten van de laatste vraag springen één voor één (groep 3 de hoogste, groep 4 "samen" allemaal, groep 5 hoogste en laagste), goud boven de stapel, een plop per krat die hoger klinkt | 2 |
| `weeg` | de gewichten op de schaal tellen zichzelf van onder naar boven: elk springt even op met een tink en goud (37 = 20 + 10 + 5 + 2), dan glanst wat er gewogen is | 3 |
| `nota` | als de stempel valt betaalt het dier de nota: munten springen van het dier op de lessenaar, de kassa rinkelt (`World.betaal`) | 2 |
| `kegels` | de gevallen kegels staan één voor één weer op, elk met een plop en een vonkje (7 kegels × 6) | 3 |
| `eendjes` | de gevangen eendjes springen in de volgorde van de som op, met hun getal mee, plop en goud | 2 |
| `recept` | terwijl het deeg bakt telt het grote bord recept voor recept op: 4 ▸ 4, 8, 12, 16 dieren en 11 ▸ 11, 22, 33, 44 scheppen | 3 |
| `wekker` | de slaper wordt wakker zoals elke ochtend (`World.sta_op`): nog even in bed, rekken naast het bed, een blij sprongetje met zijn eigen geluid | 3 |
| `boeking` | de balk groeit nacht voor nacht van de vlag tot de deur, een maantje en een plop per nacht (12 juli + 11 nachten = 23 juli) | 3 |

Gezien in de export (1024×768, en `boeking` en `recept` ook op `pixel7-land`): de frames
staan in `tmp/speel/` van de werkboom (`h_*`, `k_*`, `p_*`).

## Voor een volgende ronde

1. **De vijf kramen** (`hoeden`, `sjaals`, `schoenen`, `luxe`, `kraam`) — één wijziging in
   `games/_winkel/winkel.gd`: bij `betaal` springen de munten van het dier op de toonbank en
   rinkelt de kassa (zoals `nota`), vóór het aantrekken.  Het geld is waar de som over ging.
2. `post` — de kar rijdt leeg weg, of de brieven in de vakjes lichten in volgorde op.
3. `machine` — wat eruit komt valt in de mand voor de machine (nu alleen op het bord).
4. `sjoel` — de stenen schuiven één voor één door hun poortje terwijl het bord meetelt.
5. `spiegel`, `groepsfoto` — de dieren gaan in de wereld (niet alleen op het grote beeld)
   in hun rijen staan / het masker draait om naar het dier.

Bevinding buiten deze ronde (speeltest in de export, groep 4, dag 1): bij `weeg` kwam de
eerste kaart pas tussen 6 en 12 s na de tik op de ingang, omdat de leesvraag wacht tot de
weger bij de schaal staat; zes seconden zonder kaart is lang voor een kind.
