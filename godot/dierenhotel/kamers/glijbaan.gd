class_name KamerGlijbaan
extends RefCounted
## De glijbanentoren 🎢 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## A deck in the blue sky, higher than the roof: a wooden tower with a striped tent,
## an open slide down into a pool, two tubes that go over the edge into nothing, and a
## giant bucket that fills and tips every fifteen seconds.  The game `glijden` hangs
## on the tower.
##
## Who draws what: the TOWER with its open slide is decor (`glijbaan_toren`, the thing
## a child taps); the two tubes leave it at the back, so they are behind it and come
## from `achter`, like the bucket on its gallows, the pool's duck and the running
## water.  Painted once (`schilder`): rainbow, railing, the lift house as a beach hut,
## the pool in the floor, the clouds the deck stands in.

const ID := "glijbaan"
const NAMEN: Array[String] = ["glijbaan_toren", "glijbaan_buis", "glijbaan_buisz", "glijbaan_galg",
	"glijbaan_emmer", "glijbaan_badeend", "glijbaan_banden", "glijbaan_parasol", "glijbaan_palm"]

const KORAAL := Color("#F2775C")
const KORAAL_D := Color("#D25A40")
const KORAAL_L := Color("#FF9C84")
const GEEL := Color("#F9CB4B")
const GEEL_D := Color("#DDA82C")
const PAARS := Color("#A98CE4")
const PAARS_D := Color("#8A6ACB")
const TURKOOIS := Color("#4FC1BC")
const TURKOOIS_D := Color("#379E99")
const WIT := Color("#FFFBF2")
const HOUT := Color("#DDB27E")
const HOUT_D := Color("#B98A5B")
const HOUT_L := Color("#F0D1A5")
const WATER := Color("#8FD8F0")
const WATER_L := Color("#C4EEFA")
const WATER_D := Color("#5DBBDD")
const EEND := Color("#FFD33F")
const SNAVEL := Color("#F28B3C")
const BLAD := Color("#7CC47F")
const BLAD_D := Color("#5FA867")

## The tower's middle, the lift, the pool in the floor, the bucket on its gallows.
const TOREN := Vector2(27, 26)
const LIFT := 64
const BAD := Rect2(14, 60, 29, 28)
const EMMER := Vector3(15, 48, 74)       ## the beam it hangs on
const DEK_HOOG := 30                     ## the platform

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Glijbaan", "icoon": "🎢", "w": 112, "d": 98,
		# `wand` sizes the lift's opening, as on the roof: there are no walls here
		"wand": 56, "vloer": "hout", "loop": 1.5, "etage": 5, "erf": true, "hek_x": 0, "hek_z": 0,
		"kern": [-78, 82],
		"lift": {"wand": "z", "at": LIFT, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#F9E8C8"), Color("#F3DDB6"), Color("#E9CC9C")],
			"lucht": [Color("#5FB4EA"), Color("#DDF4FC")], "rand": Color("#D9A871")},
		"schilder": Callable(KamerGlijbaan, "schilder"),
		"achter": Callable(KamerGlijbaan, "achter"),
		"leven": [
			{"soort": "vonk", "x": 27, "z": 67, "y": 3, "elke": 4, "kl": Color("#FFFFFF")},
			{"soort": "bubbel", "x": 34, "z": 80, "y": 2, "elke": 22}],
		"mijd": [{"x0": 13, "x1": 42, "z0": 12, "z1": 60}, {"x0": 13, "x1": 47, "z0": 58, "z1": 89}],
		"decor": [
			{"n": "glijbaan_toren", "x": int(TOREN.x), "z": int(TOREN.y)},
			{"n": "glijbaan_banden", "x": 99, "z": 36},
			{"n": "glijbaan_parasol", "x": 105, "z": 82},
			{"n": "ligstoel", "x": 88, "z": 78},
			{"n": "glijbaan_palm", "x": 49, "z": 9}]}

static func tabel() -> Dictionary:
	return {"glijbaan_toren": Callable(KamerGlijbaan, "toren"),
		"glijbaan_buis": Callable(KamerGlijbaan, "buis"),
		"glijbaan_buisz": Callable(KamerGlijbaan, "buisz"),
		"glijbaan_galg": Callable(KamerGlijbaan, "galg"),
		"glijbaan_emmer": Callable(KamerGlijbaan, "emmer"),
		"glijbaan_badeend": Callable(KamerGlijbaan, "badeend"),
		"glijbaan_banden": Callable(KamerGlijbaan, "banden"),
		"glijbaan_parasol": Callable(KamerGlijbaan, "parasol"),
		"glijbaan_palm": Callable(KamerGlijbaan, "palm")}

# ------------------------------------------------------------------ modellen

## The tower: four legs with braces, a platform with a railing, a striped tent with a
## flag, a ladder on the right face, and the open slide down its left face.
static func toren(_p := {}) -> Array:
	var v: Array = []
	var h := DEK_HOOG
	for x in [-11, 9]:
		for z in [-11, 9]:
			ArtVorm.bx(v, x, 0, z, 2, h, 2, HOUT_D if x < 0 and z < 0 else HOUT)
			ArtVorm.bx(v, x, h + 2, z, 1, 14, 1, WIT)
	# braces on the two faces the child sees
	for i in range(1, 18):
		var y := 3 + int(float(i) * 1.4)
		ArtVorm.bx(v, -10 + i, y, 10, 2, 2, 1, HOUT_D)
		ArtVorm.bx(v, 10, y, 9 - i, 1, 2, 2, HOUT_D)
	# the platform
	for x in range(-12, 12):
		for z in range(-12, 12):
			v.append({"x": x, "y": h, "z": z, "k": HOUT_L if posmod(z, 4) != 0 else HOUT})
			if x == 11 or z == 11 or x == -12 or z == -12:
				v.append({"x": x, "y": h - 1, "z": z, "k": HOUT_D})
	# the railing on the right face, and beside the slide on the left one
	for z in range(-11, 11, 3):
		ArtVorm.bx(v, 11, h + 1, z, 1, 6, 1, WIT)
	ArtVorm.bx(v, 11, h + 7, -11, 1, 1, 22, TURKOOIS)
	for x in [-11, -8, 7, 10]:
		ArtVorm.bx(v, x, h + 1, 11, 1, 6, 1, WIT)
	ArtVorm.bx(v, -11, h + 7, 11, 4, 1, 1, TURKOOIS)
	ArtVorm.bx(v, 7, h + 7, 11, 4, 1, 1, TURKOOIS)
	# the tent: rings that narrow upwards, striped from the top
	for j in 11:
		var r := 13.5 - float(j) * 1.22
		for x in range(-14, 14):
			for z in range(-14, 14):
				var m := maxf(absf(float(x) + 0.5), absf(float(z) + 0.5))
				if m > r or m < r - 2.4:
					continue
				var lang := float(x) if absf(float(z) + 0.5) >= absf(float(x) + 0.5) else float(z)
				var baan := int(floor((lang / maxf(1.0, r) + 1.0) * 3.5))
				v.append({"x": x, "y": h + 15 + j, "z": z, "k": KORAAL if posmod(baan, 2) == 0 else WIT})
	ArtVorm.bx(v, -1, h + 25, -1, 1, 13, 1, HOUT_D)
	for j in 7:
		ArtVorm.bx(v, 0, h + 31 + j, -1, 11 - absi(j - 3) * 2, 1, 1, GEEL if j != 3 else KORAAL)
	# the ladder up the right face
	for z in [-4, 3]:
		ArtVorm.bx(v, 12, 0, z, 1, h + 4, 1, TURKOOIS_D)
	for y in range(3, h, 4):
		ArtVorm.bx(v, 12, y, -3, 1, 1, 6, WIT)
	# the open slide: a wave down to the pool
	var vorig := h
	for i in 28:
		var y := glij_y(i)
		var z := 12 + i
		var laag := mini(y, vorig)
		ArtVorm.bx(v, -5, y, z, 10, 1, 1, WATER if posmod(i, 5) != 0 else WATER_L)
		if vorig - y > 1:
			ArtVorm.bx(v, -5, y + 1, z, 10, vorig - y - 1, 1, WATER_D)
		ArtVorm.bx(v, -5, laag - 1, z, 10, 1, 1, KORAAL_D)
		var kl := KORAAL if posmod(i, 6) != 0 else KORAAL_L
		ArtVorm.bx(v, -7, laag - 1, z, 2, maxi(5, vorig - laag + 5), 1, kl)
		ArtVorm.bx(v, 5, laag - 1, z, 2, maxi(5, vorig - laag + 5), 1, kl)
		vorig = y
	for i in [9, 18]:
		ArtVorm.bx(v, -1, 0, 12 + i, 2, glij_y(i) - 1, 2, HOUT_D)
	return v

## How high the slide is `i` voxels from the tower: two bumps, then level.
static func glij_y(i: int) -> int:
	var s := clampf(float(i) / 25.0, 0.0, 1.0)
	return JsGetal.rond(lerpf(float(DEK_HOOG), 3.0, s) + sin(s * TAU * 1.5) * 1.7)

## A closed tube that leaves the tower at the back, bends and falls over the edge of
## the deck.  What the deck would hide — a voxel past the edge that is lower than it is
## far — is left out, so it really goes behind it.
static func buis(p := {}) -> Array:
	var kl: Array = [[GEEL, GEEL_D], [PAARS, PAARS_D]][int(p.get("kl", 0))]
	var v: Array = []
	var as_: Array = [Vector3(0, 33, -9), Vector3(1, 31, -18), Vector3(3, 25, -28), Vector3(7, 14, -37),
		Vector3(10, -2, -43), Vector3(12, -26, -47)]
	var r := 5.0
	var weg := 0.0
	var vol := {}
	for i in as_.size() - 1:
		var a: Vector3 = as_[i]
		var b: Vector3 = as_[i + 1]
		var ab := b - a
		var l2 := ab.length_squared()
		var lo := a.min(b) - Vector3.ONE * (r + 1.0)
		var hi := a.max(b) + Vector3.ONE * (r + 1.0)
		for x in range(int(floor(lo.x)), int(ceil(hi.x)) + 1):
			for y in range(int(floor(lo.y)), int(ceil(hi.y)) + 1):
				for z in range(int(floor(lo.z)), int(ceil(hi.z)) + 1):
					var q := Vector3(x + 0.5, y + 0.5, z + 0.5)
					var t := clampf((q - a).dot(ab) / l2, 0.0, 1.0)
					var d := (q - (a + ab * t)).length()
					if d > r or d < r - 1.7:
						continue
					var diep := z + int(TOREN.y)
					if diep < 0 and y <= diep + 1:
						continue
					var k := Vector3i(x, y, z)
					if vol.has(k):
						continue
					vol[k] = true
					var langs := weg + t * sqrt(l2)
					v.append({"x": x, "y": y, "z": z, "k": kl[1] if fmod(langs, 9.0) < 2.2 else kl[0]})
		weg += sqrt(l2)
	return v

static func buisz(p := {}) -> Array:
	return ArtVorm.draai(buis(p))

## The gallows of the giant bucket: two posts along the pool and the beam.
static func galg(_p := {}) -> Array:
	var v: Array = []
	for z in [-15, 13]:
		ArtVorm.bx(v, -5, 0, z, 3, 54, 3, HOUT if z > 0 else HOUT_D)
		ArtVorm.bx(v, -2, 44, z + 1, 5, 2, 1, HOUT_D)
		ArtVorm.bx(v, -6, 0, z - 1, 5, 2, 5, HOUT_D)
	ArtVorm.bx(v, -5, 54, -17, 3, 3, 35, HOUT_L)
	ArtVorm.bx(v, -2, 50, -12, 3, 2, 26, TURKOOIS_D)
	return v

## The bucket, `k` = how far it has tipped (0 upright .. 3 upside down), `vol` = water in
## it.  It hangs on its beam and tips over to the right, over the pool.
static func emmer(p := {}) -> Array:
	var k := int(p.get("k", 0))
	var hoek: float = [0.0, 0.55, 1.25, 2.15][k]
	var v: Array = []
	var c := cos(hoek)
	var s := sin(hoek)
	for x in range(-24, 25):
		for y in range(-26, 22):
			for z in range(-10, 10):
				# back to the upright bucket: its axle is at y 0
				var qx := (float(x) + 0.5) * c - (float(y) + 0.5) * s
				var qy := (float(x) + 0.5) * s + (float(y) + 0.5) * c
				var qz := float(z) + 0.5
				if qy < -17.0 or qy > 3.0:
					continue
				var f := (qy + 17.0) / 20.0
				var r := lerpf(6.6, 9.6, f)
				var d := sqrt(qx * qx + qz * qz)
				if d > r:
					continue
				var bodem := qy < -15.6
				var water := k == 0 and bool(p.get("vol", true)) and qy > 0.4 and qy < 1.8
				if d < r - 1.6 and not bodem and not water:
					continue
				var kl := KORAAL
				if water and d < r - 1.6:
					kl = WATER
				elif qy > 1.4 or bodem:
					kl = KORAAL_D
				elif qy > -9.5 and qy < -5.0:
					kl = WIT
				v.append({"x": x, "y": y, "z": z, "k": kl})
	return v

## The giant bath duck that drifts in the pool.
static func badeend(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.ell(v, 0, 4, 0, 8.0, 5.0, 6.4, EEND, {"e": 2.3, "ymin": 0})
	ArtVorm.punt(v, -10, 6, -2, 4, 4, 4, EEND)
	ArtVorm.ell(v, 4, 12, 0, 4.8, 4.6, 4.6, EEND, {"e": 2.2})
	ArtVorm.bx(v, 8, 11, -2, 4, 2, 4, SNAVEL)
	ArtVorm.verf(v, 6, 9, 13, 14, 3, 4, Color("#3B2F2A"))
	ArtVorm.verf(v, 7, 9, 13, 14, -4, -3, Color("#3B2F2A"))
	ArtVorm.verf(v, -4, 2, 4, 7, 5, 8, GEEL_D)
	return v

## A stack of swim rings round a pole.
static func banden(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -8, 0, -8, 16, 1, 16, HOUT_D)
	ArtVorm.bx(v, -1, 1, -1, 2, 29, 2, HOUT)
	ArtVorm.ell(v, 0, 31, 0, 2.4, 2.4, 2.4, KORAAL, {"e": 2.0})
	var kls: Array = [[TURKOOIS, WIT], [GEEL, WIT], [KORAAL, WIT], [PAARS, WIT]]
	for i in 4:
		var y0 := 4.0 + float(i) * 5.4
		var groot := 7.4 - float(i) * 0.55
		for x in range(-11, 11):
			for z in range(-11, 11):
				var q := Vector2(float(x) + 0.5, float(z) + 0.5)
				var af := q.length() - groot
				if absf(af) > 2.7:
					continue
				var hoek := q.angle() + 0.4 * float(i)
				var wit := absf(sin(hoek * 2.0)) > 0.86
				for y in range(int(y0) - 3, int(y0) + 4):
					var dy := float(y) + 0.5 - y0
					var d := af * af + dy * dy
					if d <= 7.2 and d > 1.6:
						v.append({"x": x, "y": y, "z": z, "k": kls[i][1] if wit else kls[i][0]})
	return v

static func parasol(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -3, 0, -3, 6, 2, 6, HOUT_D)
	ArtVorm.bx(v, -1, 2, -1, 2, 27, 2, WIT)
	for j in 7:
		var r := 13.0 - float(j) * 1.9
		for x in range(-14, 14):
			for z in range(-14, 14):
				var q := Vector2(float(x) + 0.5, float(z) + 0.5)
				var d := q.length()
				if d > r or d < r - 3.4:
					continue
				var punt := int(floor(fposmod(q.angle(), TAU) / (TAU / 10.0)))
				v.append({"x": x, "y": 24 + j, "z": z, "k": TURKOOIS if punt % 2 == 0 else WIT})
				# the scalloped hem
				if j == 0 and d > r - 1.2 and posmod(punt, 2) == 0:
					v.append({"x": x, "y": 23, "z": z, "k": TURKOOIS_D})
	ArtVorm.bx(v, -1, 31, -1, 2, 2, 2, GEEL)
	return v

static func palm(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.ell(v, 0, 3, 0, 6.4, 4.4, 6.4, KORAAL, {"e": 3.4, "ymin": 0})
	ArtVorm.bx(v, -4, 6, -4, 8, 1, 8, Color("#9C7350"))
	for y in range(7, 27):
		var dx := int(round(pow(float(y - 7) / 20.0, 1.6) * 5.0))
		ArtVorm.bx(v, -1 + dx, y, -1, 3, 1, 3, HOUT_D if y % 4 == 0 else HOUT)
	for i in 8:
		var h := TAU * float(i) / 8.0 + 0.2
		for j in 13:
			var t := float(j) / 12.0
			var x := 5.0 + cos(h) * t * 13.0
			var z := sin(h) * t * 13.0
			var y := 27.0 + sin(t * PI * 0.9) * 4.0 - t * t * 8.0
			var b := 2 if j < 9 else 1
			ArtVorm.bx(v, x, y, z, b, 1, b, BLAD if i % 2 == 0 else BLAD_D)
	for q in [[3, 25, 2], [6, 25, 1], [4, 25, -3]]:
		ArtVorm.ell(v, q[0], q[1], q[2], 1.6, 1.6, 1.6, Color("#8B5E3C"), {"e": 2.0})
	return v

# ---------------------------------------------------------- eenmaal geschilderd

## A point of the SCREEN (voxel-px, 0,0 = the back corner of the deck) as a room point.
static func beeld(sx: float, sy: float) -> Vector3:
	return Vector3(sx * 0.5, (sx * 0.5 - sy) * 0.5, 0.0)

static func schilder(p: VloerPenseel, r) -> void:
	_regenboog(p)
	_wolkenbed(p, r)
	_strandhuisje(p)
	_reling(p, r)
	_bad(p)
	_pootjes(p)

## Behind everything, cut off where the deck begins.
static func _regenboog(p: VloerPenseel) -> void:
	var kls := [Color("#FF9C8E"), Color("#FFC27E"), Color("#FFEC94"), Color("#AFEBB0"), Color("#A5DCFA"), Color("#CDBBF8")]
	var c := Vector2(6, 78)
	for j in kls.size():
		var r1 := 168.0 - float(j) * 6.5
		var r0 := r1 - 6.5
		var kl := Color(kls[j], 0.86)
		for i in 60:
			var a := PI + PI * float(i) / 60.0
			var b := PI + PI * float(i + 1) / 60.0
			var q := [c + Vector2(cos(a), sin(a)) * r1, c + Vector2(cos(b), sin(b)) * r1,
				c + Vector2(cos(b), sin(b)) * r0, c + Vector2(cos(a), sin(a)) * r0]
			var boven := true
			for w in q:
				# over the deck there is none, nor in the lift's opening: the hut that
				# is painted over it next covers the rest of its own place
				boven = boven and w.y < absf(w.x) * 0.5 - 0.5 and not (w.x > 122.0 and w.y > w.x * 0.5 - 67.0)
			if boven:
				p.vlak(q.map(func(w): return beeld(w.x, w.y)), kl)

## The struts under the deck and the clouds it stands in.
static func _wolkenbed(p: VloerPenseel, r) -> void:
	var w := float(r.w)
	var d := float(r.d)
	for t in [0.16, 0.5, 0.84]:
		p.vlak([Vector3(w * t - 2.0, -9, d), Vector3(w * t + 2.0, -9, d), Vector3(w * t + 2.0, -60, d), Vector3(w * t - 2.0, -60, d)], Color("#C79A68"))
		p.vlak([Vector3(w, -9, d * t - 2.0), Vector3(w, -9, d * t + 2.0), Vector3(w, -60, d * t + 2.0), Vector3(w, -60, d * t - 2.0)], Color("#D9AE7C"))
	for q in [[-196, 190, 26], [-160, 204, 30], [-118, 216, 28], [-76, 228, 26], [-210, 226, 40], [-140, 240, 40], [-60, 252, 34],
			[224, 192, 26], [190, 204, 28], [152, 216, 28], [112, 226, 24], [226, 228, 40], [168, 240, 38], [100, 250, 32]]:
		_bol(p, float(q[0]), float(q[1]), float(q[2]), Color("#FFFFFF", 0.92))
	for q in [[-150, 226, 24], [-96, 240, 22], [176, 224, 24], [130, 238, 22]]:
		_bol(p, float(q[0]), float(q[1]), float(q[2]), Color("#E4F3FA"))

static func _bol(p: VloerPenseel, x: float, y: float, r: float, kl: Color) -> void:
	var v: Array = []
	for i in 22:
		var h := TAU * float(i) / 22.0
		v.append(beeld(x + cos(h) * r, y + sin(h) * r * 0.86))
	p.vlak(v, kl)

## The lift house wears the stripes of a beach hut, with a pointed roof.
static func _strandhuisje(p: VloerPenseel) -> void:
	var a := float(LIFT) - 8.0
	var b := float(LIFT) + 20.0
	var h := 40.0
	var kls := [TURKOOIS, WIT]
	# the front, round the opening (LIFT .. LIFT + 12, 26 high, its lamps over it)
	var n := 14
	for i in n:
		var x0 := lerpf(a, b, float(i) / float(n))
		var x1 := lerpf(a, b, float(i + 1) / float(n))
		var y0 := 0.0
		if x1 > float(LIFT) - 1.5 and x0 < float(LIFT) + 13.5:
			y0 = 33.0
		if y0 == 0.0 and x0 > float(LIFT) + 13.0 and x0 < float(LIFT) + 17.0:
			# the call plate stays free
			p.op_achterwand(x0, x1, 17.0, h, kls[i % 2])
			p.op_achterwand(x0, x1, 0.0, 9.0, kls[i % 2])
			continue
		p.op_achterwand(x0, x1, y0, h, kls[i % 2])
	# the side that faces right
	for i in 8:
		var z0 := -2.0 * float(i)
		p.vlak([Vector3(b, 0, z0), Vector3(b, 0, z0 - 2.0), Vector3(b, h, z0 - 2.0), Vector3(b, h, z0)],
			(kls[i % 2] as Color).darkened(0.12))
	# the roof: two slopes over the ridge along z, and the gable in front
	var m := (a + b) * 0.5
	p.vlak([Vector3(a - 2.0, h - 1.0, 1.5), Vector3(m, h + 13.0, 1.5), Vector3(m, h + 13.0, -17.5), Vector3(a - 2.0, h - 1.0, -17.5)], KORAAL_L)
	p.vlak([Vector3(a, h, 0), Vector3(b, h, 0), Vector3(m, h + 12.0, 0)], WIT)
	p.vlak([Vector3(b + 2.0, h - 1.0, 1.5), Vector3(m, h + 13.0, 1.5), Vector3(m, h + 13.0, -17.5), Vector3(b + 2.0, h - 1.0, -17.5)], KORAAL)
	for s in [[a - 2.0, m], [b + 2.0, m]]:
		p.vlak([Vector3(s[0], h - 1.0, 1.5), Vector3(s[1], h + 13.0, 1.5), Vector3(s[1], h + 10.4, 1.5), Vector3(s[0], h - 3.4, 1.5)], KORAAL_D)
	p.rond(Vector3(m, h + 4.6, 0.2), 2.9, KORAAL)
	p.rond(Vector3(m, h + 4.6, 0.3), 1.5, WIT)

## A white railing with a turquoise rail along the two back edges, two lifebuoys on it.
static func _reling(p: VloerPenseel, r) -> void:
	var gaten := [Vector2(float(LIFT) - 9.0, float(LIFT) + 21.0)]
	for wand in ["z", "x"]:
		var lang := float(r.w if wand == "z" else r.d)
		var pt := func(t: float, y: float) -> Vector3:
			return Vector3(t, y, 0) if wand == "z" else Vector3(0, y, t)
		var t := 0.0
		while t < lang - 0.5:
			var e := minf(lang, t + 8.0)
			var dicht: bool = wand == "z" and e > gaten[0].x and t < gaten[0].y
			if dicht and t < gaten[0].x and gaten[0].x - t > 1.0:
				e = gaten[0].x
				dicht = false
			if not dicht:
				p.vlak([pt.call(t, 2), pt.call(e, 2), pt.call(e, 11), pt.call(t, 11)], Color(1, 1, 1, 0.34))
				p.vlak([pt.call(t, 0), pt.call(t + 1.3, 0), pt.call(t + 1.3, 13), pt.call(t, 13)], WIT)
				p.vlak([pt.call(t, 11), pt.call(e, 11), pt.call(e, 13), pt.call(t, 13)], TURKOOIS if wand == "z" else TURKOOIS_D)
				p.vlak([pt.call(t, 0), pt.call(e, 0), pt.call(e, 1.6), pt.call(t, 1.6)], WIT.darkened(0.06))
			t = e if e > t else t + 8.0
	for q in [[Vector3(48, 7, 0.3), "z"], [Vector3(104, 7, 0.3), "z"], [Vector3(0.3, 7, 46), "x"]]:
		for j in [[5.4, KORAAL], [2.4, WATER_L]]:
			p.rond(q[0], j[0], j[1], q[1], 18)
		for i in 4:
			var h := TAU * (float(i) + 0.5) / 4.0
			var c: Vector3 = q[0]
			var a := Vector2(cos(h), sin(h)) * 3.9
			p.rond(c + (Vector3(a.x, a.y, 0) if q[1] == "z" else Vector3(0, a.y, a.x)), 1.35, WIT, q[1], 10)

## The pool in the floor: a tiled rim, steps of blue, a coral line.
static func _bad(p: VloerPenseel) -> void:
	var r := BAD
	var x := r.position.x
	var z := r.position.y
	var e := r.end
	var i := 0
	var t := x - 4.0
	while t < e.x + 4.0:
		var q := z - 4.0
		while q < e.y + 4.0:
			p.op_vloer(t, minf(t + 4.0, e.x + 4.0), q, minf(q + 4.0, e.y + 4.0), Color("#FFFFFF") if (int((t - x) / 4.0 + 90.0) + int((q - z) / 4.0 + 90.0)) % 2 == 0 else Color("#A6E3DE"))
			q += 4.0
		t += 4.0
		i += 1
	p.op_vloer(x, e.x, z, e.y, WATER_D.darkened(0.12))
	p.vlak([Vector3(x, 0, z), Vector3(e.x, 0, z), Vector3(e.x, -3, z), Vector3(x, -3, z)], Color("#4AA5C8"))
	p.op_vloer(x + 1.5, e.x, z + 1.5, e.y, WATER_D)
	p.op_vloer(x + 4.0, e.x, z + 4.0, e.y, Color("#74CBE8"))

## Wet paw prints from the lift to the ladder, and a painted sun on the planks.
static func _pootjes(p: VloerPenseel) -> void:
	var weg := [Vector2(69, 12), Vector2(62, 19), Vector2(56, 27), Vector2(49, 27)]
	for i in 11:
		var q := float(i) / 10.0 * 3.0
		var j := mini(2, int(q))
		var c: Vector2 = weg[j].lerp(weg[j + 1], q - float(j))
		var n: Vector2 = (weg[j + 1] - weg[j]).normalized()
		c += n.orthogonal() * (2.2 if i % 2 == 0 else -2.2)
		var kl := Color("#9FD9EC", 0.85)
		p.rond(Vector3(c.x, 0, c.y), 1.7, kl, "y", 9)
		for k in [-1.0, 0.0, 1.0]:
			var teen: Vector2 = c + n * 2.4 + n.orthogonal() * k * 1.6
			p.rond(Vector3(teen.x, 0, teen.y), 0.75, kl, "y", 7)

# --------------------------------------------------------- de levende achtergrond

const RONDE := 15.0              ## seconds from one tipping of the bucket to the next
const KANTEL := 10.4             ## when it goes

static func achter(laag: AchterLaag, _r, t: float) -> void:
	_zon(laag, t)
	_wolken(laag, t)
	# the tubes leave the tower at the back; water glides down in them as light bands
	laag.model("glijbaan_buis", Vector3(TOREN.x, 0, TOREN.y), {"kl": 1})
	laag.model("glijbaan_buisz", Vector3(TOREN.x, 0, TOREN.y), {"kl": 0})
	_golven(laag, t)
	_eend(laag, t)
	_emmer(laag, t)

static func _zon(laag: AchterLaag, t: float) -> void:
	var c := Vector2(-128, -78)
	laag.draw_circle(c, 27.0, Color("#FFF3B8", 0.35))
	for i in 10:
		var h := TAU * float(i) / 10.0 + t * 0.12
		var u := Vector2(cos(h), sin(h))
		laag.draw_line(c + u * 21.0, c + u * (28.0 + 2.0 * sin(t * 1.4 + float(i))), Color("#FFD95E"), 3.0)
	laag.draw_circle(c, 17.0, Color("#FFD95E"))
	laag.draw_circle(c + Vector2(-3, -3), 11.0, Color("#FFE58F"))

static func _wolken(laag: AchterLaag, t: float) -> void:
	for w in [[30.0, -84.0, 13.0, 2.6], [170.0, -118.0, 17.0, 1.8], [-90.0, -148.0, 16.0, 2.2], [60.0, -172.0, 12.0, 3.0]]:
		var x := fposmod(float(w[0]) + t * float(w[3]) + 260.0, 520.0) - 260.0
		var r := float(w[2])
		for b in [Vector2(-1.5, 0.25), Vector2(-0.5, -0.35), Vector2(0.6, -0.2), Vector2(1.5, 0.3)]:
			laag.draw_circle(Vector2(x, float(w[1])) + b * r, r * (1.0 if absf(b.x) < 1.0 else 0.72), Color("#FCFEFF"))

## Light on the water, and the ring where the slide runs into it.
static func _golven(laag: AchterLaag, t: float) -> void:
	for i in 6:
		var z := BAD.position.y + 5.0 + float(i) * 3.7
		var x := BAD.position.x + 5.0 + fposmod(float(i) * 7.3 + sin(t * 0.7 + float(i)) * 2.5, BAD.size.x - 13.0)
		laag.lijn(Vector3(x, 0.2, z), Vector3(x + 5.0, 0.2, z), Color(1, 1, 1, 0.7), 1.6)

static func _eend(laag: AchterLaag, t: float) -> void:
	var c := Vector3(31.0 + sin(t * 0.33) * 2.4, 0.4 + sin(t * 1.7) * 0.5, 78.0 + cos(t * 0.26) * 1.6)
	laag.vlak([c + Vector3(-9, -0.4, -7), c + Vector3(9, -0.4, -7), c + Vector3(9, -0.4, 8), c + Vector3(-9, -0.4, 8)], Color("#4AA5C8", 0.45))
	laag.model("glijbaan_badeend", c)

## The bucket on its gallows: it fills under a tap, wobbles, tips — and swings back.
static func _emmer(laag: AchterLaag, t: float) -> void:
	var q := fposmod(t, RONDE)
	var k := 0
	if q > KANTEL and q < KANTEL + 0.14 or q > KANTEL + 2.5 and q < KANTEL + 2.75:
		k = 1
	elif q > KANTEL and q < KANTEL + 0.28 or q > KANTEL + 2.2 and q < KANTEL + 2.5:
		k = 2
	elif q > KANTEL and q <= KANTEL + 2.2:
		k = 3
	var as_ := EMMER
	laag.model("glijbaan_galg", Vector3(as_.x, 0, as_.z))
	# before it goes it shakes
	var schud := sin(t * 34.0) * 0.5 if q > KANTEL - 0.9 and q < KANTEL else 0.0
	if k == 0 and q < KANTEL - 0.9:
		# the tap that fills it
		laag.vlak([as_ + Vector3(-1, 5, 0), as_ + Vector3(1, 5, 0), as_ + Vector3(1, 1, 0), as_ + Vector3(-1, 1, 0)], WATER_L)
	laag.model("glijbaan_emmer", as_ + Vector3(schud, 0, 0), {"k": k, "vol": q < KANTEL})
	if q > KANTEL + 0.2 and q < KANTEL + 2.0:
		# the water: it falls in a broad sheet and bursts on the pool
		var w := q - KANTEL - 0.2
		var top := as_.y - 2.0 - maxf(0.0, w - 0.9) * 46.0
		var voet := maxf(0.0, as_.y - w * w * 260.0)
		if top > voet:
			var x := as_.x + 12.0
			laag.vlak([Vector3(x, top, as_.z - 7), Vector3(x, top, as_.z + 7), Vector3(x + 3, voet, as_.z + 10), Vector3(x + 3, voet, as_.z - 10)], Color("#7FD0EE", 0.92))
			for i in 4:
				var z := as_.z - 6.0 + float(i) * 4.0
				laag.lijn(Vector3(x, top, z), Vector3(x + 3, voet, z * 1.0 + (z - as_.z) * 0.4), Color(1, 1, 1, 0.85), 1.8)
		if voet <= 0.0:
			for i in 12:
				var h := TAU * float(i) / 12.0
				var s := fposmod(w * 2.2 + float(i) * 0.31, 1.0)
				laag.blokje(Vector3(as_.x + 15.0 + cos(h) * s * 13.0, sin(s * PI) * 13.0, as_.z + sin(h) * s * 13.0), 3.4 * (1.2 - s), Color(1, 1, 1, 0.95))

# ----------------------------------------------------------------- het personeel

## Flo the flamingo keeps the slide: whistle, red cap.
static func personeel() -> Array:
	return [{"id": "p_glijwacht", "kamer": ID, "kind": "gans", "vacht": "gans_flamingo", "pak": "glijwacht",
		"x": 77, "z": 40, "kijk": -1, "doet": ["kijk", "tril", "blij"]}]

static func pakken() -> Dictionary:
	return {"glijwacht": [["jas", {"kl": TURKOOIS, "bies": WIT}], ["fluitje", {}],
		["pet", {"kl": ArtPersoneel.ROOD, "klep": ArtPersoneel.ROOD_D, "knop": WIT}]]}

static func vachten() -> Dictionary:
	return {"gans_flamingo": {"b": Color("#F9A9BF"), "d": Color("#E98CA6"), "e": Color("#F08A5C"), "l": Color("#FFDCE6")}}

static func sfeer() -> String:
	return "water"
