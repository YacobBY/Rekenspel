class_name KamerBerghut
extends RefCounted
## Berghut 🏔️ — a room of 2026-12-31 (`docs/ontwerp/tien-kamers.md`), whole in
## this file: data, models, staff, living background.  What each function is
## for: `kamers/pakket.gd`.
##
## So high in the tower that it snows: a deck over the clouds.  On the left the
## log wall of the hut with the lift in it, under a roof heavy with snow and
## icicles; on the right no wall at all but THE MOUNTAIN, a face of blue ice whose
## crest runs up out of the picture.  In front of it stands the climbing pillar
## with its coloured holds, the thing `games/ijswand` hangs on.
##
## The room data only asks for two plain walls (`kleuren`); `schilder` paints the
## logs, the ice, the roof and the rock under the deck over them, once.  What
## moves is in `achter`: clouds under the deck, snow that slides off the roof, a
## chamois on the crest, a drop from an icicle.

const ID := "berghut"
const NAMEN: Array[String] = ["berghut_ijswand", "berghut_kachel", "berghut_skis",
	"berghut_sneeuwpop", "berghut_slee", "berghut_spar", "berghut_vaatje", "berghut_hout",
	"berghut_choco"]

const W := 108
const D := 96
const WAND := 56

const IJS := Color("#A9D8F0")
const IJS_L := Color("#CDEBF8")
const IJS_D := Color("#86C0E2")
const IJS_DD := Color("#6AA7D1")
const SNEEUW := Color("#FFFFFF")
const SNEEUW_D := Color("#E2EEF8")
const BALK := Color("#C08E5E")
const BALK_L := Color("#D3A472")
const BALK_D := Color("#9C6D45")
const ROTS := Color("#8FA3B8")
const ROTS_D := Color("#73889F")
const ROOD := Color("#E4574B")
const IJZER := Color("#5A5563")
const IJZER_D := Color("#45404E")
## The holds of a climbing wall: every one another colour.
const GREPEN := [Color("#F29A4A"), Color("#F27BA0"), Color("#F6D35B"), Color("#7CCB8A"), Color("#B79AE8")]

## The crest of the mountain along the back wall: [x, height].  It passes over the
## top of a Chrome tab's room part on purpose; on a full screen it stands free
## against the sky.
const KAM := [[0, 64], [9, 73], [17, 70], [27, 82], [37, 79], [47, 92], [57, 82],
	[66, 86], [76, 72], [86, 76], [97, 62], [108, 56]]

static func kamer() -> Dictionary:
	return {"id": ID, "naam": "Berghut", "icoon": "🏔️", "w": W, "d": D,
		"wand": WAND, "vloer": "hout", "loop": 1.5, "etage": 7,
		"kern": [-76, 82],
		"lift": {"wand": "x", "at": 28, "breed": 12}, "deuren": [],
		"kleuren": {"vloer": [Color("#DDB88E"), Color("#D2AA7E"), Color("#C2976B")],
			"wand": [IJS, IJS, BALK, BALK], "top": SNEEUW, "plint": Color("#8FB9D6"),
			"lucht": [Color("#7DBCE8"), Color("#EAF5FC")]},
		"schilder": Callable(KamerBerghut, "schilder"),
		"achter": Callable(KamerBerghut, "achter"),
		"leven": [
			{"soort": "stoom", "x": 13, "z": 76, "y": 30, "elke": 9},
			{"soort": "rook", "x": 13, "z": 68, "y": 66, "elke": 14},
			{"soort": "stoom", "x": 40, "z": 84, "y": 17, "elke": 17},
			{"soort": "vlok", "x": 30, "z": 30, "y": 62, "elke": 9},
			{"soort": "vlok", "x": 70, "z": 34, "y": 60, "elke": 8},
			{"soort": "vlok", "x": 58, "z": 76, "y": 58, "elke": 10}],
		"mijd": [{"x0": 23, "x1": 59, "z0": 0, "z1": 18}],
		"decor": [
			{"n": "berghut_ijswand", "x": 41, "z": 8},
			{"n": "berghut_skis", "x": 2, "z": 14, "ver": true},
			{"n": "berghut_kachel", "x": 13, "z": 72},
			{"n": "berghut_sneeuwpop", "x": 90, "z": 14},
			{"n": "berghut_slee", "x": 86, "z": 62},
			{"n": "berghut_choco", "x": 40, "z": 84},
			# scenery in the two tips, for a wide screen
			{"n": "berghut_hout", "x": 6, "z": 90},
			{"n": "berghut_spar", "x": 102, "z": 8}]}

static func tabel() -> Dictionary:
	var uit := {}
	for n in NAMEN:
		uit[n] = Callable(KamerBerghut, String(n).trim_prefix("berghut_"))
	return uit

# ------------------------------------------------------------------ modellen

## Only what the viewer can see: a voxel with a neighbour in front of it, over it
## AND right of it is inside the thing.  Saves half the baking of a round shape.
static func _schil(v: Array) -> Array:
	var er := {}                      # two shapes in one place: the later one is seen
	for p in v:
		er[Vector3i(p["x"], p["y"], p["z"])] = p
	var uit: Array = []
	for q: Vector3i in er:
		var p: Dictionary = er[q]
		if er.has(q + Vector3i(1, 0, 0)) and er.has(q + Vector3i(0, 1, 0)) and er.has(q + Vector3i(0, 0, 1)):
			continue
		uit.append(p)
	return uit

## A shade of ice for a facet: the same place always the same one.
static func _facet(a: int, b: int) -> Color:
	var h := absi((a * 73 + b * 151 + a * b * 7) % 11)
	return [IJS_D, IJS_L, IJS, IJS_DD, IJS, IJS_D, IJS, IJS_L, IJS_D, IJS, IJS_DD][h]

## THE eye-catcher: a spire of ice as tall as the wall — pillars of different
## heights grown together, snow on every top —, coloured holds zigzagging up it, a
## red rope and a flag on the top.
static func ijswand(_p := {}) -> Array:
	var v: Array = []
	# [x0, x1, front z, height]
	for b: Array in [[-17, -13, 2, 17], [-12, -7, 5, 31], [-6, 5, 7, 47], [6, 11, 4, 38], [12, 16, 1, 22]]:
		var x1: int = b[1]
		var voor: int = b[2]
		var h: int = b[3]
		for x in range(int(b[0]), x1 + 1):
			# the top slopes, as broken ice does
			var top := h - absi(x * 2 - int(b[0]) - x1) / 3
			for y in top:
				for z in range(-5, voor + 1):
					# the shell alone, see `_schil`
					if x < x1 and y < top - 2 and z < voor:
						continue
					var kl := _facet(int(floor(float(x * 2 + y) / 9.0)), int(floor(float(y - x) / 11.0)))
					if z == voor and x == int(b[0]):
						kl = SNEEUW                       # a bright edge down every pillar
					if y >= top - 2 or (y == top - 3 and (x * 5 + z) % 3 == 0):
						kl = SNEEUW
					v.append({"x": x, "y": y, "z": z, "k": kl})
	v = _schil(v)
	# the holds, two voxels out of the ice
	var g := [[-5, 5, 8], [1, 12, 8], [-11, 17, 6], [-5, 20, 8], [6, 24, 5], [1, 27, 8], [-5, 33, 8], [1, 39, 8]]
	for i in g.size():
		ArtVorm.bx(v, g[i][0], g[i][1], g[i][2], 5, 4, 2, GREPEN[i % GREPEN.size()])
	# the rope down the middle, its end on the snow
	ArtVorm.bx(v, 0, 0, 8, 1, 44, 1, ROOD)
	ArtVorm.bx(v, 0, 0, 9, 6, 1, 1, ROOD)
	ArtVorm.bx(v, 5, 0, 10, 1, 1, 4, ROOD)
	# the flag
	ArtVorm.bx(v, -1, 45, 0, 1, 15, 1, BALK_D)
	ArtVorm.bx(v, 0, 53, 0, 10, 6, 1, ROOD)
	ArtVorm.bx(v, 0, 55, 0, 10, 2, 1, SNEEUW)
	return v

## A pot-bellied stove with a glowing door, its pipe up through the roof and a
## blue enamel kettle on it (the steam is the room's `leven`).
static func kachel(_p := {}) -> Array:
	var v: Array = []
	for px in [-5, 4]:
		for pz in [-5, 4]:
			ArtVorm.bx(v, px, 0, pz, 2, 3, 2, IJZER_D)
	ArtVorm.ell(v, 0.0, 10.0, 0.0, 8.0, 7.6, 8.0, IJZER, {"e": 2.8, "ymin": 3})
	ArtVorm.ell(v, 0.0, 18.0, 0.0, 7.0, 1.0, 7.0, IJZER_D, {"e": 4.0})
	v = _schil(v)
	# the door with the fire behind it, on the side that faces the room
	for p in v:
		if int(p["x"]) >= 6 and absi(int(p["z"])) <= 4 and int(p["y"]) >= 6 and int(p["y"]) <= 12:
			p["k"] = Color("#FFB23E") if int(p["y"]) < 9 else Color("#FF8A3D")
			if int(p["y"]) == 6 or int(p["y"]) == 12 or absi(int(p["z"])) == 4:
				p["k"] = IJZER_D
	ArtVorm.bx(v, 9, 4, -1, 1, 1, 3, ArtDecor.GOUD)
	# the pipe, behind the kettle, past the edge of the roof
	ArtVorm.bx(v, -2, 19, -6, 4, 40, 4, IJZER)
	for y in [26, 38, 50]:
		ArtVorm.verf(v, -2, 1, y, y, -6, -3, ArtDecor.METAAL)
	ArtVorm.bx(v, -4, 59, -8, 8, 2, 8, IJZER_D)
	ArtVorm.bx(v, -4, 61, -8, 8, 1, 8, SNEEUW)
	# the kettle
	var k: Array = []
	ArtVorm.ell(k, 0.0, 22.0, 3.0, 4.2, 3.6, 4.2, Color("#5E93D6"), {"e": 2.4, "ymin": 19})
	ArtVorm.bx(k, -1, 25, 2, 2, 2, 2, Color("#3F6FB0"))
	ArtVorm.bx(k, 4, 22, 2, 2, 1, 2, Color("#5E93D6"))
	ArtVorm.bx(k, 5, 23, 2, 2, 2, 2, Color("#5E93D6"))
	v.append_array(_schil(k))
	for z in [0, 6]:
		ArtVorm.bx(v, 0, 25, z, 1, 3, 1, IJZER_D)
	ArtVorm.bx(v, 0, 28, 0, 1, 1, 7, IJZER_D)
	return v

## Two pairs of skis and their poles against the logs (thin in x: a wall piece).
static func skis(_p := {}) -> Array:
	var v: Array = []
	var paar := [[-9, ROOD, Color("#FFFFFF"), 36], [-5, ROOD, Color("#FFFFFF"), 35],
		[2, Color("#F6D35B"), Color("#4A68A8"), 32], [6, Color("#F6D35B"), Color("#4A68A8"), 33]]
	for s: Array in paar:
		ArtVorm.bx(v, 0, 0, s[0], 1, s[3], 3, s[1])
		ArtVorm.bx(v, 1, int(s[3]) - 1, int(s[0]), 2, 2, 3, s[1])
		ArtVorm.verf(v, 0, 0, 10, 14, s[0], int(s[0]) + 2, s[2])
		ArtVorm.verf(v, 0, 0, 22, 24, s[0], int(s[0]) + 2, s[2])
		ArtVorm.bx(v, 1, 12, s[0], 2, 3, 3, IJZER)
	for z in [-12, 11]:
		ArtVorm.bx(v, 0, 0, z, 1, 26, 1, ArtDecor.METAAL)
		ArtVorm.bx(v, 0, 26, z, 1, 4, 1, IJZER_D)
		ArtVorm.bx(v, 0, 3, z - 1, 1, 1, 3, IJZER_D)
	return v

## A snowman with a saucepan for a hat and his carrot towards the room.
static func sneeuwpop(_p := {}) -> Array:
	var b: Array = []
	ArtVorm.ell(b, 0.0, 6.0, 0.0, 9.0, 7.5, 9.0, SNEEUW, {"e": 2.4, "ymin": 0})
	ArtVorm.ell(b, 0.0, 17.0, 0.0, 6.6, 6.2, 6.6, SNEEUW, {"e": 2.3})
	ArtVorm.ell(b, 0.0, 27.0, 0.0, 5.4, 5.0, 5.4, SNEEUW, {"e": 2.4})
	for p in b:
		if int(p["y"]) in [21, 22]:
			p["k"] = ROOD
	var v := _schil(b)
	# scarf end, buttons, eyes, smile and the carrot on the side towards +z
	ArtVorm.bx(v, 3, 15, 5, 3, 7, 2, ROOD)
	ArtVorm.bx(v, 3, 15, 5, 3, 1, 2, SNEEUW_D)
	for y in [12, 17]:
		ArtVorm.bx(v, -1, y, 7 if y == 17 else 8, 2, 2, 1, IJZER_D)
	for x in [-4, 2]:
		ArtVorm.bx(v, x, 28, 5, 2, 2, 1, IJZER_D)
	ArtVorm.bx(v, -1, 26, 5, 2, 2, 5, Color("#F29A4A"))
	ArtVorm.bx(v, -1, 26, 10, 1, 1, 2, Color("#F29A4A"))
	# arms: two branches, one waves
	for i in 7:
		ArtVorm.bx(v, 6 + i, 18 + i, 0, 1, 1, 1, ArtDecor.STAM)
		ArtVorm.bx(v, -7 - i, 18 - int(i / 2.0), 1, 1, 1, 1, ArtDecor.STAM)
	ArtVorm.bx(v, 12, 25, 0, 1, 3, 1, ArtDecor.STAM)
	ArtVorm.bx(v, 13, 23, 0, 2, 1, 1, ArtDecor.STAM)
	# the pan
	var h: Array = []
	ArtVorm.ell(h, -0.5, 32.0, -0.5, 5.6, 0.6, 5.6, Color("#5E93D6"), {"e": 3.0})
	ArtVorm.ell(h, -0.5, 35.0, -0.5, 4.6, 3.2, 4.6, Color("#5E93D6"), {"e": 5.0, "ymin": 33})
	v.append_array(_schil(h))
	ArtVorm.bx(v, 4, 34, -1, 6, 1, 2, Color("#3F6FB0"))
	return v

## A wooden sledge with a red blanket and a rucksack on it.
static func slee(_p := {}) -> Array:
	var v: Array = []
	for z in [-6, 5]:
		ArtVorm.bx(v, -12, 0, z, 23, 1, 2, ArtDecor.METAAL)
		ArtVorm.bx(v, -11, 1, z, 22, 1, 2, BALK_D)
		ArtVorm.bx(v, 11, 1, z, 2, 2, 2, BALK_D)
		ArtVorm.bx(v, 12, 3, z, 2, 4, 2, BALK_D)
		for x in [-8, 0, 7]:
			ArtVorm.bx(v, x, 2, z, 2, 3, 2, BALK_D)
	for z in [-7, -4, -1, 2, 5]:
		ArtVorm.bx(v, -12, 5, z, 25, 1, 2, BALK_L)
	ArtVorm.bx(v, 13, 6, -6, 1, 1, 13, ROOD)
	# the blanket hangs over the side
	ArtVorm.bx(v, -10, 6, -7, 12, 1, 14, ROOD)
	ArtVorm.bx(v, -10, 2, 7, 12, 5, 1, ROOD)
	ArtVorm.verf(v, -10, 1, 3, 3, 7, 7, SNEEUW)
	ArtVorm.verf(v, -7, -6, 6, 6, -7, 7, SNEEUW)
	# the rucksack
	var r: Array = []
	ArtVorm.ell(r, -4.0, 11.0, 0.0, 4.6, 5.0, 5.0, Color("#6BAF78"), {"e": 3.2, "ymin": 7})
	v.append_array(_schil(r))
	ArtVorm.bx(v, 1, 8, -2, 1, 4, 5, Color("#4E8F5E"))
	ArtVorm.bx(v, -8, 16, -4, 9, 3, 8, Color("#F6D35B"))
	return v

## A spruce with snow on every branch.
static func spar(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -2, 0, -2, 4, 6, 4, ArtDecor.STAM)
	for laag in 5:
		var r := 11.0 - laag * 2.0
		var y0 := 5 + laag * 8
		for j in 9:
			var rr := maxf(0.8, r * (1.0 - float(j) / 11.0))
			ArtVorm.ell(v, 0.0, y0 + j, 0.0, rr, 0.5, rr,
				SNEEUW if j >= 7 or (j >= 3 and j % 2 == 1) else Color("#6FA98B"), {"e": 2.0})
	ArtVorm.bx(v, -1, 46, -1, 2, 3, 2, SNEEUW)
	return _schil(v)

## The rescue dog's little barrel, a red heart on it.
static func vaatje(_p := {}) -> Array:
	var v: Array = []
	for z in range(-5, 6):
		var r := 4.4 if absi(z) <= 3 else 3.6
		for x in range(-5, 6):
			for y in range(-5, 6):
				if x * x + y * y <= r * r:
					var kl := BALK_L if (x + y) % 3 != 0 else BALK
					if absi(z) in [2, 3]:
						kl = IJZER
					v.append({"x": x, "y": y + 5, "z": z, "k": kl})
	v = _schil(v)
	for q: Array in [[-2, 7], [-1, 8], [1, 8], [2, 7], [-2, 6], [-1, 7], [0, 7], [1, 7], [2, 6], [0, 6], [-1, 6],
			[1, 6], [-1, 5], [0, 5], [1, 5], [0, 4]]:
		v.append({"x": q[0], "y": q[1] - 1, "z": 6, "k": ROOD})
	return v

## A tree stump for a table: two mugs of hot chocolate with a cloud of cream, and two
## stools to drink them on.
static func choco(_p := {}) -> Array:
	var v: Array = []
	ArtVorm.ell(v, 0.0, 4.0, 0.0, 7.4, 5.4, 7.4, ArtDecor.STAM, {"e": 7.0, "ymin": 0})
	for p in v:
		if int(p["y"]) >= 8:
			var ring := int(sqrt(float(p["x"]) * float(p["x"]) + float(p["z"]) * float(p["z"])))
			p["k"] = ArtDecor.HOUT_L if ring % 2 == 0 else BALK_L
	for s: Array in [[-10, 6], [9, -8]]:
		ArtVorm.ell(v, float(s[0]), 2.0, float(s[1]), 3.6, 3.0, 3.6, BALK_D, {"e": 7.0, "ymin": 0})
	v = _schil(v)
	for m: Array in [[-4, 1, ROOD], [2, -4, Color("#5E93D6")]]:
		ArtVorm.bx(v, m[0], 10, m[1], 4, 4, 4, m[2])
		ArtVorm.bx(v, int(m[0]) + 1, 11, int(m[1]) + 4, 2, 2, 1, m[2])
		ArtVorm.bx(v, m[0], 14, m[1], 4, 1, 4, Color("#7A4A2E"))
		ArtVorm.bx(v, int(m[0]) + 1, 15, int(m[1]) + 1, 2, 1, 2, SNEEUW)
	return v

## Firewood against the wall, snow on top.
static func hout(_p := {}) -> Array:
	var v: Array = []
	for rij in 4:
		for j in 4 - int(rij / 2.0):
			var z0 := -8 + j * 5 + rij % 2 * 2
			ArtVorm.bx(v, -5, rij * 4, z0, 10, 4, 4, BALK_D if (rij + j) % 2 == 0 else ArtDecor.STAM)
			ArtVorm.bx(v, 5, rij * 4 + 1, z0 + 1, 1, 2, 2, ArtDecor.HOUT_L)
	ArtVorm.bx(v, -5, 16, -6, 10, 2, 13, SNEEUW)
	return _schil(v)

# ------------------------------------------------------------------ geschilderd

## Height of the crest over x on the back wall.
static func kam(x: float) -> float:
	for j in KAM.size() - 1:
		var a: Array = KAM[j]
		var b: Array = KAM[j + 1]
		if x <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (x - float(a[0])) / float(int(b[0]) - int(a[0])))
	return float(KAM[-1][1])

static func schilder(p: VloerPenseel, r) -> void:
	_verte(p)
	_berg(p)
	_blokhut(p, r)
	_sneeuw_op_dek(p)
	_onder_dek(p)

## Far peaks over the roof and beside the crest, pale in the air.
static func _verte(p: VloerPenseel) -> void:
	for b: Array in [[-88, 0, 88, 0.66], [-30, 0, 104, 0.5], [-62, 0, 96, 0.6], [92, 0, 84, 0.62], [20, 0, 92, 0.6]]:
		var mid := VloerPenseel.proj(0.0, 0.0)
		var kl := ROTS.lerp(Color("#DCEBF7"), float(b[3]))
		# in the plane x + z = 0 a point (u/2, y, -u/2) is `u` to the right of the corner
		var u: float = float(b[0]) + float(mid.x)
		var h: float = b[2]
		var br := 34.0
		p.vlak([_ver(u - br, 40.0), _ver(u + br, 40.0), _ver(u, h)], kl)
		p.vlak([_ver(u - 1.0, h - 2.0), _ver(u + br, 40.0), _ver(u + 8.0, 40.0)], kl.darkened(0.06))
		p.vlak([_ver(u, h), _ver(u - 8.0, h - 14.0), _ver(u - 3.0, h - 11.0), _ver(u + 1.0, h - 16.0),
			_ver(u + 5.0, h - 11.0), _ver(u + 8.0, h - 14.0)], Color("#F6FBFF"))

static func _ver(u: float, y: float) -> Vector3:
	return Vector3(u * 0.5, y, -u * 0.5)

## The mountain: the back wall, up to the crest and past it.
static func _berg(p: VloerPenseel) -> void:
	var z := 0.0
	for j in KAM.size() - 1:
		var x0: float = KAM[j][0]
		var x1: float = KAM[j + 1][0]
		var h0: float = KAM[j][1]
		var h1: float = KAM[j + 1][1]
		# from the corner's shade to the light at the right, dark at the foot
		var licht := IJS_D.lerp(IJS_L, 0.25 + 0.5 * float(j % 3) / 2.0)
		var voet := IJS_DD.lerp(IJS, 0.18 * float(j % 4))
		p.verloop([Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, h1, z), Vector3(x0, h0, z)],
			[voet, voet.lightened(0.05), licht, licht.lightened(0.08)])
	# facets: flat triangles that catch the light or lie in the shade
	var rnd := Sommen.Prng.new(7411)
	for i in 46:
		var x := 2.0 + rnd.volgende() * 100.0
		var y := 3.0 + rnd.volgende() * 66.0
		var m := 5.0 + rnd.volgende() * 9.0
		var top := y + m * (0.9 + rnd.volgende())
		var x2 := minf(float(W), x + m * (0.5 + rnd.volgende()))
		if top > minf(kam(x), kam(x2)) - 5.0:
			continue
		var kl: Color = [IJS_L, SNEEUW_D, IJS_DD, IJS_D][i % 4]
		p.vlak([Vector3(x, y, z), Vector3(x2, y + m * 0.35, z), Vector3(x + m * 0.25, top, z)],
			Color(kl, 0.55 if i % 4 < 2 else 0.4))
	# long cracks
	for s: Array in [[14, 8, 22, 40, 17, 62], [70, 4, 64, 34, 72, 66], [92, 6, 97, 30, 90, 54]]:
		for k in 2:
			var a := Vector3(s[k * 2], s[k * 2 + 1], z)
			var b := Vector3(s[k * 2 + 2], s[k * 2 + 3], z)
			p.vlak([a, a + Vector3(1.1, 0, 0), b + Vector3(1.1, 0, 0), b], Color(IJS_DD.darkened(0.12), 0.65))
	# ledges with snow, and icicles under them
	for l: Array in [[4, 22, 14], [74, 26, 16], [90, 44, 12], [66, 58, 12], [12, 52, 14], [30, 64, 13], [52, 70, 12]]:
		_richel(p, float(l[0]), float(l[1]), float(l[2]))
	# the crest: a thick cap of snow
	for j in KAM.size() - 1:
		var x0: float = KAM[j][0]
		var x1: float = KAM[j + 1][0]
		var h0: float = KAM[j][1]
		var h1: float = KAM[j + 1][1]
		p.vlak([Vector3(x0, h0 - 5.0 - 3.0 * float(j % 2), z), Vector3((x0 + x1) * 0.5, minf(h0, h1) - 8.0, z),
			Vector3(x1, h1 - 5.0 - 3.0 * float((j + 1) % 2), z), Vector3(x1, h1 + 1.0, z), Vector3(x0, h0 + 1.0, z)], SNEEUW)
		p.vlak([Vector3(x0, h0 + 1.0, z), Vector3(x1, h1 + 1.0, z), Vector3(x1, h1 + 1.0, -4), Vector3(x0, h0 + 1.0, -4)],
			Color("#EEF6FC"))
	# snow blown against the foot
	for j in 9:
		var x := float(j) * 12.0
		p.vlak([Vector3(x, 0, 0), Vector3(minf(float(W), x + 13.0), 0, 0), Vector3(minf(float(W), x + 11.0), 2.0, 0),
			Vector3(x + 5.0, 4.5 + float(j % 3), 0), Vector3(x + 1.0, 2.5, 0)], SNEEUW)

static func _richel(p: VloerPenseel, x: float, y: float, b: float) -> void:
	for j in int(b / 3.0):
		var xx := x + 1.0 + float(j) * 3.0
		p.vlak([Vector3(xx, y, 0), Vector3(xx + 2.0, y, 0), Vector3(xx + 1.0, y - 4.0 - float((j * 5) % 7), 0)],
			Color(IJS_L.lightened(0.3), 0.95))
	p.vlak([Vector3(x, y, 0), Vector3(x + b, y, 0), Vector3(x + b - 2.0, y + 2.6, 0), Vector3(x + 2.0, y + 3.4, 0)], SNEEUW)

## The hut: logs, a window with a warm light, and the roof that hangs over it.
static func _blokhut(p: VloerPenseel, r) -> void:
	var a := float(r.lift["at"]) - 1.6
	var b := a + float(r.lift["breed"]) + 3.2
	var y := 0
	while y < WAND:
		var kl: Color = [BALK, BALK_L, BALK.lerp(BALK_L, 0.45)][int(y / 7.0) % 3]
		# beside the lift, and over its lights
		var stukken: Array = [[0.0, float(D)]] if y >= 35 else [[0.0, a - 5.0], [b, float(D)]]
		for s: Array in stukken:
			p.op_zijwand(s[0], s[1], y, y + 7, kl.darkened(0.05), kl.lightened(0.07))
			p.op_zijwand(s[0], s[1], y, y + 1.1, BALK_D)
		y += 7
	# the log ends at the corner
	for j in 8:
		p.op_zijwand(0.0, 3.0, j * 7 + 1, j * 7 + 6, BALK_L if j % 2 == 0 else BALK)
	# the window
	p.op_zijwand(47, 61, 17, 35, BALK_D.darkened(0.1))
	p.op_zijwand(48.5, 59.5, 18.5, 33.5, Color("#FFD98A"), Color("#FFF0C2"))
	p.op_zijwand(48.5, 50.5, 18.5, 33.5, ROOD)
	p.op_zijwand(57.5, 59.5, 18.5, 33.5, ROOD)
	p.op_zijwand(53.5, 54.5, 18.5, 33.5, BALK_D)
	p.op_zijwand(48.5, 59.5, 25.5, 26.5, BALK_D)
	p.op_zijwand(46, 62, 15.0, 17.6, SNEEUW)
	# the roof: its dark underside, the eave, and the snow on it
	var ex := 6.0
	var ey := 50.0
	p.vlak([Vector3(0, WAND, 0), Vector3(0, WAND, D), Vector3(ex, ey, D + 3), Vector3(ex, ey, 0)], BALK_D.darkened(0.25))
	p.vlak([Vector3(ex, ey, 0), Vector3(ex, ey, D + 3), Vector3(ex, ey - 3.0, D + 3), Vector3(ex, ey - 3.0, 0)], BALK_D)
	p.verloop([Vector3(ex, ey + 3, 0), Vector3(ex, ey + 3, D + 3), Vector3(-26, 80, D + 3), Vector3(-26, 80, 0)],
		[SNEEUW, SNEEUW, SNEEUW_D, SNEEUW_D])
	# drifts on the roof, and the prints of somebody who went to have a look at the pipe
	for q: Array in [[14, 0.25, 15, 2.6], [40, 0.62, 19, 3.0], [70, 0.3, 17, 2.4], [84, 0.72, 13, 2.6], [22, 0.8, 12, 2.2]]:
		p.vlak([_dak(q[0] - q[2], q[1] - 0.02), _dak(q[0] - q[2] * 0.4, q[1] + 0.06), _dak(q[0] + q[2] * 0.5, q[1] + 0.07),
			_dak(q[0] + q[2], q[1]), _dak(q[0], q[1] - 0.05)], Color("#D3E4F2", 0.75))
	for j in 9:
		var q := _dak(66.0 - j * 5.2, 0.34 + 0.05 * j + (0.035 if j % 2 == 0 else -0.035))
		p.vlak([q, q + Vector3(0, 0, 1.6), q + Vector3(-1.4, 1.2, 1.6), q + Vector3(-1.4, 1.2, 0)], Color("#A9C4DA"))
	for j in 9:
		# the snow bulges over the eave
		var z0 := float(j) * 11.0
		p.vlak([Vector3(ex, ey + 4, z0), Vector3(ex, ey + 4, z0 + 11), Vector3(ex, ey + 0.4 - float(j % 3), z0 + 10),
			Vector3(ex, ey - 0.8 - float((j * 2) % 3), z0 + 6), Vector3(ex, ey + 0.6, z0 + 1)], SNEEUW_D if j % 2 == 0 else Color("#EDF5FB"))
	for j in 24:
		var z := 2.0 + float(j) * 4.0
		p.vlak([Vector3(ex, ey - 2.6, z), Vector3(ex, ey - 2.6, z + 1.8), Vector3(ex, ey - 2.6 - ijspegel(j), z + 0.9)],
			Color(IJS_L.lightened(0.35), 0.95))

## A point on the snow of the roof: `z` along it, `f` from the eave (0) to the ridge (1).
static func _dak(z: float, f: float) -> Vector3:
	return Vector3(lerpf(6.0, -26.0, f), lerpf(53.0, 80.0, f), z)

## The length of icicle `j` under the eave.
static func ijspegel(j: int) -> float:
	return 3.0 + float((j * 5) % 7)

static func _sneeuw_op_dek(p: VloerPenseel) -> void:
	for s: Array in [[70, 6, 12], [84, 14, 14], [98, 22, 10], [26, 6, 9], [10, 4, 7], [100, 48, 9], [96, 82, 10], [66, 90, 8], [44, 88, 6]]:
		var o := Vector3(s[0], 0, s[1])
		var m: float = s[2]
		for laag in 2:
			for q: Array in [[0, 0, 0.72], [0.62, -0.3, 0.45], [-0.6, 0.28, 0.5], [0.3, 0.5, 0.42]]:
				p.rond(o + Vector3(q[0], 0, q[1]) * m + Vector3(1, 0, 1) * (0.9 if laag == 0 else 0.0), m * float(q[2]),
					Color("#B9CBDA") if laag == 0 else SNEEUW, "y", 12)
	# footprints from the lift to the ice
	for j in 6:
		var x := 14.0 + j * 5.0
		p.rond(Vector3(x, 0, 32.0 - j * 1.6 + (1.6 if j % 2 == 0 else -1.6)), 1.3, Color("#B98F63", 0.5), "y", 8)

## The deck is a plate on the top of a rock: its two front edges, icicles and
## the rock under it, down out of the picture.
static func _onder_dek(p: VloerPenseel) -> void:
	var w := float(W)
	var d := float(D)
	p.vlak([Vector3(6, -6, d), Vector3(w, -6, d), Vector3(w, -120, d), Vector3(50, -120, d)], ROTS_D)
	p.vlak([Vector3(w, -6, 6), Vector3(w, -6, d), Vector3(w, -120, d), Vector3(w, -120, 50)], ROTS)
	for j in 6:
		var t := 10.0 + j * 15.0
		p.vlak([Vector3(t, -8, d), Vector3(t + 12, -8, d), Vector3(t + 14, -26 - float(j % 3) * 8.0, d)], ROTS_D.darkened(0.1))
		p.vlak([Vector3(w, -8, t), Vector3(w, -8, t + 10), Vector3(w, -22 - float(j % 2) * 12.0, t + 11)], SNEEUW_D)
	p.vlak([Vector3(0, 0, d), Vector3(w, 0, d), Vector3(w, -7, d), Vector3(0, -7, d)], BALK_D.darkened(0.1))
	p.vlak([Vector3(w, 0, 0), Vector3(w, 0, d), Vector3(w, -7, d), Vector3(w, -7, 0)], BALK_D.lightened(0.05))
	p.vlak([Vector3(0, 0.6, d), Vector3(w, 0.6, d), Vector3(w, -2, d), Vector3(0, -2, d)], SNEEUW_D)
	p.vlak([Vector3(w, 0.6, 0), Vector3(w, 0.6, d), Vector3(w, -2, d), Vector3(w, -2, 0)], SNEEUW)
	for j in 18:
		var t := 2.0 + j * 5.4
		var l := 3.0 + float((j * 3) % 6)
		if t < d - 2.0:
			p.vlak([Vector3(w, -7, t), Vector3(w, -7, t + 2), Vector3(w, -7 - l, t + 1)], IJS_L)
		p.vlak([Vector3(t, -7, d), Vector3(t + 2, -7, d), Vector3(t + 1, -7 - l, d)], IJS_D)

# ------------------------------------------------------------------ levend

const WOLK := [[0, 0, 13], [14, 3, 10], [-14, 4, 9], [5, -8, 9], [26, 6, 6]]

static func achter(laag: AchterLaag, _r, t: float) -> void:
	# clouds below the deck, along both front edges (never up to the floor)
	for i in 3:
		var a := fposmod(0.18 + float(i) * 0.4 + t * 0.012, 1.0)
		_wolk(laag, laag.punt(Vector3(lerpf(-16.0, 90.0, a), -34, D)), 1.0 - 0.15 * i, sin(a * PI))
		var b := fposmod(0.55 + float(i) * 0.37 - t * 0.009, 1.0)
		_wolk(laag, laag.punt(Vector3(W, -36, lerpf(-14.0, 84.0, b))), 0.9 + 0.1 * i, sin(b * PI))
	# a slab of snow lets go of the roof, slides and drops; then some seconds nothing
	var s := fposmod(t, 17.0) - 9.0
	if s > 0.0 and s < 2.6:
		var x := lerpf(-10.0, 6.0, minf(1.0, s / 1.5))
		var y := lerpf(66.0, 53.0, minf(1.0, s / 1.5))
		if s > 1.5:
			y -= 26.0 * pow(s - 1.5, 2.0) * 1.6
		if y > 1.0:
			laag.vlak([Vector3(x, y, 62), Vector3(x, y, 76), Vector3(x, y - 3, 75), Vector3(x, y - 3.6, 64)], SNEEUW)
	# drops from three icicles
	for i in 3:
		var j: int = [3, 11, 21][i]
		var f := fposmod(t * 0.45 + float(i) * 0.31, 1.0)
		var y0 := 47.4 - ijspegel(j)
		if f > 0.45:
			var val := (f - 0.45) / 0.55
			laag.blokje(Vector3(6, maxf(0.5, y0 - y0 * val * val), 2.9 + j * 4.0), 0.9, Color("#D8F0FF"))
	_gems(laag, t)

static func _wolk(laag: AchterLaag, o: Vector2, m: float, alfa: float) -> void:
	for q: Array in WOLK:
		laag.draw_circle(o + Vector2(q[0], q[1]) * m, float(q[2]) * m, Color(1, 1, 1, 0.9 * clampf(alfa * 1.6, 0.0, 1.0)))

## A chamois on the crest: it stands, looks round, and hops to the next peak.
const GEMS := [27.0, 47.0, 66.0]
static func _gems(laag: AchterLaag, t: float) -> void:
	var ronde := fposmod(t / 7.0, 4.0)
	var pad := [1, 2, 1, 0]
	var i := int(ronde)
	var van: float = GEMS[pad[i]]
	var naar: float = GEMS[pad[(i + 1) % 4]]
	var f := clampf((ronde - float(i)) * 7.0 - 6.2, 0.0, 0.8) / 0.8
	var x := lerpf(van, naar, f)
	var y := lerpf(kam(van), kam(naar), f) + sin(f * PI) * 14.0 + 1.0
	var o := laag.punt(Vector3(x, y, -2))
	var kant := 1.0 if naar > van else -1.0
	var bruin := Color("#A87B55")
	var kijk := 1.0 if fposmod(t, 3.1) > 0.5 else 0.0
	laag.draw_rect(Rect2(o + Vector2(-6, -9), Vector2(12, 6)), bruin)
	for px in [-6, -3, 2, 5]:
		laag.draw_rect(Rect2(o + Vector2(px, -4 if f <= 0.0 else -5), Vector2(1.6, 4)), Color("#6E4F38"))
	var kop := o + Vector2(5.0 * kant - 2.5, -14.0 + kijk)
	laag.draw_rect(Rect2(kop, Vector2(5, 6)), bruin.lightened(0.12))
	laag.draw_rect(Rect2(kop + Vector2(1.0 + kant * 2.2, 3), Vector2(3, 3)), Color("#F0E0C8"))
	laag.draw_rect(Rect2(kop + Vector2(1.7 + kant, 1.4), Vector2(1.2, 1.4)), Color("#3B2C22"))
	for hx in [0.6, 3.2]:
		laag.draw_rect(Rect2(kop + Vector2(hx, -4), Vector2(1.2, 4)), Color("#5A4638"))

# ------------------------------------------------------------------ personeel

## The rescue dog beside the pillar, his little barrel in the snow next to him.
static func personeel() -> Array:
	return [{"id": "p_reddingshond", "kamer": ID, "kind": "hond", "vacht": "hond_bernard", "pak": "reddingshond",
		"x": 69, "z": 20, "kijk": -1, "doet": ["kijk", "kwispel", "snuif"],
		"prop": [{"n": "berghut_vaatje", "dx": -10, "dz": 12}]}]

static func pakken() -> Dictionary:
	return {"reddingshond": [["jas", {"kl": ROOD, "bies": SNEEUW, "lang": 7}], ["fluitje", {}],
		["halsdoek", {"kl": Color("#F6D35B")}]]}

static func vachten() -> Dictionary:
	return {"hond_bernard": {"b": Color("#F7F1E6"), "d": Color("#D9A06A"), "e": Color("#A8653A"), "l": Color("#FFFFFF")}}

static func sfeer() -> String:
	return "wind"
