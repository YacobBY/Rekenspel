class_name WipModellen
extends RefCounted
## The voxel model of `wip` (games-g-wip.md §1): a wooden seesaw with toy
## blocks under both ends, the sandbags on the left arm, the crate (or the
## bags with "?") on the right arm and, after the right answer, the bag that
## makes it level.
##
## Everything that lies on the plank is part of the seesaw's OWN model (as the
## weights on `weeg`'s pans): loose decor sorts on its floor point, so a bag on
## the back of the plank would be drawn under it.  One model, one plate.
##
## The plank runs along the screen's horizontal, the line x + z = const: the
## left end at (−ARM, +ARM), the right end at (+ARM, −ARM).  Anchor (0,0,0) on
## the floor under the pivot.

const HOUT := ArtDecor.HOUT
const HOUT_D := ArtDecor.HOUT_D
const HOUT_L := ArtDecor.HOUT_L
const METAAL := ArtDecor.METAAL
const JUTE := Color("#C8A675")       ## a sandbag
const JUTE_D := Color("#AE8C5C")
const KIST := Color("#E3A35A")       ## the crate on the right
const KIST_D := Color("#C2833F")
const VRAAG := Color("#9DB8D9")      ## a bag of unknown weight (groep 5 "keer")
const VRAAG_D := Color("#7E9CC2")
const NIEUW := Color("#8CC08A")      ## the bag of the right answer
const NIEUW_D := Color("#6FA36D")
const BLOK := [Color("#F19FB5"), Color("#F2C14E")]   ## the toy blocks under the ends
const PLANK := Color("#E0B07A")
const PLANK_L := Color("#EDC694")

const ARM := 20            ## the ends stand this far along x and z from the pivot
const PY := 10              ## the plank's height at the pivot
const HELLING := 2         ## voxels an end moves per step of `kant`
const ZAK := 4             ## a sandbag is ZAK × ZAK × ZAK voxels
## Places of the bags along one arm (t = distance along x from the pivot), four
## to a layer, the outer end first.
const PLEKKEN := [16, 12, 8, 4]

static func tabel() -> Dictionary:
	return {"wip_wip": wip}

## Height of the plank's top at t (−ARM … ARM) for this tilt.  `kant` > 0:
## the left end lower; < 0: the right end lower; 0: level.
static func plank_y(t: int, kant: int) -> int:
	var f := float(t) / float(ARM)
	return PY + int(round(f * float(clampi(kant, -2, 2) * HELLING)))

## Where the tag over the left bags hangs (floor offset from the pivot).
static func plek_links() -> Vector2:
	return Vector2(-12.0, 12.0)

static func plek_rechts() -> Vector2:
	return Vector2(12.0, -12.0)

## The seesaw.  params: `l` bags on the left (0 … 9), `r` bags of unknown
## weight on the right (groep 5 "keer", 0 … 9), `kist` the crate on the right
## (groep 4 "plus"), `x` the answer's bag lies on it, `kant` −2 … 2 (only a
## wobble: the plank never leans before the right answer), `blok` the toy
## blocks under both ends.
static func wip(params: Dictionary = {}) -> Array:
	var v: Array = []
	var kant := clampi(int(params.get("kant", 0)), -2, 2)
	# the stand: a wooden trestle with an iron axle
	ArtVorm.bx(v, -3, 0, -3, 6, 2, 6, HOUT_D)
	ArtVorm.bx(v, -2, 2, -2, 4, PY - 3, 4, HOUT)
	ArtVorm.bx(v, -3, PY - 1, -1, 6, 1, 2, METAAL)
	# the toy blocks that hold both ends still while the child thinks
	if bool(params.get("blok", true)):
		for i in 2:
			var t: int = -ARM + 1 if i == 0 else ARM - 3
			ArtVorm.bx(v, t, 0, -t - 2, 3, PY - 1, 3, BLOK[i])
			ArtVorm.verf(v, t, t + 2, PY - 2, PY - 2, -t - 2, -t, (BLOK[i] as Color).lightened(0.25))
	# the plank, a strip along the diagonal, with a handle at each end
	for t in range(-ARM, ARM + 1):
		var y := plank_y(t, kant)
		for dz in range(-2, 2):
			v.append({"x": t, "y": y, "z": -t + dz, "k": PLANK_L if dz > -2 else PLANK})
			v.append({"x": t, "y": y - 1, "z": -t + dz, "k": HOUT})
	for kantje in [-1, 1]:
		var t: int = kantje * (ARM - 1)
		var y := plank_y(t, kant)
		ArtVorm.bx(v, t, y + 1, -t - 2, 1, 4, 1, HOUT_D)
		ArtVorm.bx(v, t, y + 1, -t + 1, 1, 4, 1, HOUT_D)
		ArtVorm.bx(v, t, y + 5, -t - 2, 1, 1, 4, HOUT_L)
	# the bags on the left
	_zakken(v, -1, clampi(int(params.get("l", 0)), 0, 9), kant, JUTE, JUTE_D)
	# the right side: bags of unknown weight, or the crate
	var r := clampi(int(params.get("r", 0)), 0, 9)
	var x := bool(params.get("x", false))
	if r > 0:
		_zakken(v, 1, r, kant, NIEUW if x else VRAAG, NIEUW_D if x else VRAAG_D)
	elif bool(params.get("kist", false)):
		var y0 := plank_y(14, kant) + 1
		ArtVorm.bx(v, 11, y0, -17, 7, 7, 7, KIST)
		ArtVorm.verf(v, 11, 17, y0 + 6, y0 + 6, -17, -11, KIST.lightened(0.2))
		ArtVorm.verf(v, 11, 17, y0 + 3, y0 + 3, -17, -11, KIST_D)
		if x:
			_zak(v, 6, plank_y(6, kant) + 1, -6, NIEUW, NIEUW_D)
	return v

## n bags on one arm (`kant_arm` −1 left, +1 right), four to a layer.
static func _zakken(v: Array, kant_arm: int, n: int, kant: int, kl: Color, kl_d: Color) -> void:
	for i in n:
		@warning_ignore("integer_division")
		var laag := i / PLEKKEN.size()
		var t: int = kant_arm * int(PLEKKEN[i % PLEKKEN.size()])
		_zak(v, t, plank_y(t, kant) + 1 + laag * ZAK, -t, kl, kl_d)

## One sandbag centred on (x, z), its foot at y: a soft block with a tie.
static func _zak(v: Array, x: int, y: int, z: int, kl: Color, kl_d: Color) -> void:
	var a := x - 1
	var c := z - 1
	ArtVorm.bx(v, a, y, c, ZAK, ZAK - 1, ZAK, kl)
	ArtVorm.verf(v, a, a + ZAK - 1, y, y, c, c + ZAK - 1, kl_d)
	ArtVorm.verf(v, a, a + ZAK - 1, y + ZAK - 2, y + ZAK - 2, c, c + ZAK - 1, kl.lightened(0.15))
	v.append({"x": x, "y": y + ZAK - 1, "z": z, "k": kl_d})
