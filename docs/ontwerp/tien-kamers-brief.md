# Tien nieuwe kamers, tien nieuwe spellen — brief for the builders (2026-12-31)

One builder = one room with its one game. Ten of you work at the same time, each in a git worktree of your own, from the
same commit (an eleventh makes the presents, a twelfth the map of the tower). Read this brief whole, then `docs/ontwerp/tien-kamers.md` (the design: the general part and your room), then the parts of `AGENTS.md` named below. Everything else only when you need it.

## The owner's words
> "Ik wil ook graag 10 nieuwe maps voor de nieuwe spelletjes. … Gebruik daarna 10 of meer agents om de 10 nieuwe maps met
> spelletjes te developen" (2026-12-31). Just before, he asked whether the game was "goed gereworked naar verticaal".
> Earlier: "Ga uit van een S23 formaat telefoon." "Laat de tekenstijl met blokjes voor nu nog hetzelfde." "Zorg wel dat
> rekenen altijd een prioriteit wordt …". "Nee geef geen hulp na fouten."

The fifty games of before were made for a lying tablet and ADAPTED. Yours is invented for a phone held upright: a tall
picture IS the mechanic, and the child acts IN it where the design says so. The players are Dutch children of 6–9.

## What you make (and the only files you may touch)
1. `godot/dierenhotel/kamers/<kamer>.gd` — your room. A shell stands there: it boots, it has its floor, door and place in
   the tower. Fill it: the room data, your own voxel models, the staff animal, the living background.
2. `godot/dierenhotel/games/<spel>/` — `spel.gd`, `spel.tscn` (a Node with your script: copy one), `beurt.gd` (the maths,
   pure and static), `bord.gd` (the picture), `test_<spel>.gd`; extra files if you like. A shell stands there as well.
3. `.fanout/specs/godot/games-i-<spel>.md` — a page: the turn, the sums per band, what is decided, what is left open.
Nothing else. If you believe a shared file must change, do NOT change it: write in your report what and why, and find a way
without it. (Exception: a plain bug in `spel/bordspel.gd` or `spel/bordvlak.gd` that stops you — fix it minimally in a commit
of its own and name it in the report.)

## The room: `kamers/<kamer>.gd`
Look at three rooms in `autoload/rooms.gd` (`bakkerij`, `muziekkamer`, `postkamer`) and at `class Kamer` there for every key.
- It is an isometric diamond, walls at x = 0 (left) and z = 0 (back), always twice as wide as high. AGENTS §4 "Smal en hoog":
  everything that matters stands in the core band `"kern": [u0, u1]`, u = x − z; aim for a width of 140–160, never over 176.
  Good sizes: w 100–114, d 90–100, wand 48–58.
- Your shell's door / lift is at a chosen place: you may slide it along its wall inside the core (keep the wall), never remove it.
- **It must feel like another world, not another hotel room.** The tools for that:
  - `kleuren`: own colours for floor and walls (`vloer`, `wand`, `top`, `plint`); `lucht: [high, low]` = what lies AROUND and above
    the room instead of beige paper — indoors too: dark rock round a cellar, sea round an aquarium, snow clouds round a hut. On the
    S23's full screen a third of the room part is above the walls, so use it (and `achter` may paint there as well);
  - `schilder: func(p: VloerPenseel, r)`: paint murals, rock, windows, a tank on walls and floor (once, free per frame);
  - `achter: func(laag: AchterLaag, r, t)`: LIVING scenery behind the furniture — fish that swim, gears that turn, a waterfall.
    At t = 0 (reduced motion) it must be a good picture too. Keep it cheap: at most some 60 shapes;
  - `leven`: particle sources (stoom, rook, bubbel, blad, noot, vonk, vlok);
  - your own voxel models: `NAMEN` + `tabel()`, names starting with your room id (`ArtVorm.bx`, `ell`, `verf`; see
    `art/decor_post.gd`, `art/decor_muziek.gd`; anchor (0,0,0) on the floor in the middle). Big shapes first, 5–8 pieces with
    one eye-catcher that is taller than an animal, warm pastel palette of `ArtDecor`, shaded sides by the baker itself.
    A model costs baking time: under ~3000 voxels each.
- Keep ≥ 8 wander places (`tests/test_rooms.gd` "is_compleet"): the middle of the floor stays open; `mijd` for what a guest may
  not stroll into. Nothing in front of the door.
- One staff animal at least (`personeel()`: kinds hond, poes, konijn, gans, vos, varken; coat from `ArtPersoneel.VACHT` or your
  own `vachten()`; costume = pieces of `ArtPersoneel.PAK`'s table in your own `pakken()`), beside his thing, not in the way
  (`tests/test_personeel.gd`), with `spel: ["<spel>"]` if he stands where the game puts its animal.
- The THING your game hangs on (`spel_def().obj`) is a decor model of the room, in the core, easy to recognise at 60 px: its
  picture is the tile the child taps and it glitters in the room.

## The game: extend `BordSpel`
`spel/bordspel.gd` (read it whole, it is short) does the plumbing: animal first, the turn in the save, R2, misses, the star,
closing itself, the probe lines. `spel/bordvlak.gd` is the picture: `_teken`, `_doelen` (what can be tapped), `_grepen`/`_schuif`
(what can be slid; `los: true` for a wheel), helpers `tekst`, `paneel`, `dier`, `model`. `tests/bordproef.gd` holds the exam every game has to pass.
- `tests/test_bordspel.gd` holds a tiny complete game in thirty lines: the shape to start from. A question with more than one right act
  gives `"juist": Callable`. An act of several taps: `op_keus` returns null for a step (it is counted as maths, `stap_is_reken`) and the
  value to judge at the last one; keep the steps with `bewaar_eigen`.
- Question kinds: `beeld` (the child does it in the picture), `getal` (a number: written on the slate by default), `keuze` (≤ 4).
- UPRIGHT a `beeld` question gives the picture 360 × ~450 units (S23 in a Chrome tab) or ~565 (full screen): it runs on down to
  the one-sentence card. A `getal`/`keuze` question gives it 352 × 310 or 414. LYING it is whatever `bord_vrij()` says: the
  same game must work there, so lay the picture out from its size, never from constants, and check both.
- **Fingers**: every target ≥ 44 units in its long side and ≥ 28 in the short one, not touching its neighbour; forgiving;
  a slide always has a tap alternative (tap the place = go there) — or `−`/`+` buttons in the picture, which are maths steps.
- **No letter in the picture under 12 units; the numbers of the sum ≥ 18.**
- `goed` is never in `bord_params()`: what the picture draws before the answer must not give it away — not by position, not by
  length to compare, not by a count that is quicker than the maths is meant to be, not by the only target that is possible.
- After right, `feest(i)`: the picture DOES it (1–3 s, in steps with `if not await na(0.1): return` and `teken()`), with sound
  (`ctx.snd.…`, AGENTS §4 `Snd`) — this is the reward; make it physical and a little funny. It can run again after a reload.
  Keep what it needs in a member variable, not in the save.
- After wrong: `mis(waarde)` may show the child's own act coming undone (the lift rides home), never what would have been right.
- The adaptive bands: band 4 = END of groep 4 (+ − ≤ 100 across the ten, all tables ≤ 10 × 10, whole euros, quarter hours),
  band 5 = groep 5. Never easier than that. N (1..8 guests) must be in the numbers; `nr` in the seed, so that a second turn on
  one day is another sum. `Sommen.Prng.new(seed)` is the only random; never `randi()`.
- R1: at least one more maths act than play acts per turn; R2: nothing before a right answer, a missed question comes back
  unchanged. Both are in the exam.
- Child text (HOTEL.md §9): one Dutch sentence per card, pictogram first, ≤ 8 words AND ≤ 40 characters, a question or an order,
  no "fout/nee/jammer/snel". Real words on things, no abbreviations a child does not know.
- Pictograms: the bundled emoji font is a subset. The design's pictograms are in it (I added them); for any other glyph ask
  `Ui.mist_tekens` (the exam does). Drawings in the picture need no font: draw them.

## Working
- `tools/amd.sh '<command>'` runs heavy things. The two big boxes are OFF today, so it falls back to THIS PC by itself, in a copy
  under the main checkout's `tmp/doos/<DOOS>`, at most 8 commands at once for all of you, throttled. Use your own names:
  `DOOS=<spel>-t` for tests, `DOOS=<spel>-x` for export and pictures; never run both in one DOOS at the same time.
  `export HIER=1` skips the 8 s wait for the box.
- Tests of your game: `DOOS=<spel>-t tools/amd.sh 'DH_TEST_FILTER=<spel> tools/test.sh 2>&1 | grep -v "^\[probe\]" | tail -40'`
  (≈ 60 s). Rooms: filters `test_rooms`, `test_kern`, `test_personeel`, `test_hits`, `test_staand` — run those five (each its
  own command, or `tools/suite.sh tests/test_kern` etc.) when the room changed.
- Export + pictures: `DOOS=<spel>-x HAAL=tmp/uit tools/amd.sh 'tools/export.sh > tmp/log/e.log 2>&1 || tail tmp/log/e.log; node
  tools/kiek.js --kamer <kamer> --gasten 5 --viewport s23 --uit tmp/uit/kamer; …'` (≈ 60–90 s). LOOK at every picture (Read the
  PNG) with a critical eye before you go on. `node tools/speel.js --kamer <kamer> --band 4 --gasten 5 --viewport 360x660@2:tab
  --doe "spel_<spel>; wacht 2500; <spel>_<doel>; wacht 3000" --uit tmp/uit/speel` PLAYS: a target of your picture is tapped as
  `<spel>_<doel-id>`, a free spot as `<spel>_bord@0.5,0.8`, a number is written with `--antwoord schrijf` … `schrijf 63`.
  `--toon` lists what can be tapped. Play one whole turn on band 4 AND band 5 (`--band 5 --gasten 8`) with one miss in it, and
  look at every step's picture: the question, the miss, the payoff at its height, the end.
- Screens to judge, in this order: `360x660@2:tab` (S23 in Chrome), `s23` (full screen), `768x1024@1:ipad`, `1024x768@1:ipad-land`,
  `915x412@1:liggend`.
- A new `class_name` needs an import pass: `tools/amd.sh` does it by itself. Commit the `.gd.uid` files too (run
  `tools/import.sh` in your worktree once at the end; it is light).
- Never write outside your worktree; scratch in `tmp/`. No `git push`, no new branches, no subagents, no web research. Never put
  private data anywhere.
- Say `cshare` nothing: the lead holds the claim.

## When you are done
Your bar: a child of seven understands within five seconds what to do without reading, WANTS to tap it, and laughs or gasps at
the payoff; the room is one you would show in a trailer. Look at your own pictures as a critic and do one more round than you think
you need. Then:
1. your exam and the five room filters are green; one whole turn played on band 4 and 5; the five screens looked at;
2. commit on your worktree's branch, only your own files (message in Dutch, first line `<Kamer>: <spel> …`, ending with the line
   `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`);
3. final message (it is all the lead sees), ≤ 40 lines: the commit hash and branch; the worktree path; the turn in three lines; the
   test lines with their numbers; the absolute paths of your best 4–6 pictures (room; question band 4; payoff; band 5; lying); what
   you decided yourself; what is NOT good or not checked. Honest beats complete.
