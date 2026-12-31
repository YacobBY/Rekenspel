# Godot-spec — games I: De torenklok (`torenklok`, klokzolder)

2026-12-31.  Een van de tien hoge spellen (`docs/ontwerp/tien-kamers.md`): het kind **draait twee
wielen** (uren, minuten) naar de tijd en **trekt aan het klokkentouw**.  Domein: **analoge en
digitale tijd, en een tijdsduur erbij over het uur heen**.  Leerlijn `klok`.  Code:
`games/torenklok/beurt.gd` (`TorenklokBeurt`, puur), `spel.gd` (`extends BordSpel`), `bord.gd`
(`TorenklokBord`), `test_torenklok.gd`; de kamer `kamers/klokzolder.gd` (`KamerKlokzolder`).

## 1. De kamer

Etage 6, liftkamer, 102 × 94, wand 58, kern [-74, 78].  De binnenkant van de torenspits.
- **Achterwand**: de grote glazen wijzerplaat van binnen gezien; de wijzers lopen gewoon rechtsom
  (speelronde 2026-12-31: ze liepen andersom, in de kamer waar je klokkijken leert), het daglicht ligt met de uurstrepen op de vloer (`schilder`).  Rechts ervan de slinger.
- **Linkerwand**: drie tandwielen die in elkaar draaien, het koekoekshuisje, de lift.
- **Over de hoek** een balk met drie klokken en duiven; hun touwen lopen naar de **torenklok**
  (`klokzolder_klok`, (28, 26)): het ding waar het spel aan hangt.  `mijd` x 14..42, z 12..40.
- Boven de muren loopt het dak naar een punt; eromheen lucht, en wolken tot onder de vloer.
- Werkbank (72, 8), kist met onderdelen (88, 76).  Personeel: de klokkenmaker (konijn, groen vest
  met een gouden randje, strik, pet) bij zijn bank op (69, 23).
- `achter`: tandwielen, wijzers, slinger, klokken, één duif die heen en weer vliegt, elke twaalf tellen
  de koekoek.  Bij t = 0 staat alles stil en is het een heel plaatje.  Kamergeluid `tiktak`.

## 2. De beurt

Twee vragen, allebei soort `beeld`; het dier van de beurt staat naast het touw.
1. `🕒 Hoe laat is het op de klok?` — de wijzerplaat toont een tijd, het kind zet de wielen.
2. `🕒 Hoe laat is het 45 minuten later?` — een bordje aan de toren zegt `+ 45 minuten`, met een
   klokje waarin dat stuk van het uur gekleurd is (boven de 60: een vol klokje en een deel).  De
   wijzerplaat houdt de OUDE tijd; de wielen staan nog op die tijd, het kind telt vanaf daar.
   Soms gaat het TERUG (sinds de speelronde van 2026-12-31): `⏪ Welke tijd is 45 minuten eerder?`, in
   groep 4 alleen `⏪ Welke tijd is een half uur eerder?` en `⏪ Welke tijd is een uur eerder?`.

**De handeling.**  Elk wiel is een grip (`uur`, `min`; `los`): slepen draait het mee met de vinger, een
zwiep rolt door, loslaten valt in een rij.  Of tikken op de rij erboven / eronder (`uur_op`, `uur_af`,
`min_op`, `min_af`).  Tik op het touw of het dier, of trek het touw 24 eenheden omlaag (`touw`): alleen
dan wordt er geoordeeld.  Draaien is een rekenstap, nooit een misser.  De minuten nemen het uur NIET mee.

**Kleur in plaats van woorden**: de uurwijzer en het urenwiel zijn blauw, de minutenwijzer, het
minutenwiel en het bordje roze.  Het bordje van **eerder** is groen, wijst met een punt naar links, heeft een
min (`− 45 minuten`; groep 4 `− ½ uur`, `− 1 uur`), zijn stuk van het uur ligt links van de twaalf en een pijl loopt
terug om het klokje.  Na het goede antwoord lopen de wijzers terug en is het voorbije stuk op de plaat ook groen.

**Mis**: een doffe `klonk`, de duif kijkt met een vraagteken naar beneden, het dier is sip
(`Ui.misser`).  De wielen blijven staan waar het kind ze zette.  Geen hulp.

**Goed**: (na vraag 2 lopen eerst de wijzers door, met het voorbije stuk roze op de plaat) de klokken
slaan het uur, alle slagen in hooguit 3,2 s (een kind telt mee: elf uur is elf slagen); bij elke slag gaat het dier aan het touw omhoog; de duiven barsten
naar buiten (bij de volgende vraag landen ze weer); bij de laatste slag schiet de koekoek uit zijn deurtje; het dier blijft aan het touw
bungelen.  Slotzin `⭐ De klok loopt weer!`.

**Vrij**: het deurtje van de koekoek (`vrij_actie`, telt als `spel`).

R1: het touw is twee keer een rekentik en elke rij ook; de minste beurt heeft er zes.
R2: de wielen staan in `eigen` ({u, m}) en komen terug zoals ze stonden.

## 3. De getallen (`TorenklokBeurt`)

| | band 4 (eind groep 4) | band 5 |
|---|---|---|
| wielen | 1..12 en 00 15 30 45 | 0..23 en 00, 05 .. 55 |
| tijd | uur `1 + (3N + dag + 5nr) mod 12`; kwartier uit een ring van zeven met één heel uur | uur uit 20 uren, minuten 5..55 |
| later | 15, 30, 45, af en toe 75 (een op de zes) | 20..95 per 5, nooit 60, altijd over het uur |
| eerder | ongeveer een op de vijf beurten: een half uur of een uur, niets anders | een op de drie beurten (`(N + dag + nr) mod 3 = 1`): 20..95 per 5, nooit 60, altijd terug over het uur |
| begin van de wielen | uur 2..5 ernaast, minuten ook | uur 5..7 ernaast, minuten ook |

- Nooit twee keer achter elkaar een heel uur (volgende beurt of volgende dag); in band 4 minstens om
  de beurt over het uur heen; de goede stand is altijd minstens twee rijen draaien ver.  Bij `een uur eerder`
  zou het één tik zijn: daar staan de wielen bij vraag 2 weer ergens anders (het uur twee, de minuten één rij verder).
- **Zon of maan** (band 5): zon = 7:00 t/m 18:59.  De uren 6, 7, 18 en 19 komen in vraag 1 niet voor: daar
  zouden zon en maan allebei kunnen.  Het urenwiel begint even ver van 3 als van 15, dus het begin
  verraadt het dagdeel niet.
- Middernacht mag: 23:50 + 80 → 1:10.  Twaalf uur is in band 4 `12:00`, in band 5 `0:..` of `12:..`.
- Fouten die je hier ziet: het uur zoals je het zegt (kwart voor vier → 4:45), de wijzers verwisseld, 3:20
  in plaats van 15:20, het uur niet mee omhoog bij de minuten.

## 4. Het plaatje

`TorenklokBord.plan(maat)` legt alles uit de maat: staand een toren met een strook lucht ernaast,
liggend een toren met het scherm en het touw ernaast.  Een rij van een wiel is nooit lager dan 45.
- Na het goede antwoord groeit de kaart (staand): het plan bevriest dan, de voet van het plaatje schuift
  onder de kaart; het dier hangt zo hoog dat het in beeld blijft.
- Liggend zweeft de kaart in de strook die het plaatje vrijlaat (`_kaart_plek` als `rechthoek` van
  de kaartspot): anders hing hij over de klokken.  Na het goede antwoord groeit hij en ligt hij over de
  onderste rij van de wielen; het plaatje zelf verspringt niet.
- Een telefoon in een browsertab op zijn kant (plaatje smaller dan 560): het scherm wordt 152 breed, zodat het bordje
  zijn 68 houdt (het was daar een onleesbaar streepje).
- Aan het eind op een liggende telefoon (de kaart neemt een kolom) valt het scherm weg: toren en dier.
- Rustmodus: niets zwaait of vliegt; de stand, de geluiden en de tijden blijven.

## 5. Besloten / open

- Besloten: de wielen beginnen bij vraag 2 op de oude tijd (niet op een willekeurige), behalve bij `een uur eerder`.
- Besloten: na een misser komt er geen getal in beeld, ook niet wat het kind zette als "fout".
- Open: nooit door een kind gespeeld; of 6..12 tikken op het urenwiel in band 5 veel is voor wie niet veegt.
- Open: de duur in het klokje boven de 60 minuten (vol + deel) laat zien dat het een uur en een stuk is.
