class_name EendjesModellen
extends RefCounted
## The voxel models of Eendjes vissen (zwembad): the rubber duck and the prize
## shelf.  Registered as `eendjes_eend` and `eendjes_plank`
## (`definitie().modellen`).
##
## eend params:  goud  true: the golden duck of groep 5 (counts double).
## plank:        a small wooden shelf on two legs with the three prizes on
##               it, left to right: a balloon, a teddy bear, a crown.

const GEEL := Color("#FFD84A")
const GEEL_D := Color("#E9B92C")
const GOUD := Color("#F2B01E")
const GOUD_D := Color("#C98A0C")
const GOUD_L := Color("#FFE68A")
const SNAVEL := Color("#F28A2E")
const OOG := Color("#2B2B33")
const HOUT := Color("#C98F5A")
const HOUT_D := Color("#A06A3C")
const BALLON := Color("#E8506A")
const BEER := Color("#B07A4A")
const KROON := Color("#F5C431")
const DRAAD := Color("#EDEDED")

## A rubber duck about 6 long (x), 4 wide (z), 5 high, facing +z (the camera).
static func eend(p := {}) -> Array:
	var goud := bool(p.get("goud", false))
	var k := GOUD if goud else GEEL
	var kd := GOUD_D if goud else GEEL_D
	var v: Array = []
	# the body: a rounded block, darker underneath
	for x in range(-3, 3):
		for z in range(-2, 2):
			for y in 3:
				if (x == -3 or x == 2) and (z == -2 or z == 1):
					continue
				if y == 2 and (x == -3 or z == -2 or z == 1):
					continue
				v.append({"x": x, "y": y, "z": z, "k": kd if y == 0 else k})
	# the tail up at the back
	v.append({"x": -3, "y": 3, "z": -1, "k": k})
	v.append({"x": -3, "y": 3, "z": 0, "k": k})
	# the head on the front half
	for x in range(0, 3):
		for z in range(-1, 1):
			for y in range(3, 5):
				v.append({"x": x, "y": y, "z": z, "k": k})
	v.append({"x": 2, "y": 4, "z": 1, "k": OOG})
	v.append({"x": 2, "y": 4, "z": -2, "k": OOG})
	# the beak
	v.append({"x": 3, "y": 3, "z": -1, "k": SNAVEL})
	v.append({"x": 3, "y": 3, "z": 0, "k": SNAVEL})
	if goud:
		# a little shine on the back
		v.append({"x": -1, "y": 3, "z": 0, "k": GOUD_L})
	return v

## The prize shelf: a plank on two legs, about 14 long (x), 4 deep, 9 high,
## with a balloon, a bear and a crown on top.
static func plank(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -7, 0, -1, 1, 6, 2, HOUT_D)
	ArtVorm.bx(v, 6, 0, -1, 1, 6, 2, HOUT_D)
	ArtVorm.bx(v, -7, 6, -2, 14, 1, 4, HOUT)
	# the balloon on a string, left
	ArtVorm.bx(v, -5, 7, 0, 1, 3, 1, DRAAD)
	ArtVorm.bx(v, -6, 10, -1, 3, 3, 2, BALLON)
	# the bear, middle
	ArtVorm.bx(v, -1, 7, -1, 3, 2, 2, BEER)
	ArtVorm.bx(v, -1, 9, -1, 3, 2, 2, BEER)
	v.append({"x": -1, "y": 11, "z": 0, "k": BEER})
	v.append({"x": 1, "y": 11, "z": 0, "k": BEER})
	v.append({"x": 0, "y": 10, "z": 1, "k": OOG})
	# the crown, right
	ArtVorm.bx(v, 3, 7, -1, 3, 1, 2, KROON)
	v.append({"x": 3, "y": 8, "z": 0, "k": KROON})
	v.append({"x": 4, "y": 8, "z": 0, "k": BALLON})
	v.append({"x": 5, "y": 8, "z": 0, "k": KROON})
	return v
