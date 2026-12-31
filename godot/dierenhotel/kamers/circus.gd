class_name KamerCircus
extends RefCounted
## Circus 🎪 — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## You look INTO the big top, from the seats: red and cream tent cloth on both
## walls that runs on over them to one point high in the dark, a sawdust ring
## with its painted curb, the audience as dark heads along the two front edges —
## and beside the tower of drums a rabbit swings upside down on the trapeze.
##
## Where things stand (screen: u = x - z right, x + z down):
##   the tower of drums (`circus_toren`, the game `tonnen`)   the back corner
##   the cannon                                              left
##   the ringmaster on his stand                             left of the tower
##   the door to the fair                                    right, back wall
##   the clown                                               right of the door
##   the bouncing balls, the burning hoop                    front left and right
##   a lamp on a tripod                                      the right tip (wide screens)

const ID := "circus"
const W := 108
const D := 98
const WAND := 56
const DEUR := 58                 ## the door to the fair, along the back wall
const DEUR_B := 12
const NAMEN: Array[String] = ["circus_toren", "circus_ton", "circus_kanon", "circus_hoepel",
	"circus_ballen", "circus_podest", "circus_lamp", "circus_acrobaat"]

# ------------------------------------------------------------------ kleuren

const ROOD := Color("#D9534A")
const ROOD_L := Color("#E5695D")
const ROOD_D := Color("#A93A3E")
const ROOM := Color("#F8E3B4")          ## the cream stripe
const ROOM_L := Color("#FFF0CC")
const ROOM_D := Color("#DDB987")
const GOUD := Color("#F2C14E")
const GOUD_D := Color("#D09A33")
const BLAUW := Color("#4C93D0")
const BLAUW_D := Color("#37719F")
const GROEN := Color("#67B878")
const PAARS := Color("#9A72C6")
const ORANJE := Color("#F08F40")
const WIT := Color("#FFF9EC")
const DONKER := Color("#2B1838")        ## the dark under the seats
const DONKER_L := Color("#4B2752")
const KOP_1 := Color("#452A55")         ## the audience, the row nearest the ring
const KOP_2 := Color("#38214A")
const KOP_3 := Color("#2C183C")
const ZAAGSEL := Color("#EFCB90")
const ZAAGSEL_L := Color("#F7DBA6")
const IJZER := Color("#6B6478")
const IJZER_D := Color("#4E485C")
const VUUR: Array[Color] = [Color("#FFD54A"), Color("#FF9A3C"), Color("#F2623C"), Color("#FFE98A")]

## The drums, bottom row first, as they stand in the room and in the game's
## picture (`games/tonnen/bord.gd` asks for `circus_ton` with the same number).
const TON_KL: Array = [[Color("#DB5148"), Color("#B23C3A")], [Color("#4F97D4"), Color("#3A78B0")],
	[Color("#67B878"), Color("#4B975D")], [Color("#F2A03F"), Color("#D2802A")],
	[Color("#9A72C6"), Color("#7B56A6")], [Color("#EF7FA6"), Color("#CE5F88")]]

## The ring: its middle, the inside and the outside of the curb, its height.
const RING := Vector2(57, 53)
const RING_IN := 34.0
const RING_UIT := 38.5
const RING_HOOG := 3.0
## The point under the roof where the cloth comes together, in voxel-px over the
## back corner (`VloerPenseel.proj`): (0, -PUNT) on the drawn plate.
const PUNT := 268.0
## The trapeze hangs this far right of the back corner, in voxel-px.
const TRAPEZE := 76.0

# ------------------------------------------------------------------- kamer

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Circus", "icoon": "🎪", "w": W, "d": D,
		"wand": WAND, "vloer": "zacht", "loop": 1.5, "etage": 4,
		"kern": [-78, 82],
		"deuren": [{"naar": "kermis", "wand": "z", "at": DEUR, "breed": DEUR_B}],
		"kleuren": {"vloer": [Color("#D9A86C"), Color("#D3A065")],
			"wand": [ROOD, ROOD, ROOD_L, ROOD_L], "top": GOUD, "plint": ROOD_D,
			"lucht": [DONKER_L, DONKER]},
		"schilder": Callable(KamerCircus, "schilder"),
		"achter": Callable(KamerCircus, "achter"),
		"leven": [{"soort": "vonk", "x": 92.0, "z": 62.0, "y": 28.0, "elke": 9},
			{"soort": "vonk", "x": 92.0, "z": 70.0, "y": 15.0, "elke": 13},
			{"soort": "vlok", "x": 40.0, "z": 60.0, "y": 62.0, "elke": 46, "kl": Color("#FFD54A")},
			{"soort": "vlok", "x": 74.0, "z": 44.0, "y": 62.0, "elke": 58, "kl": Color("#8FD0F5")},
			{"soort": "vlok", "x": 58.0, "z": 28.0, "y": 62.0, "elke": 67, "kl": Color("#F7A3C0")}],
		"mijd": [{"x0": 2, "x1": 46, "z0": 2, "z1": 46}],
		"decor": [
			{"n": "circus_toren", "x": 21, "z": 21},
			{"n": "circus_kanon", "x": 17, "z": 80},
			{"n": "circus_hoepel", "x": 92, "z": 66},
			{"n": "circus_ballen", "x": 52, "z": 91},
			{"n": "circus_lamp", "x": 102, "z": 8}]}

static func tabel() -> Dictionary:
	return {
		"circus_toren": Callable(KamerCircus, "toren"),
		"circus_ton": Callable(KamerCircus, "ton"),
		"circus_kanon": Callable(KamerCircus, "kanon"),
		"circus_hoepel": Callable(KamerCircus, "hoepel"),
		"circus_ballen": Callable(KamerCircus, "ballen"),
		"circus_podest": Callable(KamerCircus, "podest"),
		"circus_lamp": Callable(KamerCircus, "lamp"),
		"circus_acrobaat": Callable(KamerCircus, "acrobaat"),
	}

static func personeel() -> Array:
	return [
		# the ringmaster on a stand of his own, one arm's length from the tower
		{"id": "p_spreekstalmeester", "kamer": ID, "kind": "varken", "vacht": "varken_vlek",
			"pak": "circus_directeur", "x": 18, "z": 56, "kijk": 1, "hoog": 6, "d": 0.4,
			"doet": ["kijk", "tril", "blij"], "prop": [{"n": "circus_podest", "dx": 0, "dz": 0}]},
		# the clown right of the door
		{"id": "p_clown", "kamer": ID, "kind": "hond", "vacht": "hond_wit",
			"pak": "circus_clown", "x": 91, "z": 25, "kijk": -1, "doet": ["blij", "kwispel", "kijk"]}]

static func pakken() -> Dictionary:
	return {
		"circus_directeur": [["jas", {"kl": ArtPersoneel.ROOD, "bies": ArtPersoneel.GOUD, "lang": 13}],
			["strikje", {"kl": ArtPersoneel.WIT}],
			["hogehoed", {"kl": ArtPersoneel.ZWART, "band": ArtPersoneel.ROOD}]],
		"circus_clown": [["jas", {"kl": ArtPersoneel.TURKOOIS, "stip": ArtPersoneel.GEEL, "lang": 12}],
			["strikje", {"kl": ArtPersoneel.ROOD}],
			["puntmuts", {"kl": ArtPersoneel.ROOD, "stip": ArtPersoneel.WIT, "pompon": ArtPersoneel.GEEL}]],
		"circus_acrobaat": [["jas", {"kl": ArtPersoneel.PAARS, "bies": ArtPersoneel.GOUD, "lang": 13}]],
	}

static func vachten() -> Dictionary:
	return {"konijn_sneeuw": {"b": Color("#F6F1EA"), "d": Color("#DAD2CB"), "e": Color("#F5A9BE"),
		"l": Color("#FFFFFF")}}

static func sfeer() -> String:
	return "speeldoos"

# ----------------------------------------------------------------- modellen

## A round drum of `h` layers on (cx, cz), only the shell a viewer sees: gold
## hoops at the foot and the rim, a cream head, a zigzag in cream round the body.
static func _ton(v: Array, cx: int, y0: int, cz: int, r: float, h: int, kl: Array, band_van := 0.16, band_op := 0.22) -> void:
	var n := int(ceil(r))
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var af := sqrt(float(x * x + z * z))
			if af > r:
				continue
			var rand := af > r - 1.5
			# the head
			v.append({"x": cx + x, "y": y0 + h - 1, "z": cz + z,
				"k": GOUD if rand else (ROOM_L if af < r - 2.6 else ROOM)})
			if not rand or x + z < -2:
				continue
			# round the drum from left to right on the screen
			var a := atan2(float(z - x), float(x + z)) / (PI * 0.5)
			var golf := absf(fposmod(a * 2.5, 1.0) - 0.5) * 2.0
			for y in h - 1:
				var k: Color = kl[0]
				if y < 2 or y == h - 2:
					k = GOUD if y != 1 else GOUD_D
				else:
					var t := float(y - 2) / maxf(1.0, float(h - 5))
					var band := band_van + golf * band_op
					if t < band * 0.8 or t > 1.0 - band * 0.8:
						k = ROOM
					elif t < band or t > 1.0 - band:
						k = kl[1]
				v.append({"x": cx + x, "y": y0 + y, "z": cz + z, "k": k})

## ONE drum, for the game's picture: `k` its colour (`TON_KL`), `h` its layers.
## More paint and less cream than in the room: a number hangs on its belly.
static func ton(p := {}) -> Array:
	var v: Array = []
	_ton(v, 0, 0, 0, 8.4, int(p.get("h", 18)), TON_KL[int(p.get("k", 0)) % TON_KL.size()], -0.02, 0.17)
	return v

## A gold star of `r` voxels, two thick, that looks along the viewer's diagonal:
## its flat side runs from the left to the right of the screen.
static func _ster(v: Array, cx: int, cy: int, cz: int, r: float) -> void:
	var n := int(ceil(r))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			if not _in_ster(float(i), float(j), r):
				continue
			for d in 2:
				v.append({"x": cx + i + d, "y": cy + j, "z": cz - i + d,
					"k": GOUD if absf(i) + absf(j) < r * 0.6 or d == 1 else GOUD_D})
			v.append({"x": cx + i + 1, "y": cy + j, "z": cz - i, "k": GOUD_D})

## Is (x, y) inside a five-pointed star of `r` with one point up?
static func _in_ster(x: float, y: float, r: float) -> bool:
	var af := sqrt(x * x + y * y)
	if af < 0.01:
		return true
	var h := fposmod(atan2(x, y), TAU / 5.0)
	h = minf(h, TAU / 5.0 - h)
	# the edge from the point (r at 0) to the notch (0.45 r at 36 degrees)
	var a := Vector2(r, 0.0)
	var b := Vector2.from_angle(PI / 5.0) * r * 0.45
	var q := Vector2.from_angle(h) * af
	return (b - a).cross(q - a) >= -0.6

## The tower of drums: three, two and one, side by side on the screen's own
## left-right line, a star on top.  THE thing of the room, twice an animal high.
static func toren(_p := {}) -> Array:
	var v: Array = []
	var h := 11
	var s := 9
	for i in 3:
		_ton(v, (i - 1) * s, 0, (1 - i) * s, 6.4, h, TON_KL[i])
	for i in 2:
		var a := i * s - int(s / 2.0)
		_ton(v, a, h, -a, 6.4, h, TON_KL[3 + i])
	_ton(v, 0, 2 * h, 0, 6.4, h, TON_KL[5])
	_ster(v, -1, 3 * h + 6, -1, 6.6)
	return v

## The cannon: a blue barrel full of stars that looks up over the ring, on two
## red wheels, its fuse sparking gold.
static func kanon(_p := {}) -> Array:
	var v: Array = []
	# the undercarriage
	ArtVorm.bx(v, -10, 3, -3, 14, 3, 7, ArtDecor.HOUT_D)
	ArtVorm.bx(v, -13, 1, -2, 5, 3, 5, ArtDecor.HOUT)
	# the barrel, along x and up: thicker at the mouth
	for i in 26:
		var t := float(i) / 25.0
		var mx := -8.0 + 19.0 * t
		var my := 7.0 + 14.0 * t
		var r := 4.6 + (1.5 if i > 22 or i < 3 else 0.0) + 0.5 * t
		for y in range(int(my - r - 1), int(my + r + 2)):
			for z in range(int(-r - 1), int(r + 2)):
				var af := Vector2((float(y) - my) * 1.22, float(z)).length()
				if af > r or (af < r - 2.0 and i < 25):
					continue
				var k := BLAUW
				if i > 22 or i < 2:
					k = GOUD
				elif i % 7 == 5:
					k = BLAUW_D
				elif (i * 3 + y * 5 + z * 7) % 17 == 0:
					k = ROOM_L
				if i == 25 and af < r - 1.6:
					k = Color("#33283F")
				v.append({"x": int(round(mx)), "y": y, "z": z, "k": k})
	# the fuse
	ArtVorm.bx(v, -10, 13, 0, 1, 3, 1, ROOM)
	ArtVorm.bx(v, -11, 15, 0, 1, 2, 1, VUUR[1])
	# two wheels in the x-y plane
	for wz in [-7, 6]:
		for x in range(-7, 8):
			for y in range(-7, 8):
				var af := sqrt(float(x * x + y * y))
				if af > 7.2 or y < -7:
					continue
				var spaak: bool = x == 0 or y == 0 or absi(x) == absi(y)
				if af > 5.2 or af < 2.0 or spaak:
					for d in 2:
						v.append({"x": x - 1, "y": y + 7, "z": wz + d,
							"k": GOUD if af < 2.0 else (ROOD if af > 5.2 else ROOD_L)})
	return v

## The burning hoop on its stand, across the ring: you look through it.
static func hoepel(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -3, 0, -9, 7, 2, 19, ROOD_D)
	ArtVorm.bx(v, -2, 2, -8, 5, 1, 17, ROOD)
	for z in [-8, 7]:
		ArtVorm.bx(v, 0, 3, z, 2, 7, 2, GOUD)
	for z in range(-17, 18):
		for y in range(-14, 19):
			var af := sqrt(float(z * z + y * y))
			if af < 9.4:
				continue
			# tongues of flame: every one its own length, all of them leaning up
			var a := atan2(float(y), float(z))
			var tong := absf(fposmod(a * 14.0 / TAU + 0.25 * sin(a * 3.0), 1.0) - 0.5) * 2.0
			var lang := 11.4 + tong * (2.0 + 2.6 * maxf(0.0, sin(a) + 0.35))
			if af > lang:
				continue
			var k := IJZER
			if af >= 10.5:
				var t := (af - 10.5) / maxf(0.8, lang - 10.5)
				k = VUUR[3] if t < 0.3 else (VUUR[0] if t < 0.55 else (VUUR[1] if t < 0.85 else VUUR[2]))
			for d in 2:
				v.append({"x": d, "y": y + 17, "z": z, "k": k})
	return v

## A drum-shaped table with three cups: the balls that bounce over it are drawn
## by the living background (`achter`), so they never stand still.
static func ballen(_p := {}) -> Array:
	var v: Array = []
	_ton(v, 0, 0, 0, 7.4, 8, [PAARS, Color("#7B56A6")])
	return v

## The ringmaster's stand: two round steps with a star band.
static func podest(_p := {}) -> Array:
	var v: Array = []
	_ton(v, 0, 0, 0, 7.6, 6, [BLAUW, BLAUW_D])
	return v

## A big lamp on a tripod, its glass toward the ring.
static func lamp(_p := {}) -> Array:
	var v: Array = []
	for i in 9:
		v.append({"x": -4 + int(i / 2.0), "y": i * 2, "z": 0, "k": IJZER_D})
		v.append({"x": -4 + int(i / 2.0), "y": i * 2 + 1, "z": 0, "k": IJZER_D})
		v.append({"x": 3 - int(i / 2.5), "y": i * 2, "z": 3 - int(i / 2.5), "k": IJZER})
		v.append({"x": 3 - int(i / 2.5), "y": i * 2 + 1, "z": 3 - int(i / 2.5), "k": IJZER})
	ArtVorm.ell(v, 0.0, 23.0, 0.0, 6.0, 6.0, 5.0, IJZER, {"e": 3.0})
	ArtVorm.ell(v, -3.0, 23.0, 4.0, 4.0, 4.6, 2.6, VUUR[3], {"e": 2.4})
	return v

## The rabbit of the trapeze, hanging by his hind paws: the guest model of the
## baker in a suit of its own, turned over; its feet are at the top (y = 18).
static func acrobaat(_p := {}) -> Array:
	var v: Array = ArtGasten.bouw("konijn", "blijB", "", "circus_acrobaat", "konijn_sneeuw")
	var som := Vector2.ZERO
	var top := 0
	for p in v:
		som += Vector2(float(p["x"]), float(p["z"]))
		top = maxi(top, int(p["y"]))
	var mid := (som / maxf(1.0, float(v.size()))).round()
	var uit: Array = []
	for p in v:
		uit.append({"x": int(p["x"]) - int(mid.x), "y": top - int(p["y"]), "z": int(p["z"]) - int(mid.y),
			"k": p["k"]})
	return uit

# --------------------------------------------------------------- het schilderwerk

## A point `d` voxel-px beside room point `m` on the SCREEN (right, down): what
## is round here is round for the child, not a skewed circle on a wall.
static func _bij(m: Vector3, d: Vector2) -> Vector3:
	return Vector3(m.x + d.x * 0.25, m.y - d.y * 0.5, m.z - d.x * 0.25)

static func _schijf(p: VloerPenseel, m: Vector3, rx: float, ry: float, kl: Color, van := 0.0,
		tot := TAU, hoeken := 14) -> void:
	var pt: Array = []
	for j in hoeken + 1:
		var h := lerpf(van, tot, float(j) / float(hoeken))
		pt.append(_bij(m, Vector2(cos(h) * rx, sin(h) * ry)))
	p.vlak(pt, kl)

## Cloth from a0 to a1 along a wall ("z" the back one), from y0 to y1.
static func _doek(p: VloerPenseel, wand: String, a0: float, a1: float, y0: float, y1: float,
		onder: Color, boven: Color) -> void:
	if a1 - a0 < 0.01 or y1 - y0 < 0.01:
		return
	if wand == "z":
		p.op_achterwand(a0, a1, y0, y1, onder, boven)
	else:
		p.op_zijwand(a0, a1, y0, y1, onder, boven)

static func schilder(p: VloerPenseel, r) -> void:
	_dak(p)
	_wand(p, "z", float(r.w))
	_wand(p, "x", float(r.d))
	_mast(p)
	_piste(p)
	_tribune(p, float(r.w), float(r.d))

## The roof: the stripes of the walls run on to one point high over the ring,
## dark up there; past the end of each wall the cloth goes on round the seats.
static func _dak(p: VloerPenseel) -> void:
	var top := Vector3(0, PUNT * 0.5, 0)
	# the corner, between the first stripes of the two halves
	p.verloop([Vector3(-3, WAND, 0), Vector3(0, WAND, -3), top], [Color("#A53D3B"), Color("#A53D3B"), Color("#4A2042")])
	for wand in ["z", "x"]:
		var a := 0.0
		var i := 0
		while a < 420.0:
			# past the wall the stripes are wider, or they shimmer up there
			var b := a + (9.0 if a < 108.0 else 18.0)
			var q0 := Vector3(a, WAND, -3) if wand == "z" else Vector3(-3, WAND, a)
			var q1 := Vector3(b, WAND, -3) if wand == "z" else Vector3(-3, WAND, b)
			var rood := i % 2 == 0
			var ver := clampf((a - 90.0) / 90.0, 0.0, 1.0)
			var kl := (Color("#B8453F") if rood else Color("#E3BD80")) if wand == "z" \
				else (Color("#C24F47") if rood else Color("#EBC78B"))
			kl = kl.lerp(DONKER_L, ver * 0.7)
			var hoog := (Color("#4A2042") if rood else Color("#6B3F55"))
			p.verloop([q0, q1, top], [kl, kl, hoog])
			# past the wall the cloth ends in a scallop over the dark
			if a >= (108.0 if wand == "z" else 99.0):
				var m := (q0 + q1) * 0.5
				_schijf(p, m, (b - a) * 1.05, 11.0, kl, 0.0, PI, 8)
			a = b
			i += 1

## The mast that carries the tent, in the back corner: red and cream turning
## round it, all the way up to where the cloth comes together.
static func _mast(p: VloerPenseel) -> void:
	var o := Vector3.ZERO
	var y := 0.0
	var i := 0
	while y < PUNT:
		var y1 := minf(PUNT, y + 11.0)
		var ver := clampf((y - 112.0) / (PUNT - 112.0), 0.0, 1.0)
		var kl := (GOUD if i % 2 == 0 else ROOD).lerp(Color("#5B2C4C"), ver * 0.8)
		var b0 := lerpf(4.4, 1.6, y / PUNT)
		var b1 := lerpf(4.4, 1.6, y1 / PUNT)
		p.vlak([_bij(o, Vector2(-b0, -y)), _bij(o, Vector2(0, -y + 3.0)), _bij(o, Vector2(0, -y1 + 3.0)),
			_bij(o, Vector2(-b1, -y1))], kl.darkened(0.16))
		p.vlak([_bij(o, Vector2(0, -y + 3.0)), _bij(o, Vector2(b0, -y)), _bij(o, Vector2(b1, -y1)),
			_bij(o, Vector2(0, -y1 + 3.0))], kl)
		y = y1
		i += 1

## One wall: stripes of cloth with a fold in each, a valance of scallops along
## the top, bulbs on it.  The door stays free (this paints over the door frame).
static func _wand(p: VloerPenseel, wand: String, lang: float) -> void:
	var a := 0.0
	var i := 0
	while a < lang - 0.01:
		var b := minf(lang, a + 9.0)
		var rood := i % 2 == 0
		var licht := 0.0 if wand == "z" else 0.06
		var kl := (ROOD if rood else ROOM).lightened(licht)
		var laag := (ROOD_D if rood else ROOM_D).lightened(licht)
		for stuk in _om_de_deur(wand, a, b):
			_doek(p, wand, stuk[0], stuk[1], stuk[2], WAND, laag.lerp(kl, 0.35), kl.lightened(0.06))
		# the fold: a darker sliver at the right side of each stripe
		for stuk in _om_de_deur(wand, b - 1.6, b):
			_doek(p, wand, stuk[0], stuk[1], stuk[2], WAND, laag.darkened(0.06), laag)
		a = b
		i += 1
	# the skirting: the wooden edge of the seats' floor, gold on top
	for stuk in _om_de_deur(wand, 0.0, lang):
		if float(stuk[2]) < 1.0:
			_doek(p, wand, stuk[0], stuk[1], 0.0, 4.0, Color("#7E2F3B"), Color("#93384099"))
			_doek(p, wand, stuk[0], stuk[1], 4.0, 5.0, GOUD_D, GOUD)
	# the valance
	a = 0.0
	i = 0
	while a < lang - 0.01:
		var b := minf(lang, a + 9.0)
		var kl2 := BLAUW if i % 2 == 0 else GOUD
		if wand == "x":
			kl2 = kl2.lightened(0.08)
		var m := (a + b) * 0.5
		var pt: Array = []
		for j in 9:
			var h := PI * float(j) / 8.0
			var q := m - cos(h) * (b - a) * 0.5
			var y := float(WAND) - 6.0 - sin(h) * 5.0
			pt.append(Vector3(q, y, 0) if wand == "z" else Vector3(0, y, q))
		p.vlak(pt, kl2.darkened(0.08))
		_doek(p, wand, a, b, WAND - 6.0, WAND, kl2.darkened(0.08), kl2.lightened(0.08))
		# a bulb under every second scallop
		var bol := Vector3(m, WAND - 12.6, 0.2) if wand == "z" else Vector3(0.2, WAND - 12.6, m)
		_schijf(p, bol, 2.6, 2.6, Color("#FFF3B8"), 0.0, TAU, 10)
		a = b
		i += 1

## The strip a0..a1 of a wall as pieces [a0, a1, from which height] round the door.
static func _om_de_deur(wand: String, a0: float, a1: float) -> Array:
	var d0 := float(DEUR) - 1.0
	var d1 := float(DEUR + DEUR_B) + 1.0
	if wand != "z" or a1 <= d0 or a0 >= d1:
		return [[a0, a1, 0.0]]
	var uit: Array = [[maxf(a0, d0), minf(a1, d1), 27.4]]
	if a0 < d0:
		uit.append([a0, d0, 0.0])
	if a1 > d1:
		uit.append([d1, a1, 0.0])
	return uit

## The ring: raked sawdust, a pale star, and the curb round it in 28 blocks of
## red and cream, with the sides you see from where you sit.
static func _piste(p: VloerPenseel) -> void:
	var m := Vector3(RING.x, 0, RING.y)
	p.rond(m, RING_UIT + 4.0, Color("#C99659"), "y", 40)
	p.rond(m, RING_IN + 1.0, ZAAGSEL, "y", 40)
	for k in 4:
		p.rond(m, RING_IN - 3.0 - k * 7.0, ZAAGSEL_L if k % 2 == 0 else ZAAGSEL, "y", 36)
	# the star, one point toward the back corner
	var ster: Array = []
	for j in 10:
		var h := TAU * float(j) / 10.0 - PI * 0.75
		var s := 17.0 if j % 2 == 0 else 7.4
		ster.append(m + Vector3(cos(h) * s, 0, sin(h) * s))
	for j in 5:
		p.vlak([m, ster[(j * 2 + 9) % 10], ster[j * 2], ster[j * 2 + 1]], Color("#E8A94E") if j % 2 == 0 else Color("#EDB45C"))
	var n := 28
	for ronde in 2:
		for j in n:
			var h0 := TAU * float(j) / float(n)
			var h1 := TAU * float(j + 1) / float(n)
			var mid := (h0 + h1) * 0.5
			var kijkt := cos(mid) + sin(mid)
			var kl := ROOD if j % 2 == 0 else ROOM_L
			var a := Vector3(cos(h0), 0, sin(h0))
			var b := Vector3(cos(h1), 0, sin(h1))
			var hoog := Vector3(0, RING_HOOG, 0)
			if ronde == 0:
				# the inner side of the far half, the outer side of the near half
				if kijkt < 0.0:
					p.vlak([m + a * RING_IN, m + b * RING_IN, m + b * RING_IN + hoog, m + a * RING_IN + hoog],
						kl.darkened(0.22))
			else:
				if kijkt >= 0.0:
					p.vlak([m + a * RING_UIT, m + b * RING_UIT, m + b * RING_UIT + hoog, m + a * RING_UIT + hoog],
						kl.darkened(0.16 if cos(mid) > sin(mid) else 0.3))
				p.vlak([m + a * RING_IN + hoog, m + b * RING_IN + hoog, m + b * RING_UIT + hoog,
					m + a * RING_UIT + hoog], kl)

## The edge of the ring's floor and the audience in front of it: rows of dark
## heads with the ears of the hotel's animals, a balloon here and there.
static func _tribune(p: VloerPenseel, w: float, d: float) -> void:
	p.verloop([Vector3(0, 0, d), Vector3(w, 0, d), Vector3(w, -7, d), Vector3(0, -7, d)],
		[Color("#8E333B"), Color("#A23E42"), Color("#6E2734"), Color("#6E2734")])
	p.verloop([Vector3(w, 0, 0), Vector3(w, 0, d), Vector3(w, -7, d), Vector3(w, -7, 0)],
		[Color("#B8474A"), Color("#A23E42"), Color("#7E2C38"), Color("#7E2C38")])
	p.vlak([Vector3(0, 0, d), Vector3(w, 0, d), Vector3(w, -1.4, d), Vector3(0, -1.4, d)], GOUD_D)
	p.vlak([Vector3(w, 0, 0), Vector3(w, 0, d), Vector3(w, -1.4, d), Vector3(w, -1.4, 0)], GOUD)
	for rij in 5:
		var kl: Color = [KOP_1, KOP_2, KOP_3, KOP_3, KOP_3][rij]
		if rij > 2:
			kl = kl.darkened(0.12 * float(rij - 2))
		for kant in 2:
			var lang := w if kant == 0 else d
			var n := int(lang / 12.0) + 5 + rij
			for j in n:
				var a := -30.0 + (float(j) + 0.5 * float(rij % 2)) * 12.0
				if a > lang + 6.0:
					continue
				var diep := 9.0 + float(rij) * 9.0
				var m := Vector3(a, -9.0, d + diep) if kant == 0 else Vector3(w + diep, -9.0, a)
				_toeschouwer(p, m, (j * 5 + rij * 3 + kant * 2) % 6, kl, rij == 0 and j % 4 == 1, j + kant)

## One dark head: `soort` says whose ears.
static func _toeschouwer(p: VloerPenseel, m: Vector3, soort: int, kl: Color, ballon: bool, nr: int) -> void:
	if ballon:
		var b := _bij(m, Vector2(9, -34))
		p.vlak([_bij(m, Vector2(6, 2)), _bij(m, Vector2(7.2, 2)), _bij(b, Vector2(0.6, 8)), _bij(b, Vector2(-0.6, 8))],
			Color("#6B4A78"))
		var bk: Color = [ROOD, BLAUW, GOUD, GROEN][nr % 4]
		_schijf(p, b, 7.0, 8.2, bk.darkened(0.1))
		_schijf(p, _bij(b, Vector2(-2.2, -2.8)), 1.8, 2.2, bk.lightened(0.45))
	match soort:
		0, 3:      # a rabbit
			_schijf(p, _bij(m, Vector2(-4, -15)), 2.6, 9.0, kl)
			_schijf(p, _bij(m, Vector2(4, -15)), 2.6, 9.0, kl)
		1:         # a cat
			p.vlak([_bij(m, Vector2(-10, -3)), _bij(m, Vector2(-9, -16)), _bij(m, Vector2(-1, -8))], kl)
			p.vlak([_bij(m, Vector2(10, -3)), _bij(m, Vector2(9, -16)), _bij(m, Vector2(1, -8))], kl)
		2:         # a dog
			_schijf(p, _bij(m, Vector2(-9.5, -1)), 3.6, 7.0, kl)
			_schijf(p, _bij(m, Vector2(9.5, -1)), 3.6, 7.0, kl)
		4:         # a bear
			_schijf(p, _bij(m, Vector2(-7, -8)), 4.0, 4.0, kl)
			_schijf(p, _bij(m, Vector2(7, -8)), 4.0, 4.0, kl)
		_:         # somebody in a hat
			p.vlak([_bij(m, Vector2(-9, -7)), _bij(m, Vector2(9, -7)), _bij(m, Vector2(9, -9.6)), _bij(m, Vector2(-9, -9.6))], kl)
			p.vlak([_bij(m, Vector2(-5.5, -8)), _bij(m, Vector2(5.5, -8)), _bij(m, Vector2(5.5, -19)), _bij(m, Vector2(-5.5, -19))], kl)
	_schijf(p, m, 10.0, 9.4, kl)
	_schijf(p, _bij(m, Vector2(0, 15)), 13.0, 10.0, kl)

# ------------------------------------------------------------- wat er beweegt

## Two spotlights that sweep the ring, the rabbit on the trapeze, flags on two
## ropes, the balls that never fall.  At t = 0 (reduced motion) the rabbit hangs
## a little to the right, over the star.
static func achter(laag: AchterLaag, r, t: float) -> void:
	_licht(laag, Vector3(0.5, 47, 76), Vector2(RING.x + 15.0 * sin(t * 0.5), RING.y + 13.0 * cos(t * 0.37)),
		Color(1.0, 0.94, 0.62, 0.27))
	_licht(laag, Vector3(92, 47, 0.5), Vector2(RING.x - 17.0 * cos(t * 0.43), RING.y + 14.0 * sin(t * 0.6)),
		Color(0.78, 0.88, 1.0, 0.24))
	_vlaggen(laag, float(r.w), float(r.d), t)
	_trapeze(laag, t)
	_jongleer(laag, t)

static func _licht(laag: AchterLaag, van: Vector3, op: Vector2, kl: Color) -> void:
	var a := laag.punt(van)
	var m := laag.punt(Vector3(op.x, 0.2, op.y))
	var maat := Vector2(46, 23)
	var vlek := PackedVector2Array()
	for j in 20:
		var h := TAU * float(j) / 20.0
		vlek.append(m + Vector2(cos(h) * maat.x, sin(h) * maat.y))
	# the two outermost points of the spot, seen from the lamp
	var l := vlek[0]
	var rr := vlek[0]
	for q in vlek:
		if (q - a).angle_to(l - a) > 0.0:
			l = q
		if (q - a).angle_to(rr - a) < 0.0:
			rr = q
	laag.draw_colored_polygon(PackedVector2Array([a, l, rr]), Color(kl, kl.a * 0.5))
	laag.draw_colored_polygon(vlek, kl)
	laag.draw_circle(a, 7.0, IJZER_D)
	laag.draw_circle(a, 5.0, Color(kl, 1.0))

const VLAG_KL: Array[Color] = [ROOD_L, GOUD, BLAUW, WIT, GROEN]

## Two ropes of flags from the top of the tent to the two far ends of the walls.
static func _vlaggen(laag: AchterLaag, w: float, d: float, t: float) -> void:
	for kant in 2:
		var a := Vector2(0, -PUNT * 0.86)
		var b := laag.punt(Vector3(w, WAND - 2, 0)) if kant == 0 else laag.punt(Vector3(0, WAND - 2, d))
		var vorig := a
		for i in range(1, 11):
			var f := float(i) / 10.0
			var p := a.lerp(b, f) + Vector2(0, sin(f * PI) * 52.0 + sin(t * 1.6 + f * 7.0) * 2.0)
			laag.draw_line(vorig, p, Color("#F4DDB0"), 1.2)
			if i < 10:
				var zwaai := sin(t * 2.4 + float(i) * 1.3 + kant) * 3.0
				laag.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -1), p + Vector2(7, 1),
					p + Vector2(zwaai, 16)]), VLAG_KL[(i + kant * 2) % VLAG_KL.size()])
			vorig = p

## The trapeze between the tower and the door, and who hangs on it.
static func _trapeze(laag: AchterLaag, t: float) -> void:
	var hoek := 0.18 * cos(t * 1.55 + 1.2)
	var top := Vector2(TRAPEZE, -PUNT * 0.9)
	var lang := 176.0
	var m := top + Vector2(sin(hoek), cos(hoek)) * lang
	var dwars := Vector2(cos(hoek), -sin(hoek)) * 17.0
	for s in [-1.0, 1.0]:
		laag.draw_line(top + Vector2(s * 9.0, 0), m + dwars * s, Color("#F7E3B6"), 1.6)
	laag.draw_line(m - dwars * 1.15, m + dwars * 1.15, GOUD, 3.4)
	# the rabbit: its paws on the bar, a little behind the swing
	var pl = World.plaat("circus_acrobaat", int(World.schaal()["g"]), {}, 0)
	if pl == null:
		return
	var f := 1.0 / float(maxi(1, int(World.schaal()["g"])))
	laag.draw_set_transform(m, -hoek * 0.8 - 0.12 * sin(t * 1.55), Vector2.ONE)
	laag.draw_texture_rect(pl.tex, Rect2(Vector2(-pl.w * f * 0.5, -6.0), Vector2(pl.w, pl.h) * f), false)
	laag.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Three balls over their drum, in the air by turns.
static func _jongleer(laag: AchterLaag, t: float) -> void:
	for i in 3:
		var h := absf(sin(t * 2.6 + float(i) * PI / 3.0 + 0.5))
		var p := laag.punt(Vector3(52.0 + float(i - 1) * 3.2, 9.0, 91.0 - float(i - 1) * 3.2)) - Vector2(0, h * 34.0 + 2.0)
		laag.draw_circle(p, 5.4, [ROOD_L, GOUD, BLAUW][i])
		laag.draw_circle(p + Vector2(-1.7, -1.9), 1.5, Color(1, 1, 1, 0.75))
