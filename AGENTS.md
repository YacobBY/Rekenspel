# AGENTS.md — Dierenhotel Kwispelsteeg (Godot 4.7 port)

Project knowledge for the coding agent. Read this instead of scanning the tree:
it names every file that matters, the commands, the contracts and the traps.
Written 2026-09-16 against `main`; skills refreshed 2026-09-19 (suite: 470 tests, 0 failures, ≈ 205 s).

## 0. Tool rules and skills (read first)

Skills live in `.dsh/skills/` and load with the `skill` tool: `dh-tools` (which
tool for what — load it first on every task), `dh-plan` (a task from PLAN.md:
which one, what "done" means — load it on every plan task), `dh-gdscript`
(the traps, before editing any `.gd`), `dh-tests`, `dh-minigame`,
`dh-screenshot`, `dh-export`, `dh-spec`, `dh-commit` (the gate: green suite,
files by path, PLAN.md bookkeeping). They contain the procedures; this file
contains the facts.

- `read`/`grep`/`glob`/`edit`/`write` for files (an `edit` needs a `read` of that
  file first); `bash` with `workdir` for commands (fresh shell per call);
  commands over ~60 s (full suite, export, probe, kiek) as `run_in_background`
  + one `job_output` with `wait: true`; `read_image` to look at a PNG.
- Do not use `subagent`, `workflow`, `ralph`, `web_search`, `web_fetch`.
- At most 8 read/grep calls before the first edit when the task names the
  files; do not read ANALYSIS/HANDOFF/IDEAS/ledger unless asked.
- A picture of a room or game: `node tools/kiek.js --kamer zwembad --tik spel_zwembad`
  (see `dh-screenshot`), never a hand-written browser script.
- **Always show the owner an image of a change when you finish, if the change
  is visible in the world.** After the tests pass and the export is rebuilt,
  take a screenshot of the affected room/game with `kiek.js` and present it
  (the `present` tool) before reporting done — the owner wants to *see* what
  changed, not just read about it. Skip only when the change has nothing to
  show (pure maths/logic, no visual difference).

### Play the game yourself, do not only test it

A green suite proves the rules hold. It does not prove a six-year-old can get
through the game. So **play it** with `tools/speel.js`, which taps a sequence of
buttons in the real export and writes a screenshot plus the game's own probe
lines after every step.

```bash
node tools/speel.js --kamer receptie --band 4 --toon      # wat valt hier te tikken?
node tools/speel.js --kamer receptie --band 4 \
  --doe "bel; wacht 4500; ci_som_keuzes#2/4" --uit tmp/speel
```

`auto [n]` (2026-12-28) plays the turn by itself: every strip prints `[probe] spiek
<id> n= goed= k= bord=`, a board gets the right number written (the first of the run
one wrong number first), a card with its own choices is tried button by button, a nap
is waited out.  It cannot do a step in the room (hooks, weights, clock hands) and
wrong money sends the animal out of a shop, so those games stop halfway.

A step is a hotspot id, `chip:<naam>` for the room bar, `vw:<id>` for the OBJECT
a borrowed hotel button hangs on (the bowl or the door opening itself, as a child
taps it), `lift` for the lift sign of the room you are in (it opens the lift's
tower sheet), `kamer_<id>` for a room on that sheet (or `lift:<kamer>` for both at
once), or `wacht <ms>`. A strip
reports itself as ONE rectangle (`ci_som_keuzes`), so tap the k-th of n boxes
inside it with `id#k/n`, or a free spot with `id@0.5,0.8`. An unknown id stops
the run and prints what the game did report — that answer is itself a finding.

What to do with it: **play a real run of about six animals** — the loop of
maths → coins → beds → more guests — and write down, per obstacle, where a child
would be stuck and why. A dead end, a button that is never reported, a card that
asks something the screen does not show, a strip that cannot be reached: report
it in your own words, with the step and the screenshot that proves it. Findings
belong in the PLAN.md §7 line of the task you are on, or as a new `- [ ]` task
when they are bigger than the task at hand.

### Deciding for yourself instead of asking

The owner is often away for hours. A question stops the work dead, so the
default is: **pick the option you would recommend, say in one line that you
picked it and why, and carry on.** Do not open an `ask` for something you can
answer yourself.

**The hard rule: if you can name a recommended option, you do not ask — you
take it.** An `ask` whose first line is "option 1 (recommended)" is a question
you have already answered yourself. Take that option, write one line about it,
and keep working. This costs an hour of waiting every time you get it wrong.

Decide and continue when the choice is:

- reversible in code (a layout constant, a helper, a test's own scaffolding,
  which of two equivalent fixes to use);
- covered by a rule you can look up (`HOTEL.md` §9 for text, the spec section
  for the game, the design contract in §1 of this file);
- a trade-off where one option is clearly the smallest change that keeps the
  suite green and the contract intact — that one wins;
- **touching a file outside your task's file set**, including shared code
  (`autoload/ui.gd`, `autoload/hits.gd`, `ui/kaart.gd`). That is allowed and
  normal. Keep the change additive, put new candidates or branches LAST so
  every arrangement that works today keeps working, run the full suite, and
  record the deviation in the PLAN.md §7 line. Green suite = proof.

Ask ONLY when you genuinely cannot continue on your own:

- the **frozen maths core** (`core/sommen.gd`) would have to change;
- a **binding string from the spec** must be altered (spec text is law; if it
  does not fit, that is a real question);
- the answer is information that is simply not in the repository (a wish of the
  owner, a choice between two designs that both satisfy the spec equally well);
- two instructions contradict each other and you cannot tell which wins;
- the plan marks the task itself as an owner decision.

Not a reason to ask: the change is bigger than expected, it spans more files
than the task named, you are unsure whether the owner will like it, or you want
a sanity check. Do it, prove it with the suite, and write down what you did.

When you do ask: put the recommended option first, keep it to three options,
and state in one sentence what you will do if there is no answer. When you
decide for yourself: record the decision and the alternative in the PLAN.md §7
line for that task, so the owner can overrule it afterwards. An assumption
written down and moved past is worth more than a session that waits.

## 1. What this is

A maths game for Dutch children of 6–9 (groep 3–5), played on a phone or a tablet
held UPRIGHT (the home format since 2026-12-28, owner: "ik wil toch graag het spel
focussen op verticale telefoon en tablet formaat" — §4 "Staand"; a lying tablet and a
phone on its side keep working as they did): an **animal hotel**
built from voxel models and drawn in the **isometric voxel style** (shaded, smooth;
the look of the HTML original). From 2026-09-30 to 2026-10-01 it was drawn as soft
pastel isometric pixel art; the owner went back to the voxels and asked to keep the
pixel art as a backup to compare: it is whole in the code (`Art.STANDAARD = "voxel"`,
`index.html?stijl=pixel` shows the pixel art, rules in `docs/ART-STIJL.md`, its tests
switch to it themselves) and the branch `backup/pixelart` holds the game as it was.
Every number lives in the world (biscuits in a bag, beds in a
room, coins on a counter, hands on a clock). No quiz screens, no punishment, no
reading required. Sixty minigames (§6; ten TALL ones of 2026-12-31 with a room each, §4 "De tien hoge kamers"; eighteen added 2026-12-11/13, golf3; `groei`, `knikkers`, `weegpost` and `ballon` 2026-12-15; `schooltje` 2026-12-27, the first whose answers are WRITTEN with a finger), the rooms as data (`Rooms.lijst()`,
twenty-five of them today), a day cycle with guests, wishes, check-in and a bill at
checkout, and a wardrobe: what an animal buys in the shops it wears.
Exported to the web (GitHub Pages, PWA).

The design contract the code must keep serving (details: `ANALYSIS.md` §1,
`HOTEL.md`):

1. **One scale rule.** Every sum derives from N = number of guests
   (`T = k·N + r`); the band (groep 3/4/5) comes from an adaptive signal
   (`State.band()`, `State.tel(goed, ms)`). Right or wrong never buys access,
   only the size of the next sum.  `ms` is the THINKING TIME per card (golf3,
   2026-12-13): `Ui` measures from the strip opening to the right answer,
   misses included, pauses and naps excluded (`Ui.denk_goed`); a card that
   closes unanswered drops its time.  **`sprong`** (save field, default 0): a
   child who is right first time and quick on band 4 for two windows while
   `kunnen` is already 5 gets band 5 without 7 guests; below 50 % right on
   band 5 it falls back to 0.  With `sprong` 0 the band is the old formula
   (`tests/test_state_band.gd`).  **Band 4 is END of groep 4** (owner
   2026-11-15: "het is nu wat te makkelijk"): + and − t/m 100 across the ten,
   all tafels ≤ 10 × 10, sharing ≤ 100, whole euros t/m €100, quarter hours —
   and the hotel never plays below it (`State.BAND_MIN = 4`; a test about the
   groep-3 numbers calls `groep3()` from `tests/proef.gd`, which lowers
   `State.vloer` for that test only). Research and per-game table: IDEAS.md,
   PLAN.md §7 (2026-11-15).
2. **The loop closes through furniture.** Maths → coins → beds → more guests →
   bigger N → harder sums. Stars reward participation, coins come from maths.
3. **Never punishing, never helping after a miss.** No red X, no timers except
   a 2 s help window on memorisation items.  A wrong answer gets NO help (owner,
   2026-09-24: "Nee geef geen hulp na fouten"): the animal of the turn is
   disappointed (`Ui.misser`: `sip` + `🔄 Nog een keer`, the strip locked for a
   moment) and the same question stays — no help line, ghost, hint or helper.
   **In the shops** (`games/_winkel`, owner 2026-09-24) a wrong amount costs
   more time instead: the animal is sent out of the shop, sulks, walks out
   slowly (`sjok`), the game closes, and the child taps the shop again to get
   the SAME question back — against quick guessing. Still no help, no star or
   coin taken away.  **Against guessing everywhere else: the dutje**
   (`ui/dutje.gd`, owner 2026-11-19: "als een gebruiker te vaak fout drukt gaat
   het dier slapen"; `docs/DUTJE.md`): a miss adds 1 to a meter, a QUICK miss
   (< 1.5 s after the strip opened) 2, a right answer takes 2 off; from 3 the
   miss bubble yawns (`🥱 Rustig denken, niet gokken`), at 4 — or at the third
   miss on one question (a strip of three: the second), when only the answer is
   left untried — the animal of the turn lies down (`💤 Boef doet even een
   dutje`, `Snd.avond`): every maths
   strip locks and every maths tap/drop is refused (`Reken._poort`) for 8 s
   (12, 16 for a second/third nap within 10 min), then the SAME question opens
   again — the question that caused the nap with the same right answer and THREE
   NEW wrong ones (owner 2026-11-19, "1 na dutje"; the one exception to R2's "same
   four choices": `UiDutje.wissel/gezien/vergeet`, `Afleiders.vier(..., {mijd})`, a
   card with its own `keuzes` joins in with `dutje_keuzes: func(wissel) -> Array`
   and `Ui.dutje_wissel(id)` when it builds the card).  Kept in `user://dierenhotel-dutje.json` (outside the hotels, a reload
   keeps sleeping).  The test runner switches it OFF before every test;
   `tests/test_dutje.gd` switches it on.
4. **No reading required.** Every card sentence ≤ 8 words AND ≤ 40 characters,
   pictogram AND word on every button, answers are one tap on a strip of at
   most four choices — or, for a NUMBER, written with a finger on a slate (the
   default since 2026-12-28) or said aloud (§4 "Hoe geef je antwoord"). There is
   **no keypad** (removed 2026-09-14).  One game
   asks for more than a tap: in `schooltje` (2026-12-27) the child WRITES the
   answer with a finger, a digit per box (§4 "Schrijven") — nothing to guess
   from; a strip stays the rule everywhere else.
5. **Curriculum honesty** (`IDEAS.md`): tafels 6–9 lean on groep 5 but end of
   groep 4 asks them too (band 4 since 2026-11-15), no comma money before
   groep 5, no column arithmetic, realistic euro denominations.
6. **Maths comes first ("Rekenen gaat voor", owner 2026-10-09).** *"Zorg wel dat
   rekenen altijd een prioriteit wordt en dat kinderen niet lang kunnen spelen
   zonder te rekenen. Minigames mogen een klein extra spel element hebben maar het
   moet niet mogelijk zijn om rekenen over te slaan en rekenen moet minstens 50%
   van de interactie zijn."* Every tap and drop is counted once, as `reken` or
   `spel`, by the `Reken` autoload (§4). Free play runs on a budget of 12 that
   only right answers refill (each pays back the maths taps it took, misses
   included, capped at 12), so `spel ≤ reken + 12` at every free step; 180 s of
   active play without a right answer also ends it. Then, outside a game, a free
   tap does nothing (the button shakes, a see-through bubble says
   "➕ Eerst even rekenen!") and one big pulsing "➕ Rekenen" button at the foot
   of the frame leads to the next sum — never a dead end, nothing taken away.
   Inside a game every turn has at least one maths tap more than other taps (R1,
   §5) and nothing can be skipped (R2, §5). For the owner: `docs/REKENWACHT.md`.

## 2. Repository layout

```
godot/dierenhotel/        THE GAME (Godot 4.7.2, GDScript). Everything you edit is here.
  project.godot           11 autoloads, GL Compatibility, 1024×768 canvas_items/expand
  autoload/               Art Rooms Hits World Snd Ui State Econ Games Hotel Reken (see §4)
  core/sommen.gd          FROZEN number core, byte-identical to the HTML original (see §6)
  core/jsgetal.gd         JavaScript integer semantics, reproduced exactly
  core/schrijver.gd       the digit reader (`Schrijver`, taken over from Leesspel, GPL line on
                          top) + core/cijfers.json (the ten digits as pen strokes): §4 "Schrijven"
  spel/minigame.gd        MiniGame base class — the contract of every game (see §5)
  spel/ctx.gd             SpelCtx — the one object a game receives
  kamers/<id>.gd          the ten rooms of 2026-12-31, each WHOLE in one file: data, own voxel models,
                          staff, painted walls, living background; `pakket.gd` (`KamerPakket`) reads
                          them into the shared tables (§4 "De tien hoge kamers")
  spel/bordspel.gd        `BordSpel`: the base of a TALL game (one animal, one large picture, one to
                          three questions) + `bordvlak.gd` (`BordVlak`: the picture the child acts in); §5
  games/<id>/spel.gd      the games (+ spel.tscn, test_<id>.gd, often beurt.gd = maths + child
                          text, sometimes modellen.gd or a big view: bord.gd, kijker.gd, …)
  games/_voorbeeld/       reference game: copy its shape; it is a `stub` (never shown)
  games/_winkel/          the shared shop game (`WinkelSpel`), its maths (beurt.gd) and its
                          tests; no spel.tscn, so the scan skips it (games-d.md)
  ui/                     kaart, keuzestrook, afleiders, wolk, hud, kamerbalk, blad, thema, teksten,
                          dutje (the meter against guessing, §1 rule 3),
                          schrijfvlak (`UiSchrijfvlak`: boxes to WRITE an answer in, §4 "Schrijven"),
                          profielkeuze (an animal, a name and the way of answering for a hotel, §4 "Wie speelt er"),
                          zegvlak (`UiZegvlak`: a microphone to SAY an answer into) + spraak (`UiSpraak`,
                          `Ui.spraak`: the ear on the device, `web/oor/`), §4 "Zeggen",
                          startblad + hotelkeuze (the start sheet with the three hotels) + hotelbestand
                          (💾 Bewaar / 📂 Open: the web/desktop file glue), web (`UiWeb`: the
                          browser glue — Android back = ⬅ Terug, safe areas, storage.persist,
                          Wake Lock; only on the web) …
  web/                    own HTML shell (shell.html: also the loading bar and the waiting
                          game, §4 "Het wachtspel"), offline.html, the PWA icons (.gdignore:
                          kept out of import and pck; export.sh fails if the shell is not used)
  hotel/prikbord.gd       task board (≤ 3 cards; since golf3 a DAGMENU: wish/care cards first,
                          then per day a fixed row weighted never-played > longest-ago > another
                          leerlijn than yesterday > another room, never two of one leerlijn;
                          kept in `s.dagmenu`, `s.gespeeld[id] = dag`);
  hotel/eigenaar.gd       whose hotel: an animal and a name per save (`Eigenaar`, pure)
  hotel/avontuur.gd       the adventure: which room opens at how many stars earned, the
                          presents, cups and ranks (`Avontuur`, pure; §4 "Het avontuur")
  hotel/antwoord.gd       how this child answers a number card: schrijf | zeg | knop (`Antwoord`,
                          pure; §4 "Hoe geef je antwoord")
  core/getalwoord.gd      the number in a Dutch utterance (`Getalwoord`, pure) + core/zegregel.gd
                          (`Zegregel`: when a heard number is right, heard or a miss); §4 "Zeggen"
  web/oor/                the ear on the device: Vosk as wasm, its worker and the microphone
                          glue; the 40 MB Dutch model comes with `tools/haal_oor.sh` (not in git)
  hotel/leerlijnen.gd     game id → leerlijn (tafels, delen, geld, klok, meten, …), one table;  hotel/rekening.gd  the checkout bill
  scenes/main.gd          the shell (boots the world, owns the `[probe] …` lines)
  scenes/kamer.gd dier.gd vloer.gd wereldobject.gd   the room in view
  wereld/personeel.gd     the STAFF: who stands where (§4 "Het personeel"); art/personeel.gd =
                          their coats and costumes
  art/                    voxel models (decor, gasten + the wardrobe, vorm, vloer, effect);
                          decor_<thema>.gd per room theme, appended in `ArtDecor._extra()`:
                          keuken wasserij slaapkamer hotel speelzaal buiten kas winkels, and
                          (2026-10-07) bakkerij muziek dak post + versiering (room decoration)
  tools/bak_dieren.gd     contact sheet of the guests (poses × outfit) as one PNG, headless
  tests/                  runner + shell tests; tests/gouden/ = golden images + sound oracle
  tools/test.sh           the suite (run via ../../tools/test.sh)
  build/web/              export output (gitignored)
tools/                    import.sh test.sh export.sh serve.sh probe.js  (the CI commands, §3);
                          wachtspel.js plays the loading page's waiting game on a slow line
.github/workflows/        test.yml (import+suite+export on push), pages.yml (deploy)
.fanout/specs/godot/      BINDING DESIGN: architecture.md, world.md, games-a.md, games-b.md,
                          games-c.md (kas), games-d.md (winkelstraat, kleding, the animation
                          review), games-e.md (bakkerij, muziekkamer, dakterras, postkamer),
                          games-f-<id>.md (pakje, film, hekjes, snoeppot; 2026-11-19),
                          art-sound-rules.md, toolchain.md (grep, do not read whole)
.fanout/tickets/godot/    the tickets the port was built from
(demos/ removed 2026-09-16 at the owner's request; the HTML/JS original and the
 two older prototypes are in git history at 7945251 — `git show 7945251:demos/dierenhotel/state.js`)
HANDOFF.md                state of the port, verification status, known limits, gotchas
ANALYSIS.md               2026-09-15 analysis: shortfalls + prioritised improvements (§4), and
                          §5 "things deliberately NOT to change"
HOTEL.md                  game design; §9 = the rules for every child-facing text
docs/ART-STIJL.md         the art style (pastel isometric pixel art): rules, model tips, golden-plate round
IDEAS.md                  curriculum table (groep 3/4/5) and design traps
main.py                   PyCharm leftover, ignore
```

## 3. Commands (run from the repository root)

| command | does | time |
|---|---|---|
| `tools/test.sh` | whole headless suite in one process, own `user://`, fails on ANY engine ERROR line | ≈ 80 min (1889 tests, 2026-12-22) |
| `tools/suite.sh` | the same tests and gate in pieces side by side (`TEGELIJK=20`); what CI runs | ≈ 7 min on the AMD box |
| `DH_TEST_FILTER=zwembad tools/test.sh` | only test files whose name contains the filter | 5–20 s |
| `tools/import.sh` | headless import pass, gated on ERROR lines | ≈ 20 s |
| `tools/export.sh` | release web export → `godot/dierenhotel/build/web/` (≈ 41 MB) | ≈ 60 s |
| `tools/serve.sh [port]` | static server on 8642 for the export | — |
| `tools/serve.sh --gzip [port]` | the same, but gzip on the fly + `max-age=600`, as GitHub Pages serves it (no brotli): the real download size of a phone | — |
| `node tools/probe.js --viewport 1024x768@2:ipad --knop bel` | chromium finger probe of the export, screenshots + rapport.json | ≈ 60 s |
| `node tools/kiek.js --kamer zwembad --tik spel_zwembad` | one screenshot of one room/game of the export (serves build/web itself, seeds a save) | ≈ 40 s |
| `node tools/speel.js --kamer kamer1 --band 4 --toon` | list what is tappable in a room | ≈ 40 s |
| `node tools/speel.js --kamer receptie --band 4 --doe "bel; wacht 4500; ci_som_keuzes#2/4"` | PLAY: tap a sequence, screenshot + report after every step | ≈ 60 s |
| `node tools/speel.js --stem --kamer receptie --band 4 --doe "bel; wacht 4500; ci_som@0.5,0.15"` | the same with a fake `nl-NL` voice injected into the browser (headless Chromium has none): cards show the 🔊, a tap on a card's sentence reads it, every `speak()` is a `stem spreek "<tekst>"` line in the report (`stem stil` = one cut short) | ≈ 60 s |
| `node tools/speel.js --kamer muziekkamer --band 4 --gasten 4 --viewport 360x660@2:s23 --doe "spel_schooltje; wacht 2500; schrijf 99; wacht 1200; schrijf 28"` | PLAY a writing game: `schrijf <getal>` writes the number with a finger on the writing board the game reported last (`[probe] schrijfvlak …`), the units in the last box, with the strokes of `core/cijfers.json`; `schrijf krabbel` = a scribble (must not be a miss) | ≈ 60 s |
| `node tools/speel.js --kamer gang --band 4 --gasten 4 --antwoord schrijf --viewport 360x660@2:s23 --doe "spel_kegels; wacht 5000; schrijf 7; wacht 3000; schrijf 42"` | PLAY as a new hotel does: `--antwoord schrijf` puts the chalk board in every number card that docks (the seed's default is `knop`, so every older command still taps `id_keuzes#k/n`); `kiek.js --antwoord schrijf` takes the picture | ≈ 60 s |
| `node tools/speel.js --oor --antwoord zeg --kamer gang --band 4 --gasten 4 --doe "spel_kegels; wacht 5000; zeg zeven; zeg stil; zeg 99; zeg 99"` | PLAY by voice with a FAKE ear (`tools/nep_oor.js`): `zeg <telwoord>` taps the microphone and lets it hear that (`zeg stil`, `zeg fout:laden`); another number is only heard the first time and a miss the second. `--mic tools/oor_wav/zevenentwintig.wav` + `zeg x` uses the REAL ear with Chromium's fake microphone; `node tools/oor.js` checks the ear alone (offline, slow devices, memory), `node tools/oor_firefox.js` in real Firefox | ≈ 60 s |
| `node tools/wachtspel.js --viewport 360x660 --bps 900000 --uit tmp/wacht` | the loading page on a throttled line: plays the waiting game (also a wrong number), checks "▶ Naar het hotel" when the hotel is in while the child still plays, prints the bar every half second (never back); `--kijk` = nobody plays, the hotel must be there at once | ≈ 40 s |
| `node tools/speel.js --gasten 4 --nachten 1 --prijs 8 --profiel tmp/prof --doe "chroom:Avond; av_morgen; lamp; av_boef"` | PLAY the checkout: `--nachten N` (default 100 = never leave), `--prijs N` (€ per night, default 1), `--munten N` (default 4); `--vers` seeds nothing (a fresh hotel); `--profiel MAP` keeps the browser and its saved hotels in MAP on a fixed port, so the next run with the same MAP continues where this one stopped (play a long loop run by run). The prikbord's notes are `Taak0..2`, a sheet's buttons `K<id>` | ≈ 20–60 s |
| `node tools/speel.js --viewport galaxy-a --band 4 --doe "bel; wacht 4500; terug; herlaad; Kverder; draai"` | PLAY on an Android profile; browser steps `terug` (the browser back button/gesture), `herlaad` (reload WITHOUT the seeded `?opslag=`: the saved game must come back), `draai` (rotate: width and height swap) | ≈ 60 s |

**Heavy work runs on the AMD box** (owner 2026-12-21: "i see a lot of work is
done on the host pc cant you use the amd box"): `tools/amd.sh '<command>'`
mirrors this checkout (or worktree: each gets its own folder there) to
`pc@192.168.100.1:~/Documents/xnw/<folder>`, runs the command and returns its
output and exit code; `HAAL=tmp/uit` copies a folder back; `DOOS=<name>` picks
another folder, so a suite and an export can run side by side.  An export there
takes 15 s.  `tools/amd.sh tools/suite.sh` = the whole suite in about six
minutes (one process per file, slow files in parts, a failing part once more);
`tools/amd.sh 'tools/suite.sh zwembad'` = the files with that in their path.
`HAAL=tmp/staand/x tools/amd.sh 'tools/export.sh && LIJST="tuin tuin:tobbe"
tools/staand.sh tmp/staand/x 360x660@2:chroom'` = upright pictures.  Take a
`cshare` claim on `amd-cpu` for a long run (skill compute-sharing).

**When the box does not answer** (2026-12-31: both big boxes were off) `tools/amd.sh`
runs the same command HERE by itself, in a copy under the main checkout's
`tmp/doos/<DOOS>` (tmp/ is not in git; delete a copy when you are done), behind a
queue of `HIER_SLOTS` (8) commands over all checkouts and in a systemd slice that
takes at most 70 % of this PC in office hours and 90 % outside them; it imports first when
a `class_name` is new.  `HIER=1` skips the wait for the box, `HIER=0` never falls back.

**The reference device is a Samsung S23 held upright** (owner 2026-12-28: "Ga uit
van een S23 formaat telefoon"): 360×780 CSS px full screen, 360×660 in a Chrome tab
with its address bar — design for those two, judge them first, show the owner
pictures of them.  It is the default screen of `kiek.js` and `speel.js`
(`--viewport s23`; the tab: `360x660@3:s23-tab`); a lying tablet is `--viewport
1024x768@2:ipad-land`, an upright tablet `--viewport "768x1024@2:ipad"` — the game
lays that out as a large upright phone and the tools tap in the game's units
(`tools/eenheid.js`, `[probe] zoom=`).  `tools/staand.sh tmp/uit "768x1024@1:ipad"`
takes every room and every game's first card on it; `EXTRA="--antwoord schrijf"`
answers as a new hotel does.

Android profiles (2026-10-09), the same table in `kiek.js`, `speel.js` and
`probe.js`: `--viewport pixel7` (412×915), `pixel7-land` (915×412), `galaxy-a`
(360×800), `galaxy-tab` (1280×800), `galaxy-tab-staand` (800×1280) — touch, an
Android-Chrome user agent (a tablet without "Mobile"); the old `BxH[@dpr][:naam]`
form and the defaults are unchanged. `probe.js` taps with the mouse when a
profile has no touch (`--geen-touch` works again). Firefox is not installed for
Playwright, so there is no `--browser firefox`. Parents' guide:
`docs/SPELEN-OP-ANDROID.md`.

Godot is `~/.local/bin/godot` (4.7.2.stable); set `GODOT=` if it is not on
`PATH`. Export templates: `~/.local/share/godot/export_templates/4.7.2.stable/`.
Playwright for probe.js: `/home/pc/work/ergomouse/node_modules/playwright`.

Sandbox rules (write ONLY inside this workspace — never outside it):

- **Every log, screenshot and scratch file goes in `tmp/` in this repository**,
  never in `/tmp`. `tmp/` is git-ignored, so it never shows up in a commit.
  Use it like this, always with a relative path from the repository root:

  ```bash
  mkdir -p tmp/log
  DH_TEST_FILTER=sleutels tools/test.sh > tmp/log/k1.log 2>&1; echo "exit=$?"
  DH_LOG_DIR=tmp/log tools/export.sh                 # export + import logs
  node tools/kiek.js --kamer keuken --uit tmp/kiek   # screenshots
  ```

  `tools/import.sh`, `tools/export.sh`, `probe.js` and `kiek.js` all read
  `DH_LOG_DIR` and create the directory themselves; without it they fall back to
  `/tmp/dierenhotel-log`, which is outside the workspace. So pass `DH_LOG_DIR`.
  Writing outside the workspace costs an approval prompt and stalls the run
  until a human answers it; staying in `tmp/` keeps you going.
- Godot writes editor settings to `$XDG_CONFIG_HOME/godot` on every run; when
  that is denied it logs an ERROR that trips the export gate. `tools/export.sh`
  sets this itself, so a plain `tools/export.sh` needs nothing. For a raw
  `godot` call set `XDG_CONFIG_HOME=$PWD/tmp/godot-config` yourself. NEVER
  redirect `HOME` or `XDG_DATA_HOME` for an export: the templates live in the
  real home. There is no `--user-data-dir` flag in Godot 4.7.
- `tools/test.sh` and `probe.js` work unchanged in the sandbox.
- Never run the suite and an export at the same time in one checkout (shared
  `.godot/` cache; it crashed the suite once).
- Do not commit or push unless asked. Never commit `.godot/` or `build/web/`.

Workflow for a change: read the game's `spel.gd`, its `test_<id>.gd` and the
matching spec section (`games-a.md` for bedden/sleutels/meubels/tobbe/voerkar,
`games-b.md` for zwembad/wekker/hinkel/was/kraam) → edit → run
`DH_TEST_FILTER=<id> tools/test.sh` → run the full `tools/test.sh` before you
report done. Add or adapt tests in the game's own test file.

## 4. Architecture: the eleven autoloads

All identifiers are Dutch. `x`/`z` are floor coordinates in voxels, `y` is
height; rooms have walls at x = 0 and z = 0. Public functions listed are the
ones a game or a feature normally needs.

| autoload | owns | key API |
|---|---|---|
| `Art` | voxel models, baking to plates (`Plaat`), golden-image cache | `registreer_model(naam, fn)` (namespace with your game id), `model`, `plaat`, `bak`, `dier(kind, pose, g)` |
| `Rooms` | the rooms as data (`Kamer`, `lijst()` counts them), doors, paths, furniture slots | `get_kamer(id)`, `plek(kamer, fx, fz)`, `deur`, `pad(van, naar)`, `om_het_water`, `meubel_zet/meubel_weg/meubels`, `slots/slot`, `vrij_vak`, `ingang(kamer)` (the receptie's front door, outside the door graph), floors: `etage(kamer)`, `etages()` (top down), `op_etage(e)`, `lift_kamers()`, `lift_kamer(e)`, `via_lift(van, naar)`, `lift_punt(k)`, `buren(kamer)` |
| `Hits` | the hotspot layer: buttons/drop targets on world objects, band grid, 0 % overlap; the hotel's buttons (doors, the lift, bell, board, game entries, bowls) choose their place against what stands STILL — a walking guest moves none of them, one who stands on a place for 8 ticks makes it step aside once (2026-09-24, `tests/test_knoppen_staan_stil.gd`); name plates give way to them; a game's own FIELD (`kind: "eigen"` + `paneel: true`, 2026-12-27: the slate of `schooltje`) gets the foot of an upright phone's panel under the docked card, as high as the panel leaves (`_eigen_veld`, `VELD_MIN`), and is placed like any own picture where there is no panel; a hotspot made with `tik_vlak` (the hotel's bowls and doors, 2026-09-25) also takes a tap on its OBJECT — its catch area presses the button (`Hits.tik_onder`). While a HOTEL sum is on screen (no game runs: the check-in, the bill, the quick sum) the room's game entries, the in-world board, the bell and the lamp leave the glass as the door and lift signs do (`SOM_WIJKT`, `tests/test_balie_rustig.gd`) — a borrowed button and the evening's families stay, and during a game nothing changes | `maak(o)` (option `reken: true` = a maths tap/drop, a graded manipulative; `vrij: true` = an in-game free action, refused once the Rekenwacht budget is out; every tap and drop passes `Reken.laat_door_spot` first), `weg(id)`, `wis_eigenaar(door)`, `leen/geef_terug` (`geef_terug` restores the hotel's own `reken`/`vrij`), `spot(id)`, `dekking(id)`, `lijst()`; signal `hotspot_getikt` |
| `World` | camera/room in view, guests (`Dier`), movement, decor, particles | `naar(kamer)`, `kamer_nu()`, `dier(id)`, `dieren(kamer)`, `await stappen(id, punten)`, `await ga(id, x, z)`, `reis(id, kamer)`, `kom_binnen(id, x, z)` (a new guest through the front door, per kind), `vlak_van_ingang()`, `slaap`, `pose`, `mood`, `decor(kamer, o)`, `decor_weg`, `zet_bak`, `spetter(kamer, x, z, n, kl)`, `scherm(x, z, y)`, `verberg_bed(kamer, slot)` (a free bed out of sight until the camera leaves the room); signals `kamer_veranderd`, `getekend`, `reis_gestart` |
| `Snd` | 18 procedural sounds + per-room ambience loops, and per guest kind a sad and a happy sound (2026-09-24) | `tik plop ja hoera bel deur kar munt ster plons au klok hup tover dag brief terug zacht`, `ding` (the desk bell), `lift(op)` (the lift to another floor: a hum gliding up or down, then a ding-dong; `lift_op`/`lift_af`), `sfeer(kamer)`, `dempt()`; `dier_sip(wie)` (plays in `Ui.misser` and when a shop sends an animal out, instead of `zacht`), `dier_blij(wie)` (follows every `ja()` for the animal of the turn); since 2026-10-01 every player plays its buffer `LUID_DB` (12 dB) louder (`volume_db`; buffers and the HTML oracle unchanged), and thirteen world sounds `klik kassa zwiep knabbel pluk gewicht sleutel plof sticker bubbel kleed(aan) avond` (`wereld_namen()`; coins earned, a sheet opening, eating at a bowl, the photo booth, …; `krijt` 2026-12-27: chalk on the writing board, at most nine times a second); tests listen via `gehoord()` or `luister(fn) -> Array[String]` |
| `Ui` | cards, bubbles, strips, toasts, sheets, theme, text rules | `somkaart(obj, som, o)` (`reken: true` marks a maths card without a number answer or sum line), `wolk(o)`, `wolk_weg`, `getal_tag(obj, n)`, `bron(obj, o)`, `toast(tekst)`, `blad_open/blad_dicht`, `naamplaat`, `keur_regel(id, zin)`, `is_som(id)` (while a sum is on screen the room bar and the unborrowed door signs are hidden; outside a game the hotel's game entries, board, bell and lamp too, 2026-12-17); `maak_knop` kind `"eigen"` = a game's own Control placed by `Hits` (the wekker's big clock); `dutje` (the `UiDutje` meter against guessing: `slaapt()`, `punten`, `probe_regel()`; every `misser` feeds it, `Reken.goed` relieves it); `spreek(zin)` (read aloud, `voorlezen`: see Voorlezen below) |
| `State` | the save (`State.s`, JSON, atomic), band; THREE hotels (save slots, owner 2026-10-01): hotel 1 = `user://dierenhotel.json`, 2/3 = `user://dierenhotel-2.json`/`-3.json`, the one in use in `user://dierenhotel-keuze.json`; every save from the tablet or a file passes `ontleed()` | `bewaar()`/`lees()` (act on `State.hotel`), `HOTELS`, `kies_hotel(n)`, `lees_hotel(n)`, `ontleed(tekst)`, `hotels()`/`samenvatting(n)`, `vrij_hotel()`, `exporteer(n)`, `zet_hotel(n, s)`, `nieuw_spel()`, `spel_data(id)`, `band()`, `tel(goed, ms)`, `n_gasten()`, `max_gasten()`, `plek_voor_gast()`, `kamers_met_plek()`, `plek_in(kamer)`, `bed_plek(kamer)`, `bed_vrij(kamer?)`, `gasten_in(kamer)`, `zet_eigenaar(n, naam, dier)` (save field `eigenaar`, §4 "Van wie is dit hotel"), `herstel_bedden()` — beds stand on fixed bed places per bedroom (4 each, `Rooms.meubel_zet` snaps to the next free one), so the hotel holds 8 guests (2026-09-24) |
| `Econ` | stars, coins, the bill | `sterren(n)`, `geef_munt(n)`, `buidel(totaal)`, `splits(n)`, `rekening(o)`; signals `sterren_veranderd`, `munten_veranderd` |
| `Games` | registry of minigames, start/stop/supersede | `lijst()`, `definitie(id)`, `actief()`, `ontgrendeld(id)`, `start(id)`, `stop()`, `hersteek()`, `verhuis(kamer)` (the running game's room walks along with its animal); signals `spel_gestart`, `spel_gestopt` |
| `Hotel` | day cycle, wishes, board, check-in, evening round, letters, hotel buttons | `start()`, `bel()`, `morgen()`, `avondronde()`, `taak_af(id)`, `spel_taken()`, `wens_af(gast, welke)`, `kies_kamer(kamer)` / `checkin_terug()` / `wijs_bed(kamer, bed, {loop})` (check-in steps 3–4), `komt_eraan()`, `volg(id)`, `stop_volgen()`, `hotspots()`, `naar_kamer(id)`, `lift_knop_id(kamer)` (`lift_<kamer>`), `vraag_lift(kamer)` (what the lift sign does); signal `lift_gevraagd(kamer)` (the shell opens the lift's tower sheet, `[probe] lift open kamer=`) |
| `Reken` | the Rekenwacht ("maths guard", 2026-10-09, §1 rule 6), registered LAST: counts every tap/drop once as `reken` or `spel` where it is dispatched (Hits, answer strips, room bar, sheets, board cards, chrome, floor plan, game bar); the free budget (`BUDGET_MAX` 12, refilled only by right answers), the clock (`TIJD_MAX` 180 s of active play, `ACTIEF_S` 20 s), the rekenmoment (free taps refused, room bar + door signs dimmed to `DIM`, the big `reken_knop` "➕ Rekenen" at the foot) and the quick sum (`reken_som`: biscuits on the floor, "🍪 Hoeveel koekjes zie je?"); kept in `user://dierenhotel-reken.json`, OUTSIDE the hotels (reload, another or a new hotel reset nothing) | `tik(soort, bron)`, `goed(bron)` (Ui calls it for `goed: n` strips; games use `ctx.reken_goed()`), `vrij()`, `budget()`, `aandeel(venster)`, `beurt()` / `aandeel_beurt()` (`{reken, spel, goed}` since `Games.spel_gestart`, kept after stop), `mag(bron)`, `laat_door(soort, bron, knop, vrij_actie)` (THE gate for a game's own Button: `if not Reken.laat_door("spel", "<game>:<what>", knop): return`), `laat_door_spot(spot, drop)`, `soort_van(spot)`, `doe_rekenen()` (= the big button: top maths card on the board — never the bell's or the moon's card, it rings no guest in and starts no evening, 2026-12-17 — → guest at the desk → maths game in this room → quick sum), `snelle_som()`, `totaal()`, `probe_regel()`; signals `rekenmoment(aan)`, `veranderd`; test hooks `klok`, `verstrijk(s)`, `voor_test()`, `zet_wacht(aan)`, `lees_opnieuw()` |

**Schrijven** (2026-12-27; the idea of Leesspel and Baab, where writing with a
finger is the heart of the game; `tests/test_schrijver.gd`,
`tests/test_schrijfvlak.gd`): `UiSchrijfvlak` (`ui/schrijfvlak.gd`) is a Control
with 1–3 boxes (H, T, E over them) the child writes the ANSWER in, a digit per
box, in chalk.  `vlak.vraag(hokjes, antwoord)`; signal `oordeel({soort, getal})`:
`goed` (it stands there tidily in gold, the vlak is shut), `mis` (another number
read FOR CERTAIN: it shows for 1.3 s what it read and wipes itself) or
`onleesbaar` (a box it cannot read wipes itself — NEVER a miss, the reader may be
the one who is wrong; not an interaction for the Rekenwacht).  No "ready" button
(R1): 0.45 s after the finger left it is right at once when the answer stands
there, after 1.6 s it reads what does; a number with fewer digits than the answer
gets 4 s, and a RIGHT beginning waits as long as the child needs — but a forgotten
nought (54 for 540) is read as 54 after 10 s (`NUL_S`), at once in the last boxes.  Forgiving for
whoever means the answer (wobbly, slanted, mirrored, a 7 in the tens' box, a
nought in front); another digit is never right, and 24 is not 42.  `vlak.mag`
(Callable) shuts it during the pause after a miss and the nap; `vlak.lei = true`
draws its own slate (for a vlak that lies in the panel instead of on a board);
`weer_open` after a miss was wiped.  The reader is `Schrijver`
(`core/schrijver.gd`, Leesspel's `spel/kern/schrijver.gd` with only the ten digits
of `core/cijfers.json` and `cijfer()`/`is_cijfer()` added; **it carries Leesspel's
GPL-3.0-or-later line** — this repository has no licence file, the owner decides
what that means here): template matching on pen strokes, order and direction do
not count.  Measured with the imitated child's hand (`tests/kinderhand.gd`): 99 %
of real digits score under 0.31, about 3 % of scribbles count as a certain digit
(`HOKJE_ZEKER`, `HOKJE_LANG`).  **Never measured on a real child's hand.**  A test
writes with `vlak.proef_schrijf("42")` and lets time pass with `verstrijk(s)` or
reads at once with `oordeel_nu()`; `speel.js` writes with `schrijf <getal>`.  Used
by one game so far (`schooltje`, §6); a second game takes the vlak, connects
`oordeel`, counts a `goed`/`mis` with `Reken.laat_door("reken", "<id>:schrijf")`,
calls `ctx.reken_goed()` / `ctx.ui.misser(kaart, dier)` and gives the card
`reken: true` — on an upright phone as its own hotspot with `paneel: true`.

**Het avontuur** (owner 2026-12-28: "een soort van avontuur … met progressie dat
het kind steeds hoger op in het hotel kan komen … meer unlockables and rewards";
`hotel/avontuur.gd` = `Avontuur`, `Hotel.avontuur_stap`, `ui/avontuurbanner.gd`,
`tests/test_avontuur.gd`): the hotel opens room by room for stars EARNED. Six
rooms are open from the start (`Avontuur.START`: receptie, gang, kamer1, kamer2,
keuken, tuin — what the check-in, the beds, the voerkar, the bill and the evening
round need); nineteen open in order (`Avontuur.STAPPEN`; nine until 2026-12-31,
whose stars did not move: zwembad 4, kas 9, **liftkamer 12**, postkamer 15,
**aquarium 19**, bakkerij 22, wasserij 30, **kelder 35**, winkels 40, **badhuis 46**,
speelzaal 52, muziekkamer 65, dakterras 80, **kermis 90, circus 100, glijbaan 110,
klokzolder 120, berghut 130, raketbasis 140** — the rocket is the goal, the roof keeps
its firework), each after a room that leads to it, a new floor always
through its lift room. Save field `avontuur = {ster, open, vrij, nieuw}`: `ster`
counts every star that comes in (`Econ.sterren`, n > 0) and never goes down — the
⭐ badge can (stickers of the meubelboek are bought with stars), and a game gives a
star only once a day (`State.ster_gehad`) — so every child-facing text says "nog N
⭐", never a total. `Avontuur.is_open(s, kamer)` is the one question;
`Games.ontgrendeld` asks it (`Games.kamer_open`), so entries, board, dagmenu, "➕
Rekenen", wishes and the plakboek follow; `Games.start` and `Hotel.naar_kamer`
refuse and call `Hotel.zeg_slot` ("🔒 Nog 3 ⭐ voor het zwembad", a toast). A shut
door's sign is "🔒 <naam>" with badge "N ⭐" (`data.op_slot`: `Reken.LUISTER`, never
counted or refused); a shut chip of the room bar shows 🔒 and is pale; the tower
sheet (the map and the lift) draws shut rooms grey with their stars, the next one
with a rim and a bar, and answers a tap on the sheet itself
(`UiPlattegrond._zeg_slot`). The ⭐ badge carries a pill with the next room's
pictogram and the stars to go (`UiHud.doel_pil`). A room opens in
`Hotel.avontuur_stap` (after every `render`, retried each second) only when no
game runs, no check-in or bill is open, no sum is on screen and no sheet is up:
list, present (`munten`), wardrobe piece (`stuk`), save, then the banner ("🔓 Het
zwembad is open!", `Snd.hoera`, confetti; a firework at the roof) with
`World.levendig()` or a toast without; `nieuw` makes the door or lift sign towards
it pulse and its games lead the board until the child walks in. A save without the
field (every hotel of before) keeps its stars as earned and opens every room they
reach plus every room it used (`Avontuur.gebruikt`: `gespeeld`, the album,
furniture, guests, wishes, `kamerNu`): an existing child loses nothing. `vrij:
true` opens everything (the switch `Kavontuur` "🔓 Alle kamers open" on "📊 Voor
ouders", `systeem:`; switched off again, rooms in use stay open). **Rewards**:
coins per room (5–20); an earn-only wardrobe piece in `ArtGasten.KLEDING` that
no stall sells for EVERY room that opens (since the afternoon of 2026-12-28:
zwemband, tuinbroek, medaille, schort, pyjama, rugzak, cape, vleugeltjes,
sterrenkroon, in the order of `STAPPEN`) — into every guest's wardrobe; the newest
present goes on over an older present in its slot, never over a bought piece, and
a guest who checks in later gets them all in his wardrobe but puts on only one,
picked by his id (`Hotel.avontuur_kast`, `intrek`: or every later guest would
walk in wearing the same four things); a cup per room (`Avontuur.beker`: bronze / silver / gold
= the lowest `Plakboek.graad` of its games; on the map and behind the room's
heading in the plakboek, a toast at the turn that completes it); a rank from stars
earned (`Avontuur.RANGEN`: Hulpje 0, Piccolo 10, Portier 25, Receptionist 45, Chef
62, Directeur 80, Torenwachter 110, Astronaut 140; on the hotel's tile of the start sheet, a toast at promotion).
Nothing before a right answer, nothing ever taken away. The test runner switches
the adventure OFF before every test (`Hotel.avontuur_voor_test`, `Avontuur.aan`:
everything open, as before); `Proef.avontuur_aan()` switches it on. `kiek.js` and
`speel.js` seed `avontuur: {vrij: true}`, `probe.js` adds `?avontuur=vrij`;
`--avontuur` on each gives the real thing (`--vers` is always the real thing).
Probe lines: `[probe] slot kamer= nog=`, `[probe] avontuur open kamer=`, `[probe]
avontuur meld "…"`, `[probe] toren slot=`.

**Hoe geef je antwoord** (2026-12-28, owner: "Ik wil het bord met krijt graag
als standaard optie" and "een optie om de nummers te zeggen in plaats van te
schrijven"; `hotel/antwoord.gd` = `Antwoord`, `UiKeuzes`, `tests/test_antwoord.gd`,
`tests/test_antwoord_spellen.gd`): a number card (`goed: n`) is answered in one of
three ways, kept per hotel (= per child) in the save field `antwoord`:
**`schrijf`** — the child WRITES the number on a slate (`UiSchrijfvlak`), the
DEFAULT, also for a save from before the field; **`zeg`** — it SAYS it into a
microphone (`UiZegvlak`, below); **`knop`** — one tap on four buttons, as it always
was.  Chosen on the "Wie speelt er?" sheet (below).  `Ui.antwoord_wijze()` is what
the cards ask (`zeg` on a device that cannot listen is `schrijf`).  **No game
knows about it**: `Ui.somkaart` hands the strip a `schrijf` spec ({wijze, hokjes,
goed, kies}) and `UiKeuzes` is a BOARD instead of buttons **where the strip
docks** — beside the card in a tablet's tall bar (`Ui.balk_naast()`: the card gives
up to 42 % of the bar's width, `_zet_naast`, `UiSomkaart.herzie_balk_breed`), under
it in the side column of a phone on its side, and **in the card's sum line on the
panel of an upright screen** (2026-12-28: "6 × 7 =" and then the slate, where the
answer box was — `Ui._inlijn`, `UiSomkaart.zet_inlijn`: the box becomes a see-through
placeholder of the board's size, `Ui.balk_plek` lays the strip over it
(`inlijn_plek`), and when the strip is gone it is the answer box again at that size,
so the card does not jump; "72 − ▢ = 27" works the same.  One row less than a box
over a board: a card of two sentences keeps its slate on a panel of 200 units.
Where the sum and the least board are wider than the card together — four numbers
to add — the board stands under the card as before, `_inlijn_nee`).
The bar measures the fit with the board at its least (`UiKeuzes.maat_vlak("min")`:
boxes 60 high, 74 on the panel and 60 only when that does not fit, `maak_krap`) and
then gives it what is left (`Ui._vlak_rek`, up to boxes of 104).  On the panel the
card's letters step down at most `Ui.VLAK_TRAP` rungs for a board (a sentence of
18).  **Buttons stay** where a board has no room: a floating card (`balk: false`,
the 740×360 phone, a card that does not fit the bar), a card too tall for the
panel with a board (two sentences and a sum: the check-in), a number of more than
four digits, a negative answer, and a card with its own `keuzes` — unless that
card says which number it asks for: `"schrijf": {"goed": n, "kies": func(n, kaart)}`
beside its `keuzes` makes the strip a board too, where one fits, and the GAME
judges any number, as it judges a button (`Ui._schrijf_van`, `Ui._eigen_antwoord`;
with `knop` nothing changes).  Six cards do (2026-12-28): trommel, machine, nota
(repair and total), foto (the price), the meubelboek's till and hinkel's hop
count.  Left with four buttons on purpose: zwembad (the owner's rules are verbatim
in the spec), the shops' change sum, and boeking, snoeppot, film, post, pakje,
route, which do not ask for a plain number.  One answer
path for a tapped, a written and a said number (`Ui._getal_antwoord`): the miss
(`Ui.misser`, the dutje), `Reken.goed`, the thinking time and `on_ok(n, kaart)` —
so **`on_ok` can get ANY number now**, not only one of the strip's four (every
game that opens with a number card is played that way in
`test_antwoord_spellen`).  A written or said number counts once as `reken`; a
scribble or a word that was not understood counts as nothing and is never a miss.
A game that draws its card again after a miss gets a new board that still shows
what the old one read (`Ui.bord_mis`).  Boxes: `Antwoord.hokjes(goed, max)` = the
card's digit budget, more when the answer is longer (the slate takes up to four:
D H T E).  The test runner pins `knop` before every test
(`Ui.antwoord_voor_test()`); a test that writes or speaks says
`Ui.zet_antwoord_proef("schrijf")`.  `kiek.js` and `speel.js` seed `antwoord:
"knop"` so every older command still taps `id_keuzes#k/n`; `--antwoord schrijf`
plays it as a new hotel does (`schrijf <getal>`), `--antwoord zeg --oor` by voice
(`zeg <getal>`).  The shell reports a board as `[probe] schrijfvlak …` /
`[probe] zegvlak …` after its strip's line (`Ui.bord_veranderd`).  `schooltje`
keeps its own big board and is written in every way of answering.  An empty slate
in a card shows a faint ✍ (`UiSchrijfvlak.wenk`): "write here" without a word.
With the board in the sum line, 28 of the 41 games that have a first card show a
slate on a 360×660 phone and 27 on an upright iPad (9 before); the others ask for
a word, a time or a name.  Not tried by a child; on a phone the boxes are 66 × 77
units (about 12 × 14 mm), on an upright tablet 1.6 times that.

**Zeggen** (2026-12-28; owner: "Voeg een optie toe om de nummers te zeggen in
plaats van te schrijven" and, the same day, "Waarom werkt zeggen alleen met
internet? We hebben toch lokale spraakmodellen ook in de andere games zitten?";
`tests/test_getalwoord.gd`, `test_spraak.gd`, `test_zegvlak.gd`,
`test_zegregel.gd`): `UiZegvlak` (`ui/zegvlak.gd`) is the spoken twin of
`UiSchrijfvlak`, with the same contract (`vraag(hokjes, antwoord)`, `toon_goed`,
`toon_mis`, `is_dicht`, `inhoud_maat` 260×132, `mag`, `lei`, `verstrijk`, signals
`oordeel` and `weer_open`) plus `geeft_op()`. One big microphone ("🎤 Zeg het"); a
tap and it listens to ONE utterance ("👂 Ik luister"), never by itself, and the
microphone is let go after it. **The ear runs on the device**: `web/oor/` beside
the page — Vosk (Kaldi, Apache-2.0) as WebAssembly (`lib/vosk-kern.js`, generated
from vosk-browser 0.0.8 by `tools/maak_oor_kern.sh`), the small Dutch model
(`vosk-model-small-nl-0.22.zip`, 40 MB, not in git: `tools/haal_oor.sh`, pinned
sha256, copied by `tools/export.sh`), a worker (`oor-werker.js`) and the
microphone glue (`oor.js`, taken from Leesspel's ear, GPL line on top). No sound
or text leaves the device, there is no online recogniser behind it (the browser's
`SpeechRecognition` of that morning is gone), it works without internet once
stored (Cache Storage `dierenhotel-oor`, by name and sha256, never through the
service worker) and in Firefox. Only a zegvlak on screen fetches it
(`Ui.spraak.bereid()`): a hotel that writes or taps loads nothing. First use:
about 42 MB with a ring round the microphone; a tap before it is there waits ("⬇
Even wachten"). **The recogniser is never told the answer**: `luister()` takes no
argument, a turn is only a number, and the only help is a fixed list of number
words, the same for every sum (`LIJST` in the worker); it writes number words and
"iets" for anything else. `Ui.spraak` (`UiSpraak`): `kan()`, `bereid()`,
`luister(op)`, `stop()`, `bezig()`, `laad_deel()`, signals `gehoord({soort:
tekst|stil|fout, alternatieven: [{tekst, zeker}], onbekend})`, `stand({fase:
laden|vraagt|luistert|stem|klaar, deel})`, `veranderd`; `BLIJVEND` errors
(microphone refused, none) switch it off for the session, `RUST` errors (`laden`,
`herkenner`) for 120 s. The rule is `Zegregel.beoordeel(uit, antwoord, vorige)`
(`core/zegregel.gd`, pure): exactly one number that is the answer is right; two
numbers are never an answer; another number is heard ("👂 24", then "🗣 Zeg het nog
eens", no miss) and is a miss only when the SAME number is heard twice in a row,
confidence ≥ 0.95 both times, nothing else said, and it does not look like the
answer (`lijkt_op`: same tens or units, a part of it, -tien/-tig; reversed digits
do not look alike). `geeft_op()` after three hearings without the answer or an
error that stays: the strip puts the slate there. Measured with synthetic voices
(`tools/oor_meet.mjs` → `godot/dierenhotel/tools/oor_keur.gd`, 3 144 utterances of
0..1000, 20 voice variants; the table is `tmp/oor/slot/meting.txt`): right 84–91 %
(95 % on clips a strong recogniser also reads), another number 5–10 %, a right
answer said twice becomes a miss in 0.1 %, the slate after three tries in 4 %; a
voice pitched up by a third (the only stand-in for a child) 86 %; 15 dB room noise
88 %, 5 dB 45 %; one off is heard as the answer in 1.4 % (36 said for 37: a
quarter of the tries); verdict 0.8 s after the word on one thread (about 1 s on a
device 4–6× slower), +200 MB memory. **Leesspel's own ear (tinyasr) was measured
first and not used**: on the same clips it read 80 % exactly (86 % clean) with 15
% other numbers, every fixed help list made the teens and tens worse, and it cost
seven times the compute — it is built to follow a sentence it knows, not to hear a
loose number; the engine sits behind one door (`window.dhOor`: `laad`, `luister`,
`stop`), so another can take its place. Tests pretend an ear with
`Proef.doe_alsof_oor()`; `Ui.spraak.proef_hoor([...], 1.0)` reports as the real
ear does, without a confidence it is an ear that vouches (one hearing is a miss);
`proef_stand`, `proef_stil`, `proef_fout`. Tools: `speel.js --oor` + `zeg
<telwoord>` (fake ear, `tools/nep_oor.js`; a first other number is only heard, the
second time it is the miss), `speel.js --mic tools/oor_wav/zevenentwintig.wav` +
`zeg x` (the REAL ear with Chromium's fake microphone), `node tools/oor.js` (door,
real ear, offline, slow devices, memory), `node tools/oor_firefox.js`. **Never
tried with a real child, a real microphone or a real phone.**

**Het wachtspel** (2026-12-27; the idea of Leesspel's "letters in de wind";
`web/shell.html`, `window.dhShell.wacht`, `tools/wachtspel.js`): the loading page
is honest and has something to do.  The bar is nine tenths for what came in over
the line and one tenth for the engine starting, and never goes back.  When the
loading is not nearly done after 1.5 s (never on a quick line; `?wachtspel=1`
forces it), numbers drift past and a row counts on in jumps (`4 · 8 · ▢ ▢ ▢`,
"🐾 Welk getal komt nu?"): a tap on the next number catches it, any other number
wobbles and drifts on — nothing is wrong, there is no clock.  Jumps of 2, 5, 10,
3, 4, 6, 8, 7, 9, a star per row.  When the hotel is in while a child caught
something in the last six seconds (the seconds the page stands still while the
engine starts do not count), the sheet stays until the row is done or
"▶ Naar het hotel" is tapped (at most 12 s); when nobody plays the hotel is there
at once — so `kiek.js`, `speel.js` and `probe.js` never see it.  Plain ES5 in the
page, before the engine exists; the numbers drift with a transform, so they keep
moving while the engine compiles.  Not played by a child yet.

**Wie speelt er** (2026-12-27 as "Van wie is dit hotel", renamed by the owner
2026-12-28; the idea of Baab's and Leesspel's profiles; `hotel/eigenaar.gd` =
`Eigenaar`, `ui/profielkeuze.gd` = `UiProfielkeuze`, `tests/test_profiel.gd`): a
hotel can have an ANIMAL and a NAME, so a child knows its own hotel on the start
sheet ("🦊 Sara" instead of "🐰 Hotel 3").  Save field `eigenaar = {naam, dier}`
(both "" = "Hotel n" with the animal of its place, as before; a save without the
field loads with that; `Eigenaar.normaliseer` in `State.ontleed`).  The start
sheet's small `🐾 Dier en naam` (`Kprofiel`; with more than one hotel first which)
opens "🐾 Wie speelt er?": six animals (`Kdier0..5`, `Eigenaar.DIEREN`; a second
tap on the chosen one gives the hotel its own animal back), `Naam: …` (`Knaam`) —
in a browser the page asks (`window.prompt`, the phone's own keyboard), elsewhere
a field on the sheet — and under "Hoe geef je antwoord?" the ways of answering
(`Kwijze_schrijf`, `Kwijze_zeg` only where `Ui.oor_kan()`, `Kwijze_knop`; save
field `antwoord`, `State.zet_antwoord`; with 🎤 chosen one line for the grown-up,
`UiTekst.ZEG_OUDERS`: the voice stays on this device, the first time 40 MB is fetched).  On a
phone on its side the name and the ways share one row.  A name is cleaned
(`Eigenaar.schoon`: one line, twelve signs, only what the fonts have).  Written at
once (`State.zet_eigenaar`), rides along in `💾 Bewaar` / `📂 Open`, and NOTHING in
the game reads the animal or the name (`test_profiel` scans the source).
`UiTekst.hotel_naam(n)` is still "Hotel n" (the parents' sheet, the file name);
the tile uses `hotel_titel` / `hotel_dier`.

**Levendig** (owner 2026-12-15: "extra animaties en geluid om het allemaal
levendig te laten voelen"; `wereld/sfeer.gd`, drawn by `wereld/sfeer_laag.gd`
over the room, `tests/test_kamerleven.gd`): the room in view has a small life
of its own — steam over the `fornuis`, smoke from the bakery oven, bubbles over
a `wasmachine` (sometimes a `bloop`), a glint on the pool, butterflies at
flowers, leaves from a `boom`, notes from a `muziekdoos`, fireflies at the night
lanterns, a falling star (`sterval`), cloud shadows outdoors, dust in a window's
light, a bird (`vogel`), a sleeper who snores (`snurk`), dust behind walking paws
outdoors; the evening round tints the room to dusk; about one day in five
(`WereldSfeer.regen_dag`, never day 1–2) it rains outdoors (sfeer loop `regen`),
in December–February it snows instead.  Events: a right answer → the animal of
the turn hops (`World.juich`, drawn only: `Dier.hup`, `World.hup_hoogte`) with
gold sparkles; a star → confetti (`World.feestje`); a wish → hearts
(`World.hartjes`); a new guest → the lobby hops in welcome; now and then a free
guest hops and says his happy sound (never during a game or a sum); a coin or
star flies to its HUD badge; an answer button squashes; the turn of the day
shows for a moment over the room (`Ui.dagwissel`, `ui/dagwissel.gd`: a sun with
"☀️ Dag 4" at `Hotel.morgen`, a moon with "🌙 Avond" at the evening round).  All of it is
decoration: its own particle list (`World.sfeer`, not `World.deeltjes()`), its
own generator, no state, no hotspot.  `World.levendig()` = on and not reduced
motion; the test runner switches it OFF before every test
(`World.sfeer_voor_test()`).  What each game's OWN world does after the right
answer is scored 0–3 per game in `docs/onderzoek/2026-12-17-beloning-per-spel.md`,
with the eight payoffs added that day (was, weeg, nota, kegels, eendjes, recept,
wekker, boeking — levendig only, inside each game's existing closing wait) and the
next ones to do.  Off screen, a guest the desk waits for walks `World.GROF_HAAST` (3×) faster, one a game waits for `World.GROF_HAAST_SPEL` (6×).  The checkout (2026-12-17,
`tests/test_uitchecken_leven.gd`): in the evening round every guest who goes
home walks to his place in the queue at the desk (`Hotel._avond_naar_balie`,
`World.balie_wacht`: 3× off screen, never wanders off; the queue is ONE level
row on the glass, `Hotel.balieplek(i)` stepping 17 left and 17 into the room; the
👪 bubble hangs on his box there with `op: "gast"` — beside him, on no other guest,
and his name plate steps aside (`Hits._bij_gast`) — also with levendig off, and he
shows no wish that evening), the right bill answer makes coins hop onto
the till (`World.betaal`, sfeer `munt`, `Snd.kassa`) and the 💰 coin fly from
there (`UiHud.munt_van`), and he hops, says his happy sound and walks out
through the front door (`World.vertrek`) — the save is final before he walks,
`sync` leaves a walker alone, and he is gone on the threshold, when another
order takes him, at `Hotel.morgen`/`herstel_wereld` (`World.vertrek_wis`) or
after `VERTREK_MAX` ticks.  The morning opens in the bedroom where most guests
slept: they lie in bed a beat and get up one by one with a stretch and a hop
(`World.sta_op`, `Hotel.OPSTA_EERST`/`OPSTA_NA`) as "☀️ Dag N" fades, then go to
their wish, and after `Hotel.OCHTEND_S` the lift takes the camera down to the
desk unless the child went elsewhere.

**Het personeel** (owner 2026-12-20: "kan je misschien wat dieren bij elke kamer
toevoegen het voelt allemaal erg leeg. Dus dieren achter balies die dingen
verkopen of badmeester dier etcetera" — "Dat zijn niet de dieren van de speler
maar extra dieren allemaal met een passend kostuum voor de kamer";
`wereld/personeel.gd` = `WereldPersoneel`, `art/personeel.gd` = `ArtPersoneel`,
`tests/test_personeel.gd`): twenty-two staff animals, one or more in every room
but the two bedrooms — the receptionist behind the desk and a bellhop at the
front door, a maid in the gang, the cook and a kitchen help, the baker, the
gardener, the pool attendant on his watch stand and the ranja seller, the
grower in the kas, the postman, a vendor at each of the four stalls, the luxe
shop's butler behind his counter and a photographer, the play leader, the
conductor at the music stand, the star gazer and the waiter on the roof, the
laundry worker at the ironing board.  A staff animal is one of the six guest
kinds in another COAT (`ArtPersoneel.VACHT`, a palette per kind) and a COSTUME
(`ArtPersoneel.PAK`: jacket, apron, chef's hat, pillbox, top hat, headscarf,
whistle, postbag, camera …; `ArtGasten.bouw(kind, pose, acc, pak, vacht)`, both
empty = a guest exactly as before, nothing of it in `ACC_NAMEN` or `KLEDING`).
`WereldPersoneel.LIJST` is the one table: id, kamer, kind, vacht, pak, acc, x, z,
`kijk`, and optionally `hoog`, `d`, `doet`, `prop` (his own things: the watch
stand `personeel_uitkijk`, a watering can) and `spel` (the games that need his
place).  They are DECORATION, as
the sfeer is: `World.personeel(kamer)` / `personeel_dier(id)`, never in
`World.dieren()` / `dier(id)` / `sync`, not in N, no name plate, no hotspot, no
save, no room data changed (they are no obstacle either: they stand behind a
counter, against a wall, beside their own thing; a guest's wander place within
`WereldPersoneel.AFSTAND` of one is skipped).  Clockwork on the tick counter
(`World._staf_tik`, only the room in view): breathing and a blink, something of
the job every 5–9 s (`doet`: kijk, tril, snuif, hap, kwispel, blij), and — only
with `World.levendig()` — a happy wiggle and a hop when the camera comes into
the room (`_personeel_groet`) and when a guest there hops for a right answer
(`_personeel_juicht`).  **A market stall hides whoever stands in it** (the
awning covers the inside from where the camera looks), so a stall's vendor
stands in FRONT of it, at its right corner, and fades behind the counter while
his own game runs (`spel`, `World.staf_weg`): the customer of the turn has the
front of the stall to himself.  The same `spel` lets five others step aside for
a game that puts its animal where they stand (the maid for `kegels`, the
postman for `nota` and `route`, the play leader for `sjoel`, the star gazer for
`sterren` and `groepsfoto`, the waiter for `feesttafel`) — found by playing
every game with the staff on (`tmp/pers/kiek_spellen.sh` took a picture of each);
a new game near a member of staff needs the same look.  The test runner switches the staff OFF before
every test (`World.personeel_voor_test()`); `World.zet_personeel(true)` in a test
about them.  To look at them without an export:
`godot --headless --path godot/dierenhotel --script res://tools/bak_dieren.gd -- --personeel --uit ../../tmp/staf.png --poses rust,blijA,snuif`.

**Upright is the home format, also on a tablet** (owner 2026-12-28: "ik wil toch
graag het spel focussen op verticale telefoon en tablet formaat … Dit zal
waarschijnlijk wat redesign vereisen van de huidige maps en gameplay";
`tests/test_staand.gd`): an upright TABLET is laid out as a large upright phone.
`UiThema.zoom_voor(css)`: on a window at least `TABLET_VANAF` 520 CSS px wide and
`TABLET_RATIO` 1.21 times as high, one unit is `zoom` CSS pixels and the window is
`TABLET_BREED` 480 units wide whatever its size (iPad 768×1024 → 480×640 units,
zoom 1.6; iPad in Safari 480×596; 800×1280 → 480×768).  `scenes/main.gd::
_op_venster` sets `UiThema.zoom` (and prints `[probe] zoom=1.6000`), the world
draws that much denser (`World.scherm_dicht`), safe areas are divided by it.  The
frame that is left (480×516 on an iPad) is "staand" — `UiThema.is_staand` has no
ratio rule any more, only narrower than 486 and at least 456 high — so the tablet
gets everything below: the room on top, the panel, the tabs at the thumb, every
game's upright board.  Before this an upright tablet had the lying layout: half
the screen empty and sixteen tiny room chips.  A zoomed window whose frame still
comes out too low (a tall safe area) takes the zoom back (`_zoom_nee`); `?tablet=0`
in the URL gives the old tablet layout to compare, `UiThema.tablet_staand_aan` in
a test.  A nearly square window and every lying screen keep one unit = one CSS
pixel.  Tests put the shell in a SubViewport, so they see the tablet as the
units it is laid out in: `TELEFOONS` in `test_staand` has 480×640 and 480×768.

**Smal en hoog: de kern van een kamer** (owner 2026-12-29: "Herbouw ze smaller en
langer voor verticaal tablet en telefoon formaat" — "Focus op s23 maar neem andere
ook in overweging"; `tests/test_kern.gd`): in this projection a rectangular room
is a diamond twice as wide as it is high, whatever its w and d — so a room is made
narrow by its CONTENT, not by its size.  `Rooms.Kamer.kern = Vector2(u0, u1)`
(`"kern": [u0, u1]` in the room's data) is the band round the room's long diagonal,
in u = x − z (left-right on the screen: the left tip is −d, the right tip +w).
Everything that matters stands in it: doors, the lift, the front door, slots and
bed places, zones, `mijd`, the pool, the desk, the staff, the thing every game's
entry hangs on, every wander place, every cell and wall place a bought piece may
take (`Rooms.in_kern`, `KERN_RAND` 10, `KERN_VAK` 4; a piece from an older save
snaps into it).  The camera fits that band on every screen
(`Rooms.kader_zicht`, `World._bereken_schaal`, `cam_doel`): on a 360 wide phone a
room of 120 × 120 went from 0.71 unit per voxel-px to about 1.05–1.1, its two tips
fall off the glass, and the room is taller than wide — as it already was while a
game ran.  A wider screen shows the tips too (bare floor and wall, a plant).  A
game's own `dichtbij` part is still measured against the WHOLE room, so it keeps
the camera it had.  The numbers: width fit q = 356 / (2·U + 20) for a core U voxels
wide; height fit q = (room part − 4) / (w + d + 66) — in a Chrome tab (318) the
height limits, so a longer room is a smaller one there; on the full screen (422)
the width does.  Aim for a core of 140–160; `test_kern` refuses more than 176.
`godot/dierenhotel/tools/kern_dump.gd` prints per room what stands where, sorted
by u.  A room without a core is drawn whole, as before.

**Staand** (owner 2026-12-21: "Is het mogelijk om een verticale versie voor de
telefoon te maken nu is het enkel geoptimaliseerd voor tablet formaat";
`tests/test_staand.gd`): an upright PHONE has a layout of its own (and since
2026-12-28 an upright tablet is one, above); a lying tablet and a phone on its
side keep theirs to the unit.  One authority: `UiThema.is_staand(kader)` on the
world FRAME (< 486 wide, ≥ 456 high; the ratio rule of ≥ 1.2 went 2026-12-28);
`Ui.staand()` asks it.  The frame runs from edge to edge and is cut in
two by a border that stands still: the ROOM on top (`Ui.kamer_deel()`, always
6 + n × 52, whole button bands) and the PANEL under it (`Ui.paneel_rect()`),
in the paper of the maths bar.  To the world the panel IS a maths bar that never
goes away (`Ui.balk_kost()` is its height also without a card, `balk_aan()` is
true), so what stays clear of a docked card stays clear of the panel, and no
card ever rescales the room or sends `kader_veranderd`.  ONE border since
2026-12-29 (`UiThema.kamer_hoog`): the room part is 318 in a Chrome tab and 422 on
the S23's full screen, walking and in a game alike — a narrow room fills that
height itself ("Smal en hoog" above), and the tiles need no more paper than a card.
Until then the panel was 104 units higher while the child walked, and
`Ui.zet_staand_spel` (still called by `Games.start`/`stop`) moved the border.
*Walking*: the panel holds this room's games as TILES — the same hotspots
`spel_<id>` (and the bell, and any `Hits.maak({... "paneel": true})`), placed by
`Hits._leg_paneel` with op `"paneel"`: a picture of the THING the entry hangs on
and its word; in the room that thing GLITTERS (`UiGlinster` over its box, kept in
`Spot.pip`; owner 2026-12-29: "De icoontjes bij elke opdracht zijn misschien een
beetje saai … als die een beetje glitteren, zodat er geen icoontjes bij hoeven" —
four to eight gold stars that take turns, standing still with reduced motion;
`Hits.PIPS = true` brings back the small round pictogram of before;
`tests/test_glinster.gd`) and the thing itself takes the tap too.  A pulsing one stands first over the
whole width; "➕ Rekenen" has the panel to itself.  *A sum*: every card docks,
never floats: `Ui._bepaal_staand` walks down the rungs `UiThema.STAAND_TRAPPEN`
until card and answers fit (only down within one card).  Four short answers
stand in ONE row, wide words two by two with their whole word (`UiKeuzes.
_bouw_staand`); a choice with `rij: true` on its first item keeps one row.  One
card at a time: another card of the room waits off the glass; a card without
answers leaves the foot of the panel to the game's own `paneel: true` buttons.
*Wishes* (2026-12-28): upright there is ONE wish bubble per kind of wish, over the
first animal that has it, with the number of animals on its corner ("🍪 eten ③",
`Hotel._wens_wolken`, `UiWolk.zet_badge`) — five bubbles of 67 × 45 buried a room
360 wide; a lying screen keeps one per animal.
*Waiting*: `ui/wachtpaneel.gd` shows the animal the game waits for ("Muis komt
eraan"), else the game's name, so the panel is never empty.  *Closer*: a game
whose numbers lie in the ROOM names its part — `definitie().dichtbij = {"van":
Vector2, "tot": Vector2, "hoog": voxels}` — and the camera stands up to 2 ×
closer there while it runs (`World.zet_dichtbij`), upright only; `namen: true`
keeps every guest's name plate (else only the animal of the turn has one).
A game may
also set its part itself when it knows where the turn stands (tobbe).  *What
worked for the boards* (2026-12-22, every game played upright): give the animal
of the turn a place of its own upright (`GAST_STAAND`: a corner or the front), so
that the board gets the rest of the room part in one piece; let the board avoid
that PLACE (`World.vlak_in_rust` at it), not the walking animal, or it jumps;
drop the tablet's width caps; use a flatter or a taller form of the same board;
let an animal who waits renew his wait (`_houd_vast`), or he strolls in front of
it.  A member of staff steps aside for `spel_staand` games upright only.  At the
desk the camera stands close from the moment the guest is there until the
check-in or the bill is over (`Hotel._balie_camera`), the families of the evening
are tiles, and the bill's coins are laid with tiles (`HotelRekening.
_munten_staand`).  A game's upright test starts with `tests/telefoonproef.gd`
(the real shell, one game, any phone size).
*Turning* the phone between upright and lying opens the running game again on its
own saved turn (`scenes/main.gd::_na_draaien`, `Games.herstart`): boards, things
on the floor and the animal's place are chosen for one frame.  A tile shows its
thing, its word and, small in the corner, its pictogram (until 2026-12-29 the same
pictogram marked the thing in the room).
*Chrome*: one row of badges, and `ui/tabbalk.gd` at the thumb: 🗺 Kaart,
📋 Prikbord, 🌙 Avond, 🏨 Hotels (the chrome's own buttons, moved, same names)
instead of the room chips; the game bar takes its place.  The start sheet offers
"⬆ Volledig scherm" in a browser tab on a phone.  `UiThema.staand_aan = false`
gives the old phone layout.  Look at it with `tools/staand.sh` (every room and
every game's first card; judge 360x660 first: the S23 in a Chrome tab; then
`"768x1024@1:ipad"`, the upright tablet).
*The map* (`ui/plattegrond.gd`, `ui/torenbeeld.gd` = `UiTorenbeeld`; a building since
2026-12-28, eleven floors since 2026-12-31) SCROLLS in a window of its own: the title
and `✖ Sluiten` stay put, it opens on the child's floor (or on a room that just opened)
and a swipe never picks a room.  Behind the cells the whole hotel stands from the side:
cellars in the earth, the peach walls, the fair on the roof, and over it a slim tower
through the sky — slide, clock, mountains, rocket — whose shut floors are pale
silhouettes in the colour of the sky.  The lift sheet is the same map.  The room bar
(lying screens) takes at most two rows upright and else scrolls; its map chip comes
first and is pinned.  `speel.js`/`kiek.js` swipe a room into view (`tools/rolnaar.js`).

**Het plakboek** (2026-12-17, `.fanout/specs/godot/plakboek.md`,
`tests/test_plakboek.gd`): the sticker album behind the ⭐ badge (now a Button,
`chroom:Ster`, text still `⭐ n`).  One sticker per game that is not `stub`/`vrij`,
earned when a turn is COMPLETED — `ctx.taak_klaar` calls `Plakboek.beurt_klaar(id)`,
the check-in's end `Hotel.wijs_bed` calls `Plakboek.ingecheckt(g)` (the guest's
sticker + a turn of `bedden`) — silver rim at 3 turns, gold at 6; one sticker per
guest met.  Save field `plakboek` (`{spel: {id: turns}, gast: {naam: kind}, nieuw:
[key]}`, `null` until the first sticker; a save without the field is filled in
`State.ontleed` from `gespeeld` and the guests).  Counting is static in
`hotel/plakboek.gd` (`Plakboek`, on a save dict); the sheet is `ui/plakboekblad.gd`
(`UiPlakboekBlad.open()`, tiles `sticker_<id>` / `gast_<naam>`): a room section per
room with games, an unearned unlocked sticker taps to its room (`plakboek:ga`, a
free tap; not while a game runs or a sum is on screen — then the album is a book
to look at, `UiPlakboekBlad.mag_weg`), a locked one is a grey "?".  Decoration (sound `sticker`, the pictogram
flying to the badge, `✨ Nieuwe sticker!` queued after the toast on screen, `nieuw`
popping in on opening) only with `World.levendig()`, except the sound and the toast.

**Voorlezen** (2026-12-17, `ui/voorlezen.gd` = `Ui.voorlezen`,
`tests/test_voorlezen.gd`): a tap on a sum card's SENTENCE (`Regel`/`Regel2`,
never the sum line, the answer box or the strip) reads it aloud in Dutch —
`regel`, then `regel2`, as one utterance — through Godot's own text to speech
(project setting `audio/general/text_to_speech`; on the web the browser's
`speechSynthesis`, whose voice list arrives late, so it is asked again every
second for 90 s and on every `Ui.spreek`).  Voice: `nl-NL` before `nl-BE`, on
the device before a server voice (`localService`, read with JavaScriptBridge);
rate 0.9; a new sentence stops the old one.  No Dutch voice = no feature at all
(no pictogram, no switch, never an English voice).  Never automatic.  What is
said is `UiTekst.spreektekst(zin)`: pictograms gone, `×` keer, `÷`/` : `
gedeeld door, `−` min, `+` plus, `=` is, `€5` 5 euro, `__` hoeveel, kg/cm/ml/g/m
as words, `½` de helft.  While `Ui.voorlezen.kan()` (a voice, `Snd` not muted,
the parent's switch on) the card's last sentence ends in a small faded 🔊
(`UiSomkaart._teken_spreker`, 0.7 × the letters): its room is a right margin on
that label (`spreker_ruimte`) that `_zin_breedte` and `inhoud_hoogte` subtract,
or nothing when the last line already has room; where the margin would cost
the sentence a line the card shows no speaker (a tap still reads).  Without a
voice a card is byte for byte what it was.  An open card follows a late voice,
the 🔊 toggle and the switch (`Ui._ververs_sprekers`).  Listening is the
rekenwacht's third kind `Reken.LUISTER`: counted nowhere, never refused (also
during a rekenmoment or a nap); a bubble without an action counts as it too.
The parent's switch is `🔊 Voorlezen aan` / `🔇 Voorlezen uit` on the start
sheet (only with a voice), kept in `user://dierenhotel-voorlezen.json`, outside
the hotels.  Every request prints `[probe] spreek "<tekst>" stem=<naam|geen>`
and lands in `Ui.gesproken()` / `Ui.luister_spraak(fn)`; tests pretend a voice
with `Proef.doe_alsof_stem()` (the runner takes it away before every test,
`Ui.voorlezen_voor_test()`).  The room's ambience does not duck while a
sentence is spoken (`Snd` has no way to duck yet).

**Voor ouders** (2026-12-17, `hotel/oefenlog.gd` = `Oefenlog`,
`ui/oudersblad.gd` = `UiOudersBlad`, `tests/test_ouders.gd`): a logbook per
hotel (= per child) of what was practised, for a grown-up's sheet behind the
start sheet.  Save field `oefen = {<id>: {n4, g4, n5, g5, dag, sinds}}`: turns
finished per band (`n<b>`), of which right first time (`g<b>`), the hotel day
last played and first logged.  Written in ONE place: `State.tel(goed, ms,
bron := "")` logs the turn under `bron` or else `Games.actief()`, at
`State.band()` before the answer moves it — so one turn = one adaptive signal,
and a turn left unfinished never reaches it.  The hotel's own maths names
itself (`Oefenlog.EIGEN`): `inchecken` (check-in question 1, tafels),
`voorraad` (question 2, plus-min), `rekening` (both bill questions, geld),
`mand` (tafels); the beds sum at the desk is logged as `bedden`.  A strand is
`HotelLeerlijnen.van(id)`; the sheet's strands, school order, names and
pictograms are `UiTekst.OUDERS_LIJNEN`.  A save without the field loads with
`{}` (`Oefenlog.normaliseer` in `State.ontleed`): `gespeeld` is NOT turned
into history, the sheet says "nog niet gemeten" there.  NOTHING reads the
field to decide anything (band, unlock, reward, board) — `test_ouders` scans
the source for it.  The sheet: the start sheet's `📊 Voor ouders` (also under
`🏨 Hotels` during play) opens the hotel in use (the running one from memory),
the other hotels as `Kouders<n>`; the level now (`State.band()`: "eind groep
4" / "groep 5"), the turns measured, then per strand (played first, never
played last and grey) the turns, a drawn bar with the percentage beside it and
a verdict — < 5 turns "nog te weinig gespeeld", ≥ 80 % "gaat goed", 50–79 %
"oefent nog", < 50 % "lastig — samen bekijken?" (percent rounded DOWN) — and
its games with their own count and share.  `✖ Sluiten` (`Kop/Kterug`, so
Android's back presses it) returns to the start sheet; a tap beside does
nothing.  Every button is `systeem:` for the rekenwacht, like `💾 Bewaar`:
let through, counted nowhere.  The field rides along in `💾 Bewaar`/`📂 Open`.

Rooms (`Rooms.lijst()`): `receptie` (desk top-right, lift top-left, back door
to the garden LEFT of the desk since 2026-12-29, in the back corner), `gang`,
`kamer1`, `kamer2`, `keuken`, `tuin` (outdoor, zone `hinkel`; the souvenir
stall moved to the shops on 2026-09-24),
`zwembad` (outdoor since 2026-09-14; `bad` rect = the lane), `wasserij`,
`speelzaal`, `kas` (glass house behind the garden), `winkels` (the shopping
arcade — since 2026-12-29 a market of two rows: hoeden, sjaals and the photo booth
against the back wall, schoenen and souvenirs free-standing 62 voxels in front of
them, the luxe shop and the lift on the left wall, the mirror free on its foot), and the four of 2026-10-07 (owner: "Verzin nog
vier kamers met activiteiten"; games-e.md, world.md §1.10), appended LAST so every
older index stays: `bakkerij` (behind the keuken; game `koekjes`), `muziekkamer`
(behind the speelzaal; `band`), `dakterras` (the roof; `sterren`; `Kamer.nacht`:
`scenes/vloer.gd` draws a night sky, a plank deck, a railing and lights instead of
walls) and `postkamer` (behind the kas, not the receptie: no fifth opening fits the
lobby on a 360×740 phone; `post`), and the ten of 2026-12-31 (next paragraph).

**De tien hoge kamers** (owner 2026-12-31: "Ik wil ook graag 10 nieuwe maps voor de
nieuwe spelletjes. Probeer eerst online research te doen naar inspiratie en overleg
ook voor inspiratie met een Fable5.2 agent"; design, research and what was decided:
`docs/ontwerp/tien-kamers.md`; specs `games-i-<id>.md`): `liftkamer`, `aquarium` (K2),
`kelder`, `badhuis` (K, behind the wasserij), `kermis`, `circus` (behind the dakterras,
through a gate in its railing), and the tower over the roof, a lift room per floor:
`glijbaan` 5, `klokzolder` 6, `berghut` 7, `raketbasis` 8.  Each is a WORLD of its own and
whole in `kamers/<id>.gd`: `kamer()` (the room data), `NAMEN`/`tabel()` (its models,
appended to `ArtDecor`), `personeel()`, `pakken()`, `vachten()` (merged into
`WereldPersoneel.LIJST`, `ArtPersoneel.PAK`/`VACHT`, which are made on the first ask) and
`sfeer()`.  What such a room may have that the others do not (`Rooms.Kamer`):
`kleuren` (own floor and wall colours; `lucht: [high, low]` = what lies round and over the
room instead of beige paper; outdoors with `erf` the floor becomes a deck with edges and
no weather), `schilder(p, r)` (paint once into the floor plate with a `VloerPenseel`:
murals, rock, a tent), `achter(laag, r, t)` (living scenery behind everything that stands
there, fifteen pictures a second, at t = 0 a still that must be good: `AchterLaag`) and
`leven` (particle sources).  A roof room's doors are `poort` gates in the railing.  A new
room: a file there, one line in `KamerPakket.alle()`, one in `Avontuur.STAPPEN`.

Room decoration (2026-10-07): `Rooms.DECORATIE`, nine types bought with coins on the
meubelboek's tab 🩷 Decoratie (games-a.md §5.10), kept apart from the six of
`MEUBEL` so `World.meubeltypen()` stays six; `Rooms.meubel_soort(type)` reads both,
`plek_soort(type)` is "vloer" or "wand" (the picture hangs on
`Rooms.vrije_wandplekken`); a piece is an ordinary furniture line in the save.
**The hotel is a tower** (owner 2026-09-24, "net als Habbo Hotel"; world.md §1.2):
`Kamer.etage` — 0 receptie, tuin, zwembad, kas, postkamer (the lobby, the outdoors
and the post room behind the kas); 1 gang, kamer1, kamer2, keuken, bakkerij (owner
2026-10-01: "Maak de kamers de eerste verdieping"); 2 winkels; 3 speelzaal,
muziekkamer; 4 dakterras, kermis, circus; 5 glijbaan; 6 klokzolder; 7 berghut;
8 raketbasis (the top since 2026-12-31); −1 (cellar, "K") wasserij, kelder, badhuis;
−2 ("K2") liftkamer, aquarium.  Doors stay on their floor; ONE lift joins the floors
(a lift 2026-09-24/25, stairs until 2026-11-19 — from 2026-10-01 a flight up and
a flight down — and the lift again since, owner: "Ik wil de trap weghalen en weer
vervangen voor een selectie menu"): `Kamer.lift = {wand, at, breed}`, ONE opening
per floor, in receptie, gang, winkels, speelzaal, dakterras, wasserij, liftkamer,
glijbaan, klokzolder, berghut and raketbasis (`lift_kamer(e)`).  Every lift room is one step from every other
(`deur_punten[ander]` is the lift's point, marked `lift`), so `pad` and
`World.reis` take the lift like a door, any number of floors in one ride.
`scenes/vloer.gd::_lift` draws the open cabin, its steel frame, the pushed-aside
doors, a row of floor lights over the lintel (this floor lit) and the call plate;
on the roof a lift house (`_lifthuis`) holds it.  Its door sign `lift_<kamer>`
("🛗 Lift", `tik_vlak`) emits `Hotel.lift_gevraagd`; the shell opens the tower
sheet under "🛗 De lift" / "Waar wil je heen?" (`scenes/main.gd::_lift`, the
same `_toren` as the floor plan), and a room tapped there is where you go
(`Hotel.naar_kamer`): `World.naar` slides the floor in vertically and
`Snd.lift(op)` plays.  `speel.js` steps `lift` and `lift:<kamer>`.
A hotspot button can carry such a picture as `beeld` (a `Texture2D`), a sheet too.
Every walk leg inside a room goes round what stands there (`World.looppad`,
A* in `wereld/looppad.gd` over `Rooms.hindernissen`, cached per obstacle set);
swimming, jumping and `per_stap` walks keep their exact points.  Door signs
stand on their door opening, or — the whole room at once — just above the
lintel (`Hits._kies_deurborden`) — and where none of those heights fits (the
shops' lift in a Chrome tab: 45 units of wall for a sign of 71) on its own door
over at most 15 % of a neighbouring thing (`Hits._deurbord_over`, 2026-12-29),
never in the middle of the floor; bubbles without an action are see-through
speech bubbles with a tail (`UiWolk.richt`).
Guests: ten kinds (`ArtGasten.SOORTEN`): the HTML's four (hond, poes, konijn,
gans), `vos` (Vlam, 4th in the pool) and `varken` (Knor, 7th) of 2026-10-07, and
the four of 2026-12-28 (owner: "Kan je ook nog extra dieren en kleren bijmaken?"):
`beer` (Bruin, 6th), `olifant` (Olli, 8th; lifts his trunk when glad), `kikker`
(Kiki, 9th) and `pinguin` (Flip, 10th; upright on two legs, child text "pinguïn").
The pool has fifteen guests and a new hotel's eight beds hold eight different
kinds (Bruin and Olli took Pip's and Vlok's places with their numbers, so no sum of
the first eight changed; Pip and Vlok come after Flip); an old save gets the new
ones as its next arrivals (`State.NIEUWE_GASTEN`).  The six newer kinds have no
HTML golden plate (only `tests/gouden_pixel/gast_<kind>_*`) and borrow a voice
(`Snd.DIER_STEM`); every per-kind table is guarded by
`test_art.test_elke_soort_staat_in_elke_tabel`.  The STAFF stay the six older
kinds (`ArtPersoneel.SOORTEN`: the costumes do not fit an upright penguin);
fifteen HTML poses (golden plates, never change them) plus
drawn extras in `POSE_EXTRA` (arrival, blink `knipper`, passing step `loopM`,
wag `kwispelA/B`, sad walk `sjokA/B`); `Dier.beeld` is the drawn frame, `Dier.pose`
the logical one every test reads.  Wardrobe: `ArtGasten.KLEDING` (53 pieces, ten of 2026-12-31: bouwhelm, duikfles, koffertje,
handdoek, suikerspin, clownskraag, duikbril, zakhorloge, ski’s, ruimtepak; in
seven slots: hoofd, nek, poten, ogen, speel, and since 2026-12-28 **`lijf`** — real
clothes on the body: trui, jurkje, regenjas at the sjaals stall, zwemband,
tuinbroek, schort, pyjama as presents — and **`rug`**: rugzak, cape, vleugeltjes,
presents; also new: cowboyhoed, muts, bloemenkrans at the hoeden stall,
rolschaatsen per paw at the schoenen stall, a knuffel at the kraam; games-d.md §2
does not list the 2026-12-28 goods yet.  A stall holds at most eight goods — groep
3 has eight prices and no two goods cost the same — the luxe shop and the shoe
stall six: hoeden, sjaals and kraam are full.  A piece adds at most a fifth of the
animal's voxels.  One piece per slot via `World.accessoire`, which also writes
`g.accessoires`), owned pieces `State.kast_van(id)` / `State.in_kast`; the paskamer
shows three slots and "👉 Meer" when an animal owns more than four;
`bak_dieren.gd --waren` bakes the counter models.

## 5. The minigame contract (`spel/minigame.gd`, architecture.md §5–6)

A game = `res://games/<id>/spel.tscn` whose root script `extends MiniGame`.
The directory name IS the game id. Lifecycle:

- `definitie() -> Dictionary` — read once at boot, scene NOT in the tree. Keys:
  `naam`, `kamer`, `hotspot {obj, icoon, label, hoog, dx, dz, blijf}`,
  `unlock: Callable(N, band) -> bool`, `wens`, `stub`, `taak {id, icoon, tekst, wanneer, kamer, prio}`,
  `reken_knop: false` (only `meubels`: the big "➕ Rekenen" button does not open this game — its
  way to a sum goes through free choices).
- `start(ctx)` — build the turn; the camera is already in `kamer`.
- `stop()` — clean up; called on supersede, on `ctx.sluit()` and when the child
  taps another task card. Always before the node is freed.
- `avond()` — optional, evening round started while playing.

Rules (all enforced by review and by the tests):

- `_ready()` may not touch the world.
- After EVERY `await`, check `actief` (`if not actief: return`).
- Delays: `if not await na(1.2): return` — never a raw `SceneTreeTimer`.
- Store the turn in `ctx.data()` (its own drawer in the save) after every step
  a reload must survive; awaits and timers do not survive a reload.
- Everything visible goes through `ctx` so it carries the game's owner stamp and
  disappears on stop: `ctx.hotspots.maak(o)`, `ctx.hotspots.pak(id, fn)` (borrow
  a hotel button), `ctx.ui.somkaart(obj, som, o)`, `ctx.ui.wolk(o)`,
  `ctx.ui.getal_tag(obj, n)`, `ctx.ui.toast(t)`, `ctx.wereld.decor(kamer, o)`.
- Own voxel models: `Art.registreer_model("<id>_naam", fn)`.
- End of a turn: `ctx.taak_klaar(taak_naam)` (one star for taking part, task
  ticked, save written — never for being right) then `ctx.sluit()`.
- Feed the adaptive band once per turn: `ctx.state.tel(first_try_ok, ms)` —
  every game does this itself at the end of a turn (first-try semantics: `goed`
  is "zero misses", `ms` is measured from the turn's `_t0`).

Maths first (2026-10-09, §1 rule 6; the full text is
`.fanout/scratch/burn/golf2-regels.md`, the owner's view `docs/REKENWACHT.md`):

- **R1 maths share.** Count the child's interactions inside one turn, from the
  game's start, EXCLUDING the tap that opened the game: `reken ≥ spel + 1` for
  groep 3, 4 and 5 and N = 1..8 (so with the entry tap maths is still ≥ 50 %).
  `reken` = an answer tap on a maths strip, or a graded manipulative (building
  or placing a quantity that is then checked against a number; a wrong build is
  a miss without help). Everything else is `spel` (opening, choosing a piece,
  animal or room, walking, doors, confirming, closing, decorating, replaying).
  Get there by removing spel taps (auto-walk, auto-close, no ✓ confirm) and/or
  turning a number-carrying step into a real question. One small non-maths
  flourish per turn is fine while R1 holds. Every game proves R1 in its own
  `test_rekenaandeel` (per band, a small and a large N).
- **R2 no skipping.** No star, coin, item, bed, furniture, decoration, photo,
  fulfilled wish, progress or ticked task before a right answer. A wrong answer
  never advances the turn and never changes the question. A question with at
  least one miss comes back UNCHANGED (same sum, same four choices in the same
  order: seed the strip with the turn's own day, keep the turn's own N/band/day
  in `ctx.data()`) after ⬅ Terug, another task card, the game bar's animal
  switch, a reload, a new day (`Hotel.morgen`) and a change of N or band; and
  after a miss the child cannot pick an easier option (a cheaper item, an
  emptier room) instead.
- **R4 marking.** Graded manipulatives get `reken: true` (`ctx.hotspots.maak`;
  on a borrowed hotel button `ctx.hotspots.spot(id).reken = true`); a keuzes
  card that is maths gets `reken: true` on `somkaart` (or a sum line). In-game
  free actions (re-arranging, cosmetic taps, a replay beyond the first) get
  `vrij: true`: they count as `spel` and are refused once the budget is out,
  even inside the game. Call `ctx.reken_goed()` exactly once on every right
  answer that is NOT a `goed: n` strip (those pay back centrally in `Ui`). A
  game's own `Button` (not a hotspot) goes through
  `Reken.laat_door("spel", "<game>:<what>", knop, vrij_actie)` (the meubelboek's
  tabs and cards do).
- A game with no maths at all declares `vrij: true` in `definitie()` (only
  `paskamer`): its entry is refused during a rekenmoment and a running one
  closes when the budget runs out. A maths game is never refused (the budget
  may go below zero and is paid back by its sums).

**Division sign** (owner 2026-12-14, "zoals echt schoolwerk"): data and
`core/sommen.gd` keep `72 : 8 =`; the card's sum line, sentences and answer
buttons SHOW it as `72 ÷ 8 =` (`UiTekst.schoolteken`, `tests/test_deelteken.gd`).
A test that reads a rendered label compares with `UiTekst.schoolteken(data)`.
Answer buttons in the maths bar: 30 (tablet sideways) / 28 (upright), phones
unchanged (`UiThema.balk_maten`); on a floating card +3 on a frame ≥ 900 wide
(`UiKeuzes.los_maat`).

**The maths bar has two forms** (`UiThema.balk_vorm(kader)`): `hoog` — a strip
along the BOTTOM of the frame (tablets; an upright phone has the PANEL of §4
"Staand" instead, `Ui.balk_vorm()` = `staand`), the card over one row
of four buttons — and `zij` (2026-12-17) — a COLUMN along the right edge of a
frame that is short in the tall direction (a phone on its side, frame height
< 440 and width ≥ 590 — `UiThema.BALK_ZIJ_VANAF`; a narrower lying frame, the
740×360 phone, keeps the floating card: beside a column its room is too narrow
for a game's own board): the card over two rows of two buttons
(`UiThema.zij_breed`, 216–280 units).  There the world gives WIDTH, never
height (`World.zij_breed()`, `Ui.balk_zij()`; `Ui.balk_kost()` stays 0), the
room is centred in what is left, and **a game lays its own things out in
`World.speel_rect()`** (the frame minus the column; equal to `kader_rect()` on
a tablet), never in `kader_rect()`.  A card that does not fit the column floats
as before; `sleutels` keeps its card out of it (the hooks need the width).  The
old form `laag` is gone.  A strip in the column reports `kolommen=2` on its
probe line, so `speel.js id#k/n` still taps the k-th button
(`tests/test_balk.gd`, "de zijbalk").

**The look of the bar** (owner 2026-12-28: "Het schrijfpapierthema aan de
onderkant voelt ook een beetje te schoolachtig en saai aan"): `UiThema.BALK_STIJL`
is `"luifel"` — warm paper WITHOUT ruling, a scalloped awning in peach and cream
over its top edge (`UiRekenbalk._teken_luifel`: it lies over the last units of the
room and reaches `SCHULP_IN` 6 units into the paper; none on the side column) and
faint paw prints that never lie under the card, its answers, a tile or a field
(`UiRekenbalk.poot_plekken`, `_bezet`; `tests/test_balk.gd`).  A floating card is
a plain card without ruling too.  `"papier"` is the ruled school paper of before,
kept whole: `UiRekenbalk.lijnen()` and `UiSomkaart.lijn_ys()` still say where the
text lines are, they are only not drawn.

`ctx.ui.somkaart(obj, som, o)`: `o.regel` is MANDATORY — one plain Dutch
sentence with a verb or question word, pictogram first, ≤ 8 words and ≤ 40
characters (violations still draw but log a warning; `Ui.keur_regel` checks
it). Give either `keuzes` (≤ 4, each `{id, icoon, tekst, kort, kies}`) or
`goed: n` (+ optional `knop_icoon` = the pictogram on the answer buttons when it is not the card's own (the bill: 🛏 on the sentence, 💶 on the buttons), `liever`, `min`, `max_getal` = the highest number on the strip
(`max` is the DIGIT count of the answer box), `zaad`, and `spreid: true` = the answer's place
on the sorted strip is drawn evenly from the seed, slips on both sides, never both
`goed ± 10` unless the game names both — golf3: a sorted strip otherwise gives the answer
away by its place; every game's `test_…` proves each place gets 10–45 %): then `ui/afleiders.gd` builds a
strip of four numbers and `on_ok(n, kaart)` fires on the tap. `kaart.zet(str)`,
`kaart.klaar()`.

**A tall game** (`BordSpel` + `BordVlak`, 2026-12-31; the ten rooms of `kamers/`): the
answer is an ACT in a large picture — tap the suitcase, slide the water, spin a wheel —
not a card beside a scene.  A game says `spel_def()`, `maak_beurt(n, band, dag, nr)` (pure:
`{"vragen": [...]}`), `maak_bord()`, `gast_plek()` and `feest(i)` (what the right answer
DOES, awaited; may run again after a reload); the base does the rest: the animal first,
the turn in the save, R2, misses, the star, closing, the `[probe] knop <spel>_<doel>=` lines.
A question is `beeld` (judged by `goed` or `juist(waarde)`; several taps = `op_keus`
returns null for a step and `bewaar_eigen` keeps it), `getal` or `keuze`.  Upright a `beeld`
question's picture runs on over the panel down to its one-sentence card (360 × ~450 in a
Chrome tab, `Hits.Spot.rechthoek`, `somkaart(…, {"voet": true})`) and keeps that size to the
end of the turn.  `BordVlak`: `_teken`, `_doelen` (targets), `_grepen`/`_schuif` (slides, `los`
for a wheel).  Every such game passes one exam, `tests/bordproef.gd` (`BordProef`):
turns pure and within the band, no favourite answer, a whole turn with a miss in every
question, R1, R2 after five ways out, five screens, finger-sized targets.  `goed` is never
in `bord_params()`.  Smallest example: `tests/test_bordspel.gd`.

Sounds: `ctx.snd.plop(i)`, `ja()`, `hoera()` … Particles: `World.spetter`.

## 6. The games

| id | naam | room | teaches | spec |
|---|---|---|---|---|
| `bedden` | Verdeel bedden over de kamers | receptie → kamer1/kamer2 (step 4 of the check-in, no entry button) | adding on: the animals of the chosen room + the new guest; the guest walks there, camera along | games-a §3 |
| `sleutels` | Het sleutelbord | receptie | number line / neighbours (missing numbers on a key board) | games-a §4 |
| `meubels` | Het meubelboek | receptie → room | money, the growth loop (buy beds/furniture; since 2026-10-07 a tab 🩷 Decoratie: nine room decorations for coins, the picture on a wall) | games-a §5, §5.10 |
| `tobbe` | Tobbe-tijd | tuin | fair sharing (division) of soap scoops | games-a §6 |
| `voerkar` | De voerkar | keuken → rooms | k·N biscuits: every bowl asks its own sum (guests × per), then the guests walk to the bowl and eat there; reference for HOTEL.md §9 | games-a §7 |
| `zwembad` | Zwembad | zwembad | the pool is a number line 0…L; lanes vary per day (`Sommen.Zwembad`) | games-b §1 |
| `wekker` | De wekkerdienst | gang | clock reading on a big front-facing clock (`WekkerKlok`); no time in words anywhere; uur erbij / ⏪ uur eraf | games-b §2 |
| `hinkel` | Hinkelpad | tuin (zone hinkel) | number line of stepping stones 0…E | games-b §3 |
| `was` | Wasmandtoren | wasserij | sorting/tallying into crates, bar chart | games-b §4 |
| `kraam` | Souvenirkraam | winkels (a `WinkelSpel` stall since 2026-09-24) | choose a souvenir, pay exactly; fulfils the 🎁 wish | games-d §4.7 |
| `oogst` | Aardbeien plukken | kas | place value, complements to 10 and 100 | games-c §2 |
| `weeg` | Groenten wegen | kas | weighing in kg with a balance | games-c §3 |
| `hoeden` `sjaals` `schoenen` | Hoeden-, Sjaal-, Schoenenkraam | winkels | choose a piece, pay exactly with real coins/notes; shoes: paws × price; groep 5: change | games-d §4 |
| `luxe` | Luxe winkel | winkels | sum with a gift box, half price, change from €50/€100 | games-d §4 |
| `paskamer` | Paskamer | winkels | dressing up from the wardrobe (no sum, no star) | games-d §5 |
| `spiegel` | Spiegelmaskers | speelzaal (on the easel, `SpiegelBord` shows the mask large) | mirror symmetry: a sum per band (groep 3 `5 − 2`, groep 4 doubling 11–18 dots on a 6×8 board `17 + 17`, groep 5 two fold lines `3 × 4`), then per dot "which of three coloured marks is the mirror image?" | PLAN.md §3.7.2 (M3/M4) |
| `foto` | Fotohokje | winkels (the booth at the end of the row; `FotoScherm` shows the photo large) | choose at least two animals, one price per animal under each, then how much money goes in: groep 3 `€2 + €2 + €2`, groep 4 all tafels `3 × €7`, groep 5 up to `4 × €18`; a wrong amount sends them out (the shop rule) | games-d §5a |
| `koekjes` | Koekjes bakken | bakkerij (the stone oven and the baker's table; `KoekjesBord` shows the table large) | one row of cookies per guest on a tray: groep 3 `2 + 2 + 2` or eggs `3 + 2`, groep 4 all tafels `6 × 7` and a double recipe `37 + 37`, groep 5 all tables and sharing with a rest for the cook `14 : 3` | games-e §1 |
| `band` | De dierenband | muziekkamer (the drum; `BandNotenbalk` lights a note per tick) | one bar per guest, counting ticks: groep 3 one rhythm or two `a + c`, groep 4 bars of all tafels `4 × 7`, groep 5 the tables and the inverse `48 : 8` (how many bars) | games-e §2 |
| `sterren` | Sterren tellen | dakterras (the telescope; `SterrenKijker` shows the patterns) | stars in patterns: groep 3 dice/ten-frame, two together, up to 10; groep 4 rows of all tafels, doubling `37 + 37`; groep 5 ten-frames + ones, blocks of a hundred, rows of s | games-e §3 |
| `pakje` | Pakje doorgeven | muziekkamer (the cushion corner; unlocks at N ≥ 4) | division with a rest as a PLACE: the guests in a circle, P = k·N + r ticks of the band, who gets the parcel? Band 4 k 2–3 (`15` ticks, 4 animals → 3 rounds + 3), band 5 k 4–6 and a second card "how many rounds" (`goed: n`); the gift is a party, no shop item | games-f-pakje.md |
| `film` | Zomerbioscoop | dakterras (a sheet against the back railing, deck chairs per guest) | time duration: the start on the big front clock, the length on the poster (band 4 whole/¾/½/¼ clocks, band 5 `1 uur 50`), "when does it end?"; band 5 a second card "how long?" between two films; the film plays only after the right answer | games-f-film.md |
| `hekjes` | Hekjes om de aardbeien | kas (a new strawberry bed front-left, `mijd`) | perimeter and area: an a × b bed (a = N + 0..2 per day, b = 3 / 4), band 4 countable tiles `7 × 3 → 20` fences, band 5 sides as numbers under straw + "how many plants" (area) `8 × 4 → 24, 32`; a large top view beside the gardener | games-f-hekjes.md |
| `snoeppot` | De snoeppot | receptie (on the desk) | estimating with a measure: a jar of candy beside a cup of 10 (band 4, `43 → 40`) or a bag of 100 (band 5, `317 → 300`), four answers ×2 apart, exactly one nearest; the exact count only after the right answer | games-f-snoeppot.md |
| `post` | De post sorteren | postkamer (the shelf with four holes, the cart) | the shelf is a number line in four holes: groep 3 1–20 in fives, groep 4 a sum across the ten on the letter (`61 − 19` → which ten), groep 5 a product on the letter (`7 × 8` → 50 - 59); answers on the strip | games-e §4 |
| `taart` | Pannenkoeken delen | keuken (the stove; `TaartBord` shows the tray large) | fractions of a quantity: band 4 half of T, then half of the rest (a quarter) `70 → 35 → 17`; band 5 a quarter `60 : 4` and what is left `60 − 15`; plates fill only after the right answer | games-g-taart.md |
| `wip` | De wip | speelzaal | the = sign as a balance: band 4 `4 × 7 = 15 + __`; band 5 products on both sides `6 × 8 = 4 × __`; a miss wobbles, never tilts | games-g-wip.md |
| `recept` | Het recept | bakkerij | ratio table with one empty cell (2 animals 3 eggs → 8 animals `__`); band 5 two ingredients and the limiting one | games-g-recept.md |
| `bouwplan` | Het bouwplan | speelzaal (a building site; `BouwplanBord`) | band 4 towers as equal rows + a rest `5 × 7 + 4`; band 5 hidden cubes in a block `3 × 4 × 5`; the castle grows after the right answer | games-g-bouwplan.md |
| `sjoel` | De sjoelbak | speelzaal | count × value per gate (2·3·4·1), total ≤ 100; band 5 the set bonus, totals ≈ 150 | games-g-sjoel.md |
| `kegels` | De kegelbaan | gang | fallen × value with tafels 6–9 `7 × 8`; band 5 two throws added and the inverse `63 : 9` | games-g-kegels.md |
| `boeking` | Het boekingsbord | gang | calendar: arrival + nights inside a month `16 + 5`, weekday after more than a week; band 5 across the month end | games-g-boeking.md |
| `pootjes` | Laarsjes voor alle poten | tuin | mixed groups of legs `6 × 4 + 3 × 2`; band 5 boots in boxes of 6/8 (round up) | games-g-pootjes.md |
| `snoeper` | Wie heeft er gesnoept? | keuken | subtraction across the ten `80 − 53`; band 5 two steps (tray as rows, then the rest) | games-g-snoeper.md |
| `poortjes` | De poortjes | tuin | operations as gates: which gate makes the target (`× 7` among `+ 7, × 6, × 7, − 2`), the missing number; band 5 a chain of two gates | games-g-poortjes.md |
| `machine` | De gekke wasmachine | wasserij | function machine: two examples stay visible (3 → 21, 5 → 35), what comes out of the third; band 5 two-step rules | games-g-machine.md |
| `nota` | Stip en de nota | postkamer | checking: tap the wrong bill line (1 in 4 "👍 Alles klopt"), repair the amount; band 5 also the total | games-g-nota.md |
| `trommel` | De koekjestrommel | bakkerij | how many days a tin lasts `72 : 8`; band 5 with a rest, two cards | games-g-trommel.md |
| `groepsfoto` | De groepsfoto | dakterras | equal rows for a photo (deeltafels); band 5 the row count that does not work, or the rest beside the photo | games-g-groepsfoto.md |
| `eendjes` | Eendjes vissen | zwembad | adding 3–4 numbers with handy pairs `27 + 13 + 40`; band 5 a golden duck doubles one, totals ≈ 200 | games-g-eendjes.md |
| `ranja` | De ranjakraan | zwembad | natural measures: a jug = 5 cups, how many jugs (round up); band 5 litres and millilitres | games-g-ranja.md |
| `route` | De bezorgroute | postkamer | arrow cards on tiles: where does the cart end up, how many steps the cart drove in total (`3 × 3`) | games-g-route.md |
| `feesttafel` | Tafels aan elkaar | dakterras | growing pattern: t tables seat `2 × t + 2`; band 5 the inverse and the rule | games-g-feesttafel.md |
| `groei` | De zonnebloem | kas (the pot of sunflowers in the back corner; `GroeiBord`) | length: band 4 read a measuring stick in cm (a magnifier, `47`), then how much it grew `63 − 47` (the two marks carry their numbers, no cm ticks to count); band 5 `1 m 35 cm` in cm, then how much longer than a second flower `135 − 48`, all ≤ 200 | games-g-groei.md |
| `knikkers` | De knikkerverzameling | kamer1 (a rug beside the toy blocks in the front-left corner; `KnikkersBord`) | place value: band 4 tubes of 10 ("10" on the label, no countable marbles) + loose ones `67`, sometimes 12 loose `4 tubes + 12 → 52`, then across the ten `67 + 25`, `67 − 9`; band 5 boxes of 100 + tubes + loose with a nought `306`, then a jump of 10 or 100 across the hundred `395 + 10`, `306 − 10`, `348 ± 100`, all ≤ 1000; the marbles roll into a new box after the right answer | games-g-knikkers.md |
| `weegpost` | De pakjesweger | postkamer (a floor parcel scale in front of the shelf's right half, its own resting prop and `mijd`; `WeegpostBord`) | weight on a round dial: band 4 whole kg on a dial to 20 kg (a number per 5, marks per kg and half kg) `13`, then two parcels together `13 + 8` or how much heavier `13 − 6`, across the ten; band 5 grams on a dial to 2000 g (a number per 500, marks per 100 and 50) `1350`, then the postage step `2000 − 1350` or `1 kg 300 g` in grams; a stamp and the post cart only after the right answer | games-g-weegpost.md |
| `schooltje` | Schooltje spelen | muziekkamer (a chalkboard on the LEFT wall, `ver`; the pupil stands in front of it; `SchooltjeBord`) | the tables from memory, WRITTEN with a finger (`UiSchrijfvlak`, no strip): three sums a lesson — band 4 `k × N`, a table of 6–9 and a division table `56 : 7` (two boxes T E); band 5 `7 × 60`, `6 × 14`, `420 : 7` (three boxes H T E); another number is a miss, a box the board cannot read wipes itself and is no miss; on an upright phone the boxes lie as a slate in the panel under the card | games-h-schooltje.md |
| `ballon` | De luchtballon | kamer2 (the window on the left wall; the guest looks out from the lane between the bed places; `BallonBord`) | the number line: positions between marks — band 4 a height meter 0–100 m (a number per 10, a mark per 5; a magnifier from ten to ten with a mark per metre unless the balloon is on a half mark) `37`, `65`, then the balloon rises or sinks by a jump in a tag with a small arrow (pointing at no height), across the ten `37 + 25`, `62 − 25`; band 5 0–1000 m (a number per 100, marks per 50, magnifier per 10) `380`, `450`, then across the hundred `380 + 150`, `720 − 250` or `1000 − 380`; the balloon floats past the window and the guests wave only after the right answer | games-g-ballon.md |
| `uitstap` | Wie stapt uit? | liftkamer (the glass lift shaft; `UitstapBord`) | ORDERING: four passengers with a number, a sum or a product on their tag; tap the lowest, the lift rides to his floor; then three, then two; band 4 to 100 with mirrored digits (`67`, `76`, `58 + 8`, `8 × 9`), band 5 to 1000 with noughts | games-i-uitstap.md |
| `peilglas` | Het peilglas | aquarium (the tall glass; `PeilglasBord`) | fractions as a height: slide the water to `3/4` on a glass with equal marks, write how many litres that is (`vol = 80 liter`), then fill `50 liter` on a glass with other marks; band 5 thirds, fifths, eighths, to 1000 l | games-i-peilglas.md |
| `koffertoren` | De koffertoren | kelder (the goods lift; `KoffertorenBord`) | filling up exactly: suitcases as tall as their number, two lifts a turn, the second higher; exactly one set fits each: band 4 two across the ten (`85 = 40 + 27 + 18`), band 5 three of five to 350 | games-i-koffertoren.md |
| `mozaiek` | Het mozaïek | badhuis (the wall; `MozaiekBord`) | the tables backwards: a finger on the corner of a rectangle of T tiles (`28 = 4 × 7`); band 5 by turns a product that does not fit the wall re-cut (`2 × 14`) or a tile that is ten stones (`280 = 7 × 40`) | games-i-mozaiek.md |
| `kopvanjut` | Kop van Jut | kermis (three high strikers; `KopvanjutBord`) | a picture graph with a legend (`💡 = 7 punten`): write what tower 1 says, tap the lamp for 42 and 28 points; band 5 lamps of 12–50 | games-i-kopvanjut.md |
| `tonnen` | De tonnentoren | circus (six drums; `TonnenBord`) | the number wall: every drum the sum of the two under it, read from the drums (no sum on the card) and written (`29 + 17`, `46 + 36`), sometimes a gap `17 + __ = 43`; band 5 to 1000 | games-i-tonnen.md |
| `glijden` | Glijden maar! | glijbaan (the slide tower; `GlijdenBord`) | < and >: which of four swim rings (a number, a sum, a product) slides past two forks to the friend's pool; band 5 forks at hundreds | games-i-glijden.md |
| `torenklok` | De torenklok | klokzolder (the tower clock; `TorenklokBord`) | analogue ↔ digital: spin the hour and minute wheels to the dial, pull the rope; then "45 minuten later" across the hour, sometimes "eerder"; band 5 per 5 minutes on 24 hours | games-i-torenklok.md |
| `ijswand` | De ijswand | berghut (the ice wall; `IjswandBord`) | multiples: climb four rows, one hold of three is in the table (`40 42 44`), then the top hold is written (`8 × 7`); band 5 past ten times and tens (`9 × 60`) | games-i-ijswand.md |
| `aftellen` | Aftellen maar! | raketbasis (the rocket; `AftellenBord`) | number rows that go on: `94 · 87 · 80 · ▢ · ▢`, then further down a number in between (`43 · ▢ · 29`), written, each a tank of fuel; band 5 steps to 120 to 1000, and halving | games-i-aftellen.md |

Each has `test_<id>.gd` next to it (200–1000 lines, run headless with shells
at four viewports). Owner's rules for zwembad are verbatim in games-b §1.

**`core/sommen.gd` is frozen**: it reproduces the HTML `state.js` (git
history, 7945251) byte for byte; `tests/test_sommen_kruis.gd` holds a fingerprint over 23 042
differential cases. Changing a number rule means changing the rule, the test
fingerprint and the spec together — do it only when asked, never by accident.
Per-game maths lives in the classes `Sommen.Zwembad`, `.Wekker`, `.Hinkel`,
`.Was`, `.Kraam`, `.Sleutels`, `.Tobbe`, `.Bedden`, `.Meubels`, `.Voerkar`.
The newer games keep theirs in their own `games/<id>/beurt.gd` (pure and static,
reading at most `Sommen.Prng`): `_winkel`, `foto`, `spiegel`, `koekjes`, `band`,
`sterren`, `post`, the four of 2026-11-19 `pakje`, `film`, `hekjes`, `snoeppot`, and the eighteen of golf3 (2026-12, table above)
(their own-choice cards — animals, times, the ×2 ladder — pass `dutje_keuzes`, so
after a nap they too show new wrong choices).

## 7. Tests

- Runner: `tests/run_tests.gd` loads every `tests/test_*.gd` and every
  `games/<id>/test_*.gd`; each `test_*` method runs on a fresh instance.
- Helpers (`tests/proef.gd`): `gelijk(gekregen, verwacht, wat)`, `waar(v, wat)`,
  `fout(melding)`, `verwacht_fout(n)` (announce n deliberate engine errors —
  exact, not a maximum), `alleen_spellen(ids)` (narrow the registry; restored
  after each test).
- **Any engine ERROR during a test fails it**, and `tools/test.sh` greps
  stderr for the same. A silent `SCRIPT ERROR` can never pass as `ok`.
- The runner buffers stdout: a crash loses every `ok` line; bisect with
  `DH_TEST_FILTER=<file part>`.
- Warnings (`push_warning`) are not failures.
- The runner resets the Rekenwacht before every test (`Reken.voor_test()`: a
  full budget, no clock, no moment, no file); a test that needs more than 12
  free taps calls `Proef.rekenwacht_uit()`. `Reken.beurt()` gives the real
  `{reken, spel, goed}` of the running turn.
- The runner also switches the dutje (§1 rule 3) OFF and wakes it before every
  test (`Ui.dutje_voor_test()`): a test about something else taps wrong
  answers quickly on purpose.  `tests/test_dutje.gd` switches it on with a clock
  of its own (`Ui.dutje.klok`).
- ... and the staff (`World.personeel_voor_test()`): nobody stands behind a
  counter in a test about something else; `World.zet_personeel(true)` brings
  them back for one test.
- ... and pins the way of answering to four buttons (`Ui.antwoord_voor_test()`,
  §4 "Hoe geef je antwoord") and takes the pretended ear away
  (`Ui.spraak_voor_test()`); `Ui.zet_antwoord_proef("schrijf")` and
  `Proef.doe_alsof_oor()` in a test about them.
- ... and takes away any (pretended) Dutch voice (`Ui.voorlezen_voor_test()`):
  no card shows the 🔊; `Proef.doe_alsof_stem()` pretends one.

## 8. Facts that cost time to rediscover (HANDOFF.md §7 + toolchain.md)

- `user://` is per project name: parallel runs share one save unless
  `XDG_DATA_HOME`/`DH_USERDATA` is set (test.sh does this).
- `set_anchors_preset` keeps offsets: a code-built full-rect Control stays 0×0;
  use `set_anchors_and_offsets_preset`.
- A word-wrapping Label reports its longest word as minimum width and can loop
  the layout inside the shell; the room bar uses ARBITRARY wrap on purpose.
- `Games.registreer` writes into `Games._defs`; tests narrow it with
  `Proef.alleen_spellen`.
- Godot `--script` SceneTree scripts cannot name autoloads at compile time; use
  `root.get_node("State")`.
- Three hotels (2026-10-01): `?opslag=` seeds hotel 1 and makes it the hotel in use,
  `&hotel2=`/`&hotel3=` seed the others; `kiek.js --hotels N --startblad "Knieuw; Khotel2"`
  taps the start sheet (it reports `bladknop Kverder` = the last-played tile,
  `Khotel1..3`, `Knieuw`, `Kbewaar`, `Kopen`, `Knee`/`Kja`); the top bar's
  "🏨 Hotels" (`chroom:Hotels` in `speel.js`) switches hotels during play.
- URL save hook: `index.html?opslag=<base64url of a complete save JSON>` writes
  the save before it is read (base64url: `-`/`_`; `uri_decode()` turns `+` into
  a space). Make the JSON with a headless script: `State.nieuw_spel()`, set
  fields, `State.bewaar()`, print `user://dierenhotel.json`.
- Godot refuses to create the export folder (export.sh does); `build/.gdignore`
  must stay or the next import eats the exported PNGs.
- `index.service.worker.js` carries a timestamped `CACHE_VERSION`: never
  checksum-gate it.
- Glyphs not in the bundled fonts (Nunito, Noto Symbols 2, Noto Color Emoji)
  do not render: `Ui.mist_tekens(zin)` tells you; tobbe/voerkar use 🔄 and ▸
  for that reason.
- Headless shell at 296×314 segfaults (pre-existing, no such device).
- **The two big files never stream through the service worker** (2026-12-17,
  `web/shell.html`): Firefox stops a service worker after 30 s, also while a
  download still passes through it, so on a slow line the `.wasm` was cut at
  exactly 30 s ("Het hotel laadt niet — Error in input stream", on every retry,
  after every new version).  The page's own `fetch` wrapper serves `.wasm` and
  `.pck` from the worker's cache or straight from the network (`?direct`) and
  writes them into that cache itself.  To reproduce a browser bug in real
  Firefox: `geckodriver` + `xvfb-run` (headless Firefox has no WebGL 2 here) and
  a throttled static server: `tools/firefox.js` and `tools/traag.js` (their
  headers say how).

## 9. Current state and backlog (2026-09-16; updated 2026-12-31)

- 2026-12-31: **ten new rooms, each with a game invented for a tall screen** (owner:
  "Ik wil ook graag 10 nieuwe maps voor de nieuwe spelletjes. Probeer eerst online
  research te doen naar inspiratie en overleg ook voor inspiratie met een Fable5.2
  agent. Gebruik daarna 10 of meer agents om de 10 nieuwe maps met spelletjes te
  developen"; an Opus 5.6 lead, the design by Fable 5.2, twelve Opus builders in
  worktrees — a room each, the wardrobe, the tower — and three play testers who had
  not built anything and went on to deepen seven games).  §4 "De tien hoge kamers",
  §5 "A tall game", §6; design, research and sources `docs/ontwerp/tien-kamers.md`.
  Also: eleven floors, nineteen steps in the adventure (every opened room the child
  has not seen is marked ✨ on the map, leads the doors one after the other and gets one
  of the board's three places), ten earn-only presents, two ranks, `tools/amd.sh`
  running here when the box is off.  **Decided without the owner, to overrule:** the
  thresholds (four rooms between the old nine, six above the roof, the rocket at 140);
  the slides on a floor of their own instead of behind the pool (no wall free for a
  door); `peilglas` instead of Fable's "who sees this" game, and wheels instead of a
  written time in `torenklok`; the tower clock's big dial runs clockwise although it is
  seen from behind.  **Left open:** (1) no real phone, no child, nobody listened to
  the sounds; payoff times were judged on a busy PC; (2) guests in a full room walk
  through staff and furniture; (3) on a 660–740 × 360 phone the pictures are small and
  the slate becomes buttons; (4) a blind tap is right 1 in 3 or 4 in `uitstap` and
  `ijswand` (the nap is the only guard); (5) some models are over 3000 voxels
  (`raketbasis_raket`, `glijbaan_toren`), not measured on a phone; (6) the free taps
  "the fish come and look" and "a suitcase rides by" were not built: a room file cannot
  make a button.

- 2026-12-29: **the rooms narrow and tall, and glitter instead of pictograms**
  (owner: "Herbouw ze smaller en Langer voor verticaal tablet en telefoon formaat",
  "Focus op s23 maar neem andere ook in overweging", and during the work "De
  icoontjes bij elke opdracht zijn misschien een beetje saai … als die een beetje
  glitteren ofzo, zodat er geen icoontjes bij hoeven"; a Fable lead with three Fable
  builders in the same checkout — `binnen`, `buiten`, `boven` — from one brief,
  `tmp/hoog/BRIEF.md`).  Built (§4 "Smal en hoog", "Staand"): the CORE of a room
  (`Rooms.Kamer.kern`, `Rooms.kader_zicht`, the camera in `World`, `tests/test_kern.gd`,
  `tools/kern_dump.gd`), ONE upright border (`UiThema.kamer_hoog`: the room part is 422
  on the S23's full screen and 318 in a Chrome tab, walking and in a game alike), and
  all fifteen rooms re-laid into their core: receptie `[-68, 92]` (garden door left of
  the desk, key board and front door moved), gang `[-36, 120]`, kamer1 `[-80, 76]`,
  kamer2 `[-82, 80]` (door, second bed row, toy basket), keuken `[-66, 94]`, bakkerij
  `[-76, 80]`, wasserij `[-56, 88]`, tuin `[-84, 76]`, zwembad `[-48, 126]` (the gate),
  kas `[-78, 84]`, postkamer `[-68, 92]`, winkels `[-86, 84]` (a market of two rows),
  speelzaal `[-76, 78]`, muziekkamer `[-76, 82]`, dakterras `[-60, 90]`.  No room was
  made longer, no sum changed.  On a 360 wide phone a room is drawn 1.03–1.16 units
  per voxel-px (0.71–0.89 before; gang and tuin were narrow already).  Five games got a
  `dichtbij` part of their own so their boards kept their size (machine, spiegel,
  sjoel, sterren, groepsfoto), and knikkers' part moved with its things.  Also: a door sign that fits none of
  its heights hangs on its own door over the edge of a neighbour (`Hits._deurbord_over`:
  the shops' lift in a Chrome tab), the things games hang on GLITTER (`UiGlinster`,
  `Hits.PIPS = false`) and the room's name steps aside for signs and glittering things
  (`UiRekenbalk`).  Suite on the final tree: 180 pieces, 2058 tests, 0 failing; every
  game of the fourteen re-laid rooms was photographed on four screens, and most were
  played a whole turn on the S23 and in the tab.  **Decided without the owner, to
  overrule:** "smaller en langer" was done with the core and the camera, not by
  changing w and d (in this projection a rectangle stays a 2:1 diamond, and a longer
  room is a SMALLER one in the Chrome tab); the tips keep scenery for wide screens; the
  tile's small corner pictogram stays, only the round pictograms in the room went; the
  walking panel lost its extra 104 units on the full screen.  **Tests whose numbers
  changed** (layout facts): door points in `test_rooms`; "the close-up is 1.5 × walking"
  → 1.25 in `test_balie_staand`, `test_meubels`, `test_bedden` (the close-up kept its
  absolute size); voerkar's "1.3 × closer"; film's poster against its sheet;
  `test_staand`'s room heights; two zwembad fence tests were RELAXED for a phone on its
  side (the 🏊 button stands on the fence there); kraam and foto measure "no walk
  crosses a stall" along `World.looppad`.  **Left open:** (1) nothing seen on a real
  phone, by a child; (2) on the S23's full screen every room is width-limited and
  leaves bare wall or sky above it, and the shops' Lift sign stands at the top of the
  wall, two sign heights over its lift; (3) in the receptie's corner Lift, Tuin and the
  candy jar stand close together; (4) not played to the end: sleutels (the tool taps
  the hooks off the glass), wekker's hands, the meubelboek beyond the purse, the shops'
  payment, hekjes, weeg; band 5 and other guest counts than 5–6 were not played;
  (5) the 740×360 phone: the shops' buttons are scattered, and in a near-square window
  (734×788, no real device since the zoom) the key row is stacked; (6) with seven
  things the shops glitter a lot at once; reduced motion shows standing stars;
  (7) `games-d.md`, `world.md` and the room tables in `.fanout/specs/godot/` still
  describe the old floor plans (one row of stalls, the garden door right of the desk);
  (8) an old save with bought furniture was checked by the suite only, not by eye.

- 2026-12-28 (afternoon): **upright first, the S23 as the reference, more animals
  and clothes** (owner: "Kan je ook nog extra dieren en kleren bijmaken? En ik wil
  toch graag het spel focussen op verticale telefoon en tablet formaat. Dat is toch
  gangbaarder blijkbaar. Dit zal waarschijnlijk wat redesign vereisen van de huidige
  maps en gameplay. Stop daar wat moeite in!" and then "Ga uit van een S23 formaat
  telefoon."; a Fable lead with two Fable agents in the same checkout).  Built (§4):
  **an upright tablet is a large upright phone** (the zoom; before, it had the lying
  layout with half the screen empty), **the slate in the card's sum line** on the
  panel (28 of 41 first cards show a slate on 360×660, 9 before), **the map as a
  building**, **four guest kinds** (beer, olifant, kikker, pinguin) and **fifteen
  wardrobe pieces** with two new slots (`lijf`, `rug`) and a present for every room
  of the adventure; then the whole game was played upright on the S23 (360×660 and
  360×780) and the upright tablet and four obstacles were fixed: one wish bubble per
  kind, six own-choice cards written instead of tapped (the `schrijf` key), the
  sleutels help line giving way on a low panel, "🛒 Afrekenen" with its word.  The
  tools' default screen is `s23` and they tap in the game's units
  (`tools/eenheid.js`); `speel.js` got `auto`.  Suite on the final tree: 178 pieces,
  2047 tests, 0 failing.  **Decided without the owner, to overrule:** the rooms'
  floor plans were NOT rebuilt (measured: in every room a door, the desk or a game's
  thing stands within 0–17 % of the floor diamond's tips, so the room cannot be
  cropped closer without moving them — that is re-laying fifteen rooms and the
  coordinates of fifty games; upright the game already stands 2 × closer while a
  game runs, `dichtbij`); a tablet counts as upright from 520 CSS px wide and 1.21
  times as high; no new stall (the new goods went to the existing ones, which
  makes hoeden, sjaals and kraam full at eight goods; the luxe shop got nothing new,
  and seven of the fifteen pieces are presents no stall sells); the present
  rule (the newest present goes on over an older present, never over a bought
  piece; a later guest wears one, picked by his id); the staff stay the six older
  kinds.  **Left open:** (1) nothing was seen on a real phone or tablet, by a child,
  with a finger — Chromium emulation only, and iPhone/Safari not at all; (2) not
  played to the end upright: spiegel, wekker, weeg, zwembad on the phone, the four
  clothes stalls, placing a bought bed, the second and third family at the evening
  desk, the banner of a room opening (seen in the log only), speaking on the six
  cards that now take a board; nota and foto have no test of their own for it;
  (3) the shops' change sum (`€50 − €43 =`) still has four buttons — one line in
  `games/_winkel`, the same `schrijf` key; (4) ranja's second card shows an empty
  answer box and a slate under it; poortjes shows a big ✓ in the sum after the right
  answer; (5) a save that already wears the new pieces, guests arriving in the
  browser and awake guests spread over a room were not watched for the new kinds;
  necklaces and the tie barely show on the elephant and the frog; (6) `games-d.md`
  §2/§4 does not list the new goods; (7) tiles that appear after a game ends (the
  paskamer after a purchase) are not reported to the play tool until the room is
  entered again.

- 2026-12-28: **the chalk board everywhere, speaking, the adventure** (owner: "Laat
  de tekenstijl met blokjes voor nu nog hetzelfde. Voeg een optie toe om de nummers
  te zeggen in plaats van te schrijven. Met speech recognition. Bij Van wie is het
  hotel? schrijf Wie speelt er? Ik wil er graag ook een soort van avontuur van
  maken, met progressie dat het kind steeds hoger op in het hotel kan komen. Ik wil
  het bord met krijt graag als standaard optie ook. En meer unlockables and rewards
  …"; a Fable lead with two Fable agents in the SAME checkout, `delegate_task`).
  Built (§4): **hoe geef je antwoord** (the slate is the default answer of every
  number card that docks; speaking and four buttons are the other two ways, chosen
  per hotel on "Wie speelt er?"), **zeggen** (the browser's speech recognition),
  **het avontuur** (rooms open for stars earned, with presents, two earn-only
  wardrobe pieces, a cup per room and a rank).  The block art style stays.  Fifteen
  pictograms were added to the emoji subset (`fonts/tekens.txt`; only `Emoji.ttf`
  was rebuilt, +31 kB).  Decided without the owner, to overrule: "als standaard
  optie" was read as THE DEFAULT (a new and an old hotel write; buttons are a
  choice); writing only where the strip docks, buttons elsewhere; the ways of
  answering live per hotel, on the profile sheet, not behind a parents' gate; the
  adventure's currency is stars earned and its thresholds are a first guess;
  existing hotels keep every room they used.  **Left open, for the owner:**
  (1) none of it was tried by a child, with a real finger, a real voice or a real
  microphone — the speech rule and thresholds are reasoned, not measured, and on
  an iPhone it is unknown whether a tap inside the game counts as the gesture
  Safari wants; (2) speech sends the child's voice to Google's or Apple's speech
  service — said on the sheet, off unless chosen; (3) on an upright phone a card
  with two sentences and a sum (the check-in) keeps its buttons: the panel has no
  room for a slate under it, and the boxes that do fit are about 12 × 14 mm;
  (4) a game gives a star only once a day, so a child who replays one favourite
  game sees the door's "nog N ⭐" stand still and nothing says why; the first
  session can earn about twenty stars only by playing every open game once;
  (5) the intro does not mention the adventure; a rank or cup toast that waits for
  a quiet moment is lost by a reload (never the room or the present); the cups
  need every game of a room, also the ones that wait for more guests;
  (6) `probe.js` on a fresh hotel now meets slates instead of strips (it seeds no
  save); (7) `tests/test_antwoord_spellen.gd` takes 4 minutes (the longest piece
  of the suite).  Suite on the final tree: 176 pieces, 2011 tests, 0 failing.
  Later that day, on the owner's word: the bar lost its ruled school paper for
  the hotel's own look (§5 "The look of the bar"), and **speaking moved onto the
  device** (owner: "Waarom werkt zeggen alleen met internet? We hebben toch
  lokale spraakmodellen ook in de andere games zitten?"; a third Fable agent):
  the browser's online recogniser is gone, so points (1) and (2) above no longer
  say where the voice goes — it goes nowhere.  Leesspel's ear (tinyasr) was
  measured first and read loose numbers too poorly (80 % exact, 15 % another
  number), so the ear is Vosk with a fixed list of number words (§4 "Zeggen";
  91 % exact, 0.1 % unjust misses with the heard-twice rule).  Suite on that
  tree: 177 pieces, 2031 tests, 0 failing.  Open after it: (a) never tried by a
  child or on a phone — the stand-in for a child's voice, pitch up by a third,
  drops to 86 %, and iPhone/Safari is unverified; (b) a loud room fails (5 dB:
  45 %) and mostly ends at the slate; (c) one off is sometimes heard as right
  (36 for 37 in a quarter of tries); (d) `web/oor/oor.js` and `oor-werker.js`
  carry Leesspel's GPL line like `core/schrijver.gd`, and the repository has no
  licence file — the owner's decision (the recogniser and its model are
  Apache-2.0); (e) the export and CI fetch the 40 MB model from alphacephei.com
  and the Pages artifact grows by 45 MB; (f) vosk-browser 0.0.8 is a third-party
  wasm build of 2022 that is not rebuilt here.

- 2026-12-27: **from Leesspel and Baab** (owner: "Ik wil rekenspel verbeteren met
  ontwikkelingen en ideeen uit t3 projecten Leesspel en Baab. Verzin
  verbeteringen en implementeer het. Ook de art style mag veranderen").  Three
  things taken over, each rebuilt for the hotel (§4): **schrijven** (the writing
  board `UiSchrijfvlak` with Leesspel's digit reader, and the fiftieth game
  `schooltje`), **het wachtspel** (an honest loading bar and catching numbers
  while the hotel comes in) and **van wie is dit hotel** (an animal and a name
  per hotel).  `Hits` got one additive branch (an own field in the panel), `Snd`
  the sound `krijt`.  Decided without the owner, to overrule: the writing game
  hangs in the muziekkamer (the only free wall; a school board fits a music
  room's left wall, and the bedrooms take bought furniture anywhere); three sums
  a turn; a card that only says "Schrijf het antwoord op het bord"; a miss only
  for a number read for certain; no sponge button (a scribble wipes the box);
  the name through the browser's own `prompt`.  **Left open, for the owner:**
  (1) nothing of this was tried by a real child — the reader was measured on an
  imitated hand only; (2) writing as the answer of EVERY number card (a switch
  for parents: "✏ schrijven" instead of four buttons) is the natural next step
  and was not built: it changes the card, the bar and the panel of fifty games;
  (3) **the art style was not changed.**  Leesspel and Baab draw rounder animals
  with faces that show a mood (their own drawing kit, `gereedschap/kunst/` there,
  with the SAME pose names as this game: rust, loopA, blij, sip …), and the six
  guest kinds exist there too — except the pig, which is a kangaroo there
  (owner, 2026-12-22, for Leesspel: "geen varkens").  Taking those animals over
  touches the wardrobe (26 pieces drawn on the voxel models), the 22 staff
  costumes, the golden plates and every test that measures a guest's box: days
  of work, and the owner went from pixels back to voxels once (2026-10-01) — so
  it waits for his word; (4) `core/schrijver.gd` carries Leesspel's GPL line and
  this repository has no licence; (5) Leesspel's smaller build of Godot (its
  first visit is 9.8 MB, the hotel's 15.7 MB over the line) was not tried here.


- 2026-12-22: **staand** (§4) — an upright phone has its own layout: room on
  top, a fixed panel under it, a tab bar at the thumb; every one of the 48 games,
  the check-in, the bill and the furniture book were played and adjusted at
  360x660 (the S23 in a Chrome tab) and 360x780.  The tablet, the upright tablet
  and a phone on its side kept their layout.  Left open: with six to eight guests
  a few games are full at 360x660 (pootjes' back row, pakje's circle, the largest
  sky of sterren and jar of snoeppot, just under 10 px an item); on a TABLET the
  first item on every market stall is drawn behind the stall (fixed upright only,
  the tablet had to stay as it was: `WinkelSpel._zet_op_de_toonbank`); nothing was
  seen on a real phone yet, only Chromium's emulation.  Four blind checkers played
  it and compared 1024x768, 768x1024 and 1280x800 with the version before: no
  difference.  Fixed on every screen on the way: turning a long phone during six
  games hung (the frame may never be higher than the screen, `_op_kader`), and
  tobbe refused the scoop size and "opnieuw" while pouring once the free budget
  was out.  Small things they left: after a game with all guests the "eten"
  bubbles crowd a small room; the map at 360x640 needs a small swipe; the toy
  basket itself takes no tap (its button does); on the Prikbord "Reken af: Muis"
  keeps the tick of the guest before; on a tablet hekjes' card floats after a
  miss with a strip twice too wide; a new hotel starts without the start sheet,
  so "⬆ Volledig scherm" is first seen at the second visit (or under Hotels).

- 2026-12-20: **het personeel** (§4) — the rooms are no longer empty: twenty-two
  staff animals in costume, at least one in every room but the bedrooms.  Left
  open: a tap on one does nothing (a hop and his sound would be a free tap for
  the Rekenwacht — not built); the bedrooms have nobody (bought furniture goes
  anywhere there); the stall vendors stand in front of their stalls because the
  awnings hide the inside; they are no obstacle, so a wandering guest can walk
  through one who stands on open floor (gardener, play leader, postman).

- 2026-12-17 (Fable lead, Opus children in worktrees via `delegate_task`): the
  maths bar's side column for phones held sideways (`zij`, §5), the room bar's
  rail as two columns of whole names, the day turn (`Ui.dagwissel`), **het
  plakboek** and **voorlezen** (§4), the checkout and the morning alive (§4
  "Levendig"), nine fixes from a play test of the whole loop (spread strips at
  the desk, "➕ Rekenen" no longer rings the bell, "💰 ?" during the purse
  question, weegpost dial, knikkers board, "✖ Sluiten", pootjes rows, no hotel
  button over the guest a sum is about), a rotate tip on the start sheet of an
  upright phone, `tools/los_html.py` (the export as ONE offline html) and
  `speel.js` options `--vers --nachten --prijs --munten --profiel --zet --stem`.
  Later that day: "Voor ouders" (the practice logbook `oefen` and its sheet),
  the desk calm during a hotel sum (`Hits.SOM_WIJKT`; during the whole bill
  too), the evening queue, eight games given a visible reward after the right
  answer (`docs/onderzoek/2026-12-17-beloning-per-spel.md` lists all 48 and the
  next eight), the voerkar feeds every hungry guest, a reload in the evening
  comes back in the evening, a bought piece keeps its whole footprint clear (a
  NEW piece: a saved one stays where it stood).  Two blind verifiers played the
  day; what they left: an upright phone uses the top half for the room, the
  cart's trip leaves ~10 s with nothing to do, the meubelboek's "Afrekenen"
  sits below the fold on a phone held sideways, `Hotel._balieplek` wraps a 4th
  leaving guest onto the 1st, weeg's first card comes 6–12 s after the tap.
  **Owner decision left open** (the play test's main finding): the check-in
  gives every new guest a bed for free (`Hotel._geef_bed`), so a fresh hotel is
  full on day 1 with 0 coins and coins (from the bill, day 4–6) buy only
  furniture and decoration — the loop of §1 rule 2 does not close through beds.
  Proposal: three beds to start with, every further bed from the meubelboek.
  Also open: day 1 with one guest asks `1 × 2`; "Morgen ▸" is often refused
  until one sum is done (the Rekenwacht as designed); the 740×360 phone keeps
  the floating card (too narrow for the column).

- 2026-12-15: **levendig** (§4) and four new games on `main` — `groei`, `knikkers`,
  `weegpost`, `ballon` (§6; built by Opus agents, reviewed, played).  Suite
  1671 goed, 0 fout.  Playtest findings left open: on a landscape phone a bar
  card that grows after a miss (the box shows the tapped answer) falls back to
  a floating card elsewhere (`Ui.balk_bepaal`); on a portrait phone the
  check-in strip sits above its question and the room uses only the top half;
  `speel.js` seeds `nachten: 100`, so the coins-from-checkout part of the loop
  was not played; the Prikbord sheet's "Sluiten" has no pictogram.

- 2026-12-13: **golf3** is on `main` — eighteen new games (§6, specs
  `games-g-<id>.md`, source `MINIGAMES-RESEARCH.md`), level refinements of the
  older games for end groep 4 / groep 5 (no answer guessable from the strip's
  shape, a turn number in the seed so a second turn on one day is another sum),
  `spreid` strips, thinking time per card, `sprong`, and the dagmenu.  Built by
  Opus workers from blind verifications and Fable reviews
  (`tmp/golf3/`, `.burn/journal.md`).  Left open: hinkel band 4 is still partly
  guessable by parity (the frozen `Sommen.Hinkel` distances 10/15); the review
  ideas kegels+sjoel / poortjes+machine merge, the ✨ on never-played games
  (built, left out: too many icons), the misser/wachten/meubels/hub patches of
  golf3 (`tmp/golf3/w2`, `w3`, not merged), lengths/grams/numbers to 1000 as
  new content.  No game has been played by a real child yet.

- 2026-10-09: "rekenen voorop en Android" is on `main` — `59b6a21`, `4ecf8d4`,
  `2d16e0e` (the Rekenwacht, `Reken`), `9d9c957` (browser/Android: back button,
  touch, PWA, rotation fix, Android profiles in the tools), `c72edf8` (every
  game R1/R2) — NOT pushed (`main` is 15 commits ahead of `origin/main` =
  `8123d05` before the docs commit).  The integrated tree ran 991 goed, 3 fout;
  the three (merge/test issues in `test_bedden`, `test_hits`, `test_hotel`) were
  fixed and are green filtered; a confirming full suite on `c72edf8` was still
  running when this was written.  Open items: PLAN.md §7 (2026-10-09, the OPEN
  list); owner's summary `docs/STATUS-2026-10-08.md` (section "Ronde
  2026-10-09").

- 2026-10-08: the expansion of 2026-10-07 is on `main` — `312f1be` (four rooms +
  room decoration), `d20824f` (the four games playable), `0ee2813` (vos and varken,
  eleven accessories, 33 emoji), `5210b02` (polish: real pictograms, room sound,
  goudbal), `e0a1905` (docs) and the fix pass after the blind verification (money
  buttons keep 💶 on a phone) — and NOT pushed (`main` is seven commits ahead of
  `origin/main` = `8123d05`, the fotohokje's `62f08d9` included).  Suite after the
  fix pass: 878 goed, 0 fout (≈ 16 min).  Open items: PLAN.md §7 (2026-10-08) and §4 batch 10
  (`E1`–`E6`); the owner's summary is `docs/STATUS-2026-10-08.md`.
- (2026-09-16) Everything was on `main` and pushed. GitHub Pages deploy fails until
  the owner sets Settings → Pages → Source = "GitHub Actions" (owner action).
- Never tested on a real iPad/Android: chromium device emulation only.
- 8 of 10 games were never blind-verified (HANDOFF §5).
- Landscape phones: since 2026-12-17 the rail is two columns of whole names
  from 800 units of width; the 740×360 phone keeps 74-unit columns in which
  only "Muziekkamer" still wraps.
- Improvement backlog with priorities: `ANALYSIS.md` §4 (a: the growth loop
  dead-ends after ~10 guests; b: 6 of 16 catalogue games unbuilt; c: timing in
  the adaptive signal; d: first-morning guidance; e: shipping risks). Read §5
  there before changing anything it lists as deliberately kept.

## 10. Where to look for more

- Game contract, scene tree, hotspot rules: `architecture.md` §5–6 (lines ≈ 830–1170).
- Save format: `architecture.md` §9. Sound: §8. Web export/CI: §7.
- Hotspot option keys: `world.md` §5.4; card/bubble/tag keys: §5.5–5.6; room data: §1.
- Every child-facing string the shell owns: `godot/dierenhotel/ui/teksten.gd`.
- Text rules for children: `HOTEL.md` §9. Curriculum: `IDEAS.md`.
- The look: the voxel style is the default again (2026-10-01); `docs/ART-STIJL.md`
  holds the pixel style kept as a backup (`?stijl=pixel`; `kiek.js --stijl pixel`
  takes the same picture in it, to compare). After changing a model
  still rewrite the pixel goldens: `DH_GOUD_SCHRIJF=1 DH_TEST_FILTER=test_pixelstijl tools/test.sh`.
- Append-only build log of the port: `.fanout/ledger.md`.
