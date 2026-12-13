class_name SnoeperModellen
extends RefCounted
## The voxel model of Wie heeft er gesnoept?: a baking tray with cookies on the
## kitchen table (`snoeper_plaat`, `definitie().modellen`).  It lies on the
## table top (`y` 11 of its decor entry) and covers the table's own plate.
##
## params:
##   hoop     1 or 2: during a turn the tray carries a HEAP (2 big, 1 small)
##            with no single cookie to count — the large view `SnoeperPlaat`
##            shows the real number; a countable dozen here told another story
##            (12, then 5: "7 gone", review 2026-12-13);
##   koekjes  without `hoop`: how many cookies lie on it (0 … 12), for the tray
##            outside a turn;
##   kruimels true: crumbs on the free part of the tray.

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
	var hoop := int(p.get("hoop", 0))
	if hoop > 0:
		_hoop(v, hoop, bool(p.get("kruimels", false)))
		return v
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

## A heap of cookies lying over each other: stepped layers, the colours mixed
## so no single cookie stands out to be counted.  `grootte` 2 covers most of the
## tray, 1 is a small heap in the back corner; crumbs on the rest.
static func _hoop(v: Array, grootte: int, kruimels: bool) -> void:
	var lagen: Array = [[-5, 5, -3, 3], [-4, 4, -2, 2], [-2, 2, -1, 1]] if grootte >= 2 \
		else [[-5, -1, -3, 0], [-4, -2, -2, -1]]
	for y in lagen.size():
		var l: Array = lagen[y]
		for x in range(int(l[0]), int(l[1]) + 1):
			for z in range(int(l[2]), int(l[3]) + 1):
				var kl := KOEK_D if posmod(x * 2 + z * 3 + y, 5) == 0 else KOEK
				ArtVorm.bx(v, x, 1 + y, z, 1, 1, 1, kl)
	if not kruimels:
		return
	var onder: Array = lagen[0]
	for k in [Vector2i(6, -4), Vector2i(4, 4), Vector2i(-6, 4), Vector2i(2, 3), Vector2i(5, 1),
			Vector2i(-3, 3), Vector2i(1, -4), Vector2i(6, 2)]:
		if k.x >= int(onder[0]) and k.x <= int(onder[1]) and k.y >= int(onder[2]) and k.y <= int(onder[3]):
			continue
		ArtVorm.bx(v, k.x, 1, k.y, 1, 1, 1, KRUIMEL)
