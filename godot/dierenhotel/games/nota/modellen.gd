class_name NotaModellen
extends RefCounted
## The voxel model of Stip en de nota: Stip's little writing desk in the
## postkamer with the bill on a clipboard and the stamp beside it.  Registered
## as `nota_lessenaar` (`definitie().modellen`).
##
## params:
##   af   true: the bill carries Stip's green stamp (after the last right answer).
## It keeps to x −7 … 7, z −5 … 5 of its decor point (claimed: x 62 … 80,
## z 56 … 72 of the postkamer, `tmp/golf3/plekken.md`).

const HOUT := Color("#C8945E")
const HOUT_D := Color("#9E6E40")
const PAPIER := Color("#FFFBEF")
const INKT := Color("#5B5F7A")
const KLEM := Color("#7F8AA8")
const STEMPEL := Color("#E86A8E")
const GROEN := Color("#5FBF7F")

static func lessenaar(p := {}) -> Array:
	var v: Array = []
	# four legs and the top
	for x in [-6, 5]:
		for z in [-4, 3]:
			ArtVorm.bx(v, x, 0, z, 1, 8, 1, HOUT_D)
	ArtVorm.bx(v, -7, 8, -5, 14, 1, 10, HOUT)
	ArtVorm.bx(v, -7, 9, -5, 14, 1, 1, HOUT_D)        # the rim at the back
	# the clipboard with the bill: three written lines
	ArtVorm.bx(v, -4, 9, -3, 7, 1, 7, KLEM)
	ArtVorm.bx(v, -3, 10, -2, 5, 1, 5, PAPIER)
	for i in 3:
		ArtVorm.bx(v, -3, 11, -1 + i + i % 2, 3 + (i % 2), 1, 1, INKT)
	ArtVorm.bx(v, -2, 10, -3, 3, 1, 1, KLEM)           # the clip
	# the stamp on the right
	ArtVorm.bx(v, 4, 9, -1, 2, 2, 2, STEMPEL)
	ArtVorm.bx(v, 4, 11, -1, 2, 2, 1, HOUT_D)
	if bool(p.get("af", false)):
		ArtVorm.bx(v, 0, 11, 1, 2, 1, 2, GROEN)
	return v
