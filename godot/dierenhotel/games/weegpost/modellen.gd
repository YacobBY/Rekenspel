extends RefCounted
## The voxel model of `weegpost` (spec: .fanout/specs/godot/games-g-weegpost.md):
## a floor-standing parcel scale in the postkamer, in front of the right half
## of the sorting shelf — a grey platform with a parcel on it, a post at its
## back and on top a big round dial facing the room — and, only after the last
## right answer, a stamp on the parcel and the little post cart that takes it
## away.  One model, one plate; it is also the game's resting prop (the entry
## hangs on it).
##
## Registered with the game id in front: `weegpost_weger`.  Anchor (0, 0, 0) on
## the floor under the middle of the platform (x −5..5, z −5..5); the post and
## the dial stand at its back (z −7..−6), the cart to its right (x 7 …).

const METAAL := ArtDecor.METAAL
const METAAL_L := ArtDecor.METAAL_L
const PAPIER := ArtDecor.PAPIER
const INKT := Color("#4A3B33")
const ROOD := Color("#E4574B")
const ROOD_D := Color("#C9463B")
const KARTON := Color("#D9A766")
const KARTON_D := Color("#C08C4C")
const TAPE := Color("#F3DDB4")
const KAR := Color("#8FB8DE")
const KAR_D := Color("#6E98C2")
const WIEL := Color("#6E5A4A")

## The dial: its middle this high, this wide (radius in voxels).
const WIJZER_Y := 18
const WIJZER_R := 5
## Where the cart stands at step 0 (x of its left edge); a step moves it this far.
const KAR_X := 8
const KAR_STAP := 4

## Name -> builder, for `Art.registreer_model` and `definitie().modellen`.
static func tabel() -> Dictionary:
	return {"weegpost_weger": weger}

## params: pakje ("weger": on the scale | "kar": on the cart | "": gone),
## zegel (bool: the stamp is on it), kar (-1: no cart, 0.. its step).
static func weger(p: Dictionary = {}) -> Array:
	var v: Array = []
	var pakje := str(p.get("pakje", "weger"))
	var zegel := bool(p.get("zegel", false))
	var kar := int(p.get("kar", -1))
	# the platform
	ArtVorm.bx(v, -5, 0, -5, 11, 1, 11, METAAL)
	ArtVorm.bx(v, -5, 1, -5, 11, 1, 11, METAAL_L)
	# the post at the back and the dial on top of it, facing +z
	ArtVorm.bx(v, -1, 1, -7, 3, WIJZER_Y - WIJZER_R - 1, 2, ROOD_D)
	for dy in range(-WIJZER_R, WIJZER_R + 1):
		for dx in range(-WIJZER_R, WIJZER_R + 1):
			var d := dx * dx + dy * dy
			if d > WIJZER_R * WIJZER_R + 2:
				continue
			var kl := ROOD if d > (WIJZER_R - 1) * (WIJZER_R - 1) + 1 else PAPIER
			v.append({"x": dx, "y": WIJZER_Y + dy, "z": -7, "k": ROOD_D})
			v.append({"x": dx, "y": WIJZER_Y + dy, "z": -6, "k": kl})
	# the needle: at the parcel's weight while it stands on the scale, else at 0
	var naald := [[0, 0], [1, 1], [2, 2]] if pakje == "weger" else [[0, 0], [-1, -1], [-2, -2]]
	for n in naald:
		v.append({"x": n[0], "y": WIJZER_Y + n[1], "z": -5, "k": ROOD})
	v.append({"x": 0, "y": WIJZER_Y, "z": -4, "k": INKT})
	if pakje == "weger":
		_doos(v, -3, 2, -3, zegel)
	if kar >= 0:
		var kx := KAR_X + KAR_STAP * kar
		ArtVorm.bx(v, kx, 2, -3, 8, 2, 7, KAR)
		ArtVorm.bx(v, kx, 4, -3, 8, 1, 1, KAR_D)
		ArtVorm.bx(v, kx, 4, 3, 8, 1, 1, KAR_D)
		ArtVorm.bx(v, kx - 1, 2, 0, 1, 6, 1, KAR_D)
		for wx in [kx + 1, kx + 6]:
			for wz in [-3, 3]:
				ArtVorm.bx(v, wx, 0, wz, 1, 2, 1, WIEL)
		if pakje == "kar":
			_doos(v, kx + 1, 5, -3, zegel)
	return v

## A parcel of 7 × 5 × 7 with its left back corner at (x, y, z): cardboard,
## a tape line over the top, and (zegel) a red stamp in the front corner.
static func _doos(v: Array, x: int, y: int, z: int, zegel: bool) -> void:
	ArtVorm.bx(v, x, y, z, 7, 5, 7, KARTON)
	ArtVorm.verf(v, x, x + 6, y + 4, y + 4, z + 3, z + 3, TAPE)
	ArtVorm.verf(v, x + 6, x + 6, y, y + 4, z + 3, z + 3, TAPE)
	ArtVorm.verf(v, x, x + 6, y, y, z, z + 6, KARTON_D)
	if zegel:
		ArtVorm.bx(v, x + 4, y + 5, z + 4, 2, 1, 2, ROOD)
