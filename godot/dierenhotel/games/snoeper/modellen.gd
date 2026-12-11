class_name SnoeperModellen
extends RefCounted
## The voxel model of Wie heeft er gesnoept?: a baking tray with cookies on the
## kitchen table (`snoeper_plaat`, `definitie().modellen`).  It lies on the
## table top (`y` 11 of its decor entry) and covers the table's own plate.
##
## params:
##   koekjes  how many cookies lie on it (0 … 12, the model shows at most a
##            dozen: the large view `SnoeperPlaat` shows the real number);
##   kruimels true: crumbs where cookies were (after the lights came back).

const PLAAT := Color("#B8C2CC")
const PLAAT_D := Color("#8C97A3")
const KOEK := Color("#E0A458")
const KOEK_D := Color("#B97A35")
const KRUIMEL := Color("#C98B4A")

static func plaat(p := {}) -> Array:
	var v: Array = []
	# the tray: 15 x 11, one voxel thick with a rim
	ArtVorm.bx(v, -7, 0, -5, 15, 1, 11, PLAAT)
	ArtVorm.verf(v, -7, 7, 0, 0, -5, 5, PLAAT_D)
	ArtVorm.bx(v, -7, 1, -5, 15, 1, 1, PLAAT_D)
	ArtVorm.bx(v, -7, 1, 5, 15, 1, 1, PLAAT_D)
	ArtVorm.bx(v, -7, 1, -4, 1, 1, 9, PLAAT_D)
	ArtVorm.bx(v, 7, 1, -4, 1, 1, 9, PLAAT_D)
	var n := clampi(int(p.get("koekjes", 12)), 0, 12)
	var i := 0
	for rz in 3:
		for rx in 4:
			var x := -5 + rx * 3
			var z := -3 + rz * 3
			if i < n:
				ArtVorm.bx(v, x, 1, z, 2, 1, 2, KOEK)
				ArtVorm.verf(v, x, x, 1, 1, z, z, KOEK_D)
			elif bool(p.get("kruimels", false)) and (rx + rz) % 2 == 0:
				ArtVorm.bx(v, x, 1, z + 1, 1, 1, 1, KRUIMEL)
			i += 1
	return v
