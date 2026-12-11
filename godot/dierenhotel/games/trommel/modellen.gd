class_name TrommelModellen
extends RefCounted
## The voxel model of De koekjestrommel: the round biscuit tin on the little
## table of the bakkerij (`keukentafel` (92, 82), top at y 10).  Registered as
## `trommel_trommel` (`definitie().modellen`).
##
## params:
##   open  true: the lid leans against the tin and the biscuits show on top
##         (during a turn); false: the lid is on (the resting tin);
##   leeg  true: no biscuits on top (the tin was eaten empty, groep 4).
## It keeps to x −3 … 4, z −3 … 4 round its point: on the table, clear of the
## plate of biscuits in the middle of it.

const BLIK := Color("#6FA8DC")
const BLIK_D := Color("#4A86BF")
const BAND := Color("#FFD86B")
const BAND_D := Color("#E0B443")
const KOEK := Color("#D9A066")
const KOEK_D := Color("#B07A43")
const STRAAL := 3.2
const HOOG := 5

static func trommel(p := {}) -> Array:
	var open := bool(p.get("open", false))
	var leeg := bool(p.get("leeg", false))
	var v: Array = []
	var r := STRAAL
	var ri := int(ceil(r))
	for y in HOOG:
		for x in range(-ri, ri + 1):
			for z in range(-ri, ri + 1):
				var d2 := float(x * x + z * z)
				if d2 > r * r:
					continue
				var rand := d2 > (r - 1.0) * (r - 1.0)
				var k: Color = BLIK
				if y == 2:
					k = BAND if (x + z) % 2 == 0 else BAND_D
				elif y == 0:
					k = BLIK_D
				elif not rand and y == HOOG - 1:
					k = (KOEK if (x * 3 + z) % 3 != 0 else KOEK_D) if open and not leeg else BLIK_D
				v.append({"x": x, "y": y, "z": z, "k": k})
	if open:
		# the lid stands on its edge against the tin's right side
		for y in range(0, 2 * ri):
			for z in range(-ri, ri + 1):
				var dy := float(y) - r
				if dy * dy + float(z * z) <= r * r:
					v.append({"x": ri + 1, "y": y, "z": z, "k": BLIK_D if (y + z) % 4 == 0 else BLIK})
	else:
		var rd := r + 0.3
		var rdi := int(ceil(rd))
		for x in range(-rdi, rdi + 1):
			for z in range(-rdi, rdi + 1):
				if float(x * x + z * z) <= rd * rd:
					v.append({"x": x, "y": HOOG, "z": z, "k": BLIK_D})
		ArtVorm.bx(v, -1, HOOG + 1, -1, 2, 1, 2, BAND)
	return v
