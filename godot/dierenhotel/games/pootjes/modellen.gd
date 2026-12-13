class_name PootjesModellen
extends RefCounted
## The voxel models of Laarsjes voor alle poten (tuin):
##   pootjes_rek    the boot rack under a little roof; params `leeg` (the boots
##                  are handed out) — the resting rack and the game's own;
##   pootjes_eend   a small yellow visiting duck, two orange feet; params
##                  `laarsjes` (a red boot on each foot);
##   pootjes_laars  boots on the ground round an animal's feet: params `n`
##                  (2 or 4), laid where the feet of a standing animal are; `n`
##                  1 is ONE boot (groep 5's price card: the boot with its price);
##   pootjes_doos   a stack of boot boxes (groep 5, after a right answer):
##                  params `n` (1 … 10); or, with params `per` (6 or 8), ONE
##                  open box with its `per` boots in it — the sample of the box
##                  card, before the answer.

const HOUT := Color("#B98A5A")
const HOUT_D := Color("#8E6640")
const DAK := Color("#6FA8DC")
const DAK_D := Color("#4F86B8")
const LAARS := Color("#E5484D")
const LAARS_D := Color("#B8343A")
const ZOOL := Color("#5A3A2A")
const GEEL := Color("#FFD84D")
const GEEL_D := Color("#E8B92F")
const ORANJE := Color("#F59A3A")
const ZWART := Color("#2B2B2B")
const KARTON := Color("#D9B27C")
const KARTON_D := Color("#B88E56")

static func tabel() -> Dictionary:
	return {
		"pootjes_rek": Callable(PootjesModellen, "rek"),
		"pootjes_eend": Callable(PootjesModellen, "eend"),
		"pootjes_laars": Callable(PootjesModellen, "laars"),
		"pootjes_doos": Callable(PootjesModellen, "doos"),
	}

## One boot: a sole, a foot and a shaft, 2 × 3 × 2 voxels plus the toe.
static func _laars(v: Array, x: int, y: int, z: int) -> void:
	ArtVorm.bx(v, x, y, z, 2, 1, 3, ZOOL)
	ArtVorm.bx(v, x, y + 1, z, 2, 1, 3, LAARS_D)
	ArtVorm.bx(v, x, y + 2, z, 2, 2, 2, LAARS)

## The rack: two posts, two shelves of boots, a blue roof over it.  It fits in
## x −7 … 7, z −4 … 4 (the claim in `tmp/golf3/plekken.md`).
static func rek(p := {}) -> Array:
	var leeg := bool(p.get("leeg", false))
	var v: Array = []
	for x in [-7, 6]:
		ArtVorm.bx(v, x, 0, -3, 1, 14, 1, HOUT_D)
		ArtVorm.bx(v, x, 0, 2, 1, 14, 1, HOUT_D)
	for y in [3, 8]:
		ArtVorm.bx(v, -6, y, -3, 12, 1, 6, HOUT)
	if not leeg:
		for y in [4, 9]:
			var x := -6
			while x <= 4:
				_laars(v, x, y, -2)
				x += 3
	# the roof, sloping to the front
	for i in 4:
		ArtVorm.bx(v, -8, 14 + i, -4 + i, 16, 1, 9 - i * 2, DAK if i % 2 == 0 else DAK_D)
	return v

## A small yellow duck, about half a goose: body, head, beak, two feet.
static func eend(p := {}) -> Array:
	var v: Array = []
	var laarsjes := bool(p.get("laarsjes", false))
	if laarsjes:
		ArtVorm.bx(v, -2, 0, -1, 1, 2, 2, LAARS)
		ArtVorm.bx(v, 1, 0, -1, 1, 2, 2, LAARS)
	else:
		ArtVorm.bx(v, -2, 0, -1, 1, 1, 2, ORANJE)
		ArtVorm.bx(v, 1, 0, -1, 1, 1, 2, ORANJE)
		ArtVorm.bx(v, -2, 1, -1, 1, 1, 1, ORANJE)
		ArtVorm.bx(v, 1, 1, -1, 1, 1, 1, ORANJE)
	ArtVorm.bx(v, -3, 2, -2, 6, 3, 5, GEEL)
	ArtVorm.bx(v, -2, 5, -1, 4, 1, 3, GEEL_D)
	ArtVorm.bx(v, -1, 5, 1, 3, 3, 3, GEEL)
	ArtVorm.bx(v, 0, 6, 4, 1, 1, 1, ORANJE)
	ArtVorm.bx(v, -1, 7, 3, 1, 1, 1, ZWART)
	ArtVorm.bx(v, 1, 7, 3, 1, 1, 1, ZWART)
	return v

## Boots round the feet of a standing animal: four in a rectangle (two front,
## two hind) or two side by side (a goose).
static func laars(p := {}) -> Array:
	var n := int(p.get("n", 4))
	var v: Array = []
	if n == 1:
		_laars(v, -1, 0, -1)
		return v
	if n <= 2:
		_laars(v, -3, 0, -1)
		_laars(v, 1, 0, -1)
		return v
	_laars(v, -4, 0, -4)
	_laars(v, 2, 0, -4)
	_laars(v, -4, 0, 2)
	_laars(v, 2, 0, 2)
	return v

## A stack of boot boxes, two wide — or one open sample box (`per`).
static func doos(p := {}) -> Array:
	var per := int(p.get("per", 0))
	if per > 0:
		return _open_doos(clampi(per, 2, 12))
	var n := clampi(int(p.get("n", 1)), 1, 12)
	var v: Array = []
	for i in n:
		@warning_ignore("integer_division")
		var laag := i / 2
		var x := -5 if i % 2 == 0 else 0
		ArtVorm.bx(v, x, laag * 3, -2, 5, 3, 4, KARTON if (i + laag) % 2 == 0 else KARTON_D)
		ArtVorm.bx(v, x + 2, laag * 3 + 1, 2, 1, 1, 1, LAARS)
	return v

## One open box, its `per` boots standing in two rows: what fits in a box is
## there to count (the box card's number lives in the world, review golf3).
static func _open_doos(per: int) -> Array:
	var v: Array = []
	@warning_ignore("integer_division")
	var rij := (per + 1) / 2
	var breed := rij * 3 + 1
	@warning_ignore("integer_division")
	var x0 := -breed / 2
	# the bottom and four low walls
	ArtVorm.bx(v, x0, 0, -4, breed, 1, 8, KARTON_D)
	ArtVorm.bx(v, x0, 1, -4, breed, 2, 1, KARTON)
	ArtVorm.bx(v, x0, 1, 3, breed, 2, 1, KARTON)
	ArtVorm.bx(v, x0, 1, -3, 1, 2, 6, KARTON)
	ArtVorm.bx(v, x0 + breed - 1, 1, -3, 1, 2, 6, KARTON)
	# the boots, `rij` in the back row and the rest in front
	for i in per:
		var x := x0 + 1 + (i % rij) * 3
		var z := -3 if i < rij else 0
		_laars(v, x, 1, z)
	return v
