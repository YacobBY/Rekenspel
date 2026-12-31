class_name KamerBadhuis
extends RefCounted
## Badhuis 🛁 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## The bath house under the hotel: dusk-teal steam all round, two tiled walls that
## end in arches with star windows, beams of light through the steam, and a large
## round tub in which a pig has his bath between the rubber ducks.  Against the
## back wall stands the wall that is not finished yet: `games/mozaiek`.
##
## The water of the tub, the ducks and the falling water live in `achter`, under
## every model: the tub's rim (a hollow ring) and the basin are drawn over them.

const ID := "badhuis"
const NAMEN: Array[String] = ["badhuis_mozaiek", "badhuis_kuip", "badhuis_eend", "badhuis_schuim",
	"badhuis_ketel", "badhuis_bekken", "badhuis_vissenkop", "badhuis_lamp", "badhuis_bank",
	"badhuis_emmers", "badhuis_krat"]

# ------------------------------------------------------------------ de kleuren

const TEGEL := [Color("#2F9AA0"), Color("#46ABAC"), Color("#64BDB8"), Color("#3AA3B4"), Color("#7CCBC0")]
const VOEG := Color("#CFEDE4")
const KORAAL := Color("#F2856B")
const ROOM := Color("#FFF1DC")
const KOPER := Color("#DD8F5E")
const KOPER_D := Color("#B96E45")
const KOPER_L := Color("#F3BC92")
const STEEN := Color("#F4E6D4")
const STEEN_D := Color("#DCC6AE")
const WATER := Color("#58C7D6")
const WATER_D := Color("#3AAFC3")
const WATER_L := Color("#A9EAF0")
const EEND := Color("#FFD23F")
const SNAVEL := Color("#F58A3C")
const OOG := Color("#4B3A36")
const GLOED := Color("#FFD98A")

## The tub: its middle, its water line and the inner radius of its ring.
const KUIP := Vector2(40, 60)
const PEIL := 11.0
const KUIP_R := 20.4
## Where the water falls out of the wall into the basin (z along the left wall).
const STRAAL_Z := 76.0

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Badhuis", "icoon": "🛁", "w": 104, "d": 94,
		"wand": 52, "vloer": "tegel", "loop": 1.5, "etage": -1,
		"kern": [-76, 80],
		"deuren": [{"naar": "kelder", "wand": "z", "at": 56, "breed": 12}],
		"kleuren": {"vloer": [Color("#9FDACF"), Color("#8CCDC2")],
			"wand": [Color("#E8A586"), Color("#E8A586"), Color("#F2BC9E"), Color("#F2BC9E")],
			"top": Color("#FFF1DC"), "plint": Color("#1F6E78"),
			"lucht": [Color("#12404E"), Color("#2E8488")]},
		"schilder": Callable(KamerBadhuis, "schilder"),
		"achter": Callable(KamerBadhuis, "achter"),
		"leven": [
			{"soort": "stoom", "x": KUIP.x - 6, "z": KUIP.y - 4, "y": 14, "elke": 5},
			{"soort": "stoom", "x": KUIP.x + 8, "z": KUIP.y + 6, "y": 14, "elke": 7},
			{"soort": "stoom", "x": 10, "z": 28, "y": 46, "elke": 8},
			{"soort": "bubbel", "x": KUIP.x, "z": KUIP.y + 8, "y": 14, "elke": 16},
			{"soort": "vonk", "x": 20, "z": 28, "y": 4, "elke": 40}],
		# the wall of the game; the tub, a round thing in four strips, and its steps;
		# the boiler; the basin with the buckets; the bench
		"mijd": [{"x0": 14, "x1": 44, "z0": 0, "z1": 16},
			{"x0": 35, "x1": 45, "z0": 36, "z1": 84},
			{"x0": 27, "x1": 53, "z0": 41, "z1": 79},
			{"x0": 20, "x1": 60, "z0": 47, "z1": 73},
			{"x0": 17, "x1": 63, "z0": 52, "z1": 68},
			{"x0": 63, "x1": 70, "z0": 53, "z1": 66},
			{"x0": 0, "x1": 20, "z0": 18, "z1": 38},
			{"x0": 0, "x1": 16, "z0": 46, "z1": 74},
			{"x0": 91, "x1": 103, "z0": 25, "z1": 48}],
		"decor": [
			{"n": "badhuis_mozaiek", "x": 30, "z": 5},
			{"n": "badhuis_kuip", "x": KUIP.x, "z": KUIP.y},
			{"n": "badhuis_ketel", "x": 10, "z": 28},
			{"n": "badhuis_bekken", "x": 1, "z": STRAAL_Z},
			{"n": "badhuis_vissenkop", "x": 0, "z": STRAAL_Z, "y": 27, "ver": true},
			{"n": "badhuis_bank", "x": 97, "z": 34},
			{"n": "badhuis_emmers", "x": 21, "z": 84}]}

static func tabel() -> Dictionary:
	return {"badhuis_mozaiek": Callable(KamerBadhuis, "mozaiek"),
		"badhuis_kuip": Callable(KamerBadhuis, "kuip"),
		"badhuis_eend": Callable(KamerBadhuis, "eend"),
		"badhuis_schuim": Callable(KamerBadhuis, "schuim"),
		"badhuis_ketel": Callable(KamerBadhuis, "ketel"),
		"badhuis_bekken": Callable(KamerBadhuis, "bekken"),
		"badhuis_vissenkop": Callable(KamerBadhuis, "vissenkop"),
		"badhuis_lamp": Callable(KamerBadhuis, "lamp"),
		"badhuis_bank": Callable(KamerBadhuis, "bank"),
		"badhuis_emmers": Callable(KamerBadhuis, "emmers"),
		"badhuis_krat": Callable(KamerBadhuis, "krat")}

# ----------------------------------------------------------------- de modellen

## A fixed "random" 0..1 for a tile: the same wall every time.
static func ruis(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)

## The unfinished wall between two pillars, a mosaic fish in it: rows of small
## tiles from the floor up, bare plaster with pencil lines above them, and the
## crate with the tiles that still have to go on.  The game hangs on it.
static func mozaiek(_p := {}) -> Array:
	var v: Array = []
	for px in [-15, 11]:
		ArtVorm.bx(v, px, 3, 0, 4, 27, 2, STEEN)
		ArtVorm.bx(v, px + 2, 3, -2, 2, 27, 2, STEEN)
		ArtVorm.bx(v, px - 1, 0, -3, 6, 3, 6, STEEN_D)
		ArtVorm.bx(v, px - 1, 30, -3, 6, 2, 6, KORAAL)
	ArtVorm.bx(v, -16, 32, -3, 32, 3, 6, STEEN)
	ArtVorm.verf(v, -16, 15, 33, 33, 2, 2, KORAAL)
	for x in range(-11, 11):
		for y in range(0, 32):
			ArtVorm.bx(v, x, y, 0, 1, 1, 1, _paneelkleur(x, y))
	# the crate in front of it
	var k0 := v.size()
	ArtVorm.bx(v, 3, 0, 4, 11, 6, 7, ArtDecor.HOUT)
	for i in range(k0, v.size()):
		if int(v[i]["y"]) in [2, 5]:
			v[i]["k"] = ArtDecor.HOUT_D
	var kl := [TEGEL[1], KORAAL, TEGEL[4], EEND, TEGEL[0], ROOM]
	for i in 6:
		ArtVorm.bx(v, 4 + (i % 3) * 3, 6, 5 + int(i / 3.0) * 3, 3, 1 + (i * 5) % 3, 2, kl[i])
	return v

static func _paneelkleur(x: int, y: int) -> Color:
	var klaar: int = 23 + [0, 0, 4, 4, 0, -4, -4, 0, 0, 4, 4][int((x + 11) / 2.0)]
	if y >= klaar:
		return Color("#E5CDB0") if (x + 11) % 4 == 0 or y % 4 == 3 else Color("#FBEEDC")
	var fx := float(x) - 0.5
	var fy := float(y) - 13.0
	if pow((fx - 1.0) / 6.6, 2.0) + pow(fy / 4.8, 2.0) <= 1.0:
		if Vector2(fx - 4.5, fy - 1.5).length() < 0.9:
			return OOG
		if Vector2(fx - 4.5, fy - 1.5).length() < 1.9:
			return Color.WHITE
		if absf(fx + 1.5) < 1.1:
			return Color("#FFF7EC")
		return KORAAL if (x + y) % 3 != 0 else Color("#F79B7E")
	if fx < -5.0 and fx > -10.0 and absf(fy) < (-fx - 4.0) * 1.05:
		return Color("#E8735A")
	if absf(fx - 0.5) < 2.4 and fy > 4.0 and fy < 6.6:
		return Color("#E8735A")
	if y < 3:
		return Color("#F2D79A") if (x + y) % 2 == 0 else Color("#E8C67F")
	return TEGEL[int(ruis(x, y) * 5.0)]

## The large tub: staves with two copper hoops round a hollow — the water in it is
## `achter`'s.  Only what the camera sees of the ring is there.
static func kuip(_p := {}) -> Array:
	var v: Array = []
	for x in range(-24, 25):
		for z in range(-24, 25):
			var q := sqrt(float(x * x + z * z))
			if q > 23.6 or q <= 20.6:
				continue
			var duig := int(floor((atan2(float(z), float(x)) + PI) * 5.73))
			var hout: Color = [ArtDecor.HOUT, ArtDecor.HOUT_L, ArtDecor.HOUT_D][duig % 3]
			var voor: bool = x + z > 2 and q > 21.9
			var y0 := 0 if voor else 9
			for y in range(y0, 13):
				var k := hout
				if voor and q > 22.4 and y in [3, 4, 9]:
					k = KOPER if (x + z) % 5 != 0 else KOPER_L
				if y == 12:
					k = ArtDecor.HOUT_L.lightened(0.18)
				v.append({"x": x, "y": y, "z": z, "k": k})
	# two steps up to it on the right
	_trede(v, 24, 3, 8, ArtDecor.HOUT_D)
	_trede(v, 27, 4, 4, ArtDecor.HOUT)
	return v

## One step, hollow: its top and the two sides the camera sees.
static func _trede(v: Array, x0: int, b: int, h: int, kl: Color) -> void:
	for x in range(x0, x0 + b):
		for z in range(-7, 6):
			for y in h:
				if y == h - 1 or z == 5 or x == x0 + b - 1:
					v.append({"x": x, "y": y, "z": z, "k": ArtDecor.HOUT_L if y == h - 1 else kl})

## A rubber duck, swimming along x.
static func eend(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.ell(v, 0, 2.6, 0, 5.0, 3.0, 3.6, EEND, {"e": 2.4, "ymin": 0})
	ArtVorm.bx(v, -6, 4, -1, 2, 2, 3, EEND)
	ArtVorm.ell(v, 2.5, 7.4, 0, 3.0, 3.0, 2.8, EEND, {"e": 2.3})
	ArtVorm.bx(v, 5, 6, -1, 3, 1, 3, SNAVEL)
	ArtVorm.verf(v, 3, 4, 8, 8, 2, 4, OOG)
	ArtVorm.verf(v, 5, 6, 8, 8, -2, -1, OOG)
	ArtVorm.verf(v, -3, 1, 3, 3, 3, 4, Color("#F2B92E"))
	return v

## A bath's worth of foam, in front of and beside whoever sits in it.
static func schuim(_p := {}) -> Array:
	var v: Array = []
	var w := Color("#FFFFFF")
	var b := Color("#E4F5FA")
	for q in [[-8, 7, 2.6, w], [-4, 8, 3.2, b], [1, 8, 3.6, w], [6, 7, 3.0, b], [10, 4, 3.0, w],
			[12, -1, 2.6, b], [11, -6, 2.0, w], [-7, 4, 2.0, b]]:
		ArtVorm.ell(v, q[0], 0, q[1], q[2], float(q[2]) * 0.95, q[2], q[3], {"e": 2.2, "ymin": -1})
	return v

## The copper boiler on its little brick oven, the fire behind its door, a pipe up.
static func ketel(_p := {}) -> Array:
	var v: Array = []
	for x in range(-8, 9):
		for z in range(-8, 9):
			var rand: bool = x > 6 or z > 6
			for y in range(0, 7):
				if rand or y == 6:
					var steen: bool = (y % 3 == 2) or ((x + z + (3 if y > 2 else 0)) % 6 == 0)
					v.append({"x": x, "y": y, "z": z, "k": Color("#C98A6E") if steen else Color("#B06F57")})
			var q := sqrt(float(x * x + z * z))
			if q <= 7.4 and (q > 5.9 and x + z > -5):
				for y in range(7, 24):
					var k := KOPER
					if y in [9, 21]:
						k = KOPER_D
					elif q > 6.4 and (x - z) in [-2, -1]:
						k = KOPER_L
					v.append({"x": x, "y": y, "z": z, "k": k})
	ArtVorm.ell(v, 0, 24, 0, 7.4, 4.6, 7.4, KOPER, {"e": 2.4, "ymin": 24})
	ArtVorm.bx(v, -2, 28, -2, 4, 16, 4, KOPER_D)
	ArtVorm.bx(v, -3, 34, -3, 6, 2, 6, KOPER_L)
	ArtVorm.bx(v, -3, 44, -3, 6, 2, 6, KOPER_D)
	# the fire door, toward the room
	ArtVorm.verf(v, 8, 8, 1, 5, -4, 4, OOG)
	ArtVorm.verf(v, 8, 8, 1, 3, -3, 3, Color("#FF9A3D"))
	ArtVorm.verf(v, 8, 8, 1, 2, -1, 1, Color("#FFE27A"))
	# the gauge, standing out from the copper
	ArtVorm.bx(v, 7, 12, -3, 2, 6, 6, KOPER_D)
	ArtVorm.bx(v, 9, 13, -2, 1, 4, 4, Color("#FFFDF6"))
	ArtVorm.verf(v, 9, 9, 14, 16, 0, 0, Color("#E0625A"))
	return v

## The half-round basin against the left wall, full to its rim.
static func bekken(_p := {}) -> Array:
	var v: Array = []
	for x in range(0, 13):
		for z in range(-10, 11):
			var q := sqrt(float(x * x) + float(z * z) * 1.3)
			if q > 11.6:
				continue
			if q > 9.6:
				for y in range(0, 10):
					var k := STEEN if y > 7 else (KORAAL if y == 5 and (z + x) % 2 == 0 else STEEN_D)
					v.append({"x": x, "y": y, "z": z, "k": k})
			else:
				v.append({"x": x, "y": 7, "z": z, "k": WATER_L if (x + z * 2) % 5 == 0 else WATER})
	return v

## The gold fish on the wall that spits the water.
static func vissenkop(_p := {}) -> Array:
	var v: Array = []
	var g := Color("#F7C948")
	var d := Color("#E59E2F")
	# the tail against the wall over it, the round head, two lips
	ArtVorm.bx(v, 0, 10, -4, 2, 4, 3, d)
	ArtVorm.bx(v, 0, 10, 2, 2, 4, 3, d)
	ArtVorm.bx(v, 0, 8, -2, 3, 3, 5, d)
	ArtVorm.ell(v, 1, 5, 0, 5.4, 4.6, 5.0, g, {"e": 2.6})
	ArtVorm.bx(v, 6, 1, -2, 2, 1, 5, d)
	ArtVorm.bx(v, 6, 4, -2, 2, 1, 5, d)
	ArtVorm.bx(v, 6, 2, -2, 1, 2, 5, Color("#8B4E3A"))
	for z in [-5, 4]:
		ArtVorm.bx(v, 3, 6, z, 3, 3, 2, Color.WHITE)
		ArtVorm.verf(v, 5, 5, 6, 7, z, z + 1, OOG)
	return v.filter(func(q): return int(q["x"]) >= 0)

## A round paper lantern on its string.
static func lamp(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.ell(v, 1, 5, 0, 3.6, 4.6, 3.6, Color("#FFC768"), {"e": 2.6})
	for q in v:
		if int(q["y"]) in [3, 7]:
			q["k"] = Color("#FFAE4A")
		elif int(q["y"]) == 5:
			q["k"] = Color("#FFE5A3")
	ArtVorm.bx(v, 0, 9, -1, 3, 2, 3, Color("#8B4E3A"))
	ArtVorm.bx(v, 0, 0, -1, 3, 1, 3, Color("#8B4E3A"))
	ArtVorm.bx(v, 1, 11, 0, 1, 5, 1, Color("#8B4E3A"))
	return v

## The bench with the rolled towels, a pair of slippers under it.
static func bank(_p := {}) -> Array:
	var v: Array = []
	for z in [-12, 10]:
		ArtVorm.bx(v, -4, 0, z, 9, 6, 2, ArtDecor.HOUT_D)
	for x in [-4, -1, 2]:
		ArtVorm.bx(v, x, 6, -13, 2, 2, 26, ArtDecor.HOUT)
	var kl := [Color("#F7A8B8"), Color("#FFFDF6"), Color("#8FD6E8"), Color("#FFD98A"), Color("#F7A8B8")]
	for i in 3:
		_rol(v, -4, 8, -11 + i * 6, kl[i])
	for i in 2:
		_rol(v, -4, 13, -8 + i * 6, kl[i + 3])
	# a pile of folded ones at the other end, a bar of soap on it
	for i in 4:
		ArtVorm.bx(v, -4, 8 + i * 2, 7, 8, 2, 6, [Color("#8FD6E8"), Color("#FFFDF6"), KORAAL, Color("#FFFDF6")][i])
	ArtVorm.bx(v, -1, 16, 9, 3, 2, 3, Color("#FFC3D2"))
	for z in [-5, 0]:
		ArtVorm.bx(v, 4, 0, z, 5, 1, 3, KORAAL)
		ArtVorm.bx(v, 4, 1, z, 2, 1, 3, KORAAL)
	return v

## One towel, rolled up along x: its end is a little snail.
static func _rol(v: Array, x: int, y: int, z: int, kl: Color) -> void:
	for dy in 5:
		for dz in 5:
			if (dy in [0, 4]) and (dz in [0, 4]):
				continue
			ArtVorm.bx(v, x, y + dy, z + dz, 9, 1, 1, kl)
	ArtVorm.verf(v, x + 8, x + 8, y + 1, y + 3, z + 1, z + 3, kl.darkened(0.18))
	ArtVorm.verf(v, x + 8, x + 8, y + 2, y + 2, z + 2, z + 2, kl)

## Two buckets in each other and one beside them with a brush in it.
static func emmers(_p := {}) -> Array:
	var v: Array = []
	for q in [[-4, -3, 0], [-4, -3, 5], [6, 4, 0]]:
		for x in range(-5, 6):
			for z in range(-5, 6):
				var s := sqrt(float(x * x + z * z))
				if s > 5.2:
					continue
				var y1: int = int(q[2]) + 8
				for y in range(int(q[2]), y1):
					if s > 3.9 or y == y1 - 3:
						var k: Color = KOPER if y == int(q[2]) + 2 else (ArtDecor.HOUT_L if (x + z) % 4 == 0 else ArtDecor.HOUT)
						v.append({"x": x + int(q[0]), "y": y, "z": z + int(q[1]),
							"k": WATER_L if s <= 3.9 else k})
	ArtVorm.bx(v, 6, 6, 3, 2, 9, 2, ArtDecor.HOUT_D)
	ArtVorm.ell(v, 6.5, 16, 3.5, 2.4, 2.0, 2.4, Color("#FFFDF6"), {"e": 2.6})
	return v

## The tile crate of the game's picture (`games/mozaiek/bord.gd`): its front is
## bare, there the picture hangs the plate with the number.
static func krat(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -9, 0, -6, 18, 11, 1, ArtDecor.HOUT_D)
	ArtVorm.bx(v, -9, 0, -6, 1, 11, 12, ArtDecor.HOUT_D)
	for y in [0, 4, 8]:
		ArtVorm.bx(v, -9, y, 5, 18, 3, 1, ArtDecor.HOUT)
		ArtVorm.bx(v, 8, y, -6, 1, 3, 12, ArtDecor.HOUT)
	ArtVorm.bx(v, -8, 7, -5, 16, 1, 10, ArtDecor.HOUT_D)
	var kl := [TEGEL[1], KORAAL, TEGEL[4], EEND, TEGEL[0], Color("#F7A8B8"), TEGEL[3], ROOM]
	for i in 12:
		ArtVorm.bx(v, -8 + (i % 4) * 4, 8, -5 + int(i / 4.0) * 3, 3, 3 + (i * 7) % 4, 2, kl[(i * 3) % 8])
	return v

# ---------------------------------------------------------------- het schilderwerk

static func schilder(p: VloerPenseel, r) -> void:
	var w := float(r.w)
	var d := float(r.d)
	var h := float(r.wand)
	# the vaults over both walls, against the dark steam
	for q in [[26.0, 24.0], [78.0, 24.0]]:
		_gewelf(p, q[0], q[1], h, true)
	for q in [[23.0, 21.5], [70.0, 21.5]]:
		_gewelf(p, q[0], q[1], h, false)
	# tiles up to the middle of the wall, glossy, no two rows alike
	_tegelwand(p, w, true, [[54.0, 70.0]])
	_tegelwand(p, d, false, [])
	# a round floor mosaic under the tub, and the wet stone round the basin
	var m := Vector3(KUIP.x, 0, KUIP.y)
	p.rond(m, 33.0, Color("#FFF1DC"), "y", 40)
	p.rond(m, 32.0, Color("#2F9AA0"), "y", 40)
	for j in 40:
		var a := TAU * float(j) / 40.0
		var b := TAU * float(j + 1) / 40.0
		var kl: Color = [ROOM, KORAAL, ROOM, EEND][j % 4]
		p.vlak([m + Vector3(cos(a), 0, sin(a)) * 31.0, m + Vector3(cos(b), 0, sin(b)) * 31.0,
			m + Vector3(cos(b), 0, sin(b)) * 27.6, m + Vector3(cos(a), 0, sin(a)) * 27.6], kl)
	p.rond(m, 26.4, Color("#46ABAC"), "y", 40)

static func _tegelwand(p: VloerPenseel, lang: float, achterwand: bool, gaten: Array) -> void:
	const B := 8.0
	const H := 7.0
	var zet := func(a0: float, a1: float, y0: float, y1: float, kl: Color, kl2 = null) -> void:
		for g in gaten:
			if a1 > float(g[0]) and a0 < float(g[1]) and y0 < 28.5:
				if a0 < float(g[0]):
					a1 = float(g[0])
				elif a1 > float(g[1]):
					a0 = float(g[1])
				else:
					return
		if achterwand:
			p.op_achterwand(a0, a1, y0, y1, kl, kl2)
		else:
			p.op_zijwand(a0, a1, y0, y1, kl, kl2)
	var a := 0.0
	while a < lang:
		for rij in 4:
			var y := 3.0 + rij * H
			var kl: Color = TEGEL[int(ruis(a, rij * 3.0 + (1.0 if achterwand else 9.0)) * 5.0)]
			if not achterwand:
				kl = kl.lightened(0.14)
			zet.call(a, minf(a + B, lang), y, y + H, VOEG if achterwand else VOEG.lightened(0.2))
			zet.call(a + 0.5, minf(a + B, lang) - 0.5, y + 0.5, y + H - 0.4, kl, kl.lightened(0.16))
		a += B
	# the border: cream with a coral wave
	zet.call(0.0, lang, 31.0, 36.0, ROOM if achterwand else Color.WHITE)
	a = 3.0
	while a < lang - 1.0:
		var mid := Vector3(a, 33.5, 0) if achterwand else Vector3(0, 33.5, a)
		p.rond(mid, 1.9, KORAAL if int(a / 6.0) % 2 == 0 else TEGEL[1], "z" if achterwand else "x", 8)
		a += 6.0

## One vault over a wall, `mid` along it: a cream arch, dusk behind it, and in it
## a large star of coloured glass with a small one on each side.
static func _gewelf(p: VloerPenseel, mid: float, r: float, y0: float, achterwand: bool) -> void:
	var punt := func(a: float, y: float) -> Vector3:
		return Vector3(a, y, 0) if achterwand else Vector3(0, y, a)
	for laag in [[r + 1.6, ROOM if achterwand else Color.WHITE], [r - 1.0, KORAAL],
			[r - 2.2, Color("#1E6672") if achterwand else Color("#2A7C86")]]:
		var pt: Array = []
		for j in 17:
			var h := PI * float(j) / 16.0
			pt.append(punt.call(mid + cos(h) * float(laag[0]), y0 + sin(h) * float(laag[0]) * 0.92))
		p.vlak(pt, laag[1])
	for s in STERREN:
		_ster(p, punt.call(mid + float(s[0]), y0 + float(s[1])), float(s[2]) + 1.0, ROOM, achterwand)
		_ster(p, punt.call(mid + float(s[0]), y0 + float(s[1])), float(s[2]), s[3], achterwand)

## The star windows of a vault: [beside the middle, over the wall, size, glass].
const STERREN := [[0.0, 10.5, 5.6, Color("#FFE08A")], [-12.0, 6.0, 2.8, Color("#FFA98F")],
	[12.0, 6.0, 2.8, Color("#9BE8E6")]]

static func _ster(p: VloerPenseel, m: Vector3, r: float, kl: Color, achterwand: bool) -> void:
	for draai in [0.0, PI / 4.0]:
		var pt: Array = []
		for j in 4:
			var h: float = draai + TAU * float(j) / 4.0
			var a := cos(h) * r
			var b := sin(h) * r
			pt.append(m + (Vector3(a, b, 0) if achterwand else Vector3(0, b, a)))
		p.vlak(pt, kl)

# --------------------------------------------------------------- wat er leeft

static func achter(laag: AchterLaag, _r, t: float) -> void:
	for q in [[232.0, 0.10], [262.0, 0.07]]:
		laag.draw_arc(laag.punt(Vector3.ZERO) + Vector2(0, 14), float(q[0]), PI * 1.06, PI * 1.94, 48, Color(GLOED, float(q[1])), 2.0)
	# the dome over it all, far up in the steam: rows of star holes that twinkle
	for q in KOEPEL:
		var c := laag.punt(Vector3.ZERO) + Vector2(float(q[0]), -float(q[1]))
		var gl := 0.55 + 0.45 * sin(t * (0.9 + 0.13 * float(int(q[0]) % 5)) + float(q[0]) * 0.31)
		var s: float = q[2]
		laag.draw_circle(c, s * 2.6, Color(GLOED, 0.05 + 0.07 * gl))
		var ruit := PackedVector2Array()
		for j in 8:
			var h := TAU * float(j) / 8.0
			ruit.append(c + Vector2(cos(h), sin(h)) * s * (1.0 if j % 2 == 0 else 0.42))
		laag.draw_colored_polygon(ruit, Color(GLOED, 0.45 + 0.5 * gl))
	# beams from the star windows down to the floor
	var adem := 0.5 + 0.5 * sin(t * 0.7)
	_bundel(laag, [Vector3(21, 63, 0), Vector3(31, 63, 0)], [Vector3(66, 0, 34), Vector3(48, 0, 40)], 0.10 + 0.05 * adem)
	_bundel(laag, [Vector3(73, 63, 0), Vector3(83, 63, 0)], [Vector3(100, 0, 34), Vector3(82, 0, 42)], 0.08 + 0.05 * (1.0 - adem))
	_bundel(laag, [Vector3(0, 63, 65), Vector3(0, 63, 75)], [Vector3(30, 0, 92), Vector3(44, 0, 84)], 0.10 + 0.04 * (1.0 - adem))
	# the lanterns: they glow, and hang a little in the draught
	for q in LAMPEN:
		var g := 0.10 + 0.03 * sin(t * 2.3 + q.x + q.z)
		laag.draw_circle(laag.punt(q), 26.0, Color(GLOED, g * 0.6))
		laag.draw_circle(laag.punt(q), 16.0, Color(GLOED, g * 1.6))
		var wieg := 0.5 * sin(t * 1.1 + q.x * 0.2 + q.z * 0.3)
		laag.model("badhuis_lamp", q + (Vector3(wieg - 1.0, -5.0, 0) if q.z < 5.0 else Vector3(0, -5.0, wieg)))
	# the fire of the boiler on the floor before it
	laag.draw_colored_polygon(_ovaal(laag, Vector3(25, 0, 28), 8.0), Color(1.0, 0.72, 0.35, 0.20 + 0.06 * sin(t * 6.0)))
	_water(laag, t)
	_straal(laag, t)

## The paper lanterns, the middle of each (three on the back wall, one left).
const LAMPEN := [Vector3(10, 38, 2), Vector3(51, 38, 2), Vector3(79, 38, 2), Vector3(2, 38, 50)]

## The star holes of the dome: [beside the back corner, over the floor there, size],
## in the picture's own px, in three bows.
const KOEPEL := [[-156, 128, 4.0], [-112, 176, 5.0], [-58, 206, 4.0], [0, 216, 5.5], [58, 206, 4.0],
	[112, 176, 5.0], [156, 128, 4.0], [-86, 222, 3.2], [-30, 244, 4.0], [30, 244, 4.0], [86, 222, 3.2],
	[-140, 214, 3.6], [140, 214, 3.6], [0, 272, 3.4]]

static func _bundel(laag: AchterLaag, van: Array, tot: Array, a: float) -> void:
	laag.draw_polygon(PackedVector2Array([laag.punt(van[0]), laag.punt(van[1]), laag.punt(tot[0]), laag.punt(tot[1])]),
		PackedColorArray([Color(1.0, 0.93, 0.72, a * 1.9), Color(1.0, 0.93, 0.72, a * 1.9),
			Color(1.0, 0.95, 0.8, a * 0.4), Color(1.0, 0.95, 0.8, a * 0.4)]))

static func _ovaal(laag: AchterLaag, m: Vector3, r: float, n := 22) -> PackedVector2Array:
	var pt := PackedVector2Array()
	for j in n:
		var h := TAU * float(j) / float(n)
		pt.append(laag.punt(m + Vector3(cos(h) * r, 0, sin(h) * r)))
	return pt

## The water in the tub: two blues, rings that run outward, and the ducks, each on
## its own slow round.
static func _water(laag: AchterLaag, t: float) -> void:
	var m := Vector3(KUIP.x, PEIL, KUIP.y)
	laag.draw_colored_polygon(_ovaal(laag, m, KUIP_R + 0.4, 28), WATER_D)
	laag.draw_colored_polygon(_ovaal(laag, m + Vector3(-1, 0, -1), KUIP_R - 2.6, 28), WATER)
	for i in 3:
		var f := fposmod(t * 0.22 + float(i) / 3.0, 1.0)
		var ring := _ovaal(laag, m, 3.0 + f * 16.0, 20)
		ring.append(ring[0])
		laag.draw_polyline(ring, Color(WATER_L, 0.75 * (1.0 - f)), 1.4)
	var dob := [[-13.0, 6.5, 0.0, 0], [-1.0, 14.5, 2.1, 0], [14.5, 1.0, 4.0, 1]]
	for q in dob:
		var fase: float = q[2]
		var p := m + Vector3(float(q[0]) + 1.3 * sin(t * 0.5 + fase), 0.7 * sin(t * 2.1 + fase) - 1.0,
			float(q[1]) + 1.3 * cos(t * 0.6 + fase))
		laag.draw_colored_polygon(_ovaal(laag, Vector3(p.x, PEIL, p.z), 5.6, 14), Color(WATER_D, 0.8))
		laag.model("badhuis_eend", p, {}, int(q[3]))

## The water out of the fish's mouth, falling into the basin.
static func _straal(laag: AchterLaag, t: float) -> void:
	var z := STRAAL_Z
	var links := PackedVector2Array()
	var rechts := PackedVector2Array()
	for j in 9:
		var f := float(j) / 8.0
		var x := 7.0 + 2.0 * sqrt(f)
		var y := 28.0 - 21.0 * f * f - 1.0 * f
		var b := 1.6 + 0.7 * f + 0.25 * sin(t * 9.0 + f * 9.0)
		links.append(laag.punt(Vector3(x, y, z - b)))
		rechts.append(laag.punt(Vector3(x, y, z + b)))
	rechts.reverse()
	var vorm := links.duplicate()
	vorm.append_array(rechts)
	laag.draw_colored_polygon(vorm, Color(WATER, 0.92))
	for i in 3:
		var f := fposmod(t * 1.6 + float(i) / 3.0, 1.0)
		var x := 7.2 + 2.0 * sqrt(f)
		laag.lijn(Vector3(x, 28.0 - 21.0 * f * f, z - 0.6 + i * 0.6), Vector3(x, 26.0 - 21.0 * f * f, z - 0.6 + i * 0.6), WATER_L, 1.6)

# ---------------------------------------------------------------- het personeel

static func personeel() -> Array:
	return [
		# the bath lady, beside the bench with her towels
		{"id": "p_badjuf", "kamer": ID, "kind": "poes", "vacht": "poes_wit", "pak": "badjuf",
			"x": 90, "z": 64, "kijk": -1, "doet": ["kijk", "kwispel", "tril"]},
		# and a guest of long ago who never got out of the tub again: up to his
		# chest in it, foam all round
		{"id": "p_badgast", "kamer": ID, "kind": "varken", "vacht": "varken_roze", "pak": "badgast",
			"x": KUIP.x - 5, "z": KUIP.y - 8, "kijk": 1, "hoog": 5, "d": 16.0, "doet": ["blij", "kijk", "snuif"],
			"prop": [{"n": "badhuis_schuim", "dx": 0, "dz": 0, "y": PEIL - 1.0, "d": 18.0}]}]

static func pakken() -> Dictionary:
	return {
		"badjuf": [["jas", {"kl": Color("#F7A8B8"), "bies": Color("#FFF7F0"), "lang": 12}],
			["hoofddoek", {"kl": Color("#FFFDF6"), "stip": Color("#BFE6EE")}]],
		"badgast": [["hoofddoek", {"kl": Color("#7CCBE0"), "stip": Color("#FFFDF6")}]]}

static func vachten() -> Dictionary:
	return {"varken_roze": {"b": Color("#F6B7B0"), "d": Color("#E39A95"), "e": Color("#D97F80"), "l": Color("#FCDAD3")}}

static func sfeer() -> String:
	return "water"
