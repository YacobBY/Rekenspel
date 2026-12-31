# Godot-spec — games I: Wie stapt uit? (`uitstap`, liftkamer)

2026-12-31, een van de tien hoge spellen (`docs/ontwerp/tien-kamers.md`).  Domein: **getalbegrip —
getallen vergelijken en ordenen** (tot 100; tot 1000 met een nul), met optellen, aftrekken en de
tafels erin.  Code: `games/uitstap/beurt.gd` (`UitstapBeurt`, de som, puur), `bord.gd`
(`UitstapBord`, het plaatje), `spel.gd` (`BordSpel`), `test_uitstap.gd`; de kamer
`kamers/liftkamer.gd` (`KamerLiftkamer`).

## 1. De kamer

De liftkamer (etage −2, de liftkamer van die laag; deur naar het aquarium).  Stalen wanden in petrol,
messing ervoor, donkere rots eromheen met een bot en een schelp erin.
- `liftkamer_cabine` (25, 18): een oude rode liftcabine met een loper.  **Hieraan hangt het spel.**
- De liftopening zit in de linkerwand op z 40 (tot de speelronde van 2026-12-31 op 26, pal achter de cabine: het bord "Lift" hing tegen de kooi van
  het spel, en wie de lift wilde tikte het spel).  Ertussen de koperen pijpen; bord en kooi staan op een S23 ongeveer 30 eenheden uit elkaar.
- `liftkamer_lier` (14, 70): de lier onder de glazen koker; `liftkamer_pijpen`, `_werkbank`, `_wiel`, `_vaten`.
- Achtergrond (`achter`): een glazen koker aan de linkerwand die door het plafond verder gaat, met een
  klein cabinetje dat stijgt terwijl het contragewicht zakt (20 s); drie tandwielen die elkaar draaien
  (14, 8 en 6 tanden, straal in dezelfde verhouding); de kabel van de cabine, de schacht met verlichte
  verdiepingen, een schakelkast met lampjes.  Bij t = 0 staat alles stil en is het een heel plaatje.
- Personeel: de monteur (`p_monteur`, een bruine vos: blauw pak, gele pet, een steeksleutel zo groot als hijzelf).

## 2. De beurt

Het plaatje is een doorsnede van de liftschacht.  De cabine staat stil in beeld, de schacht schuift
erlangs.  In de cabine vier dieren naast elkaar, elk in zijn eigen kolom (het tikdoel, ≥ 80 breed op een
S23) boven zijn kaartje aan het hek.  Erboven de volgende verdieping: deuren dicht, plaatje donker.

1. `🛗 Wie heeft het laagste getal?` — het kind **tikt het dier aan** (`beeld`, `goed` = het getal).
2. Goed: de lift rijdt omhoog (de monteur komt op het contragewicht naar beneden), het kaartje vliegt naar
   het plaatje en wordt daar het getal, de deur gaat open, het dier springt zijn kamer in.
3. Nog eens met drie, nog eens met twee dieren (`Wie heeft nu het laagste getal?`).  Het laatste dier stapt vanzelf uit.
4. Slot: het hele hotel in een keer, vier deuren met hun getal **van laag naar hoog**; de lege cabine valt erlangs, veert op en de
   monteur kijkt uit het luik.  Op een liggend scherm staan de deuren als een trap.

3 rekentikken, 0 andere.  Vrij: de bel op het dak (`uitstap_bel`, telt als spelen).

**Mis:** de lift blijft staan; het aangetikte dier springt, stoot zijn kop tegen het dak en is sip
(1 s).  Dezelfde dieren, dezelfde plekken.  Er is niets te zien over wie het wel was: de
plaatjes boven de deuren blijven donker tot het dier er staat (`UitstapBord.brandt`, getest).

Tussen twee verdiepingen woont een muis in een holletje in de rots; je ziet hem alleen als de lift bij een deur
staat, en hij juicht mee.  Alleen voor de lol.

## 3. De getallen (`UitstapBeurt.maak(n, band, dag, nr)`)

Vier verschillende waarden: een **paar dat op elkaar lijkt** en twee sommen die er dichtbij uitkomen.

| | groep 4 (band 4) | groep 5 (band 5) |
|---|---|---|
| paar | `tu` en `ut`: t = 3 + (N + dag + 2·nr) mod 5, u = t + 1 of 2 → `57`, `75` | `h0d` en `hd0`: h = 2 + (N + dag + 3·nr) mod 7 → `305`, `350` |
| plus | over het tiental: `48 + 18` | over het honderdtal: `270 + 40` |
| min | over het tiental: `81 − 9` (begint groot, eindigt klein) | `400 − 70` |
| keer | tafels 3 … 9: `8 × 9` | `6 × 60` |

Welke SOORT het laagste is rouleert (getal, plus, min, keer), en in de helft van die beurten liggen beide
sommen onder het paar; anders zou de tweede vraag bijna altijd het gewone getal zijn.  Zo is geen soort
kaartje het tikken waard zonder uitrekenen.  Eén som ligt vlak naast het laagste getal van het paar.  De
dieren staan nooit al op volgorde.  Test: N 1…8 × 60 dagen × 3 beurten × beide groepen: één laagste, elk
kaartje klopt, elke plek 1/n × 0,7 … 1,35 van de keren goed, geen soort vaker dan 55 % (per vraag).

## 4. Wie er in de lift staat

Het dier van de beurt en andere gasten (elke dag een andere rij); met minder dan vier gasten vullen
piccolo's aan (`personeel`-dieren in het pak `piccolo`).  Wat er achter de deuren is (bed, bad, feest,
ballenbak, taart, oerwoud) komt uit de som van de dag; het is alleen voor de lol.

## 5. Besloten

- Eén zin op de kaart in plaats van de twee uit het ontwerp (`Wie stapt nu uit?` + `Het laagste getal gaat
  eerst.`): een beeldvraag van `BordSpel` heeft één regel en "Wie heeft het laagste getal?" zegt alles.
- Bij een misser stoot het dier zijn kop tegen het dak in plaats van naar de dichte deur te lopen: die
  deur is een verdieping hoger.
- Band 4 met u − t ≤ 2 (het ontwerp liet dat open): anders ligt het hoogste getal zo ver weg dat het niet meetelt.
- Op een liggend scherm ligt de kaart onder het plaatje, zoals bij elk hoog spel (`BordSpel._kaart_plek`).  De eigen `bord_vrij`
  van dit spel (kaart erboven) is weg (speelronde 2026-12-31): de kaart lag daardoor over de kaartjes met de getallen.

## 6. Open

- Niet geprobeerd met een kind of op een echte telefoon.
- Raden: 1/4, 1/3, 1/2; daartegen is alleen het dutje.
