class_name KamerKelder
extends RefCounted
## Kelder 🧳 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## A SECRET CELLAR FULL OF COLOUR: brick vaults dug out of dark rock, with
## everything that ever got lost in the hotel in it.  From the corner to the
## right along the back wall: the goods lift with its tower of suitcases (the
## thing `games/koffertoren` hangs on), its shaft going up through the rock to a
## warm light, the door to the laundry and a pile to the ceiling (clear of the door:
## `test_geen_meubel_voor_een_deur`).  Along the left wall the luggage belt, under
## a board of forgotten tags: out of one hatch, round, and in at the next — with a
## duck on it now and then.  Over the walls lies the rock itself:
## a dinosaur nobody knows about, a chest, a mole with a lamp on.
##
## How the belt works: the SKIRT is a model (`kelder_band`: an obstacle, and it
## sorts with the guests), the rubber is paint (`schilder`) and the suitcases ride
## in the living background (`achter`) — over the paint, and the skirt ends under
## them, so nothing is ever in front of a suitcase that should not be.

const ID := "kelder"
const NAMEN: Array[String] = ["kelder_lift", "kelder_band", "kelder_koffer", "kelder_stapel",
	"kelder_wagen", "kelder_hutkoffer", "kelder_gevonden", "kelder_steekwagen"]

# the cellar's own palette: warm bricks, plum shadows, brass
const STEEN := Color("#C98F72")
const STEEN_L := Color("#D9A283")
const STEEN_LL := Color("#E4B296")
const STEEN_D := Color("#B57C62")
const VOEG := Color("#A86F58")
const NIS := Color("#6E4A55")
const NIS_D := Color("#573A49")
const ROTS := Color("#4B3B4F")
const ROTS_L := Color("#5F4B60")
const ROTS_LL := Color("#745C70")
const ROTS_D := Color("#3A2D40")
const BOT := Color("#F1E4CC")
const BOT_D := Color("#CDB9A0")
const LICHT := Color("#FFE2A0")
const MESSING := Color("#EDBE55")
const MESSING_D := Color("#C8953A")
const STAAL := Color("#8C8698")
const STAAL_D := Color("#6A6478")
const STAAL_L := Color("#B4AFC0")
const RUBBER := Color("#4A4452")
const RUBBER_L := Color("#5E5768")
const ROOD := Color("#E2645C")
const TAG := Color("#FFFDF3")

## The suitcases of this cellar: body and strap.  The game's picture paints with the
## same ones (`KoffertorenBord`), so what stands in the room is what is stacked.
const KOFFERS := [
	[Color("#E2645C"), Color("#8E3F45")],     # red
	[Color("#52B3A8"), Color("#2F6F74")],     # sea green
	[Color("#F2BE4E"), Color("#A9742F")],     # mustard
	[Color("#9C82CE"), Color("#5E4A8E")],     # lilac
	[Color("#6AA6DE"), Color("#3B6796")],     # blue
	[Color("#F08FB0"), Color("#A34F73")],     # pink
	[Color("#8CC26E"), Color("#4F7F42")],     # apple green
	[Color("#B98660"), Color("#744D38")],     # leather
]

## The belt: how far it comes out of the wall, where it goes in and out.
const BAND_X := 15.0        ## the outer edge
const BAND_Z0 := 5.0        ## the outer edges along the wall
const BAND_Z1 := 45.0
const BAND_B := 11.0        ## its width
const BAND_Y := 6.0         ## how high the rubber lies

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Kelder", "icoon": "🧳", "w": 104, "d": 94,
		"wand": 54, "vloer": "tegel", "loop": 1.5, "etage": -1,
		"kern": [-76, 80],
		"deuren": [{"naar": "wasserij", "wand": "z", "at": 52, "breed": 12},
			{"naar": "badhuis", "wand": "x", "at": 53, "breed": 12}],
		"kleuren": {
			"vloer": [Color("#D8BFA0"), Color("#CBB091")],
			"wand": [STEEN, STEEN_D, STEEN_L, STEEN], "top": Color("#8A6A6E"), "plint": NIS_D,
			"lucht": [ROTS_D, ROTS]},
		"schilder": Callable(KamerKelder, "schilder"),
		"achter": Callable(KamerKelder, "achter"),
		# dust that glitters in the light of the shaft, and over the open trunk
		"leven": [{"soort": "vonk", "x": 34, "z": 10, "y": 52, "elke": 44},
			{"soort": "vonk", "x": 92, "z": 50, "y": 34, "elke": 90}],
		"mijd": [{"x0": 0, "x1": 17, "z0": 3, "z1": 47}, {"x0": 20, "x1": 50, "z0": 1, "z1": 24}],
		"decor": [{"n": "kelder_lift", "x": 35, "z": 10},
			{"n": "kelder_band", "x": 8, "z": 25},
			{"n": "kelder_stapel", "x": 90, "z": 7},
			{"n": "kelder_wagen", "x": 90, "z": 50},
			{"n": "kelder_hutkoffer", "x": 26, "z": 86},
			{"n": "kelder_gevonden", "x": 60, "z": 83}]}

static func tabel() -> Dictionary:
	return {"kelder_lift": Callable(KamerKelder, "lift"), "kelder_band": Callable(KamerKelder, "band"),
		"kelder_koffer": Callable(KamerKelder, "koffer"), "kelder_stapel": Callable(KamerKelder, "stapel"),
		"kelder_wagen": Callable(KamerKelder, "wagen"), "kelder_hutkoffer": Callable(KamerKelder, "hutkoffer"),
		"kelder_gevonden": Callable(KamerKelder, "gevonden"),
		"kelder_steekwagen": Callable(KamerKelder, "steekwagen")}

# ------------------------------------------------------------------ modellen

## A box of which only the three sides the camera sees are made (it looks along
## (−1, −1, −1)): the same picture, a third of the voxels.
static func doos(v: Array, x: int, y: int, z: int, w: int, h: int, d: int, kl: Color) -> void:
	ArtVorm.bx(v, x, y, z + d - 1, w, h, 1, kl)
	ArtVorm.bx(v, x + w - 1, y, z, 1, h, d - 1, kl)
	ArtVorm.bx(v, x, y + h - 1, z, w - 1, 1, d - 1, kl)

## A suitcase lying down: body, two straps with a buckle, a seam, brass corners,
## its handle on the front and a tag.  `s` = which of `KOFFERS`.
static func _koffer(v: Array, x: int, y: int, z: int, w: int, h: int, d: int, s: int,
		op_x := false, tag := true) -> void:
	var kl: Array = KOFFERS[posmod(s, KOFFERS.size())]
	var n0 := v.size()
	doos(v, x, y, z, w, h, d, kl[0])
	var vz := z + d - 1
	var vx := x + w - 1
	var a := x + maxi(1, w / 5)
	var b := x + w - 2 - maxi(1, w / 5)
	for i in range(n0, v.size()):
		var p: Dictionary = v[i]
		var hoek: bool = (int(p["y"]) == y or int(p["y"]) == y + h - 1) \
			and int(p["x"]) in [x, vx] and int(p["z"]) in [z, vz]
		if hoek:
			p["k"] = MESSING
		elif not op_x and (int(p["x"]) in [a, a + 1, b, b + 1]) and int(p["x"]) != vx:
			p["k"] = kl[1]
		elif op_x and (int(p["z"]) in [z + 2, z + 3, vz - 3, vz - 2]) and int(p["z"]) != vz:
			p["k"] = kl[1]
		elif int(p["y"]) == y + h / 2 and h > 5:
			p["k"] = (kl[0] as Color).darkened(0.12)
	# the handle and the tag on the side toward the viewer
	var my := y + h / 2
	if op_x:
		var mz := z + d / 2
		ArtVorm.bx(v, vx + 1, my, mz - 2, 1, 1, 4, kl[1])
		if tag:
			ArtVorm.bx(v, vx + 1, my - 3, mz + 1, 1, 3, 2, TAG)
	else:
		var mx := x + w / 2
		ArtVorm.bx(v, mx - 2, my, vz + 1, 4, 1, 1, kl[1])
		if tag:
			ArtVorm.bx(v, mx + 1, my - 3, vz + 1, 2, 3, 1, TAG)

## The goods lift, the eye-catcher: a brass cage on a striped floor with a tower of
## suitcases in it, the red line at its top and a wheel with its cable on the roof.
static func lift(_p := {}) -> Array:
	var v: Array = []
	# the floor of the cage with its hazard stripes
	doos(v, -13, 0, -8, 26, 3, 17, STAAL_D)
	for q in v:
		if int(q["z"]) == 8 and posmod(int(q["x"]) + int(q["y"]), 6) < 3:
			q["k"] = MESSING
	# the lattice at the back and on the left side
	for x in range(-11, 12, 5):
		ArtVorm.bx(v, x, 3, -8, 1, 37, 1, NIS)
	for y in [12, 22, 32]:
		ArtVorm.bx(v, -12, y, -8, 24, 1, 1, NIS)
	for z in [-4, 1]:
		ArtVorm.bx(v, -13, 3, z, 1, 37, 1, NIS)
	# the tower
	_koffer(v, -9, 3, -5, 18, 10, 11, 4)
	_koffer(v, -8, 13, -5, 16, 7, 11, 0)
	_koffer(v, -9, 20, -4, 17, 9, 10, 2)
	_koffer(v, -6, 29, -4, 13, 6, 9, 1)
	# the red line: this high and no higher
	ArtVorm.bx(v, -13, 36, 9, 26, 1, 1, ROOD)
	# posts and roof
	for hoek in [[-13, -8], [11, -8], [-13, 7], [11, 7]]:
		ArtVorm.bx(v, hoek[0], 3, hoek[1], 2, 37, 2, MESSING)
	for q in v:
		if q["k"] == MESSING and int(q["x"]) == 11:
			q["k"] = MESSING_D
	doos(v, -14, 40, -9, 28, 3, 19, ROOD)
	for q in v:
		if int(q["y"]) == 40 and int(q["z"]) == 9:
			q["k"] = Color("#B94A48")
	# a lamp under the roof's edge and a plate on it
	ArtVorm.bx(v, -5, 40, 10, 10, 3, 1, TAG)
	ArtVorm.bx(v, -3, 41, 11, 2, 1, 1, ROOD)
	ArtVorm.bx(v, 1, 41, 11, 2, 1, 1, ROOD)
	# the wheel with its cable
	for dx in range(-4, 5):
		for dy in range(-4, 5):
			var r2 := dx * dx + dy * dy
			if r2 <= 18:
				v.append({"x": dx, "y": 47 + dy, "z": 0,
					"k": STAAL if r2 > 9 else (MESSING if r2 <= 2 else STAAL_L)})
	return v

## The skirt of the luggage belt: its long side and its front end, ending just
## under the rubber.
static func band(_p := {}) -> Array:
	var v: Array = []
	var x1 := int(BAND_X) - 8
	var z0 := int(BAND_Z0) - 25
	var z1 := int(BAND_Z1) - 25
	var h := int(BAND_Y)
	ArtVorm.bx(v, x1, 0, z0, 2, h, z1 - z0 + 1, STAAL)
	ArtVorm.bx(v, -8, 0, z1, x1 + 8, h, 2, STAAL)
	for p in v:
		if int(p["y"]) == h - 1:
			p["k"] = MESSING
		elif int(p["y"]) == 0:
			p["k"] = STAAL_D
		elif int(p["y"]) in [2, 3] and posmod(int(p["z"]) + int(p["x"]), 8) < 2:
			p["k"] = STAAL_D
	return v

## One thing that rides on the belt.  params: {k: 0..5} — four suitcases, a hat box
## with a duck on it, and a violin case.
static func koffer(p := {}) -> Array:
	var v: Array = []
	var k := int(p.get("k", 0))
	match k:
		4:
			# somebody's rubber duck, on somebody's hat box
			ArtVorm.ell(v, 0, 3, 0, 5.2, 3.4, 5.2, KOFFERS[5][0], {"e": 5.0, "ymin": 0})
			ArtVorm.verf(v, -6, 6, 5, 6, -6, 6, KOFFERS[5][1])
			ArtVorm.ell(v, 0, 9, 0, 2.6, 2.4, 3.4, Color("#F8DC78"), {"ymin": 7})
			ArtVorm.ell(v, 0, 13, 2, 2.0, 2.0, 2.0, Color("#F8DC78"))
			ArtVorm.bx(v, -1, 12, 4, 2, 1, 2, Color("#F08A3C"))
			ArtVorm.bx(v, 2, 14, 2, 1, 1, 1, Color("#3F373C"))
		5:
			# a violin case
			ArtVorm.ell(v, 0, 2, 3, 4.4, 2.6, 4.6, KOFFERS[7][1], {"e": 4.0, "ymin": 0})
			ArtVorm.ell(v, 0, 2, -3, 3.4, 2.6, 6.0, KOFFERS[7][1], {"e": 4.0, "ymin": 0})
			ArtVorm.bx(v, 3, 2, -1, 1, 1, 4, MESSING)
		_:
			_koffer(v, -4, 0, -6, 9, 7 + (k % 2) * 2, 13, [0, 1, 2, 3][k], true)
			# a sticker or two from far away
			ArtVorm.bx(v, -1, 7 + (k % 2) * 2, 2, 3, 1, 3, TAG if k % 2 == 0 else ROOD)
			ArtVorm.bx(v, 0, 7 + (k % 2) * 2, 3, 1, 1, 1, ROOD if k % 2 == 0 else TAG)
	return v

## Suitcases to the ceiling: two crooked towers, a birdcage and a teddy on top.
static func stapel(_p := {}) -> Array:
	var v: Array = []
	_koffer(v, -12, 0, -6, 15, 9, 11, 7, false, false)
	_koffer(v, -10, 9, -6, 13, 7, 10, 3)
	_koffer(v, -12, 16, -6, 14, 8, 11, 1, false, false)
	_koffer(v, -9, 24, -5, 11, 6, 9, 5)
	_koffer(v, -11, 30, -6, 14, 7, 10, 2, false, false)
	_koffer(v, -9, 37, -5, 11, 5, 9, 0)
	_koffer(v, 4, 0, -4, 10, 8, 9, 6)
	_koffer(v, 5, 8, -4, 8, 9, 9, 0, false, false)
	_koffer(v, 4, 17, -3, 9, 6, 8, 4)
	# the teddy that waits up there
	ArtVorm.ell(v, 9, 26, 1, 2.6, 3.2, 2.4, KOFFERS[7][0], {"ymin": 23})
	ArtVorm.ell(v, 9, 31, 1, 2.3, 2.2, 2.2, KOFFERS[7][0])
	ArtVorm.bx(v, 7, 33, 1, 1, 1, 1, KOFFERS[7][1])
	ArtVorm.bx(v, 11, 33, 1, 1, 1, 1, KOFFERS[7][1])
	ArtVorm.bx(v, 9, 30, 3, 1, 1, 1, Color("#3F373C"))
	ArtVorm.bx(v, 8, 32, 3, 1, 1, 1, Color("#3F373C"))
	ArtVorm.bx(v, 10, 32, 3, 1, 1, 1, Color("#3F373C"))
	return v

## The hotel's brass luggage trolley, the one every child wants to ride on.
static func wagen(_p := {}) -> Array:
	var v: Array = []
	for w in [[-10, -5], [8, -5], [-10, 5], [8, 5]]:
		ArtVorm.bx(v, w[0], 0, w[1], 3, 3, 2, RUBBER)
	doos(v, -12, 3, -7, 25, 2, 15, KOFFERS[0][1])
	for q in v:
		if int(q["y"]) == 4 and (int(q["z"]) == 7 or int(q["x"]) == 12):
			q["k"] = MESSING
	# what is on it
	_koffer(v, -9, 5, -5, 17, 8, 11, 1)
	_koffer(v, -7, 13, -4, 14, 7, 9, 5, false, false)
	ArtVorm.ell(v, 0, 22.4, 0, 4.6, 2.9, 4.4, KOFFERS[2][0], {"e": 5.0, "ymin": 20})
	ArtVorm.verf(v, -6, 6, 24, 26, -6, 6, KOFFERS[2][1])
	# the two bows and the rail that joins them
	for x in [-12, 11]:
		for z in [-6, 6]:
			ArtVorm.bx(v, x, 5, z, 1, 22, 1, MESSING)
		for z in range(-6, 7):
			var y := 27 + int(round(4.0 * sqrt(maxf(0.0, 1.0 - pow(float(z) / 6.4, 2.0)))))
			ArtVorm.bx(v, x, y - 1, z, 1, 2, 1, MESSING)
	ArtVorm.bx(v, -12, 31, 0, 24, 1, 1, MESSING)
	return v

## A wardrobe trunk standing open: somebody's fancy dress on the rail, drawers on
## the other side, and a boa that did not want to go back in.
static func hutkoffer(_p := {}) -> Array:
	var v: Array = []
	# the back half with the rail
	ArtVorm.bx(v, -10, 0, -5, 11, 18, 1, KOFFERS[4][1])
	ArtVorm.bx(v, -10, 0, -5, 1, 18, 9, KOFFERS[4][0])
	ArtVorm.bx(v, -10, 0, -4, 11, 1, 8, KOFFERS[4][1])
	ArtVorm.bx(v, -10, 17, -5, 11, 1, 9, KOFFERS[4][0])
	var kleren := [KOFFERS[2][0], KOFFERS[0][0], KOFFERS[5][0], KOFFERS[6][0]]
	for i in 4:
		ArtVorm.bx(v, -9 + i * 2 + i / 2, 5 + (i % 2) * 2, -3, 2, 11 - (i % 2) * 2, 5, kleren[i])
	# the half with the drawers, turned toward the viewer
	doos(v, 1, 0, -5, 10, 18, 8, KOFFERS[4][0])
	for q in v:
		if int(q["x"]) == 10 and int(q["y"]) in [0, 17]:
			q["k"] = MESSING
	for y in [2, 7, 12]:
		ArtVorm.bx(v, 2, y, 3, 8, 4, 1, KOFFERS[7][0])
		ArtVorm.bx(v, 5, y + 2, 4, 2, 1, 1, MESSING)
	# the boa over the edge
	for i in 7:
		ArtVorm.bx(v, -8 + i, 5 - absi(i - 3) / 2, 4, 2, 2, 2, KOFFERS[3][0])
	return v

## The crate of lost things: an umbrella, a ball, a bear's ear, a snorkel.
static func gevonden(_p := {}) -> Array:
	var v: Array = []
	doos(v, -9, 0, -5, 18, 8, 11, ArtDecor.HOUT)
	for q in v:
		if int(q["y"]) in [2, 5]:
			q["k"] = ArtDecor.HOUT_D
	ArtVorm.verf(v, -8, 7, 7, 7, -4, 4, NIS_D)
	# a white paper on the front with a heart: whose is this?
	ArtVorm.bx(v, -3, 2, 6, 7, 5, 1, TAG)
	ArtVorm.bx(v, -1, 4, 7, 1, 2, 1, ROOD)
	ArtVorm.bx(v, 1, 4, 7, 1, 2, 1, ROOD)
	ArtVorm.bx(v, 0, 3, 7, 1, 2, 1, ROOD)
	# what sticks out
	ArtVorm.ell(v, -4, 10, 1, 3.4, 3.4, 3.4, KOFFERS[2][0], {"ymin": 8})
	ArtVorm.verf(v, -5, -4, 8, 14, -4, 5, KOFFERS[0][0])
	ArtVorm.ell(v, 4, 10, -1, 2.8, 3.0, 2.6, KOFFERS[7][0], {"ymin": 8})
	ArtVorm.bx(v, 2, 13, -1, 1, 1, 1, KOFFERS[7][1])
	ArtVorm.bx(v, 6, 13, -1, 1, 1, 1, KOFFERS[7][1])
	ArtVorm.bx(v, 3, 11, 2, 1, 1, 1, Color("#3F373C"))
	ArtVorm.bx(v, 5, 11, 2, 1, 1, 1, Color("#3F373C"))
	ArtVorm.punt(v, 6, 8, 1, 3, 10, 3, KOFFERS[1][0])
	ArtVorm.bx(v, 7, 18, 2, 1, 3, 1, ArtDecor.HOUT_D)
	return v

## The porter's sack truck with two suitcases on its toe.
static func steekwagen(_p := {}) -> Array:
	var v: Array = []
	for z in [-5, 4]:
		ArtVorm.bx(v, -4, 0, z, 3, 3, 1, RUBBER)
		ArtVorm.bx(v, -3, 2, z, 1, 20, 1, KOFFERS[4][1])
	ArtVorm.bx(v, -2, 1, -5, 9, 1, 10, STAAL)
	for y in [8, 14, 21]:
		ArtVorm.bx(v, -3, y, -4, 1, 1, 8, KOFFERS[4][1])
	_koffer(v, -2, 2, -4, 9, 7, 9, 2, true)
	_koffer(v, -2, 9, -3, 7, 6, 7, 6, true, false)
	return v

# ------------------------------------------------------------- het schilderwerk

## The same hand on the back wall (`"z"`: a = x) and the left wall (`"x"`: a = z).
static func _op(wand: String, a: float, y: float) -> Vector3:
	return Vector3(a, y, 0) if wand == "z" else Vector3(0, y, a)

static func _rechthoek(p: VloerPenseel, wand: String, a0: float, a1: float, y0: float, y1: float,
		kl: Color, boven = null) -> void:
	if wand == "z":
		p.op_achterwand(a0, a1, y0, y1, kl, boven)
	else:
		p.op_zijwand(a0, a1, y0, y1, kl, boven)

## A round arch: a rectangle with half a circle on it.
static func _boog(p: VloerPenseel, wand: String, mid: float, r: float, y0: float, y1: float, kl: Color) -> void:
	var pts: Array = [_op(wand, mid - r, y0), _op(wand, mid + r, y0)]
	for j in 13:
		var h := PI * float(j) / 12.0
		pts.append(_op(wand, mid + cos(h) * r, y1 + sin(h) * r))
	p.vlak(pts, kl)

## ... with a ring of standing bricks round it and shadow inside.
static func _gewelf(p: VloerPenseel, wand: String, mid: float, r: float, y0: float, y1: float) -> void:
	_boog(p, wand, mid, r + 3.6, y0, y1, VOEG)
	for j in 11:
		var a := PI * (float(j) + 0.08) / 11.0
		var b := PI * (float(j) + 0.92) / 11.0
		var pts: Array = []
		for q in [[a, r + 0.4], [b, r + 0.4], [b, r + 3.2], [a, r + 3.2]]:
			pts.append(_op(wand, mid + cos(q[0]) * q[1], y1 + sin(q[0]) * q[1]))
		p.vlak(pts, STEEN_LL if j % 2 == 0 else STEEN_L)
	for kant in [-1.0, 1.0]:
		var y := y0
		var n := 0
		while y < y1 - 0.5:
			var b0: float = mid + kant * (r + 1.8) - 1.4
			_rechthoek(p, wand, b0, b0 + 2.8, y + 0.3, minf(y1, y + 3.7), STEEN_LL if n % 2 == 0 else STEEN_L)
			y += 4.0
			n += 1
	_boog(p, wand, mid, r, y0, y1, NIS)
	_boog(p, wand, mid + (1.2 if wand == "z" else -1.2), r - 1.4, y0, y1 - 0.6, NIS_D)

## A painted suitcase on a shelf.
static func _plankkoffer(p: VloerPenseel, wand: String, a: float, y: float, b: float, h: float, s: int) -> void:
	var kl: Array = KOFFERS[posmod(s, KOFFERS.size())]
	var donker := 0.10 if wand == "x" else 0.2
	_rechthoek(p, wand, a, a + b, y, y + h, (kl[0] as Color).darkened(donker))
	_rechthoek(p, wand, a, a + b, y + h - 0.9, y + h, (kl[0] as Color).darkened(donker - 0.08))
	for q in [0.2, 0.68]:
		_rechthoek(p, wand, a + b * q, a + b * q + 1.2, y, y + h, (kl[1] as Color).darkened(donker * 0.5))

static func schilder(p: VloerPenseel, r) -> void:
	_stenen(p, "z", float(r.w), float(r.wand))
	_stenen(p, "x", float(r.d), float(r.wand))
	# the vaults: one behind the lift (it runs up out of the room as its shaft), one
	# over the pile, one at the far left with shelves in it
	_rechthoek(p, "z", 22.5, 47.5, 3.0, 54.0, NIS)
	_rechthoek(p, "z", 24.5, 45.5, 3.0, 54.0, NIS_D)
	_gewelf(p, "z", 90.0, 11.0, 3.0, 32.0)
	_gewelf(p, "x", 80.0, 9.5, 3.0, 30.0)
	for i in 3:
		var y := 9.0 + i * 9.5
		_rechthoek(p, "x", 71.0, 89.0, y - 1.2, y, ArtDecor.HOUT_D)
		_plankkoffer(p, "x", 72.0 + i, y, 8.0, 5.0 + i % 2, i + 2)
		_plankkoffer(p, "x", 81.5 - i, y, 7.0, 6.5 - i % 2, i + 5)
	# a board full of forgotten tags
	_tagbord(p)
	# the two hatches of the luggage belt, with rubber flaps
	for z0 in [BAND_Z0, BAND_Z1 - BAND_B]:
		p.op_zijwand(z0 - 1.5, z0 + BAND_B + 1.5, 0.0, 20.5, STAAL_D)
		p.op_zijwand(z0 - 0.5, z0 + BAND_B + 0.5, 0.0, 19.5, STAAL_L)
		p.op_zijwand(z0 + 0.4, z0 + BAND_B - 0.4, 0.0, 18.4, Color("#2E2735"))
	# the rubber, one flat U at the height of the skirt
	var y6 := BAND_Y
	var binnen := BAND_X - BAND_B
	p.vlak([Vector3(0, 0, BAND_Z0), Vector3(BAND_X, 0, BAND_Z0), Vector3(BAND_X, 0, BAND_Z1), Vector3(0, 0, BAND_Z1)], NIS_D)
	p.vlak([Vector3(0, y6, BAND_Z0), Vector3(BAND_X + 1, y6, BAND_Z0), Vector3(BAND_X + 1, y6, BAND_Z1 + 1), Vector3(0, y6, BAND_Z1 + 1)], STAAL_L)
	p.vlak([Vector3(0, y6, BAND_Z0 + 1), Vector3(BAND_X - 0.5, y6, BAND_Z0 + 1), Vector3(BAND_X - 0.5, y6, BAND_Z1 - 0.5), Vector3(0, y6, BAND_Z1 - 0.5)], RUBBER)
	# the island in the middle: brass, with a stripe
	p.vlak([Vector3(0, y6, BAND_Z0 + BAND_B), Vector3(binnen, y6, BAND_Z0 + BAND_B), Vector3(binnen, y6, BAND_Z1 - BAND_B), Vector3(0, y6, BAND_Z1 - BAND_B)], MESSING_D)
	p.vlak([Vector3(0, y6 + 0.8, BAND_Z0 + BAND_B + 1), Vector3(binnen - 1, y6 + 0.8, BAND_Z0 + BAND_B + 1), Vector3(binnen - 1, y6 + 0.8, BAND_Z1 - BAND_B - 1), Vector3(0, y6 + 0.8, BAND_Z1 - BAND_B - 1)], MESSING)
	# flagstones here and there, a runner of light in front of the lift
	for q in [[52, 30, 10, 7], [30, 60, 8, 9], [72, 66, 9, 7], [42, 82, 9, 6], [78, 24, 7, 8], [24, 36, 7, 6]]:
		p.op_vloer(q[0], q[0] + q[2], q[1], q[1] + q[3], Color(1.0, 0.94, 0.82, 0.22))
	p.verloop([Vector3(23, 0, 20), Vector3(47, 0, 20), Vector3(56, 0, 46), Vector3(14 + 6, 0, 46)],
		[Color(LICHT, 0.42), Color(LICHT, 0.42), Color(LICHT, 0.0), Color(LICHT, 0.0)])
	# the front edges: the floor is a slab of bricks in the rock
	var w := float(r.w)
	var d := float(r.d)
	p.vlak([Vector3(0, 0, d), Vector3(w, 0, d), Vector3(w, -7, d), Vector3(0, -7, d)], STEEN_D.darkened(0.25))
	p.vlak([Vector3(w, 0, 0), Vector3(w, 0, d), Vector3(w, -7, d), Vector3(w, -7, 0)], STEEN_D)
	for i in 26:
		if i * 4.0 < d:
			p.vlak([Vector3(w, -0.8, i * 4.0 + 0.4), Vector3(w, -0.8, minf(d, i * 4.0 + 3.6)), Vector3(w, -6.0, minf(d, i * 4.0 + 3.6)), Vector3(w, -6.0, i * 4.0 + 0.4)], STEEN if i % 3 else STEEN_L)
		p.vlak([Vector3(i * 4.0 + 0.4, -0.8, d), Vector3(i * 4.0 + 3.6, -0.8, d), Vector3(i * 4.0 + 3.6, -6.0, d), Vector3(i * 4.0 + 0.4, -6.0, d)], STEEN_D.darkened(0.1 if i % 3 else 0.02))
	# ... with stones and a fossil in the rock under it
	for q in [[40.0, 16.0, 4.6, ROTS_LL], [18.0, 20.0, 5.6, ROTS_L], [66.0, 24.0, 3.8, ROTS_L]]:
		p.rond(Vector3(q[0], -q[1], d), q[2], q[3], "z", 7)
	for q in [[60.0, 17.0, 5.4, ROTS_LL], [36.0, 23.0, 4.4, ROTS_L], [12.0, 16.0, 5.0, ROTS_LL]]:
		p.rond(Vector3(w, -q[1], q[0]), q[2], q[3], "x", 7)
	_rots(p, r)

## Bricks: not every one, but enough to see that it is a brick wall.
static func _stenen(p: VloerPenseel, wand: String, lang: float, hoog: float) -> void:
	var licht := STEEN_L if wand == "z" else STEEN_LL
	var donker := STEEN_D if wand == "z" else STEEN
	var y := 3.4
	var rij := 0
	while y < hoog - 3.0:
		var a := -4.0 if rij % 2 == 1 else 0.0
		var kol := 0
		while a < lang:
			var toeval := posmod(rij * 7 + kol * 13 + (rij * kol) % 5, 6)
			if toeval < 4:
				_rechthoek(p, wand, clampf(a + 0.4, 0.0, lang), clampf(a + 7.6, 0.0, lang), y, y + 3.4,
					licht if toeval < 2 else (donker if toeval == 2 else STEEN.lerp(licht, 0.5)))
			a += 8.0
			kol += 1
		y += 4.0
		rij += 1
	# a darker foot and a glow of the lamps higher up
	_rechthoek(p, wand, 0.0, lang, 3.0, 14.0, Color(NIS_D, 0.34), Color(NIS_D, 0.0))
	_rechthoek(p, wand, 0.0, lang, hoog - 5.0, hoog, STEEN_D.darkened(0.12))
	var b := 0.0
	while b < lang:
		_rechthoek(p, wand, b + 0.3, minf(lang, b + 3.7), hoog - 4.6, hoog - 0.6, STEEN_LL if int(b / 4.0) % 2 == 0 else STEEN_L)
		b += 4.0

## The board over the belt, between the two hatches: labels on hooks.  One of them
## flutters (`achter`).
static func _tagbord(p: VloerPenseel) -> void:
	p.op_zijwand(18.6, 31.4, 25.0, 43.0, ArtDecor.HOUT_D)
	p.op_zijwand(19.4, 30.6, 25.8, 42.2, ArtDecor.HOUT)
	for i in 6:
		if i == 4:
			continue
		var a := 20.4 + (i % 3) * 3.5
		var y := 26.8 + (i / 3) * 7.8
		p.op_zijwand(a, a + 2.4, y, y + 5.0, KOFFERS[(i * 3 + 1) % 7][0])
		p.op_zijwand(a + 0.9, a + 1.5, y + 5.0, y + 6.4, TAG)
		p.op_zijwand(a + 0.4, a + 2.0, y + 1.0, y + 2.6, TAG)

## What lies over the walls: rock in layers, the shaft with its light, a dinosaur,
## a chest, gems and roots.  It is painted on the planes of the two walls, higher
## than they are.
static func _rots(p: VloerPenseel, r) -> void:
	var h := float(r.wand) + 1.0
	for laag in [[74.0, 92.0, ROTS_L], [118.0, 134.0, ROTS]]:
		for wand in ["z", "x"]:
			var lang: float = float(r.w) + 30.0 if wand == "z" else float(r.d) + 30.0
			var bult := 0.0
			while bult < lang:
				var tot := minf(lang, bult + 22.0)
				var d0 := 4.0 * sin(bult * 0.19 + laag[0])
				var d1 := 4.0 * sin(tot * 0.19 + laag[0])
				p.vlak([_op(wand, bult, laag[0] + d0), _op(wand, tot, laag[0] + d1),
					_op(wand, tot, laag[1] + d1 * 0.5), _op(wand, bult, laag[1] + d0 * 0.5)], Color(laag[2], 0.75))
				bult = tot
	# the shaft of the lift, up to the light
	p.op_achterwand(22.5, 47.5, h - 1.0, 150.0, Color("#2E2333"))
	p.op_achterwand(24.5, 45.5, h - 1.0, 100.0, Color("#4A3850"), Color("#C98F5E"))
	p.op_achterwand(24.5, 45.5, 100.0, 150.0, Color("#C98F5E"), LICHT)
	for y in range(62, 146, 12):
		p.op_achterwand(22.5, 47.5, y, y + 1.6, Color(MESSING_D, 0.8))
	p.op_achterwand(23.5, 24.8, h - 1.0, 150.0, STAAL_D)
	p.op_achterwand(45.2, 46.5, h - 1.0, 150.0, STAAL_D)
	_dino(p)
	_schatkist(p)
	# stones and gems
	for q in [["z", 58.0, 64.0, 3.2, ROTS_LL], ["z", 100.0, 63.0, 4.0, ROTS_LL], ["z", 6.0, 66.0, 3.6, ROTS_L],
			["x", 20.0, 66.0, 4.2, ROTS_LL], ["x", 84.0, 62.0, 3.4, ROTS_L], ["x", 6.0, 84.0, 3.0, ROTS_LL],
			["z", 14.0, 96.0, 4.4, ROTS_LL], ["x", 66.0, 104.0, 5.0, ROTS_L]]:
		p.rond(_op(q[0], q[1], q[2]), q[3], q[4], q[0], 7)
	for q in [["z", 72.0, 104.0, KOFFERS[1][0]], ["x", 14.0, 78.0, KOFFERS[5][0]], ["z", 12.0, 78.0, KOFFERS[4][0]],
			["x", 78.0, 78.0, KOFFERS[3][0]]]:
		var m := _op(q[0], q[1], q[2])
		var opzij := Vector3(2.6, 0, 0) if q[0] == "z" else Vector3(0, 0, 2.6)
		p.vlak([m + Vector3(0, 4.4, 0), m + opzij, m + Vector3(0, -3.2, 0), m - opzij], q[3])
		p.vlak([m + Vector3(0, 4.4, 0), m + opzij * 0.2, m - opzij], (q[3] as Color).lightened(0.4))
	# roots hang down from where the garden must be
	for q in [["x", 34.0, 120.0], ["x", 38.0, 112.0], ["z", 64.0, 118.0], ["x", 58.0, 116.0]]:
		p.vlak([_op(q[0], q[1] - 1.6, q[2] + 46.0), _op(q[0], q[1] + 1.6, q[2] + 46.0), _op(q[0], q[1] + 0.8, q[2] - 8.0)], Color("#8A6550"))
	# the mole's tunnel, over the belt (the mole itself lives in `achter`)
	p.rond(Vector3(0, 73.0, 40.0), 9.5, ROTS_D, "x")
	p.op_zijwand(39.0, 60.0, 64.0, 80.0, ROTS_D)
	p.rond(Vector3(0, 72.0, 60.0), 8.0, ROTS_D, "x")

## Bones in the rock over the laundry door: a long neck, ribs, a tail and a smile.
static func _dino(p: VloerPenseel) -> void:
	var nek: Array = []
	for i in 13:
		var t := float(i) / 12.0
		nek.append(Vector2(58.0 + t * 44.0, 84.0 + 8.0 * sin(t * PI * 1.05) - t * 4.0))
	for i in nek.size():
		p.rond(Vector3(nek[i].x, nek[i].y, 0), 1.9 - absf(float(i) - 5.0) * 0.1, BOT if i % 2 == 0 else BOT_D, "z", 8)
	for i in range(3, 9):
		var o: Vector2 = nek[i]
		var l := 11.0 - absf(float(i) - 5.5) * 1.7
		p.vlak([Vector3(o.x - 0.7, o.y - 1.0, 0), Vector3(o.x + 0.7, o.y - 1.0, 0),
			Vector3(o.x + 2.4, o.y - l * 0.6, 0), Vector3(o.x + 0.8, o.y - l, 0), Vector3(o.x + 1.2, o.y - l * 0.6, 0)], BOT)
	# legs
	for x in [68.0, 86.0]:
		p.op_achterwand(x, x + 2.0, 69.0, 82.0, BOT_D)
		p.op_achterwand(x - 0.6, x + 4.6, 67.6, 70.0, BOT)
	# the skull: an eye, a jaw full of teeth
	p.vlak([Vector3(48.5, 80, 0), Vector3(59.5, 80, 0), Vector3(60.5, 87, 0), Vector3(56, 90.5, 0), Vector3(49, 85, 0)], BOT)
	p.vlak([Vector3(49.5, 76.2, 0), Vector3(58.5, 77.4, 0), Vector3(59.5, 79.6, 0), Vector3(50, 78.6, 0)], BOT_D)
	p.rond(Vector3(56.2, 86.2, 0), 1.7, ROTS_D, "z", 8)
	for i in 4:
		var x := 50.0 + i * 2.2
		p.vlak([Vector3(x, 80.2, 0), Vector3(x + 1.6, 80.2, 0), Vector3(x + 0.8, 78.2, 0)], TAG)

## A chest somebody buried, its lid ajar.
static func _schatkist(p: VloerPenseel) -> void:
	p.op_zijwand(72.0, 88.0, 66.0, 73.0, KOFFERS[7][1])
	p.op_zijwand(72.0, 88.0, 72.0, 73.6, MESSING)
	p.vlak([Vector3(0, 74.6, 72), Vector3(0, 74.6, 88), Vector3(0, 80.5, 86), Vector3(0, 80.5, 74)], KOFFERS[7][0])
	p.op_zijwand(79.0, 81.4, 69.0, 73.6, MESSING)
	for q in [[74.0, 74.6], [77.6, 75.2], [82.6, 74.8], [86.0, 74.4]]:
		p.rond(Vector3(0, q[1], q[0]), 1.4, MESSING, "x", 8)

# ------------------------------------------------------------ wat er beweegt

## The point on the belt after `s` voxels, and how far the walk through the hatches
## is.  A thing is inside the wall before 0 and after `_weg()`.
static func _weg() -> float:
	return 2.0 * (BAND_X - BAND_B * 0.5) + (BAND_Z1 - BAND_Z0 - BAND_B)

static func _op_band(s: float) -> Vector3:
	var mx := BAND_X - BAND_B * 0.5
	var za := BAND_Z0 + BAND_B * 0.5
	var zb := BAND_Z1 - BAND_B * 0.5
	if s < mx:
		return Vector3(s, BAND_Y, za)
	if s < mx + zb - za:
		return Vector3(mx, BAND_Y, za + s - mx)
	return Vector3(mx - (s - mx - (zb - za)), BAND_Y, zb)

const _KETTING := [0, 1, 4, 2, 3, 5]

static func achter(laag: AchterLaag, _r, t: float) -> void:
	# --- the belt: grooves that move along, and what rides on it
	var loop := t * 6.0
	var lang := _weg()
	for i in 9:
		var s := fposmod(loop + i * lang / 9.0, lang)
		var c := _op_band(s)
		var h := BAND_B * 0.5 - 1.0
		if s < BAND_X - BAND_B * 0.5 or s > lang - (BAND_X - BAND_B * 0.5):
			laag.lijn(c + Vector3(0, 0, -h), c + Vector3(0, 0, h), RUBBER_L, 1.4)
		else:
			laag.lijn(c + Vector3(-h, 0, 0), c + Vector3(h, 0, 0), RUBBER_L, 1.4)
	# one thing every 27 voxels; the row is longer than the belt, so most of it is
	# behind the wall
	var rij := 27.0 * _KETTING.size()
	var op_weg: Array = []
	for i in _KETTING.size():
		var s := fposmod(loop + 13.0 + i * 27.0, rij)
		if s > 5.5 and s < lang - 5.5:
			op_weg.append([_op_band(s), int(_KETTING[i]), s])
	op_weg.sort_custom(func(a, b) -> bool: return a[0].x + a[0].z < b[0].x + b[0].z)
	for q in op_weg:
		laag.model("kelder_koffer", q[0], {"k": q[1]})
	# the rubber flaps over what comes out and goes in
	for z0 in [BAND_Z0, BAND_Z1 - BAND_B]:
		for j in 4:
			var w := 0.6 * sin(t * 3.0 + j * 1.3 + z0)
			var z: float = z0 + 0.6 + j * (BAND_B - 1.2) / 4.0
			var br := (BAND_B - 1.2) / 4.0 - 0.3
			laag.vlak([Vector3(0, 18.2, z), Vector3(0, 18.2, z + br), Vector3(w + 0.4, 11.5, z + br), Vector3(w + 0.4, 11.5, z)],
				STAAL if j % 2 == 0 else STAAL_D)
	# --- the cable of the lift, a counterweight that goes up and down along it
	laag.lijn(Vector3(35, 50, 0), Vector3(35, 150, 0), STAAL_L, 1.2)
	var g := 84.0 + 20.0 * sin(t * 0.35)
	laag.lijn(Vector3(41, g, 0), Vector3(41, 150, 0), STAAL, 0.9)
	laag.vlak([Vector3(39, g - 9, 0), Vector3(43, g - 9, 0), Vector3(43, g, 0), Vector3(39, g, 0)], MESSING_D)
	# --- a label on the board that flutters
	var f := 0.9 * sin(t * 2.6) + 0.5 * sin(t * 6.1)
	laag.vlak([Vector3(0, 39.6, 23.9), Vector3(0, 39.6, 26.3), Vector3(0.6, 34.6, 26.3 + f), Vector3(0.6, 34.6, 23.9 + f)], KOFFERS[2][0])
	laag.lijn(Vector3(0, 41.0, 25.1), Vector3(0, 39.6, 25.1), TAG, 0.8)
	# --- two lamps that swing, each with its glow
	_lamp(laag, Vector3(0, 49, 49), "x", 0.10 * sin(t * 1.3))
	_lamp(laag, Vector3(69, 49, 0), "z", 0.10 * sin(t * 1.1 + 1.0))
	# --- the mole: he looks out of his tunnel, his lamp first
	_mol(laag, t)
	# --- a gem that catches the light
	var gl := maxf(0.0, sin(t * 1.7))
	if gl > 0.0:
		laag.blokje(Vector3(72, 106, 0), 1.6 * gl, Color(1, 1, 1, 0.9))
		laag.blokje(Vector3(0, 76, 76), 1.4 * maxf(0.0, sin(t * 1.7 + 2.0)), Color(1, 1, 0.8, 0.9))

static func _lamp(laag: AchterLaag, op: Vector3, wand: String, hoek: float) -> void:
	var l := 9.0
	var opzij := Vector3(1, 0, 0) if wand == "z" else Vector3(0, 0, 1)
	var af := opzij * (sin(hoek) * l) + Vector3(0, -cos(hoek) * l, 0)
	var k := op + af
	laag.vlak([k + opzij * -2.0, k + opzij * 2.0, k + opzij * (13.0 + hoek * 60.0) + Vector3(0, -30, 0),
		k + opzij * (-13.0 + hoek * 60.0) + Vector3(0, -30, 0)], Color(LICHT, 0.16))
	laag.lijn(op, k, RUBBER, 1.2)
	laag.vlak([k + opzij * -3.4 + Vector3(0, -3, 0), k + opzij * 3.4 + Vector3(0, -3, 0), k + opzij * 1.4 + Vector3(0, 0.6, 0),
		k + opzij * -1.4 + Vector3(0, 0.6, 0)], KOFFERS[1][1])
	laag.blokje(k + Vector3(0, -4.0, 0), 2.6, LICHT)

static func _mol(laag: AchterLaag, t: float) -> void:
	# out for five seconds, in for four; at t = 0 he is out
	var c := fposmod(t, 9.0)
	var uit := 1.0
	if c > 5.0:
		uit = clampf(1.0 - (c - 5.0) * 2.5, 0.0, 1.0) if c < 8.0 else clampf((c - 8.0) * 2.0, 0.0, 1.0)
	if uit <= 0.02:
		return
	var z := 52.0 - 11.0 * uit
	var b := 0.4 * sin(t * 4.0)
	var vacht := Color("#7A6A78")
	laag.vlak([Vector3(0, 67, z + 7), Vector3(0, 67, z - 4), Vector3(0, 72 + b, z - 6), Vector3(0, 76.5 + b, z - 4),
		Vector3(0, 78 + b, z), Vector3(0, 77 + b, z + 5), Vector3(0, 72, z + 9)], vacht)
	# his nose, his eyes shut to slits, a paw on the edge
	laag.blokje(Vector3(0, 72.4 + b, z - 6.4), 2.2, KOFFERS[5][0])
	laag.lijn(Vector3(0, 74.4 + b, z - 2.6), Vector3(0, 74.4 + b, z - 0.8), Color("#2E2333"), 1.2)
	laag.vlak([Vector3(0, 66.5, z - 4), Vector3(0, 66.5, z), Vector3(0, 69, z), Vector3(0, 69, z - 4)], KOFFERS[5][0].darkened(0.1))
	# a miner's helmet, and the light in front of him
	laag.vlak([Vector3(0, 77 + b, z - 4.4), Vector3(0, 77 + b, z + 4.4), Vector3(0, 81 + b, z + 2.4), Vector3(0, 81 + b, z - 2.4)], MESSING)
	laag.vlak([Vector3(0, 79 + b, z - 4.4), Vector3(0, 84 + b, z - 19), Vector3(0, 68 + b, z - 19)], Color(LICHT, 0.22))
	laag.blokje(Vector3(0, 79 + b, z - 4.2), 2.0, LICHT)

# ------------------------------------------------------------------ personeel

## The porter takes the suitcases off the belt; his sack truck stands beside him.
static func personeel() -> Array:
	return [{"id": "p_sjouwer", "kamer": ID, "kind": "varken", "vacht": "varken_grijs", "pak": "sjouwer",
		"x": 33, "z": 46, "kijk": -1, "doet": ["snuif", "kijk", "tril"], "spel": ["koffertoren"],
		"prop": [{"n": "kelder_steekwagen", "dx": -5, "dz": 23}]}]

static func pakken() -> Dictionary:
	return {"sjouwer": [["jas", {"kl": Color("#F3E6D2"), "bies": ArtPersoneel.ROOD}], ["schort", {"kl": ArtPersoneel.LEER}],
		["pet", {"kl": Color("#7C8A5C"), "klep": Color("#5C6844"), "knop": Color("#A4B07E")}]]}

static func vachten() -> Dictionary:
	return {"varken_grijs": {"b": Color("#C9B2BA"), "d": Color("#A68E9A"), "e": Color("#E58E9C"), "l": Color("#EADDE1")}}

static func sfeer() -> String:
	return "warm"
