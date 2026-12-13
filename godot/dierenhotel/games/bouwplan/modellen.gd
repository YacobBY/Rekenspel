extends RefCounted
## The voxel model of `bouwplan` (spec: .fanout/specs/godot/games-g-bouwplan.md):
## the building site in the speelzaal in ONE model — the drawing on its stand
## at the back, the castle that grows cube by cube, and the wooden box of
## blocks in front.  One model, one plate: loose decor sorts on its floor
## point, so separate pieces this close would draw over each other wrongly
## (the way `hekjes` keeps its fence in the bed's model).
##
## A cube is BLOK voxels; neighbouring cubes alternate a light and a dark shade,
## so every cube can be told apart.  Row plan: one tower per tile of the
## drawing, left to right along x.  Block: b columns along x, a rows along z,
## h layers, every layer its own colour.
##
## Registered with the game id in front: `bouwplan_plek` (the site as it is
## while playing, and empty at rest) and `bouwplan_kasteel` (the same builder
## under a second name for the finished castle at rest, so `Games._rust_anders`
## sees the change).  Anchor (0, 0, 0) on the floor under the middle of the site.

const BLOK := 2
const HOUT := ArtDecor.HOUT
const HOUT_D := ArtDecor.HOUT_D
const HOUT_L := ArtDecor.HOUT_L
const PAPIER := Color("#FFF7EC")
const PAPIER_D := Color("#E8DCCB")
const INKT := Color("#6F8FB8")
## Toy-block colours: a tower (row plan) or a layer (block) each one pair.
const KLEUREN := [
	[Color("#E8685A"), Color("#C9503F")],
	[Color("#F2C14E"), Color("#D9A632")],
	[Color("#5DA9E9"), Color("#3F88C9")],
	[Color("#7CC47F"), Color("#5AA45D")],
]

## The drawing stands at the back of the site, the box in front on the right.
const BORD_Z := -10
const BORD_X0 := -9
const BORD_X1 := 9
const BORD_Y0 := 4
const BORD_Y1 := 16
const KIST_X := 5
const KIST_Z := 8
const KIST_W := 6
const KIST_D := 5

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"bouwplan_plek": plek, "bouwplan_kasteel": plek}

## Where cube (kol, laag, rij) of `BouwplanBeurt.blokjes` stands, in model
## voxels: its corner nearest the anchor's back-left.
static func hoek(c: Vector3i, p: Dictionary) -> Vector3i:
	if str(p.get("soort", "rij")) == "blok":
		var b := clampi(int(p.get("b", 3)), 1, 8)
		var a := clampi(int(p.get("a", 2)), 1, 6)
		@warning_ignore("integer_division")
		return Vector3i(-(BLOK * b) / 2 + BLOK * c.x, BLOK * c.y, -(BLOK * a) / 2 + BLOK * c.z)
	var n: int = maxi(1, (p.get("hoogtes", []) as Array).size())
	@warning_ignore("integer_division")
	return Vector3i(-(BLOK * n) / 2 + BLOK * c.x, BLOK * c.y, -1)

## The site.  params: soort ("rij"/"blok"), hoogtes, a, b, h (the plan),
## gebouwd (cubes standing, in the order of `BouwplanBeurt.blokjes`), kist
## (layers of blocks still in the box, 0 … 4), open (the lid is off).
static func plek(p: Dictionary = {}) -> Array:
	var m := {}
	# the drawing on its stand: two legs, a paper sheet with a grid of tiles
	for y in range(0, BORD_Y1 + 1):
		_zet(m, BORD_X0, y, BORD_Z, HOUT_D)
		_zet(m, BORD_X1, y, BORD_Z, HOUT_D)
	for x in range(BORD_X0 + 1, BORD_X1):
		for y in range(BORD_Y0, BORD_Y1 + 1):
			var rand := y == BORD_Y0 or y == BORD_Y1
			var lijn := (x - BORD_X0) % 3 == 0 or (y - BORD_Y0) % 3 == 0
			_zet(m, x, y, BORD_Z, HOUT_L if rand else (INKT if lijn else PAPIER))
		_zet(m, x, BORD_Y0 - 1, BORD_Z + 1, HOUT)
	# the castle: the cubes that stand
	var lijst: Array = BouwplanBeurt.blokjes(p)
	var gebouwd := clampi(int(p.get("gebouwd", 0)), 0, lijst.size())
	var blok := str(p.get("soort", "rij")) == "blok"
	for i in gebouwd:
		var c: Vector3i = lijst[i]
		var paar: Array = KLEUREN[(c.y if blok else c.x) % KLEUREN.size()]
		var licht := (c.x + c.y + c.z) % 2 == 0
		var h0 := hoek(c, p)
		for dx in BLOK:
			for dy in BLOK:
				for dz in BLOK:
					var kl: Color = paar[0] if licht else paar[1]
					if dy == BLOK - 1:
						kl = kl.lightened(0.12)
					_zet(m, h0.x + dx, h0.y + dy, h0.z + dz, kl)
	# the box of blocks: a wooden crate, its lid on until the right answer
	var lagen := clampi(int(p.get("kist", 0)), 0, 4)
	var open := bool(p.get("open", false))
	for x in range(KIST_X, KIST_X + KIST_W):
		for z in range(KIST_Z, KIST_Z + KIST_D):
			var rand := x == KIST_X or x == KIST_X + KIST_W - 1 or z == KIST_Z or z == KIST_Z + KIST_D - 1
			for y in range(0, 4):
				if rand or y == 0:
					_zet(m, x, y, z, HOUT_D if y < 3 else HOUT_L)
			if not open:
				_zet(m, x, 4, z, HOUT if (x + z) % 2 == 0 else HOUT_L)
			elif not rand and lagen > 0:
				# one voxel layer per box layer: 1 … 3 inside the walls, the
				# fourth (a full box) heaped just over the rim — `kist 1` still
				# shows cubes (review golf3: `+ 0` drew 0 … 3 and an empty box
				# while cubes kept coming out of it)
				var paar: Array = KLEUREN[(x + z) % KLEUREN.size()]
				for y in range(1, mini(4, lagen) + 1):
					_zet(m, x, y, z, paar[y % 2])
	return m.values()

static func _zet(m: Dictionary, x: int, y: int, z: int, kl: Color) -> void:
	m[Vector3i(x, y, z)] = {"x": x, "y": y, "z": z, "k": kl}
