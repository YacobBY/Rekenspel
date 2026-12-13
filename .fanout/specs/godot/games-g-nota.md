# Godot-spec — games G: Stip en de nota (`nota`, postkamer)

Geschreven 2026-12-11 (golf3).  Bron: MINIGAMES-RESEARCH.md §1 #11 "Stip controleert de nota",
getallen opgetrokken naar band 4/5.  Regels: games-b.md §0, HOTEL.md §9, AGENTS.md §1/§5 — elk getal
op de nota, één tik op een strook van vier, een misser = het sippe dier + `🔄 Nog een keer`
(`Ui.misser`) en dezelfde vraag, geen hulp, één ster voor meedoen.  `core/sommen.gd` bevroren: de som
staat in `games/nota/beurt.gd` (`NotaBeurt`, puur, vast zaad).  Vorm: `foto`/`snoeppot`.

**Domein.**  Het kind **zoekt en herstelt** een vergissing van een ander: eerst *welke* regel, dan *wat*.

## 1. De plek

- **Kamer:** de postkamer (etage 0).  Stips **lessenaar** rechtsvoor (x 62 … 80, z 56 … 72,
  geclaimd in `tmp/golf3/plekken.md`), los van de sorteerkast (z 0 … 14), de stempelbalie (x 0 …
  16) en de postkar (30 … 52 × 37 … 51), en van zak en plant rechts.
- **Rustspul** `rust_no_lessenaar` (een lessenaar met een nota op een klembord) zolang er niet
  gespeeld wordt en er minstens één gast is (`unlock: N ≥ 1`); de ingang `🧾 Nota` hangt eraan;
  takenbriefje `🧾 Controleer de nota` (prio 6).
- **Stip** is in deze versie de lessenaar zelf (klembord met de nota, de stempel ernaast; na de
  laatste goede tik een groene stempel op de nota, `params.af`) — nog geen eigen konijntje (open,
  §6).  Het **dier van de beurt** (de gast die betaalt) staat voor de lessenaar (64, 78); dat dier
  is sip bij een misser (`Ui.misser`), zoals in elk spel.  *Alternatief (niet gekozen):* Stip als
  echte gast — maar een gast kan weg zijn of slapen.

## 2. De beurt (`spel.gd`, `beurt.gd`, het grote beeld)

1. Het dier van de beurt loopt naar de lessenaar (`ctx.wacht_op`).
2. De nota komt **groot** in beeld (`kind: "eigen"`, vast, geen knop): drie regels, elk
   pictogram + som + bedrag, zoals Stip ze schreef: `🛏 4 × €7 = €28` (bedden: N gasten × de
   prijs), `🍪 €54 + €36 = €90` (koekjes), `🎁 €70 − €23 = €57` (een cadeautje met korting).
   Geen woorden.  In groep 5 eronder een lege **totaalregel** `🧾 … = __`.
3. **Kaart 1** `👀 Welke regel klopt niet?` (`reken: true`, eigen keuzes, vaste volgorde):
   `🛏 €28` · `🍪 €90` · `🎁 €57` · `👍 Alles klopt`.  Ongeveer één beurt op vier klopt alles.
4. **Kaart 2** (alleen als er een regel fout was) `💶 Wat moet er staan?`, de som met het hokje
   `€70 − €23 = __`, een strook van vier eigen bedragen (klein → groot): het goede, en drie
   klassieke vergissingen — **nooit** het foute bedrag van de nota (dat weet het kind al).
5. **Kaart 3** (groep 5) `🧾 Hoeveel is het samen?`, `€56 + €70 + €43 = __` over de drie GOEDE
   bedragen, strook van vier.
6. **Fout** (elke kaart): `Ui.misser` (het dier sip, `🔄 Nog een keer`, de strook even dicht; het
   dutje telt mee), `missers + 1`; **niets** op de nota wordt aangewezen of gekleurd, dezelfde vraag
   met dezelfde vier keuzes in dezelfde volgorde.
7. **Goed** (elke kaart): `ctx.reken_goed()` één keer, `ja`.  Pas dan verandert de nota: kaart 1 →
   een vergrootglas-kader om de foute regel (of ✔ bij alle drie); kaart 2 → Stip streept het foute
   bedrag door en schrijft het goede erbij; kaart 3 → het totaal komt in de regel.  Na de laatste:
   Stip zet een stempel `✔`, de gast betaalt (munten in de kassa, `Econ`), `ctx.state.tel(missers
   == 0, ms)`, `ctx.taak_klaar` (één ster), het spel sluit vanzelf.

**R1:** alle tikken zijn rekentikken, spel 0 (lopen, stempelen, betalen en sluiten gaan vanzelf).
Groep 4: reken 2 (of 1 als alles klopt); groep 5: reken 3 (of 2).  Bewezen met de echte
`Reken.beurt()` per groep, kleine en grote N (`test_rekenaandeel`).

**R2:** `ctx.data()` bewaart `stand = {gast, dag, n, band, nr, stap: kies|herstel|totaal|af,
missers, ster, dutje}`; de nota komt uit `NotaBeurt.maak(n, band, dag, nr)`.  Een vraag met een
misser komt onveranderd terug na ⬅ Terug, herladen, `Hotel.morgen()`, een andere groep of N.
Vóór het goede antwoord: geen ster, geen munt, geen stempel, geen doorgestreept bedrag.

## 3. De som (`beurt.gd`)

Drie regels, altijd in deze volgorde, de keer-regel volgt de schaalregel (N gasten × een bed):

| groep | 🛏 keer | 🍪 plus | 🎁 min | totaal |
|---|---|---|---|---|
| 3 (vloer) | `€5 + €5 + €5` (a = N in 2 … 3 — vier termen breken de 8-woordenregel, p 2 … 5, ≤ 20) | `€3 + €2` (≤ 20) | `€20 − €7` (van 10/20) | — |
| 4 | `4 × €7 = €28` (a = N in 2 … 8, p 3 … 9) | `€54 + €36 = €90` (over het tiental, ≤ 99) | `€70 − €23 = €47` (van 30 … 90, lenen) | — |
| 5 | `7 × €8 = €56` (a = N in 3 … 8 — één bed per gast, review golf3; p 6 … 9) | `€46 + €24 = €70` (50 … 99, over het tiental) | `€100 − €57 = €43` (terug van €100) | `€56 + €70 + €43 = 169` (≤ 200) |

- **De foute regel** (−1 = alles klopt, kans 1/4; anders regel 1, 2 of 3) toont één van de twee
  meest klassieke vergissingen van die soort (`vergissingen`):
  - keer: **plus i.p.v. keer** `4 × €6 = €10`, **één bed te veel** `€30` (groep 3: één `€p` te
    veel of te weinig);
  - plus: **het tiental vergeten** `€35 + €27 = €52`, **tien te veel** `€72`;
  - min: **kleinste van grootste** `€50 − €18 = €48`, **tien te veel** `€42`.
- De drie bedragen op de nota zijn altijd verschillend (geen dubbele knop op kaart 1); een fout
  bedrag is aannemelijk (`v · 5 ≥ goed`, ≥ €1, ≤ €100; groep 3 ≤ €20).
- **De herstelstrook:** goed + drie vergissingen (zonder het bedrag van de nota); klein → groot.
  Totaal: **één regel vergeten** (T − regel 3, T − regel 1), T ± 10, T ± 1.
  **De plek van het goede bedrag** (verificatie 2026-12-11: het totaal stond altijd derde, het
  herstel nooit eerst of laatst) komt uit het zaad van de beurt: `plek` 0 … 3 = hoeveel foute
  bedragen eronder liggen (elk even vaak), `zaad` schudt de vergissingen.  Per kant eerst de
  vergissingen, dan buren met hetzelfde laatste cijfer (± 10, ± 20, ± 30), dan de rest; is een
  kant te krap (`v · 5 ≥ goed`), dan vult de andere kant aan.  Zelfde beurt → zelfde strook (R2).
  `test_de_plek_van_het_goede_bedrag_wisselt`: N 1 … 8 × 60 dagen per band, elke plek 15–35 %.
- **Waarom een eigen spel** naast `foto` (`3 × €7`), `luxe` (terug van €100) en de winkels: daar
  betaalt het kind; hier **controleert en herstelt** het de som van een ander.  Geen ander spel
  vraagt een fout te vinden.
- **Na een dutje** (`herstel_keuzes(regel, mijd)`): het goede bedrag en drie NIEUWE foute.
  Kaart 1 heeft geen andere keuzes (de drie regels + 👍): die blijft gelijk.
- **Een ander dier op de spelbalk** (zonder misser) neemt de nota over op de stap waar hij is:
  een goed beantwoorde kaart wordt niet nog eens gevraagd en betaald (review golf3).  De
  `[probe] nota`-regel noemt de antwoorden pas als de nota af is.

Voorbeelden (vast zaad 41161): `maak(4, 4, 3)` → `🛏 4 × €7 = €28 · 🍪 €54 + €36 = €90 ·
🎁 €70 − €23 = €57` (fout: regel 3, goed €47; de plek van 47 op de strook komt uit het zaad).  `maak(6, 5, 3)` →
`🛏 6 × €8 = €56` fout (één bed te veel, goed €48), totaal `€48 + €70 + €43 = __` → 161.

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst |
|---|---|
| ingang | `🧾 Nota` |
| briefje | `🧾 Controleer de nota` |
| kaart 1 | `👀 Welke regel klopt niet?` (5 woorden, 25 tekens) |
| keuzes 1 | `🛏 €28`, `🍪 €90`, `🎁 €57`, `👍 Alles klopt` |
| kaart 2 | `💶 Wat moet er staan?` + `€70 − €23 = __` |
| kaart 3 | `🧾 Hoeveel is het samen?` + `€56 + €70 + €43 = __` |
| klaar | `✔ Stip stempelt de nota` |
| zonder gasten | `🛏 nog geen gasten` |
🔍 (vergrootglas) en ✏ (potlood) staan NIET in de fontsubset: daarom 👀 en 💶.  Elk ander teken
staat al in `fonts/tekens.txt` (`Ui.mist_tekens`); de subset is niet opnieuw gebouwd.

## 5. Bestanden

`games/nota/beurt.gd` (`NotaBeurt`, de som, puur), `spel.tscn` + `spel.gd` (het spel),
`blad.gd` (`NotaBlad`, de grote nota, `kind: "eigen"`, `tekst_regels()`/`gemarkeerd()` voor de
tests), `modellen.gd` (`NotaModellen.lessenaar`, model `nota_lessenaar`), `test_nota.gd` (12
tests: de 7 van de som; de definitie; een hele beurt per groep met een misser op elke kaart; R1
met de echte `Reken.beurt()`; R2 na ⬅ Terug, herladen, nieuwe dag, andere band, gast minder,
dier op de balk; vier schermen).  Geen gedeeld bestand veranderd: de lessenaar is decor van het
spel zelf (rustspul), niet in `rooms.gd`.

## 6. Open / besluiten

- **Stip als konijntje** achter de lessenaar (met petje, oren omlaag bij een misser): niet gebouwd.
- **Munten** bij het betalen van de nota: niet gebouwd (alleen de ster, zoals `snoeppot`).

- **Leerpuntjes-schrift** van Stip (research: drie soorten vergissingen afvinken, dan een hoed):
  niet gebouwd — een vervolg.  Alternatief: elke soort vergissing in `ctx.data()` tellen.
- **Geen munten-leggen** als herstel (research: "lay the exact amount on the tray"): een strook
  van vier, zoals elk nieuw spel; exact leggen kan later in de stijl van `_winkel`.
- **Het totaal over het foute bedrag?**  Nee: kaart 3 komt pas als de nota klopt, dus het totaal
  telt altijd de drie goede bedragen.
