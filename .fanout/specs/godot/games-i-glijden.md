# Godot-spec — games I: Glijden maar! (`glijden`, glijbaan)

2026-12-31.  Een van de tien hoge spellen (ontwerp `docs/ontwerp/tien-kamers.md`).  Domein:
**getalbegrip — de tekens < en >, vergelijken, schattend rekenen**; leerlijn `getallenlijn`.
Code: `kamers/glijbaan.gd` (`KamerGlijbaan`), `games/glijden/beurt.gd` (`GlijdenBeurt`, de getallen),
`baan.gd` (`GlijdenBaan`, waar alles ligt en hoe een rit gaat), `bord.gd` (`GlijdenBord`, wat
stilstaat), `film.gd` (`GlijdenFilm`, wat beweegt), `spel.gd` (op `BordSpel`), `test_glijden.gd`.

## 1. De kamer

Etage 5, liftkamer, buiten onder een eigen lucht: een houten dek op palen in de wolken.  Oogtrekker is
de toren met zijn gestreepte tent en de open glijbaan naar het bad (`glijbaan_toren`, 58 hoog); twee
dichte buizen gaan over de achterranden het niets in.  Links hangt een reuze-emmer aan een galg: hij
loopt vol onder een kraantje, trilt, en kiept elke 15 s om boven het bad.  In het bad drijft een
reuzebadeend.  Verder een stapel zwembanden, een parasol met een ligstoel, een palm, natte pootafdrukken
van de lift naar de ladder; het lifthuis is een strandhuisje.
- De toren is decor (het spel hangt eraan, hij is de tegel); buizen, emmer, eend, golfjes, zon en
  wolken komen uit `achter` en liggen dus achter elk model.  De buis laat weg wat het dek zou verbergen.
- Personeel: `p_glijwacht` Flo, een flamingo (gans in de vacht `gans_flamingo`, pak `glijwacht`:
  turquoise jas, fluitje, rode pet).

## 2. De beurt

1. Het dier van de beurt staat boven op de toren.  De baan splitst twee keer; bij elke splitsing staan
   twee bordjes (`< 45` naar links, `> 45` naar rechts; verderop `< 65`, `> 65`).  Onderaan drie
   opblaasbaden; in één wacht een vriend ("Hier!").
2. Kaart: `🛟 Welke band glijdt naar Boef?`  In de bak drie zwembanden met een getal of een som.  Ze zien
   er alle drie hetzelfde uit: alleen wat erop staat telt.
3. **Het kind tikt een band aan.**  De band vliegt over zijn kop, hij glijdt; bij elke poort staat hij
   even stil, de klep zwaait om, en verder.  Pas in het water valt het oordeel, voor goed en mis even
   laat: de rit verklapt niets vooraf en noemt nooit een waarde.
4. **Mis**: hij zit alleen in het verkeerde bad, sip, klimt druipend de ladder op; de band ligt weer op
   zijn plek; dezelfde drie banden (R2).  Weggaan midden in een verkeerde rit telt als de misser die het
   was (`stop()`).
5. **Goed**: zijn plons gooit de vriend de lucht in (één of twee keer over de kop), hartjes; er komt een
   streep water bij in de reuze-emmer boven rechts.  Dan klimt hij omhoog, de vriend duikt onder en komt
   in een ander bad boven (een andere gast als die er is), drie nieuwe banden vallen in de bak.
6. Na de derde: de emmer is vol en kiept — een muur van water met badeendjes over iedereen; het laatste
   beeld heeft op elke kop een badeend.  Kaart `⭐ Iedereen is kletsnat!`, één ster.
7. Vrij: tik op de emmer en er kijkt een eendje uit (kwaak).  Telt als spelen, hoogstens twee keer per
   beurt (R1: drie banden tegen twee keer emmer; de tik telt nooit als antwoord).

## 3. De getallen (`GlijdenBeurt.maak(n, band, dag, nr)`, puur)

Twee poorten g1 < g2 voor de hele beurt; per ronde drie banden, **precies één per bad**, dus precies één
glijdt naar de vriend.  Geen getal is gelijk aan een poort.  Elke ronde heeft één keersom, één plus of
min en één kaal getal; over de drie rondes is elke soort één keer de goede, en zit de vriend één keer in
elk bad.  De plek van de goede band is geloot (28–39 % per plek over alle beurten).

| | groep 4 (band 4) | groep 5 (band 5) |
|---|---|---|
| g1 | 35 + 5·((N + 2·dag + nr) mod 5) → 35..55 | 200 + 50·(…) → 200..400 |
| g2 | g1 + 15, 20 of 25 | g1 + 250, 300 of 350 (≤ 700) |
| bordje | het getal | soms de som zelf op poort 1: `< 6 × 50` |
| keer | alle tafels t/m 10 × 10 | `4 × 70` |
| plus/min | over het tiental, ≤ 100: `38 + 19`, `100 − 54` | over het honderdtal: `380 + 150`, `1000 − 420` |
| getal | twee cijfers | drie cijfers, vaak met een nul: `605` |

**Valstrik**: waar het kan is een verkeerde band er een waarvan de bekende fout wél naar de vriend leidt
(het tiental vergeten, de tafel ernaast, de cijfers omgedraaid) — in minstens 60 % van de vragen.

## 4. Besloten

- Het oordeel aan het EIND van de rit (de basis oordeelt bij de tik): `op_keus` geeft `null`, `_rijd`
  speelt de rit en roept dan `_oordeel`.  De rit telt niet als denktijd (`Ui.OPEN_META` schuift op).
- De vrienden staan in de opgeslagen beurt (`stand.vrienden`), zodat de zin gelijk blijft na herladen of
  als een gast naar huis is.  Krijgt een vriend zelf de beurt, dan wacht er iemand anders.  Met minder
  dan drie andere gasten doet Flo mee.
- Alle banden rood-wit, de baden geel, paars en groen: een kleur op de band zou "geel bij geel" vragen.
- Rustmodus: een rit is zijn haltes (poort, poort, water), geen spetters en geen salto.
- Het plaatje houdt de hele beurt zijn maat (`GlijdenBord.grond`, `bord_vrij`): na een goed antwoord groeit
  de kaart met zijn ✓ en bedekt alleen de voet (de lege bak); de baan springt niet op het moment dat hij
  landt.  De slotkaart staat om die reden ook aan de voet van het paneel.
- Vorm: staand (ook de staande tablet) liggen de banden onderaan; liggend in een kolom rechts, met de
  toren links van de zwevende kaart.  Alles komt uit de maat van het plaatje.
- Op de band staat onderweg de som mee, rechtop: bij de poort leest het plaatje als `100 − 29 > 55`.  Het
  bordje waar hij langs gaat licht op, ook bij een verkeerde band — zíjn weg, nooit de goede.

## 5. Open

- Door geen kind gespeeld, en alleen in Chromium gezien.
- De gok is 1 op 3 (dan 1 op 2): daar is het dutje voor.  Drie banden tellen als een strook van drie
  (`KEUZES_META`): hij gaat liggen bij de TWEEDE misser, als alleen de goede nog over is.
- `38 + 19` en `80 − 49` vragen meer rekentijd dan één kaart; drie rondes is ongeveer een minuut plus het
  denken.  Is dat te lang, dan is twee rondes één regel in `beurt.gd` (en de emmer in `film.gd`).
