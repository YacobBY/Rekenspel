# Godot-spec — games I: De tonnentoren (`tonnen`, het circus)

2026-12-31, one of the ten tall games (`docs/ontwerp/tien-kamers.md`, brief `tien-kamers-brief.md`).
Domain: **plus and minus across the ten (groep 4) and the hundred (groep 5)** — the Dutch
"rekenmuurtje": every stone is the sum of the two under it.  Strand `plus-min`.
Code: `games/tonnen/beurt.gd` (`TonnenBeurt`, the maths), `spel.gd` (on `BordSpel`), `bord.gd`
(`TonnenBord`, the picture and its films), `test_tonnen.gd`; the room `kamers/circus.gd` (`KamerCircus`).

## 1. The room

Floor 4, behind the fair (door in the back wall, x 58..70).  108 × 98, walls 56, core `[-78, 82]`.
You look from the seats INTO the big top:
- **walls** in red and cream tent cloth with a fold in every stripe, a valance of blue and gold
  scallops with bulbs; the stripes run on OVER the walls to one point high in the dark (`_dak`) round a
  turning red-gold mast in the corner.  `lucht` is the dark of the tent; past the walls the cloth ends in
  scallops (wide screens);
- **floor** boards with a round sawdust ring, its curb in 28 red and cream blocks, a star in the middle;
- **the audience**: along the two front edges five rows of dark heads (ears of the hotel's animals,
  here and there a hat or a balloon) — painted once, free per frame;
- **moving** (`achter`): two spotlights that sweep the ring, a rabbit upside down on the trapeze
  between tower and door, two ropes of flags, three balls that bounce over their drum.  At t = 0 all of it
  is a still picture;
- **models**: `circus_toren` (the tower of six drums with a star: THE thing, the game hangs on it),
  `circus_ton` (one drum, only for the game's picture: `{k: colour, h: layers}`), `circus_kanon`,
  `circus_hoepel` (the burning hoop, sparks), `circus_ballen`, `circus_podest`, `circus_lamp`,
  `circus_acrobaat` (the baker's rabbit in a suit, turned over);
- **staff**: `p_spreekstalmeester` (pig, red tailcoat, bow tie, top hat) on a stand left of the tower and
  `p_clown` (white dog, dotted suit, pointed hat) right of the door.  Neither steps aside: the
  picture covers the whole room part and the animal of the turn waits in the middle of the ring (57, 53).

`mijd` x 2..46, z 2..46: nobody strolls in front of the tower.

## 2. The turn

The picture: the ring at night, three drums on the ground, dashed outlines for the ones to come, a
star over the top, the animal of the turn at the left, the audience in the stands.

| # | asked | card | the picture says |
|---|---|---|---|
| 1, 2 | drum 3 (left), drum 4 (right) | `🥁 Hoeveel zijn de twee samen?` | 17 `+` 26 `=` ? |
| 3 | drum 5 (the top) | `⭐ Welk getal komt bovenaan?` | 43 `+` 44 `=` ? |
| gap | a drum on the ground | `🥁 Welke ton past eronder?` | 17 `+` ? `=` 43 (hanging) |

All three are `getal` questions (written on the slate by default; said or tapped as chosen).  The place
that is asked glows with a `?` in the spotlight, the two drums that count have a gold rim and a plus
between them, and `=` stands under the third.  **The sum is NOT on the card** (2026-12-31, after the play
round): with `29 + 17 =` written out nobody had to look at the tower.  The child reads it from the drums, from
the ground up; the slate stands under the sentence and is wider for it.

**In a turn with a gap** one ground drum is missing and the drum over it hangs on a rope with its number, gold
as well: it is part of the sum, and `=` hangs in the opening under it.
Order then: the missing one, the other upper drum, the top.

- **Right** (`feest`): the drum DOES it.  `val`: it falls out of the top of the tent, squashes, the two
  under it give, the rest of the tower shivers, its number is dabbed on.  `rol`: it rolls in from the
  right in front of the tower, hops into the gap, the rope lets go of the drum above.  About 1.2–1.8 s.
- **The top** (`klim`, 4 s): the drum falls, the animal climbs over drums 0, 3 and 5 into the spotlight,
  dives head over heels into the net, is thrown back up in a double somersault and lands on top: rays, a
  star, confetti, an audience that jumps.  That last frame stays with `⭐ Applaus voor de tonnentoren!`.
- **Wrong**: no drum comes.  The empty place shivers for half a second, the animal of the picture hangs
  its ears, `Ui.misser`.  No number, no help.
- **The clown's horn** (play): a squeeze honks (the goose's happy sound); twice a turn, then its ball is
  flat.  Counted as `spel` through `Reken.laat_door(..., vrij_actie)`, so R1 holds: 3 maths, at most 2 play.
- Reduced motion: no film, the picture after it.

## 3. The numbers (`TonnenBeurt.maak(n, band, dag, nr)`)

- the MIDDLE ground drum, which counts twice in the top, comes from guests, day and turn:
  `11 + (N + dag + 5·nr) mod 14` (20 → 25: a nought cannot cross the ten); groep 5 `110 + 10·(…)`, plus 5
  on odd days;
- the outer two are drawn from every pair for which: both lower sums cross the ten / the hundred, all six
  numbers differ, the top is 60..99 / 600..995.  In two turns out of three the top crosses too;
- groep 4: the middle drum is missing in every third turn; groep 5: in every second turn one of the
  three (first, middle, last) is missing.  Groep 5 in steps of five;
- distractors (buttons): the carry forgotten (− 10, − 100), at the top the middle drum counted once (x + y + z);
  at a gap the ten that was not borrowed (+ 10, + 100) and the two numbers added.

## 4. Decided here

- **The top stays under 100 and 1000** (the design said ≤): with 100 or 1000 possible every slate has a box
  more, and smaller boxes, for one number.
- **The second sentence of the design** (`Tel de twee tonnen eronder op.`) became the question of the first two
  drums: `Hoeveel zijn de twee samen?`, so a child that has it read aloud hears what to do.
- **The missing drum hangs its neighbour on a rope**: otherwise the given drum would float.
- **He does not stay in the net**: the net throws him back on top, so the last picture is the tower.
- In groep 5 any ground drum can be missing, not only the middle one (`__ + 210 = 405`).

## 5. Open

- The horn borrows the goose's voice and a drum that lands `plof` + `hup`; there is no boing, no drum roll and
  no applause in `Snd` (a shared file).
- Not played by a child; not seen on a real phone.
