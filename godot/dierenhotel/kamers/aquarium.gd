class_name KamerAquarium
extends RefCounted
## Aquarium 🐠 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## An old submarine at the bottom of the sea: brass frames with rivets, sand on
## the floor, and both walls are one glass tank that lights the room.  Round it
## the dark deep (`lucht`), where a whale glides along the roof.  Fish swim the
## whole way round: over the left wall, behind the rock in the corner, along the
## back wall — so they are drawn in `achter`, and so is the brass they pass
## behind.

const ID := "aquarium"
const NAMEN: Array[String] = ["aquarium_peilglas", "aquarium_aaibak", "aquarium_schat",
	"aquarium_helm", "aquarium_kwallamp", "aquarium_koraal", "aquarium_waaier", "aquarium_rots",
	"aquarium_vis", "aquarium_schildpad", "aquarium_kwal", "aquarium_emmer"]

const W := 106
const D := 92
const HOOG := 54
const DEUR := 40          ## the door to the liftkamer, 12 wide, in the left wall

# brass, the sea and the reef
const MESSING := Color("#C9985A")
const MESSING_L := Color("#EBC98C")
const MESSING_D := Color("#94683C")
const KOPER := Color("#F0BE55")
const KOPER_D := Color("#CB9234")
const STAAL := Color("#54809A")
const METAAL := Color("#DCE3EA")
const ZAND := Color("#E6D6AE")
const ZAND_D := Color("#CDB98C")
const GLAS := Color("#D6F1F5")
const GLAS_D := Color("#A9DCE8")
const WATER := Color("#58B9DC")
const WATER_D := Color("#3A9AC4")
const ROTS := Color("#7D8FA6")
const ROTS_D := Color("#64768E")
const ROTS_L := Color("#9DAFC2")
const ROZE := Color("#F48FB1")
const ROZE_L := Color("#FFC1D4")
const ORANJE := Color("#FF9E5E")
const ORANJE_D := Color("#E67B3E")
const GEEL := Color("#FFD666")
const PAARS := Color("#A98BE0")
const PAARS_D := Color("#8567C4")
const WIER := Color("#5DB37E")
const WIER_D := Color("#3E8F6A")
const WIT := Color("#FFFBF4")
const OOG := Color("#33303F")

## The five kinds of fish: body, stripe, fins, half height, half thickness.
const VISSEN := [
	[Color("#FF9544"), Color("#FFFBF4"), Color("#E8702A"), 3.4, 2.0],
	[Color("#4F7FE8"), Color("#2F50B0"), Color("#FFD24D"), 3.6, 1.7],
	[Color("#FFD958"), Color("#FFF6D8"), Color("#F0A93A"), 4.8, 1.6],
	[Color("#F49AC1"), Color("#FFE3EE"), Color("#D86C9F"), 4.2, 3.6],
	[Color("#5CCFB0"), Color("#E9FFF6"), Color("#2F9E8B"), 3.0, 1.8],
]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Aquarium", "icoon": "🐠", "w": W, "d": D,
		"wand": HOOG, "vloer": "tegel", "loop": 1.5, "etage": -2,
		"kern": [-76, 82],
		"deuren": [{"naar": "liftkamer", "wand": "x", "at": DEUR, "breed": 12}],
		"kleuren": {"vloer": [Color("#D9CFAF"), Color("#D0C5A3")],
			"wand": [Color("#2C7FA8"), Color("#2C7FA8"), Color("#3C93BA"), Color("#3C93BA")],
			"top": MESSING_L, "plint": MESSING_D,
			"lucht": [Color("#1D5F8A"), Color("#0B2646")]},
		"schilder": Callable(KamerAquarium, "schilder"),
		"achter": Callable(KamerAquarium, "achter"),
		"leven": [{"soort": "bubbel", "x": 44, "z": 22, "y": 34, "elke": 26},
			{"soort": "bubbel", "x": 26, "z": 82, "y": 14, "elke": 40}],
		"mijd": [{"x0": 33, "x1": 59, "z0": 8, "z1": 34}, {"x0": 73, "x1": 102, "z0": 22, "z1": 47}],
		"decor": [
			# the rocks at the two ends and in the corner of the tank: the fish turn behind them
			{"n": "aquarium_rots", "x": 5, "z": 5, "ver": true},
			{"n": "aquarium_rots", "x": W - 7, "z": 5, "ver": true, "params": {"nr": 1}},
			{"n": "aquarium_rots", "x": 5, "z": D - 7, "ver": true, "params": {"nr": 2}},
			{"n": "aquarium_koraal", "x": 20, "z": 11},
			{"n": "aquarium_waaier", "x": 76, "z": 8},
			{"n": "aquarium_peilglas", "x": 46, "z": 20},
			{"n": "aquarium_aaibak", "x": 88, "z": 34},
			{"n": "aquarium_kwallamp", "x": 9, "z": 75},
			{"n": "aquarium_schat", "x": 25, "z": 82},
			{"n": "aquarium_helm", "x": 94, "z": 70}]}

static func tabel() -> Dictionary:
	return {"aquarium_peilglas": Callable(KamerAquarium, "peilglas"),
		"aquarium_aaibak": Callable(KamerAquarium, "aaibak"),
		"aquarium_schat": Callable(KamerAquarium, "schat"),
		"aquarium_helm": Callable(KamerAquarium, "helm"),
		"aquarium_kwallamp": Callable(KamerAquarium, "kwallamp"),
		"aquarium_koraal": Callable(KamerAquarium, "koraal"),
		"aquarium_waaier": Callable(KamerAquarium, "waaier"),
		"aquarium_rots": Callable(KamerAquarium, "rots"),
		"aquarium_vis": Callable(KamerAquarium, "vis"),
		"aquarium_schildpad": Callable(KamerAquarium, "schildpad"),
		"aquarium_kwal": Callable(KamerAquarium, "kwal"),
		"aquarium_emmer": Callable(KamerAquarium, "emmer")}

# ------------------------------------------------------------------ modellen

## A hollow round wall: only the ring of voxels that can be seen (cheap to bake).
static func _ring(v: Array, cx: int, y0: int, cz: int, r: float, h: int, kl: Color, dik := 1.4) -> void:
	var n := int(ceil(r))
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var a := sqrt(float(x * x + z * z))
			if a <= r and a > r - dik:
				ArtVorm.bx(v, cx + x, y0, cz + z, 1, h, 1, kl)

static func _schijf(v: Array, cx: int, y: int, cz: int, r: float, kl: Color, h := 1) -> void:
	var n := int(ceil(r))
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			if float(x * x + z * z) <= r * r:
				ArtVorm.bx(v, cx + x, y, cz + z, 1, h, 1, kl)

## Het peilglas: THE thing of this room, twice as tall as an animal — a glass
## column with red marks, the water at three of its four parts, a brass tap over
## it, and a bucket of fish that want to go in.
static func peilglas(_p := {}) -> Array:
	var v: Array = []
	_ring(v, 0, 0, 0, 9.4, 2, MESSING_D)
	_ring(v, 0, 2, 0, 8.4, 2, MESSING, 2.6)
	# the glass: water to three quarters, light glass over it
	_ring(v, 0, 4, 0, 7.0, 27, WATER)
	_ring(v, 0, 31, 0, 7.0, 9, GLAS)
	_ring(v, 0, 30, 0, 7.0, 1, WIT)
	_schijf(v, 0, 40, 0, 7.0, GLAS_D)
	_ring(v, 0, 40, 0, 7.6, 2, MESSING_L)
	for p in v:
		var y := int(p["y"])
		if y < 4 or y >= 40:
			continue
		# a glint down the glass
		if int(p["x"]) == 2 and int(p["z"]) > 4 and y > 7 and y < 36:
			p["k"] = WIT if y > 30 else Color("#9FE0F2")
		# the marks, three between bottom and top
		if (y - 4) % 9 == 0 and y > 4 and int(p["x"]) >= 3 and int(p["z"]) >= 1:
			p["k"] = Color("#E4574B")
	# a fish and its bubbles against the glass
	ArtVorm.verf(v, -3, 0, 16, 18, 5, 8, ORANJE)
	ArtVorm.verf(v, -5, -4, 15, 19, 4, 8, ORANJE_D)
	ArtVorm.verf(v, -1, -1, 16, 18, 5, 8, WIT)
	ArtVorm.verf(v, 6, 8, 12, 14, -3, 0, GEEL)
	ArtVorm.verf(v, 6, 8, 23, 23, 0, 0, WIT)
	# the tap: a pipe up the back, an elbow over the glass, a red wheel on it
	ArtVorm.bx(v, -10, 0, -10, 3, 48, 3, MESSING)
	ArtVorm.bx(v, -11, 22, -11, 5, 2, 5, MESSING_L)
	ArtVorm.bx(v, -10, 48, -10, 12, 3, 3, MESSING_L)
	ArtVorm.bx(v, -1, 48, -10, 3, 3, 12, MESSING_L)
	ArtVorm.bx(v, -2, 44, -1, 5, 5, 4, MESSING)
	ArtVorm.bx(v, -1, 51, -5, 3, 2, 3, MESSING_D)
	ArtVorm.bx(v, -4, 53, -6, 9, 2, 5, Color("#E4574B"))
	ArtVorm.bx(v, -2, 53, -8, 5, 2, 9, Color("#E4574B"))
	return v

## The touch pool: a ring of round stones with clear water, a starfish, a shell
## and a little crab that has climbed on the rim.
static func aaibak(_p := {}) -> Array:
	var v: Array = []
	for x in range(-14, 15):
		for z in range(-12, 13):
			var q := pow(x / 14.0, 2.0) + pow(z / 12.0, 2.0)
			if q > 1.0:
				continue
			if q > 0.68:
				var steen := int(floor((atan2(z / 12.0, x / 14.0) + PI) / TAU * 13.0))
				ArtVorm.bx(v, x, 0, z, 1, 7 + steen % 2, 1, [ROTS, ROTS_L, ROTS_D][steen % 3])
			else:
				ArtVorm.bx(v, x, 5, z, 1, 1, 1, Color("#8ADCEB") if (x * 2 + z * 3) % 11 != 0 else GLAS)
	# a starfish, a shell and a sea urchin lie in it
	for a in [[0, 0], [1, 0], [2, 0], [-1, 0], [-2, 0], [0, 1], [0, 2], [0, -1], [0, -2], [1, 1], [-1, -1]]:
		ArtVorm.bx(v, -4 + a[0], 6, 2 + a[1], 1, 1, 1, ORANJE)
	ArtVorm.bx(v, -4, 7, 2, 1, 1, 1, GEEL)
	ArtVorm.bx(v, 3, 6, -5, 4, 1, 3, ROZE_L)
	ArtVorm.bx(v, 4, 7, -5, 2, 1, 2, ROZE)
	ArtVorm.ell(v, 5, 6.5, 4, 2.0, 1.8, 2.0, PAARS, {"e": 2.2, "ymin": 6})
	# the crab on the front rim, its claws up
	ArtVorm.bx(v, -3, 8, 9, 6, 3, 4, Color("#F0644E"))
	ArtVorm.bx(v, -5, 9, 11, 2, 4, 2, Color("#F0644E"))
	ArtVorm.bx(v, 3, 9, 11, 2, 4, 2, Color("#F0644E"))
	ArtVorm.bx(v, -2, 11, 12, 1, 2, 1, WIT)
	ArtVorm.bx(v, 1, 11, 12, 1, 2, 1, WIT)
	ArtVorm.bx(v, -2, 12, 13, 1, 1, 1, OOG)
	ArtVorm.bx(v, 1, 12, 13, 1, 1, 1, OOG)
	return v

## A treasure chest on the sand, open, and a small octopus that lives in it.
static func schat(_p := {}) -> Array:
	var v: Array = []
	var hout := Color("#A8713F")
	var hout_d := Color("#85552D")
	ArtVorm.bx(v, -6, 0, -8, 12, 8, 17, hout)
	ArtVorm.verf(v, -6, 5, 3, 3, -8, 8, hout_d)
	for z in [-8, 0, 8]:
		ArtVorm.verf(v, -6, 5, 0, 7, z, z, MESSING_L)
	ArtVorm.verf(v, 5, 5, 4, 7, -1, 1, MESSING_L)
	ArtVorm.verf(v, 5, 5, 5, 5, 0, 0, OOG)
	# the lid, open against the wall
	ArtVorm.bx(v, -8, 8, -8, 2, 9, 17, hout)
	ArtVorm.verf(v, -8, -6, 16, 16, -8, 8, MESSING_L)
	for z in [-8, 0, 8]:
		ArtVorm.verf(v, -8, -6, 8, 16, z, z, MESSING_L)
	# gold, a pearl or two
	for q in [[-4, -6, 2], [-2, -2, 1], [1, 4, 2], [-3, 5, 2], [2, -5, 1], [2, 1, 1]]:
		ArtVorm.bx(v, q[0], 8, q[1], 3, q[2], 3, GEEL if (q[0] + q[1]) % 2 == 0 else MESSING_L)
	ArtVorm.bx(v, 4, 8, -3, 1, 1, 1, WIT)
	ArtVorm.bx(v, 4, 8, 5, 1, 1, 1, WIT)
	# the octopus: a round head with two big eyes, an arm over the edge
	ArtVorm.ell(v, -1.5, 12.0, 0.5, 3.4, 4.2, 3.6, PAARS, {"e": 2.3, "ymin": 8})
	ArtVorm.bx(v, 1, 11, -2, 1, 2, 2, WIT)
	ArtVorm.bx(v, 1, 11, 2, 1, 2, 2, WIT)
	ArtVorm.bx(v, 2, 11, -1, 1, 1, 1, OOG)
	ArtVorm.bx(v, 2, 11, 2, 1, 1, 1, OOG)
	ArtVorm.bx(v, 1, 8, -7, 6, 1, 2, PAARS_D)
	ArtVorm.bx(v, 6, 4, -7, 1, 4, 2, PAARS_D)
	ArtVorm.bx(v, 6, 4, -9, 1, 2, 2, PAARS_D)
	return v

## An old brass diving helmet on a barrel.
static func helm(_p := {}) -> Array:
	var v: Array = []
	_ring(v, 0, 0, 0, 6.4, 12, Color("#9A6A3E"), 1.6)
	for p in v:
		if int(p["y"]) in [2, 9]:
			p["k"] = STAAL
	_schijf(v, 0, 12, 0, 6.4, Color("#B98350"))
	_schijf(v, 0, 13, 0, 7.4, KOPER_D, 2)
	var n0 := v.size()
	ArtVorm.ell(v, 0, 20.0, 0, 6.6, 6.6, 6.6, KOPER, {"e": 2.3, "ymin": 15})
	# hollow: what nobody sees need not be baked
	v = v.slice(0, n0) + v.slice(n0).filter(func(p): return Vector3(p["x"], p["y"] - 20.0, p["z"]).length() > 4.6)
	# a round window on both sides that show, with a glint
	for a in range(-3, 4):
		for b in range(-3, 4):
			var q := a * a + b * b
			if q > 11:
				continue
			var kl := MESSING_L if q > 5 else Color("#4E8FB0")
			ArtVorm.bx(v, 7, 20 + b, a, 1, 1, 1, kl)
			ArtVorm.bx(v, a, 20 + b, 7, 1, 1, 1, kl)
	ArtVorm.bx(v, 8, 21, 0, 1, 1, 1, WIT)
	ArtVorm.bx(v, -1, 21, 8, 1, 1, 1, WIT)
	ArtVorm.bx(v, -1, 26, -1, 3, 2, 3, KOPER_D)
	ArtVorm.bx(v, -3, 28, -1, 7, 1, 3, KOPER)
	return v

## A standing lamp whose shade is a jellyfish.
static func kwallamp(_p := {}) -> Array:
	var v: Array = []
	_schijf(v, 0, 0, 0, 5.4, MESSING_D, 2)
	ArtVorm.bx(v, -1, 2, -1, 2, 38, 2, MESSING)
	ArtVorm.bx(v, -1, 14, -1, 2, 2, 2, MESSING_L)
	_kwal(v, 0, 34, 0, 8.0, ROZE, ROZE_L)
	return v

static func _kwal(v: Array, cx: int, y: int, cz: int, r: float, kl: Color, kl_l: Color) -> void:
	var n0 := v.size()
	ArtVorm.ell(v, cx, y, cz, r, r * 0.95, r, kl, {"e": 2.3, "ymin": y})
	var binnen := r - 2.2
	var schil: Array = v.slice(n0).filter(func(p):
		return Vector3(p["x"] - cx, p["y"] - y, p["z"] - cz).length() > binnen)
	v.resize(n0)
	v.append_array(schil)
	for i in range(n0, v.size()):
		var p: Dictionary = v[i]
		if int(p["y"]) == y or (int(p["x"]) - int(p["z"]) + 40) % 5 == 0 and int(p["y"]) < y + int(r * 0.7):
			p["k"] = kl_l
	# the arms: long and short in turn, one step to the side halfway
	var i := 0
	for a in [[-0.7, 0.4], [-0.3, 0.8], [0.3, 0.7], [0.7, 0.35], [0.8, -0.2], [0.05, 0.1], [-0.8, -0.1]]:
		var x := cx + int(round(a[0] * r))
		var z := cz + int(round(a[1] * r))
		var lang := int(r * (1.5 if i % 2 == 0 else 1.0))
		var half := lang / 2
		ArtVorm.bx(v, x, y - half, z, 1, half, 1, kl_l)
		ArtVorm.bx(v, x + (1 if i % 2 == 0 else 0), y - lang, z, 1, lang - half, 1, kl)
		i += 1

## Branching coral: thick arms with round tips, pink; `kl` 1 = orange.
static func koraal(p := {}) -> Array:
	var v: Array = []
	var kl := ROZE if int(p.get("kl", 0)) == 0 else ORANJE
	var top := ROZE_L if int(p.get("kl", 0)) == 0 else GEEL
	ArtVorm.ell(v, 0, 1, 0, 9, 3, 6, ROTS, {"e": 2.4, "ymin": 0})
	for t in [[0, 0, 20, 3], [-5, 1, 13, 3], [5, 0, 15, 3], [-2, 3, 9, 2], [3, 3, 8, 2], [-8, 0, 7, 2], [8, 1, 9, 2]]:
		ArtVorm.bx(v, t[0] - 1, 3, t[1] - 1, t[3], t[2], t[3], kl)
		ArtVorm.bx(v, t[0] - 1, 3 + t[2], t[1] - 1, t[3], 2, t[3], top)
	# arms sideways, with their own tips
	for t in [[-6, 11, 0, 6], [1, 15, 0, 6], [2, 8, 1, 5]]:
		ArtVorm.bx(v, t[0], t[1], t[2] - 1, t[3], 2, 2, kl)
	ArtVorm.bx(v, -7, 11, -1, 2, 6, 2, kl)
	ArtVorm.bx(v, -7, 17, -1, 2, 2, 2, top)
	ArtVorm.bx(v, 6, 15, -1, 2, 7, 2, kl)
	ArtVorm.bx(v, 6, 22, -1, 2, 2, 2, top)
	# a little anemone at the foot
	for t in [[-4, 5], [-3, 6], [-2, 5], [-5, 6]]:
		ArtVorm.bx(v, t[0], 2, t[1], 1, 4, 1, GEEL)
	return v

## A sea fan: flat, with holes, standing against the glass.
static func waaier(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.ell(v, 0, 1, 0, 8, 3, 4, ROTS_D, {"e": 2.4, "ymin": 0})
	ArtVorm.bx(v, -1, 2, 0, 3, 6, 2, PAARS_D)
	for x in range(-11, 12):
		for y in range(0, 23):
			var a := Vector2(x / 11.0, (y - 9) / 13.0)
			if a.length() > 1.0 or y < absi(x) * 0.7 - 1.0:
				continue
			var hoek := atan2(float(x), float(y) + 3.0)
			var nerf := absf(fmod(hoek * 7.0 + 20.0, 1.0) - 0.5) < 0.2
			var boog := int(Vector2(x, y + 3).length()) % 5 == 0
			if nerf or boog:
				ArtVorm.bx(v, x, 6 + y, 0, 1, 1, 2, PAARS if (boog or a.length() > 0.85) else PAARS_D)
	# yellow tube sponges beside it
	for t in [[-8, 9], [-6, 6], [8, 8]]:
		ArtVorm.bx(v, t[0], 2, 2, 3, t[1], 3, GEEL)
		ArtVorm.bx(v, t[0] + 1, 2 + t[1] - 1, 3, 1, 1, 1, ORANJE_D)
	return v

## A rock pillar from the sand to the brass edge, grown over; `nr` 0..2.
static func rots(p := {}) -> Array:
	var v: Array = []
	var nr := int(p.get("nr", 0))
	for y in HOOG + 1:
		var r := 5.4 + 1.6 * sin(y * 0.21 + nr * 1.9) + (2.0 if y < 5 else 0.0) + (1.4 if y > 50 else 0.0)
		var kl: Color = [ROTS, ROTS, ROTS_D, ROTS, ROTS_L][(y / 5 + nr) % 5]
		_ring(v, 0, y, 0, r, 1, kl, 2.4)
	# its back is against the wall: nobody ever sees it
	v = v.filter(func(q): return int(q["x"]) + int(q["z"]) >= -3)
	_schijf(v, 0, HOOG + 1, 0, 6.0, ROTS_L)
	# what grows on it: tufts, a starfish
	for t in [[5, 14, 3, 0], [2, 30, 6, 1], [6, 38, 0, 2], [-1, 20, 6, 2], [4, 48, 4, 0]]:
		var kl2: Color = [ROZE, ORANJE, WIER][(int(t[3]) + nr) % 3]
		ArtVorm.ell(v, t[0], t[1], t[2], 2.6, 2.4, 2.6, kl2, {"e": 2.2})
		ArtVorm.bx(v, t[0], t[1] + 2, t[2], 1, 2, 1, kl2.lightened(0.35))
	return v

## A fish, its nose to +x.  `kl` = which of VISSEN; `hap` 1 = its mouth open.
static func vis(p := {}) -> Array:
	var v: Array = []
	var s: Array = VISSEN[clampi(int(p.get("kl", 0)), 0, VISSEN.size() - 1)]
	var kl := int(p.get("kl", 0))
	var ry: float = s[3]
	var rz: float = s[4]
	ArtVorm.ell(v, 0, 0, 0, 6.0 if kl != 3 else 4.6, ry, rz, s[0], {"e": 2.2})
	# stripes: two bands for the clown fish and the green one, a mask, a belly
	match kl:
		0, 4:
			ArtVorm.verf(v, 1, 2, -9, 9, -9, 9, s[1])
			ArtVorm.verf(v, -4, -3, -9, 9, -9, 9, s[1])
		1:
			ArtVorm.verf(v, -4, 1, 1, 9, -9, 9, s[1])
		2:
			ArtVorm.verf(v, -2, 0, -9, 9, -9, 9, s[1])
		3:
			ArtVorm.verf(v, -9, 9, -9, -2, -9, 9, s[1])
			for t in [[-3, 4, 0], [0, 4, 2], [2, 3, -2], [-2, 2, 4], [1, 0, 4], [-4, 0, 3], [3, 3, 2]]:
				ArtVorm.bx(v, t[0], t[1], t[2], 1, 1, 1, s[2])
	# tail and fins
	var tx := -6 if kl != 3 else -5
	for j in 4:
		ArtVorm.bx(v, tx - j, -j, 0, 1, 2 * j + 1, 1, s[2])
	var top := int(round(ry))
	ArtVorm.bx(v, -3, top, 0, 5, 1, 1, s[2])
	ArtVorm.bx(v, -3, top + 1, 0, 3, 1, 1, s[2])
	ArtVorm.bx(v, -2, -top - 1, 0, 3, 1, 1, s[2])
	var zij := int(ceil(rz))
	ArtVorm.bx(v, -1, -1, zij, 2, 2, 1, s[2])
	ArtVorm.bx(v, -1, -1, -zij, 2, 2, 1, s[2])
	# big eyes on both sides, and the mouth
	var ox := 3 if kl != 3 else 2
	var oz := int(round(rz * 0.75)) + (0 if kl != 3 else 1)
	for k in [1, -1]:
		ArtVorm.bx(v, ox, 0, k * oz, 2, 2, 1, WIT)
		ArtVorm.bx(v, ox + 1, 0, k * (oz + 1) if kl != 3 else k * oz, 1, 1, 1, OOG)
	if int(p.get("hap", 0)) == 1:
		ArtVorm.bx(v, 6 if kl != 3 else 5, -1, 0, 1, 2, 1, OOG)
	return v

## A sea turtle, its head to +x; `slag` 0/1 = the stroke of its flippers, `kop` 1 =
## its head and neck alone (stuck in the tap of `games/peilglas`).
static func schildpad(p := {}) -> Array:
	var v: Array = []
	var slag := int(p.get("slag", 0))
	var huid := Color("#8CCB8A")
	var huid_d := Color("#67AC74")
	var schild := Color("#B5834F")
	var schild_d := Color("#8E6238")
	if int(p.get("kop", 0)) == 1:
		ArtVorm.bx(v, 3, -1, -2, 7, 4, 5, huid_d)
	else:
		ArtVorm.ell(v, 0, 0, 0, 8.4, 4.8, 7.0, schild, {"e": 2.2, "ymin": 0})
		for q in v:
			if (int(q["x"]) + 20) % 5 == 0 or (int(q["z"]) + 20) % 5 == 0:
				q["k"] = schild_d
		ArtVorm.ell(v, 0, -1, 0, 7.6, 1.2, 6.2, Color("#F3E3B4"), {"e": 2.4})
	# the head with big eyes and a smile
	ArtVorm.ell(v, 11, 1.0, 0, 3.6, 3.2, 3.0, huid, {"e": 2.4})
	for k in [1, -1]:
		ArtVorm.bx(v, 12, 2, k * 3, 2, 2, 1, WIT)
		ArtVorm.bx(v, 13, 2, k * 3 + (1 if k > 0 else -1), 1, 1, 1, OOG)
	ArtVorm.bx(v, 14, -1, -1, 1, 1, 3, huid_d)
	if int(p.get("kop", 0)) == 1:
		return v
	# the flippers, up or down
	var dy := 2 if slag == 0 else -3
	for k in [1, -1]:
		for j in 7:
			ArtVorm.bx(v, 4 - j / 2, -1 + int(round(dy * j / 6.0)), k * (6 + j) if k > 0 else -6 - j, 4, 1, 1,
				huid if j % 3 != 1 else huid_d)
		ArtVorm.bx(v, -8, -1, 3 if k > 0 else -6, 4, 1, 3, huid)
	ArtVorm.bx(v, -10, -1, 0, 2, 1, 1, huid_d)
	return v

## A jellyfish of the tank; `kl` 1 = lilac, `pomp` 1 = drawn together.
static func kwal(p := {}) -> Array:
	var v: Array = []
	var paars := int(p.get("kl", 0)) == 1
	_kwal(v, 0, 0, 0, 5.0, PAARS if paars else ROZE, Color("#D8C8FA") if paars else ROZE_L)
	return v

## The bucket of the game, with fish that look up at the tap.  `vis` = which
## kinds sit in it, `op` 0 (heads in) .. 2 (high, mouth open), `om` = who is up.
static func emmer(p := {}) -> Array:
	var v: Array = []
	var rood := Color("#E4675B")
	for y in 13:
		_ring(v, 0, y, 0, 7.0 + y * 0.16, 1, rood if y not in [3, 9] else WIT, 1.9)
	_ring(v, 0, 13, 0, 9.4, 1, METAAL)
	_schijf(v, 0, 10, 0, 7.4, WATER)
	var op := int(p.get("op", 1))
	var i := 0
	for kl in p.get("vis", [0, 1, 2]):
		var plek: Array = [[-3, 3], [4, 1], [-1, -4], [3, -4], [1, 5]][i % 5]
		var s: Array = VISSEN[int(kl)]
		var hoog: int = 11 + op * 3 + (1 if op > 0 and i % 2 == int(p.get("om", 0)) else 0)
		if op > 0:
			ArtVorm.ell(v, plek[0], hoog - 1, plek[1], 2.5, 4.2, 2.5, s[0], {"e": 2.3, "ymin": 10})
			ArtVorm.verf(v, plek[0] - 3, plek[0] + 3, hoog - 3, hoog - 3, plek[1] - 3, plek[1] + 3, s[1])
			# eyes to the viewer, a mouth on top
			ArtVorm.bx(v, plek[0] + 2, hoog, plek[1] - 1, 1, 2, 2, WIT)
			ArtVorm.bx(v, plek[0] + 3, hoog + 1, plek[1] - 1, 1, 1, 1, OOG)
			ArtVorm.bx(v, plek[0] - 1, hoog, plek[1] + 2, 2, 2, 1, WIT)
			ArtVorm.bx(v, plek[0] - 1, hoog + 1, plek[1] + 3, 1, 1, 1, OOG)
			if op > 1:
				ArtVorm.bx(v, plek[0] - 1, hoog + 3, plek[1] - 1, 2, 1, 2, Color("#C24C47"))
		else:
			ArtVorm.bx(v, plek[0], 11, plek[1], 1, 1, 1, WIT)
		i += 1
	return v


# ------------------------------------------------------------------ het decor

## A half round hill or coral head on a wall, its foot at `y`.
static func _bult(p: VloerPenseel, zij: bool, mid: float, y: float, rx: float, ry: float, kl: Color) -> void:
	var q: Array = []
	for j in 13:
		var h := PI * float(j) / 12.0
		var a := mid + cos(h) * rx
		q.append(_op(zij, a, y + sin(h) * ry))
	p.vlak(q, kl)

static func _op(zij: bool, a: float, y: float) -> Vector3:
	var lang := float(D) if zij else float(W)
	return Vector3(0, y, clampf(a, 0.0, lang)) if zij else Vector3(clampf(a, 0.0, lang), y, 0)

static func schilder(p: VloerPenseel, _r) -> void:
	# the water: dark by the sand, light where the lamps hang
	p.op_achterwand(0, W, 3, 30, Color("#12507F"), Color("#2583AE"))
	p.op_achterwand(0, W, 30, HOOG, Color("#2583AE"), Color("#74D3E4"))
	for q in [[0.0, DEUR - 3.0], [DEUR + 15.0, float(D)]]:
		p.op_zijwand(q[0], q[1], 3, 30, Color("#185B8C"), Color("#3093BC"))
		p.op_zijwand(q[0], q[1], 30, HOOG, Color("#3093BC"), Color("#8ADFEA"))
	# shafts of light, slanting
	var licht := Color(1, 1, 0.92, 0.16)
	var uit := Color(1, 1, 0.92, 0.0)
	for q in [[12.0, 9.0], [44.0, 13.0], [80.0, 8.0]]:
		p.verloop([Vector3(q[0] - 14, 6, 0), Vector3(q[0] - 14 + q[1] * 1.6, 6, 0),
			Vector3(q[0] + q[1], HOOG, 0), Vector3(q[0], HOOG, 0)], [uit, uit, licht, licht])
	for q in [[4.0, 8.0], [66.0, 10.0]]:
		p.verloop([Vector3(0, 6, q[0] + 12), Vector3(0, 6, q[0] + 12 + q[1] * 1.5),
			Vector3(0, HOOG, q[0] + q[1]), Vector3(0, HOOG, q[0])], [uit, uit, licht, licht])
	# the reef: far hills, nearer coral heads, the sand under them
	var ver := Color("#1C6A97")
	var ver2 := Color("#237CA8")
	for q in [[14.0, 20.0, 24.0], [52.0, 26.0, 17.0], [92.0, 22.0, 27.0]]:
		_bult(p, false, q[0], 3, q[1], q[2], ver)
	for q in [[34.0, 14.0, 14.0], [70.0, 16.0, 11.0]]:
		_bult(p, false, q[0], 3, q[1], q[2], ver2)
	for q in [[15.0, 15.0, 20.0], [78.0, 16.0, 25.0]]:
		_bult(p, true, q[0], 3, q[1], q[2], Color("#2273A0"))
	for q in [[4.0, 10.0, 11.0], [66.0, 7.0, 13.0], [88.0, 10.0, 14.0]]:
		_bult(p, true, q[0], 3, q[1], q[2], Color("#2C86AF"))
	# round corals in colour
	for q in [[12.0, 6.0, 9.0, 0], [27.0, 5.0, 6.0, 1], [61.0, 7.0, 10.0, 2], [84.0, 6.0, 7.0, 0], [94.0, 5.0, 11.0, 1]]:
		_kop(p, false, q[0], q[1], q[2], int(q[3]))
	for q in [[10.0, 6.0, 8.0, 1], [27.0, 5.0, 10.0, 0], [66.0, 6.0, 7.0, 2], [79.0, 6.0, 10.0, 0]]:
		_kop(p, true, q[0], q[1], q[2], int(q[3]))
	p.op_achterwand(0, W, 2, 5, ZAND_D, ZAND)
	for q in [[0.0, DEUR - 3.0], [DEUR + 15.0, float(D)]]:
		p.op_zijwand(q[0], q[1], 2, 5, ZAND_D.lightened(0.08), ZAND.lightened(0.08))
	# the brass along the top (the fish stay under it) and the foot
	for zij in [false, true]:
		var lang := float(D) if zij else float(W)
		var kl := MESSING if not zij else MESSING.lightened(0.12)
		_strook(p, zij, 0, lang, HOOG - 5.0, HOOG, kl)
		_strook(p, zij, 0, lang, HOOG - 5.0, HOOG - 4.2, MESSING_D)
		_strook(p, zij, 0, lang, HOOG - 1.4, HOOG, MESSING_L)
		for q in [[0.0, DEUR - 3.0], [DEUR + 15.0, lang]] if zij else [[0.0, lang]]:
			_strook(p, zij, q[0], q[1], 0, 2.4, MESSING_D)
		var a := 4.0
		while a < lang:
			_strook(p, zij, a, a + 1.2, HOOG - 3.4, HOOG - 2.2, MESSING_L.lightened(0.3))
			a += 7.0
	# the light of the tanks on the sand, and the sand's own edge
	var gloed := Color(0.62, 0.93, 1.0, 0.34)
	var weg := Color(0.62, 0.93, 1.0, 0.0)
	p.verloop([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, 0, 34), Vector3(34, 0, 34)], [gloed, gloed, weg, weg])
	p.verloop([Vector3(0, 0, 0), Vector3(34, 0, 34), Vector3(34, 0, D), Vector3(0, 0, D)], [gloed, weg, weg, gloed])
	p.vlak([Vector3(0, 0, D), Vector3(W, 0, D), Vector3(W, -9, D), Vector3(0, -9, D)], Color("#A08F6C"))
	p.vlak([Vector3(W, 0, 0), Vector3(W, 0, D), Vector3(W, -9, D), Vector3(W, -9, 0)], Color("#B9A67E"))
	# shells and pebbles
	for q in [[24, 40, 0], [62, 82, 1], [82, 60, 2], [40, 66, 1], [72, 14, 0], [20, 58, 2], [92, 84, 0], [56, 44, 2]]:
		var kl3: Color = [Color("#F7EBCF"), Color("#C2B08A"), Color("#F3BFA8")][q[2]]
		p.rond(Vector3(q[0], 0, q[1]), 1.7, kl3.darkened(0.12), "y", 8)
		p.rond(Vector3(q[0] - 0.4, 0, q[1] - 0.4), 1.2, kl3, "y", 8)

static func _strook(p: VloerPenseel, zij: bool, a0: float, a1: float, y0: float, y1: float, kl: Color) -> void:
	if zij:
		p.op_zijwand(a0, a1, y0, y1, kl)
	else:
		p.op_achterwand(a0, a1, y0, y1, kl)

## A coral head with a lit side and dots.
static func _kop(p: VloerPenseel, zij: bool, a: float, rx: float, ry: float, soort: int) -> void:
	var kl: Color = [ROZE, ORANJE, PAARS][soort]
	_bult(p, zij, a, 4, rx, ry, kl.darkened(0.22))
	_bult(p, zij, a - 0.7, 4, rx * 0.78, ry * 0.86, kl)
	for j in 3:
		var m := _op(zij, a - rx * 0.4 + j * rx * 0.34, 4 + ry * (0.3 + 0.18 * (j % 2)))
		p.rond(m, 0.8, kl.lightened(0.4), "x" if zij else "z", 6)

# ------------------------------------------------------------ wat er zwemt

## s runs round the room: over the left wall from its far end to the corner, on
## along the back wall.  [room point, quarter turns] for a fish going up in s.
static func _baan(s: float, y: float, vooruit: bool) -> Array:
	if s < D - 6.0:
		return [Vector3(1, y, D - 6.0 - s + 4.0), 1 if vooruit else 3]
	return [Vector3(s - (D - 6.0) + 4.0, y, 1), 0 if vooruit else 2]
const RONDE := D + W - 17.0

## [kind, start, voxels a second (minus = the other way), height, bob]
const ZWEMMERS := [[0, 132.0, 9.0, 22.0, 2.0], [0, 147.0, 9.0, 18.0, 2.0], [1, 106.0, -7.0, 40.0, 1.5],
	[2, 63.0, 6.0, 24.0, 2.5], [4, 8.0, 12.0, 41.0, 1.5], [4, 22.0, 12.0, 37.0, 1.5],
	[3, 171.0, -4.0, 25.0, 3.0], [1, 116.0, -7.0, 34.0, 1.5]]

static func achter(laag: AchterLaag, _r, t: float) -> void:
	_walvis(laag, t)
	# two jellyfish that go up and down, each in its own glow
	for q in [[0, 84.0, false, 0.0], [1, 13.0, true, 2.2]]:
		var y: float = 34.0 + sin(t * 0.5 + q[3]) * 5.0
		var m := Vector3(1, y, q[1]) if q[2] else Vector3(q[1], y, 1)
		var licht := ROZE_L if q[0] == 0 else Color("#D8C8FA")
		laag.draw_circle(laag.punt(m), 21.0 + sin(t * 1.1 + q[3]) * 1.5, Color(licht, 0.13))
		laag.draw_circle(laag.punt(m), 14.0, Color(licht, 0.17))
		laag.model("aquarium_kwal", m, {"kl": q[0]})
	# the fish, round and round
	for q in ZWEMMERS:
		var s := fposmod(float(q[1]) + float(q[2]) * t, RONDE)
		var b := _baan(s, float(q[3]) + sin(t * 0.9 + float(q[1])) * float(q[4]), float(q[2]) > 0.0)
		laag.model("aquarium_vis", b[0], {"kl": q[0]}, b[1])
	# the turtle takes its time
	var sb := _baan(fposmod(140.0 + 3.4 * t, RONDE), 38.0 + sin(t * 0.4) * 2.0, true)
	laag.model("aquarium_schildpad", sb[0], {"slag": int(t * 1.2) % 2}, sb[1])
	# strings of bubbles from the sand
	for j in 9:
		var y2 := fposmod(j * 17.0 + t * (7.0 + j % 3), 42.0) + 6.0
		var a: float = [30.0, 66.0, 90.0][j % 3] + sin(y2 * 0.4 + j) * 1.2
		var m2 := laag.punt(Vector3(a, y2, 0.5) if j % 3 != 1 else Vector3(0.5, y2, a))
		laag.draw_circle(m2, 1.3 + (j % 2) * 0.7, Color(0.92, 1.0, 1.0, 0.75))
	# weed that sways in front of the fish
	for q in [[40.0, 20.0, false], [44.0, 27.0, false], [78.0, 23.0, false], [82.0, 16.0, false],
			[20.0, 24.0, true], [72.0, 27.0, true], [76.0, 19.0, true]]:
		_wier(laag, q[0], q[1], q[2], t)
	_spanten(laag)
	# the light of the water ripples over the sand
	for j in 11:
		var x := 16.0 + fposmod(j * 37.0, 84.0)
		var z := 18.0 + fposmod(j * 53.0, 70.0)
		var g := 3.4 + 1.5 * sin(t * 0.8 + j * 1.7)
		var dx := sin(t * 0.35 + j) * 3.0
		laag.vlak([Vector3(x + dx - g * 1.9, 0, z), Vector3(x + dx - g * 0.4, 0, z - g * 0.7),
			Vector3(x + dx + g * 1.7, 0, z - 0.6), Vector3(x + dx + g * 0.3, 0, z + g * 0.45)],
			Color(1, 1, 1, 0.13 + 0.05 * sin(t * 0.8 + j * 2.3)))

static func _wier(laag: AchterLaag, a: float, hoog: float, zij: bool, t: float) -> void:
	var links: Array = []
	var rechts: Array = []
	for j in 6:
		var f := j / 5.0
		var m := a + sin(t * 1.1 + a + f * 2.6) * 2.6 * f
		var b := 1.5 * (1.0 - f * 0.75)
		links.append(_op(zij, m - b, 4 + hoog * f))
		rechts.push_front(_op(zij, m + b, 4 + hoog * f))
	laag.vlak(links + rechts, WIER if int(a) % 4 == 0 else WIER_D)

## The brass uprights between the panes, and the steel bulkhead round the door:
## in front of the fish.
static func _spanten(laag: AchterLaag) -> void:
	for a in [36.0, 70.0]:
		_paal(laag, false, a, a + 3.4, 2.4, HOOG - 4.6, MESSING, MESSING_L)
	_paal(laag, true, 72.0, 75.4, 2.4, HOOG - 4.6, MESSING.lightened(0.12), MESSING_L)
	var z0 := DEUR - 5.0
	var z1 := DEUR + 17.0
	var top := HOOG - 5.0
	for q in [[z0, DEUR - 1.0, 0.0, top], [DEUR + 13.0, z1, 0.0, top], [DEUR - 1.0, DEUR + 13.0, 27.0, top]]:
		laag.vlak([Vector3(0, q[2], q[0]), Vector3(0, q[2], q[1]), Vector3(0, q[3], q[1]), Vector3(0, q[3], q[0])], STAAL)
	_paal(laag, true, z0, z0 + 1.6, 0, top + 0.4, MESSING, MESSING_L)
	_paal(laag, true, z1 - 1.6, z1, 0, top + 0.4, MESSING, MESSING_L)
	# a little round window over the door
	var c := Vector3(0, 38, DEUR + 6.0)
	for q in [[7.0, MESSING], [5.2, Color("#8ADFEA")]]:
		var rnd: Array = []
		for j in 14:
			var h := TAU * j / 14.0
			rnd.append(c + Vector3(0, sin(h) * q[0], cos(h) * q[0]))
		laag.vlak(rnd, q[1])

static func _paal(laag: AchterLaag, zij: bool, a0: float, a1: float, y0: float, y1: float, kl: Color, l: Color) -> void:
	laag.vlak([_op(zij, a0, y0), _op(zij, a1, y0), _op(zij, a1, y1), _op(zij, a0, y1)], kl)
	laag.vlak([_op(zij, a0, y0), _op(zij, a0 + 1.0, y0), _op(zij, a0 + 1.0, y1), _op(zij, a0, y1)], l)

## A whale in the dark over the room: it follows the line of the roof, up over
## the left wall and down along the back one.
static func _walvis(laag: AchterLaag, t: float) -> void:
	var x := fposmod(150.0 + t * 7.0, 620.0) - 310.0
	var dak := -HOOG * 2.0 + absf(x) * 0.42
	var m := Vector2(x, dak - 40.0 + sin(t * 0.6) * 3.0)
	var hoek := clampf(x / 90.0, -1.0, 1.0) * 0.36
	laag.draw_set_transform(m, hoek)
	var kl := Color("#2E78A6")
	var staart := sin(t * 1.3) * 5.0
	laag.draw_colored_polygon(PackedVector2Array([Vector2(44, -2), Vector2(38, -12), Vector2(22, -18),
		Vector2(0, -18), Vector2(-22, -11), Vector2(-46, -3 + staart * 0.5), Vector2(-46, 2 + staart * 0.5),
		Vector2(-18, 10), Vector2(8, 14), Vector2(32, 12), Vector2(43, 6)]), kl)
	laag.draw_colored_polygon(PackedVector2Array([Vector2(43, 4), Vector2(32, 12), Vector2(8, 14),
		Vector2(-10, 11), Vector2(14, 7)]), Color("#7DB6D2"))
	laag.draw_colored_polygon(PackedVector2Array([Vector2(-42, staart * 0.5), Vector2(-62, -11 + staart),
		Vector2(-55, staart), Vector2(-62, 9 + staart)]), kl)
	laag.draw_colored_polygon(PackedVector2Array([Vector2(12, 8), Vector2(20, 9), Vector2(4, 24)]), Color("#24678F"))
	laag.draw_circle(Vector2(31, -1), 2.0, WIT)
	laag.draw_circle(Vector2(31.6, -1), 1.1, OOG)
	laag.draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ personeel

static func personeel() -> Array:
	return [{"id": "p_duiker", "kamer": ID, "kind": "konijn", "vacht": "konijn_grijs", "pak": "duiker",
		"acc": ["zwemvliezen"], "x": 21, "z": 61, "kijk": 1, "doet": ["kijk", "tril", "blij"]}]

## A wetsuit with a turquoise collar, and the hood with the mask pushed up on it.
static func pakken() -> Dictionary:
	return {"duiker": [["jas", {"kl": Color("#3F4C6B"), "bies": Color("#4FD0C4"), "lang": 13}],
		["pet", {"kl": Color("#3F4C6B"), "klep": Color("#8FE3F2"), "knop": Color("#FF9544")}]]}

static func vachten() -> Dictionary:
	return {}

static func sfeer() -> String:
	return "water"
