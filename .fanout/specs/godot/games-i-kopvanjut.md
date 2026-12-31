# `kopvanjut` — Kop van Jut 🔔, in the kermis 🎡 (2026-12-31)

Design: `docs/ontwerp/tien-kamers.md` (`kermis`).  Base: `spel/bordspel.gd` + `spel/bordvlak.gd`.
Files: `games/kopvanjut/{spel,beurt,bord,test_kopvanjut}.gd`, room `kamers/kermis.gd`.
Strand: `tabellen` (a picture graph with a legend, SLO "beeldgrafiek met legenda"), with tables and division inside.

## The idea
Three high strikers side by side ARE a picture graph: six lamps on each, the plate over them is the legend
(`💡 = 7 punten`).  The height of a tower is a number.  The child reads one tower and makes the other two.

## The turn (three questions, three maths acts, no play acts needed)
| # | what the child sees | what the child does | card | what happens |
|---|---|---|---|---|
| 1 | tower 1 is lit up to lamp k, its ticket says `?` | WRITES the points (`getal`: k × L) | `🔔 Hoeveel punten zijn dit?` | the lamps count along (7, 14, 21 …), a spark runs up, the bell rings |
| 2 | tower 2 is dark, its ticket says `42` | TAPS the lamp the puck must reach (`beeld`) | `🔔 Tik het lampje voor 42 punten` | the hammer falls, the puck flies, the lamps light one by one with their count, bell, confetti |
| 3 | tower 3, ticket `28` | the same | the same | the same; then the end card, the highest tower gets a crown |

- **Who hits**: the animal of the turn stands at the tower that is asked, so the child's own animal swings every hammer; other guests
  (or visitors) stand at the other two.
- **Wrong tap**: the hammer falls, the puck rises to the tapped lamp, NOTHING lights, no number, it drops with a "poef".
  **Wrong number**: the ticket shakes.  No help in either case (owner's rule).
- **Free**: the bell of a tower that is done can be rung once per turn.  It counts as play: at most two rings
  (towers 1 and 2) against three maths acts, so R1 (`reken ≥ spel + 1`) holds.
- After question 2 or 3 the card says `🔔 Raak! Dat zijn 42 punten`.  End card: `⭐ Drie keer raak: ding ding ding!`

## The sums (`KopvanjutBeurt`, pure)
- One lamp is worth L (`waarde(n, band, dag, nr)`):
  - band 4, 4–8 guests: one of N + 2, N + 1, N, N + 3 that lies in 6…9, turning with day and turn;
  - band 4, 1–3 guests: 6, 7, 8 or 9, turning (play round 2026-12-31; it was 5, 10, 4, 3, and `2 × 3` is not the end of groep 4);
  - band 5: 12, 15, 20, 25 or 50, turning.
- Heights: three different ones out of 2…6 (seed: N, day, turn, band).  Points = height × L, so 12…54 in band 4 and ≤ 300 in band 5.
- Question 1's favoured wrong answers: one lamp more, one lamp less, k + L.  Questions 2 and 3: all six lamps are targets, so
  k ± 1 and "a digit of the score as the height" (42 → lamp 4) are there by themselves.

## What the picture may know
`spel.gd:bord_params` never holds `goed`, a height of a tower that is still asked, or the points of tower 1 before they are written.
The counts in the lamps (7, 14, 21 …) are there only while the puck flies; before the next question they are gone, only the totals on the
tickets stay.  While the child thinks, a soft ring climbs along ALL six lamps.

## The picture (`KopvanjutBord`)
- `indeling(size, tik)` is pure.  Upright: the animals stand under their towers; rows ≥ 45 high while they are tapped (360 × 450 in the
  Chrome tab: three columns of 112 × 45), lower while a number is written, so the animals are larger then.  Wide or low: the animals stand
  BESIDE their tower and the rows get the whole height; under 380 high the legend hangs beside the towers as well.
- The films are functions of the time (`_stand(i)` at `_t`); `moment` says when a sound is due, `spel.gd` plays it.
- The picture runs from edge to edge (`bord_vrij` overridden) and keeps the size of question 3 at the end.  On a lying screen the one-sentence card of
  questions 2 and 3 lies in the strip under the picture (it lay over the lowest lamps until the play round of 2026-12-31); a number
  card that floats hangs along the top and the towers begin under it (`_boven`).
- After a right tap the card is replaced by one of the same height (`_vier` overridden): the tick the base puts on it would make the
  card higher and the picture smaller exactly when the hammer falls.

## The room
A fair on the roof at night.  Ferris wheel against the back railing, right (rim, spokes, eight cabins with passengers turn in `achter`; its front legs and
boarding deck are the model `kermis_rad`), three strikers `kermis_jut` along the left railing in the colours of the game's towers, carousel horse, popcorn cart, balloons, a painted ring in the open middle; a roller coaster with a train runs behind the railing,
a balloon drifts off, now and then a rocket.  Staff: a brown fox in a striped jacket and a straw boater (`p_kermisbaas`); he steps aside
for the game.

A Chrome tab shows only 56 voxel-px over the back corner of the floor (`World.WAND_ZICHT`), so what is tall stands forward along its wall and
that corner stays open: the signs of the two gates (70 and 92 units wide) need the room between the first striker and the wheel's legs, or they
float in the sky over them on the S23's full screen.

## Decided while building
- L does not simply equal N + 2: the hotel holds eight guests at most, so a full hotel would get the table of 10 for ever.  It turns
  through N … N + 3 inside 6…9.
- No legend of 2, 5 or 10 for a small hotel (design: 2, 5, 10): band 4 is the END of groep 4.
- The card is an order that names the act ("Tik het lampje voor 42 punten") instead of "Hoeveel lampjes voor 42 punten?"; the
  second line "1 lampje is 7 punten" is the plate in the picture (`BordSpel` cards have one sentence).
- With fewer than three guests the other towers get visitors of the fair (plain animals of another kind).

## Left open
- Never played by a child, never on a real phone; the sounds were never heard, only their moments tested.
- After a miss the hotel's bubble "🔄 Nog een keer" hangs half over the picture for a moment (`Ui.misser`, every tall game has it).
- The picture is lower while a number is written (question 1) and grows for questions 2 and 3: the towers jump once per turn.
- `BordVlak.letter()` asks the theme for a font "bold" for a Label, which the theme does not have, so boards draw in the regular
  weight; this board returns `Nunito-Bold` itself.
