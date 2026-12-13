class_name SjoelModellen
extends RefCounted
## The voxel model of De sjoelbak: a long wooden board on the floor of the
## speelzaal, lying along z, the four gates at the back end (small z), the
## open board towards the player (large z).  Registered as `sjoel_bak`.
##
## params:
##   vakken  [c, c, c, c]: discs lying in the gates, EVERY one (0 … 10 per
##           gate), small, in two columns of five as on the large view — the
##           room's board and the large one never tell two numbers (review
##           2026-12-13: at most three were shown); missing: none.
##   terug   discs lying loose on the board in front of the gates.
## Footprint: x −9 … 9, z −20 … 20 (the claim in tmp/golf3/plekken.md).

const HOUT := Color("#E9C88F")
const HOUT_D := Color("#C79A5B")
const RAND := Color("#9C6B3A")
const SCHIJF := Color("#6B4A2B")

static func bak(p := {}) -> Array:
	var v: Array = []
	# the board itself, on two low trestles
	ArtVorm.bx(v, -8, 0, -18, 2, 2, 2, RAND)
	ArtVorm.bx(v, 6, 0, -18, 2, 2, 2, RAND)
	ArtVorm.bx(v, -8, 0, 15, 2, 2, 2, RAND)
	ArtVorm.bx(v, 6, 0, 15, 2, 2, 2, RAND)
	ArtVorm.bx(v, -9, 2, -20, 18, 1, 40, HOUT)
	# the side rails
	ArtVorm.bx(v, -9, 3, -20, 1, 2, 40, RAND)
	ArtVorm.bx(v, 8, 3, -20, 1, 2, 40, RAND)
	# the back rail and the gates: four boxes of 4 wide, deep enough for two
	# columns of five discs, walls between them
	ArtVorm.bx(v, -9, 3, -20, 18, 3, 1, RAND)
	for i in 5:
		ArtVorm.bx(v, -9 + i * 4, 3, -19, 1, 2, 11, HOUT_D)
	# the bar with the gate openings across the board
	ArtVorm.bx(v, -8, 4, -8, 16, 1, 1, HOUT_D)
	var vakken: Array = p.get("vakken", [])
	for i in mini(4, vakken.size()):
		for k in clampi(int(vakken[i]), 0, 10):
			@warning_ignore("integer_division")
			var kol := k / 5
			ArtVorm.bx(v, -8 + i * 4 + kol * 2, 3, -18 + (k % 5) * 2, 1, 1, 1, SCHIJF)
	for k in mini(3, int(p.get("terug", 0))):
		ArtVorm.bx(v, -5 + k * 4, 3, -4 + (k % 2) * 3, 2, 1, 2, SCHIJF)
	return v
