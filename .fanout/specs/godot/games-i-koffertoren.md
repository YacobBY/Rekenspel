# Godot-spec — games I: De koffertoren (`koffertoren`, kelder)

2026-12-31, een van de tien hoge spellen (`docs/ontwerp/tien-kamers.md`, sectie `kelder`).  Domein:
**plus-min — aanvullen en handig combineren**: groep 4 tot 100 over het tiental, groep 5 drie
getallen tot 350.  Code: `games/koffertoren/beurt.gd` (`KoffertorenBeurt`, de sommen, puur),
`bord.gd` (`KoffertorenBord`, het plaatje en zijn drie filmpjes), `spel.gd` (`BordSpel`),
`test_koffertoren.gd`.  De kamer: `kamers/kelder.gd` (`KamerKelder`).

## 1. De kamer

Kelder (etage −1, w 104 × d 94, wand 54, kern −76..80; deuren naar de wasserij op `z` 52 en het
badhuis op `x` 53).  Een geheime kelder vol kleur: bakstenen gewelven in donkere rots.
- **Achterwand** (van de hoek naar rechts): de goederenlift `kelder_lift` (35, 10) — hoger dan elk
  dier, met een koffertoren erin; daaraan hangt het spel —, zijn schacht door de rots omhoog naar
  warm licht, de deur, `kelder_stapel` tot aan het plafond (vrij van de deur: op een telefoon staat
  de helft ervan in beeld).
- **Linkerwand**: een bord met vergeten labels boven de bagageband.  De rand (`kelder_band`) is een model (obstakel, sorteert met de
  gasten), het rubber is geverfd (`schilder`), de koffers rijden in de levende achtergrond
  (`achter`): uit het ene luik, rond, het andere in; één op de zes is een badeend op een hoedendoos.
- **Vloer**: de messing bagagewagen (90, 50), een open hutkoffer vol verkleedkleren (26, 86), de
  krat met gevonden voorwerpen (60, 83).  `mijd`: de band en de plek voor de lift.
- **De rots** boven de muren (`lucht` + `schilder`): een dinosaurus, een schatkist, edelstenen,
  wortels, en een mol met een lamp op zijn helm die uit zijn gang kijkt.
- **Leven** (`achter`, bij t = 0 een goed stilstaand plaatje): de band, wapperende flappen, twee
  slingerende lampen, een label, het contragewicht, de mol, een glinstering.
- **Personeel**: `p_sjouwer`, een grijs varken met pet en leren schort bij de band, zijn
  steekwagen naast hem; opzij zolang het spel loopt.

## 2. De beurt

Eén vraag, in het plaatje (`soort: beeld`): `🧳 Welke koffers maken de lift vol?`
1. Het plaatje is de open lift van voren: een rode streep bovenin, ernaast een pijl van de vloer tot
   de streep met een bordje `85 cm`.  Op de band aan de voet vijf koffers, **elk zo hoog als zijn
   getal** op dezelfde schaal als de lift, met een label.
2. Tik op een koffer → hij springt op de stapel.  Tik erop in de lift → hij springt terug
   (telt als spelen; elke koffer eruit ging er eerst in, dus R1 blijft).
3. Nergens een totaal of een rest.
4. **Vol** (`raak`): het hek schuift dicht, het dier springt op het dak, de lift rijdt door de rots
   omhoog (de mol zwaait), in de hal duwt de piccolo de bagagewagen erbij, de toren springt er koffer
   voor koffer op en het dier er bovenop.  4,7 s, één klok (`film_rit`); na ⬅ of herladen begint de
   rit opnieuw.  Slotkaart `De lift zat precies vol!`.
5. **Mis**: `hoog` = de koffer steekt over de streep, bonkt tegen het dak; `laag` = niets op de band
   past nog in het gat, het hek wil dicht, rammelt, springt open.  In beide gevallen glijdt alles
   wat het kind erin zette terug, het dier is sip (`Ui.misser`), dezelfde vraag blijft.  Nooit een
   getal erbij.
Een halve stapel staat in de opslag (`eigen.erin`) en is er na ⬅ of herladen nog.

## 3. De sommen

|  | lift | erin | past |
|---|---|---|---|
| groep 4 | `55 + 5·N + ((dag + 2·nr) mod 5)` = 60…99 cm | één koffer | precies 2 van de 5, over het tiental: 85 − 40 = 45 = 27 + 18 |
| groep 5 | `150 + 20·N + 10·((dag + 2·nr) mod 5)` = 170…350 cm | leeg | precies 3 van de 5: 240 = 85 + 65 + 90; twee eindigen op een 5 |

Afleiders groep 4: beide koffers één ernaast (28 en 19, of 26 en 17) en één van de twee plus of min
tien (het vergeten tiental: 37, of 17; altijd plus tien maakte de grootste koffer 9 van de 10 keer een
afleider, en dan is "nooit de grootste" een truc — speelronde 2026-12-31); groep 5: één ± 10 en één ± 5.  De maker bewijst per beurt dat van alle
31 deelverzamelingen **precies één** past en dat er een stel is dat er net naast zit (1 cm / 5 of
10 cm).  Eén centimeter is hooguit 3,1 eenheden (4,4 op een
liggende tablet): het oog kiest tussen groot en klein, de laatste stap
moet je uitrekenen.  De kleur van een koffer hoort bij zijn plek op de band en de dag, nooit bij
het getal.

## 4. Beslist

- Zodra er niets meer past is het een misser, ook na één koffer (zo staat het in het ontwerp).
- De volgorde van stapelen telt niet (`sleutel` sorteert).
- De tweede zin van het ontwerp (`De lift is 85 cm hoog.`) staat als bordje in het plaatje, niet op de kaart:
  `BordSpel` heeft één zin en het bordje staat bij wat het meet.
- Groep 5 krijgt dezelfde zin als groep 4: dat het er drie zijn moet het kind zelf ontdekken.
- Rustmodus: geen rit; het hek dicht, dan staan ze boven.  Een verkeerde stapel staat 1 s stil.

- Staand volgt de camera aan het eind de toren naar het midden; het plaatje wordt bij de ✓-kaart
  korter maar verspringt niet (`_m` bewaart de maten van de vraag).

## 5. Open

- "Tik op de band: er rijdt een koffer langs" (vrij spelen in de kamer) is niet gebouwd: een kamerbestand
  kan geen knop maken, en in het plaatje zou het naast vijf koffers alleen maar misgetikt worden.
- Na een dutje blijven dezelfde vijf koffers liggen: `BordSpel` ververst een vraag in het plaatje niet.
- Niet door een kind gespeeld.
