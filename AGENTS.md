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

A tablet maths game for Dutch children of 6–9 (groep 3–5): an **animal hotel**
built from voxel models and drawn in the **isometric voxel style** (shaded, smooth;
the look of the HTML original). From 2026-09-30 to 2026-10-01 it was drawn as soft
pastel isometric pixel art; the owner went back to the voxels and asked to keep the
pixel art as a backup to compare: it is whole in the code (`Art.STANDAARD = "voxel"`,
`index.html?stijl=pixel` shows the pixel art, rules in `docs/ART-STIJL.md`, its tests
switch to it themselves) and the branch `backup/pixelart` holds the game as it was.
Every number lives in the world (biscuits in a bag, beds in a
room, coins on a counter, hands on a clock). No quiz screens, no punishment, no
reading required. Forty-nine minigames (§6; eighteen added 2026-12-11/13, golf3; `groei`, `knikkers`, `weegpost` and `ballon` 2026-12-15), the rooms as data (`Rooms.lijst()`,
fifteen of them today), a day cycle with guests, wishes, check-in and a bill at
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
   most four choices. There is **no keypad** (removed 2026-09-14).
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
  spel/minigame.gd        MiniGame base class — the contract of every game (see §5)
  spel/ctx.gd             SpelCtx — the one object a game receives
  games/<id>/spel.gd      the games (+ spel.tscn, test_<id>.gd, often beurt.gd = maths + child
                          text, sometimes modellen.gd or a big view: bord.gd, kijker.gd, …)
  games/_voorbeeld/       reference game: copy its shape; it is a `stub` (never shown)
  games/_winkel/          the shared shop game (`WinkelSpel`), its maths (beurt.gd) and its
                          tests; no spel.tscn, so the scan skips it (games-d.md)
  ui/                     kaart, keuzestrook, afleiders, wolk, hud, kamerbalk, blad, thema, teksten,
                          dutje (the meter against guessing, §1 rule 3),
                          startblad + hotelkeuze (the start sheet with the three hotels) + hotelbestand
                          (💾 Bewaar / 📂 Open: the web/desktop file glue), web (`UiWeb`: the
                          browser glue — Android back = ⬅ Terug, safe areas, storage.persist,
                          Wake Lock; only on the web) …
  web/                    own HTML shell (shell.html), offline.html, the PWA icons (.gdignore:
                          kept out of import and pck; export.sh fails if the shell is not used)
  hotel/prikbord.gd       task board (≤ 3 cards; since golf3 a DAGMENU: wish/care cards first,
                          then per day a fixed row weighted never-played > longest-ago > another
                          leerlijn than yesterday > another room, never two of one leerlijn;
                          kept in `s.dagmenu`, `s.gespeeld[id] = dag`);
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
tools/                    import.sh test.sh export.sh serve.sh probe.js  (the CI commands, §3)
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
| `Hits` | the hotspot layer: buttons/drop targets on world objects, band grid, 0 % overlap; the hotel's buttons (doors, the lift, bell, board, game entries, bowls) choose their place against what stands STILL — a walking guest moves none of them, one who stands on a place for 8 ticks makes it step aside once (2026-09-24, `tests/test_knoppen_staan_stil.gd`); name plates give way to them; a hotspot made with `tik_vlak` (the hotel's bowls and doors, 2026-09-25) also takes a tap on its OBJECT — its catch area presses the button (`Hits.tik_onder`). While a HOTEL sum is on screen (no game runs: the check-in, the bill, the quick sum) the room's game entries, the in-world board, the bell and the lamp leave the glass as the door and lift signs do (`SOM_WIJKT`, `tests/test_balie_rustig.gd`) — a borrowed button and the evening's families stay, and during a game nothing changes | `maak(o)` (option `reken: true` = a maths tap/drop, a graded manipulative; `vrij: true` = an in-game free action, refused once the Rekenwacht budget is out; every tap and drop passes `Reken.laat_door_spot` first), `weg(id)`, `wis_eigenaar(door)`, `leen/geef_terug` (`geef_terug` restores the hotel's own `reken`/`vrij`), `spot(id)`, `dekking(id)`, `lijst()`; signal `hotspot_getikt` |
| `World` | camera/room in view, guests (`Dier`), movement, decor, particles | `naar(kamer)`, `kamer_nu()`, `dier(id)`, `dieren(kamer)`, `await stappen(id, punten)`, `await ga(id, x, z)`, `reis(id, kamer)`, `kom_binnen(id, x, z)` (a new guest through the front door, per kind), `vlak_van_ingang()`, `slaap`, `pose`, `mood`, `decor(kamer, o)`, `decor_weg`, `zet_bak`, `spetter(kamer, x, z, n, kl)`, `scherm(x, z, y)`, `verberg_bed(kamer, slot)` (a free bed out of sight until the camera leaves the room); signals `kamer_veranderd`, `getekend`, `reis_gestart` |
| `Snd` | 18 procedural sounds + per-room ambience loops, and per guest kind a sad and a happy sound (2026-09-24) | `tik plop ja hoera bel deur kar munt ster plons au klok hup tover dag brief terug zacht`, `ding` (the desk bell), `lift(op)` (the lift to another floor: a hum gliding up or down, then a ding-dong; `lift_op`/`lift_af`), `sfeer(kamer)`, `dempt()`; `dier_sip(wie)` (plays in `Ui.misser` and when a shop sends an animal out, instead of `zacht`), `dier_blij(wie)` (follows every `ja()` for the animal of the turn); since 2026-10-01 every player plays its buffer `LUID_DB` (12 dB) louder (`volume_db`; buffers and the HTML oracle unchanged), and thirteen world sounds `klik kassa zwiep knabbel pluk gewicht sleutel plof sticker bubbel kleed(aan) avond` (`wereld_namen()`; coins earned, a sheet opening, eating at a bowl, the photo booth, …); tests listen via `gehoord()` or `luister(fn) -> Array[String]` |
| `Ui` | cards, bubbles, strips, toasts, sheets, theme, text rules | `somkaart(obj, som, o)` (`reken: true` marks a maths card without a number answer or sum line), `wolk(o)`, `wolk_weg`, `getal_tag(obj, n)`, `bron(obj, o)`, `toast(tekst)`, `blad_open/blad_dicht`, `naamplaat`, `keur_regel(id, zin)`, `is_som(id)` (while a sum is on screen the room bar and the unborrowed door signs are hidden; outside a game the hotel's game entries, board, bell and lamp too, 2026-12-17); `maak_knop` kind `"eigen"` = a game's own Control placed by `Hits` (the wekker's big clock); `dutje` (the `UiDutje` meter against guessing: `slaapt()`, `punten`, `probe_regel()`; every `misser` feeds it, `Reken.goed` relieves it); `spreek(zin)` (read aloud, `voorlezen`: see Voorlezen below) |
| `State` | the save (`State.s`, JSON, atomic), band; THREE hotels (save slots, owner 2026-10-01): hotel 1 = `user://dierenhotel.json`, 2/3 = `user://dierenhotel-2.json`/`-3.json`, the one in use in `user://dierenhotel-keuze.json`; every save from the tablet or a file passes `ontleed()` | `bewaar()`/`lees()` (act on `State.hotel`), `HOTELS`, `kies_hotel(n)`, `lees_hotel(n)`, `ontleed(tekst)`, `hotels()`/`samenvatting(n)`, `vrij_hotel()`, `exporteer(n)`, `zet_hotel(n, s)`, `nieuw_spel()`, `spel_data(id)`, `band()`, `tel(goed, ms)`, `n_gasten()`, `max_gasten()`, `plek_voor_gast()`, `kamers_met_plek()`, `plek_in(kamer)`, `bed_plek(kamer)`, `bed_vrij(kamer?)`, `gasten_in(kamer)`, `herstel_bedden()` — beds stand on fixed bed places per bedroom (4 each, `Rooms.meubel_zet` snaps to the next free one), so the hotel holds 8 guests (2026-09-24) |
| `Econ` | stars, coins, the bill | `sterren(n)`, `geef_munt(n)`, `buidel(totaal)`, `splits(n)`, `rekening(o)`; signals `sterren_veranderd`, `munten_veranderd` |
| `Games` | registry of minigames, start/stop/supersede | `lijst()`, `definitie(id)`, `actief()`, `ontgrendeld(id)`, `start(id)`, `stop()`, `hersteek()`, `verhuis(kamer)` (the running game's room walks along with its animal); signals `spel_gestart`, `spel_gestopt` |
| `Hotel` | day cycle, wishes, board, check-in, evening round, letters, hotel buttons | `start()`, `bel()`, `morgen()`, `avondronde()`, `taak_af(id)`, `spel_taken()`, `wens_af(gast, welke)`, `kies_kamer(kamer)` / `checkin_terug()` / `wijs_bed(kamer, bed, {loop})` (check-in steps 3–4), `komt_eraan()`, `volg(id)`, `stop_volgen()`, `hotspots()`, `naar_kamer(id)`, `lift_knop_id(kamer)` (`lift_<kamer>`), `vraag_lift(kamer)` (what the lift sign does); signal `lift_gevraagd(kamer)` (the shell opens the lift's tower sheet, `[probe] lift open kamer=`) |
| `Reken` | the Rekenwacht ("maths guard", 2026-10-09, §1 rule 6), registered LAST: counts every tap/drop once as `reken` or `spel` where it is dispatched (Hits, answer strips, room bar, sheets, board cards, chrome, floor plan, game bar); the free budget (`BUDGET_MAX` 12, refilled only by right answers), the clock (`TIJD_MAX` 180 s of active play, `ACTIEF_S` 20 s), the rekenmoment (free taps refused, room bar + door signs dimmed to `DIM`, the big `reken_knop` "➕ Rekenen" at the foot) and the quick sum (`reken_som`: biscuits on the floor, "🍪 Hoeveel koekjes zie je?"); kept in `user://dierenhotel-reken.json`, OUTSIDE the hotels (reload, another or a new hotel reset nothing) | `tik(soort, bron)`, `goed(bron)` (Ui calls it for `goed: n` strips; games use `ctx.reken_goed()`), `vrij()`, `budget()`, `aandeel(venster)`, `beurt()` / `aandeel_beurt()` (`{reken, spel, goed}` since `Games.spel_gestart`, kept after stop), `mag(bron)`, `laat_door(soort, bron, knop, vrij_actie)` (THE gate for a game's own Button: `if not Reken.laat_door("spel", "<game>:<what>", knop): return`), `laat_door_spot(spot, drop)`, `soort_van(spot)`, `doe_rekenen()` (= the big button: top maths card on the board — never the bell's or the moon's card, it rings no guest in and starts no evening, 2026-12-17 — → guest at the desk → maths game in this room → quick sum), `snelle_som()`, `totaal()`, `probe_regel()`; signals `rekenmoment(aan)`, `veranderd`; test hooks `klok`, `verstrijk(s)`, `voor_test()`, `zet_wacht(aan)`, `lees_opnieuw()` |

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

**Staand** (owner 2026-12-21: "Is het mogelijk om een verticale versie voor de
telefoon te maken nu is het enkel geoptimaliseerd voor tablet formaat";
`tests/test_staand.gd`): an upright PHONE has a layout of its own; a tablet
either way up and a phone on its side keep theirs to the unit.  One authority:
`UiThema.is_staand(kader)` on the world FRAME (< 486 wide, ≥ 456 high, ratio
≥ 1.2); `Ui.staand()` asks it.  The frame runs from edge to edge and is cut in
two by a border that stands still: the ROOM on top (`Ui.kamer_deel()`, always
6 + n × 52, whole button bands) and the PANEL under it (`Ui.paneel_rect()`),
in the paper of the maths bar.  To the world the panel IS a maths bar that never
goes away (`Ui.balk_kost()` is its height also without a card, `balk_aan()` is
true), so what stays clear of a docked card stays clear of the panel, and no
card ever rescales the room or sends `kader_veranderd`.  Two borders: walking
(room 318 on a 360 wide phone) and in a game (`Ui.zet_staand_spel`, set by
`Games.start`/`stop` BEFORE the game lays itself out: 318 in a Chrome tab, 422
full screen; the room gets the height for a big board).
*Walking*: the panel holds this room's games as TILES — the same hotspots
`spel_<id>` (and the bell, and any `Hits.maak({... "paneel": true})`), placed by
`Hits._leg_paneel` with op `"paneel"`: a picture of the THING the entry hangs on
and its word; in the room a small round pictogram marks that thing (`Spot.pip`)
and the thing itself takes the tap too.  A pulsing one stands first over the
whole width; "➕ Rekenen" has the panel to itself.  *A sum*: every card docks,
never floats: `Ui._bepaal_staand` walks down the rungs `UiThema.STAAND_TRAPPEN`
until card and answers fit (only down within one card).  Four short answers
stand in ONE row, wide words two by two with their whole word (`UiKeuzes.
_bouw_staand`); a choice with `rij: true` on its first item keeps one row.  One
card at a time: another card of the room waits off the glass; a card without
answers leaves the foot of the panel to the game's own `paneel: true` buttons.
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
thing, its word and, small in the corner, the pictogram that also marks the thing
in the room.
*Chrome*: one row of badges, and `ui/tabbalk.gd` at the thumb: 🗺 Kaart,
📋 Prikbord, 🌙 Avond, 🏨 Hotels (the chrome's own buttons, moved, same names)
instead of the room chips; the game bar takes its place.  The start sheet offers
"⬆ Volledig scherm" in a browser tab on a phone.  `UiThema.staand_aan = false`
gives the old phone layout.  Look at it with `tools/staand.sh` (every room and
every game's first card; judge 360x660 first: the S23 in a Chrome tab).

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
to the garden right of the desk), `gang`,
`kamer1`, `kamer2`, `keuken`, `tuin` (outdoor, zone `hinkel`; the souvenir
stall moved to the shops on 2026-09-24),
`zwembad` (outdoor since 2026-09-14; `bad` rect = the lane), `wasserij`,
`speelzaal`, `kas` (glass house behind the garden), `winkels` (the shopping
arcade — stalls hoeden, sjaals, schoenen, souvenirs, the photo booth at the end of the
row, the luxe shop and the mirror), and the four of 2026-10-07 (owner: "Verzin nog
vier kamers met activiteiten"; games-e.md, world.md §1.10), appended LAST so every
older index stays: `bakkerij` (behind the keuken; game `koekjes`), `muziekkamer`
(behind the speelzaal; `band`), `dakterras` (the roof; `sterren`; `Kamer.nacht`:
`scenes/vloer.gd` draws a night sky, a plank deck, a railing and lights instead of
walls) and `postkamer` (behind the kas, not the receptie: no fifth opening fits the
lobby on a 360×740 phone; `post`).  Fifteen rooms, sixteen room-bar chips: held
sideways the bar is one row that scrolls, upright it wraps to two rows; the floor
plan wraps a floor over a second line on a narrow sheet.
Room decoration (2026-10-07): `Rooms.DECORATIE`, nine types bought with coins on the
meubelboek's tab 🩷 Decoratie (games-a.md §5.10), kept apart from the six of
`MEUBEL` so `World.meubeltypen()` stays six; `Rooms.meubel_soort(type)` reads both,
`plek_soort(type)` is "vloer" or "wand" (the picture hangs on
`Rooms.vrije_wandplekken`); a piece is an ordinary furniture line in the save.
**The hotel is a tower** (owner 2026-09-24, "net als Habbo Hotel"; world.md §1.2):
`Kamer.etage` — 0 receptie, tuin, zwembad, kas, postkamer (the lobby, the outdoors
and the post room behind the kas); 1 gang, kamer1, kamer2, keuken, bakkerij (owner
2026-10-01: "Maak de kamers de eerste verdieping"); 2 winkels; 3 speelzaal,
muziekkamer; 4 dakterras (the top since 2026-10-07); −1 (cellar, "K") wasserij.  Doors stay on their floor; ONE lift joins the floors
(a lift 2026-09-24/25, stairs until 2026-11-19 — from 2026-10-01 a flight up and
a flight down — and the lift again since, owner: "Ik wil de trap weghalen en weer
vervangen voor een selectie menu"): `Kamer.lift = {wand, at, breed}`, ONE opening
in each of receptie, gang, winkels, speelzaal, dakterras and wasserij (one room
per floor, `lift_kamer(e)`).  Every lift room is one step from every other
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
lintel (`Hits._kies_deurborden`); bubbles without an action are see-through
speech bubbles with a tail (`UiWolk.richt`).
Guests: six kinds (`ArtGasten.SOORTEN`): the HTML's four (hond, poes, konijn,
gans) plus `vos` (Vlam, 4th in the pool) and `varken` (Knor, 7th) of 2026-10-07,
which have no HTML golden plate (only `tests/gouden_pixel/gast_{vos,varken}_*`)
and borrow a voice (`Snd.DIER_STEM`: vos → hond, varken → gans);
fifteen HTML poses (golden plates, never change them) plus
drawn extras in `POSE_EXTRA` (arrival, blink `knipper`, passing step `loopM`,
wag `kwispelA/B`, sad walk `sjokA/B`); `Dier.beeld` is the drawn frame, `Dier.pose`
the logical one every test reads.  Wardrobe: `ArtGasten.KLEDING` (26 pieces, eleven
of them added 2026-10-07 and sold at the stalls, games-d.md §2; slots hoofd,
nek, poten, ogen, speel; one piece per slot via `World.accessoire`, which also
writes `g.accessoires`), owned pieces `State.kast_van(id)` / `State.in_kast`.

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
| `ballon` | De luchtballon | kamer2 (the window on the left wall; the guest looks out from the lane between the bed places; `BallonBord`) | the number line: positions between marks — band 4 a height meter 0–100 m (a number per 10, a mark per 5; a magnifier from ten to ten with a mark per metre unless the balloon is on a half mark) `37`, `65`, then the balloon rises or sinks by a jump in a tag with a small arrow (pointing at no height), across the ten `37 + 25`, `62 − 25`; band 5 0–1000 m (a number per 100, marks per 50, magnifier per 10) `380`, `450`, then across the hundred `380 + 150`, `720 − 250` or `1000 − 380`; the balloon floats past the window and the guests wave only after the right answer | games-g-ballon.md |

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

## 9. Current state and backlog (2026-09-16; updated 2026-12-17)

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
