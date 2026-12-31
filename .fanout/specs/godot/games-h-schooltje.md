# Godot-spec — games H: Schooltje spelen (`schooltje`, muziekkamer)

2026-12-27.  Het eerste spel waarin het kind het antwoord **schrijft** in plaats van tikt (het
idee komt uit Leesspel en Baab: schrijven met je vinger).  Domein: **de tafels en deeltafels uit
het hoofd, en getallen schrijven** (welk cijfer is het tiental).  Code:
`games/schooltje/beurt.gd` (`SchooltjeBeurt`), `spel.gd`, `modellen.gd`, `bord.gd`
(`SchooltjeBord`), `test_schooltje.gd`; het schrijfvlak `ui/schrijfvlak.gd` (`UiSchrijfvlak`),
de lezer `core/schrijver.gd` (`Schrijver`, overgenomen uit Leesspel) met `core/cijfers.json`;
proeven `tests/test_schrijver.gd`, `tests/test_schrijfvlak.gd`.  Leerlijn `tafels`.

## 1. De kamer

De muziekkamer (etage 3).  Aan de LINKERWAND (x = 0) hangt een groen krijtbord in een houten
lijst: model `schooltje_bordz` op (1, 62), 18 hoog, `ver` (aan de wand: geen hindernis, geen
`mijd`, niets in `rooms.gd` aangeraakt).
- **In rust**: het bord met een krabbeltje (`definitie().rust`); de ingang `🎒 Krijtbord` hangt
  eraan.
- **In de beurt**: hetzelfde model als eigen decor, met een krijtstreep per geschreven som
  (`vol` 0..3).
- Taak `🎒 Schrijf op het krijtbord` (prio 6) zodra er een gast met een bed is.  Geen `wens`.
- De dirigent (personeel) stapt op een staande telefoon opzij (`spel_staand`).

## 2. De dieren

Het dier van de beurt is **de leerling**: hij staat voor het bord op (13, 64), in het gangetje
tussen de wand en de mat van het podium.  Bij een misser is híj sip (`Ui.misser`).

## 3. De beurt

Drie sommen per beurt ("een les"), stappen `s0`, `s1`, `s2`, `af`.

1. De leerling loopt naar het bord (`ctx.wacht_op`).  De kaart zegt
   `🎒 Schrijf het antwoord op het bord` (een rekenkaart zonder strook: `reken: true`).
2. **Het grote bord** (`kind: "eigen"`) toont de som in krijt (`6 × 7 =`, delen als `÷`) en drie
   sterretjes voor de drie sommen.  Het kind schrijft met zijn vinger, een cijfer per hokje;
   boven de hokjes staat H, T, E.
   - tablet en liggende telefoon: de hokjes staan op het bord zelf, achter of onder de som;
     de kaart blijft los (`balk: false`) zodat het bord de ruimte krijgt.
   - **staande telefoon**: de hokjes liggen als een lei in het PANEEL, onder de kaart, bij de
     duim (`Hits._eigen_veld`: een `eigen`-spot met `paneel: true`); het bord in de kamer toont de
     som met een leeg kader, en na het goede antwoord staat dat er in goud.
3. **Het vlak kijkt zelf** (er is geen klaar-knop, R1):
   - 0,45 s nadat de vinger los is: staat het antwoord er, dan is het meteen goed.
   - na 1,6 s leest het wat er staat.  Een getal met minder cijfers dan het antwoord krijgt 4 s
     (het tweede cijfer kan nog komen); een GOED begin (de 4 van 42, of eerst de 2 in het laatste
     hokje) wacht zo lang als nodig.
   - **een ander getal** (zeker gelezen): `Ui.misser` (de leerling sip, `🔄 Nog een keer`),
     `pog`/`missers + 1`; het vlak toont 1,3 s netjes wat het las en wist zichzelf.  Dezelfde som
     blijft, er komt geen hulp.
   - **een hokje dat het niet kan lezen**: dat hokje wiebelt en wist zichzelf.  NOOIT een misser
     (de lezer kan zelf fout zitten), geteld als `vaag`, geen interactie voor de Rekenwacht.
   - vergevend voor wie het goede bedoelt: wiebelig, scheef, in spiegelschrift, een 7 in het
     hokje van de tientallen, een nul ervoor.  Een ander cijfer is nooit goed; 24 is geen 42.
4. **Goed**: het antwoord staat er netjes in goud, `ja`, een ster op het bord, de krijtstreep op
   het wandbord; 1,1 s later de volgende som.
5. Na de derde: de drie sommen met hun antwoord en de krul van de juf op het bord, kaart
   `✨ Alles goed. De les is uit!`, `State.tel` één keer, `ctx.taak_klaar` (één ster voor het
   meedoen), `hoera`; na 3,6 s sluit het spel zichzelf.

## 4. De getallen

Zaad: dag, N, band en het nummer van de beurt (`beurt_nr`), zodat een tweede beurt op een dag
andere sommen heeft.

| | som 1 | som 2 | som 3 | hokjes |
|---|---|---|---|---|
| groep 4 (de vloer) | `k × N` of `N × k` (N = de gasten, minstens 2; k uit 6 7 8 9 4 3) | `a × b`, a uit 6–9, b uit 3 4 6 7 8 9 | een deeltafel `56 : 7`, nooit som 1 of 2 omgekeerd | 2 (≤ 81) |
| groep 5 | `a × b0` (`7 × 60`) | `a × 1b` (`6 × 14`) | `ab0 : a` (`420 : 7`) | 3 (≤ 810) |
| groep 3 (alleen in een proef) | `N + k` | een dubbel `k + k` | `t − k` onder de 20 | 2 |

## 5. Rekenen eerst

- **R1**: elke interactie is een geschreven antwoord — reken 3 (plus de missers), spel 0.
- **R2**: niets voor een goed antwoord; een som met een misser komt onveranderd terug na ⬅ Terug,
  een andere taak, een dierwissel, een herlaad, een nieuwe dag en een ander aantal gasten (de
  beurt houdt haar eigen dag, N, band en nummer in `ctx.data()["stand"]`).
- **R4**: een gelezen antwoord gaat door `Reken.laat_door("reken", "schooltje:schrijf")`; een goed
  antwoord roept `ctx.reken_goed()`.
- **Het dutje**: tijdens een dutje en tijdens de pauze na een misser neemt het vlak geen vinger
  aan (`mag_schrijven`).
- Er valt niets te raden: er staan geen vier getallen.

## 6. De lezer

`core/schrijver.gd` is `spel/kern/schrijver.gd` van Leesspel (GPL-3.0-or-later, de regel staat
bovenaan), met alleen de tien cijfers en twee functies erbij: `cijfer(lijnen)` (wat staat er in
een hokje, en is dat `zeker`) en `is_cijfer(teken, lijnen)`.  Gemeten met de nagemaakte
kinderhand (`tests/kinderhand.gd`): van 398 cijfers scoort 99 % onder 0,31; van 300 krabbels
telt ongeveer 3 % als een zeker cijfer.  Op het vlak: van 60 getallen van twee cijfers minstens
90 % meteen goed en hoogstens één misser; van 40 andere getallen geen enkele goedgekeurd.
**Niet gemeten: de hand van een echt kind.**  Te streng of te slap: `HOKJE_ZEKER` en
`HOKJE_LANG` in `core/schrijver.gd`, de wachttijden in `ui/schrijfvlak.gd`.

## 7. Kindtekst, letterlijk

| waar | tekst |
|---|---|
| knop | `🎒 Krijtbord` |
| briefje | `🎒 Schrijf op het krijtbord` |
| kaart | `🎒 Schrijf het antwoord op het bord` |
| slot | `✨ Alles goed. De les is uit!` |
| geen gasten | `🛏 nog geen gasten` |

Er is geen potlood in `fonts/tekens.txt`; de schooltas is er wel.
