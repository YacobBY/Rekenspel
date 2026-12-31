extends RefCounted
## The voxel model of `schooltje` (spec: .fanout/specs/godot/games-h-schooltje.md):
## a green chalkboard in a wooden frame on the LEFT wall of the muziekkamer
## (x = 0), with a ledge, a piece of chalk and a sponge.  One model, one plate;
## it is also the game's resting prop (the entry hangs on it).
##
## Registered with the game id in front: `schooltje_bordz`.  Anchor (0, 0, 0) at
## the wall, under the middle of the board: it is 2 voxels thick (x 0..1), 23
## wide (z −11..11) and 15 high; the ledge sticks out one more (x 2).

const HOUT := ArtDecor.HOUT
const HOUT_D := ArtDecor.HOUT_D
const HOUT_L := ArtDecor.HOUT_L
const LEI := Color("#4F8870")
const LEI_D := Color("#467A64")
const KRIJT := Color("#F7F4EA")
const GOUD := ArtDecor.GOUD
const SPONS := Color("#F2C879")

const BREED := 23
const HOOG := 15

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"schooltje_bordz": bordz}

## params: vol (0..3: how many sums of the lesson stand on the board, each a
## chalk line with a gold mark behind it).  Without a lesson a chalk doodle: a
## little sum, so that the board reads as a school board.
static func bordz(p: Dictionary = {}) -> Array:
	var v: Array = []
	var vol := clampi(int(p.get("vol", -1)), -1, 3)
	@warning_ignore("integer_division")
	var half := BREED / 2
	# the frame and the slate (the slate one voxel in front of the back plank)
	ArtVorm.bx(v, 0, 0, -half, 1, HOOG, BREED, HOUT_D)
	ArtVorm.bx(v, 1, 0, -half, 1, HOOG, BREED, HOUT)
	ArtVorm.bx(v, 1, 2, -half + 1, 1, HOOG - 3, BREED - 2, LEI)
	ArtVorm.verf(v, 1, 1, HOOG - 1, HOOG - 1, -half, half, HOUT_L)
	# the ledge with the chalk and the sponge
	ArtVorm.bx(v, 2, 1, -half + 1, 1, 1, BREED - 2, HOUT_D)
	ArtVorm.bx(v, 2, 2, -half + 3, 1, 1, 3, KRIJT)
	ArtVorm.bx(v, 2, 2, half - 6, 1, 1, 4, SPONS)
	# what stands on the slate
	if vol < 0:
		# a doodle: two short lines, a longer one under them
		_streep(v, 10, -7, 4)
		_streep(v, 10, 1, 5)
		_streep(v, 7, -7, 9)
		_streep(v, 4, -4, 6)
	else:
		for i in vol:
			var y := 11 - i * 3
			_streep(v, y, -8, 9)
			ArtVorm.verf(v, 1, 1, y, y, 4, 6, GOUD)
	return v

static func _streep(v: Array, y: int, z0: int, lang: int) -> void:
	ArtVorm.verf(v, 1, 1, y, y, z0, z0 + lang - 1, KRIJT)
