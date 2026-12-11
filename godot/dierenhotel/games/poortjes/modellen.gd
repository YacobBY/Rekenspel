class_name PoortjesModellen
extends RefCounted
## poortjes — the voxel model of the garden: a low clipped hedge with one
## wooden gate in it (`poortjes_heg`), long along x.  The four gates with their
## signs, the pups and the party table are drawn large in the view
## (`PoortjesBord`), not here.  Origin in the middle of the hedge's foot.

const HEG := Color("#6FBF73")
const HEG_D := Color("#4E9A56")
const HEG_L := Color("#93D69A")
const HOUT := Color("#C98B55")
const HOUT_D := Color("#9C6638")
const BORD := Color("#FFF6E0")

const LANG := 30      ## the hedge along x
const DIEP := 4       ## along z
const HOOG := 7
const OPEN := 8       ## the gate's opening in the middle

static func heg(_p := {}) -> Array:
	var v: Array = []
	var x0 := -15          # −LANG / 2
	var o0 := -4           # −OPEN / 2
	for x in range(x0, x0 + LANG):
		var in_poort := x >= o0 and x < o0 + OPEN
		for y in HOOG:
			for z in range(-2, 2):
				if in_poort:
					continue
				var k := HEG
				if y == HOOG - 1:
					k = HEG_L
				elif (x * 3 + y * 5 + z * 7) % 6 == 0:
					k = HEG_D
				v.append({"x": x, "y": y, "z": z, "k": k})
	# the gate: two posts, a beam over the opening, a little sign on the beam
	ArtVorm.bx(v, o0 - 1, 0, -2, 1, HOOG + 3, 1, HOUT_D)
	ArtVorm.bx(v, o0 + OPEN, 0, -2, 1, HOOG + 3, 1, HOUT_D)
	ArtVorm.bx(v, o0 - 1, HOOG + 3, -2, OPEN + 2, 1, 1, HOUT)
	ArtVorm.bx(v, o0 + 1, HOOG + 4, -2, OPEN - 2, 3, 1, BORD)
	# the half-open wooden leaf, standing against the left post
	for y in range(1, HOOG - 1):
		for z in range(-1, 2):
			if y % 2 == 1 or z == 0:
				v.append({"x": o0, "y": y, "z": z, "k": HOUT})
	return v
