# Godot spec — games I: Aftellen maar! (`aftellen`, room `raketbasis`)

2026-12-31, from `docs/ontwerp/tien-kamers.md` (Fable 5.2's design).  Strand: number sense — **number rows that go on**
(a thin SLO goal): find the rule in three numbers, write the next three.  Code: `games/aftellen/beurt.gd`
(`AftellenBeurt`, the maths), `bord.gd` (`AftellenBord`, the picture and its films), `spel.gd` (a `BordSpel`),
`test_aftellen.gd`; the room is `kamers/raketbasis.gd` (`KamerRaketbasis`).

## 1. The room (floor 8, the top of the tower)
A steel launch deck that sticks out over a sea of clouds, under northern lights and a planet with a ring.
- **Decor** (models of the room's own): the rocket on its striped pad (`raketbasis_raket`, x 36 z 38, 70 high: what the
  game hangs on), the mint fuel tank with its red hose to the rocket, the desk with two screens and the big red button,
  the golden moon buggy, a space suit with long ears beside the lift.
- **Living scenery** (`achter`, behind everything): the launch tower with lamps that run up it, the radar dish on the lift
  house that looks another way every second and a half, the windsock, three curtains of northern light, a satellite now
  and then.  `leven`: steam at the rocket's foot and on the tank, a spark on the desk.
- **Painted once** (`schilder`): the clouds before and behind the deck, the red and white railing, plates, the path from
  the lift, the pad, the warning stripes along the two front edges.
- **Staff**: `p_vluchtleider`, a moon-blue goose with a headset and a clipboard, at the right front edge.
- A model of revolution is a SHELL of the half the camera sees (`omwenteling`): the rocket costs some 5000 voxels with its
  fins, not 25 000.  `raket({dik: true})` is the short fat one of the picture; `raket_maat` gives the place of its window
  and tanks in the camera's own voxel-px, so the picture can fill them exactly.

## 2. The turn
Board (`BordSpel`, `heel_bord`): left the rocket with the animal of the turn in the round window and three empty glass
tanks; right the launch tower with six rungs from top to bottom — three numbers, a `?` with a gold rim, two dark ones; at
its foot the desk with the pump and the red button; a hose from the desk to the rocket.  The three asked rungs carry the
colour of the tank they fill (pink, yellow, mint: from the bottom up).
1. Card `🚀 Welk getal komt nu?` with the sum line `94 · 87 · 80 · __` (kind `getal`: written, said or tapped).
2. **Right:** the rung lights with the number, fuel runs through the hose in blobs, the tank fills and bubbles, the rocket
   hops.  The next rung is asked: `87 · 80 · 73 · __`, then `80 · 73 · 66 · __`.
3. **Wrong:** the rung stays dark, the hose droops and loses one drop, the rocket hiccups; `Ui.misser`.  Nothing else.
   During the nap (`ui/dutje.gd`) the animal in the window sleeps: eyes shut, three z's.
4. **After the third tank** the card goes and the picture takes the WHOLE frame.  The red button pulses: a tap starts, and
   after 2.6 s it goes by itself.  3 – 2 – 1 while the tower rolls away and two guests come to wave; fire and smoke; up
   through the clouds; into the dark; the animal floats out on a line with a glass bowl on its head, its biscuit just out
   of reach, a sleeping moon, the hotel very small on the round earth, and along the foot the whole row it made.
5. End card `⭐ Op weg naar de sterren!`, one star, closes itself.

## 3. The numbers (`AftellenBeurt.rij(n, band, day, nr)`)
- **Band 4:** jump `d = 3 + ((N − 1 + 3·nr) mod 7)` (3…9), start `100 − ((day + 2·nr) mod d)`.  N 5, day 6: 94 87 80 →
  73 66 59.  The asked part always crosses a ten.
- **Band 5:** jump from 15 25 30 40 60 70 125 150 by `(N + 3·nr) mod 8`, a start ≤ 1000 from the seed such that one of
  the three ASKED jumps crosses a hundred; when `(N + nr) mod 3 = 0` a halving row instead: 800 400 200 → 100 50 25,
  992 496 248 → 124 62 31 (the last number 15…31).
- **Slips on the buttons** (`fouten`): the small digit from the large one (86 − 7 = 81), the ten not taken, one jump too
  short or too long by one, the jump the wrong way; when halving the odd ten (5 or 10 beside it).
- The jump and the halving go by the TURN, not the day: they go up together, so with the day in it a child who played once
  a day met two of the eight jumps, and one who played twice a day never a halving row (play round of 2026-12-31).
- The test walks N 1…8 × 60 days × 3 turns × both bands: one rule per row, down, inside the band, across a ten / hundred.

## 4. The red button
Before the launch it is a free toot (lamps run up the tower, a puff), at most ONCE a turn and `vrij`: with the start that
is two play taps against three maths acts (R1).  With the budget for free play used up it is refused — and the rocket still
goes by itself.

## 5. Decided, and what is open
- The doubling row of the design is left out: a rocket counts down.
- The design lets the launch start by itself; the button that may start it earlier is an addition (it waits 2.6 s).
- Six rungs (three given, three asked); in a picture so low that a rung would be under 33 units they stand in two columns.
- On a lying tablet the "Nieuwe sticker!" toast of a first turn covers two of the six numbers in the last picture.
- Open: no child has played it, no real phone has run it; a turn's payoff takes some 13 s with the button (the longest in the hotel, on purpose).
