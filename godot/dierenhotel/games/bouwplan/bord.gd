class_name BouwplanBord
extends Control
## The building plan LARGE, while Het bouwplan runs — the way Hekjes brings its
## bed forward (`HekjesPlan`).  In the speelzaal the drawing is a voxel sheet
## on a stand; on a phone its numbers are specks.  This draws the plan flat:
##   rij  (groep 3/4) a row of tiles seen from above, a height number on each —
##        the tile whose tower is growing lights up while the castle grows;
##   blok (groep 5)  the closed block drawn at a slant, its three sizes on its
##        edges (b along the front, h up the side, a along the top): the inner
##        cubes are out of sight, as in the world.
## Not a button: a tap goes through it.  Its size it asks the game at every
## placement (`meet`), so it never comes under the maths bar.

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_TEGEL := Color("#DDEBF7")
const KL_TEGEL_D := Color("#9DB9D6")
const KL_LICHT := Color("#FFE58A")
const KL_INKT := Color("#4A3B33")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)
const KL_VOOR := Color("#F2C14E")
const KL_BOVEN := Color("#F7DB8C")
const KL_ZIJ := Color("#D9A632")
const KL_LIJN := Color(0.29, 0.231, 0.2, 0.35)

## In cells (one tile or one cube = one cell):
const PAD := 0.5
const MAAT := 0.8          ## room for a size number (blok)
const DIEP := 0.4          ## how far one row of depth slants back (blok)
## An upright phone (`toren` / `lagen` in the params, `spel.gd:bord_params`): the
## castle in the room is a few millimetres there, so after the right answer it
## grows on the plan as well — a stack of bricks on every tile, or the block
## filling layer by layer.
const TOREN_H := 0.42      ## one brick of a tower
const TOREN_LUCHT := 0.2   ## air over the highest one
const KL_LEEG := Color("#F6EBD3")      ## a layer of the block that is not built yet
const KL_LEEG_ZIJ := Color("#E9DBBD")

var p: Dictionary = {}
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "BouwplanBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this (`spel.gd:bord_params`).
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## The size of the plan in cells for these params.
static func cellen(q: Dictionary) -> Vector2:
	if str(q.get("soort", "rij")) == "blok":
		var a := float(maxi(1, int(q.get("a", 1))))
		var b := float(maxi(1, int(q.get("b", 1))))
		var h := float(maxi(1, int(q.get("h", 1))))
		return Vector2(b + a * DIEP + 2.0 * PAD + 2.0 * MAAT, h + a * DIEP + 2.0 * PAD + 2.0 * MAAT)
	var n := float(maxi(1, (q.get("hoogtes", []) as Array).size()))
	return Vector2(n + 2.0 * PAD, 1.0 + 2.0 * PAD + toren_cellen(q))

## The room for the towers over the tiles, in cells (0 while none grows).
static func toren_cellen(q: Dictionary) -> float:
	if not bool(q.get("toren", false)) or str(q.get("soort", "rij")) == "blok":
		return 0.0
	var hoogste := 0
	for h in q.get("hoogtes", []):
		hoogste = maxi(hoogste, int(h))
	return float(hoogste) * TOREN_H + TOREN_LUCHT

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

func _cel() -> float:
	var c := cellen(p)
	return minf(size.x / c.x, size.y / c.y)

## Where tile `i` of a row plan lies, in pixels.
func tegel_vak(i: int) -> Rect2:
	var cel := _cel()
	var heel := cellen(p) * cel
	var o := (size - heel) * 0.5
	return Rect2(o + Vector2(PAD + float(i), PAD + toren_cellen(p)) * cel, Vector2(cel, cel))

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var cel := _cel()
	var heel := Rect2(Vector2.ZERO, size)
	draw_style_box(_vlak(KL_SCHADUW, cel * 0.35), heel.grow_individual(0, 0, 0, cel * 0.08))
	draw_style_box(_vlak(KL_PAPIER_D, cel * 0.3), heel)
	draw_style_box(_vlak(KL_PAPIER, cel * 0.26), heel.grow_individual(0, 0, 0, -cel * 0.08))
	if str(p.get("soort", "rij")) == "blok":
		_teken_blok(cel)
	else:
		_teken_rij(cel)

func _teken_rij(cel: float) -> void:
	var f := _lettertype()
	var hoogtes: Array = p.get("hoogtes", [])
	var licht := int(p.get("licht", -1))
	for i in hoogtes.size():
		var r := tegel_vak(i)
		var binnen := r.grow(-maxf(1.0, cel * 0.05))
		draw_rect(binnen, KL_LICHT if i == licht else KL_TEGEL)
		draw_rect(binnen, KL_TEGEL_D, false, maxf(1.0, cel * 0.05))
		_tekst(f, str(int(hoogtes[i])), binnen, cel * 0.62)
	if bool(p.get("toren", false)):
		_teken_torens(cel, hoogtes, int(p.get("gebouwd", 0)))

## The bricks that stand, tower by tower from the left (`BouwplanBeurt.blokjes`).
func _teken_torens(cel: float, hoogtes: Array, gebouwd: int) -> void:
	var over := gebouwd
	for i in hoogtes.size():
		var r := tegel_vak(i)
		for laag in mini(over, int(hoogtes[i])):
			var steen := Rect2(r.position.x + cel * 0.1, r.position.y - float(laag + 1) * cel * TOREN_H,
				cel * 0.8, cel * TOREN_H)
			draw_rect(steen, KL_VOOR if laag % 2 == 0 else KL_ZIJ)
			draw_rect(Rect2(steen.position, Vector2(steen.size.x, steen.size.y * 0.3)), KL_BOVEN)
			draw_rect(steen, KL_LIJN, false, maxf(1.0, cel * 0.04))
		over -= mini(over, int(hoogtes[i]))

## The closed block at a slant: the front face b × h, the top a deep, the side.
func _teken_blok(cel: float) -> void:
	var f := _lettertype()
	var a := maxi(1, int(p.get("a", 1)))
	var b := maxi(1, int(p.get("b", 1)))
	var h := maxi(1, int(p.get("h", 1)))
	var heel := cellen(p) * cel
	var o := (size - heel) * 0.5 + Vector2(PAD + MAAT, PAD + MAAT) * cel
	var schuin := Vector2(DIEP, -DIEP) * cel     # one row back: right and up
	var terug := schuin * float(a)
	# the front face starts under the slant of the top
	var voor := Rect2(o + Vector2(0.0, -terug.y), Vector2(float(b), float(h)) * cel)
	var lijn := maxf(1.0, cel * 0.05)
	# the top face
	var tl := voor.position
	var tr := voor.position + Vector2(voor.size.x, 0.0)
	# `lagen` (an upright phone, while it is built): so many layers stand
	var vol := clampi(int(p.get("lagen", h)), 0, h)
	draw_colored_polygon(PackedVector2Array([tl, tr, tr + terug, tl + terug]),
		KL_BOVEN if vol >= h else KL_LEEG)
	# the side face
	var br := voor.end
	draw_colored_polygon(PackedVector2Array([tr, tr + terug, br + terug, br]),
		KL_ZIJ if vol >= h else KL_LEEG_ZIJ)
	draw_rect(voor, KL_VOOR if vol >= h else KL_LEEG)
	if vol > 0 and vol < h:
		var hoog_v := float(vol) * cel
		draw_rect(Rect2(voor.position.x, voor.end.y - hoog_v, voor.size.x, hoog_v), KL_VOOR)
		var sr := Vector2(tr.x, voor.end.y - hoog_v)
		draw_colored_polygon(PackedVector2Array([sr, sr + terug, br + terug, br]), KL_ZIJ)
	# the cube lines: front grid, top rows, side layers
	for i in range(0, b + 1):
		var x := voor.position.x + float(i) * cel
		draw_line(Vector2(x, voor.position.y), Vector2(x, voor.end.y), KL_LIJN, lijn)
		draw_line(Vector2(x, voor.position.y), Vector2(x, voor.position.y) + terug, KL_LIJN, lijn)
	for j in range(0, h + 1):
		var y := voor.position.y + float(j) * cel
		draw_line(Vector2(voor.position.x, y), Vector2(voor.end.x, y), KL_LIJN, lijn)
		draw_line(Vector2(voor.end.x, y), Vector2(voor.end.x, y) + terug, KL_LIJN, lijn)
	for k in range(0, a + 1):
		var s := schuin * float(k)
		draw_line(tl + s, tr + s, KL_LIJN, lijn)
		draw_line(tr + s, br + s, KL_LIJN, lijn)
	# the three sizes: b under the front, h left of it, a along the top slant
	var hoog := cel * 0.7
	_tekst(f, str(b), Rect2(Vector2(voor.position.x, voor.end.y + cel * 0.05),
		Vector2(voor.size.x, MAAT * cel)), hoog)
	_tekst(f, str(h), Rect2(Vector2(voor.position.x - MAAT * cel - cel * 0.05, voor.position.y),
		Vector2(MAAT * cel, voor.size.y)), hoog)
	var midden := tl + terug * 0.5 - Vector2(MAAT * cel * 0.5 + cel * 0.15, 0.0)
	_tekst(f, str(a), Rect2(midden - Vector2(MAAT * cel * 0.5, MAAT * cel * 0.5),
		Vector2(MAAT * cel, MAAT * cel)), hoog)

func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _tekst(f: Font, t: String, r: Rect2, hoog: float, kl := KL_INKT) -> void:
	if f == null:
		return
	var maat := maxi(10, int(hoog))
	var asc := f.get_ascent(maat)
	var desc := f.get_descent(maat)
	var y := r.position.y + (r.size.y + asc - desc) * 0.5
	draw_string(f, Vector2(r.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, maat, kl)

func _vlak(kl: Color, hoek: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = kl
	s.set_corner_radius_all(int(hoek))
	s.anti_aliasing = true
	return s
