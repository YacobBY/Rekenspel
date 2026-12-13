# Godot-spec — games G: Het bouwplan (`bouwplan`, speelzaal)

Gebouwd 2026-12-11 (golf 3) uit `MINIGAMES-RESEARCH.md` §1 #5 "Het bouwplan".  Domein:
**meetkunde en vermenigvuldigen — bouwsels, hoogtegetallen, verborgen blokjes** (geen ander spel
leest een bouwtekening of telt blokjes die je niet ziet).  Code: `games/bouwplan/beurt.gd`
(`BouwplanBeurt`), `spel.gd`, `modellen.gd`, `bord.gd` (`BouwplanBord`), `test_bouwplan.gd`; vorm van `hekjes`.

## 1. De kamer
De speelzaal (etage 3), rechts achterin tussen de lift (x ≤ 63) en de ballenbak (x ≥ 88):
`speelzaal | bouwplan | x 66..86, z 18..44` in `tmp/golf3/plekken.md`.

- **De bouwtekening** hangt plat tegen de achterwand (x 68..84): een rij tegels met op elke tegel
  een hoogtegetal (groep 3/4), of in groep 5 de tekening van een dicht blok met drie maten.
- **De bouwkist** (dicht, houten deksel) staat ervoor; hij is vol zolang er niets gebouwd is
  (`BouwplanBeurt.kist`: 4 … 0 lagen, geen getal — de kist verklapt het antwoord niet).
- **De bouwplek** (z 24..40): daar groeit het kasteel, één voxelblokje van 3 per blokje.
- **In rust** (`rust_nu`): het kasteel van de laatste AFGEMAAKTE beurt blijft staan ("het kasteel
  blijft als decor"), anders een lege bouwplek met de dichte kist.  Het kasteel komt pas in de
  opslag na het goede antwoord (R2).
- Eén `mijd`-rechthoek achteraan de lijst van de speelzaal (x 66..86, z 18..44, fase 2) houdt de
  vloer vrij van dwalende gasten en gekochte meubels.
- **Ingang** `🧱 Bouwen` op de dichte kist; taak `🧱 Bouw het blokkenkasteel` (prio 6) pas als er
  een gast met een bed is.  Geen `wens`.

## 2. De dieren

- **De bouwer** = het dier van de beurt (`ctx.speelt`, het dier van de spelbalk gaat voor).  Hij
  staat links van de bouwplek (62, 40), nooit vóór het kasteel (gespeeld: op (90, 38) verborg hij het).  Bij een misser is híj sip.

## 3. De beurt

1. De bouwer loopt naar de kist (`ctx.wacht_op`); de tekening hangt er meteen.
2. Staat hij er: de **grote tekening** (`BouwplanBord`, `kind: "eigen"`, zelfde plaatsing als
   `HekjesPlan`) toont het plan groot naast hem.  Eén kaart met een strook van vier
   (`goed`, `liever`, `min 1`, `max 100`, zaad = de dag van de beurt):
   groep 3/4 `🧱 Hoeveel blokjes zijn er nodig?`, regel 2 `5 torens van 7, 1 toren van 4`, som
   `5 × 7 + 4 =`; groep 5 `🧱 Hoeveel blokjes zitten in het blok?`, regel 2
   `3 bij 4, 5 lagen hoog`, som `3 × 4 × 5 =` (HOTEL.md §9: de vraag eerst, regel 2 de getallen
   in de volgorde van de som, het echte teken ×).
3. **Fout:** `Ui.misser` (de bouwer sip, `🔄 Nog een keer`), `zacht`, `pog`/`missers + 1`.  De kist
   blijft dicht, geen tegel licht op, geen blokje, geen hulp, dezelfde vier getallen.  Commit
   first, then watch: bij een misser speelt er niets.
4. **Goed:** ✓, `ja`; de kist gaat open, kaart `📦 Tel mee met de bouwer`: het kasteel groeit blokje
   voor blokje (`BouwplanBeurt.blokjes`: toren na toren van onder naar boven; het blok laag na laag),
   het vakje telt mee, de tegel van de toren die groeit licht op de grote tekening op.  Bij meer
   dan 30 blokjes gaat het per toren (groep 4) of per laag (groep 5), 0,6 s per stap en nooit
   langer dan 8 s, en telt het vakje de tafel die gebouwd wordt (`7, 14, 21, 25, …`,
   `BouwplanBeurt.stappen`; review golf3: het telde in tweeën).  De kist loopt leeg (in vier lagen;
   de vierde ligt als bult boven de rand, zodat ook `kist 1` nog blokjes toont).
   **De ster, `tel` en het kasteel komen bij de goede tik** (review golf3): wie tijdens het bouwen
   weggaat verliest niets, en een kasteel in aanbouw bouwt na elke uitgang verder.
5. Eindkaart `✨ Het kasteel staat!` (vakje = het totaal), wolk `🎉 wat een kasteel!`, `hoera`,
   `ctx.state.tel(missers == 0, ms)` één keer, één ster (`ctx.taak_klaar("bouwplan")`), het kasteel
   bewaard, 3,4 s later dicht.

**R1:** groep 3, 4 en 5 reken 1, spel 0 (de enige tik is het antwoord; lopen, kist, bouwen en tellen
spelen vanzelf); met één misser reken 2, spel 0.  **R2:** niets vóór een goed antwoord (geen blokje,
geen open kist, geen ster, geen kasteel in de opslag); een vraag met een misser (`pog > 0`) komt
onveranderd terug na ⬅ Terug, herladen, `Hotel.morgen()`, een andere band of N en de dierwissel —
het plan komt uit de bewaarde N, band en dag.  Geen `ctx.reken_goed()`: de kaart is een
`goed: n`-strook (`Ui` betaalt centraal terug).  Na een dutje: de strook van `goed: n` krijgt via
`Ui` zelf nieuwe foute getallen (`mijd`), het goede antwoord blijft.

## 4. Het rekenen

`BouwplanBeurt.maak(n, band, dag, nr)`, zaad `Sommen.Prng.new(52817 + dag·31 + n·7 + band +
nr·1009)` met de begrensde N (1..8) en `nr` = de hoeveelste beurt van die dag (`beurt_nr` in
`ctx.data()`, opgehoogd bij het goede antwoord; review golf3: een tweede beurt op een dag was
dezelfde som).  Het zaad van de strook neemt `nr` ook mee (`+ nr·29`).  Een open vraag houdt haar
eigen `nr` (R2).

| groep | plan | som | voorbeeld | afleiders (`liever`) |
|---|---|---|---|---|
| 3 (vloer, `Proef.groep3()`) | s = clamp(N + 0..1, 2, 4) torens van k = 2..3, één rest-toren r < k | uitgeschreven | `2 + 2 + 2 + 1 =` → **7** | s·k, (s+1)·k, ± k, ± 10 |
| 4 | s = clamp(N + 0..2, 3, 9) torens van k = 4..9, één rest-toren r = 1..k−1 op een plek van de dag | `s × k + r =` | `5 × 7 + 4 =` → **39** | 35 (de rest vergeten), 42 (alles even hoog als de hoogste), 46 (een toren te veel) |
| 5 | een dicht blok: laag a × b (a 2..4, b 3..6, a ≤ b), h = clamp(N − 3 + 0..1, 2, 6) lagen, 24 ≤ T ≤ 100 | `a × b × h =` | `3 × 4 × 5 =` → **60** | 36 (alleen wat je ziet: T − (a−1)(b−1)(h−1)), 48 (een laag te weinig), 17 (a·b + h: de lagen erbij) |

T = k·s + r = k·N + r' (groep 3/4) en T = (a·b)·h met h = N − 3 (+ 1) (groep 5; in het spel begint
groep 5 pas bij 7 gasten, `Sommen.band_van_n`: 7 → 4 of 5 lagen, 8 → 5 of 6): de schaalregel van
HOTEL.md §3.  Afleiders: altijd 1 … 100, nooit het antwoord, geen dubbele, drie; valt er één samen
(2 × 3 × 4: wat je ziet = een laag te weinig = 18) dan schuift de volgende kandidaat door, en als
laatste T ± 1, ± 2 ….  Groep 4 komt tot 89 (9 × 9 + 8); groep 5 tot 100 (4 × 5 × 5).

## 5. Kindtekst, letterlijk (`beurt.gd`)

"Hoeveel blokjes zijn er nodig?" (🧱) · "Hoeveel blokjes zitten in het blok?" (🧱) ·
regel 2 "%d torens van %d, 1 toren van %d" ("één van 4" las als "één van de vier", review golf3) /
"%d bij %d, %d lagen hoog" · "Tel mee met de bouwer" (📦)
· "Het kasteel staat!" (✨) · wolk "🎉 wat een kasteel!" · wolk "🛏 nog geen gasten" · knop
`🧱 Bouwen` · taak `🧱 Bouw het blokkenkasteel`.  Alle pictogrammen staan al in `fonts/tekens.txt`
(🧱 📦 ✨ 🎉 🛏); het onderzoek vroeg om 🏗️ voor "welke tekening hoort erbij?", dat teken ontbreekt
(en die vraag is niet gebouwd, zie §6).  `Ui.mist_tekens` = [] voor elke zin, elke som en elke
tweede regel.

**Bewaren.**  `spel.bouwplan.stand = {gast, dag, N, band, stap: vraag|bouw|af, gebouwd, pog,
missers, ster}` (JSON-floats worden ints); `spel.bouwplan.kasteel = {soort, hoogtes, a, b, h}` na
de beurt.  Herladen midden in het bouwen gaat verder vanaf wat er staat.

## 6. Beslissingen (de eigenaar kan ze terugdraaien)

- **s = N + 0..2 torens in plaats van s = N** (onderzoek): met 1 of 2 gasten was het plan anders
  `1 × 7 + 4` — groep-3-werk.  Minimaal 3 torens in groep 4.  Terugzetten = de clamp in `_rij`.
- **Eén rest-toren r < k** in plaats van vrije hoogtes: zo staat de som er als "torens van k + een
  rest" (`5 × 7 + 4`), de schaalregel van de rij uit het onderzoek; de rest staat op een plek van
  de dag (niet altijd achteraan), zodat het kind de tekening echt leest.
- **Groep 5 = één vraag over het dichte blok** (de verborgen blokjes); "welke tekening hoort
  erbij?" (het alternatief uit het onderzoek) is niet gebouwd: vier mini-tekeningen op een strook
  passen niet op een telefoon van 360 breed, en 🏗️ staat niet in de lettertypen.
- **Geen sleepbouw door het kind** (het onderzoek liet het kind bouwen): bouwen zou spel-tikken
  kosten en R1 breken; het kasteel bouwt zichzelf na het goede antwoord.
- **Geen tweede dier** (zoals het konijn van `hekjes`): één dier, één vraag, kortere beurt.- **Afleiders tot 100**: de strook krijgt `max: 100` (de standaard van `Afleiders` is 99).
- **Groep 5: h = N − 3 (+ 1) lagen** in plaats van h = N: groep 5 komt pas bij 7 of 8 gasten, en met
  h = N kwam `3 × 4 × 5` nooit voor (alleen 7 en 8 lagen van 2 × 3 … 3 × 4).
- **Een blokje op de grote tekening mag 10 px zijn** (een tegel met hoogtegetal 16 px): de drie maten
  zijn getallen, niemand telt de blokjes van het dichte blok; zo past het blok op 740 × 360.

## 7. Tests (`games/bouwplan/test_bouwplan.gd`)

Fase 1 (6): `test_groep4_een_muur_van_torens` (N 1..8 × 60 dagen: s, k, r, T = s·k + r ≤ 100, de
rest-toren op wisselende plek, `5 × 7 + 4` → 35, 42, 46), `test_groep5_een_blok_in_lagen`
(`3 × 4 × 5` → 60; 36, 48, 17; verborgen > 0), `test_groep3_telt_torens_op` (`groep3()`,
`2 + 2 + 2 + 1 =` → 7, geen ×), `test_dezelfde_dag_hetzelfde_plan`, `test_de_bouwvolgorde_en_de_kist`
(elk blokje één keer, op de vloer of op een eerder blokje; de kist wordt nooit voller),
`test_zinnen_volgen_de_tekstregels`.  Elke beurt ook: de echte strook van `Afleiders.vier` heeft
vier verschillende getallen, het antwoord precies één keer, alle drie de afleiders.
Fase 2: aanmelding, de plek bakt (in de `mijd`), de rustende plek, een beurt per groep (misser: sip,
🔄, niets erbij, kist dicht; goed: blokjes, hoera, één ster, één `tel`), niets vóór goed, herladen,
⬅ Terug / `Hotel.morgen()` / band / N / dierwissel, vier schermen, `test_rekenaandeel` (`Reken.beurt()`).
