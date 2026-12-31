# Twelfth job: the tower, now eleven floors and 25 rooms (2026-12-31)

Read AGENTS.md §0, §3, §4 ("Het avontuur", "Staand", the map), `docs/ontwerp/tien-kamers.md` (general part: the tower) and the "Working" and "When you are done"
sections of `docs/ontwerp/tien-kamers-brief.md` (your DOOS names: `toren-t`, `toren-x`). Ten builders fill the ten rooms at the same time, in their own files; another makes
the wardrobe presents (`art/gasten.gd`, `art/decor_winkels.gd`, the `stuk` keys of `Avontuur.STAPPEN`, `tests/test_art.gd`, `games/_winkel/test_winkel.gd`). You own
the shell round them — and only you may touch: `ui/plattegrond.gd`, `ui/kamerbalk.gd`, `ui/avontuurbanner.gd`, `ui/teksten.gd`, `hotel/avontuur.gd` (all but the
`stuk` keys), `autoload/hotel.gd`, `scenes/main.gd`, and `tests/test_plattegrond.gd`, `test_avontuur.gd`, `test_lift.gd`, `test_ui*.gd`, `test_staand*.gd`,
`tools/probe.js`, `kiek.js`, `speel.js` where they need it.

What to do:
1. **The map / lift sheet** (`UiPlattegrond`): eleven floors no longer fit; the test `test_cellen_passen_op_het_blad` fails today on the big frame. The tower may SCROLL now.
   It opens scrolled so that the floor the child is on (or, when a room just opened, the new one) is in the middle; a finger scrolls it and never picks a room by accident; a
   hint that there is more above/below (the building simply runs on out of the sheet, a soft fade). The building grows: the hotel's peach walls up to the roof (floor 4), and ABOVE
   the roof a slimmer tower through the sky — blue with a cloud at 5, a clock face at 6, snow at 7, stars at 8; K and K2 in the earth. Shut floors above the roof are pale silhouettes with
   their stars. Draw it in the voxel hotel's palette, simple shapes; the names and pictograms of the cells stay readable (≥ 12 px).
   Judge it on 360×660, 360×780, 768×1024, 1024×768 and 915×412. This is the picture that makes a child want to get to the top: make it good.
2. **The room bar** (lying screens, 25 chips in one scrolling row; the rail on a phone held sideways): the room you are in is in view, nothing is cut, scrolling works.
3. **The adventure**: nineteen steps. Fix `tests/test_avontuur.gd` to the new table (roof at 80 keeps its firework; the rocket at 140 is the new last goal with its own). Two ranks more in
   `RANGEN` after Directeur: `🔭 Torenwachter` 110, `🚀 Astronaut` 140. A hotel that already has many stars opens several rooms at once: ONE banner that says so ("🔓 6 nieuwe kamers zijn open!")
   instead of only the last one's name, its presents together. An old save (rooms opened, no new ones) loads right: the new rooms its stars reach open at the first quiet moment, the
   others wait. `Avontuur.nieuw` leads the child to one of them.
4. **Anything that counted on six floors or fifteen rooms**: the lift's floor lights in `scenes/vloer.gd` (eleven now — read-only for you unless a light is unreadable), `tools/*.js` room lists,
   the parents' switch text, `docs/` for parents. Search for it.
5. The whole tower ride once in the export: tap the lift sign, scroll, ride from K2 to 8 and back.
Tests: `test_plattegrond`, `test_avontuur`, `test_lift`, `test_kamerbalk*`, `test_ui`, `test_staand`, `test_rooms`. Commit on your branch; final message as in the brief.
