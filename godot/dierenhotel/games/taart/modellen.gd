class_name TaartModellen
extends RefCounted
## The voxel model of Pannenkoeken delen: the baking tray with the pancakes on
## the stove of the kitchen (`fornuis` at (80, 6), its hob at y 12).
## Registered as `taart_plaat` (`definitie().modellen`).
##
## params (`TaartBeurt.toestand` + `rust`):
##   plaat   how many pancakes lie on the tray; drawn as stacks of ten (at most
##           eight stacks fit, the rest are loose discs) — the big board
##           (`TaartBord`) shows every pancake, this is the room's picture;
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
	var n := maxi(0, int(p.get("plaat", 30)))
	@warning_ignore("integer_division")
	var tien := mini(n / 10, 8)
	var los := mini(n - tien * 10, 6)
	if bool(p.get("deksel", false)):
		# a dome over the whole tray: the rest can not be counted yet
		ArtVorm.bx(v, -6, 1, -4, 12, 4, 7, DEKSEL)
		ArtVorm.bx(v, -4, 5, -3, 8, 1, 5, DEKSEL_D)
		ArtVorm.bx(v, -1, 6, -1, 2, 1, 2, DEKSEL_D)
	else:
		for i in tien:
			var sx := -6 + (i % 4) * 3
			@warning_ignore("integer_division")
			var sz := -4 + (i / 4) * 4
			for laag in 5:
				ArtVorm.bx(v, sx, 1 + laag, sz, 2, 1, 2, PANNENKOEK if laag % 2 == 0 else PANNENKOEK_D)
		for j in los:
			# loose ones: a little grid in the free corner of the tray
			var lx := 5 if tien > 4 else -6 + (j % 3) * 2
			@warning_ignore("integer_division")
			var lz := (-4 + j) if tien > 4 else (0 + (j / 3) * 2)
			ArtVorm.bx(v, lx, 1, lz, 1, 1, 1, PANNENKOEK)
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
