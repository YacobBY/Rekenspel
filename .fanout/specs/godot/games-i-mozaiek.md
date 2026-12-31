# Het mozaïek (`mozaiek`) — badhuis, 2026-12-31

One of the ten tall games (`docs/ontwerp/tien-kamers.md`), built on `BordSpel` / `BordVlak`.
Files: `games/mozaiek/` (`beurt.gd` the maths, `bord.gd` the picture, `beest.gd` the animals in small stones,
`spel.gd` the turn and its film, `test_mozaiek.gd`) and `kamers/badhuis.gd` (the room).

## The turn
A wall of 5 × 7 empty places between two pillars, a shell in its bottom-left corner with a gold frame round it, a
crate with a number. **The act:** the finger goes on the place that becomes the opposite corner of the rectangle; the
frame runs along from the shell and is judged when it is let go. A tap on a place is the same act. Two walls a turn,
the second always with more tiles than the first. **In groep 5 every other turn a tile is ten stones** (play round
2026-12-31): the beam over the wall says so from the start, drawn (a tile of two rows of five) and as `= 10 stenen`, and the crate counts stones. Two maths acts, no play act (the duck in its little tub may be
tapped once a turn: it squeaks, counts as `spel` and is refused when the free budget is out).

- **Right:** the tiles fly out of the crate, row by row from the floor, the count climbs on the left pillar
  (4, 8, 12 … 28; in stones 40, 80 … 280), the sum appears on the beam (`7 × 4 = 28`: rows times what is in a row; groep 5
  `7 × 40 = 280` or `7 × 4 = 2 × 14`),
  the tiles turn round and are an animal in small stones, that lives and squirts the tiler wet. Then the next wall
  slides in. The end shows both walls side by side over the tiler in a foam bath.
- **Wrong:** the frame goes pale and shakes, the animal shakes its head, no tile is laid and no number is said; when
  the question is open again the frame is back round the shell. The question stays (R2).
- **Let go beside the wall** (more than 16 units over its edge), or with a frame of 2 × 2 or less (a tap on the knob,
  just to see; never an answer, T ≥ 12): nothing, no miss, no tap counted.
- While it is pulled the frame is ONE plain surface with notches along its sides: how wide and how high it is can be read off,
  its tiles cannot be counted (they were drawn one by one until the play round). The wall's own places stay, fainter.
- At rest the frame stretches now and then to 2 × 2 and back: that is the whole explanation.

## The sums
A rectangle is written `"4x7"` (four wide, seven high); right is every `a × b = T` that fits on the wall, so 4 × 5 and
5 × 4 both (`juist`). One to three of the 35 places are right.

| | on the crate | T | per number of guests |
|---|---|---|---|
| groep 4 | `28` | 12 14 15 16 18 20 21 24 25 28 30 35 | a window of eight that moves up: N 1–2 from 12 to 24, N 8 from 18 to 35 |
| groep 5, one turn | `280` stones, ten in a tile | 150 160 180 200 210 240 250 280 300 350 stones | a window of eight: N 1–3 from 150 to 280, N 7–8 from 180 to 350 |
| groep 5, the other | a product that does NOT fit: `2 × 8` `2 × 9` `2 × 10` `3 × 8` `2 × 12` `2 × 14` `3 × 10` `2 × 15` | 16 … 30 | N ≤ 4 the first six, from N 5 the last six |

The pair of walls comes from all pairs (smaller, larger) of the window, in a fixed order per N in which a pair has few walls in
common with the one and the three before it, and every pair of sizes gets its turn (`_reeks`); `2 · dag + nr` walks through it, so the
next turn and the turn of tomorrow bring other walls (play round 2026-12-31: a wall came back the next day in 47 % of the turns of
groep 4 and 78 % of groep 5; now 5 % and 6 %).  In groep 5 the
two kinds take turns, by the turn and by the day (both are odd steps). Card: `🟦 Welke rechthoek heeft 28 tegels?` · `🟦 Welke rechthoek heeft 280 stenen?`

## Decided while building (to overrule)
- The design's `a = 2 + ((N + day) mod 4)`, `b = 4 + (day mod 4)` gave T = 8 and 10 as well; a list of products from 12
  up with a window per N keeps every sum at end groep 4 and lets more guests mean more tiles.
- 35 (the whole wall) stays in, for a full hotel (N 8): it is the largest mosaic there is.
- Not only a fish: six more animals (narrow walls: zeepaard, kwal; tall: also inktvis; wide: vis, walvis, eend, krab), chosen by the shape the child made, never the same one twice in a turn.
- The card's ✓ is cleared at the right answer: the box made the card taller and the picture jump.
- Lying screens: the picture starts under the floating card (`bord_vrij` overridden).

- The front of a tile of ten shows its ten stones (also the tile with the shell); the animal on its back is made of smaller ones, thirty to a tile.

## The picture
Everything comes from the size (`MozaiekBord.maat`): tall = the wall over a foot with the animal, the crate and the
duck; lying = the wall left, the three beside it. Places are 58 × 47 units in a Chrome tab on the S23, 58 × 58 on the
full screen, ≥ 44 × 28 everywhere. `bord_params()` holds the crate's text and the child's own frame, never T or the answer.
The film is state (`film`: rows laid, turned round, squirting, away); the board moves in between by itself and shows
the end of every step at once with reduced motion. The rectangle and its animal are kept in the save (`stand.muren`).

## Left open
- Never tried by a child: does a child of seven see that the shell counts as one of the tiles?
- Speed on a real phone was not measured. The animal is one small texture, painted again eight times a second; the
  background is drawn once.
- Before the frame is pulled the 28 places of the empty wall can still be counted one by one (faint, and nothing marks where you are).
- `tests/gouden_pixel` has no plates yet for the room's eleven models (that folder belongs to the lead).
