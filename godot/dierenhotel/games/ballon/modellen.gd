extends RefCounted
## The voxel model of `ballon` (spec: .fanout/specs/godot/games-g-ballon.md): a
## small hot-air balloon seen through the window on the left wall of kamer 2
## (decor `raamz`, x 1 z 72 y 25).  It hangs in the window for the whole turn
## and, only after the last right answer, floats past it.  One model, one plate.
##
## Registered with the game id in front: `ballon_ballon`.  Anchor (0, 0, 0)
## under the basket.  The balloon is a little flat along x (5 voxels deep): it stands
## just in front of the glass, so it reads as the balloon outside, not as a
## thing in the room.  13 voxels tall, 9 wide (z −4..4).

const ROOD := Color("#F28B82")
const GEEL := Color("#F7D26A")
const BLAUW := Color("#7FC4EA")
const MAND := Color("#B98A5E")
const MAND_D := Color("#9C7148")
const TOUW := Color("#8C7A6B")

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"ballon_ballon": ballon}

static func ballon(_p: Dictionary = {}) -> Array:
	var v: Array = []
	# the basket
	ArtVorm.bx(v, -1, 0, -1, 2, 2, 3, MAND)
	ArtVorm.verf(v, -1, 0, 1, 1, -1, 1, MAND_D)
	# two ropes up to the envelope
	for z in [-1, 1]:
		ArtVorm.bx(v, 0, 2, z, 1, 2, 1, TOUW)
	# the envelope: round in y and z, a little flat along x; a yellow band
	# down the middle and a blue one at each side, red in between
	ArtVorm.ell(v, 0.0, 8.5, 0.0, 2.2, 4.8, 4.4, ROOD, {"e": 2.0})
	for p in v:
		if int(p["y"]) >= 4:
			var az := absi(int(p["z"]))
			if az <= 1:
				p["k"] = GEEL
			elif az >= 4:
				p["k"] = BLAUW
	return v
