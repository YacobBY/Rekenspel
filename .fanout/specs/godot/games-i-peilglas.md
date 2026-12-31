# games-i — Het peilglas (`peilglas`) in Het aquarium (`aquarium`)

2026-12-31, one of the ten tall games (`docs/ontwerp/tien-kamers.md`, brief `tien-kamers-brief.md`).  Leerlijn: breuken — a
fraction is a HEIGHT of a bar cut in equal parts, and that part of a quantity is the water that stands in it.
Files: `kamers/aquarium.gd`, `games/peilglas/{beurt,bord,spel,test_peilglas}.gd`.

## The turn (three maths acts, no other tap needed)
| | what the child sees | what it does | right | wrong |
|---|---|---|---|---|
| 1 `beeld` | an empty glass as high as the picture, `m1` equal marks, no number at any; plate "vol" at the top mark; a sign `3/4` | takes hold of the water (a life buoy floats on it) and slides, or taps a mark; it jumps from mark to mark; letting go answers | the three fish leap out of the bucket into the glass, each with a salto | the water runs away, the fish pull in their heads |
| 2 `getal` | the same water, "? liter" on it, the plate says `vol = 80 liter` | writes the number | the number stands in the water, the fish swim a lap of honour; the glass rolls off, the next one rolls in | `Ui.misser` |
| 3 `beeld` | the new glass with OTHER marks (`m2`), the sign says `30 liter`, `vol = 80 liter` | slides or taps | three more fish; then the tap rumbles, a lump comes down the pipe, a turtle's head looks out, POP — splash, the animal gets wet | as 1 |

Cards: `💧 Vul 3/4 deel van het glas.` · `💧 Hoeveel liter zit er nu in?` · `💧 Vul 30 liter in het glas.` · end `⭐ Wat een blije vissen!`

- Letting go at the very bottom is NOTHING: no answer, no miss (the way to take a slide back).
- A tap counts for the nearest mark: up to half a part off is still that mark.
- Where a mark gets fewer than 29 units (a phone on its side) there are no separate targets, only the slide.
- Nothing before the answer gives it away: `bord_params()` holds the sign, the marks and `vol`, never the turn itself.

## The sums (`beurt.gd`, pure; `Sommen.Prng`, seed N, day, turn number, band)
| | band 4 | band 5 |
|---|---|---|
| sign | 1/2, 1/4, 3/4 on 8 or 4 marks (3/4 on 8 = the 6th) | 1/3, 2/3 on 6; fifths on 5; 1/8 … 7/8 on 8; 3/4 on 8 |
| full glass | 24 … 100, 40/60/80/100 five times as often | 120 … 1000, hundreds five times as often |
| second glass | 4, 5 or 8 marks | 4, 5, 6 or 8 marks |

- N chooses the window of the list the full glass comes from: more guests, a bigger glass.
- One part is a number a child of the group can work out (`te_doen`, play round 2026-12-31): groep 4 a table or halving twice, never
  `80 : 5 = 16`; groep 5 tens, fives under 50, 75 and 125, never `540 : 5 = 108` or `720 : 5 = 144`.
- `vol : d` and `vol : m2` are always whole; the second glass has another number of marks, another level and another amount than the
  first, is at least a quarter full and never full.
- Distractors of card 2 (buttons): one part only (20 for 3/4 of 80), what is left over, one part too many, the denominator taken off (band 4), ± 10 (band 5 also ± 50).

## The room
An old submarine on the sea floor: both walls are one lit tank in brass frames, sand underfoot, the dark deep round it (`lucht`).
Core `[-76, 82]`, 106 × 92, wall 54.  `achter` draws what swims: fish go round the whole room (left wall → behind the corner rock → back wall),
a turtle, two jellyfish, bubbles, weed, light on the sand, and a whale that follows the roof line; the brass uprights and the bulkhead round the
door are drawn there too, because the fish pass behind them.  Things: the peilglas (the game's thing), a touch pool with a crab, a
chest with an octopus, a diving helmet on a barrel, a jellyfish lamp, corals, rock pillars.  Staff: Duiker, a rabbit in a wetsuit with flippers,
at the door.

## Decided by the builder
- The turn has TWO glasses, not one that is emptied: nobody drains a glass with fish in it.
- The turtle comes out of the tap (the design only had it "come too").
- The free tap on the tank ("the fish come and look") is not built: a room of `kamers/` has no hook for a tap of its own.
- On a lying screen the one-sentence card is put in the strip under the picture (`_kaart_plek`); `Hits` hung it over the glass.
- The first card said `Vul het glas tot het bordje.`: the sign stands beside the glass, so that reads as "up to the height of the
  sign".  Now it names the fraction, as the third card names the litres (play round 2026-12-31).
- A picture flatter than 1.8 : 1 (a small phone on its side) has the sign at the left of the glass too: the animal stood in front of it.
- `lucht` is dark, so a child sees at once that this floor is under water.

## Left open
- Never played by a child, never on a real phone.
- Eight marks on the 740 × 360 phone are about 20 units apart: only the slide works there, no tap target per mark.
