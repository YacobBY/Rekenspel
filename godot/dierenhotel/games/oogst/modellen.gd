extends RefCounted
## The voxel models of `oogst` (games-c.md §2.4): the picking table with its ten
## punnet places.  The punnets are part of the table's OWN model, never loose
## decor of their own: loose decor sorts on its floor point, so a punnet on the
## back half of the table would be drawn before the table and vanish under its
## top.  One model, one plate, and the baker sorts the voxels itself.
##
## Registered with the game id in front (`oogst_tafel`, architecture.md §13
## Q-X1-11).  Anchor (0,0,0) on the floor under the middle of the table.

const HOUT := ArtDecor.HOUT
const HOUT_D := ArtDecor.HOUT_D
const HOUT_L := ArtDecor.HOUT_L
const BAKJE := Color("#9CCB8C")      ## a green punnet
const BAKJE_D := Color("#83B474")
const AARDBEI := Color("#E4574B")
const AARDBEI_L := Color("#F27E70")
const KROON := Color("#6FA05A")      ## the green crown on top of every berry

## The table: 26 along x, 37 along z, its top at y = TOP.
const TOP := 8
## Ten places on the top: two columns along x, five rows along z.  A punnet is
## 12 long (x) and 6 deep (z); `PLEK` is the middle of place i, relative to the
## table's anchor.  Place 0..4 are the left column from back to front, 5..9 the
## right one, so the child reads "five punnets, and five more".
const BAKJE_L := 12
const BAKJE_D_Z := 6
const KOLOM_X := [-6, 7]
const RIJ_Z := [-14, -7, 0, 7, 14]

## An upright phone (`Ui.staand`) stands twice as close as it can, and even then a
## berry of two voxels is six pixels.  There the same table is built bigger
## (`params.groot`): berries of three voxels, so punnets of 17 x 8 — the same ten
## places, the same ten-frames.
const GROOT := {"b": 3, "x": -20, "br": 40, "z": -23, "dp": 46, "kol": [-9, 10], "rij": [-18, -9, 0, 9, 18]}
const GEWOON := {"b": 2, "x": -13, "br": 26, "z": -18, "dp": 37, "kol": KOLOM_X, "rij": RIJ_Z}

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"oogst_tafel": tafel}

## Where punnet `i` stands on the table, relative to the table's anchor.
static func plek(i: int, groot := false) -> Vector2i:
	var m: Dictionary = GROOT if groot else GEWOON
	return Vector2i(int(m["kol"][int(i / 5) % 2]), int(m["rij"][i % 5]))

## The back corner of crate `k` (0 .. 8), relative to the table's anchor: right
## of the table, three along z, stacked three high; beside the big table in
## FRONT of it, three along x — right of it stands the guest.
static func kist_plek(k: int, groot := false) -> Vector3i:
	@warning_ignore("integer_division")
	var laag := 3 * (k / 3)
	return Vector3i(-6 + (k % 3) * 11, laag, 25) if groot else Vector3i(15, laag, -15 + (k % 3) * 11)

## The table with its punnets.  `params.b` is one entry per place, 0..9: -1 (or
## missing) = no punnet there, 0..10 = a punnet with that many berries.  (No
## ghost berries any more: a miss gets no help, owner 2026-09-24.)
static func tafel(params: Dictionary = {}) -> Array:
	var v: Array = []
	var groot := bool(params.get("groot", false))
	var m: Dictionary = GROOT if groot else GEWOON
	var x: int = m["x"]
	var br: int = m["br"]
	var z: int = m["z"]
	var dp: int = m["dp"]
	# the top, one plank line darker, and four legs
	ArtVorm.bx(v, x, TOP - 1, z, br, 1, dp, HOUT_L)
	for naad in [-1, 8, -10]:
		ArtVorm.verf(v, x, x + br - 1, TOP - 1, TOP - 1, naad, naad, HOUT)
	ArtVorm.bx(v, x, TOP - 2, z, br, 1, 1, HOUT_D)          # the apron
	ArtVorm.bx(v, x, TOP - 2, z + dp - 1, br, 1, 1, HOUT_D)
	for lx in [x, x + br - 2]:
		for lz in [z, z + dp - 2]:
			ArtVorm.bx(v, lx, 0, lz, 2, TOP - 2, 1, HOUT_D)
	var b: Array = params.get("b", [])
	for i in 10:
		var n := int(b[i]) if i < b.size() else -1
		if n < 0:
			continue
		_bakje(v, plek(i, groot), clampi(n, 0, 10), int(m["b"]))
	# band 5: full crates of a hundred on the floor beside the table
	# (`kist_plek`; games-c.md §2.3, 2026-12-11)
	for k in clampi(int(params.get("k", 0)), 0, 9):
		var kp := kist_plek(k, groot)
		_kist(v, kp.x, kp.y, kp.z)
	return v

## One crate of a hundred: a wooden box 10 × 3 × 9 whose top shows its ten
## punnets of ten as two rows of five red blocks (the hundred-field).
static func _kist(v: Array, x0: int, y0: int, z0: int) -> void:
	ArtVorm.bx(v, x0, y0, z0, 10, 3, 9, HOUT_D)
	ArtVorm.verf(v, x0, x0 + 9, y0 + 2, y0 + 2, z0, z0 + 8, HOUT)
	for i in 10:
		var bx := x0 + (i % 5) * 2
		var bz := z0 + 1 + int(i / 5) * 4
		ArtVorm.verf(v, bx, bx + 1, y0 + 2, y0 + 2, bz, bz + 2, AARDBEI)
		ArtVorm.verf(v, bx, bx, y0 + 2, y0 + 2, bz, bz, AARDBEI_L)

## One green punnet at `p` on the top: a tray with a rim, and in it up to ten
## berries in two rows of five (the ten-frame): the back row first, left to
## right, then the front row.  Every berry is 2 × 2 × 2 with its own green
## crown, so two berries that touch still count as two.  `b` is the side of a
## berry: 3 on the big table, where a gap of one voxel keeps them apart.
static func _bakje(v: Array, p: Vector2i, n: int, b := 2) -> void:
	var lang := 5 * b + 2
	var diep := 2 * b + 2
	var x0 := p.x - int(lang / 2.0)
	var z0 := p.y - int(diep / 2.0)
	ArtVorm.bx(v, x0, TOP, z0, lang, 1, diep, BAKJE_D)
	ArtVorm.bx(v, x0, TOP + 1, z0, lang, 1, 1, BAKJE)
	ArtVorm.bx(v, x0, TOP + 1, z0 + diep - 1, lang, 1, 1, BAKJE)
	ArtVorm.bx(v, x0, TOP + 1, z0 + 1, 1, 1, diep - 2, BAKJE)
	ArtVorm.bx(v, x0 + lang - 1, TOP + 1, z0 + 1, 1, 1, diep - 2, BAKJE)
	for k in 10:
		var bx := x0 + 1 + (k % 5) * b
		var bz := z0 + 1 + int(k / 5) * b
		if k < n and b > 2:
			# a round berry of three: its corners gone, a green crown on top
			ArtVorm.bx(v, bx, TOP + 1, bz, 3, 2, 2, AARDBEI)
			ArtVorm.bx(v, bx, TOP + 1, bz + 2, 2, 2, 1, AARDBEI)
			ArtVorm.verf(v, bx, bx, TOP + 2, TOP + 2, bz, bz + 1, AARDBEI_L)
			ArtVorm.bx(v, bx + 1, TOP + 3, bz, 1, 1, 2, KROON)
		elif k < n:
			ArtVorm.bx(v, bx, TOP + 1, bz, 2, 2, 2, AARDBEI)
			ArtVorm.verf(v, bx, bx, TOP + 2, TOP + 2, bz, bz, AARDBEI_L)
			v.append({"x": bx + 1, "y": TOP + 3, "z": bz, "k": KROON})
