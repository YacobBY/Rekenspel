# New minigames, rooms & mechanics — research synthesis

Written 2026-09-30 against `main` @ `02fa106`. Nine parallel research agents, each on one angle, ~850 tool calls in total.
Full per-angle reports (sources, every idea in the exact card shape, kill lists) are in `tmp/research/` (git-ignored):

| tag | angle | file |
|---|---|---|
| [01] | Dutch curriculum & Dutch ed-tech (Rekentuin, Snappet …) + gap map | `01-dutch-curriculum-edtech.md` |
| [02] | Best commercial/educational kids' maths games | `02-commercial-kids-math-games.md` |
| [03] | Hotel / inn / pet-hotel games + real hotel operations | `03-hotel-inn-sims.md` |
| [04] | Cosy management, farm, kitchen, shop sims | `04-cozy-management-sims.md` |
| [05] | Puzzle / logic / programming video games | `05-puzzle-logic-games.md` |
| [06] | Board, card, fair and Dutch traditional games | `06-board-card-traditional-games.md` |
| [07] | Voxel / block / geometry / route programming | `07-voxel-geometry-spatial.md` |
| [08] | Pet-care & virtual-world games girls 6–9 play | `08-girls-pet-virtual-world-games.md` |
| [09] | Minigame collections, TV franchises, unusual formats | `09-minigame-collections-tv-formats.md` |

Every agent read `tmp/research/00-brief.md` first (design contract + list of built/planned games), so nothing below duplicates
the 12 built games or the ~10 catalogued ones (polonaise, spiegelmaskers, bellensprint, poetskar, bagagelift, feestzaal, bus van tien
uur, dagplanner, tot je schouders, rijtjes in de moestuin).

**Confidence.** High for Dutch curriculum anchors ([01] and [04] read the SLO Tussendoelen PDF with page numbers; [07] and [09] read
Freudenthal/RekenWeb method pages). Medium for game mechanics (Wikipedia, store pages, guides). Low where a report tags a claim
`[S]` (search snippet) / `[U]` (unverified) — the shared 200-search quota ran out mid-run, and Fandom (402), MLC (403) and Minecraft
Education (timeouts) refused. **No idea has been tried with a child.** Sentences quoted below were checked with the `Ui.keur_regel`
rule (pictogram counts as a token and a character): all ≤ 8 tokens, ≤ 40 chars.

---

## 1. Top 12 — ranked

Ranking = curricular gap filled × how many agents found it independently × contract fit × fun ÷ effort.
"Found by" counts *independent* finds; an idea seen by 3+ angles is a strong signal.

| # | Pitch | Room | Maths (groep) | Found by | Effort |
|---|---|---|---|---|---|
| 1 | **Taartpunten** — half/quarter of a tray of pancakes | keuken | breuken helft (3–4), kwart (5) | [01][02][03][04][08] | M |
| 2 | **Pakjes doorgeven / Koekjes zaaien** — who ends up with the parcel | speelzaal / keuken | division with remainder as a *position* (3–5) | [02][04][05][06][07] | M |
| 3 | **De wip** — level the seesaw | speelzaal | equality, missing addend, compensating (3–5) | [01][02][05] | M |
| 4 | **Recept voor de hele groep** — scale the recipe to N | keuken (bakhoek) | ratio table, ×k (4–5) | [01][03][04] | M |
| 5 | **Het bouwplan** — add the tower heights, then build | speelzaal | adding several numbers, hidden cubes (4–5) | [01][07][08] | M |
| 6 | **Sjoelbak met de gasten** | speelzaal | weighted sums, tables 2-3-4, 20 per set (3–5) | [06] | M |
| 7 | **Het boekingsbord** — when does Bo leave | receptie | calendar, nights vs days (3–5) | [01][03][04] | M–L |
| 8 | **Pootjessalon / Laarsjes** — a bow for every paw | tuin | mixed groups ×2/×4 (3–5) | [03][08] | S |
| 9 | **Wie heeft er gesnoept?** — how many biscuits are gone | keuken / speelzaal | missing addend, splitsen (3–5) | [02][03][08][09] | M |
| 10 | **Pups door de poortjes** (+ De Raadmachine) | tuin / keuken | operation + inverse, chains (3–5) | [05][09] | M |
| 11 | **Stip controleert de nota** — find and repair the wrong line | receptie | auditing sums, money (3–5) | [03][09] | M |
| 12 | **De kegelbaan** | speelzaal | complement → ×value → total (3–5) | [06][09] | M |

**Coverage:** the gap table in [01] lists six domains that no built/planned game touches: **breuken (#1), inhoud (§3), kalender (#7),
plattegrond/route (§3), bouwsels/aanzichten (#5), schatten (§3)**. Verhoudingen (#4) and strategy-level hoofdrekenen (#3, #9, §3
"Alle lichtjes aan") are weakly covered. New kerndoelen (in force since 1 Aug 2026) add "denkwerkwijzen": algoritmes, modelleren
(#10, Bello's schatkaart, #11).

**Shared-asset clusters (build together):** keuken = #1 + #4 (tray, eggs, bowl, chef, oven) · speelzaal = #2 + #3 + #5 + #6 + #12 (one
`spelletjeskast` hub prop) · tuin = #8 + Groepsfoto + Eendjes vissen (kermis zone) · receptie = #7 + #11 (one bill, one desk).

### 1. Taartpunten (Cake portions) — keuken · M
- **Why:** biggest open row. SLO's *own* examples: groep 4 "12 pannenkoeken, de helft is voor de tafel", groep 5 "een kwart van een klas van 20" (SLO Tussendoelen 2017 pp. 92/100; kerndoel 10B).
- **Turn:** Chef Hond sets a tray with T pancakes (tag T). A guest at the hatch holds a sign showing ½ (a wedge sprite, not a glyph). Card + strip of four. Right → the chef lifts exactly that many onto the plate. Next guest: ¼ of the ORIGINAL tray (g5) or half of what is left (g4). "How many are left?" = the last quarter, so the child has built ½+¼+¼. G5 extra: tap the cut piece that fits four times in the cake outline (otherwise children think any piece is "a quarter"). Second turn type ([03][04] "Taart voor iedereen"): k·N slices, S per cake → "how many cakes?" (round up; leftover wedges shown after success).
- **N & band:** T = k·N, k = 2/4/8. G3 N=4, T=8 → ½ = 4 · G4 N=3, T=12 → ½ = 6 · G5 N=5, T=40 → ¼ = 10. Distractors = the slips (T/4 when ½ is asked, T/2 when ¼).
- **Card:** "🥞 Hoeveel is de helft?" · "🥞 Hoeveel is een kwart?"
- **Miss:** whisk droops; same tray, same sign; food is only served after a right answer.
- **Inspired by:** SLO PDF above; Papa's Pizzeria slice orders (culinaryschools.org/kids-games/papas-pizzeria) and Webkinz Pizza Palace quarter/half/whole orders (webkinzguide.com/wiki/Pizza_Palace).
- **Watch:** g3 = "de helft" only; no thirds/three-quarters ([01] says groep 6+; SLO kerndoel 26 lists achtsten/derden at groep 5–6 — agents disagree, stay with ½ and ¼). Overlap: tobbe (halving as numbers) only.

### 2. Pakjes doorgeven / Koekjes zaaien (Pass the parcel / sowing biscuits) — speelzaal / keuken · M
- **Why:** five independent finds ([02] carousel, [04] lazy Susan, [05] carousel, [06] kalaha, [07] parcel) — one relation: position on a ring = remainder. **T = k·N + r is literally the sowing equation** (k laps + r extra) — the best natural use of the scale rule found.
- **Turn (parcel skin, [07]):** N guests sit in a ring on cushions; one wears a green ribbon and holds the parcel. A music-box plate shows "🎵 13"; the parcel hops ONCE to the next animal (demo of direction). Card + strip of four animal portraits (with seat numbers). Right → music ticks, the parcel hops 13 times (a bell per lap), lands with the chosen animal, who opens it. **Kalaha skin ([06]):** waiter drops one biscuit per bowl round N bowls; "Wie krijgt het laatste koekje?"; g5 second card "how many does bowl 4 have?" (quotient +1).
- **N & band:** ring = N (unlock at N ≥ 4). G3 N=5, 3 passes → seat 4 · G4 N=6, 9 passes → seat 4 (a lap + 3) · G5 N=7, 25 passes → seat 5 (3 laps + 4); kalaha G5: N=7, 30 biscuits from bowl 3 → last in bowl 5, bowl 4 holds 5.
- **Card:** "🎁 Wie krijgt het pakje?" + "🎵 13 keer doorgeven"
- **Miss:** the parcel is NEVER flown on a wrong pick (it would show the landing). Distractors: off-by-one (start animal counted as pass 1), mirrored direction, ignored laps.
- **Inspired by:** Bee-Bot "3-D Solids" (predict facing after a list of turns = counting round a cycle; asset.pitsco.com/…/beebot-earlylearningactivityguide.pdf), Kalah (en.wikipedia.org/wiki/Kalah), mancala lesson (learnmathwithgames.com/2018/06/08/mancala).
- **Watch:** Siegler & Ramani 2009 found *circular* boards do NOT build magnitude sense, linear ones do → ring games only for remainders, keep number-line games straight. All N guests must gather (like hinkel's "de gast halen"). A prop hopping between fixed seated animals needs no rotating baked plate — cheaper than a carousel.

### 3. De wip (The seesaw) — speelzaal · M
- **Why:** equality is a real gap (many children read "=" as "write the answer"; Hands-On Equations is built on a balance). Three finds ([01][02][05]); SLO g3 "omvormen (4+6 = 5+5)", g4 "compenseren".
- **Turn:** N guests crouch on the left seat, each with a weight tag; the plank leans left. Right seat: the animal of the turn (tag W). Card + strip of four friend animals with weights. Right → the friend hops on, plank swings level ("boing"), hearts. Round 2 (g4+): two animals per side, gap in the middle; round 3: N changes.
- **N & band:** answer = k·N − W. G3: three ducks of 2 vs cat 4 → 2 · G4: 4 puppies × 5 kg = 20 vs dog 12 → 8 · G5: 8 kittens × 6 = 48 vs 30 + ? → 18.
- **Card:** "⚖️ Wie maakt de wip gelijk?"
- **Miss:** **symmetric wobble in place — never a tilt toward the answer** (a tilt says which way to correct; [01][02][05] all insist). Friend hops off, same four friends. `weeg` tilts while the child *adds* weights (manipulation) — different from choosing.
- **Inspired by:** borenson.com/help/what-is-hands-on-equations; DragonBox Algebra 5+ (two trays); NCTM Pan Balance (page blocked, unverified).
- **Watch:** "kg" only from g4 (g3 plain numerals); whole-number weights; overlap partial with weeg/bedden.

### 4. Recept voor de hele groep (Recipe for the whole group) — keuken (new bakhoek) · M (S for the wall variant)
- **Why:** SLO g4 names it: "hoeveelheden voor een recept van koekjes … voorgestructureerde verhoudingstabel" (p. 92). Additive slip (8+4 instead of 3×8) is exactly what it forces away.
- **Turn ([04]):** recipe board "voor 2 dieren: 3 eieren + 4 chips"; N guests wait. Card "how many times?" (N/b) — the answer stays on the bowl as "×3". Drag eggs from a counted crate into the bowl until the child thinks 3×3 are in (no live counter), same for chips; tap the oven: right amounts give every animal exactly its share. **Variants:** chalkboard ratio table with ONE unknown cell ([01] Receptenwand, cheapest, S); "how many pancakes can I make from 8 eggs and 9 scoops?" — the scarcer ingredient decides ([03] Pannenkoekendag, from Bear and Breakfast's cooking cards).
- **N & band:** base b divides N (b ≥ 2), m = N/b ≤ 5. G3 N=4, "voor 2: 2 eieren" → 4 · G4 N=6, "voor 2: 3 eieren, 4 chips" → 9 + 12 · G5 N=9, "voor 3: 7 eieren, 8 chips" → 21 + 24.
- **Card:** "🍪 Hoeveel keer bakken we dit?" then "🥚 Hoeveel eieren in de kom?"
- **Miss:** tray comes out short and flat, one animal without a cookie, bowl empties. Two–three exact counts must all be right before ONE verdict, so trial and error is pointless.
- **Watch:** integer divisor of N only; ≤ 2 ingredient rows below g5; never "1½ per animal"; TULE places verhoudingstabel at g5–6 — g4 only pre-structured. Overlap: voerkar (same k·N, other representation).

### 5. Het bouwplan (The building plan) — speelzaal · M
- **Why:** voxel-native; fills bouwsels/aanzichten. Dutch g4 method pages (De Wereld in Getallen 4B p. 68 "Gebouwen rond het plein"; Wis en Reken 1A p. 92) read *hoogtegetallen* (stack heights); g5 goal: count cubes when some are hidden.
- **Turn:** Poes wants a block castle. A bouwtekening hangs flat on the wall: a grid of digit plates (heights). A closed bouwkist stands beside it. Card + strip of four totals (nothing on screen shows the total). Right → the kist opens with exactly T blocks (counted source); the child builds by tapping a stack at the wanted height or dragging. G4+ round 2: a castle stands (iso view hides cubes) — "welke tekening hoort erbij?" pick the mini-plan. The castle stays as decor.
- **N & band:** N stacks, T = k·N + r. G3 N=3 → plan 2·2·3 → 7 · G4 N=5 → 2×3 grid → 18 · G5 N=8, five 7s and three 8s → 59 (build auto-plays when T > 30). Slips offered: only-visible cubes, forgot r, tallest×N.
- **Card:** "🧱 Hoeveel blokjes zijn er nodig?" · "🏗️ Welke tekening hoort erbij?"
- **Miss:** Poes droops; the kist stays shut; no cell or digit lights.
- **Inspired by:** RekenWeb groep-4 PDF (fi.uu.nl/rekenweb/webschool/documents/groep4.pdf); [01] Bouwtekening and [08] Blokkenhuis (floors × a×b bricks) are the same family.
- **Watch:** reading a number plan is itself a skill → first turn the animal builds cell by cell while numbers light up; child only *reads* plans (drawing = SLO fase 3); 9 drop targets exceed the ~16-hotspot cap → needs the `Rooster` primitive (§4).

### 6. Sjoelbak met de gasten (Sjoelen with the guests) — speelzaal · M
- **Why:** the only one of the 12 found by a single angle, but the best Depth×Fit (5/5) and unmistakably Dutch. Four gates worth 2·3·4·1, 30 discs, one disc in each gate = 20 (Wikipedia nl/en "Sjoelen").
- **Turn:** the wish-animal has slid its discs (scripted, no flick physics); most sit in the gates, a few glided back. Card 1: which gate gives most points (count × value). Hit → the animal pushes ONE row (one disc per gate) onto a plaque "20" (the set rule is *shown once*; g3 has no sets). Card 2: total points, strip of four. Hit → score on a rosette; the prijzenplank (§5) always gives a prize.
- **N & band:** D = 3·N discs (N=10 is the real 30). G3 N=3: gates hold 2/1/2 → 15 · G4 N=6: 4/3/5/2 → 2 sets (40) + 19 = **59** (naive 39) · G5 N=10: 8/7/9/4 → 4 sets (80) + 37 = **117**.
- **Card:** "🥏 Welk vakje geeft de meeste punten?" · "🥏 Hoeveel punten krijgt Bo?"
- **Miss:** wrong totals are classic slips (disc count only; no set bonus; one set only), and the set animation never plays on a miss.
- **Watch:** "one of each = 20" is arbitrary → must be *seen*, g4+ only; tables 2-3-4 only. New models: sjoelbak, disc, rosette. Seasonal use: Koningsdag vrijmarkt.

### 7. Het boekingsbord (The booking board) — receptie · M–L
- **Why:** calendar is an open row (g3 weekdays, g4 read a month, g5 "welke datum is het over twee weken"). **Data already exists:** guests store `nachten`, `geslapen`, `dagIn` and the bill is `nachten × prijs` (`hotel/rekening.gd`, `state.gd`).
- **Turn ([03], with [01] Logeerkalender):** bell rings; Bo waits with a ticket: flag on his arrival column of the big board behind the desk, moons over his head (one per night; g4+ numbers). Card: tap the departure column — moons sit *between* day columns, so counting nights is the point. Bo's bar slides into a free room row; N bars = N guests. At check-out: "hoeveel nachten was Bo hier?" — that number multiplies on the existing bill.
- **N & band:** stay 2 + (N mod 4) nights. G3: arrives Monday, 3 nights → Thursday (strip di/wo/do/vr) · G4: arrives the 16th, 5 nights → the 21st · G5: 29 May + 6 nights → 4 June (month change drawn on the board).
- **Card:** "📅 Op welke dag gaat Bo weg?" · "🌙 Hoeveel nachten was Bo hier?"
- **Miss:** ears droop, flag stays, board locks 1.5 s; distractors are off-by-one (days instead of nights).
- **Inspired by:** the hotel "tape chart" (webrezpro.com/getting-know-webrezpro-interactive-tape-chart); Stardew's 28-day calendar for [04]'s Zaaikalender (kas).
- **Watch:** fence-post (nights vs days) is the real difficulty; fixed 28-day "hotelmaand" at g4, real months only g5; 28–31 date cells need the `Rooster` primitive; weekday abbreviations are light reading.

### 8. Pootjessalon / Laarsjes voor alle poten (A bow/boot for every paw) — tuin · S
- **Why:** only an *animal* hotel can do this — the numbers sit on the animals' bodies (dogs/cats/rabbits 4 paws, ducks 2). Sum of products, skip counting by 2 and 4; cheapest idea on the list; contract fit 5.
- **Turn:** animals queue at the salon stool (or a rain shower and the boot crate). G3 shows a paw tag per animal, g4–5 remove the tags. Card + strip (or drag exactly that many boots from the crate onto paws — exact production, can't be brute-forced). Right → bows clip on; animals pose or puddle-jump and keep the bows for the day (a happier animal).
- **N & band:** real species mix of N. G3: 2 dogs → 8 · G4: 3 dogs + 2 ducks = 12 + 4 = 16 · G5: 3 dogs, 2 cats, 4 ducks = 20 + 8 = 28; boots in boxes of 8 → 4 boxes.
- **Card:** "🎀 Hoeveel strikjes voor alle pootjes?" · "🥾 Hoeveel laarsjes zijn nodig?"
- **Miss:** some paws stay bare or bows are left over; bows return to the box; same question.
- **Watch:** all legs must be visible and true in every pose used (standing pose; check ducks show two feet; rabbit hind legs).

### 9. Wie heeft er gesnoept? (Who's been nibbling?) — keuken (+ "Verstoppertje" in the speelzaal) · M
- **Why:** four finds ([02][03][08][09]) under three names; missing addend/complement is *the* groep 3 skill. Best-sourced format: Freudenthal "Robbie de Rover" (Structureren helpt, pp. 11–14): children lay tokens in rows "so that in one glance they see where something is gone".
- **Turn ([09]):** the cook dog sets a tray with a number sign T; biscuits in rows of five. Lights out for two seconds (nibble sounds); when they return the rest is shown (g3 gaps stay; g4–5 the rest is pushed into a compact block so gaps can't be counted). The child works out T − rest. Right → a mouse puts them back one by one and the dog counts aloud in fives/tens (**count-along only after success**). *Verstoppertje skin ([02]):* N animals scatter, some in view, the rest behind cushions/ball pit/tower; g4–5 hide k knuffels each.
- **N & band:** G3 N=5, T=10, rest 7 → 3 · G4 N=8, k=2, r=4 → T=20, rest 12 → 8 · G5 N=9, k=3, r=3 → T=30, rest 23 → 7.
- **Card:** "🍪 Hoeveel koekjes zijn er weg?" · "🔍 Hoeveel zitten er verstopt?"
- **Miss:** the SAME rest stays on the counter — no recount, no highlighted gaps, no put-back.
- **Inspired by:** katern_structureren_helpt_lessen.pdf (fisme.science.uu.nl/toepassingen/01042/documents/); Numberblocks Hide and Seek (App Store blurb only — its gameplay is unverified).
- **Watch:** the change must not be replayable; overlap partial with bedden/oogst (their numbers are visible; here the change happens while the child can't follow).

### 10. Pups door de poortjes (Puppies through the gates) + De Raadmachine — tuin / keuken · M
- **Why:** two different designs converge on "an operation as a visible object, plus its inverse" ([05] gates, [09] function machine). Highest fun/depth combination (5/4–5); the two-gate chain [×k][+r] *is* T = k·N + r; Dutch anchor: pijlentaal (nl.wikipedia.org/wiki/Pijlenketting); new kerndoel 15C (algoritmes).
- **Turn (gates):** N guests wait at a hedge; beyond it a party table shows tag M. Four hedge gates carry operation tags (👯 ×2, ➕4 …). Card + tap a gate (commit) → the crowd trots through and the maths happens in view (×2: everyone pops into twins; +4: four tumble out of the bushes; −2: two turn back; :2: pairs form). Match → party. G4+: "which number belongs in the ×? gate" (inverse). G5: chain of two gates.
  **Turn (machine):** two demonstrations (2 dough balls → 6 biscuits; 4 → 12), a third input lands in the hopper; the child infers the rule → strip. Reverse round: "15 come out — how many went in?" — drag exactly that many balls into the hopper, pull the lever.
- **N & band:** G3 N=7, tag 12 → gates +5 ✓, +3, +7, −2 · G4 N=6, tag 12 → ×2 ✓, +4, +7, ×3 · G5 N=6, tag 42 → ×7 ✓; chain N=6 → T=27: [×4][+3]. Machine G5: 3→21, 5→35, ask 8 → 56.
- **Card:** "🐶 Welke poort maakt er 12?" · "🍪 Hoeveel koekjes komen eruit?"
- **Miss:** strict variant — at a wrong gate the crowd vanishes behind the hedge with a shrug and nothing is counted at the table; the machine never runs on a wrong pick.
- **Inspired by:** crowd-runner gates (Count Masters / Mob Control App Store text; stickman combat dropped), Denise Gaskins' Function Machine Game (denisegaskins.com/2008/05/13/game-function-machine).
- **Watch:** ×/: and inverses are g4+; ≤ ~45 animals on screen (fallback: 5-animal bundle token); the generator must assert a *unique* rule.

### 11. Stip controleert de nota (Intern Stip checks the bill) — receptie · M — pilot first
- **Why:** a genuinely new *verb*: the child **locates and repairs** someone else's error (never a bare yes/no, which is 50 % guessable). Uses the existing checkout bill. Evidence: protégé/teachable-agent effect (ERIC EJ855299); erroneous examples (Booth et al. 2013 — tested on algebra students, transfer to 6–9-year-olds unverified).
- **Turn ([09]):** junior rabbit Stip hangs a nota with three picture lines (pictogram + sum + amount, no words). Tap the wrong line, or "👍 Alles klopt" (about 1 round in 4). Stip blushes; the fix: lay the exact amount on the tray from the purse, or tap a strip. Stip rewrites, stamps ✔, the guest pays → hotel coins. **Teach layer:** Stip's notebook with three "leerpuntjes" (plus i.p.v. keer; één vergeten; te veel) — each slip type repaired is ticked; the next nota uses a different slip; when all three are ticked he gets a hat: a persistent protégé that visibly improves.
- **N & band:** G3 N=3 "🛏️ €2 + €2 + €2 = €7" (true €6) · G4 N=4 "4 × €5 = €25" (true €20) · G5 comma-money line — **hold until the comma-money question in §8 is settled.**
- **Card:** "🔍 Welke regel klopt niet?"
- **Miss:** ears drop, line row locks, nota unchanged, NO line marked.
- **Watch:** Stip is "still learning", never scolded; no red cross (magnifier, 👍, stamp); merge with the checkout bill so there is one bill in the world.

### 12. De kegelbaan (The bowling alley) — speelzaal · M — fun-first
- **Why:** fun 5 with a built-in reward animation; the maths chain is complement (pins − standing) → ×value → running total. Source verified: Freudenthal "Kegelen" (10 pins as 4-3-2-1; "one standing = nine").
- **Turn ([09]):** a duck bowler taps "Rol!" (one tap, scripted outcome). Toppled pins are swept away at once, only standing pins remain. Card 1: how many fell. Card 2: pins carry a value tag → points = fallen × value. G5: second throw, chalk board adds the two scores.
- **N & band:** pins = N in rows ≤ 4. G3 N=10, 3 standing → 7 · G4 N=8 (3-3-2), value 5, 5 fell → 25 · G5 N=9, value 8, 7 fell → 56; second throw 5 → 40; total 96.
- **Card:** "🎳 Hoeveel kegels vielen er om?" · "🎳 Hoeveel punten heb je?"
- **Miss:** wings droop; same standing pins; no gap overlay, no recount. ([06]'s variant hides the deck behind a curtain and offers four numbered balls: "Welke bal maakt alle tien?")
- **Watch:** mostly a bond skin (depth 3), overlaps bedden/oogst; fallen pins must vanish or the answer is countable on the floor.

---

## 2. Next tier — cheap quick wins (S)

- **De koekjestrommel** (keuken pantry; [04]) — "how many days will the tin last?" T = k·N·D. G3: 3 animals × 1 = 3/day, tin 12 → 4 days · G5: 6×3 = 18/day, tin 100 → 5 days, 10 left. The time-lapse plays **only after a right answer**. "📅 Hoeveel dagen gaat dit mee?" From Stardew's hay loop (stardewvalleywiki.com/Hay).
- **Groepsfoto** (tuin; [03]) — a duck photographer; animals shuffle into equal rows; strip of four with exactly one divisor; photos hang on the reception wall as souvenirs. T = 2N. "📸 Even lange rijen: hoeveel per rij?" Fun 5, deeltafels/roosterpatronen.
- **Schatpot** (receptie/kraam; [01][06][08][09], four finds) — estimation against a reference tray of 10 (100 at g5); options ≥ ×2 apart so exactly one is nearest; exact count only after a right answer (piles of ten). "🍪 Ongeveer hoeveel koekjes?" Fills the *schatten* row; fun 3.
- **Alle lichtjes aan** (receptie wall; [02], echoed by [01] gastenteller and [03] nachtwacht) — a 2×5 lamp board = the rekenrek/tienframe as a prop: "💡 Hoeveel kamers zijn nog vrij?" Bridging ten; fades with the band. S, contract fit 5.
- **Het kijkluikje** (gang; [09]) — a door hatch opens 2 s on sleeping animals laid out 5+3 / two ten-frames / 3 rows of 9 (subitising; Rekenweb Flitsbeelden). Count-along after success. Owner call: unlimited peeks (allowed for memorisation items).
- **Torenwedstrijd** (speelzaal; [07]) — build a tower "3 hoger dan Bello" / "twee keer zo hoog" (the Dutch "Metropool" g4 task); additive and multiplicative comparison from a counted crate.
- **Tafels bij elkaar** (feestzaal/speelzaal; [03]) — push tables together: each join adds 2 seats (2t+2); how many tables for 12 animals? Then the inverse. The child drags t tables (0–14 possible, so not brute-forceable). From NRICH "Arranging the Tables" (nrich.maths.org/problems/arranging-tables). Growing-pattern domain.

## 3. Next tier — larger / conditional (M–L)

- **Bello's schatkaart** (tuin; [07], + [01] Routekaart, [08] Schatgraver) — arrow plates on a stone field, "🗺️ Waar komt Bello uit?", then "how many steps in total?"; g5 loop cards "3× (2↘ 1↙)". Fills the *route* row (SLO g4 "route beschrijven", kerndoel 14A/15C; DWiG 4B p. 61 arrow-string route). **Letter-number coordinates are OUT** (SLO fase 3 / groep 7). Egocentric left/right only as a second round.
- **Melkrondje / Ranja-tap** (keuken / zwembad terrace; [01][04]) — *inhoud*: fill a measuring jug (g4 natural cups "zes bekertjes", g5 litre/ml, 1 l = 1000 ml — no dl). Nothing touches this row today.
- **De Modeshow / Verkleedfeest** (speelzaal; [05][08]) — hats × scarves = outfits (a+b is the classic slip), then dress N guests differently, catwalk parade. Dress-up leads every Dutch girls' portal ([08]); the real cost is attachment points on 4 animal kinds × 15 poses (cheap fallback: coloured bow + collar). SLO does not name combinatorics — anchor = roosterpatronen.
- **Eendjes vissen** (tuin kermis zone; [06]) — each of N guests fishes one duck with a hidden number; add the N numbers; prijzenplank by tier. Fun 5, depth 3.
- **Het uitje / Sjouwploeg / Kofferband** (voorplein; [03][05]) — "how many trips?" (ceiling division; NAEP army-bus item: only ~1 in 5 children round up) and the Pikmin crew ("which two parcels can the whole crew lift?"). Overlaps the planned bagagelift and voerkar's remainder → build as second rounds of those, or as one voorplein arrival scene.
- **Trapje en piramide / Bouwtrap / Blikkenpiramide** (speelzaal/tuin; [06][07][09]) — 1+2+3+… growth (crate opens only after the right total; kermis cans stacked as a triangle). Low curriculum anchor (triangular numbers are *not* a tussendoel) → sell it as adding several addends + growth patterns.
- **De Dierenshow** (tuin; [08]) — judges' paddles above each contestant; add per contestant, compare, podium. Participation rosettes + rotating classes so every animal wins one.
- **Lapjesdeken** (bedrooms; [07]) — colour half/quarter of a quilt's patches; the quilt stays on that guest's bed (persistent decoration). Needs `Rooster`.
- **Wie zit er nu binnen? / Hotelbus** ([09][01]) — running totals of animals in/out. Contract-risky ([03] kill list: after a miss the information is gone): only with the numbers persisting on an object and/or a free replay as a memorisation item.
- **Doosjes vullen** ([02]) — "which box size divides T?" with "🚫 Past niet" sometimes right (Zombie Division's trick to defeat "always pick X"). Division is already well covered — steal the trick for tobbe/voerkar instead.
- **Luikjes dicht** (kas vents; [06]) — Shut-the-box partitions of a dice total. Depth 5 but the weakest contract fit (many valid answers, trial and error possible): only with no running total and exact-only feedback.
- **Pony as a fifth guest kind** ([08]) — strongest Dutch-girl appeal found (Mijn Manege, Star Stable, Whisper); maths comes free (4 hooves × N, hoefijzers, hay bales). Effort L (new animal model).
- Dropped for cost or fit: carousel with 2–3 step-size composition ([02], L, heavy UI), Ganzenbord/honderdveld floor mat ([06][01]; [07] shows RekenWeb documents a right-vs-down confusion, 100 tap targets, duplicates sleutels), dice-net folding ([07], L, g5–6), Expreslift ([03], L).

---

## 4. Shared engines & primitives — build once, skin many

| primitive | serves | note |
|---|---|---|
| **`Kring(n)`** — N seats on an iso ellipse + `volgende(i)` | #2, later wekker-style rings | [07]; hop a prop between *seated* animals (no rotating baked plate) |
| **`Stapel` + `Hoogtekaart` + `Vul-tot-hier`** — counted stack in fives (colour per five), one 2-D int array driving wall plan/built stacks/mini-plans, one tap fills a column from below | #5, Torenwedstrijd, Trapje, oogst, was | [07]; tap-to-fill avoids 60 single drags |
| **`Rooster` (tile-grid hotspot reporting (col,row))** | #5, #7, Lapjesdeken, Bello's kaart | button layer caps ~16 hotspots/room + 0 % overlap rule → a grid must be ONE hit-rect ([07]); ordinals "rij 2, plek 3" only |
| **weighted-sum engine** (counts × values, sets, tier) | #6, Eendjes vissen, Mikado colour legend | [06] |
| **operation object** (gate/machine with a tag; forward + inverse) | #10 | [05][09] |
| **`Route`** (steps/turns/repeat → floor points for `World.stappen`, arrow plates as voxel sprites, not glyphs) | Bello's kaart, check-in walk | [07] |
| **prijzenplank** (prize shelf by score tier, always a prize) | #6, kraam, meubels, all kermis games | [06] |
| **`spelletjeskast`** (one hub prop, shelf items = notice-board targets) | speelzaal | [06]; keeps one room from turning into ten buttons |

Any single game needs its own generator in its own file (as `sleutels` does) — the frozen `core/sommen.gd` stays untouched.

## 5. Mechanics library — upgrades for the 12 built games

1. **Count-along after success** ([09], Freudenthal: one-by-one counting is the child's "emotionele zekerheid"): after every *correct* answer the animals count the set out in visible groups of five/ten. Never after a miss.
2. **Structure-first layouts** ([09][07]): rows of five, ten-frames, dice patterns, 4-3-2-1 (voerkar bowls, coins, beds); scatter only in higher bands.
3. **"🚫 Past niet"** ([02]): "none fits" is sometimes the right answer in tobbe/voerkar → forces evaluating every option.
4. **Prijzenplank / diploma walls / mozaïekmuur** ([06][08][07][01]): kermis rule "higher score = nicer prize, always a prize"; participation-based tafel/zwemdiploma unlocking a free-play toy (never a gate); each finished turn places one voxel tile on a reception wall. Literal "maths buys better".
5. **Gastenboek with silhouettes** ([08]; also ANALYSIS P1-7): the collection spine that answers the growth-loop dead end — guest kinds/poses/souvenirs as "?" silhouettes, guests arrive when *conditions* are met (never on a clock; nothing expires).
6. **Weather sets k** ([04]): a sun/cloud sign above a room sets the per-animal amount 1/2/3 (voerkar, kraam) → T = k(weather)·N with the number on a sign.
7. **Two hop sizes** on hinkel/zwembad ([02][05], Wuzzit): pick hops of 3 or 5 to land exactly (14 = 3+3+3+5, unique); no stars-for-fewest-moves.
8. **Free-space / carry limit** ([03][05]): "only what fits moves, how many are left?" in tobbe/kraam/gieter; **limiting ingredient** in voerkar (a bowl needs a biscuit AND a carrot).
9. **Fence-post** ([03]): 7 stones have 6 gaps — ask jumps, not stones (hinkel/zwembad).
10. **Target-first flag** ([02], Sushi Monster "work backwards"): the goal is an in-world object with the number before the first tap.
11. **Somwolk / Cijfers modes for sleutels** ([01], Rekentuin): "which of these sums gives 17?"; "make 17 from the key numbers"; bakery-ticket queue for place-value ordering ([04][09]).
12. **WarioWare pacing for `Hotel.avondronde()`** ([09]): five 10–20 s micro-tasks from five different formats, then one "baas" of three linked steps with no time limit (verified WarioWare boss structure; no lives, no speed-up).
13. **Boomerang guests** ([01], Bingel/Leitner): a returning regular brings back a fact type the child missed a few days ago. **Every ten coins earned unlocks a toy** ([09], Numberblocks).
14. **Seasonal skins that never expire** ([06][08]): **Dierendag Sun 4 Oct 2026** (bunting, a knuffel guest, a treat-sharing turn on voerkar/tobbe/bedden — days of work) · Sint-Maarten 11 Nov (halve the cloak; tables × doors) · Sinterklaas 5 Dec (shoe with a mixed treat count, strooigoed to estimate; keep to Sint/shoe/treats, leave out the Pieten) · Koningsdag vrijmarkt (kraam + schatpot + sjoelbak) · Pasen (eieren zoeken).

## 6. Rooms & zones to add (all as zones inside existing rooms — no new door graph)

- **Speelzaal → the arcade hub:** seesaw, cushion ring (parcel), sjoelbak, bowling lane, dress-up corner, block site — but it would carry 6+ games, so use the `spelletjeskast` hub and keep half of them elsewhere.
- **Keuken:** *bakhoek* (oven, recipe board, cake stand) + *voorraadkast* (tin, sacks) host #1, #4, koekjestrommel, Melkrondje; keeps the kitchen from becoming one crowded room ([04]).
- **Tuin:** *kermis zone* next to the kraam (duck pond, cans, jar, prijzenplank), *salon stool + boot crate*, *heggenlaan* (hedge gates), *photo corner*, stone field for Bello.
- **Receptie:** booking board, Stip's desk, estimation jar, gastenteller (a live rekenrek: beads = guests / free beds; [01]), photo wall.
- **Kas:** calendar corner, roof vents, watering can. **Zwembad:** *ranja-terras* kiosk. **Voorplein:** bus stop + delivery van + luggage belt as one arrival scene. **Gang:** kijkluikje doors.

## 7. Contract lessons (rules of thumb the reports converged on)

1. **Commit first, then watch.** The child picks the number/gate/animal; only then does the world play out. Success plays in full; **a miss plays at most the first beat and stalls** — never the landing seat, the leftover crowd or the shortfall ([05][06]).
2. **Reveal only after a right answer** (counts, groups lighting up, exact totals, time-lapse, ghosts). Zombie Division does the same: right → ghosts carrying the quotient; wrong → nothing to read off ([02]).
3. **Neutral feedback:** a symmetric wobble, not a tilt; no warmer/colder; nothing highlighted. Higher/lower "guess my number" is rejected outright — its whole mechanic is feedback after a wrong guess ([09]).
4. **Prefer exact production over a strip.** A strip of four is 25 % guessable (≤ 3 misses, and `State.tel` first-try credit absorbs it). "Drag exactly T from a counted source, then commit" (0–14 possibilities) cannot be brute-forced ([03][08]).
5. **Distractors are classic slips** (a+b for a×b; off-by-one; forgot r; days for nights). Estimation options ≥ ×2 apart so exactly one is nearest.
6. **Info must persist or be replayable.** Running totals that play out and vanish make a retry a blind guess ([03]); numbers go on an object, or a free replay is allowed for pure memorisation items.
7. **Evidence for your no-help rule** ([02][01]): a productive-failure meta-analysis found scaffolding during problem solving no better than none; a Chilean grade 3–4 study (three tries, answer never shown) learned as well as one try + answer (both from summaries or one small study); Snappet also gives no tip after a wrong answer. Gains are larger for older pupils, so evidence for 6-year-olds is thin.
8. **Intrinsic integration works** ([02], Habgood & Ainsworth 2011, tecfa.unige.ch/…/Habgood_Ainsworth_2011.pdf): maths-as-mechanic 58 % vs 41 % (quiz between levels) vs 38 % (control) on the delayed test, equal for girls and boys; children chose the intrinsic version 75.7 vs 10.3 minutes. Small n; intrinsic children were *less* accurate inside the game (57 vs 67 %) because game demands masked the maths → keep dexterity at zero.
9. **DragonBox Big Numbers already runs your loop** (maths → trade → outfit homes; [02]); Common Sense flags its 30+ second waits → keep idle waits under ~30 s.
10. **Dark patterns to keep out** ([08]): Krahl 2025 found emotional pet-guilt tactics in 65 % of 20 popular children's apps; Prodigy showed 16 membership ads against 4 maths problems in 19 minutes. The report's one caution for your own `Ui.misser`: keep the disappointed animal short and silent afterwards and never at exit — your call.

## 8. Flags to verify before building

1. **Comma money at groep 5?** `IDEAS.md` and [01]'s SLO table say groep 5 ("4,95; wisselgeld van 50"); [08] read the same tussendoelen as *end of groep 6*. Unresolved — check the SLO PDF (pp. ~99–101) before extending kraam/rekening or Stip's g5 line to €4,95.
2. **Tables in groep 4.** [01]: Semsom (written for the new kerndoelen, in force since 1 Aug 2026, transition to 2031) teaches *all* tables 1–10 in groep 4, "óók 6, 7, 8 en 9" — that contradicts SLO 2017 and the frozen band rule (g4: 1,2,3,4,5,10). Watch item; the frozen core is not touched by anything here.
3. **Coordinates** (letter-number) are SLO fase 3 / groep 7 → out of every treasure-map idea; only relative routes.
4. **Combinatorics** (outfits) is not named in the SLO pages read; anchor = roosterpatronen / kleine producten.
5. **Thermometer/temperature, km/dm, percentages** are groep 5–6+ (temperature drags in negatives) → no spa-thermometer, walking-route km games.
6. **Fractions beyond ½ and ¼:** [01] says groep 6+, SLO kerndoel 26 lists derden/achtsten at groep 5–6 — stay with ½ and ¼.
7. **Even/oneven** is already built (`sleutels` band-4 `evenoneven`) — no new game for it.

## 9. Rejected (with the reason)

- **Guess-my-number / hot-cold, Mastermind/Bloemencode, Zoombinis rule discovery, Minesweeper as-is, Mystery-lock combination dials** — feedback-driven guessing *is* the help-after-a-miss the contract forbids ([09][05][01]).
- **Timers, lives, scoreboards:** WarioWare speed-up, Big Brain Academy scoring, Brain Age, Rekentuin timers and coin loss, Sushi Monster's angry monster, Addimal Adventure speed rounds, Wuzzit's fewest-turns stars, Pizza Palace lives, Dress to Impress's 360 s timer.
- **Slice Fractions' hint after three tries** and Addimal's gold/green/red blocks by attempt.
- **Circular boards for magnitude** (Mens-erger-je-niet, spiral Ganzenbord) — Siegler & Ramani.
- **Abstract symbol grids** (Kakuro, Sumplete, number pyramids, Picross): nothing in the world carries the sum.
- **Nets alone, tangram/pentomino packing** (many solutions, drag-until-it-fits), **Nim**, **Battleship**.
- **Gambling/pressure formats** (daily spin wheels, random eggs, hourly stock rotation, Neopets stock market), **guilt mechanics** (Tamagotchi, Talking Tom), **battle-with-maths-gates** (Prodigy).
- **Stand-alone take-a-number / stamp card / guest card** — duplicates sleutels/oogst/bedden; kept only as enrichments.

## 10. Suggested order & questions for you

**Order:** (0) **Dierendag skin, before Sunday 4 Oct** — a seasonal re-skin of voerkar/tobbe/bedden, no new maths. (1) Build the shared primitives first: `Kring`, `Stapel`/`Hoogtekaart`, `Rooster`. (2) **#1 + #4 together** (one set of kitchen assets), then **#8** (S quick win) and the koekjestrommel. (3) The speelzaal batch **#2, #3, #5, #6, #12** behind one `spelletjeskast`. (4) **#7 + #11** once `Rooster` exists and the bill/desk are settled. (5) Pilot every turn with a real 6–9-year-old before scaling: isometric arrows, hidden-cube plans, egocentric left/right and the Stip tone are the flagged unknowns.

**Questions:** which of the six open curriculum rows matters most to you (breuken · inhoud · kalender · route · bouwsels · schatten)? · Is a *symmetric wobble* an acceptable world reaction on a miss (#2, #3)? · Free replay of a peek for memorisation-style items? · Comma money at groep 5? · Pony as a fifth guest kind?

## 11. Key sources (opened by the agents unless noted)

Dutch curriculum & method: SLO Tussendoelen 2017 (slo.nl/publish/pages/3176/tussendoelen-rekenen-wiskunde-po-2017_1.pdf) · SLO Inhoudslijn (slo.nl/publish/pages/14511/inhoudslijn-po-rekenenwiskunde_meetkunde12-2019.pdf) · TULE (slo.nl/thema/meer/tule/rekenen-wiskunde) · Freudenthal "Structureren helpt" (fisme.science.uu.nl/toepassingen/01042/documents/katern_structureren_helpt_lessen.pdf) · RekenWeb groep 4 (fi.uu.nl/rekenweb/webschool/documents/groep4.pdf) · Rekentuin games (oefenweb.nl/wp-content/uploads/2021/04/Spellen_Rekentuin_2021.pdf).
Research: Habgood & Ainsworth 2011 (tecfa.unige.ch/tecfa/teaching/BSEP/articles/Habgood_Ainsworth_2011.pdf) · Siegler & Ramani 2009 (siegler.tc.columbia.edu/wp-content/uploads/2019/02/sieg-ram09.pdf).
Games & lessons: Sjoelen (nl.wikipedia.org/wiki/Sjoelen) · Kalah (en.wikipedia.org/wiki/Kalah) · mancala lesson (learnmathwithgames.com/2018/06/08/mancala) · eendjes vissen (boerenkermis.nl/de-attracties/eendjes-vissen; jufanke.nl/thema-kermis-pretpark-kleuters) · NRICH tables (nrich.maths.org/problems/arranging-tables) · Function Machine (denisegaskins.com/2008/05/13/game-function-machine) · Hands-On Equations (borenson.com/help/what-is-hands-on-equations) · Bee-Bot guide (asset.pitsco.com/sharedimages/resources/beebot-earlylearningactivityguide.pdf) · Pikmin pellets (pikminwiki.com/Pellet) · Bear and Breakfast cooking (gamerant.com/bear-and-breakfast-complete-cooking-guide) · hotel tape chart (webrezpro.com/getting-know-webrezpro-interactive-tape-chart) · Stardew hay/calendar (stardewvalleywiki.com/Hay, /Calendar) · Papa's Pizzeria (culinaryschools.org/kids-games/papas-pizzeria) · Webkinz Pizza Palace (webkinzguide.com/wiki/Pizza_Palace) · Dress to Impress (en.wikipedia.org/wiki/Dress_to_Impress_(video_game)) · Dutch girls' game portals (elkspel.nl/meisjes; kinderspelletjes.nl/meiden) · DragonBox Big Numbers review (commonsensemedia.org/app-reviews/kahoot-big-numbers-dragonbox) · Numberblocks Hide and Seek (apps.apple.com/qa/app/numberblocks-hide-and-seek/id1328950963; store blurb only) · Dierendag (nl.wikipedia.org/wiki/Dierendag).
