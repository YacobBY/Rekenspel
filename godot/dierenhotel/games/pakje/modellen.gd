extends RefCounted
## The voxel models of `pakje` (Pakje doorgeven, the music room): the parcel
## with its green bow, the parcel opened, and a round cushion per seat of the
## circle.  Registered with the game id in front (`pakje_pakje`, …,
## architecture.md §13), by `definitie().modellen` at the scan — the parcel
## rests on the cushion corner before the game ever ran.
##
## Anchors: (0, 0, 0) on the floor under the middle of the thing; a model
## that stands higher (on the cushion corner, on a guest's back) gets `hoog`.

const DOOS := Color("#E8577E")        ## the wrapping paper, raspberry
const DOOS_L := Color("#F27D9C")      ## its top, a shade lighter
const STIP := Color("#FFE7A6")        ## the pale yellow dots on it
const LINT := Color("#4DB86A")        ## the green ribbon and bow (the design: "groene strik")
const LINT_D := Color("#378F50")
const BINNEN := Color("#9E3A58")      ## inside the opened box
const PAPIER := ArtDecor.PAPIER
## The cushions of the circle, one colour per seat (eight seats at most).
const KUSSENS: Array[Color] = [Color("#F2C14E"), Color("#79B8A0"), Color("#E48AB4"),
	Color("#7FA8E0"), Color("#F28C38"), Color("#B58BD9"), Color("#9CCB6A"), Color("#F2A5A5")]
const KNOOP := Color("#7E6255")
const PIJL := Color("#F2B33D")        ## the floor arrows that show the way round
const PIJL_D := Color("#D2912A")
## The confetti in the opened box: the colours of the xylophone.
const CONFETTI: Array[Color] = [Color("#E2574C"), Color("#F5D37A"), Color("#4F8FD0"),
	Color("#4DB86A"), Color("#B57EDC")]

const HALF := 3              ## the box is 7 × 6 × 7 voxels: x and z −3 … 3
const HOOG := 6

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"pakje_pakje": pakje, "pakje_open": open, "pakje_kussen": kussen,
		"pakje_pijl": pijl}

## The parcel: a raspberry box with pale dots, a green ribbon round it both
## ways, and a bow on top.  Only its shell: nobody looks inside.
static func pakje(_p := {}) -> Array:
	var v: Array = []
	for x in range(-HALF, HALF + 1):
		for y in HOOG:
			for z in range(-HALF, HALF + 1):
				var rand := absi(x) == HALF or absi(z) == HALF or y == 0 or y == HOOG - 1
				if not rand:
					continue
				v.append({"x": x, "y": y, "z": z, "k": _papier(x, y, z)})
	_strik(v, HOOG)
	return v

## The parcel opened: the box without its lid (dark inside, a heap of
## confetti in it), the lid leaning against it, the bow on the lid.
static func open(_p := {}) -> Array:
	var v: Array = []
	var hoog := HOOG - 1
	for x in range(-HALF, HALF + 1):
		for y in hoog:
			for z in range(-HALF, HALF + 1):
				var wand := absi(x) == HALF or absi(z) == HALF
				if y == 0 and not wand:
					v.append({"x": x, "y": y, "z": z, "k": BINNEN})
				elif wand:
					v.append({"x": x, "y": y, "z": z, "k": _papier(x, y, z)})
	# confetti spilling over the top
	var i := 0
	for x in range(-HALF + 1, HALF):
		for z in range(-HALF + 1, HALF):
			if (x + z * 3) % 2 == 0:
				v.append({"x": x, "y": hoog - 1 + ((x + z + 9) % 3), "z": z,
					"k": CONFETTI[i % CONFETTI.size()]})
				i += 1
	# the lid, flat on the floor in front of the box, its bow still on it
	for x in range(-HALF - 1, HALF + 2):
		for z in range(HALF + 2, HALF + 2 + 2 * HALF + 3):
			var k: Color = LINT if x == 0 or z == HALF + 2 + HALF + 1 else DOOS_L
			v.append({"x": x, "y": 0, "z": z, "k": k})
	v.append({"x": -1, "y": 1, "z": 2 * HALF + 3, "k": LINT})
	v.append({"x": 1, "y": 1, "z": 2 * HALF + 3, "k": LINT})
	v.append({"x": 0, "y": 1, "z": 2 * HALF + 3, "k": LINT_D})
	return v

## A round, flat cushion with a button in the middle; `p.kl` picks its colour.
static func kussen(p := {}) -> Array:
	var v: Array = []
	var kl: Color = KUSSENS[posmod(int(p.get("kl", 0)), KUSSENS.size())]
	var licht := kl.lightened(0.18)
	for x in range(-8, 9):
		for z in range(-7, 8):
			var d := pow(x / 8.5, 2.0) + pow(z / 7.5, 2.0)
			if d > 1.0:
				continue
			v.append({"x": x, "y": 0, "z": z, "k": kl})
			if d < 0.72:
				v.append({"x": x, "y": 1, "z": z, "k": KNOOP if x == 0 and z == 0 else licht})
	return v

## A flat arrow on the floor, pointing `p.hoek` degrees (0 = along +x, 90 =
## along +z): a shaft and a head, one voxel thick, with a darker rim.  Inside
## the circle they point the way the parcel goes round.
static func pijl(p := {}) -> Array:
	var v: Array = []
	var hoek := deg_to_rad(float(p.get("hoek", 0)))
	var c := cos(hoek)
	var s := sin(hoek)
	for x in range(-7, 8):
		for z in range(-7, 8):
			var u := x * c + z * s
			var w := -x * s + z * c
			var schacht := u >= -5.0 and u <= 1.0 and absf(w) <= 1.1
			var kop := u > 0.5 and u <= 5.5 and absf(w) <= (5.5 - u) * 0.85 + 0.4
			if not (schacht or kop):
				continue
			var rand := (kop and absf(w) > (5.5 - u) * 0.85 - 0.6) or (schacht and not kop and absf(w) > 0.4)
			v.append({"x": x, "y": 0, "z": z, "k": PIJL_D if rand else PIJL})
	return v

# ------------------------------------------------------------------ hulp

## The paper at (x, y, z): the green ribbon where x = 0 or z = 0, the lighter
## top, and a pale dot here and there on the sides.
static func _papier(x: int, y: int, z: int) -> Color:
	if x == 0 or z == 0:
		return LINT
	if y == HOOG - 1:
		return DOOS_L
	if (x + y + z) % 4 == 0 and y > 0:
		return STIP
	return DOOS

## The bow: two loops along x, two smaller along z, and the knot.
static func _strik(v: Array, y: int) -> void:
	v.append({"x": 0, "y": y, "z": 0, "k": LINT_D})
	for dx in [-2, -1, 1, 2]:
		v.append({"x": dx, "y": y + (1 if absi(dx) == 1 else 0), "z": 0, "k": LINT})
	v.append({"x": -2, "y": y + 1, "z": 0, "k": LINT})
	v.append({"x": 2, "y": y + 1, "z": 0, "k": LINT})
	for dz in [-1, 1]:
		v.append({"x": 0, "y": y, "z": dz, "k": LINT})
