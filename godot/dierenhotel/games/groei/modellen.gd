extends RefCounted
## The voxel model of `groei` (spec: .fanout/specs/godot/games-g-groei.md): a
## measuring stick against the back wall of the kas, right beside the big pot
## of sunflowers in the corner (decor `zonnebloem`, x 6 z 6), and — only after
## the last right answer — a watering can at its foot.  One model, one plate.
##
## Registered with the game id in front: `groei_lat`.  Anchor (0, 0, 0) on the
## floor under the stick; the stick is 2 × 2 voxels, LAT_H tall, striped red
## and white per 4 voxels (a real garden measuring pole); the can stands in
## front of the pot, left of the stick.

const LAT_H := 36
const STREEP := 4
const WIT := Color("#FFF7EC")
const ROOD := Color("#E4574B")
const VOET := ArtDecor.HOUT_D
## The watering can, relative to the stick: in front of the pot.
const GIETER_DX := -6
const GIETER_DZ := 10
const GIETER := Color("#7DB3A0")
const GIETER_D := Color("#679B89")

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"groei_lat": lat}

## params: gieter (bool: the can stands at the foot).
static func lat(p: Dictionary = {}) -> Array:
	var v: Array = []
	ArtVorm.bx(v, -1, 0, -1, 3, 1, 3, VOET)
	for y in range(1, LAT_H):
		@warning_ignore("integer_division")
		var kl := ROOD if (y / STREEP) % 2 == 1 else WIT
		ArtVorm.bx(v, 0, y, 0, 2, 1, 2, kl)
	if bool(p.get("gieter", false)):
		var x := GIETER_DX
		var z := GIETER_DZ
		ArtVorm.bx(v, x - 2, 0, z - 2, 5, 6, 5, GIETER)
		ArtVorm.bx(v, x - 2, 6, z - 2, 5, 1, 5, GIETER_D)
		for i in 4:
			ArtVorm.bx(v, x + 3 + i, 2 + i, z, 1, 1, 1, GIETER_D)
		ArtVorm.bx(v, x + 7, 5, z - 1, 1, 3, 3, GIETER)
		ArtVorm.bx(v, x - 3, 3, z, 1, 4, 1, GIETER_D)
		ArtVorm.bx(v, x - 2, 8, z, 4, 1, 1, GIETER_D)
	return v
