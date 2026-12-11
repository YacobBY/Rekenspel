extends RefCounted
## The voxel model of `route` (spec: .fanout/specs/godot/games-g-route.md): the
## route mat in the postkamer — 13 × 9 floor tiles of TEGEL voxels in two
## shades (countable), a wooden rim, the toy post cart on its tile, the four
## marks (a small flag in the colour of ⭐ 🌸 🎈 🍉) and, after the right
## answer to the steps question, the lit trail.  ONE model, so the baker sorts
## the voxels itself.  Anchor (0, 0, 0) on the floor under the middle of the mat.
##
## The plan's coordinates (`RouteBeurt`): u along x (left to right), v along z
## (back to front): "op" on the plan is towards the back wall.

const TEGEL := 2
const HOUT_D := ArtDecor.HOUT_D
const HOUT_L := ArtDecor.HOUT_L
const MAT := Color("#CFE3C4")
const MAT_D := Color("#B6D2A9")
const SPOOR := Color("#FFE9A0")
const SPOOR_D := Color("#F5D772")
const START := Color("#F3B8A6")
const KAR := Color("#E4574B")
const KAR_D := Color("#B9433A")
const WIT := Color("#FFFDF5")
const WIEL := Color("#4A3B33")
const STOK := Color("#8F7C66")
## The colours of the four marks, in the order of `RouteBeurt.MERKEN`.
const MERK := [Color("#F7C948"), Color("#F29CC0"), Color("#E4574B"), Color("#7CBF6A")]

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"route_mat": mat}

static func x0() -> int:
	@warning_ignore("integer_division")
	return -(TEGEL * RouteBeurt.BREED) / 2

static func z0() -> int:
	@warning_ignore("integer_division")
	return -(TEGEL * RouteBeurt.HOOG) / 2

## The corner of tile (u, v) in model voxels (x, z).
static func hoek(t: Vector2i) -> Vector2i:
	return Vector2i(x0() + TEGEL * t.x, z0() + TEGEL * t.y)

## The middle of tile (u, v) in model voxels (x, z).
static func midden(t: Vector2i) -> Vector2:
	var h := hoek(t)
	return Vector2(float(h.x) + TEGEL * 0.5, float(h.y) + TEGEL * 0.5)

## The mat.  params: start [u, v], kar [u, v] (the cart's tile), merken
## [[u, v] × 4] (or []), spoor [[u, v] …] (the lit tiles).
static func mat(p: Dictionary = {}) -> Array:
	var m := {}
	var bx0 := x0()
	var bz0 := z0()
	var bx1 := bx0 + TEGEL * RouteBeurt.BREED
	var bz1 := bz0 + TEGEL * RouteBeurt.HOOG
	var spoor := {}
	for t in p.get("spoor", []):
		spoor[_tegel(t)] = true
	var start := _tegel(p.get("start", [0, RouteBeurt.HOOG - 1]))
	for x in range(bx0 - 1, bx1 + 1):
		for z in range(bz0 - 1, bz1 + 1):
			if x < bx0 or z < bz0 or x >= bx1 or z >= bz1:
				_zet(m, x, 0, z, HOUT_D)
				_zet(m, x, 1, z, HOUT_L)
				continue
			@warning_ignore("integer_division")
			var t := Vector2i((x - bx0) / TEGEL, (z - bz0) / TEGEL)
			var even := (t.x + t.y) % 2 == 0
			var kl: Color = MAT if even else MAT_D
			if spoor.has(t):
				kl = SPOOR if even else SPOOR_D
			elif t == start:
				kl = START
			_zet(m, x, 0, z, kl)
	# the four marks: a stick with a coloured flag on the tile's back corner
	var merken: Array = p.get("merken", [])
	for i in mini(merken.size(), MERK.size()):
		var h := hoek(_tegel(merken[i]))
		for y in range(1, 5):
			_zet(m, h.x, y, h.y, STOK)
		_zet(m, h.x + 1, 4, h.y, MERK[i])
		_zet(m, h.x + 1, 3, h.y, MERK[i])
		_zet(m, h.x, 5, h.y, MERK[i])
	# the toy post cart: a red box with a white letter on two wheels
	var kar := hoek(_tegel(p.get("kar", [0, RouteBeurt.HOOG - 1])))
	for dx in TEGEL:
		for dz in TEGEL:
			_zet(m, kar.x + dx, 1, kar.y + dz, WIEL if (dx + dz) % 2 == 0 else KAR_D)
			_zet(m, kar.x + dx, 2, kar.y + dz, KAR)
			_zet(m, kar.x + dx, 3, kar.y + dz, KAR_D if dx == 0 else KAR)
	_zet(m, kar.x + 1, 3, kar.y + 1, WIT)
	return m.values()

static func _tegel(t) -> Vector2i:
	if t is Vector2i:
		return t
	if t is Array and (t as Array).size() >= 2:
		return Vector2i(int(t[0]), int(t[1]))
	return Vector2i.ZERO

static func _zet(m: Dictionary, x: int, y: int, z: int, kl: Color) -> void:
	m[Vector3i(x, y, z)] = {"x": x, "y": y, "z": z, "k": kl}
