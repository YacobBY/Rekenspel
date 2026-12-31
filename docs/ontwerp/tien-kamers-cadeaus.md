# Eleventh job: ten presents for ten rooms (2026-12-31)

Read AGENTS.md §0, §3, §4 ("Het avontuur": rewards; the wardrobe paragraph at "Guests"), `docs/ontwerp/tien-kamers.md` (general part), and the "Working" and "When you are done"
sections of `docs/ontwerp/tien-kamers-brief.md` (your DOOS names: `cadeau-t`, `cadeau-x`). Ten builders fill the rooms at the same time in their own files, another owns the map, the banner and the rest of the
adventure (`hotel/avontuur.gd` except the `stuk` keys, `ui/*`, `tests/test_avontuur.gd` except the list of pieces). You own: `art/gasten.gd` (the wardrobe), `art/decor_winkels.gd`
(the goods as things), the `"stuk"` key of the ten new rows of `Avontuur.STAPPEN`, `tests/test_art.gd`, `games/_winkel/test_winkel.gd` (lists of presents), `games/paskamer/`, and the one list of pieces in
`tests/test_avontuur.gd::test_de_kleding_van_het_avontuur`.

Make ten earn-only wardrobe pieces (no stall sells them), one per new room, that fit all TEN guest kinds (hond, poes, konijn, gans, vos, varken, beer, olifant, kikker, pinguin) in every pose:
| room | piece | slot | icon |
|---|---|---|---|
| liftkamer | bouwhelm | hoofd | ⛑️ |
| aquarium | duikfles | rug | 🤿 |
| kelder | koffertje | speel | 🧳 |
| badhuis | handdoek (a towel turban) | hoofd | 🛁 |
| kermis | suikerspin | speel | 🍭 |
| circus | clownskraag | nek | 🤡 |
| glijbaan | duikbril | ogen | 🥽 |
| klokzolder | zakhorloge | nek | ⌚ |
| berghut | ski's | poten | 🎿 |
| raketbasis | ruimtepak | lijf | 🚀 |
(Name on the button without a sign the fonts lack: write "ski's" with ’ (2019) or "skischoenen" if that reads better.) Every one of them must be recognisable at the size of a guest in a room (a phone!) and
make a child laugh: big shape, one clear colour, two at most. The rules of the wardrobe stand in `art/gasten.gd` and its tests: at most a fifth of the animal's voxels, the face free, one piece per slot, blockstyle.
Look at them with `godot --headless --path godot/dierenhotel --script res://tools/bak_dieren.gd` (contact sheet: every kind × every new piece, poses rust/zit/lig/blijA) and look with a critic's eye at every cell; then in the
export on the phone, in the paskamer and on a guest in a room. The newer kinds (elephant, frog, penguin) are where necklaces and glasses vanished before: check those first.
Tests: `test_art`, `test_winkel`, `test_avontuur` (the pieces), `test_personeel`, `test_plakboek`; final message as in the brief, with the contact sheet's path.
