class_name TaartModellen
extends RefCounted
## The voxel model of Pannenkoeken delen: the baking tray with the pancakes on
## the stove of the kitchen (`fornuis` at (80, 6), its hob at y 12).
## Registered as `taart_plaat` (`definitie().modellen`).
##
## params (`TaartBeurt.toestand` + `rust`):
##   plaat   how many pancakes lie on the tray, EXACTLY (review 2026-12-13: 38
##           showed as 36): the stacks of ten in two rows of five at the back,
##           the loose ones in two rows of five in front — as the big board
##           (`TaartBord`) counts them;
##   deksel  true: a cover over the tray (groep 5, the rest until card 2);
##   borden  [{deel, n}]: small plates at the front edge of the hob, each with
##           a little pile.

const PANNENKOEK := Color("#E8B86A")
const PANNENKOEK_D := Color("#C98F45")
const PLAAT := Color("#9EA4BA")
const PLAAT_L := Color("#C9CCDC")
const DEKSEL := Color("#D9DDE8")
const DEKSEL_D := Color("#A9AFC2")
const BORD := Color("#FFF7EC")

static func plaat(p := {}) -> Array:
	var v: Array = []
	# the tray: one voxel thick with a rim
	ArtVorm.bx(v, -7, 0, -5, 14, 1, 9, PLAAT)
	ArtVorm.verf(v, -7, 6, 0, 0, -5, -5, PLAAT_L)
	var n := clampi(int(p.get("plaat", 30)), 0, 109)
	@warning_ignore("integer_division")
	var tien := n / 10
	var los := n - tien * 10
	if bool(p.get("deksel", false)):
		# a dome over the whole tray: the rest can not be counted yet
		ArtVorm.bx(v, -6, 1, -4, 12, 4, 7, DEKSEL)
		ArtVorm.bx(v, -4, 5, -3, 8, 1, 5, DEKSEL_D)
		ArtVorm.bx(v, -1, 6, -1, 2, 1, 2, DEKSEL_D)
	else:
		for i in tien:
			# a stack of ten: a slim pile, five per row, two rows at the back
			@warning_ignore("integer_division")
			var sz := -4 + (i / 5) * 2
			for laag in 5:
				ArtVorm.bx(v, -4 + (i % 5) * 2, 1 + laag, sz, 1, 1, 1,
					PANNENKOEK if laag % 2 == 0 else PANNENKOEK_D)
		for j in los:
			# loose ones: five per row, two rows in front
			@warning_ignore("integer_division")
			var lz := (j / 5) * 2
			ArtVorm.bx(v, -4 + (j % 5) * 2, 1, lz, 1, 1, 1, PANNENKOEK)
	# the plates at the front edge of the hob, a small pile on each
	var borden: Array = p.get("borden", [])
	for b in borden.size():
		var bx := -6 + b * 7
		ArtVorm.bx(v, bx, 0, 5, 5, 1, 2, BORD)
		@warning_ignore("integer_division")
		var stapel := clampi(int((borden[b] as Dictionary).get("n", 0)) / 10 + 1, 1, 4)
		for laag in stapel:
			ArtVorm.bx(v, bx + 1, 1 + laag, 5, 3, 1, 1, PANNENKOEK if laag % 2 == 0 else PANNENKOEK_D)
	return v
