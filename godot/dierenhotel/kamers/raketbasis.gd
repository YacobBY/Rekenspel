class_name KamerRaketbasis
extends RefCounted
## Raketbasis 🚀 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## The top of the tower and the goal of the whole adventure: a steel launch deck
## that sticks out over the clouds, with northern lights and a ringed planet over
## it.  The game (`games/aftellen`) hangs on the rocket; its launch tower, the
## radar dish and the windsock are LIVING scenery (`achter`: they are drawn behind
## the furniture, so nothing walks behind them), everything else stands on the
## deck.  The clouds, the steel railing and the markings on the deck are painted
## once in the floor plate (`schilder`).

const ID := "raketbasis"
const NAMEN: Array[String] = ["raketbasis_raket", "raketbasis_tank", "raketbasis_lessenaar",
	"raketbasis_wagen", "raketbasis_pak", "raketbasis_toren", "raketbasis_schotel",
	"raketbasis_klembord"]

const WIT := Color("#F8F2E6")
const WIT_D := Color("#DED6C8")
const ROOD := Color("#E8705F")
const ROOD_D := Color("#C6554A")
const GEEL := Color("#F6C750")
const GEEL_D := Color("#DDA63A")
const DONKER := Color("#3C4359")
const DONKER_D := Color("#2C3145")
const STAAL := Color("#95A1B9")
const STAAL_L := Color("#C8D0E0")
const MUNT := Color("#7ED0BC")
const MUNT_D := Color("#5DB5A1")
const ROZE := Color("#F29BB8")
const BLAUW := Color("#6DB3E8")
const GLAS := Color("#9ADBF5")
const GLAS_D := Color("#5AA9D8")
## The three fuels of the rocket, from the lowest tank up (`games/aftellen`).
const BRANDSTOF: Array[Color] = [Color("#F48FB1"), Color("#FFD25A"), Color("#6FD6B4")]

## Where things stand (voxels): the rocket on its pad, the launch tower beside it.
const RAKET := Vector2(36, 38)
const TOREN := Vector2(11, 38)
const PAD_R := 23.0

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Raketbasis", "icoon": "🚀", "w": 112, "d": 100,
		"wand": 56, "vloer": "tegel", "loop": 1.5, "etage": 8, "erf": true, "nacht": true,
		"hek_x": 0, "hek_z": 0,
		"kern": [-78, 84],
		"lift": {"wand": "z", "at": 62, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#A9B4CB"), Color("#A1ACC5")]},
		"schilder": Callable(KamerRaketbasis, "schilder"),
		"achter": Callable(KamerRaketbasis, "achter"),
		"leven": [
			{"soort": "stoom", "x": 24, "z": 50, "y": 3, "elke": 9, "kl": Color("#E9EEFA")},
			{"soort": "stoom", "x": 48, "z": 28, "y": 3, "elke": 13, "kl": Color("#E9EEFA")},
			{"soort": "stoom", "x": 12, "z": 72, "y": 34, "elke": 31, "kl": Color("#CFF3EA")},
			{"soort": "vonk", "x": 88, "z": 38, "y": 15, "elke": 22}],
		"mijd": [{"x0": 4, "x1": 60, "z0": 16, "z1": 62},
			{"x0": 2, "x1": 22, "z0": 62, "z1": 78},
			{"x0": 74, "x1": 102, "z0": 26, "z1": 46},
			{"x0": 74, "x1": 92, "z0": 10, "z1": 26},      # behind the desk nobody sees him
			{"x0": 28, "x1": 56, "z0": 80, "z1": 96}],
		"decor": [
			{"n": "raketbasis_raket", "x": int(RAKET.x), "z": int(RAKET.y)},
			{"n": "raketbasis_tank", "x": 12, "z": 70},
			{"n": "raketbasis_lessenaar", "x": 88, "z": 36},
			{"n": "raketbasis_wagen", "x": 42, "z": 88},
			{"n": "raketbasis_pak", "x": 50, "z": 9}]}

static func tabel() -> Dictionary:
	return {
		"raketbasis_raket": Callable(KamerRaketbasis, "raket"),
		"raketbasis_tank": Callable(KamerRaketbasis, "tank"),
		"raketbasis_lessenaar": Callable(KamerRaketbasis, "lessenaar"),
		"raketbasis_wagen": Callable(KamerRaketbasis, "wagen"),
		"raketbasis_pak": Callable(KamerRaketbasis, "pak"),
		"raketbasis_toren": Callable(KamerRaketbasis, "toren"),
		"raketbasis_schotel": Callable(KamerRaketbasis, "schotel"),
		"raketbasis_klembord": Callable(KamerRaketbasis, "klembord"),
	}

# ------------------------------------------------------------------ modellen

## A body of revolution as a SHELL of voxels: only the half the camera sees (it
## looks from the front, +x +z), so a rocket of 76 high costs some 2500 voxels
## instead of 20 000.  `straal(y) -> float`, `kleur(x, y, z) -> Color` in voxels
## round the axis.
static func omwenteling(v: Array, cx: int, cz: int, y0: int, y1: int, straal: Callable,
		kleur: Callable) -> void:
	for y in range(y0, y1):
		var r: float = straal.call(float(y) + 0.5)
		if r < 0.5:
			continue
		var r2: float = straal.call(float(y) + 1.5) if y + 1 < y1 else 0.0
		var binnen := minf(r, r2) - 1.5
		var n := int(ceil(r))
		for x in range(-n, n):
			for z in range(-n, n):
				var dx := float(x) + 0.5
				var dz := float(z) + 0.5
				var af := sqrt(dx * dx + dz * dz)
				if af > r or af < binnen or dx + dz < -0.2 * r - 1.0:
					continue
				v.append({"x": cx + x, "y": y, "z": cz + z, "k": kleur.call(x, y, z)})

## The rocket's outline: 0 at the foot of the body, 1 at the tip of the nose.
static func romp(t: float) -> float:
	if t < 0.4:
		return 0.74 + 0.26 * sin(t / 0.4 * PI * 0.5)
	if t < 0.6:
		return 1.0 - 0.07 * pow((t - 0.4) / 0.2, 2.0)
	return 0.93 * maxf(0.0, 1.0 - pow((t - 0.6) / 0.4, 1.9))

## Voxel (x, y, z) of a round body as the camera sees it: right and down of the
## body's front line, in voxel-px.  With it a window is a true circle on the glass.
static func beeldpunt(x: int, y: int, z: int) -> Vector2:
	return Vector2(2.0 * float(x - z), float(x + z + 1) - 2.0 * (float(y) + 0.5))

## De raket: a fat friendly one.  `r` and `h` in voxels; `dik` = the one of the
## game's picture (`games/aftellen/bord.gd`): shorter and wider, a big window for
## the animal and three glass tanks, both left dark — the picture fills them.
static func raket(p := {}) -> Array:
	var dik := bool(p.get("dik", false))
	var m := raket_maat(dik)
	var r: float = m["r"]
	var h: int = m["h"]
	var y0: int = m["y0"]
	var v: Array = []
	# the engine
	omwenteling(v, 0, 0, 3, y0, func(y: float) -> float: return r * (0.62 - 0.02 * y),
		func(_x: int, y: int, _z: int) -> Color: return DONKER if y % 3 != 0 else STAAL)
	# four fins along the two axes; the back two go first
	var top := float(h) * float(m["vin"])
	var ver := float(m["ver"])
	for kant in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]:
		for d in range(int(r * 0.55), int(ver) + 1):
			var u := (float(d) - r * 0.55) / (ver - r * 0.55)
			var hoog := int(round(lerpf(top, 7.0, pow(u, 1.25))))
			var laag := int(round(lerpf(float(y0), 0.0, pow(u, 0.8))))
			var u2 := minf(1.0, (float(d) + 1.0 - r * 0.55) / (ver - r * 0.55))
			var trede := mini(hoog, int(round(lerpf(top, 7.0, pow(u2, 1.25))))) if d < int(ver) else laag
			for y in range(laag, hoog):
				var rand := d >= int(ver) - 1 or y >= hoog - 2
				var kl := ROOD_D if rand else ROOD
				for b in [-1, 0, 1]:
					# only the side towards the camera, the top edge and the outer end are seen
					if b < 1 and y < trede - 1:
						continue
					var x: int = kant.x * d + (b if kant.x == 0 else 0)
					var z: int = kant.y * d + (b if kant.y == 0 else 0)
					v.append({"x": x, "y": y, "z": z, "k": kl})
	# the body and its nose
	var raam: Vector2 = m["raam"]
	var rr: float = m["raam_r"]
	var tanks: Array = m["tanks"]
	var hl := float(h - y0)
	var neus := 0.80 if dik else 0.74
	var kleur := func(x: int, y: int, z: int) -> Color:
		var q := beeldpunt(x, y, z)
		var af := q.distance_to(raam)
		if af < rr:
			if dik:
				return DONKER_D
			return Color("#D6F3FF") if q.distance_to(raam + Vector2(-3, -4)) < rr * 0.34 else \
				(GLAS if q.y < raam.y + 1.0 else GLAS_D)
		if af < rr + (4.5 if dik else 3.6):
			return GEEL if q.y < raam.y + 3.0 else GEEL_D
		for i in tanks.size():
			var t: Rect2 = tanks[i]
			if t.has_point(q):
				return DONKER_D if dik else BRANDSTOF[i]
			if t.grow(2.2).has_point(q):
				return STAAL_L if dik else WIT_D
		var t2 := (float(y) - float(y0)) / hl
		if t2 > neus:
			return ROOD if t2 < 0.95 else GEEL
		if t2 > neus - 0.035:
			return GEEL
		if t2 < 0.075:
			return ROOD
		return WIT
	omwenteling(v, 0, 0, y0, h, func(y: float) -> float: return r * romp((y - float(y0)) / hl), kleur)
	# the ball on the tip
	ArtVorm.bx(v, -1, h - 1, -1, 2, 4, 2, GEEL)
	return v

## The measures both rockets are made with; the window and the tanks in the
## camera's own voxel-px (`beeldpunt`), so the picture of the game can fill them.
static func raket_maat(dik: bool) -> Dictionary:
	if dik:
		return {"r": 17.0, "h": 66, "y0": 8, "vin": 0.40, "ver": 25.0,
			"raam": Vector2(0, -67), "raam_r": 15.5,
			"tanks": [Rect2(-14, -15, 28, 12), Rect2(-14, -30, 28, 12), Rect2(-14, -45, 28, 12)]}
	return {"r": 11.0, "h": 70, "y0": 8, "vin": 0.38, "ver": 19.0,
		"raam": Vector2(0, -76), "raam_r": 9.5,
		"tanks": [Rect2(-5, -14, 10, 9), Rect2(-5, -28, 10, 9), Rect2(-5, -42, 10, 9)]}

## De lanceertoren: a lattice mast in red and white, two arms towards the rocket
## (along +x) and a cabin on top.
static func toren(_p := {}) -> Array:
	var v: Array = []
	var hoog := 82
	var kl := func(y: int) -> Color: return ROOD if (y / 10) % 2 == 0 else WIT
	ArtVorm.bx(v, -7, 0, -7, 14, 3, 14, DONKER)
	for hoek in [Vector2i(-5, -5), Vector2i(4, -5), Vector2i(-5, 4), Vector2i(4, 4)]:
		for y in range(3, hoog):
			ArtVorm.bx(v, hoek.x, y, hoek.y, 1, 1, 1, kl.call(y))
	for y in range(3, hoog):
		if y % 10 == 0:
			for t in range(-4, 4):
				ArtVorm.bx(v, t, y, 4, 1, 1, 1, STAAL_L)
				ArtVorm.bx(v, 4, y, t, 1, 1, 1, STAAL_L)
				ArtVorm.bx(v, t, y, -5, 1, 1, 1, STAAL)
				ArtVorm.bx(v, -5, y, t, 1, 1, 1, STAAL)
		# the braces of the two sides the camera sees
		var f := y % 20
		var s := int(round(float(f if f < 10 else 20 - f) * 0.8)) - 4
		ArtVorm.bx(v, clampi(s, -4, 3), y, 4, 1, 1, 1, STAAL)
		ArtVorm.bx(v, 4, y, clampi(-s, -4, 3), 1, 1, 1, STAAL)
	for y in [28, 52]:
		ArtVorm.bx(v, 5, y, -2, 9, 3, 4, STAAL)
		ArtVorm.bx(v, 5, y + 3, 1, 9, 2, 1, GEEL)
		ArtVorm.bx(v, 14, y - 1, -3, 2, 6, 6, GEEL)
	# the cabin and its lamp
	ArtVorm.bx(v, -7, hoog, -7, 14, 2, 14, STAAL)
	ArtVorm.bx(v, -5, hoog + 2, -5, 10, 6, 10, WIT)
	ArtVorm.verf(v, -4, 3, hoog + 4, hoog + 6, 4, 4, GLAS)
	ArtVorm.verf(v, 4, 4, hoog + 4, hoog + 6, -4, 3, GLAS_D)
	ArtVorm.bx(v, -6, hoog + 8, -6, 12, 1, 12, ROOD)
	return v

## De brandstoftank: a round mint bottle on four legs, with a drop on it.
static func tank(_p := {}) -> Array:
	var v: Array = []
	for hoek in [Vector2i(-6, -6), Vector2i(5, -6), Vector2i(-6, 5), Vector2i(5, 5)]:
		ArtVorm.bx(v, hoek.x, 0, hoek.y, 2, 8, 2, DONKER)
	ArtVorm.bx(v, -6, 2, 5, 12, 1, 1, STAAL)
	ArtVorm.bx(v, 5, 2, -6, 1, 1, 12, STAAL)
	var vorm := func(y: float) -> float:
		if y < 11.0:
			return 8.5 * sqrt(maxf(0.0, 1.0 - pow((11.0 - y) / 6.5, 2.0)))
		if y > 24.0:
			return 8.5 * sqrt(maxf(0.0, 1.0 - pow((y - 24.0) / 7.0, 2.0)))
		return 8.5
	omwenteling(v, 0, 0, 5, 31, vorm, func(x: int, y: int, z: int) -> Color:
		var q := beeldpunt(x, y, z) - Vector2(0, -24)
		# a drop: a circle with a point on top
		if q.length() < 7.0 or (q.y < -3.0 and q.y > -15.0 and absf(q.x) < (q.y + 15.0) * 0.62):
			return WIT if q.distance_to(Vector2(-2, 1)) > 2.0 else ROZE
		if y in [10, 24]:
			return WIT
		return MUNT if y > 8 else MUNT_D)
	ArtVorm.bx(v, -1, 30, -1, 2, 4, 2, STAAL)
	ArtVorm.bx(v, -3, 33, -1, 6, 1, 2, ROOD)
	return v

## De lessenaar: a sloping desk full of coloured buttons, two screens behind it
## and, in the middle, the big red button everybody wants to press.
static func lessenaar(_p := {}) -> Array:
	var v: Array = []
	# a box of which only the two sides are there that are seen
	ArtVorm.bx(v, -12, 0, 4, 24, 8, 1, DONKER)
	ArtVorm.bx(v, 11, 0, -5, 1, 8, 9, DONKER)
	ArtVorm.bx(v, -13, 0, -6, 26, 1, 12, STAAL)
	for i in 10:
		# the top slopes down towards the viewer
		ArtVorm.bx(v, -13, 8, 4 - i, 26, 1 + int(i * 0.5), 1, STAAL_L)
	# a yellow and black edge along the front
	for x in range(-13, 13):
		ArtVorm.verf(v, x, x, 8, 8, 4, 4, GEEL if posmod(x, 4) < 2 else DONKER_D)
	# the buttons lie on the slope
	var knoppen := [GEEL, MUNT, ROZE, BLAUW, GEEL, ROOD, MUNT, BLAUW]
	var i2 := 0
	for z in [2, -1]:
		for x in [-11, -8, 6, 9]:
			var y := 9 + int((4 - z) * 0.5)
			ArtVorm.bx(v, x, y, z, 2, 1, 2, knoppen[i2 % knoppen.size()])
			i2 += 1
	# the big one: a yellow collar and a red dome
	ArtVorm.bx(v, -4, 9, -3, 8, 2, 7, GEEL)
	ArtVorm.ell(v, -0.5, 11.0, 0.0, 3.4, 3.2, 3.0, ROOD, {"ymin": 11})
	ArtVorm.verf(v, -2, -1, 13, 14, 0, 1, Color("#F7A69B"))
	# two screens
	for x in [-12, 2]:
		ArtVorm.bx(v, x + 4, 13, -6, 2, 3, 1, STAAL)
		ArtVorm.bx(v, x, 15, -7, 10, 9, 2, WIT)
		ArtVorm.verf(v, x + 1, x + 8, 16, 22, -6, -6, DONKER_D)
	# on the left one a line that climbs, on the right one a little rocket
	for k in 7:
		ArtVorm.verf(v, -11 + k, -11 + k, 16 + int(k * k / 8.0), 17 + int(k * k / 8.0), -6, -6, MUNT)
	ArtVorm.verf(v, 6, 7, 17, 20, -6, -6, WIT)
	ArtVorm.verf(v, 6, 7, 21, 21, -6, -6, ROOD)
	ArtVorm.verf(v, 5, 8, 17, 17, -6, -6, ROOD)
	return v

## Het maanwagentje: four fat wheels, a golden tub with two seats, a lamp and a
## little dish on a stick.
static func wagen(_p := {}) -> Array:
	var v: Array = []
	for x in [-8, 8]:
		for z in [-8, 6]:
			for a in range(-4, 5):
				for b in range(-4, 5):
					var af := sqrt(float(a * a + b * b))
					if af <= 4.3:
						var kl := STAAL_L if af < 1.6 else (DONKER if af < 3.2 else DONKER_D)
						ArtVorm.bx(v, x + a, 4 + b, z, 1, 1, 3, kl)
	ArtVorm.bx(v, -10, 5, -5, 21, 2, 11, STAAL)
	ArtVorm.bx(v, -10, 7, -5, 21, 4, 11, GEEL)
	ArtVorm.bx(v, -8, 9, -3, 12, 2, 7, GEEL_D)
	ArtVorm.verf(v, -10, 10, 7, 7, -5, 5, GEEL_D)
	# seats, a steering stick, a windscreen lamp
	for x in [-7, 0]:
		ArtVorm.bx(v, x, 11, -3, 4, 2, 7, ROOD)
		ArtVorm.bx(v, x - 1, 11, -3, 1, 6, 7, ROOD_D)
	ArtVorm.bx(v, 6, 11, 0, 1, 5, 1, DONKER)
	ArtVorm.bx(v, 5, 16, -1, 3, 1, 3, DONKER)
	ArtVorm.bx(v, 11, 8, -3, 1, 2, 2, Color("#FFF2B0"))
	ArtVorm.bx(v, 11, 8, 2, 1, 2, 2, Color("#FFF2B0"))
	ArtVorm.bx(v, -9, 11, -4, 1, 12, 1, STAAL)
	ArtVorm.ell(v, -8.5, 23.5, -3.5, 1.6, 3.2, 3.2, WIT, {"e": 2.4})
	ArtVorm.bx(v, -7, 23, -4, 2, 1, 1, ROOD)
	return v

## Het ruimtepak: a suit on its stand, with a glass bowl for a head — and long
## ears on it, because it is an animal's.
static func pak(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -5, 0, -5, 10, 1, 10, STAAL)
	for z in [-4, 1]:
		ArtVorm.bx(v, -2, 1, z, 5, 3, 3, ROOD)
		ArtVorm.bx(v, -2, 4, z, 4, 6, 3, WIT)
	ArtVorm.ell(v, 0.0, 14.0, -0.5, 3.8, 5.6, 5.2, WIT, {"e": 2.8, "ymin": 9})
	for z in [-7, 5]:
		ArtVorm.bx(v, -1, 9, z, 3, 8, 2, WIT)
		ArtVorm.bx(v, -1, 8, z, 3, 2, 2, ROOD)
	# the chest: a little panel with lamps
	ArtVorm.bx(v, 4, 12, -3, 1, 4, 5, STAAL)
	ArtVorm.verf(v, 4, 4, 14, 14, -2, -2, ROOD)
	ArtVorm.verf(v, 4, 4, 14, 14, 0, 0, GEEL)
	ArtVorm.verf(v, 4, 4, 12, 12, -2, 0, MUNT)
	ArtVorm.bx(v, -3, 19, -4, 7, 2, 7, GEEL)
	var bol := func(y: float) -> float: return 5.2 * sqrt(maxf(0.0, 1.0 - pow((y - 25.0) / 5.0, 2.0)))
	omwenteling(v, 0, 0, 20, 30, bol, func(x: int, y: int, z: int) -> Color:
		var q := beeldpunt(x, y, z) - Vector2(-4, -52)
		return Color("#F1FCFF") if q.length() < 3.2 else (GLAS if y > 23 else GLAS_D))
	for z in [-4, 2]:
		ArtVorm.bx(v, -1, 28, z, 2, 9, 2, WIT)
		ArtVorm.verf(v, 0, 0, 30, 35, z, z + 1, ROZE)
	return v

## De schotel: a dish that listens to space, in eight directions (`stand`): it
## turns a step at a time (`achter`).
static func schotel(p := {}) -> Array:
	var v: Array = []
	var hoek := TAU * float(int(p.get("stand", 0))) / 8.0
	ArtVorm.bx(v, -3, 0, -3, 6, 2, 6, STAAL)
	ArtVorm.bx(v, -1, 2, -1, 2, 7, 2, STAAL_L)
	var n := Vector3(cos(hoek) * 0.8, 0.6, sin(hoek) * 0.8)
	var mid := Vector3(0, 13, 0)
	for x in range(-9, 10):
		for y in range(4, 24):
			for z in range(-9, 10):
				var q := Vector3(x, y, z) - mid
				var langs := q.dot(n)
				var ver := (q - n * langs).length()
				# a shallow bowl
				if ver <= 8.2 and absf(langs - ver * ver * 0.045 + 1.0) < 0.8:
					v.append({"x": x, "y": y, "z": z, "k": ROOD if ver > 7.0 else WIT})
	for j in 7:
		var q2 := mid + n * float(j)
		ArtVorm.bx(v, q2.x, q2.y, q2.z, 1, 1, 1, ROOD if j == 6 else STAAL)
	return v

## Het klembord van de vluchtleider: a list with ticks, under his wing.
static func klembord(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -3, 0, 0, 7, 9, 1, ArtDecor.HOUT)
	ArtVorm.bx(v, -2, 1, 1, 5, 7, 1, ArtDecor.PAPIER)
	ArtVorm.bx(v, -1, 8, 1, 3, 1, 1, STAAL)
	for y in [6, 4, 2]:
		ArtVorm.verf(v, -2, -2, y, y, 1, 1, MUNT_D)
		ArtVorm.verf(v, 0, 2, y, y, 1, 1, STAAL)
	return ArtVorm.draai(v)

# ------------------------------------------------------------- het geschilderde

## A point of the glass (voxel-px, 0 = the back corner of the deck) as a room
## point: what hangs in the sky is painted flat to the viewer.
static func glas(x: float, y: float) -> Vector3:
	return Vector3(x * 0.25, -y * 0.5, -x * 0.25)

static func _schijf(p: VloerPenseel, x: float, y: float, rx: float, ry: float, boven: Color,
		onder: Color, n := 22) -> void:
	var pt: Array = []
	var kl: Array = []
	for j in n:
		var h := -PI * 0.5 + TAU * float(j) / float(n)
		pt.append(glas(x + cos(h) * rx, y + sin(h) * ry))
		kl.append(boven.lerp(onder, (sin(h) + 1.0) * 0.5))
	p.verloop(pt, kl)

## A puff of cloud BEHIND the deck: cut off along its two back edges.  The fan
## starts at its top, which sees every point of what is left.
static func _pluk(p: VloerPenseel, x: float, y: float, r: float, boven: Color, onder: Color) -> void:
	var pt: Array = []
	var kl: Array = []
	for j in 24:
		var h := -PI * 0.5 + TAU * float(j) / 24.0
		var q := Vector2(x + cos(h) * r, y + sin(h) * r * 0.82)
		q.y = minf(q.y, absf(q.x) * 0.5)
		pt.append(glas(q.x, q.y))
		kl.append(boven.lerp(onder, clampf((sin(h) + 1.0) * 0.6, 0.0, 1.0)))
	p.verloop(pt, kl)

const WOLK_LAGEN := [
	[Color("#51609F"), Color("#3B4882")],
	[Color("#7382C2"), Color("#4E5C9B")],
	[Color("#A3AFE2"), Color("#6876B4")]]

static func schilder(p: VloerPenseel, r) -> void:
	_planeet(p)
	_wolken_achter(p)
	_reling(p, r)
	_dek(p, r)
	_wolken_voor(p)

static func _planeet(p: VloerPenseel) -> void:
	# a planet with a ring, beside the nose of the rocket; the back half of the ring first
	var m := Vector2(66, -74)
	for dik in [[22.0, 5.6, Color("#E9B7A2", 0.95)], [18.5, 4.4, Color("#C98BA6", 0.95)]]:
		_ring(p, m, dik[0], dik[1], dik[2], false)
	_schijf(p, m.x, m.y, 12.0, 12.0, Color("#FFD9A6"), Color("#E58D86"))
	for band in [[-4.5, 1.4, Color("#F7B98F")], [1.0, 2.0, Color("#F2A48C")], [6.0, 1.2, Color("#D97F88")]]:
		var b := sqrt(12.0 * 12.0 - pow(band[0], 2.0)) - 0.5
		p.vlak([glas(m.x - b, m.y + band[0]), glas(m.x + b, m.y + band[0] - 1.0),
			glas(m.x + b, m.y + band[0] + band[1] - 1.0), glas(m.x - b, m.y + band[0] + band[1])], band[2])
	for dik in [[22.0, 5.6, Color("#FFD3B8")], [18.5, 4.4, Color("#E9A7B9")]]:
		_ring(p, m, dik[0], dik[1], dik[2], true)

static func _ring(p: VloerPenseel, m: Vector2, rx: float, ry: float, kl: Color, voor: bool) -> void:
	for j in 16:
		var h0 := PI * float(j) / 16.0 + (0.0 if voor else PI)
		var h1 := PI * float(j + 1) / 16.0 + (0.0 if voor else PI)
		var q: Array = []
		for w in [[h0, 1.0], [h1, 1.0], [h1, 0.86], [h0, 0.86]]:
			var e := Vector2(cos(w[0]) * rx, sin(w[0]) * ry) * float(w[1])
			e = e.rotated(-0.32)
			q.append(glas(m.x + e.x, m.y + e.y))
		p.vlak(q, kl)

## The clouds the tower sticks out of, behind the railing: three rows, the
## nearest one the lightest.  Always the same (a fixed seed).
static func _wolken_achter(p: VloerPenseel) -> void:
	var rnd := Sommen.Prng.new(20261231)
	for laag in 3:
		var kl: Array = WOLK_LAGEN[laag]
		var x := -330.0
		while x < 90.0:
			var r := 17.0 + rnd.volgende() * 13.0 - float(laag) * 2.0
			var y := absf(x) * 0.5 - 27.0 + float(laag) * 9.0 - rnd.volgende() * 9.0
			_pluk(p, x, y, r, kl[0], kl[1])
			x += r * 0.95
		x = 232.0
		while x < 420.0:
			var r2 := 18.0 + rnd.volgende() * 14.0 - float(laag) * 2.0
			_pluk(p, x, absf(x) * 0.5 - 24.0 + float(laag) * 9.0 - rnd.volgende() * 9.0, r2, kl[0], kl[1])
			x += r2 * 0.95

## ... and in front of it, over the walls of the tower under the deck.
static func _wolken_voor(p: VloerPenseel) -> void:
	var rnd := Sommen.Prng.new(831)
	for laag in 3:
		var kl: Array = WOLK_LAGEN[laag]
		for kant in [-1.0, 1.0]:
			var af := 0.0
			while af < 420.0:
				var r := 26.0 + rnd.volgende() * 12.0
				var x: float = 24.0 + kant * af
				# the front edges of the deck fall towards the corner at (24, 212)
				var rand := 212.0 - af * 0.5 + 8.0
				var y := rand + 30.0 + float(laag) * 15.0 + rnd.volgende() * 8.0 + r * 0.82
				if af < 40.0:
					y += 16.0
				_schijf(p, x, y, r, r * 0.82, kl[0], kl[1])
				_schijf(p, x, y + 46.0, r * 1.5, r * 1.3, kl[1], kl[1])
				af += r * 0.95

## The deck's own railing over the clouds: steel posts and a red and white rail.
static func _reling(p: VloerPenseel, r) -> void:
	var stukken := [["x", 0.0, float(r.d)], ["z", 0.0, 46.0], ["z", 90.0, float(r.w)]]
	for st in stukken:
		var langs_x: bool = str(st[0]) == "x"
		var q := func(t: float, y: float) -> Vector3:
			return Vector3(0, y, t) if langs_x else Vector3(t, y, 0)
		var vlak := func(a: float, b: float, y0: float, y1: float, kl: Color) -> void:
			p.vlak([q.call(a, y0), q.call(b, y0), q.call(b, y1), q.call(a, y1)], kl)
		var a: float = st[1]
		var b: float = st[2]
		vlak.call(a, b, 0.0, 2.4, DONKER.lightened(0.12))
		vlak.call(a, b, 6.2, 7.0, STAAL)
		var t := a
		while t < b - 0.5:
			vlak.call(t, t + 1.2, 2.4, 11.0, STAAL)
			t += 8.0
		vlak.call(b - 1.2, b, 2.4, 11.0, STAAL)
		t = a
		var j := 0
		while t < b - 0.01:
			vlak.call(t, minf(b, t + 4.0), 10.0, 12.6, ROOD if j % 2 == 0 else WIT)
			t += 4.0
			j += 1
	# the string of lamps from the lift house down to the corner
	var van := Vector3(46, 37, 0)
	var naar := Vector3(0.5, 13, 0)
	var vorig := van
	for j in range(1, 15):
		var u := float(j) / 14.0
		var nu := van.lerp(naar, u) - Vector3(0, 6.0 * sin(PI * u), 0)
		p.vlak([vorig, nu, nu + Vector3(0, 0.7, 0), vorig + Vector3(0, 0.7, 0)], DONKER_D)
		if j % 2 == 0 and j < 14:
			var kl: Color = [ROOD, GEEL][(j / 2) % 2]
			var s := VloerPenseel.proj(nu.x, nu.z, nu.y - 0.8)
			_schijf(p, s.x, s.y, 4.0, 4.0, Color(kl, 0.28), Color(kl, 0.28), 12)
			_schijf(p, s.x, s.y, 1.8, 1.8, kl.lightened(0.4), kl, 10)
		vorig = nu

## The markings on the deck: steel plates, the pad, the way from the lift, the
## fuel hose, warning stripes along the two front edges.
static func _dek(p: VloerPenseel, r) -> void:
	var w := float(r.w)
	var d := float(r.d)
	var naad := Color("#6F7B9A", 0.55)
	for x in range(16, int(w), 16):
		p.op_vloer(x - 0.25, x + 0.25, 0, d, naad)
	for z in range(20, int(d), 20):
		p.op_vloer(0, w, z - 0.25, z + 0.25, naad)
	# the edge where you stop
	var t := 0.0
	while t < w - 0.01:
		var b := minf(w - 1.5, t + 5.0)
		if t < w - 1.5:
			var kl: Color = GEEL_D if int(t / 5.0) % 2 == 0 else DONKER
			p.vlak([Vector3(t, 0, d - 6.0), Vector3(b, 0, d - 6.0), Vector3(b, 0, d - 1.5), Vector3(t, 0, d - 1.5)], kl)
		t += 5.0
	t = 0.0
	while t < d - 6.0:
		var b2 := minf(d - 6.0, t + 5.0)
		var kl2: Color = DONKER if int(t / 5.0) % 2 == 0 else GEEL_D
		p.vlak([Vector3(w - 6.0, 0, t), Vector3(w - 1.5, 0, t), Vector3(w - 1.5, 0, b2), Vector3(w - 6.0, 0, b2)], kl2)
		t += 5.0
	# the way from the lift to the rocket: a pale path with arrows
	var pad := Color("#C4CDE0")
	p.op_vloer(62, 74, 1, 28, pad)
	p.vlak([Vector3(62, 0, 28), Vector3(74, 0, 28), Vector3(62, 0, 40)], pad)
	p.op_vloer(50, 62, 28, 40, pad)
	for z in [8.0, 16.0, 24.0]:
		p.vlak([Vector3(64.5, 0, z), Vector3(71.5, 0, z), Vector3(68, 0, z + 4.5)], ROOD)
	p.vlak([Vector3(61, 0, 30.5), Vector3(61, 0, 37.5), Vector3(56.5, 0, 34)], ROOD)
	# the pad
	var m := Vector3(RAKET.x, 0, RAKET.y)
	p.rond(m, PAD_R + 1.0, Color("#5A6582"), "y", 40)
	for j in 20:
		var h0 := TAU * float(j) / 20.0
		var h1 := TAU * float(j + 1) / 20.0
		p.vlak([m + Vector3(cos(h0), 0, sin(h0)) * PAD_R, m + Vector3(cos(h1), 0, sin(h1)) * PAD_R,
			m + Vector3(cos(h1), 0, sin(h1)) * (PAD_R - 3.4), m + Vector3(cos(h0), 0, sin(h0)) * (PAD_R - 3.4)],
			GEEL if j % 2 == 0 else DONKER)
	p.rond(m, PAD_R - 3.4, Color("#4B5470"), "y", 40)
	p.rond(m, PAD_R - 6.0, Color("#5D6886"), "y", 40)
	p.rond(m, PAD_R - 7.4, Color("#4B5470"), "y", 40)
	# warm light from the engine
	p.rond(m, 13.0, Color("#FFB65C", 0.22), "y", 28)
	p.rond(m, 9.5, Color("#FFD27A", 0.35), "y", 24)
	# the hose from the tank to the rocket, with the light on top of it
	var route := [Vector3(17, 0, 66), Vector3(23, 0, 66), Vector3(28, 0, 63), Vector3(30, 0, 57), Vector3(31, 0, 48)]
	for k in route.size() - 1:
		_slang(p, route[k], route[k + 1], 2.0, Color(0.1, 0.12, 0.2, 0.35), 0.0)
	for k in route.size() - 1:
		_slang(p, route[k], route[k + 1], 1.5, ROOD_D, 1.0)
	for k in route.size() - 1:
		_slang(p, route[k], route[k + 1], 0.55, Color("#F7A396"), 1.8)
	# soft shadows under the furniture
	for s in [[12.0, 71.0, 10.0], [88.0, 37.0, 15.0], [42.0, 89.0, 13.0], [50.0, 10.0, 7.0], [10.0, 37.0, 9.0]]:
		p.rond(Vector3(s[0], 0, s[1]), s[2], Color(0.12, 0.14, 0.26, 0.2), "y", 20)

static func _slang(p: VloerPenseel, a: Vector3, b: Vector3, dik: float, kl: Color, y: float) -> void:
	var r := (b - a).normalized()
	var n := Vector3(-r.z, 0, r.x) * dik
	var op := Vector3(0, y, 0)
	p.vlak([a - n + op, b - n + op, b + n + op, a + n + op], kl)
	p.rond(b + op, dik, kl, "y", 10)
	p.rond(a + op, dik, kl, "y", 10)

# ------------------------------------------------------------ het levende deel

const LICHT := [Color("#7CF0C4"), Color("#9FB6FF"), Color("#F0A6E6")]
const ACHTER_LAMPEN := 8

static func achter(laag: AchterLaag, _r, t: float) -> void:
	_noorderlicht(laag, t)
	_satelliet(laag, t)
	# the dish on the lift house looks another way every second and a half
	laag.model("raketbasis_schotel", Vector3(66, 40, -7), {"stand": [0, 1, 2, 1, 0, 7][int(t / 1.5) % 6]})
	_windzak(laag, t)
	laag.model("raketbasis_toren", Vector3(TOREN.x, 0, TOREN.y))
	# lamps run up the tower, towards the sky
	var kop := fmod(t * 5.0 + 3.0, float(ACHTER_LAMPEN) + 5.0)
	for i in ACHTER_LAMPEN:
		var af := kop - float(i)
		var aan := clampf(1.0 - af * 0.3, 0.0, 1.0) if af >= 0.0 else 0.0
		var q := laag.punt(Vector3(TOREN.x + 5.0, 7.0 + 10.0 * float(i), TOREN.y + 5.0))
		if aan > 0.05:
			laag.draw_circle(q, 7.0, Color(1.0, 0.82, 0.35, 0.30 * aan))
		laag.draw_circle(q, 2.4, Color("#7A5B45").lerp(Color("#FFE28A"), aan))
	# the red one on top winks slowly
	var top := laag.punt(Vector3(TOREN.x, 93, TOREN.y))
	var rood := 0.35 + 0.65 * (0.5 + 0.5 * cos(t * 2.6))
	laag.draw_circle(top, 10.0, Color(1.0, 0.35, 0.3, 0.28 * rood))
	laag.draw_circle(top, 3.0, Color("#FF6B5E").lightened(0.4 * rood))

## Three curtains of light that wave over the clouds.  One call per curtain: a
## strip of triangles, bright along its lower edge, gone at the top.
static func _noorderlicht(laag: AchterLaag, t: float) -> void:
	for k in 3:
		var pt := PackedVector2Array()
		var kl := PackedColorArray()
		var ix := PackedInt32Array()
		var c: Color = LICHT[k]
		var n := 32
		for j in n + 1:
			var u := float(j) / float(n)
			var x := lerpf(-300.0, 330.0, u)
			var golf := sin(u * 7.0 + t * 0.35 + float(k) * 1.9) * 15.0 + sin(u * 17.0 - t * 0.5 + float(k)) * 5.0
			# low on the left, over the lift house on the right: that is painted under it
			var onder := -52.0 - float(k) * 27.0 + golf * 0.8 + absf(minf(x, 0.0)) * 0.14 - 34.0 * smoothstep(10.0, 120.0, x)
			var hoog := 44.0 + 14.0 * sin(u * 11.0 + t * 0.6 + float(k) * 2.2)
			var a := (0.34 + 0.16 * sin(u * 23.0 + t * 0.9 + float(k))) * sin(PI * clampf(u, 0.0, 1.0))
			pt.append(Vector2(x, onder))
			kl.append(Color(c, 0.0))
			pt.append(Vector2(x, onder - 7.0))
			kl.append(Color(c, a))
			pt.append(Vector2(x + 5.0, onder - hoog))
			kl.append(Color(c, 0.0))
			if j > 0:
				var b := j * 3
				ix.append_array([b - 3, b, b + 1, b - 3, b + 1, b - 2, b - 2, b + 1, b + 2, b - 2, b + 2, b - 1])
		RenderingServer.canvas_item_add_triangle_array(laag.get_canvas_item(), ix, pt, kl)

## A satellite crosses the sky now and then, blinking.
static func _satelliet(laag: AchterLaag, t: float) -> void:
	var u := fmod(t + 9.0, 26.0) / 14.0
	if u > 1.0:
		return
	var m := Vector2(lerpf(-190.0, 210.0, u), -118.0 - 22.0 * sin(PI * u))
	laag.draw_rect(Rect2(m - Vector2(2, 2), Vector2(4, 4)), WIT)
	for k in [-1.0, 1.0]:
		laag.draw_line(m + Vector2(k * 2.0, 0), m + Vector2(k * 4.0, 0), STAAL_L, 1.0)
		laag.draw_rect(Rect2(m + Vector2(k * 7.5 - 3.5, -2.0), Vector2(7, 4)), BLAUW)
	if fmod(t, 1.0) < 0.5:
		laag.draw_circle(m + Vector2(0, -3), 1.4, Color("#FF6B5E"))

## The windsock at the back railing: five rings of cloth that swing in the wind.
static func _windzak(laag: AchterLaag, t: float) -> void:
	var voet := Vector3(30, 0, 1)
	var a := laag.punt(voet)
	var b := laag.punt(voet + Vector3(0, 33, 0))
	laag.draw_line(a, b, STAAL_L, 2.4)
	laag.draw_circle(b, 2.4, GEEL)
	var p := b + Vector2(1, 4)
	var hoek := 0.32 + 0.16 * sin(t * 1.3)
	var maat := 6.0
	for j in 5:
		var h := hoek + 0.16 * sin(t * 2.4 - float(j) * 0.9)
		var q := p + Vector2(cos(h), sin(h)) * 7.0
		var n0 := Vector2(0, maat)
		var n1 := Vector2(0, maat - 0.8)
		laag.draw_colored_polygon(PackedVector2Array([p - n0, q - n1, q + n1, p + n0]),
			ROOD if j % 2 == 0 else WIT)
		p = q
		maat -= 0.8

# ------------------------------------------------------------------- personeel

static func personeel() -> Array:
	return [{"id": "p_vluchtleider", "kamer": ID, "kind": "gans", "vacht": "gans_maan", "pak": "vluchtleider",
		"x": 102, "z": 62, "kijk": -1, "doet": ["kijk", "tril", "kijk"],
		"prop": [{"n": "raketbasis_klembord", "dx": 8, "dz": 0, "y": 7, "d": 0.6}]}]

static func pakken() -> Dictionary:
	return {"vluchtleider": [["jas", {"kl": Color("#4A68A8"), "bies": GEEL}], ["koptelefoon", {}]]}

static func vachten() -> Dictionary:
	return {"gans_maan": {"b": Color("#CBD6F2"), "d": Color("#A3B1DA"), "e": Color("#F6A957"),
		"l": Color("#F0F4FF")}}

static func sfeer() -> String:
	return "wind"
