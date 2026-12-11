extends RefCounted
## The voxel model of `hekjes` (spec: .fanout/specs/godot/games-f-hekjes.md):
## the new strawberry bed in the kas, with everything that belongs to it in ONE
## model — the tiles, the fence that goes up piece by piece, the straw of
## groep 5, the plants and the stack of fence pieces beside it.  Loose decor
## sorts on its floor point, so a fence piece of its own on the back edge would
## be drawn before the bed and vanish under it; one model, one plate, and the
## baker sorts the voxels itself (the way `oogst` keeps its punnets on the table).
##
## A square-foot bed: the tiles are TEGEL voxels apart, with a wooden slat on
## every tile line, so the tiles can be counted (groep 4).  The outer lines are
## the raised rim; the fence stands ON the rim, a white post on every tile
## corner, so every fence piece is exactly one tile side.  Under straw (groep 5)
## the slats are hidden; the posts still stand on the tile lines.
##
## Registered with the game id in front (`hekjes_bak`, and `hekjes_tuin` — the
## same builder under a second name for the finished garden at rest, so that
## `Games._rust_anders` sees the change of model).  Anchor (0, 0, 0) on the floor
## under the middle of the bed.
##
## The plan's coordinates (`HekjesBeurt.zijde`, `tegel`): u along a, v along b.
## On the floor u runs along z (back to front) and v along x (wall to path).

const TEGEL := 3
const HOUT := ArtDecor.HOUT
const HOUT_D := ArtDecor.HOUT_D
const HOUT_L := ArtDecor.HOUT_L
const AARDE := ArtDecorKas.AARDE
const AARDE_D := ArtDecorKas.AARDE_D
const BLAD := ArtDecorKas.BLAD_D
const BLAD_L := ArtDecor.BLAD_A
const AARDBEI := ArtDecorKas.AARDBEI
const STRO := Color("#EBD27E")
const STRO_D := Color("#D9BC5E")
const STRO_L := Color("#F5E3A3")
const HEK := Color("#FFFDF5")         ## a white picket fence
const PAAL := Color("#E6DCCB")        ## its posts a shade darker: count the pieces between

const RAND_TOP := 2       ## the rim's top
const LAT_TOP := 1        ## the slats between the tiles
const PAAL_TOP := 7       ## a post from y 3 to 7
const LATTEN_Y := [4, 6]  ## the two rails of a fence piece
## The stack of fence pieces, beside the bed's back corner on the path's side,
## where the gardener stands.
const STAPEL_X := 8
const STAPEL_Z := -14
const STAPEL_W := 5
const STAPEL_D := 5

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"hekjes_bak": bak, "hekjes_tuin": bak}

## The corner of the tile area (the outer tile lines) in model voxels.
static func x0(b: int) -> int:
	@warning_ignore("integer_division")
	return -(TEGEL * b) / 2

static func z0(a: int) -> int:
	@warning_ignore("integer_division")
	return -(TEGEL * a) / 2

## A point of the plan (u along a, v along b, in tiles) on the floor, in model
## voxels (x, z).
static func punt(p: Vector2i, a: int, b: int) -> Vector2i:
	return Vector2i(x0(b) + TEGEL * p.y, z0(a) + TEGEL * p.x)

## The middle of tile (u, v), in model voxels (x, z) — where its plant grows.
static func midden(t: Vector2i, a: int, b: int) -> Vector2:
	var p := punt(t, a, b)
	return Vector2(float(p.x) + TEGEL * 0.5, float(p.y) + TEGEL * 0.5)

## The bed.  params: a, b (tiles), stro (groep 5), hek (fence pieces standing,
## in the order of `HekjesBeurt.zijde`), plant (tiles with a plant, in the order
## of `HekjesBeurt.tegel`), stapel (layers of the stack, 0 … 4).
static func bak(p: Dictionary = {}) -> Array:
	var a := clampi(int(p.get("a", 4)), 1, HekjesBeurt.A_MAX)
	var b := clampi(int(p.get("b", 3)), 1, HekjesBeurt.B_MAX)
	var om := HekjesBeurt.omtrek(a, b)
	var hek := clampi(int(p.get("hek", 0)), 0, om)
	var plant := clampi(int(p.get("plant", 0)), 0, a * b)
	var stro := bool(p.get("stro", false))
	var lagen := clampi(int(p.get("stapel", 0)), 0, 4)
	var m := {}
	var bx0 := x0(b)
	var bz0 := z0(a)
	var bx1 := bx0 + TEGEL * b
	var bz1 := bz0 + TEGEL * a
	for x in range(bx0, bx1 + 1):
		for z in range(bz0, bz1 + 1):
			var rand := x == bx0 or x == bx1 or z == bz0 or z == bz1
			var lat := (x - bx0) % TEGEL == 0 or (z - bz0) % TEGEL == 0
			if rand:
				# the rim, three high, its top a lighter plank
				_zet(m, x, 0, z, HOUT_D)
				_zet(m, x, 1, z, HOUT_D)
				_zet(m, x, RAND_TOP, z, HOUT_L)
			elif stro:
				_zet(m, x, 0, z, AARDE_D)
				_zet(m, x, 1, z, STRO_D)
				var spriet := posmod(x * 7 + z * 3, 5)
				_zet(m, x, RAND_TOP, z, STRO_L if spriet == 0 else (STRO_D if spriet == 3 else STRO))
			elif lat:
				_zet(m, x, 0, z, HOUT_D)
				_zet(m, x, LAT_TOP, z, HOUT)
			else:
				# the soil, a tile one shade, its neighbour the other
				@warning_ignore("integer_division")
				var tu := (z - bz0) / TEGEL
				@warning_ignore("integer_division")
				var tv := (x - bx0) / TEGEL
				_zet(m, x, 0, z, AARDE if (tu + tv) % 2 == 0 else AARDE_D)
	# the plants, one per tile: two leaves and a red berry on top of the bed
	var grond := RAND_TOP + 1 if stro else LAT_TOP
	for t in plant:
		var tp := HekjesBeurt.tegel(t, b)
		var hoek := punt(tp, a, b)
		var px := hoek.x + 1
		var pz := hoek.y + 1
		_zet(m, px, grond, pz, BLAD)
		_zet(m, px + 1, grond, pz, BLAD)
		_zet(m, px, grond, pz + 1, BLAD)
		_zet(m, px + 1, grond, pz + 1, AARDBEI)
		_zet(m, px, grond + 1, pz, BLAD_L)
	# the fence on the rim: a post on both ends of every piece that stands, and
	# two rails between them
	for k in hek:
		var z2 := HekjesBeurt.zijde(k, a, b)
		var van := punt(z2[0], a, b)
		var tot := punt(z2[1], a, b)
		for q in [van, tot]:
			for y in range(RAND_TOP + 1, PAAL_TOP + 1):
				_zet(m, q.x, y, q.y, PAAL)
		var stap := Vector2i(signi(tot.x - van.x), signi(tot.y - van.y))
		var q2 := van + stap
		while q2 != tot:
			for y in LATTEN_Y:
				_zet(m, q2.x, y, q2.y, HEK)
			q2 += stap
	# the stack of fence pieces still to put up: white planks, crosswise per layer,
	# beside the rim (a bed of six wide pushes it out, 2026-12-11)
	var sx := maxi(STAPEL_X, bx1 + 2)
	for l in lagen:
		for i in STAPEL_W:
			for j in STAPEL_D:
				var dwars := (j if l % 2 == 0 else i) % 2 == 0
				if dwars:
					_zet(m, sx + i, l, STAPEL_Z + j, HEK if (i + j + l) % 3 else PAAL)
	return m.values()

static func _zet(m: Dictionary, x: int, y: int, z: int, kl: Color) -> void:
	m[Vector3i(x, y, z)] = {"x": x, "y": y, "z": z, "k": kl}
