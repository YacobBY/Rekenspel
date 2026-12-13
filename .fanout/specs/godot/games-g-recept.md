# Godot-spec — games G: Het recept (`recept`, bakkerij)

Geschreven 2026-12-11 (golf3).  Bron: `MINIGAMES-RESEARCH.md` §1 #4 "Recept voor de hele groep"
(SLO groep 4: "hoeveelheden voor een recept van koekjes … voorgestructureerde verhoudingstabel").
Geen port: alles is nieuw.  De regels zijn die van AGENTS.md §1/§5 en HOTEL.md §9: elk getal staat
in de wereld (op het receptenbord en in de voorraadkast), één tik op een strook van vier, een misser
is alleen het teleurgestelde dier met `🔄 Nog een keer` (`Ui.misser`) en dezelfde vraag, geen hulp,
één ster voor meedoen.  `core/sommen.gd` blijft bevroren: de som staat in `games/recept/beurt.gd`
(`ReceptBeurt`, puur en statisch, leest alleen `Sommen.Prng`).

**Domein.**  Verhoudingen: een recept voor b dieren opschalen naar de hele groep (× m), en in groep 5
"welk ding is het eerst op?".  De klassieke slip die het spel wegdrukt: optellen in plaats van
vermenigvuldigen ("voor 2: 3, voor 8: 3 + 6 = 9").  Overlap met `koekjes` (k·N op een plaat) en
`voerkar` (k·N in bakjes): hier is het getal een factor TUSSEN twee kolommen, niet een aantal rijen.

## 1. De plek

- **Kamer:** de bakkerij (etage 1), naast `koekjes` (oven + bakkerstafel) en `trommel` (golf3).
  Het receptenbord hangt aan de wand; de plek staat in `tmp/golf3/plekken.md` (fase 2).
- **Ingang:** `🥣 Recept` (`unlock: N ≥ 1`).  **Takenbriefje:** `🥣 Volg het recept`.

## 2. De beurt

1. Het dier van de beurt (een gast met een bed; `ctx.voorkeur` gaat voor) loopt naar de bakkerstafel.
2. Het **receptenbord** komt groot in beeld (`kind: "eigen"`, als `KoekjesBord`): een horizontale
   verhoudingstabel: bovenaan het aantal dieren (gasten getekend + het getal), eronder per ding een rij met
   het pictogram.  Kolom 1 = het recept (b dieren), kolom 2 = de hele groep (G = b·m).  Precies
   ÉÉN vakje is leeg (`__`, in kolom 2).  Geen "× m"-pijl erboven: de factor vinden IS de som.
3. Kaart 1 (`goed: n`, `ui/afleiders.gd` bouwt de strook): de vraag van het ding in het lege vakje.
4. Groep 5: na kaart 1 opent de **voorraadkast** naast het bord: E van het ene ding, S van het
   andere (als getal op een etiket en als stapel).  Kaart 2: `🧺 Hoe vaak past het recept?`, en
   zolang die vraagt staat de kolom van het recept (b dieren) geel omlijnd op het bord: één keer
   bakken is DIE kolom.  Tot 2026-12-13 stond er `🥣 Hoe vaak kunnen we bakken?`: twee lezingen,
   want kaart 1 schaalde net op naar de hele groep ("voor iedereen bakken" = 23 : 12).
5. **Fout:** het vakje blijft leeg, de kast blijft dicht, niets wordt gebakken; `Ui.misser` via de
   strook (sip, `🔄 Nog een keer`, het dutje telt mee), `missers + 1`; dezelfde vraag, dezelfde
   vier getallen in dezelfde volgorde.  **Eerst kiezen, dan kijken:** geen getal verschijnt.
6. **Goed:** het getal komt in het vakje (`ReceptBeurt.tabel_af`), `ja`; na de laatste kaart gaat
   het deeg in de oven en elk dier in de bakkerij krijgt een koekje; `ctx.state.tel(missers == 0,
   ms)`, `ctx.taak_klaar`, `ctx.sluit()`.

## 3. De som (`beurt.gd`)

Eén schaalregel: de factor m (en in groep 5 het aantal keer bakken q) groeit met N.
`m = clamp(2 + (N − 1) / 3 + 0..1, 2, 5)`: N 1–3 → 2–3, N 4–6 → 3–4, N 7–8 → 4–5.

| groep | soort | tabel | voorbeeld | antwoord |
|---|---|---|---|---|
| 3 (vloer) | `dubbel` | b 1–3, e 2–6, m = 2 | `1 ▸ 3 · 2 ▸ __` | 6 (≤ 12) |
| 4 | `tabel` | b 2–5, e 3–11 (e ≠ b), m 2–5, één rij | `4 ▸ 11 · 16 ▸ __` | 44 (≤ 60) |
| 5 | `tabel2` kaart 1 | twee rijen (twee dingen, e 4–9 ≠ s 6–10, beide ≠ b), leeg vakje in een van beide | `2 ▸ 4 · 6 ▸ __` | 12 (≤ 50) |
| 5 | `tabel2` kaart 2 | kast: q keer het ene, q + d keer het andere (d 1–3), elk met een rest | `🥚 23 : 4 · 🍫 53 : 8` | 5 (2 … 9) |

De vier dingen: 🥚 eieren, 🌾 scheppen meel, 🍫 stukjes chocola, 🍓 aardbeien (alle in de fonts).
Kaart 2: q = clamp(2 + N/2 + 0..2, 3, 9), daarna zo begrensd dat E, S ≤ 99 (twee cijfers; de code
laat dan q = 2 toe; in N 1–8 × 60 dagen kwam 2 niet voor).  Het recept van één keer bakken is
kolom 1 van de tabel.  De delers van kaart 2 zijn de hoeveelheden van het recept en dus ≤ 10:
delen met rest binnen de tafels (groep 5).  Tot 2026-12-13 ging s tot 17 (`97 : 16`).

**Afleiders** (`liever`, in deze volgorde; `Afleiders.vier` met `spreid: true`):
- kaart 1: de optelslip `x + (G − b)`; groep 5 ook de ANDERE rij (`y · m`, de verkeerde regel van
  het bord); een recept te veel of te weinig `goed ± x`; de factor opgeteld `x + m` (alleen als er
  aan die kant plek is).  b ≠ x, dus de optelslip is nooit goed.
- kaart 2: het ding waar het MEESTE van is beslist (`q + d`); `q ± 1`; beide deelsommen opgeteld.
Precies één knop is goed, vier verschillende getallen (`test_de_strook_heeft_precies_een_goed_antwoord`).

**De plek van het goede antwoord** (blinde controle 2026-12-11): zonder `spreid` legden de slips
`goed ± x` / `q ± 1` het antwoord altijd in het midden van de gesorteerde strook (groep 4: knop 3 in
94 %, groep 5 kaart 2: altijd knop 2).  Elke kaart vraagt daarom `spreid: true`
(`spel.gd::_kaart_neer`): het zaad van de kaart kiest de plek (1e … 4e, elk even vaak), per kant
gaan de slips voor, daarna de buren.  Zelfde dag, zelfde strook (R2).  Over N 1–8 × 60 dagen staat
het goede antwoord per kaart op elke plek in 15–35 % van de beurten
(`test_de_plek_van_het_goede_antwoord_is_gespreid`; gemeten groep 4 [120, 104, 125, 131],
groep 5 kaart 2 [129, 126, 139, 86]).

## 4. Teksten (allemaal in `beurt.gd`)

| wat | tekst | woorden / tekens |
|---|---|---|
| kaart 1 | `🥚 Hoeveel eieren nodig?`, `🌾 Hoeveel scheppen meel?`, `🍫 Hoeveel stukjes chocola?`, `🍓 Hoeveel aardbeien nodig?` | ≤ 4 / ≤ 26 (één regel op 360 breed) |
| kaart 2 | `🧺 Hoe vaak past het recept?` ("hoe vaak past 4 in 23" is de taal van opdelen) | 6 / 27 |
| som (regel 2) | `2 ▸ 3 · 8 ▸ __` (zoals het bord) / `🥚 20 : 4 · 🌾 18 : 3` (de kast gedeeld door het recept) | ≤ 20 tekens |
| goed | `✨ Het recept klopt!` (kaart 1 in groep 5, niet getoond), `✨ We bakken voor iedereen!` (groep 3/4), `✨ Zo vaak kunnen we bakken!` (groep 5, na kaart 2) | |
| ingang / briefje | `🥣 Recept` / `🥣 Volg het recept` | |
| zonder gasten | `🛏 nog geen gasten` | |

## 5. R1, R2, R4

- **R1:** groep 3/4 reken 1, groep 5 reken 2 (+1 per misser), spel 0: lopen, bord, kast, oven,
  uitdelen en sluiten gaan vanzelf.  `test_rekenaandeel` (fase 2) met de echte `Reken.beurt()`.
- **R2:** `ctx.data()` bewaart `{gast, dag, n, band, nr, vraag, missers, ster, ms}`; de beurt komt uit
  `ReceptBeurt.maak(n, band, dag, nr)`, het zaad van de strook uit `dag`, `vraag` en `nr`.  `nr` =
  `ctx.data()["beurt_nr"]`, opgehoogd na een afgeronde beurt: een tweede beurt op één dag vraagt een
  andere som (2026-12-13).  `ms` telt de denktijd van eerdere bezoeken mee in `state.tel`.  Een vraag met een
  misser komt onveranderd terug na ⬅ Terug, herladen, `Hotel.morgen()`, een andere N of groep.
  Vóór het goede antwoord: geen ster, geen vinkje, geen gevuld vakje, geen open kast, geen koekje.
- **R4:** alleen `goed: n`-stroken (Ui betaalt centraal terug), dus geen `ctx.reken_goed()` en geen
  eigen `keuzes`/`dutje_keuzes` nodig; het dutje wisselt de afleiders via `Afleiders.vier(mijd)`.

Gespeeld op `galaxy-a` (2026-12-11): met `voor 4: 11 🌾 · voor 16: __` en "… meel voor de groep?" brak de
vraag af en viel het vakje rechts van het scherm.  Daarom de korte som in de vorm van het bord en vragen ≤ 26 tekens.

## 6. Beslissingen (eigenaar mag overrulen)

- **Één tik op een strook, geen sleep-ingrediënten.**  Alternatief: eieren in de kom slepen tot het
  kind denkt dat het er genoeg zijn (research [03], niet te raden).  Gekozen voor de strook: past in
  de bakkerij naast `koekjes` zonder nieuwe sleepmechaniek, en R1 blijft 1–2 / 0.
- **Het lege vakje staat altijd in de kolom van de groep.**  Alternatief: ook de omgekeerde vraag
  ("voor hoeveel dieren is 12 eieren genoeg?") — dat is delen, eerder groep 5; later een soort.
- **Groep 5 kaart 1 blijft klein** (4–10 per recept, ≤ 50): de stap omhoog is kaart 2 (het ding
  dat op is, met een rest).
- **Geen "× m"-pijl op het bord** (voorstructuur zonder het antwoord): alleen de twee kolommen.
