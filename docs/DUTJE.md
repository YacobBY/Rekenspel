# Het dutje — tegen gokken

Gebouwd op 2026-11-19 op verzoek van de eigenaar: *"Ook wil ik dat je … een mechanisme
verzint tegen gokken. Iets als 'als een gebruiker te vaak fout drukt gaat het dier slapen'
misschien."*

## Het probleem

Een fout antwoord kost al een moment: het dier is sip, de strook gaat 1,2 s op slot, de
vraag blijft staan en er komt nooit hulp. Toch kan een kind gewoon de vier knoppen één voor
één aftikken tot er één goed is. Dat kost hooguit drie korte sipmomenten, en daarna komen er
gewoon sterren en munten. Snel aftikken is dus goedkoop.

## De regel

Elk dier houdt bij hoe moe het van het gokken wordt (de *meter*, `ui/dutje.gd`):

| wat er gebeurt | de meter |
|---|---|
| een fout antwoord | **+1** |
| een **snel** fout antwoord: binnen **1,5 s** nadat de strook openging (de kaart verscheen, of de vorige mispauze of het vorige dutje voorbij was) | **+2** |
| een goed antwoord (ook een snel goed antwoord: snel weten is prima) | **−2**, nooit onder 0 |

- Vanaf **3** zegt het wolkje bij een fout niet meer `🔄 Nog een keer` maar
  **`🥱 Rustig denken, niet gokken`**. Dat is de waarschuwing.
- Het dier **valt in slaap** zodra de meter op **4** staat, **of** bij de **derde misser op
  dezelfde vraag**. Dan heeft het kind alle foute antwoorden geprobeerd en is alleen het goede
  nog over. Bij een strook van drie gebeurt dat al bij de tweede misser, nooit bij de eerste.
  Zo levert alles aftikken altijd een dutje op, hoe langzaam ook. Het dier gaat liggen met de
  ogen dicht, er klinkt een slaapliedje (`Snd.avond`) en naast het dier staat
  **`💤 Boef doet even een dutje`**. Dat is neutraal: het verwijt het kind niets (onderzoek
  §3.3). De waarschuwing ervoor vertelt al wat er beter kan.
  - Elke rekenstrook in beeld gaat **8 s** op slot.
  - Elke reken-tik of -sleep doet niets; de knop schudt even. Dit geldt ook voor de
    koekjes, de munten en de bakjes.
  - Gewone tikken (een deur, de kamerbalk, ⬅ Terug) werken gewoon.
- Daarna wordt het dier wakker. De strook gaat open en het vak is leeg. **Dezelfde vraag**
  staat er weer, met hetzelfde goede antwoord en **drie nieuwe foute keuzes** (eigenaar,
  2026-11-19: "1 na dutje"). Zo helpt het niet om te onthouden welke drie al fout waren. De
  meter begint weer bij 0.
  - De nieuwe strook blijft dezelfde na ⬅ Terug, een ander kaartje of herladen: het bestand
    onthoudt het dutje van die vraag en welke getallen hij al liet zien.
  - Pas na een goed antwoord (of als de kaart is afgevinkt) krijgt die vraag de volgende keer
    weer zijn eigen strook.
  - Een spel met eigen keuzes (geen getallenstrook) doet mee als het `dutje_keuzes` meegeeft;
    anders blijven daar dezelfde keuzes staan.
- Valt het dier binnen **10 minuten** na het vorige dutje opnieuw in slaap, dan duurt het
  dutje **12 s**, de keer daarna **16 s** (langer wordt het niet). Na tien rustige minuten
  is het weer 8 s.

## Wat dit betekent

- **Een eerlijke vergissing kost niets.** Eén keer rustig fout (+1) en dan goed (−2): de
  meter staat weer op 0. Tien vragen achter elkaar met elk één vergissing: het dier slaapt
  nooit (`test_een_eerlijke_fout_kost_geen_dutje`).
- **Snel aftikken kost tijd.** Twee snelle missers maken 4: na een of twee vragen slaapt het
  dier al. Wie bij elke vraag de knoppen blijft aftikken, wacht 8, 12 en dan 16 s.
- **Langzaam alles aftikken** kost bij de derde misser op die vraag ook een dutje
  (`test_alles_aftikken_kost_een_dutje`). Twee langzame missers en dan goed kosten niets.
- **Niets wordt afgepakt.** Geen ster, geen munt, geen voortgang. Er is geen rood kruis en
  geen boos dier: het dier is gewoon moe. Het dutje is alleen tijd, net als het wegsturen in
  de winkels.
- **Herladen helpt niet.** De meter en het dutje staan in een eigen bestand
  (`user://dierenhotel-dutje.json`), buiten de drie hotels, net als de rekenwacht. Herladen,
  een ander hotel of een nieuw hotel laat het dier dus doorslapen. Ook een andere taakkaart
  of ⬅ Terug helpt niet: elke rekenkaart die tijdens het dutje opkomt, slaapt mee.

## Waar het onderzoek op stoelt

`docs/SPELLEN-ONDERZOEK-2026-11.md` §3 legt uit wat andere apps doen en wat bij kinderen van
6–9 jaar averechts werkt (een boos personage, levens, lange blokkades). Het dutje volgt die
lijn: snel én fout is het signaal, de tijdkost is klein en voorspelbaar, het dier blijft rustig
en verwijt niets, en er is geen gat om omheen te komen.

**Afwijkingen van het voorstel in het onderzoek, bewust gekozen:**
- Een **meter over vragen heen** naast de telling per vraag. Wie bij elke vraag één of twee
  keer snel gokt, valt zo ook in slaap.
- **8, 12 en 16 s** in plaats van 8 s, 15 s en daarna het spel sluiten. Het sluiten zou met
  R2 en de spelbalk botsen.
- **Na het dutje drie nieuwe foute keuzes**, zoals het onderzoek aanraadt. De eigenaar koos
  dit op 2026-11-19. Het is een uitzondering op de letter van R2 (dezelfde vier keuzes), niet
  op het doel ervan: de vraag wordt niet makkelijker, er valt niets over te slaan en er komt
  geen hulp.

## De winkels

De winkels houden hun eigen, strengere regel: bij een fout bedrag moet het dier de winkel
uit en sluit het spel. Die missers tellen niet mee voor de meter.

## Bijstellen

Alle getallen staan bovenaan `godot/dierenhotel/ui/dutje.gd`:

```
SNEL_S    = 1.5      wat telt als "snel" (s)
PUNT      = 1.0      een misser
PUNT_SNEL = 2.0      een snelle misser
GOED_AF   = 2.0      wat een goed antwoord eraf haalt
WAARSCHUW = 3.0      vanaf hier gaapt het wolkje
DREMPEL   = 4.0      hier valt het dier in slaap
VRAAG_MAX = 3        ... of bij zoveel missers op één vraag (strook van 3: 2; nooit minder dan 2)
SLAAP_S   = [8, 12, 16]   de duur van het eerste, tweede en derde dutje (s)
REEKS_S   = 600      binnen deze tijd telt een dutje als "nog een" (s)
```

De zinnen staan in `ui/teksten.gd` (`DUTJE_*`). Het staat aan in het spel. In de tests staat
het uit, behalve in `tests/test_dutje.gd`. Anders zouden tests die expres snel fout tikken in
slaap vallen.

## Voor de speel- en proefgereedschappen

`[probe] dutje aan s=<seconden> kaart=<id>` als het dier in slaap valt, en
`[probe] dutje uit` als het wakker wordt. Wie met `tools/speel.js` expres snel fout tikt,
ziet het dier dus in slaap vallen.
