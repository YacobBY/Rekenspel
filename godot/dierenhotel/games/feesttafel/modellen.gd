extends RefCounted
## The voxel model of `feesttafel` (spec: .fanout/specs/godot/games-g-feesttafel.md):
## the party row on the roof terrace with everything in ONE model — the stack
## of folding tables, the tables pushed together one by one, the stools round
## the row in the order a child counts them (`FeesttafelBeurt.stoel`) and a
## cupcake on every table at the end.  One model, one plate: the baker sorts
## the voxels itself (the way `hekjes` keeps its fence on the bed).
##
## Registered with the game id in front: `feesttafel_rij` (the turn) and
## `feesttafel_stapel` (the same builder at rest, so `Games._rust_anders` sees
## a change of model).  Anchor (0, 0, 0) on the floor under the middle of the
## row; the row runs along x, its back side at −z.

const TAFEL := 4          ## one table is TAFEL voxels along the row and deep
const BLAD_Y := 3         ## the table top
const KRUK_Y := 1         ## a stool's seat
const KRUK_AF := 2        ## a stool stands this far from the table's edge
## The stack of folding tables beside the row, behind its right end.
const STAPEL_X := 20
const STAPEL_Z := -15
const STAPEL_W := 6
const STAPEL_D := 4

const BLAD := Color("#FFF7EC")        ## a white tablecloth
const BLAD_D := Color("#F2DCC8")
const RAND := Color("#F5B0C2")        ## its pink hem
const POOT := ArtDecor.HOUT_D
const KRUK := Color("#A9D3F0")        ## blue stools
const KRUK_D := Color("#84B4D8")
const TAART := Color("#F2C14E")       ## a cupcake: gold with pink icing
const GLAZUUR := Color("#F5B0C2")
const KLAP := ArtDecor.HOUT_L
const KLAP_D := ArtDecor.HOUT

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"feesttafel_rij": rij, "feesttafel_stapel": rij}

## The left end of a row of t tables, in model voxels (x).
static func x0(t: int) -> int:
	@warning_ignore("integer_division")
	return -(TAFEL * t) / 2

## A point of the plan (x along the row in tables, y 0 back … 1 front) on the
## floor, in model voxels: where stool `i` stands.
static func kruk_plek(p: Vector2, t: int) -> Vector2i:
	var z0 := -2
	var x := float(x0(t)) + p.x * float(TAFEL)
	var z := float(z0) + p.y * float(TAFEL)
	if p.y <= 0.0:
		z -= float(KRUK_AF)
	elif p.y >= 1.0:
		z += float(KRUK_AF) - 1.0
	if p.x <= 0.0:
		x -= float(KRUK_AF)
	elif p.x >= float(t):
		x += float(KRUK_AF) - 1.0
	return Vector2i(int(floor(x)), int(floor(z)))

## The row.  params: t (tables in the party row), k (2 or 4), gezet (tables
## that stand, from the left), kruk (stools that stand, in the order of
## `FeesttafelBeurt.stoel`), taart (a cupcake on every standing table),
## stapel (layers of folding tables, 0 … 4).
static func rij(p: Dictionary = {}) -> Array:
	var t := clampi(int(p.get("t", 0)), 0, 14)
	var k := 4 if int(p.get("k", 2)) == 4 else 2
	var gezet := clampi(int(p.get("gezet", 0)), 0, t)
	var kruk := clampi(int(p.get("kruk", 0)), 0, FeesttafelBeurt.stoelen(gezet, k) if gezet == t else 0)
	var taart := bool(p.get("taart", false))
	var lagen := clampi(int(p.get("stapel", 0)), 0, 4)
	var m := {}
	var bx := x0(t)
	var z0 := -2
	for i in gezet:
		var tx := bx + i * TAFEL
		# four legs, the cloth over the top with a pink hem on the long sides
		for q in [Vector2i(tx, z0), Vector2i(tx + TAFEL - 1, z0), Vector2i(tx, z0 + TAFEL - 1),
				Vector2i(tx + TAFEL - 1, z0 + TAFEL - 1)]:
			for y in BLAD_Y:
				_zet(m, q.x, y, q.y, POOT)
		for x in range(tx, tx + TAFEL):
			for z in range(z0, z0 + TAFEL):
				var hem := z == z0 or z == z0 + TAFEL - 1
				_zet(m, x, BLAD_Y, z, RAND if hem else (BLAD if (x + z) % 2 == 0 else BLAD_D))
		if taart:
			var cx := tx + 1
			var cz := z0 + 1
			_zet(m, cx, BLAD_Y + 1, cz, TAART)
			_zet(m, cx + 1, BLAD_Y + 1, cz, TAART)
			_zet(m, cx, BLAD_Y + 1, cz + 1, TAART)
			_zet(m, cx + 1, BLAD_Y + 1, cz + 1, TAART)
			_zet(m, cx, BLAD_Y + 2, cz, GLAZUUR)
			_zet(m, cx + 1, BLAD_Y + 2, cz + 1, GLAZUUR)
	for i in kruk:
		var q := kruk_plek(FeesttafelBeurt.stoel(i, t, k), t)
		_zet(m, q.x, 0, q.y, KRUK_D)
		_zet(m, q.x, KRUK_Y, q.y, KRUK)
	# the stack of folding tables still to set out: planks, crosswise per layer
	for l in lagen:
		for i in STAPEL_W:
			for j in STAPEL_D:
				var streep := (i if l % 2 == 0 else j) % 2 == 0
				_zet(m, STAPEL_X + i, l, STAPEL_Z + j, KLAP if streep else KLAP_D)
	return m.values()

static func _zet(m: Dictionary, x: int, y: int, z: int, kl: Color) -> void:
	m[Vector3i(x, y, z)] = {"x": x, "y": y, "z": z, "k": kl}
