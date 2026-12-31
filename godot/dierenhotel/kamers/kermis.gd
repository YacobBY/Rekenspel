class_name KamerKermis
extends RefCounted
## Kermis 🎡 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## A fair on the roof at night (`nacht`: `scenes/vloer.gd` draws the sky, the deck,
## the railing, the two gates).  In a Chrome tab the camera shows only 56 voxel-px
## over the back corner of the floor (`World.WAND_ZICHT`), so what is tall stands
## FORWARD along its wall, and the back corner stays open: the signs of the two
## gates (70 and 92 units wide) fit there side by side, on their gates.  The big thing is the Ferris wheel on the right: its rim,
## spokes and cabins turn in `achter`, its front legs and the boarding deck are
## the model `kermis_rad`, so a guest walks in front of it.  The three high
## strikers of `games/kopvanjut` stand in a row along the left railing in the
## colours they have in the game's picture; a carousel horse, a popcorn cart and
## balloons stand round the open middle.

const ID := "kermis"
const NAMEN: Array[String] = ["kermis_jut", "kermis_rad", "kermis_bakje", "kermis_popcorn",
	"kermis_paard", "kermis_ballonnen"]

const ROOD := Color("#E8695F")
const ROOD_D := Color("#C44F49")
const ROOM := Color("#FFF3DC")
const TURKOOIS := Color("#57BDB0")
const PAARS := Color("#A288D6")
const BLAUW := Color("#7FB4EC")
const GEEL := Color("#FFD85A")
const GOUD := Color("#F2C14E")
const GOUD_D := Color("#D29A33")
const KOKER := Color("#3A3560")
const WIT := Color("#FFFBF4")
const ROZE := Color("#F7A3BC")

## The strikers' colours, in the order of the game's towers.
const JUT := [ROOD, TURKOOIS, PAARS]
const BAKJES := [ROOD, GEEL, TURKOOIS, PAARS]

# ---- the wheel, in the plane z = RAD_Z
const RAD_M := Vector2(72.0, 35.0)          ## x and height of the hub
const RAD_R := 25.0
const RAD_Z := 7.0
const RAD_BAKJES := 8
const RAD_RONDE := 44.0                     ## seconds a round
# ---- the coaster far behind the railing, in voxel-px of the room
const BAAN_VAN := -560.0
const BAAN_TOT := 560.0

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Kermis", "icoon": "🎡", "w": 112, "d": 98,
		"wand": 54, "vloer": "hout", "loop": 1.5, "etage": 4, "erf": true, "nacht": true, "hek_x": 0, "hek_z": 0,
		"kern": [-76, 86],
		"deuren": [{"naar": "dakterras", "wand": "z", "at": 14, "breed": 12, "poort": true}, {"naar": "circus", "wand": "x", "at": 18, "breed": 12, "poort": true}],
		"kleuren": {"vloer": [Color("#B98CA6"), Color("#AD819C"), Color("#B98CA6"), Color("#9F7591")]},
		"schilder": Callable(KamerKermis, "schilder"),
		"achter": Callable(KamerKermis, "achter"),
		"leven": [{"soort": "noot", "x": 60, "z": 88, "y": 40, "elke": 46},
			{"soort": "vonk", "x": 97, "z": 50, "y": 25, "elke": 22, "kl": Color("#FFF3C4")}],
		# the wheel with its boarding deck, the row of strikers with their pads
		"mijd": [{"x0": 46, "x1": 84, "z0": 0, "z1": 22}, {"x0": 8, "x1": 20, "z0": 48, "z1": 81}],
		"decor": [{"n": "kermis_rad", "x": 72, "z": 12},
			{"n": "kermis_jut", "x": 7, "z": 54, "params": {"kl": 0}},
			{"n": "kermis_jut", "x": 7, "z": 65, "params": {"kl": 1}},
			{"n": "kermis_jut", "x": 7, "z": 76, "params": {"kl": 2}},
			{"n": "kermis_paard", "x": 60, "z": 87},
			{"n": "kermis_popcorn", "x": 97, "z": 50},
			{"n": "kermis_ballonnen", "x": 104, "z": 90}]}

static func tabel() -> Dictionary:
	return {
		"kermis_jut": Callable(KamerKermis, "jut"),
		"kermis_rad": Callable(KamerKermis, "rad"),
		"kermis_bakje": Callable(KamerKermis, "bakje"),
		"kermis_popcorn": Callable(KamerKermis, "popcorn"),
		"kermis_paard": Callable(KamerKermis, "paard"),
		"kermis_ballonnen": Callable(KamerKermis, "ballonnen"),
	}

# ------------------------------------------------------------------ de modellen

## A box of which only the sides the camera sees are there (+x, +z and the top):
## a big hollow thing costs the baker a fifth of a massive one.
static func _doos(v: Array, x: int, y: int, z: int, w: int, h: int, d: int, kl: Color, dak := false) -> void:
	ArtVorm.bx(v, x, y, z + d - 1, w, h, 1, kl)
	ArtVorm.bx(v, x + w - 1, y, z, 1, h, d - 1, kl)
	if dak:
		ArtVorm.bx(v, x, y + h - 1, z, w - 1, 1, d - 1, kl)

## A high striker, its lamps toward the room (+x): a red pad in front, six lamps
## up the tower, a gold bell on top.
static func jut(p := {}) -> Array:
	var kl: Color = JUT[posmod(int(p.get("kl", 0)), 3)]
	var v: Array = []
	ArtVorm.bx(v, -4, 0, -5, 15, 2, 11, ArtDecor.HOUT_D)
	ArtVorm.bx(v, -3, 2, -4, 5, 38, 9, kl)
	# a light band on both edges, so the tower is a frame
	ArtVorm.verf(v, 1, 1, 2, 39, -4, -4, ROOM)
	ArtVorm.verf(v, 1, 1, 2, 39, 4, 4, ROOM)
	ArtVorm.verf(v, -3, 1, 2, 39, 4, 4, ROOM)
	ArtVorm.verf(v, -2, 0, 2, 39, 4, 4, kl.lightened(0.18))
	for j in 6:
		var y := 5 + j * 6
		ArtVorm.verf(v, 1, 1, y - 1, y + 4, -3, 3, KOKER)
		ArtVorm.verf(v, 1, 1, y, y + 3, -1, 1, GEEL)
		ArtVorm.verf(v, 1, 1, y + 1, y + 2, -2, 2, GEEL)
		ArtVorm.verf(v, 1, 1, y + 2, y + 2, 0, 1, Color("#FFF6CF"))
	# the crown and the bell: a round shoulder, a wide mouth, a knob
	ArtVorm.bx(v, -4, 40, -5, 7, 2, 11, ROOM)
	ArtVorm.ell(v, -1, 43, 0, 4.4, 0.6, 4.4, GOUD_D, {"e": 2.2})
	ArtVorm.ell(v, -1, 44, 0, 3.0, 5.0, 3.0, GOUD, {"e": 3.4, "ymin": 43})
	ArtVorm.ell(v, -1, 49.6, 0, 1.2, 1.0, 1.2, ROOD, {"e": 2.0})
	# the pad
	ArtVorm.ell(v, 7, 2, 0, 3.2, 2.0, 3.6, ROOD_D, {"e": 3.0, "ymin": 2})
	ArtVorm.ell(v, 7, 4, 0, 2.4, 1.0, 2.8, ROOD, {"e": 3.0, "ymin": 4})
	return v

## The front legs of the Ferris wheel, its axle and the boarding deck.  Anchor:
## the floor under the hub.
static func rad(_p := {}) -> Array:
	var v: Array = []
	var h := RAD_M.y
	for s in [-1.0, 1.0]:
		ArtVorm.hals(v, 0.0, h, 16.0 * s, 1.0, 0.0, 1.4, 1.2, ROOM)
	ArtVorm.bx(v, -10, 17, -1, 21, 2, 2, ROOM)
	ArtVorm.bx(v, -19, 0, -3, 6, 2, 6, ArtDecor.HOUT_D)
	ArtVorm.bx(v, 14, 0, -3, 6, 2, 6, ArtDecor.HOUT_D)
	ArtVorm.ell(v, 0, h, 1, 4.2, 4.2, 2.0, ROOD, {"e": 2.2})
	ArtVorm.ell(v, 0, h, 3, 2.2, 2.2, 1.0, GEEL, {"e": 2.2})
	# the boarding deck: a red runner up two steps between gold posts
	ArtVorm.bx(v, -8, 0, 1, 17, 3, 5, ArtDecor.HOUT)
	ArtVorm.bx(v, -8, 0, 6, 17, 1, 3, ArtDecor.HOUT)
	ArtVorm.bx(v, -3, 3, 1, 7, 1, 5, ROOD)
	ArtVorm.bx(v, -3, 1, 6, 7, 1, 3, ROOD)
	for x in [-8, 8]:
		ArtVorm.bx(v, x, 3, 5, 1, 6, 1, GOUD)
		ArtVorm.bx(v, x, 9, 5, 1, 1, 1, GEEL)
	return v

## A cabin of the wheel, hanging from its anchor's height + 11, with somebody in it.
static func bakje(p := {}) -> Array:
	var i := int(p.get("kl", 0))
	var kl: Color = BAKJES[posmod(i, BAKJES.size())]
	var v: Array = []
	ArtVorm.bx(v, -4, 0, -3, 9, 4, 7, kl)
	ArtVorm.verf(v, -4, 4, 2, 2, -3, 3, ROOM)
	for x in [-4, 4]:
		ArtVorm.bx(v, x, 4, 3, 1, 5, 1, ROOM)
		ArtVorm.bx(v, x, 4, -3, 1, 5, 1, ROOM)
	ArtVorm.bx(v, -5, 9, -4, 11, 1, 9, kl.lightened(0.1))
	ArtVorm.bx(v, -3, 10, -2, 7, 1, 5, kl)
	# the passenger: a head with ears, every cabin another one
	if i % 4 != 3:
		var k: Color = [Color("#F0B070"), WIT, Color("#B98A62")][i % 3]
		ArtVorm.bx(v, -1, 4, -1, 4, 3, 4, k)
		ArtVorm.bx(v, -1, 7, -1, 1, 1, 1, k.darkened(0.12))
		ArtVorm.bx(v, -1, 7, 2, 1, 1, 1, k.darkened(0.12))
		ArtVorm.verf(v, 2, 2, 5, 5, 0, 0, KOKER)
		ArtVorm.verf(v, 1, 1, 5, 5, 2, 2, KOKER)
	return v

## The popcorn cart: a striped tray, a glass box half full, a red and white roof
## and a big paper cup on top that says what is sold here.
static func popcorn(_p := {}) -> Array:
	var v: Array = []
	# the wheels
	for z in [-7, 6]:
		ArtVorm.ell(v, -5, 3, z, 3.0, 3.0, 0.5, GOUD_D, {"e": 2.0, "ymin": 0})
		ArtVorm.ell(v, 5, 3, z, 3.0, 3.0, 0.5, GOUD_D, {"e": 2.0, "ymin": 0})
	_doos(v, -8, 3, -6, 17, 8, 12, ROOM)
	for x in range(-8, 9):
		ArtVorm.verf(v, x, x, 3, 10, 5, 5, ROOD if posmod(x, 4) < 2 else ROOM)
	for z in range(-6, 6):
		ArtVorm.verf(v, 8, 8, 3, 10, z, z, ROOD if posmod(z, 4) < 2 else ROOM)
	ArtVorm.bx(v, -9, 11, -7, 19, 1, 14, GOUD)
	# the popcorn behind the glass: a bumpy heap
	for x in range(-7, 8):
		for z in range(-5, 5):
			var h := 3 + (Sommen.hash2(x * 4, z * 4) & 1) + (2 if absi(x) < 4 and absi(z) < 3 else 0)
			ArtVorm.bx(v, x, 12, z, 1, h, 1, Color("#FFEFB8") if (x + z) & 1 == 0 else Color("#FFF8DE"))
	for x in [-8, 8]:
		for z in [-6, 5]:
			ArtVorm.bx(v, x, 12, z, 1, 9, 1, GOUD)
	# the roof
	for j in 3:
		for x in range(-10 + j * 3, 11 - j * 3):
			ArtVorm.bx(v, x, 21 + j, -8 + j * 2, 1, 1, 16 - j * 4, ROOD if posmod(x, 6) < 3 else ROOM)
	# the cup
	for y in 5:
		var r := 2.2 + float(y) * 0.28
		ArtVorm.ell(v, 0, 24 + y, 0, r, 0.5, r, ROOD if y != 2 else ROOM, {"e": 2.4})
	ArtVorm.ell(v, 0, 29.6, 0, 3.6, 2.0, 3.6, Color("#FFF3C4"), {"e": 2.0})
	ArtVorm.bx(v, 1, 31, 0, 2, 1, 2, WIT)
	return v

## A carousel horse on its gold pole, under a little striped roof.
static func paard(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.ell(v, 0, 1, 0, 11.4, 0.6, 9.4, ROOD, {"e": 2.4})
	ArtVorm.bx(v, -9, 0, -7, 19, 1, 15, ROOD_D)
	ArtVorm.ell(v, 0, 2, 0, 9.6, 0.6, 7.8, ROOM, {"e": 2.4})
	ArtVorm.bx(v, 0, 3, 0, 1, 34, 1, GOUD)
	# legs in a gallop
	for q in [[-6, 6, -2, -2], [-5, 7, 2, -1], [4, 7, -2, 2], [5, 6, 2, 1]]:
		ArtVorm.bx(v, q[0], q[1], q[2], 2, 5, 2, WIT)
		ArtVorm.bx(v, int(q[0]) + int(q[3]), int(q[1]) - 2, q[2], 2, 2, 2, WIT)
		ArtVorm.bx(v, int(q[0]) + int(q[3]), int(q[1]) - 3, q[2], 2, 1, 2, GOUD)
	ArtVorm.ell(v, -0.5, 13.5, 0, 7.4, 4.0, 3.6, WIT, {"e": 2.4})
	ArtVorm.hals(v, 5.0, 14.0, 9.0, 21.0, 0.0, 3.0, 2.4, WIT)
	ArtVorm.ell(v, 11.0, 21.5, 0, 3.6, 2.3, 2.0, WIT, {"e": 2.4})
	ArtVorm.bx(v, 13, 20, -1, 2, 2, 3, Color("#F3DCD2"))
	ArtVorm.bx(v, 8, 24, -2, 2, 2, 1, WIT)
	ArtVorm.bx(v, 8, 24, 2, 2, 2, 1, WIT)
	ArtVorm.verf(v, 10, 12, 22, 22, 2, 3, KOKER)
	# mane and tail
	for j in 8:
		ArtVorm.bx(v, 3 + j / 2, 16 + j, -1, 3, 2, 3, ROZE if j % 2 == 0 else ROZE.darkened(0.1))
	ArtVorm.hals(v, -7.0, 15.0, -11.0, 8.0, 0.0, 1.6, 1.4, ROZE)
	# saddle and bridle
	ArtVorm.verf(v, -3, 3, 15, 18, -5, 5, BLAUW)
	ArtVorm.verf(v, -3, -3, 12, 18, -5, 5, GOUD)
	ArtVorm.verf(v, 3, 3, 12, 18, -5, 5, GOUD)
	ArtVorm.verf(v, 11, 11, 19, 24, -4, 4, ROOD)
	# the roof: a flat cone of wedges, a gold ball on top
	for y in 5:
		var r := 10.5 - float(y) * 2.2
		var n0 := v.size()
		ArtVorm.ell(v, 0, 36 + y, 0, r, 0.5, r * 0.86, ROOM, {"e": 2.0})
		for i in range(n0, v.size()):
			var a := atan2(float(v[i]["z"]), float(v[i]["x"]))
			if posmod(int(floor((a + PI) / TAU * 12.0)), 2) == 0:
				v[i]["k"] = ROOD
	ArtVorm.ell(v, 0, 42, 0, 1.6, 1.6, 1.6, GOUD, {"e": 2.0})
	return v

## A bunch of balloons on a present as their weight.
static func ballonnen(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -3, 0, -3, 7, 5, 7, BLAUW)
	ArtVorm.verf(v, 0, 0, 0, 5, -3, 3, WIT)
	ArtVorm.verf(v, -3, 3, 0, 5, 0, 0, WIT)
	ArtVorm.bx(v, -1, 5, -1, 3, 1, 3, WIT)
	for b in [[0, 34, 0, ROOD], [-6, 28, 3, GEEL], [6, 29, -2, TURKOOIS], [1, 25, 6, PAARS], [-3, 24, -5, ROZE], [6, 22, 4, BLAUW]]:
		for j in range(6, int(b[1]) - 3):
			var f := float(j - 6) / float(int(b[1]) - 9)
			ArtVorm.bx(v, float(b[0]) * f, j, float(b[2]) * f, 1, 1, 1, Color("#D9CFE6"))
		ArtVorm.ell(v, b[0], b[1], b[2], 3.9, 4.6, 3.9, b[3], {"e": 2.1})
		ArtVorm.verf(v, int(b[0]) + 1, int(b[0]) + 2, int(b[1]) + 1, int(b[1]) + 2, int(b[2]) + 2, int(b[2]) + 4, (b[3] as Color).lightened(0.4))
	return v

# ---------------------------------------------------------------- het schilderen

## On the deck: a painted ring in the open middle and pools of warm light under
## the lamps, once.
static func schilder(p: VloerPenseel, _r) -> void:
	var m := Vector3(62.0, 0.0, 50.0)
	p.rond(m, 25.0, Color("#E9C06A"), "y", 36)
	p.rond(m, 23.6, Color("#C9A9BE"), "y", 36)
	for j in 16:
		var a := TAU * float(j) / 16.0
		var b := TAU * float(j + 1) / 16.0
		p.vlak([m, m + Vector3(cos(a), 0, sin(a)) * 23.0, m + Vector3(cos(b), 0, sin(b)) * 23.0],
			Color("#CE6F72") if j % 2 == 0 else Color("#DCC3B6"))
	p.rond(m, 10.0, Color("#E9C06A"), "y", 24)
	p.rond(m, 8.6, Color("#5C4C7C"), "y", 24)
	for j in 5:
		var a := -PI * 0.25 + TAU * float(j) / 5.0
		var punt := m + Vector3(cos(a), 0, sin(a)) * 7.4
		var l := m + Vector3(cos(a - 0.63), 0, sin(a - 0.63)) * 3.2
		var r2 := m + Vector3(cos(a + 0.63), 0, sin(a + 0.63)) * 3.2
		p.vlak([l, punt, r2, m], Color("#FFE28A"))
	for w in [[22.0, 66.0, 24.0], [72.0, 26.0, 22.0], [92.0, 62.0, 24.0], [26.0, 26.0, 20.0], [60.0, 90.0, 18.0], [26.0, 6.0, 14.0]]:
		_licht(p, Vector3(w[0], 0, w[1]), w[2], Color("#FFDF9A"), 0.34)

## A pool of light on the floor, fading out.
static func _licht(p: VloerPenseel, m: Vector3, r: float, kl: Color, sterk: float) -> void:
	for j in 20:
		var a := TAU * float(j) / 20.0
		var b := TAU * float(j + 1) / 20.0
		p.verloop([m, _op_dek(m + Vector3(cos(a), 0, sin(a)) * r), _op_dek(m + Vector3(cos(b), 0, sin(b)) * r)],
			[Color(kl, sterk), Color(kl, 0.0), Color(kl, 0.0)])

static func _op_dek(q: Vector3) -> Vector3:
	return Vector3(clampf(q.x, 0.0, 111.0), 0.0, clampf(q.z, 0.0, 97.0))

# ------------------------------------------------------------------ wat er leeft

static func achter(laag: AchterLaag, _r, t: float) -> void:
	_vuurwerk(laag, t)
	_achtbaan(laag, t)
	_reuzenrad(laag, t)
	_ballon(laag, t)

## The foot of the sky behind the railing: the deck's two back edges on the glass.
static func _rand(x: float) -> float:
	return absf(x) * 0.5

static func _baan(x: float) -> float:
	return minf(_rand(x), 104.0) - 50.0 - 32.0 * cos((x + 130.0) / 290.0 * TAU)

## A roller coaster far away: its track runs behind everything, three cars on it.
static func _achtbaan(laag: AchterLaag, t: float) -> void:
	var spoor := PackedVector2Array()
	var palen := PackedVector2Array()
	var x := BAAN_VAN
	while x <= BAAN_TOT:
		spoor.append(Vector2(x, _baan(x)))
		if posmod(int(x - BAAN_VAN), 21) == 0:
			# over the railing they end behind it, beside the deck they go down into the night
			palen.append(Vector2(x, _baan(x)))
			palen.append(Vector2(x, maxf(_baan(x), _rand(x) - 23.0) if x > -196.0 and x < 224.0 else _rand(x) + 160.0))
		x += 7.0
	laag.draw_multiline(palen, Color("#37427F"), 1.5)
	laag.draw_polyline(spoor, Color("#6B74B8"), 3.0)
	laag.draw_polyline(spoor, Color("#8C95D2"), 1.0)
	# at t = 0 the train stands on the left hill
	var kop := BAAN_VAN + fposmod(395.0 + t * 58.0, BAAN_TOT - BAAN_VAN + 60.0)
	for j in 3:
		var a := kop - float(j) * 13.0
		if a < BAAN_VAN or a > BAAN_TOT:
			continue
		var q := Vector2(a, _baan(a))
		laag.draw_set_transform(q, atan2(_baan(a + 3.0) - _baan(a - 3.0), 6.0))
		laag.draw_rect(Rect2(-5.5, -7.0, 11.0, 6.0), [ROOD, GEEL, TURKOOIS][j])
		laag.draw_rect(Rect2(-2.5, -11.0, 4.0, 4.0), [WIT, Color("#F0B070"), Color("#B98A62")][j])
		laag.draw_set_transform(Vector2.ZERO)

static func _op_rad(a: float, r: float, z: float) -> Vector3:
	return Vector3(RAD_M.x + cos(a) * r, RAD_M.y + sin(a) * r, z)

static func _reuzenrad(laag: AchterLaag, t: float) -> void:
	var draai := t * TAU / RAD_RONDE + 0.2
	# the back legs
	laag.lijn(Vector3(RAD_M.x, RAD_M.y, 2), Vector3(RAD_M.x - 15.0, 0, 2), Color("#A89BB8"), 4.0)
	laag.lijn(Vector3(RAD_M.x, RAD_M.y, 2), Vector3(RAD_M.x + 15.0, 0, 2), Color("#A89BB8"), 4.0)
	_velg(laag, RAD_Z - 3.0, Color("#B98AA8"), Color("#8F6C95"), draai)
	for i in RAD_BAKJES:
		var a := draai + TAU * float(i) / float(RAD_BAKJES)
		var q := _op_rad(a, RAD_R, RAD_Z)
		laag.model("kermis_bakje", q - Vector3(0, 11, 0), {"kl": i % 4})
	_velg(laag, RAD_Z + 3.0, Color("#FFD9E2"), ROOM, draai)
	# the lamps on the rim run round
	var loop := int(t * 5.0)
	for i in 24:
		var a := draai + TAU * (float(i) + 0.5) / 24.0
		var aan := posmod(i - loop, 3) != 0
		laag.blokje(_op_rad(a, RAD_R, RAD_Z + 3.0), 2.0 if aan else 1.5, GEEL if aan else Color("#C98F56"))

static func _velg(laag: AchterLaag, z: float, kl: Color, spaak: Color, draai: float) -> void:
	var rond := PackedVector2Array()
	var binnen := PackedVector2Array()
	for j in 41:
		var a := TAU * float(j) / 40.0
		rond.append(laag.punt(_op_rad(a, RAD_R, z)))
		binnen.append(laag.punt(_op_rad(a, RAD_R * 0.55, z)))
	var spaken := PackedVector2Array()
	for i in RAD_BAKJES:
		var a := draai + TAU * float(i) / float(RAD_BAKJES)
		spaken.append(laag.punt(Vector3(RAD_M.x, RAD_M.y, z)))
		spaken.append(laag.punt(_op_rad(a, RAD_R, z)))
	laag.draw_multiline(spaken, spaak, 1.8)
	laag.draw_polyline(binnen, spaak, 1.8)
	laag.draw_polyline(rond, kl, 3.6)

## Now and then somebody lets go of a balloon.
static func _ballon(laag: AchterLaag, t: float) -> void:
	var f := fposmod(t + 5.0, 19.0) / 19.0
	var q := Vector2(-142.0 + sin(f * 9.0) * 9.0 + f * 40.0, 60.0 - f * 350.0)
	laag.draw_line(q + Vector2(0, 7), q + Vector2(sin(f * 14.0) * 2.0, 19.0), Color(1, 1, 1, 0.6), 1.0)
	laag.draw_circle(q, 7.0, ROOD)
	laag.draw_circle(q + Vector2(-2.2, -2.4), 2.2, Color(1, 1, 1, 0.55))

## A rocket every so often: a ring of sparks that opens and fades.
static func _vuurwerk(laag: AchterLaag, t: float) -> void:
	var ronde := int(t / 7.0)
	var f := fposmod(t, 7.0) - 3.0
	if f < 0.0 or f > 1.6:
		return
	var m := Vector2([-128.0, 24.0, 150.0, -50.0][ronde % 4], [-34.0, -110.0, -40.0, -160.0][ronde % 4])
	var kl: Color = [GEEL, ROZE, TURKOOIS, BLAUW][ronde % 4]
	var r := 46.0 * (1.0 - pow(1.0 - f / 1.6, 3.0))
	for j in 18:
		var a := TAU * float(j) / 18.0
		var s := r if j % 2 == 0 else r * 0.6
		var q := m + Vector2(cos(a), sin(a)) * s + Vector2(0, f * f * 9.0)
		laag.draw_rect(Rect2(q - Vector2(1.5, 1.5), Vector2(3, 3)), Color(kl, clampf(1.7 - f * 1.1, 0.0, 1.0)))

# ------------------------------------------------------------------ wie er werkt

static func personeel() -> Array:
	return [{"id": "p_kermisbaas", "kamer": ID, "kind": "vos", "vacht": "vos_kermis", "pak": "kermisbaas",
		"x": 32, "z": 38, "kijk": 1, "spel": ["kopvanjut"], "doet": ["kijk", "blij", "kwispel"]}]

## A striped jacket with a bow tie and a straw boater.
static func pakken() -> Dictionary:
	return {"kermisbaas": [["jas", {"kl": ROOD, "stip": WIT, "bies": WIT}], ["strikje", {"kl": GOUD}], ["strohoed", {}]]}

static func vachten() -> Dictionary:
	return {"vos_kermis": {"b": Color("#C98B5A"), "d": Color("#A56C41"), "e": Color("#6B4631"), "l": Color("#FBEBD6")}}

static func sfeer() -> String:
	return "speeldoos"
