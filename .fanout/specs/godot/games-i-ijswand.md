# games-i — `ijswand` "De ijswand" (room `berghut`, floor 7, 130 ⭐; 2026-12-31)

Design: `docs/ontwerp/tien-kamers.md` (`berghut`).  Code: `games/ijswand/` (`beurt.gd` the maths, `bord.gd` the picture,
`spel.gd` the climb and its films, `test_ijswand.gd`), room `kamers/berghut.gd`.  Base: `spel/bordspel.gd`.  Strand: tafels
(recognising multiples, the inverse).

## The turn
The animal hangs on a rope under a row of three blocks of ice, each with a number; ONE is in the table on the card
(`🧗 Wat zit in de tafel van 7?`, and `× 7` on a little board in the picture for who does not read).  Tap it: it lights up, he
climbs onto it, the window goes up a row and the snow falls off the next three.  Four rows of choosing, then one of KNOWING:
the last hold hangs alone under the summit and has no number, only its sum (`9 × 7`, groep 5 `7 × 60`) in a golden rim that
beats.  Card `🧗 Welk getal hoort op het lege blok?` with `9 × 7 = __`: written on the slate (said or tapped, as the hotel
answers).  Right: the number lights up on the hold and he climbs onto it.  Then he stands on the summit,
unfolds his own flag, slides down the rope past the five lit numbers, lands up to his belly in the snow, and the window steps
back until the whole wall is in the picture: the numbers light up from the foot to the top, the table in order.

Wrong: the block breaks off, he swings on the rope and hangs where he hung, the block freezes on again.  Same three.  At the
last hold what the child wrote stands on it for that moment and breaks off with it; it freezes on again without a number.

## Two questions; the first is four judged taps
`BordSpel` allows one to three questions, the climb has five rows.  Question 1 is of kind `beeld` and is answered four times:
- `op_keus` hands every WRONG number on, so a miss in any row is a miss of the base (sulk, `pog`, `missers`);
- a right number in rows 1–3 is judged there and is a STEP (returns null: counted `reken`); `eigen.rij` goes into the save at once;
- the right number of row 4 is the answer: one `Reken.goed`, which pays back all maths taps of the rows.
Question 2 is the last hold, an ordinary number card (`getal`).  Then one `tel`, one star.
- `_hervat` also goes on with a climb that is on its way (`rij > 0`): another day, band or number of guests changes nothing.
- The dutje sees each row as a question (`_open_rij`: `KEUZES_META` 3, misses back to 0, its own clock).  Second miss in one row =
  only the right one left untried = the nap; then `eigen.wissel` + 1: that row keeps its right number in its place and gets two
  new wrong ones.  A right row also takes `GOED_AF` off the meter, as every right answer does.
- R1: 5 maths acts + 1 per miss, 0 play taps.  The icicles in the upper corners ring (`vrij`), at most 4 times per turn.

- `State.tel` gets the mean time to THINK per row (misses included; films, pauses and naps not), as a number card does.

## The numbers (`beurt.gd`)
t = 6 + (N + turn) mod 4: every next climb is the next table (not the day: day and turn go up together, and once a day
gave two of the four tables for ever; play round of 2026-12-31).  Three numbers per row, one in the table, rising from row to row.
- Band 4: the written one is 7, 8 or 9 times t (never the gift 10 × t), the four under it come from 3 … 8, rising.
  t = 9, for instance: 25 24 **27** · **36** 35 40 · 55 **54** 60 · **63** 70 64 · then 9 × 9.
- Band 5: one of 11 … 14, one of 15 … 19, 20/30 and 40/50 times t; written: t × 60, 70, 80 or 90.  t = 7: 91 · 112 · 210 · 350 · 7 × 60.
- Wrong ones: the neighbour's product (p ± k) on one side, one close by (± 1 … 4; at the tens ± 10, ± 20) on the other; never a
  multiple of t; in an even table at least one of them is even.
- Over the four rows the right one is the smallest, the middle and the largest of its three, and hangs left, in the middle and
  right, each once or twice (over all turns 29–38 % each).

- Slips on the buttons of the written one: one jump of the table too few or too many, the neighbour's product, ten beside it,
  the nought forgotten (56 for 7 × 80).

## The picture (`bord.gd`)
Laid out from its size alone.  Rows above eye height are squeezed together (`_knijp`), so the summit with its pennant is always
in the picture and comes nearer with every row; they are under snow, only the row in reach has numbers.  Holds: 100 × 61 on
352 × 436 (S23 in a tab), 100 × 66 on the full screen, never under 56 × 34.  Lying the wall is a mountain in a landscape, the
card stands in the strip under the picture (`_kaart_plek`, never over the flag) and is taken away during the payoff.
Reduced motion: no films, still pictures of the summit and of the whole wall.

## Decided here (to overrule)
- The written row (play round of 2026-12-31): choosing from three is right one time in three by itself, a written product is not.
  Upright the picture is 310 instead of 436 high while the slate is there; the climb to the summit and the slide have the
  whole frame.
- The card of the written one names the block, not the slate: a hotel may answer by voice or with buttons.
- Card `Wat zit in de tafel van 7?` instead of `Welk getal zit in de tafel van 7?`: the exam counts the pictogram as a word.
- The pennant on the summit is the goal from the first second; what he plants is a second flag, his own, with a paw.
- The numbers of the three holds are not in order of size (their places are drawn), so the middle one is no better guess.

## Left open
- Not seen on a real phone, not played by a child; whether five rows are too long for groep 4 is a guess.
