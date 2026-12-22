class_name RanjaModellen
extends RefCounted
## The voxel models of De ranjakraan (zwembad, spec games-g-ranja.md):
##   `ranja_tafel` — a table on the lawn with the ranja barrel and its tap at
##                   the back and the cups of the turn on the top, one row per
##                   guest (params `rijen`, `per`, `vol`: the cups filled);
##   `ranja_kan`   — one jug with its measure as marks on the glass (params
##                   `streep`: marks, `vul`: how many of them are filled).

const HOUT := Color("#C9935A")
const HOUT_D := Color("#9C6B3C")
const VAT := Color("#F28C38")
const VAT_D := Color("#C96A22")
const BAND := Color("#8A5A2E")
const KRAAN := Color("#B8C4CC")
const BEKER := Color("#F4F8FB")
const BEKER_D := Color("#CFDCE6")
const RANJA := Color("#FF8A3D")
const GLAS := Color("#E4F3FA")
const GLAS_D := Color("#BFDCEB")

## An upright phone: the lines on a large jug, and how much of the table's legs
## goes when it is twice as large (it would stand as high as a guest).
const STREEP := Color("#5E9DBE")
const POOT_WEG := 3

## Every voxel `f` times as large, without the lowest `laag` layers.
static func vergroot(v: Array, f: int, laag := 0) -> Array:
	var uit: Array = []
	for q in v:
		var y := int(q["y"]) - laag
		if y < 0:
			continue
		for i in f:
			for j in f:
				for k in f:
					uit.append({"x": int(q["x"]) * f + i, "y": y * f + j,
						"z": int(q["z"]) * f + k, "k": q["k"]})
	return uit

## The table top is `breed` × `diep` voxels at height 6; the cups stand on it.
const TOP_Y := 6

## How large the table is for `rijen` rows of `per` cups (one voxel a cup,
## one voxel air between): at least 12 × 10.
static func maat(rijen: int, per: int) -> Vector2i:
	return Vector2i(maxi(12, 2 * maxi(1, per) + 3), maxi(10, 2 * maxi(1, rijen) + 5))

## `groot` = 2 (an upright phone, where the camera cannot come close enough): a
## cup of 2 voxels wide with 2 of air between, on shorter legs.
static func tafel(p := {}) -> Array:
	var groot := clampi(int(p.get("groot", 1)), 1, 2)
	if groot > 1:
		var klein := p.duplicate()
		klein.erase("groot")
		return vergroot(tafel(klein), groot, POOT_WEG)
	var rijen := clampi(int(p.get("rijen", 0)), 0, 8)
	var per := clampi(int(p.get("per", 0)), 0, 16)
	var vol := bool(p.get("vol", false))
	var m := maat(rijen, per)
	var v: Array = []
	var x0 := -(m.x >> 1)
	var z0 := -(m.y >> 1)
	# four legs and the top
	for hoek in [Vector2i(x0, z0), Vector2i(x0 + m.x - 1, z0), Vector2i(x0, z0 + m.y - 1),
			Vector2i(x0 + m.x - 1, z0 + m.y - 1)]:
		ArtVorm.bx(v, hoek.x, 0, hoek.y, 1, TOP_Y, 1, HOUT_D)
	ArtVorm.bx(v, x0, TOP_Y, z0, m.x, 1, m.y, HOUT)
	# the barrel at the back (low z), lying on a little stand, its tap forward
	var bx := x0 + 1
	ArtVorm.bx(v, bx, TOP_Y + 1, z0, 6, 1, 3, HOUT_D)
	for x in 6:
		for y in 5:
			for z in 3:
				var rand := y == 0 or y == 4 or x == 0 or x == 5
				v.append({"x": bx + x, "y": TOP_Y + 2 + y, "z": z0 + z,
					"k": BAND if (x == 1 or x == 4) else (VAT_D if rand else VAT)})
	ArtVorm.bx(v, bx + 2, TOP_Y + 3, z0 + 3, 2, 1, 1, KRAAN)
	ArtVorm.bx(v, bx + 2, TOP_Y + 2, z0 + 4, 1, 1, 1, KRAAN)
	# the cups: one row per guest, front of the barrel
	for r in rijen:
		for c in per:
			var x := x0 + 2 + 2 * c
			var z := z0 + 5 + 2 * r
			v.append({"x": x, "y": TOP_Y + 1, "z": z, "k": BEKER_D})
			v.append({"x": x, "y": TOP_Y + 2, "z": z, "k": RANJA if vol else BEKER})
	return v

## One jug: a glass jug three voxels wide with `streep` marks on its side (the
## cups it holds), filled up to `vul` of them with ranja; a handle at the back.
## `groot` = 2 or 3 (an upright phone): that many times as large, and every cup
## a line round the glass, so they can be counted.
static func kan(p := {}) -> Array:
	var groot := clampi(int(p.get("groot", 1)), 1, 3)
	if groot > 1:
		var klein := p.duplicate()
		klein.erase("groot")
		var cups := clampi(int(p.get("streep", 5)), 1, 10)
		var uit := vergroot(kan(klein), groot)
		for q in uit:
			var y := int(q["y"])
			if y >= groot * 2 - 1 and y < groot * (cups + 1) and (y + 1) % groot == 0 \
					and int(q["x"]) >= -groot and int(q["x"]) < groot * 2:
				q["k"] = STREEP
		return uit
	var streep := clampi(int(p.get("streep", 5)), 1, 10)
	var vul := clampi(int(p.get("vul", 0)), 0, streep)
	var v: Array = []
	var hoog := streep + 2
	for y in hoog:
		for x in 3:
			for z in 3:
				var k := GLAS
				if y == 0:
					k = GLAS_D
				elif y <= vul:
					k = RANJA
				elif x == 2 and z == 1 and y <= streep:
					k = GLAS_D          # a mark: one cup
				v.append({"x": x - 1, "y": y, "z": z - 1, "k": k})
	ArtVorm.bx(v, -2, hoog - 3, 0, 1, 2, 1, GLAS_D)
	ArtVorm.bx(v, 2, hoog - 1, 0, 1, 1, 1, GLAS_D)     # the spout
	return v
