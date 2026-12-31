class_name KamerKlokzolder
extends RefCounted
## Klokzolder 🕰️ — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## Inside the spire of the hotel, where the tower clock lives.  The back wall is
## its great glass DIAL: daylight falls through it and lies on the floor with the
## hour marks in it, and its hands run on, quickly.  Three bells hang on a beam across the corner with pigeons on it, their
## ropes come down to the clock machine — the thing `games/torenklok` hangs on —
## a train of brass gears runs up the left wall, a pendulum swings, and now and
## then a cuckoo leaves its house.  Over the walls the roof goes up to a point,
## with the sky and its clouds round it.

const ID := "klokzolder"
const NAMEN: Array[String] = ["klokzolder_klok", "klokzolder_bel", "klokzolder_duif",
	"klokzolder_koekoek", "klokzolder_huisje", "klokzolder_werkbank", "klokzolder_kist"]

const MESSING := Color("#E9B949")
const MESSING_L := Color("#F8D983")
const MESSING_D := Color("#BF8B2C")
const KOPER := Color("#D98A5B")
const KOPER_D := Color("#B26C43")
const IJZER := Color("#6C6787")
const IJZER_L := Color("#8F8AAC")
const BALK := Color("#9A6B47")
const BALK_L := Color("#B78359")
const BALK_D := Color("#7A5236")
const STEEN := Color("#9484B4")
const STEEN_L := Color("#A696C6")
const STEEN_D := Color("#8474A4")
const VOEG := Color("#77679A")
const GLAS := Color("#FFF3C9")
const GLAS_L := Color("#FFFBEA")
const INKT := Color("#5B4A70")
const UUR_KL := Color("#4467A6")      ## the hour hand and the hour wheel of the game ...
const MIN_KL := Color("#D8567A")      ## ... and the minutes
const DUIF := Color("#AEBBD6")
const DUIF_D := Color("#7F8DB0")
const DUIF_L := Color("#DCE3F2")

## The great dial on the back wall: its middle and its size.
const PLAAT := Vector3(52, 34, 0)
const PLAAT_R := 21.0
## The beam with the bells, across the corner, level on the screen.
const BALK_Y := 65.0
const BALK_VAN := Vector3(0, BALK_Y, 50)
const BALK_TOT := Vector3(50, BALK_Y, 0)
## The gears on the left wall: z, y, radius, teeth, and how fast (whole turns fit
## the teeth: a small one runs back, and faster).
const RADEREN := [[69.0, 40.0, 13.0, 16, 1.0, 0.0], [51.0, 47.0, 6.6, 8, -2.0, 0.18],
	[86.0, 27.0, 8.0, 10, -1.6, 0.1]]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Klokzolder", "icoon": "🕰️", "w": 102, "d": 94,
		"wand": 58, "vloer": "hout", "loop": 1.5, "etage": 6,
		"kern": [-74, 78],
		"lift": {"wand": "x", "at": 30, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#D3A878"), Color("#C99C6B"), Color("#BE9060")],
			"wand": [STEEN_D, STEEN_L, STEEN, STEEN_L], "top": Color("#C9BBE2"), "plint": Color("#5F4F78"),
			"lucht": [Color("#7EC1EA"), Color("#C9E9F8")]},
		"schilder": Callable(KamerKlokzolder, "schilder"),
		"achter": Callable(KamerKlokzolder, "achter"),
		# now and then the bells hum
		"leven": [{"soort": "noot", "x": 26.0, "z": 26.0, "y": 48.0, "elke": 130}],
		"mijd": [{"x0": 14, "x1": 42, "z0": 12, "z1": 40}],
		"decor": [
			{"n": "klokzolder_klok", "x": 28, "z": 26},
			{"n": "klokzolder_huisje", "x": 1, "z": 64, "y": 14, "ver": true},
			{"n": "klokzolder_werkbank", "x": 72, "z": 8},
			{"n": "klokzolder_kist", "x": 88, "z": 76}]}

static func tabel() -> Dictionary:
	return {"klokzolder_klok": Callable(KamerKlokzolder, "klok"),
		"klokzolder_bel": Callable(KamerKlokzolder, "bel"),
		"klokzolder_duif": Callable(KamerKlokzolder, "duif"),
		"klokzolder_koekoek": Callable(KamerKlokzolder, "koekoek"),
		"klokzolder_huisje": Callable(KamerKlokzolder, "huisje"),
		"klokzolder_werkbank": Callable(KamerKlokzolder, "werkbank"),
		"klokzolder_kist": Callable(KamerKlokzolder, "kist")}

# ------------------------------------------------------------------ modellen

## The clock machine, the thing the game hangs on: a little tower of its own with
## a big dial on its front, a peaked roof, two number wheels under the dial and a
## gold pendulum in its side.  Hollow: only what is seen.
static func klok(_p := {}) -> Array:
	var v: Array = []
	var hout := Color("#5E78B8")
	var hout_d := Color("#4A619C")
	var hout_l := Color("#7C94CE")
	# the foot, wider than the body
	_doos(v, -12, 0, -8, 24, 2, 17, BALK)
	_doos(v, -11, 2, -7, 22, 1, 15, BALK_L)
	# the body: a front and a side, open behind
	_doos(v, -10, 3, -6, 20, 31, 13, hout)
	ArtVorm.verf(v, -10, -10, 3, 33, 6, 6, hout_l)
	ArtVorm.verf(v, 9, 9, 3, 33, 6, 6, hout_l)
	ArtVorm.verf(v, 9, 9, 3, 33, -6, 5, hout_d)
	# the case of the pendulum on the side that looks right
	ArtVorm.verf(v, 9, 9, 6, 30, -3, 3, Color("#33446F"))
	ArtVorm.bx(v, 10, 12, 0, 1, 17, 1, MESSING_D)
	ArtVorm.bx(v, 10, 8, -1, 1, 4, 3, MESSING)
	ArtVorm.verf(v, 10, 10, 11, 11, -1, -1, MESSING_L)
	# the two number wheels under the dial: blue hours, red minutes
	for w in [[1, UUR_KL], [-8, MIN_KL]]:
		var wx: int = w[0]
		ArtVorm.bx(v, wx, 4, 7, 7, 8, 1, MESSING_D)
		ArtVorm.bx(v, wx + 1, 5, 8, 5, 6, 1, ArtDecor.PAPIER)
		ArtVorm.verf(v, wx + 1, wx + 5, 5, 5, 8, 8, Color("#E4D8C4"))
		ArtVorm.verf(v, wx + 1, wx + 5, 10, 10, 8, 8, Color("#E4D8C4"))
		ArtVorm.verf(v, wx + 2, wx + 4, 7, 8, 8, 8, w[1])
	# the dial: a gold ring round a white plate, wider than the body
	for x in range(-11, 11):
		for y in range(-11, 11):
			var q := (x + 0.5) * (x + 0.5) + (y + 0.5) * (y + 0.5)
			if q > 112.0:
				continue
			ArtVorm.bx(v, x, 23 + y, 7, 1, 1, 1, MESSING_D)
			ArtVorm.bx(v, x, 23 + y, 8, 1, 1, 1, MESSING if q > 78.0 else ArtDecor.PAPIER)
	for m in [[-1, 30, 0, 30], [-1, 15, 0, 15], [-8, 22, -8, 23], [7, 22, 7, 23]]:
		ArtVorm.verf(v, m[0], m[2], m[1], m[3], 8, 8, INKT)
	for i in 5:
		ArtVorm.bx(v, -1 - i, 23 + int(i * 0.5), 9, 1, 2, 1, UUR_KL)
	for i in 7:
		ArtVorm.bx(v, int(i * 0.35), 23 + i, 9, 2, 1, 1, MIN_KL)
	ArtVorm.bx(v, -1, 22, 9, 2, 2, 2, MESSING_D)
	# the roof, in steps, and a gold ball on it
	for i in 5:
		var rand := 12 - i * 2
		_doos(v, -rand, 34 + i, -maxi(2, 8 - i), rand * 2, 1, maxi(4, 17 - i * 2),
			ArtDecor.DAK if i % 2 == 0 else ArtDecor.DAK.darkened(0.08))
	ArtVorm.bx(v, -2, 39, -1, 3, 2, 3, MESSING)
	# built with the dial toward +z and turned to +x: that side catches the light,
	# on the other one white paper bakes to grey
	return ArtVorm.draai(v)

## Only the shell of a box: its front (+z), its right side (+x) and its top.
static func _doos(v: Array, x: int, y: int, z: int, w: int, h: int, d: int, c: Color) -> void:
	ArtVorm.bx(v, x, y, z + d - 1, w, h, 1, c)
	ArtVorm.bx(v, x + w - 1, y, z, 1, h, d - 1, c)
	ArtVorm.bx(v, x, y + h - 1, z, w - 1, 1, d - 1, c)

## A bell of the tower: a flared rim, a waist, a round shoulder and the clapper
## peeping out under it.  Its crown at y = 23 is what it hangs and swings on.
static func bel(p := {}) -> Array:
	var v: Array = []
	var koper := bool(p.get("koper", false))
	var kl := KOPER if koper else MESSING
	var kl_l := Color("#F3BE9A") if koper else MESSING_L
	var kl_d := KOPER_D if koper else MESSING_D
	# the clapper first: only its ball shows
	ArtVorm.ell(v, -0.5, 2.0, -0.5, 2.3, 2.2, 2.3, IJZER)
	ArtVorm.bx(v, -1, 4, -1, 2, 3, 2, IJZER)
	var maten := [7.4, 7.1, 6.3, 5.7, 5.4, 5.2, 5.1, 5.0, 4.9, 4.8, 4.6, 4.2, 3.6, 2.6]
	for i in maten.size():
		var c := kl
		if i == 0 or i == 3 or i == 10:
			c = kl_d
		elif i == 1:
			c = kl_l
		_schijf(v, 6 + i, maten[i], c)
	# the light on its shoulder, on the side that looks right
	ArtVorm.verf(v, 2, 6, 10, 15, -3, -1, kl_l)
	ArtVorm.bx(v, -1, 20, -1, 2, 3, 2, IJZER_L)
	return v

static func _schijf(v: Array, y: int, r: float, c: Color) -> void:
	for x in range(-8, 8):
		for z in range(-8, 8):
			var q := Vector2(x + 0.5, z + 0.5).length()
			if q <= r and q > r - 3.2:
				v.append({"x": x, "y": y, "z": z, "k": c})
	if r < 3.0:
		ArtVorm.bx(v, -1, y, -1, 2, 1, 2, c)

## A tower pigeon.  `pose`: "zit", "kijk" (head down, one eye on you), "op" and
## "neer" (the two beats of its wings).
static func duif(p := {}) -> Array:
	var v: Array = []
	var pose := str(p.get("pose", "zit"))
	var vliegt: bool = pose == "op" or pose == "neer"
	ArtVorm.ell(v, 0.0, 5.0, 0.0, 5.2, 3.4, 3.2, DUIF)
	ArtVorm.verf(v, 1, 6, 0, 3, -4, 4, DUIF_L)
	# the tail
	ArtVorm.bx(v, -8, 5, -1, 4, 2, 3, DUIF_D)
	ArtVorm.verf(v, -8, -8, 5, 6, -1, 1, INKT)
	# neck and head: a green and a purple shimmer
	var kx := 4.0 if pose != "kijk" else 6.0
	var ky := 10.0 if pose != "kijk" else 7.0
	ArtVorm.ell(v, 3.6, 7.6, 0.0, 2.2, 2.0, 2.2, Color("#7CC2A4"))
	ArtVorm.ell(v, 4.4, 6.0, 0.0, 2.2, 1.5, 2.3, Color("#B48BC9"))
	ArtVorm.ell(v, kx, ky, 0.0, 2.3, 2.2, 2.3, DUIF_D.lightened(0.08))
	ArtVorm.bx(v, kx + 2, ky - 1, 0, 2, 1, 1, Color("#F2A25C"))
	for z in [-2, 2]:
		ArtVorm.verf(v, kx + 1, kx + 1, ky, ky + 1, z, z, Color("#FFF7E4"))
	ArtVorm.verf(v, kx + 1, kx + 1, ky, ky, 2, 2, INKT)
	if vliegt:
		for kant in [-1, 1]:
			for i in 7:
				var y := (6 + i) if pose == "op" else (6 - int(i * 0.5))
				var z: int = kant * (3 + i)
				ArtVorm.bx(v, -3, y, z, 6 - int(i * 0.45), 1, 1, DUIF if i < 5 else DUIF_D)
	else:
		for z in [-3, 3]:
			ArtVorm.bx(v, -5, 4, z, 7, 3, 1, DUIF_D.lightened(0.18))
			ArtVorm.verf(v, -4, -4, 4, 6, z, z, INKT)
			ArtVorm.verf(v, -2, -2, 4, 6, z, z, INKT)
		for z in [-2, 1]:
			ArtVorm.bx(v, 1, 0, z, 1, 2, 1, Color("#EF7E6A"))
			ArtVorm.bx(v, 1, 0, z, 3, 1, 1, Color("#EF7E6A"))
	return v

## The cuckoo: a small blue bird with far too large eyes and a beak that is
## always open.
static func koekoek(_p := {}) -> Array:
	var v: Array = []
	var kl := Color("#58B8C9")
	ArtVorm.ell(v, 0.0, 4.6, 0.0, 4.2, 4.2, 3.8, kl)
	ArtVorm.verf(v, 1, 5, 0, 4, -4, 4, Color("#FFF1CF"))
	ArtVorm.ell(v, 1.2, 9.6, 0.0, 3.6, 3.3, 3.4, kl.lightened(0.1))
	for z in [-3, 2]:
		ArtVorm.bx(v, 3, 10, z, 2, 3, 2, Color("#FFFDF6"))
	ArtVorm.verf(v, 4, 4, 11, 11, 2, 3, INKT)
	ArtVorm.verf(v, 4, 4, 11, 11, -3, -2, INKT)
	ArtVorm.bx(v, 5, 9, -1, 4, 1, 2, Color("#F6B13F"))
	ArtVorm.bx(v, 5, 7, -1, 3, 1, 2, Color("#E9923A"))
	# a tuft
	ArtVorm.bx(v, 0, 13, 0, 1, 3, 1, Color("#EF6F7C"))
	ArtVorm.bx(v, -2, 13, 0, 1, 2, 1, Color("#EF6F7C"))
	ArtVorm.bx(v, 2, 13, 0, 1, 2, 1, Color("#EF6F7C"))
	ArtVorm.bx(v, -6, 4, -1, 3, 1, 2, kl.darkened(0.2))
	return v

## The cuckoo's house on the left wall: its doors look to the right.
static func huisje(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, 0, 0, -7, 4, 15, 14, BALK)
	ArtVorm.verf(v, 3, 3, 0, 1, -7, 6, BALK_L)
	ArtVorm.verf(v, 3, 3, 3, 12, -4, 3, Color("#4A3A35"))
	# the two doors, ajar
	for z in [-7, 4]:
		ArtVorm.bx(v, 4, 3, z, 1, 10, 3, Color("#7DBB7C"))
		ArtVorm.verf(v, 4, 4, 7, 8, z + 1, z + 1, Color("#F4C8D5"))
	for i in 9:
		ArtVorm.bx(v, -1, 14 + i, -9 + i, 7, 2, 18 - i * 2, ArtDecor.DAK if i % 2 == 0 else ArtDecor.DAK.darkened(0.08))
	ArtVorm.bx(v, 5, 17, -1, 1, 2, 2, MESSING_L)
	# the two pine cones that wind it
	for z in [-3, 2]:
		ArtVorm.bx(v, 2, -7 if z < 0 else -10, z, 1, 7 if z < 0 else 10, 1, MESSING_D)
		ArtVorm.bx(v, 1, -10 if z < 0 else -13, z - 1, 3, 4, 3, BALK_D)
	return v

## The clockmaker's bench: cogs, an opened alarm clock, a lamp and a drawer.
static func werkbank(_p := {}) -> Array:
	var v: Array = []
	for x in [-13, 11]:
		ArtVorm.bx(v, x, 0, 4, 2, 10, 2, BALK_D)
		ArtVorm.bx(v, x, 0, -5, 2, 10, 2, BALK_D)
	ArtVorm.bx(v, -14, 10, -6, 28, 2, 13, BALK_L)
	ArtVorm.verf(v, -14, 13, 10, 10, -6, 6, BALK)
	ArtVorm.bx(v, 1, 5, 5, 10, 5, 1, BALK)
	ArtVorm.bx(v, 5, 7, 6, 2, 1, 1, MESSING_L)
	# cogs lying flat
	_tand_plat(v, -8, 12, 1, 3.4, MESSING)
	_tand_plat(v, -2, 12, 3, 2.3, KOPER)
	# the alarm clock that is being mended: its spring hangs out
	ArtVorm.ell(v, 6.0, 16.5, 0.0, 4.4, 4.4, 1.8, Color("#EF8E8E"))
	ArtVorm.ell(v, 6.0, 16.5, 1.6, 3.2, 3.2, 0.7, ArtDecor.PAPIER)
	ArtVorm.bx(v, 6, 16, 3, 1, 3, 1, INKT)
	ArtVorm.bx(v, 6, 16, 3, 3, 1, 1, INKT)
	for q in [[10, 19], [11, 20], [12, 19], [12, 17]]:
		ArtVorm.bx(v, q[0], q[1], 1, 1, 1, 1, IJZER_L)
	ArtVorm.bx(v, 3, 21, 0, 2, 2, 2, MESSING)
	ArtVorm.bx(v, 8, 21, 0, 2, 2, 2, MESSING)
	return v

static func _tand_plat(v: Array, cx: int, y: int, cz: int, r: float, c: Color) -> void:
	for x in range(-5, 6):
		for z in range(-5, 6):
			var q := Vector2(x, z).length()
			var tand: bool = q <= r + 1.2 and (x == 0 or z == 0 or absi(x) == absi(z))
			if (q <= r or tand) and q > 0.8:
				v.append({"x": cx + x, "y": y, "z": cz + z, "k": c})

## A gear on its edge in the plane x = const, seen from the right.
static func _tand_staand(v: Array, x: int, cy: int, cz: int, r: float, n: int, kl: Color, kl_d: Color) -> void:
	var k := int(ceil(r + 3.0))
	for y in range(-k, k + 1):
		for z in range(-k, k + 1):
			var p := Vector2(z, y)
			var q := p.length()
			var h := fposmod(p.angle(), TAU / n) / (TAU / n)
			if q > (r + 2.6 if h < 0.5 else r):
				continue
			if cy + y < 0:
				continue
			# spokes: five windows round a hub
			var s := fposmod(p.angle() + 0.3, TAU / 5.0) / (TAU / 5.0)
			if q > r * 0.38 and q < r * 0.7 and s > 0.26:
				continue
			ArtVorm.bx(v, x, cy + y, cz + z, 2, 1, 1, kl_d if q > r * 0.9 or q < r * 0.2 else kl)

## A crate of spare parts: springs, a cog and a spare hand stick out.
static func kist(_p := {}) -> Array:
	var v: Array = []
	_doos(v, -9, 0, -7, 18, 9, 14, BALK_L)
	for y in [2, 5]:
		ArtVorm.verf(v, -9, 8, y, y, 6, 6, BALK)
		ArtVorm.verf(v, 8, 8, y, y, -7, 6, BALK)
	ArtVorm.verf(v, -8, 7, 8, 8, -6, 5, BALK_D)
	_tand_staand(v, -3, 12, -1, 5.0, 8, MESSING, MESSING_D)
	ArtVorm.bx(v, 3, 9, 1, 1, 11, 1, INKT)
	ArtVorm.bx(v, 2, 17, 1, 3, 1, 1, INKT)
	for i in 5:
		ArtVorm.bx(v, 5 + (i % 2), 9 + i, -3, 2, 1, 1, IJZER_L)
	return v

# ---------------------------------------------------------- wanden en vloer

static func schilder(p: VloerPenseel, r) -> void:
	_dak(p, float(r.w), float(r.d), float(r.wand))
	_stenen(p, float(r.w), float(r.d), float(r.wand))
	_wijzerplaat(p)
	_licht_op_de_vloer(p)

## The spire: two roof faces from the tops of the walls to one point over the
## middle, planks and rafters, and a round hatch the sky looks in through.
static func _dak(p: VloerPenseel, w: float, d: float, h: float) -> void:
	var top := Vector3(w * 0.5, h + 96.0, d * 0.5)
	var hoek := Vector3(0, h, 0)
	var rechts := Vector3(w, h, 0)
	var links := Vector3(0, h, d)
	var binnen := Color("#8E6A86")
	var binnen_d := Color("#6E4F70")
	p.verloop([hoek, rechts, top], [binnen, binnen, binnen_d.darkened(0.15)])
	p.verloop([hoek, links, top], [binnen.lightened(0.07), binnen.lightened(0.07), binnen_d])
	# planks: rings that come together at the point
	for i in range(1, 9):
		var a := i / 9.0
		var b := a + 0.014
		for kant in [rechts, links]:
			p.vlak([hoek.lerp(top, a), kant.lerp(top, a), kant.lerp(top, b), hoek.lerp(top, b)],
				Color("#5E4262", 0.55))
	# rafters
	for f in [0.0, 0.34, 0.67, 1.0]:
		for kant in [rechts, links]:
			var voet := hoek.lerp(kant, f)
			var dik: Vector3 = (kant - hoek).normalized() * 2.2
			p.vlak([voet - dik, voet + dik, top], BALK_L if kant == links else BALK)

## Large soft stones on both walls, a few lighter, a few darker.
static func _stenen(p: VloerPenseel, w: float, d: float, h: float) -> void:
	var toeval := Sommen.Prng.new(6120)
	for wand in 2:
		var lang := w if wand == 0 else d
		var y := 12.0
		var rij := 0
		while y < h - 1.0:
			var a := -6.0 if rij % 2 == 0 else 0.0
			while a < lang:
				var q := toeval.volgende()
				var a0 := maxf(0.0, a + 0.5)
				var a1 := minf(lang, a + 11.5)
				if a1 > a0 and q > 0.42:
					var kl := (STEEN_D if wand == 0 else STEEN)
					kl = kl.lightened(0.07) if q > 0.72 else kl.darkened(0.06)
					if wand == 0:
						p.op_achterwand(a0, a1, y + 0.5, minf(h, y + 6.6), kl)
					else:
						p.op_zijwand(a0, a1, y + 0.5, minf(h, y + 6.6), kl)
				a += 12.0
			y += 7.0
			rij += 1

## The glass of the tower clock: a brass ring, light glass, the sky
## in it, and the twelve marks (the rest moves: `achter`).
static func _wijzerplaat(p: VloerPenseel) -> void:
	p.rond(PLAAT, PLAAT_R + 3.2, MESSING_D.darkened(0.25), "z", 40)
	p.rond(PLAAT, PLAAT_R + 2.2, MESSING, "z", 40)
	p.rond(PLAAT, PLAAT_R, GLAS, "z", 40)
	p.rond(PLAAT + Vector3(-3, 3, 0), PLAAT_R - 6.0, GLAS_L, "z", 40)
	p.rond(PLAAT, PLAAT_R * 0.24, MESSING_L, "z", 20)
	for i in 12:
		var h := TAU * i / 12.0
		var uit := Vector3(sin(h), cos(h), 0)
		var dwars := Vector3(cos(h), -sin(h), 0) * (1.3 if i % 3 == 0 else 0.7)
		var a := PLAAT + uit * PLAAT_R * (0.68 if i % 3 == 0 else 0.76)
		var b := PLAAT + uit * PLAAT_R * 0.92
		p.vlak([a - dwars, a + dwars, b + dwars, b - dwars], INKT)

## The daylight through the glass, lying on the floor with the marks in it.
static func _licht_op_de_vloer(p: VloerPenseel) -> void:
	var m := Vector3(57, 0, 47)
	p.rond(m, 27.0, Color(1.0, 0.95, 0.72, 0.26), "y", 40)
	p.rond(m, 24.0, Color(1.0, 0.97, 0.8, 0.40), "y", 40)
	for i in 12:
		var h := TAU * i / 12.0
		var uit := Vector3(sin(h), 0, -cos(h))
		var dwars := Vector3(cos(h), 0, sin(h)) * (1.4 if i % 3 == 0 else 0.7)
		p.vlak([m + uit * 17.0 - dwars, m + uit * 17.0 + dwars, m + uit * 22.0 + dwars,
			m + uit * 22.0 - dwars], Color(0.55, 0.36, 0.30, 0.34))

# ---------------------------------------------------------------- wat leeft

static func achter(laag: AchterLaag, _r, t: float) -> void:
	_wolken(laag, t)
	for q in RADEREN:
		_rad(laag, Vector3(0.0, q[1], q[0]), q[2], int(q[3]), t * 0.35 * float(q[4]) + float(q[5]),
			MESSING if q != RADEREN[1] else KOPER)
	_wijzers(laag, t)
	_slinger(laag, t)
	_klokken(laag, t)
	_vogel(laag, t)

## Clouds beside the spire and, so high is it here, under the floor: they sway in
## their place, because this layer lies over the roof and they may not touch it.
const WOLKEN := [[-122.0, -166.0, 1.0], [126.0, -158.0, 0.8], [-160.0, -116.0, 0.6],
	[-132.0, 180.0, 1.05], [140.0, 176.0, 0.85], [-214.0, 150.0, 0.9], [222.0, 158.0, 1.1]]

static func _wolken(laag: AchterLaag, t: float) -> void:
	for i in WOLKEN.size():
		var q: Array = WOLKEN[i]
		var c := Vector2(float(q[0]) + 7.0 * sin(t * 0.22 + i * 1.7), q[1])
		for b in [[-14.0, 3.0, 9.0], [0.0, 0.0, 13.0], [14.0, 3.0, 9.0]]:
			laag.draw_circle(c + Vector2(b[0], b[1]) * float(q[2]), float(b[2]) * float(q[2]), Color("#F7FBFE"))

## A gear on the left wall.
static func _rad(laag: AchterLaag, m: Vector3, r: float, n: int, hoek: float, kl: Color) -> void:
	var buiten: Array = []
	for i in n:
		for q in [[0.0, r - 1.6], [0.22, r + 1.3], [0.5, r + 1.3], [0.72, r - 1.6]]:
			var h := hoek + TAU * (i + float(q[0])) / n
			buiten.append(m + Vector3(0, sin(h), cos(h)) * float(q[1]))
	var schaduw: Array = []
	for b in buiten:
		schaduw.append(b + Vector3(0, -1.6, 1.0))
	laag.vlak(schaduw, Color(0.25, 0.18, 0.35, 0.28))
	laag.vlak(buiten, kl)
	_schijf_op(laag, m, r * 0.76, kl.darkened(0.2))
	_schijf_op(laag, m, r * 0.7, STEEN_D.darkened(0.1))
	for i in 5:
		var h := hoek + TAU * i / 5.0
		var uit := Vector3(0, sin(h), cos(h))
		laag.lijn(m, m + uit * r * 0.76, kl, 3.0)
	_schijf_op(laag, m, r * 0.24, kl.lightened(0.18))
	_schijf_op(laag, m, r * 0.1, kl.darkened(0.35))

static func _schijf_op(laag: AchterLaag, m: Vector3, r: float, kl: Color) -> void:
	var p: Array = []
	for i in 18:
		var h := TAU * i / 18.0
		p.append(m + Vector3(0, sin(h), cos(h)) * r)
	laag.vlak(p, kl)

## The hands.  The glass is seen from inside, yet they run as on every clock (until the
## play round of 2026-12-31 they ran backwards): the largest clock of the room where a
## child learns to read one.  At rest ten past ten.
static func wijzerstand(t: float) -> Vector2:
	var minuten := 10.0 * 60.0 + 10.0 + t * 0.12 * 60.0 / TAU
	return Vector2(TAU * minuten / 720.0, TAU * minuten / 60.0)

static func _wijzers(laag: AchterLaag, t: float) -> void:
	var h2 := wijzerstand(t)
	var uur := h2.x
	var minuut := h2.y
	for q in [[uur, PLAAT_R * 0.5, 1.5], [minuut, PLAAT_R * 0.8, 1.0]]:
		var h: float = q[0]
		var uit := Vector3(sin(h), cos(h), 0)
		var dwars := Vector3(cos(h), -sin(h), 0) * float(q[2])
		var a := PLAAT - uit * 3.0
		var b: Vector3 = PLAAT + uit * float(q[1])
		laag.vlak([a - dwars, a + dwars, b + dwars * 0.5, b - dwars * 0.5], INKT)

## The pendulum, right of the great dial.
static func _slinger(laag: AchterLaag, t: float) -> void:
	var h := sin(t * 2.1) * 0.24
	var top := Vector3(86, 57, 0)
	var eind := top + Vector3(sin(h), -cos(h), 0) * 30.0
	laag.lijn(top, eind, MESSING_D, 2.5)
	var p: Array = []
	for i in 16:
		var a := TAU * i / 16.0
		p.append(eind + Vector3(cos(a), sin(a), 0) * 5.0)
	laag.vlak(p, MESSING)
	p = []
	for i in 14:
		var a := TAU * i / 14.0
		p.append(eind + Vector3(cos(a) - 0.3, sin(a) + 0.3, 0) * 3.0)
	laag.vlak(p, MESSING_L)

## The beam, three bells that sway a little, their ropes and the pigeons.
static func _klokken(laag: AchterLaag, t: float) -> void:
	var a := laag.punt(BALK_VAN)
	var b := laag.punt(BALK_TOT)
	laag.draw_colored_polygon(PackedVector2Array([a + Vector2(0, -5), b + Vector2(0, -5), b + Vector2(0, 5), a + Vector2(0, 5)]), BALK)
	laag.draw_colored_polygon(PackedVector2Array([a + Vector2(0, -7), b + Vector2(0, -7), b + Vector2(0, -3), a + Vector2(0, -3)]), BALK_L)
	laag.draw_colored_polygon(PackedVector2Array([a + Vector2(0, 4), b + Vector2(0, 4), b + Vector2(0, 6), a + Vector2(0, 6)]), BALK_D)
	var machine := VloerPenseel.proj(30, 26, 39)
	for q in [[0.27, 1.0, 0.0, false], [0.52, 1.2, 1.3, true], [0.76, 0.9, 2.4, false]]:
		var m := a.lerp(b, float(q[0])) + Vector2(0, 4)
		var zwaai := sin(t * 1.4 + float(q[2])) * 0.05 if t > 0.0 else 0.0
		laag.draw_line(m + Vector2(0, 26 * float(q[1])), machine + Vector2((float(q[0]) - 0.5) * 12.0, 0), Color("#E8D6B4"), 1.4)
		_bel_aan(laag, m, float(q[1]), zwaai, bool(q[3]))
	var kijkt := fmod(t, 7.0) > 5.6
	_duif_op(laag, a.lerp(b, 0.06), "kijk" if kijkt else "zit", false)
	_duif_op(laag, a.lerp(b, 0.40), "zit", fmod(t, 9.0) > 6.0)
	# one flutters from the beam to the rim of the dial and back
	var f := fmod(t, 14.0)
	var van := a.lerp(b, 0.94)
	var naar := VloerPenseel.proj(PLAAT.x + 24.0, 0.0, PLAAT.y + 23.0)
	if f < 9.0:
		_duif_op(laag, van, "zit", true)
	elif f < 10.2 or f > 12.8:
		var w := (f - 9.0) / 1.2 if f < 11.0 else 1.0 - (f - 12.8) / 1.2
		_duif_op(laag, van.lerp(naar, w) + Vector2(0, -26.0 * sin(w * PI)), "op" if int(f * 8.0) % 2 == 0 else "neer", f > 11.0)
	else:
		_duif_op(laag, naar, "kijk", true)

static func _bel_aan(laag: AchterLaag, haak: Vector2, maat: float, hoek: float, koper: bool) -> void:
	var g := int(World.schaal()["g"])
	var pl = World.plaat("klokzolder_bel", g, {"koper": koper}, 0)
	if pl == null:
		return
	var f := maat / float(maxi(1, g))
	laag.draw_set_transform(haak, hoek, Vector2(f, f))
	laag.draw_texture(pl.tex, Vector2(-pl.w * 0.5, 0.0))
	laag.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _duif_op(laag: AchterLaag, voet: Vector2, pose: String, spiegel: bool) -> void:
	var g := int(World.schaal()["g"])
	var pl = World.plaat("klokzolder_duif", g, {"pose": pose}, 0)
	if pl == null:
		return
	var m := Vector2(pl.w, pl.h) / float(maxi(1, g)) * 0.82
	# a negative width flips the picture where it is
	laag.draw_texture_rect(pl.tex, Rect2(voet + Vector2(-m.x * 0.5, -m.y - 5.0), Vector2(-m.x if spiegel else m.x, m.y)), false)

## Every twelve seconds the cuckoo is out for one, in front of its house.
static func _vogel(laag: AchterLaag, t: float) -> void:
	var f := fmod(t, 12.0)
	if t <= 0.0 or f < 10.4:
		return
	var uit := clampf(minf((f - 10.4) * 5.0, (12.0 - f) * 5.0), 0.0, 1.0)
	laag.model("klokzolder_koekoek", Vector3(5.0 + uit * 5.0, 17.0 + sin(f * 16.0) * 0.8, 64.0))

# ---------------------------------------------------------------- personeel

static func personeel() -> Array:
	return [{"id": "p_klokkenmaker", "kamer": ID, "kind": "konijn", "vacht": "konijn_bruin", "pak": "klokkenmaker",
		"x": 69, "z": 23, "kijk": -1, "doet": ["kijk", "tril", "snuif"]}]

## A moss-green waistcoat with a gold watch chain, a bow tie and a flat cap.
static func pakken() -> Dictionary:
	return {"klokkenmaker": [["jas", {"kl": Color("#4E8272"), "bies": MESSING}],
		["strikje", {"kl": Color("#D8567A")}],
		["pet", {"kl": BALK, "klep": BALK_D, "knop": MESSING}]]}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "tiktak"
