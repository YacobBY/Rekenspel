extends RefCounted
## De groepsfoto — the voxel model of the game: the photographer's camera on
## a wooden tripod, its lens pointing to the back of the deck (−z).

const HOUT := Color("#9A6B3F")
const HOUT_D := Color("#6E4A2A")
const KAST := Color("#2F3542")
const KAST_L := Color("#4B5466")
const LENS := Color("#1B1F27")
const GLAS := Color("#8FD3FF")
const FLITS := Color("#FFF4C2")
const ROOD := Color("#E0524B")

static func camera(_p := {}) -> Array:
	var v: Array = []
	# three tripod legs, leaning in towards the head
	for voet in [Vector2i(-4, -3), Vector2i(4, -3), Vector2i(0, 4)]:
		for y in 14:
			var t := float(y) / 14.0
			var x := int(round(lerpf(float(voet.x), 0.0, t)))
			var z := int(round(lerpf(float(voet.y), 0.0, t)))
			v.append({"x": x, "y": y, "z": z, "k": HOUT if y % 4 else HOUT_D})
	ArtVorm.bx(v, -2, 14, -2, 5, 1, 5, HOUT_D)
	# the body of the camera
	ArtVorm.bx(v, -4, 15, -3, 9, 6, 6, KAST)
	ArtVorm.bx(v, -4, 21, -3, 9, 1, 6, KAST_L)
	# the lens, towards the back of the deck
	ArtVorm.bx(v, -2, 16, -6, 5, 4, 3, LENS)
	ArtVorm.bx(v, -1, 17, -7, 3, 2, 1, GLAS)
	# the flash on top and the red button
	ArtVorm.bx(v, -3, 22, -2, 3, 2, 3, FLITS)
	ArtVorm.bx(v, 2, 22, 0, 2, 1, 2, ROOD)
	return v
