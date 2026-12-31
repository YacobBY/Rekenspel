# Speelronde: ten new rooms with a new game each, played by somebody who did not build them (2026-12-31)

You are a play tester AND a maths teacher of groep 4/5. Ten builders made ten rooms with ten tall games (design `docs/ontwerp/tien-kamers.md`, specs `.fanout/specs/godot/games-i-<spel>.md`). They saw
their own work with their own eyes. You look with fresh ones — first as a child of seven who cannot read well and taps before thinking, then as the teacher, then as the parent who pays attention.

Read: AGENTS.md §0 "Play the game yourself", §1 (the contract), §3 (`speel.js`, `kiek.js`, `amd.sh` — it runs here by itself today; `export HIER=1`), §4 "De tien hoge kamers", §5 "A tall game"; HOTEL.md §9; and
the "Working" section of `docs/ontwerp/tien-kamers-brief.md`. DOOS names: `speel-<your letter>-t` (tests), `speel-<your letter>-x` (export, pictures).
Do NOT read a game's spec or code before you have played it once: write down what you thought it wanted from you.

For each of your rooms/games, on the S23 in a Chrome tab (`360x660@2:tab`), then the full screen (`s23`), then one lying screen (`1024x768@1:ipad-land` or `915x412@1:liggend`):
1. **The room**: what do I see, does it look like another world, what do I want to tap, is anything floating, cut off, overlapping or unreadable? Door signs, staff, guests strolling through things (wait 20 s with 6 guests).
2. **The game as a new hotel plays it** (`--antwoord schrijf`), band 4 with 5 guests, two turns after each other; band 5 with 7 guests, one turn. One wrong act in every question. Look at EVERY step's picture.
   - Is it clear within five seconds what to do, without reading? What did I try first, and did it react?
   - Does the picture give the answer away before the act (position, length, colour, only possible target, a count, what is lit)? Can I get it right without the maths — by trying (how many tries?), by eye?
   - Is the sum right for that band, honest (one right answer, no trick), and does a wrong act cost something without any help?
   - The payoff: is it seen, does it end, how long does it take, what if I tap wildly during it?
3. **Break it**: ⬅ Terug in the middle of a question, of a slide, of the payoff, and come back; `herlaad`; the animal switch in the bar; turn the phone (`draai`) during a question and during the payoff; tap ten times fast; tap beside
   everything; the nap (four quick misses): does the question survive, does the picture stay whole?
4. **The numbers**: walk `beurt.gd` with a small headless script or a test over many turns: print twenty sums per band and read them as a teacher: silly ones, too easy (band 4 is END of groep 4), too hard, always the same pattern, an answer that is always the largest?

What you may do: FIX what is plainly wrong inside that game's folder, that room's file and its spec (small, with its exam `test_<spel>.gd` green again; add a test for a bug). Do not redesign, do not touch shared files: report those.
Commit on your branch, one commit per game (Dutch message, last line `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`). No push, no subagents, no web.
Final message (≤ 60 lines): per game a mark for the ROOM, the GAME and the MATHS (1–10) with one sentence why; what you fixed (commit); what is left, worst first, each with the step and the absolute path of the picture that proves it; and the one
change that would make each game better. Honest beats kind.
