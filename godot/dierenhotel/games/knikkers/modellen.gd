extends RefCounted
## The voxel model of `knikkers` (spec: .fanout/specs/godot/games-g-knikkers.md):
## a guest's marble collection on a small rug in the front-left corner of
## kamer 1, beside the toy blocks (decor `blokken`, x 14 z 100) — a cardboard
## box, a few glass tubes and some loose marbles — and, only after the last
## right answer, a NEW box with its lid open beside it.  One model, one plate.
##
## Registered with the game id in front: `knikkers_verzameling`.  Anchor
## (0, 0, 0) on the floor in the middle of the rug; the rug is 15 × 11
## (x −7..7, z −5..5), the new box stands at its right edge (x 4..9).

const KLEED := Color("#F3D9E6")
const KLEED_D := Color("#E6C3D6")
const DOOS := Color("#D8B48A")
const DOOS_D := Color("#BF976A")
const GLAS := Color("#CFE8F2")
const DOP := Color("#7D9CC4")
const NIEUW := Color("#F2C14E")
const NIEUW_D := Color("#D9A72F")
const KNIKKERS := [Color("#7FC4EA"), Color("#F28B82"), Color("#86C98E"), Color("#F7D26A"),
	Color("#B79CE0")]

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"knikkers_verzameling": verzameling}

## params: nieuw (bool: the new box stands beside the rug, filled).
static func verzameling(p: Dictionary = {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -7, 0, -5, 15, 1, 11, KLEED)
	ArtVorm.verf(v, -7, 7, 0, 0, -5, -5, KLEED_D)
	ArtVorm.verf(v, -7, 7, 0, 0, 5, 5, KLEED_D)
	# the old box of a hundred, back left
	ArtVorm.bx(v, -6, 1, -4, 5, 4, 4, DOOS)
	ArtVorm.verf(v, -6, -2, 4, 4, -4, -1, DOOS_D)
	# three tubes standing in a row
	for i in 3:
		var x := i * 2
		ArtVorm.bx(v, x, 1, -3, 1, 5, 1, GLAS)
		ArtVorm.bx(v, x, 6, -3, 1, 1, 1, DOP)
	# loose marbles on the rug
	var los := [[-5, 2], [-3, 3], [-1, 1], [1, 3], [3, 2], [-4, 4]]
	for i in los.size():
		ArtVorm.bx(v, los[i][0], 1, los[i][1], 1, 1, 1, KNIKKERS[i % KNIKKERS.size()])
	if bool(p.get("nieuw", false)):
		ArtVorm.bx(v, 4, 1, 1, 6, 4, 5, NIEUW)
		ArtVorm.verf(v, 4, 9, 4, 4, 1, 5, NIEUW_D)
		# the lid standing open against the back
		ArtVorm.bx(v, 4, 5, 0, 6, 4, 1, NIEUW_D)
		# marbles heaped inside
		for i in 4:
			ArtVorm.bx(v, 5 + i, 5, 2 + (i % 2), 1, 1, 1, KNIKKERS[(i + 1) % KNIKKERS.size()])
	return v
