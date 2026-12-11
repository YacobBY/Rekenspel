extends RefCounted
## The voxel model of `boeking` (het boekingsbord, gang, 2026-12-11): a month
## board on the back wall (z = 1) above the chest, between the kitchen door and
## the right wall.  A wooden frame round a light board with a grid of seven
## columns (the weekdays) and five rows of date boxes; the header strip in the
## hotel's colour.  `balk: 1` draws a guest's bar across the second row (after
## a right answer); `vlag: 1` a little flag on the arrival box.  Anchor (0,0,0)
## on the wall under the middle of the board; the board itself hangs from
## y = ONDER up.  Faces +z (the corridor).

const HOUT := Color("#8A5A3C")
const HOUT_L := Color("#A8714C")
const BORD := Color("#F4EEDD")
const KOP := Color("#E07A5F")
const VAK := Color("#D9D2BE")
const BALK := Color("#5DA9E9")
const VLAG := Color("#F2C14E")

const BREED := 15        ## columns −7 … 7
const HOOG := 17         ## rows ONDER … ONDER + 16
const ONDER := 22

static func tabel() -> Dictionary:
	return {"boeking_bord": bord}

static func bord(p := {}) -> Array:
	var v: Array = []
	var x0 := -7
	# the frame
	ArtVorm.bx(v, x0 - 1, ONDER - 1, 0, BREED + 2, HOOG + 2, 1, HOUT)
	ArtVorm.bx(v, x0 - 1, ONDER - 1, 1, BREED + 2, 1, 1, HOUT_L)
	# the board
	ArtVorm.bx(v, x0, ONDER, 1, BREED, HOOG, 1, BORD)
	# the header strip
	ArtVorm.bx(v, x0, ONDER + HOOG - 3, 2, BREED, 2, 1, KOP)
	# five rows of seven date boxes
	for r in 5:
		for k in 7:
			ArtVorm.bx(v, x0 + 1 + k * 2, ONDER + 1 + r * 2 + (r * 0), 2, 1, 1, 1, VAK)
	if int(p.get("vlag", 0)) == 1:
		ArtVorm.bx(v, x0 + 3, ONDER + 7, 2, 1, 3, 1, HOUT)
		ArtVorm.bx(v, x0 + 4, ONDER + 8, 2, 2, 2, 1, VLAG)
	if int(p.get("balk", 0)) == 1:
		ArtVorm.bx(v, x0 + 3, ONDER + 5, 3, 9, 1, 1, BALK)
	return v
