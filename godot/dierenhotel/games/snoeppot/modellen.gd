class_name SnoeppotModellen
extends RefCounted
## The voxel model of De snoeppot: the glass jar of candies on the desk of the
## receptie.  Registered as `snoeppot_pot` (`definitie().modellen`).
##
## params:
##   vorm  "hoog" (tall and narrow, the resting jar) or "breed" (low and wide):
##         the jar of the turn has the shape of its day;
##   om    true: the jar lies on its side, empty, with a few candies spilled in
##         front of its mouth — after the right answer it was poured out.
## The candies show through the glass up to the fill line; above it the glass
## is empty.  The jar stands on the desk top (`y` 14 of its decor entry).

const GLAS := Color("#E4F3FA")
const GLAS_D := Color("#BFDCEB")
const DEKSEL := Color("#E86A8E")
const DEKSEL_D := Color("#C94F74")
## The candies, the same six colours as the large view (`SnoeppotGlas.KLEUREN`).
const SNOEP := [Color("#F49AC1"), Color("#8FDCC2"), Color("#FFD86B"), Color("#B9A3E8"),
	Color("#FFB07A"), Color("#8CC8F2")]

## {straal, hoog, vul}: the radius and body height in voxels and how many
## layers are filled with candies.
static func maat(vorm: String) -> Dictionary:
	if vorm == "breed":
		return {"straal": 5.2, "hoog": 7, "vul": 5}
	return {"straal": 3.6, "hoog": 11, "vul": 8}

## A candy colour per voxel, fixed (the same jar always looks the same).
static func _snoep(x: int, y: int, z: int) -> Color:
	var h := absi((x * 73856093) ^ (y * 19349663) ^ (z * 83492791))
	return SNOEP[h % SNOEP.size()]

static func pot(p := {}) -> Array:
	var vorm := str(p.get("vorm", "hoog"))
	if bool(p.get("om", false)):
		return _om(vorm)
	var m := maat(vorm)
	var r: float = m["straal"]
	var h: int = m["hoog"]
	var vul: int = m["vul"]
	var v: Array = []
	var ri := int(ceil(r))
	for y in h:
		for x in range(-ri, ri + 1):
			for z in range(-ri, ri + 1):
				var d2 := float(x * x + z * z)
				if d2 > r * r:
					continue
				var rand := d2 > (r - 1.0) * (r - 1.0)
				var k: Color
				if y == 0:
					k = GLAS_D
				elif y <= vul:
					# through the glass: mostly candies, a pane of glass here and there
					k = GLAS if rand and (x + 2 * z + y) % 5 == 0 else _snoep(x, y, z)
				else:
					k = GLAS_D if y == h - 1 and rand else GLAS
				v.append({"x": x, "y": y, "z": z, "k": k})
	# the lid: one layer a little wider than the neck, and a knob
	var rd := r - 0.6
	var rdi := int(ceil(rd))
	for x in range(-rdi, rdi + 1):
		for z in range(-rdi, rdi + 1):
			if float(x * x + z * z) <= rd * rd:
				v.append({"x": x, "y": h, "z": z, "k": DEKSEL})
	ArtVorm.bx(v, -1, h + 1, -1, 3, 1, 3, DEKSEL_D)
	return v

## Poured out: the empty jar on its side, its axis along x and its open mouth
## to the right, and five candies that rolled out onto the desk in front of
## it.  It keeps to the jar's own patch of desk (x −5 … 6, z −4 … 6), clear of
## the bell on its left and the till on its right.
static func _om(vorm: String) -> Array:
	var m := maat(vorm)
	var r: float = minf(float(m["straal"]), 3.6)
	var lang: int = mini(int(m["hoog"]), 9)
	var v: Array = []
	var ri := int(ceil(r))
	var x0 := -5
	for i in lang:
		for y in range(0, 2 * ri + 1):
			for z in range(-ri, ri + 1):
				var dy := float(y) - r
				var d2 := dy * dy + float(z * z)
				if d2 > r * r:
					continue
				# hollow: only the wall and the bottom (i = 0), the mouth open
				if i > 0 and d2 < (r - 1.0) * (r - 1.0):
					continue
				v.append({"x": x0 + i, "y": y, "z": z, "k": GLAS_D if i == 0 else GLAS})
	var j := 0
	for p in [Vector2i(5, 1), Vector2i(6, 3), Vector2i(4, 5), Vector2i(2, 6), Vector2i(6, -1)]:
		v.append({"x": p.x, "y": 0, "z": p.y, "k": SNOEP[j % SNOEP.size()]})
		j += 1
	return v
