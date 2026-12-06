class_name HekjesPlan
extends Control
## The new strawberry bed LARGE and seen from above, while Hekjes om de
## aardbeien runs — the way Koekjes bakken brings its table forward
## (`KoekjesBord`).  In the kas the bed is voxel decor: a tile there is three
## voxels, and on a phone held upright it is a speck nobody can count.  This
## draws the same bed flat as a garden plan: the tiles in their wooden frame
## (groep 4), or the straw over them with the two sides as numbers (groep 5),
## the fence pieces that stand — in the same order as in the world
## (`HekjesBeurt.zijde`) — and the plants.  The same params as the voxel bed,
## so the plan can never show another bed.
##
## Not a button: a tap goes through it.  `Hits` puts it down and clears it like
## every element of the game (`kind: "eigen"`); its size it asks the game at
## every placement (`meet`), so it never comes under the maths bar.

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_HOUT := Color("#E2C094")       ## ArtDecor.HOUT_L, the slats
const KL_HOUT_D := Color("#B98F62")     ## ArtDecor.HOUT_D, the rim
const KL_AARDE := Color("#8C6A4E")      ## ArtDecorKas.AARDE
const KL_AARDE_D := Color("#77583F")    ## ArtDecorKas.AARDE_D
const KL_STRO := Color("#EBD27E")
const KL_STRO_D := Color("#D2B054")
const KL_STRO_L := Color("#F7E7B0")
const KL_HEK := Color("#FFFFFF")
const KL_HEK_D := Color("#8F7C66")
const KL_BLAD := Color("#86B86F")
const KL_BLAD_L := Color("#A8D08D")
const KL_AARDBEI := Color("#E4574B")
const KL_INKT := Color("#4A3B33")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)

## In cells (one tile = one cell):
const PAD := 0.6           ## the paper round the bed
const MAAT := 0.9          ## room for a side's number (groep 5)

var p: Dictionary = {}
## What the size is: `func() -> Vector2`, from the game.
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "HekjesPlan"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

## How large `Hits` must put it down (`hits.gd:_maat_van`); it lets go of the
## size `Hits` pinned first, as `KoekjesBord` does.
func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this (`spel.gd:plan_params`).
func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## The size of the plan in cells for these params.
static func cellen(q: Dictionary) -> Vector2:
	var a := maxi(1, int(q.get("a", 1)))
	var b := maxi(1, int(q.get("b", 1)))
	var c := Vector2(float(a) + 2.0 * PAD, float(b) + 2.0 * PAD)
	if bool(q.get("maten", false)):
		c += Vector2(MAAT, MAAT)
	return c

## The size that goes with cells of `cel` pixels.
static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

func _cel() -> float:
	var c := cellen(p)
	return minf(size.x / c.x, size.y / c.y)

## Where the tiles lie on the plan, in pixels.
func bak_vak() -> Rect2:
	var cel := _cel()
	var a := maxi(1, int(p.get("a", 1)))
	var b := maxi(1, int(p.get("b", 1)))
	var heel := cellen(p) * cel
	var o := (size - heel) * 0.5
	var rand := PAD + (MAAT if bool(p.get("maten", false)) else 0.0)
	return Rect2(o + Vector2(rand, rand) * cel, Vector2(float(a), float(b)) * cel)

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var cel := _cel()
	var a := maxi(1, int(p.get("a", 1)))
	var b := maxi(1, int(p.get("b", 1)))
	var heel := Rect2(Vector2.ZERO, size)
	# a soft shadow and the paper of the plan
	draw_style_box(_vlak(KL_SCHADUW, cel * 0.45), heel.grow_individual(0, 0, 0, cel * 0.1))
	draw_style_box(_vlak(KL_PAPIER_D, cel * 0.4), heel)
	draw_style_box(_vlak(KL_PAPIER, cel * 0.35), heel.grow_individual(0, 0, 0, -cel * 0.1))
	var bak := bak_vak()
	draw_rect(bak.grow(cel * 0.14), KL_HOUT_D)
	if bool(p.get("stro", false)):
		_teken_stro(bak, cel)
	else:
		_teken_tegels(bak, cel, a, b)
	for t in clampi(int(p.get("plant", 0)), 0, a * b):
		var tp := HekjesBeurt.tegel(t, b)
		_teken_plant(bak.position + (Vector2(tp) + Vector2(0.5, 0.5)) * cel, cel)
	_teken_hek(bak, cel, a, b, clampi(int(p.get("hek", 0)), 0, HekjesBeurt.omtrek(a, b)))
	if bool(p.get("maten", false)):
		var f := _lettertype()
		var hoog := maxf(12.0, cel * 0.7)
		_tekst(f, str(a), Rect2(Vector2(bak.position.x, bak.position.y - MAAT * cel - cel * 0.15),
			Vector2(bak.size.x, MAAT * cel)), hoog)
		_tekst(f, str(b), Rect2(Vector2(bak.position.x - MAAT * cel - cel * 0.15, bak.position.y),
			Vector2(MAAT * cel, bak.size.y)), hoog)

## The tiles: soil squares in two shades, a wooden slat between every two.
func _teken_tegels(bak: Rect2, cel: float, a: int, b: int) -> void:
	draw_rect(bak, KL_HOUT)
	var gat := maxf(1.5, cel * 0.07)
	for u in a:
		for v in b:
			var r := Rect2(bak.position + Vector2(u, v) * cel, Vector2(cel, cel)).grow(-gat)
			draw_rect(r, KL_AARDE if (u + v) % 2 == 0 else KL_AARDE_D)

## Straw over the whole bed: no tile to see, only short stalks.
func _teken_stro(bak: Rect2, cel: float) -> void:
	draw_rect(bak, KL_STRO)
	var rnd := Sommen.Lcg31.new(7919)
	var n := int(bak.size.x * bak.size.y / maxf(1.0, cel * cel) * 9.0)
	var lang := cel * 0.32
	var dik := maxf(1.0, cel * 0.05)
	for i in n:
		var m := bak.position + Vector2(rnd.volgende() * bak.size.x, rnd.volgende() * bak.size.y)
		var hoek := rnd.volgende() * PI
		var d := Vector2(cos(hoek), sin(hoek)) * lang * 0.5
		var van := (m - d).clamp(bak.position, bak.end)
		var tot := (m + d).clamp(bak.position, bak.end)
		draw_line(van, tot, KL_STRO_D if i % 3 == 0 else KL_STRO_L, dik, true)

## One strawberry plant seen from above: three leaves and a red berry.
func _teken_plant(m: Vector2, cel: float) -> void:
	var r := cel * 0.2
	for h in [0.0, TAU / 3.0, 2.0 * TAU / 3.0]:
		draw_circle(m + Vector2(cos(h - PI * 0.5), sin(h - PI * 0.5)) * r, r * 0.95, KL_BLAD)
	draw_circle(m, r * 0.7, KL_BLAD_L)
	draw_circle(m + Vector2(r * 0.55, r * 0.6), r * 0.62, KL_AARDBEI)

## The fence pieces that stand: a white bar along the tile side with a dark
## edge, and a round post on both ends.
func _teken_hek(bak: Rect2, cel: float, a: int, b: int, n: int) -> void:
	var dik := maxf(3.0, cel * 0.16)
	var paal := maxf(2.5, cel * 0.13)
	var palen: Array[Vector2] = []
	for k in n:
		var z := HekjesBeurt.zijde(k, a, b)
		var van := bak.position + Vector2(z[0]) * cel
		var tot := bak.position + Vector2(z[1]) * cel
		draw_line(van, tot, KL_HEK_D, dik + 2.5, true)
		draw_line(van, tot, KL_HEK, dik, true)
		for q in [van, tot]:
			if not palen.has(q):
				palen.append(q)
	for q in palen:
		draw_circle(q, paal + 1.2, KL_HEK_D)
		draw_circle(q, paal, KL_HEK)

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
