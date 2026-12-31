# Tien kamers, tien hoge spellen — het ontwerp (2026-12-31)

Owner: "Ik wil ook graag 10 nieuwe maps voor de nieuwe spelletjes. Probeer eerst online research te doen naar inspiratie en
overleg ook voor inspiratie met een Fable5.2 agent. Gebruik daarna 10 of meer agents om de 10 nieuwe maps met spelletjes te
developen."  The design below is Fable 5.2's (`tmp/maps/FABLE.md`), from a brief with the research (`tmp/maps/OVERLEG.md`); the lead changed the
tower, two games (`peilglas`, `torenklok`) and the size of the picture.  Child text is Dutch, the rest English.

## What the research decided
- The maths must BE the move, not a card beside a scene: Habgood & Ainsworth (2011, "Zombie Division") found more learning and about seven
  times as much free playing time for the version whose core move was the sum.  <https://shura.shu.ac.uk/3556/1/Habgood_Ainsworth_final.pdf>
- Fingers of 6–8: tap, swipe, simple drags; targets of 2 cm; always a tap beside a drag; forgiving drop zones (Nielsen Norman Group).
  <https://www.nngroup.com/articles/children-ux-physical-development/>
- SLO tussendoelen eind groep 4 / 5 that the fifty games hardly touched: ordering numbers, number rows that go on, analogue ↔ digital time, a picture
  graph with a legend, unit fractions and more.  <https://www.slo.nl/publish/pages/3176/tussendoelen-rekenen-wiskunde-po-2017_1.pdf>
- Numbers as things with a size (DragonBox Numbers), exact physical effect (Slice Fractions), no clock (Motion Math's flaw was that speed won).

## For all builders
- **THE ACT of each game is fixed**: tap the passenger, tap the suitcase, tap the hold, tap the lamp, the finger on the corner cell, tap the ring,
  slide the water, spin the wheels. It may NOT be replaced by answer buttons. In the two written games (`aftellen`, `tonnen`) every written number moves
  something at once, and big.
- Upright, a `beeld` question has a picture of about 360 × 450 units in a Chrome tab (565 on the full screen); a `getal` question has 352 × 310. The
  design below was made for 318 high: where it says "tray in the panel", the tray is the FOOT OF YOUR PICTURE; where it says six rows at most, that
  still holds for tappable rows in the tab.
- Whatever the right answer reveals appears only after it. A wrong act may be played out only where the design says so, and without a number.
- `beurt.gd` proves itself: exactly one right answer (or a `juist` that says which acts are), every N 1…8 × 60 days × 3 turns × both bands.
- The payoff ride takes 2–4 s; its last frame is a picture worth showing.

## The tower (built by the lead)
| floor | rooms (the lift's room first) |
|---|---|
| 8 | **raketbasis** 140 ⭐ |
| 7 | **berghut** 130 |
| 6 | **klokzolder** 120 |
| 5 | **glijbaan** 110 |
| 4 | dakterras 80 → **kermis** 90 → **circus** 100 |
| 3 | speelzaal 52, muziekkamer 65 |
| 2 | winkels 40 |
| 1 | gang, kamer1, kamer2, keuken, bakkerij 22 |
| 0 | receptie, tuin, zwembad 4, kas 9, postkamer 15 |
| K | wasserij 30 → **kelder** 35 → **badhuis** 46 |
| K2 | **liftkamer** 12 → **aquarium** 19 |

The nine old thresholds stayed; four new rooms open between them, six above the roof. Fable hung the slides behind the pool and the circus behind the
music room; there was no wall for another door, so the slides start on a floor of their own and the circus stands behind the fair.

## The staff
liftkamer: vos, monteur (blue overall, spanner) · kelder: varken, sjouwer (flat cap, leather apron, sack truck) · badhuis: poes, badjuf (bathrobe, towel
turban) · glijbaan: gans, glijbaanwacht (whistle, red cap, waves "go") · aquarium: konijn, duiker (wetsuit, mask on the forehead) · circus: varken,
spreekstalmeester (red tailcoat, bow tie, top hat) · kermis: vos, kermisbaas (striped jacket, straw boater) · klokzolder: konijn, klokkenmaker (waistcoat,
monocle) · berghut: hond, reddingshond (small barrel on the collar, red scarf) · raketbasis: gans, vluchtleider (headset, clipboard).

## The ten

### `liftkamer` — De liftkamer · game `uitstap` "Wie stapt uit?"
- **Room** (floor −2, lift room; door to the aquarium): brass gear wheels on the back wall, the lift winch with cables through the
  ceiling, a glass shaft, pipes, a workbench. Life: gears turn, a steam puff, every ~20 s the counterweight
  slides down the glass shaft, lamps blink. A child goes there to see how the lift works.
- **Turn.** Board = cross-section of the shaft (travelling window). Below: the cabin, large, with FOUR
  passengers side by side (≥ 66 wide each), each holding a key tag with a room number. Above: the next landing
  door, its plate blank. The child taps the passenger with the lowest number → the cabin rides up one stop (the
  window scrolls), the door opens, its plate now shows the number, the passenger steps out and waves. Again with
  three, again with two; the last one gets out by himself. 3 maths acts, 0 other.
- **Maths is the mechanic:** the order of the numbers IS the order of the floors; the cabin climbs to each number.
- **Wrong:** the cabin does not move; the tapped animal steps to the shut door, is sad, steps back. Same four.
- **Tall:** (a). Height = size of the number; after the last stop the empty cabin drops back past the four
  doors with their waving animals: a sorted number line from bottom to top.
- **Band 4** (always 4 passengers: guests by day rotation, filled up with bellhops): tens digit
  t = 3 + ((N + day) mod 5), units u > t by day; tags `tu`, `ut` (mirror), a sum across the ten just beside
  `tu`, a product between. N = 5: `58 + 8`, `67`, `8 × 9`, `76` → 66, 67, 72, 76. No two equal.
- **Band 5:** to 1000 with a nought: `305`, `400 − 70`, `350`, `6 × 60` → 305, 330, 350, 360.
- **Distractors (they are the other passengers):** mirrored digits, a nought in the wrong place, a sum that
  starts big but is small (`81 − 9`), a product of small digits that is big.
- **Card:** `🛗 Wie stapt nu uit?` + `Het laagste getal gaat eerst.` **Free:** the cabin bell (ding).
- **Strand:** getalbegrip — vergelijken en ordenen (thin SLO). Guess odds 1/4, 1/3, 1/2: the dutje covers it.

### `aquarium` — Het aquarium · game `peilglas` "Het peilglas"
(Fable's reserve for `kijkglas`, worked out by the lead: taller, with numbers, and a fraction as a height is what no game has.)
- **Room** (floor −2, door in the liftkamer): dark blue, a glass tank over the whole back wall, corals, a jellyfish lamp, a
  touch pool. Life (`achter`): voxel fish cross the tank, bubbles rise, light ripples on the floor, a turtle passes slowly.
- **Turn.** Board: one tall glass, as high as the picture allows, with marks in EQUAL parts on its side and no number at any
  mark. On top a tap; beside the glass a bucket with fish who look up impatiently, held by the animal of the turn.
  1. `beeld`: a sign with a drawn fraction (3 over 4, large, with its bar) — the child slides the water level (or taps a mark)
     → on letting go it is judged. The level snaps to the marks.
  2. `getal`: a sign on top of the glass says what a full glass holds, `vol = 80 liter`; the water stands at ¾ →
     `💧 Hoeveel liter zit er nu in?` → 60, written.
  3. `beeld`: the reverse: the sign shows `30 liter`, the glass still holds 80 when full: slide to the mark for it (3 of 8).
     The number of marks is another than in 1 (8 instead of 4), so it is not the same place.
- **Maths is the mechanic:** a fraction is a height of a bar cut in equal parts, and that part of a quantity is the water in it.
- **Wrong:** the water that was put in runs out again through the drain (gloop), the fish pull in their heads. Not a word, and
  the right mark is never shown. **Right:** the water settles with a wave, the fish jump in one after the other (plons, plons),
  swim a round and blow bubbles; at the end the turtle comes too and the glass is full of life.
- **Tall:** one bar over the whole height; every mark is a level.
- **Band 4:** the fractions ½, ¼, ¾ — on a glass with 4 or 8 marks (½ on 8 marks = the fourth); the full glass L = 4·(N + 6 +
  day mod 5)… rounded so that the part is whole and L ≤ 100: 40, 60, 80, 100 more often than not. **Band 5:** ⅓, ⅔, ⅕ … ⅘, ⅛ … ⅞ on
  a glass whose number of marks is a multiple of the denominator (⅔ on 6 marks), L to 1000 (`600 liter`, ⅔ → 400).
- **Known mistakes (distractors of the number card):** the numerator as marks (¾ → the third of eight), the unit part only (¼ of
  80 = 20 for ¾), what is left over (20), the denominator subtracted.
- **Cards:** `💧 Vul het glas tot het bordje.` · `💧 Hoeveel liter zit er nu in?` · `💧 Vul 30 liter in het glas.` **Free:** a tap on
  the tank: the fish come and look. **Strand:** breuken.
- Marks ≥ 40 units apart upright (≤ 8 marks); on a lying screen fewer marks when they do not fit (the sum chooses the number of
  marks from a list; pick the largest the picture can hold is NOT allowed — the sum may not depend on the screen: keep ≤ 8 and make
  the snap forgiving).

### `kelder` — De bagagekelder · game `koffertoren` "De koffertoren"
- **Room** (floor −1, doors to the wasserij and the badhuis): brick vaults, suitcases stacked to the ceiling, a conveyor belt, the goods
  lift cage against the back wall. Life: the belt carries a stickered suitcase round, a label flutters, a
  hanging lamp swings. A secret cellar full of colour.
- **Turn.** Board = the open cage seen from the front, a red line at its top, a plate `85 cm`. One suitcase
  (tag `40`) is already in. Tray in the panel: five suitcases, each as tall as its number, tagged. Tap a
  suitcase → it hops on the stack. No running total anywhere. Stack = line: the door slides shut, bell, the
  cage rides up (scroll) and the bellhop upstairs unloads. 2 maths acts on band 4, 3 on band 5.
- **Maths is the mechanic:** numbers are lengths (DragonBox); the sum is a height; exact = flush. The eye
  narrows it down (27 or 37?), 1 cm is under 3 units, so the last step must be calculated.
- **Wrong:** a case that pokes over the line bumps and everything the child placed slides back. When nothing
  left in the tray fits the gap, the door tries to close, the stack rattles, same result. Never a number.
  A stacked case can be tapped back to the tray (`vrij`).
- **Tall:** (b) + (a). Tray at the thumb, tower above, the ride up as payoff.
- **Band 4:** H = 55 + 5·N + (day mod 5) (60…99); given a by day; need = H − a; exactly ONE pair of the tray
  makes it, across the ten. H 85, in it 40, tray 27, 18, 28, 19, 37 → 27 + 18.
- **Band 5:** H = 150 + 20·N + 10·(day mod 5), empty cage, three of five: 240 ← 85 + 65 + 90 (tray also 75, 95).
- **Distractors:** partner ± 1, partner + 10 (forgotten carry), a pair that makes need ± 1. The generator
  proves there is exactly one fitting subset (pairs AND triples).
- **Card:** `🧳 Welke koffers maken de lift vol?` + `De lift is 85 cm hoog.` **Free:** tap the belt: a suitcase rides by.
- **Strand:** plus-min (aanvullen, handig combineren).

### `badhuis` — Het badhuis · game `mozaiek` "Het mozaïek"
- **Room** (floor −1, door in the kelder): a round steaming tub, wooden buckets, rolled towels, lanterns, rubber ducks,
  a half-tiled wall. Life: steam curls, bubbles, a drip, a duck bobs.
- **Turn.** Board: the wall strip between two pillars as a grid 5 wide × 7 high (cells ≥ 60 × 43), a fixed
  shell tile in the bottom-left corner, a crate with a plate `28`. The child puts a finger on the cell that
  becomes the opposite corner; while the finger is down an outline follows it (no number); on release it is
  judged. Right: the tiles are laid row by row from the floor (4, 8, 12 … 28 beside the rows), a mosaic fish
  appears. Two walls a turn. 2 maths acts.
- **Maths is the mechanic:** the array IS the product; the child must find a × b = T inside 5 × 7.
- **Wrong:** the outline stays a moment, the tiler shakes his head, no tile is laid (laying them would show
  too many or too few). Release outside the wall = nothing, no miss.
- **Tall:** moderately, (c): rows stack upward and the count climbs. Seven rows of 43 lean on the outline.
- **Band 4:** a = 2 + ((N + day) mod 4), b = 4 + (day mod 4), T = a·b on the crate (`28` → 4 × 7; both
  orientations that fit are right); wall 2 has another T.
- **Band 5:** T as a product that does NOT fit the wall: `2 × 14`, `3 × 8`, `2 × 9`, `3 × 10`, `2 × 12` →
  4 × 7, 4 × 6, 3 × 6, 5 × 6, 4 × 6 (re-cutting a product).
- **Known mistakes:** sides that ADD up to T instead of multiplying, one row too few or too many, on band 5
  the given factors themselves (a corner on the wall's edge).
- **Card:** `🟦 Welke rechthoek heeft 28 tegels?` (band 5: `… heeft 2 × 14 tegels?`) **Free:** a duck in the tub squeaks.
- **Strand:** tafels omgekeerd / oppervlakte. 35 cells, 1–2 right: nothing to guess.

### `kermis` — De kermis · game `kopvanjut` "Kop van Jut"
- **Room** (floor 4, a gate in the dakterras's railing, a second gate to the circus, night roof): strings of lights, a small Ferris wheel, a carousel horse,
  a popcorn cart, three high strikers. Life: the wheel turns, the lights chase, a balloon drifts off, fair music.
- **Turn.** Board: three strikers side by side, six lamps each (cells ≥ 95 × 46), a bell on top, a plate
  `💡 = 7`. Tower 1 is lit to lamp 4 with no number: the child WRITES its points (4 × 7 = 28: reading a
  picture graph). Towers 2 and 3 have an animal with a ticket (`42`, `21`): the child TAPS the lamp the puck
  must reach → the hammer falls, the puck flies there, the lamps light one by one with rising tones
  (7, 14, 21 …), the bell rings. 3 maths acts.
- **Maths is the mechanic:** a bar of a graph is a height, the legend turns a number into a height.
- **Wrong (tap):** the puck rises to the tapped lamp, nothing lights, it drops with a soft "poef".
- **Tall:** (c). Three columns of six.
- **Band 4:** legend L = N + 2 for N ≥ 4 (6…10), for N ≤ 3 one of 2, 5, 10 by day; scores L × k, k in 2…6, all different.
- **Band 5:** L from [12, 15, 20, 25, 50]: 150 points at `💡 = 25` → lamp 6; read 5 lamps of 25 → 125.
- **Distractors:** k ± 1, a digit of the score as the height (42 → lamp 4), lamps counted as points (4), L + k.
- **Cards:** `🔔 Hoeveel punten zijn dit?` · `🔔 Hoeveel lampjes voor 42 punten?` + `1 lampje is 7 punten.`
  **Free:** the bell of a finished tower.
- **Strand:** grafieken — beeldgrafiek met legenda (thin SLO), with delen/tafels inside.

### `circus` — Het circus · game `tonnen` "De tonnentoren"
- **Room** (floor 4, behind the kermis): red and yellow tent cloth for walls, a sawdust ring, a trapeze, painted
  drums, a cannon, spotlights. Life: the trapeze swings, a spotlight sweeps, bunting waves, juggling balls
  bounce on a stand.
- **Turn.** Board: a pyramid of circus drums: three numbered at the base, two empty above, one with a star on
  top. Every drum is the sum of the two it stands on. The lit empty drum is asked; the card's sum line carries
  it (`17 + 26 = ▢`). Written → the drum drops into place with a boing, its number painted on. Left, right,
  top (the top is the sum of the child's own two answers). Then the animal climbs the drums, stands on the
  star in the spotlight, the ring applauds, he jumps into the net. 3 maths acts.
- **Maths is the mechanic:** each answer is a storey resting on two numbers; no sum, no storey to climb.
- **Wrong:** the drum does not come; `Ui.misser`.
- **Tall:** (c) as a picture, and the climb is the payoff. A number wall grows upward by its nature.
- **Band 4:** base x, y, z with y = 11 + ((N + day) mod 14), both lower sums across the ten, top
  x + 2y + z ≤ 100: 17, 26, 18 → 43, 44 → 87. Every third day the MIDDLE base drum is empty and the left one
  above is given: `17 + ▢ = 43`.
- **Band 5:** the same to 1000: 175, 240, 160 → 415, 400 → 815; the empty base drum more often.
- **Distractors (buttons):** the carry forgotten (33), ± 10, the difference instead of the sum, at the top
  x + y + z (61).
- **Card:** `🥁 Welk getal komt op de ton?` + `Tel de twee tonnen eronder op.` **Free:** the clown's horn.
- **Strand:** plus-min (over het tiental; tot 1000). The Dutch "rekenmuurtje": no game has it.

### `glijbaan` — De glijbanentoren · game `glijden` "Glijden maar!"
- **Room** (floor 5, lift room, outdoors under a blue sky of its own, `lucht`): the start of the slides, higher than
  the roof: a wooden tower with stairs, coloured tube slides that go down over the edge, a splash pool, a giant bucket. Life: the bucket fills and tips every ~15 s, water runs down the tubes, a float drifts.
- **Turn.** Board: the tower from the front. One slide with two forks; a signpost at each: `< 45 ⬅ ➡ > 45`,
  further down `< 65 ⬅ ➡ > 65`. Three pools below; a friend waits in one. Tray in the panel: three swim rings
  with a number or a sum. The child taps a ring → the animal of the turn rides it down, the gates swing by the
  number, splash. Right pool: both cheer. Three rounds, new rings, the friend in another pool. 3 maths acts.
- **Maths is the mechanic:** the number falls through two comparisons; < and > decide the way, gravity does the rest.
- **Wrong:** he slides where THAT ring goes (played out, as zwembad swims a wrong answer), climbs back sad,
  the ring lies in its place again. No value is shown on the way.
- **Tall:** (b) + gravity: top to bottom is the whole point.
- **Band 4:** g1 = 40 + 5·(N mod 4), g2 = g1 + 20; one ring per pool: `6 × 7`, `38 + 19`, `71` with the friend
  in the middle pool → `38 + 19`.
- **Band 5:** gates 250 and 600 (some days a sum on the gate: `< 6 × 50`), rings `4 × 70`, `1000 − 420`, `615`.
- **Known mistakes:** < read as >, a product estimated low, 38 + 19 = 47.
- **Card:** `🛟 Welke band glijdt naar Boef?` **Free:** tap the bucket: it tips.
- **Strand:** getalbegrip — de tekens < en >, schattend rekenen. Risk: it is `post` turned round, and the
  second comparing game beside `uitstap`. If one of the ten must go for overlap, it is this one.

### `klokzolder` — De klokzolder · game `torenklok` "De torenklok"
(Fable called his version, writing the time, one of his two weakest because nothing in it was vertical. Reworked by the lead: the
child spins two tall wheels, as on a phone's own clock, and pulls the bell rope.)
- **Room** (floor 6, lift room): inside the tower clock: the big glass dial seen from behind with daylight through it, big gears, three
  bells, pigeons on a beam, a cuckoo door. Life (`achter`): the pendulum swings, gears turn, a pigeon flutters.
- **Turn.** Board: on top the tower with its large analogue dial; under it, large, a flap display made of TWO WHEELS side by side
  (hours, minutes) that turn up and down — each shows three rows, the middle one is the time that is set; right of them the bell
  rope. The child spins the hour wheel and the minute wheel (slide up/down, or tap the row above / below) and pulls the rope
  (`beeld`; only the rope is judged, turning is a step).
  1. The dial shows a time → set the display to it.
  2. A sign on the tower: `+ 45 minuten` (drawn as a clock with a coloured slice AND the number) → the dial keeps its old time; set
     what the clock will say then.
- **Maths is the mechanic:** the two ways to write a time, side by side; the slice is a duration.
- **Wrong:** the bell only goes "klonk", a pigeon looks down puzzled; the wheels stay where the child put them (no help, no reset).
  **Right:** the bells ring the hour (at most six strokes, swinging), the pigeons burst out of the hatch, a cuckoo comes out for one
  silly second; after 2 the dial's hands run on to the new time.
- **Tall:** dial, bells, pigeons and wheels are one tower; the wheels are vertical by nature.
- **Band 4:** hour h = 1 + ((3·N + day + 5·nr) mod 12), quarters 00 15 30 45 (never 00 twice in a row), 12-hour digits `3:45`; card 2: + 15, 30,
  45 or 60 + 15 minutes, across the hour at least every other turn. Hour wheel 1…12, minute wheel 00 15 30 45.
- **Band 5:** minutes per 5, and a sun or a moon beside the dial for the 24-hour time (`15:20`): hour wheel 0…23; card 2: + 20…95 minutes across
  the hour. The wheels start at a time that is not the answer and not one step from it.
- **Known mistakes:** the hour as spoken ("kwart voor vier" → 4:45), the hands swapped, 5:20 for 15:20, minutes past sixty not turned into
  an hour.
- **Cards:** `🕒 Hoe laat is het op de klok?` · `🕒 Hoe laat is het 45 minuten later?` **Free:** the cuckoo's door. **Strand:** klok.

### `berghut` — De berghut · game `ijswand` "De ijswand"
- **Room** (floor 7, lift room): so high that it snows. A wooden hut open to a balcony with a blue ice wall, icicles, a stove
  with a kettle, skis, clouds below. Life: snow falls, the kettle steams, an icicle drips, snow slides off the roof.
- **Turn.** Board = the ice wall (travelling window), the animal roped up at the foot, a flag high above. Each
  row has three ice holds with a number (≥ 90 × 56), exactly one in the table on the card. Tap it → the animal
  climbs to it, the window scrolls one row. Five rows, the numbers grow with the height. 5 maths acts.
- **Maths is the mechanic:** only a multiple holds your weight (Zombie Division's idea); the table is the route.
- **Wrong:** the hold cracks, the animal dangles on the rope, sad; the hold freezes again. Same three.
- **Tall:** (a) + (c). Every right answer is a step up; at the top he plants the flag and abseils past the
  five lit holds: the table in order.
- **Band 4:** t = [6, 7, 8, 9][(N + day) mod 4], five rising multipliers 2…10 by day. t = 7:
  `40 42 44` · `48 49 54` · `54 56 58` · `62 63 64` · `68 70 72`.
- **Band 5:** the same tables past the ten times and their tens: 84, 91, 140, 210, 420 (`7 × 60`).
- **Distractors:** the neighbour's product (54 = 6 × 9 beside 56), ± 1 and ± 2, the classic slips
  (7 × 8 = 54), never another multiple of t.
- **Card:** `🧗 Welk getal zit in de tafel van 7?` **Free:** tap an icicle: ting.
- **Strand:** tafels — veelvouden herkennen, de omkering.

### `raketbasis` — De raketbasis · game `aftellen` "Aftellen maar!"
- **Room** (floor 8, lift room, the new top, night sky like the dakterras): a rocket as tall as the room allows, a launch tower
  with lamps, a fuel hose, a desk of blinking buttons. Life: steam at the rocket's foot, a windsock, a falling
  star, lamps running up the tower. The goal of the whole hotel.
- **Turn.** Board: rocket left, launch tower right with five number panels from top to bottom: `94 · 87 · 80
  · ▢ · ▢ · ▢`. The card's sum line carries the row with the answer box in the gap. The child writes 73 → the
  panel lights, the hose pumps, the first tank of the rocket fills. Then 66, then 59. Three written numbers,
  then by itself: lamps 3-2-1, lift-off, the board scrolls up through clouds into the stars, the animal waves
  from the window.
- **Maths is the mechanic:** each term is a rung of the tower and a tank of fuel; no row, no launch.
- **Wrong:** the panel stays dark, the hose droops, `Ui.misser`. Nothing else.
- **Tall:** (a). The countdown runs down the tower, the fuel runs up the rocket, the launch is the longest
  vertical move in the game.
- **Band 4:** d = 3 + ((N + day) mod 7) (3…9), start S = 100 − (day mod d); given S, S − d, S − 2d; asked the
  next three. N = 5, day 6: 94, 87, 80 → 73, 66, 59.
- **Band 5:** d from [15, 25, 30, 40, 60, 70, 125, 150] by (N + day), S ≤ 1000: 970, 940, 910 → 880, 850, 820;
  every third day a halving or doubling row: 800, 400, 200 → 100, 50, 25.
- **Distractors (buttons):** + d instead of − d, d ± 1, the smaller-from-larger bug (86 − 7 = 81), the ten not
  taken (89), only the tens stepped (76).
- **Card:** `🚀 Welk getal komt nu?` **Free:** the big desk button: lamps and a puff.
- **Strand:** getalbegrip — getallenrijen (thin SLO).

## What builders get wrong (Fable's list)
1. **They fall back to "scene, then card".** Fifty examples in the repository do that, so a builder builds a
   pretty room and a board and then asks with a strip. Write per game THE ACT in the brief (tap the passenger,
   tap the suitcase, tap the hold, tap the lamp, finger on the corner cell, tap the ring, tap the watcher) and
   forbid replacing it with buttons. For the three written games: say what each written number moves.
2. **They leak the answer through the picture.** A running total on the cage, door plates already numbered, the
   tiles laid for a wrong rectangle, the value flashing at a fork, the rows of the graph counting before the
   tap, a hold that stays cracked. Rule for the brief: whatever the right answer reveals appears only after it;
   a wrong act may be played out only where §1 says so (strikers, slide), and then without a number.
3. **They design on the 422 screen and shrink targets in the tab.** Ten lamps, eight holds, a 6 × 8 wall. Judge
   360 × 660 first; six tappable rows; cells ≥ 46 high; tray pieces ≥ 60 wide; the same sum on every screen.
   And lay the board out in `World.speel_rect()`, with the upright place for the animal (`GAST_STAAND`).
4. **Their generators are not proven.** Two subsets that fill the cage, two holds in the table, two equal key
   tags, a rectangle that does not fit, a product ticket that does not exist near the window, numbers not from
   N/band/day, a question that changes after a miss or reload, no `dutje_keuzes`. Ask for a `beurt.gd` test
   that walks N 1…8 × 60 days × both bands and asserts: one right answer, inside the band, unchanged on repeat.
