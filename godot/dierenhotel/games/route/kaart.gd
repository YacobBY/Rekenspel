class_name RouteKaart
extends Control
## The route mat LARGE and seen from above while De bezorgroute runs (the way
## `HekjesPlan` brings its bed forward): the 13 × 9 tiles, the start, the cart,
## the four marks (⭐ 🌸 🎈 🍉 drawn as shapes in the colours of the voxel
## flags) and under the mat the ARROW CARDS — drawn arrows with the number of
## steps (no glyph: ➡ is not in the bundled fonts).  Groep 4 sees the piece
## written out k times; groep 5 one loop card "k ×" round the piece.  After the
## right answer to the steps question the trail lights up with 1, 2, 3 …
##
## Not a button: a tap goes through it.  `Hits` puts it down (`kind: "eigen"`);
## its size it asks the game at every placement (`meet`).

const KL_PAPIER := Color("#FFF7EC")
const KL_PAPIER_D := Color("#E8DCCB")
const KL_HOUT_D := Color("#B98F62")
const KL_MAT := Color("#CFE3C4")
const KL_MAT_D := Color("#B6D2A9")
const KL_START := Color("#F3B8A6")
const KL_SPOOR := Color("#FFE9A0")
const KL_KAR := Color("#E4574B")
const KL_KAR_D := Color("#B9433A")
const KL_WIT := Color("#FFFFFF")
const KL_INKT := Color("#4A3B33")
const KL_PIJL := Color("#3D7CC9")
const KL_LICHT := Color("#FFD86B")
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)
const KL_MERK := [Color("#F7C948"), Color("#F29CC0"), Color("#E4574B"), Color("#7CBF6A")]

## In cells (one tile = one cell):
const PAD := 0.5
const KAART_B := 1.45      ## one arrow card
const KAART_H := 1.9
const LUS_B := 1.7         ## the "k ×" of the loop card

## An upright phone (`Ui.staand`) shows the view in two pieces, each its own
## `RouteKaart` (`p.deel`): the mat over the whole width (MAT) and the arrow
## cards under it, beside the courier (KAARTEN) — there an arrow and its number
## stand beside each other, big, in rows of at most KOLOMMEN.
const MAT := "mat"
const KAARTEN := "kaarten"
const MAT_PAD := 0.28
const KOLOMMEN := 4
const LOS_B := 3.0         ## one card of KAARTEN, in cells of that piece
const LOS_H := 2.0
const LOS_LUS := 2.4       ## ... and the "k ×" of the loop
const LOS_PAD := 0.3

var p: Dictionary = {}
var meet: Callable = Callable()
var _font: Font = null

func _init() -> void:
	name = "RouteKaart"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

## The width of the row of arrow cards, in cells.
static func rij_breed(q: Dictionary) -> float:
	var n := (q.get("kaarten", []) as Array).size()
	var b := float(n) * KAART_B
	if bool(q.get("lus", false)):
		b += LUS_B + 0.4
	return b

## The size of the whole view in cells.
static func cellen(q: Dictionary) -> Vector2:
	match str(q.get("deel", "")):
		MAT:
			return Vector2(float(RouteBeurt.BREED), float(RouteBeurt.HOOG)) \
				+ 2.0 * Vector2(MAT_PAD, MAT_PAD)
		KAARTEN:
			var r := rooster(q)
			var lus := LOS_LUS if bool(q.get("lus", false)) else 0.0
			return Vector2(float(r.x) * LOS_B + lus, float(r.y) * LOS_H) + 2.0 * Vector2(LOS_PAD, LOS_PAD)
	var w := maxf(float(RouteBeurt.BREED), rij_breed(q)) + 2.0 * PAD
	return Vector2(w, float(RouteBeurt.HOOG) + 2.0 * PAD + KAART_H + 0.3)

## Columns and rows of the arrow cards in the piece KAARTEN.
static func rooster(q: Dictionary) -> Vector2i:
	var n := maxi(1, (q.get("kaarten", []) as Array).size())
	if n <= KOLOMMEN:
		return Vector2i(n, 1)
	return Vector2i(ceili(n / 2.0), 2)

static func maat_bij(cel: float, q: Dictionary) -> Vector2:
	return (cellen(q) * cel).floor()

func _cel() -> float:
	var c := cellen(p)
	return minf(size.x / c.x, size.y / c.y)

## Where the tiles lie, in pixels.
func mat_vak() -> Rect2:
	var cel := _cel()
	var heel := cellen(p) * cel
	var o := (size - heel) * 0.5
	var b := float(RouteBeurt.BREED) * cel
	var x := o.x + (heel.x - b) * 0.5
	var rand := MAT_PAD if str(p.get("deel", "")) == MAT else PAD
	return Rect2(Vector2(x, o.y + rand * cel), Vector2(b, float(RouteBeurt.HOOG) * cel))

## Where card `i` of the row lies, in pixels (the loop's "k ×" is card -1).
func kaart_vak(i: int) -> Rect2:
	var cel := _cel()
	var heel := cellen(p) * cel
	var o := (size - heel) * 0.5
	if str(p.get("deel", "")) == KAARTEN:
		o += Vector2(LOS_PAD, LOS_PAD) * cel
		if bool(p.get("lus", false)):
			if i < 0:
				return Rect2(o, Vector2(LOS_LUS, LOS_H) * cel)
			o.x += LOS_LUS * cel
		var kol := rooster(p).x
		@warning_ignore("integer_division")
		return Rect2(o + Vector2(float(maxi(i, 0) % kol) * LOS_B, float(maxi(i, 0) / kol) * LOS_H) * cel,
			Vector2(LOS_B, LOS_H) * cel)
	var rij := rij_breed(p) * cel
	var x := o.x + (heel.x - rij) * 0.5
	var y := mat_vak().end.y + (PAD + 0.3) * cel
	if bool(p.get("lus", false)):
		if i < 0:
			return Rect2(Vector2(x, y), Vector2(LUS_B * cel, KAART_H * cel))
		x += (LUS_B + 0.4) * cel
	return Rect2(Vector2(x + float(maxi(i, 0)) * KAART_B * cel, y),
		Vector2(KAART_B * cel, KAART_H * cel))

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	var cel := _cel()
	var heel := Rect2(Vector2.ZERO, size)
	draw_style_box(_vlak(KL_SCHADUW, cel * 0.45), heel.grow_individual(0, 0, 0, cel * 0.1))
	draw_style_box(_vlak(KL_PAPIER_D, cel * 0.4), heel)
	draw_style_box(_vlak(KL_PAPIER, cel * 0.35), heel.grow_individual(0, 0, 0, -cel * 0.1))
	var deel := str(p.get("deel", ""))
	if deel != KAARTEN:
		_teken_mat(cel)
	if deel != MAT:
		_teken_kaarten(cel, deel == KAARTEN)

func _teken_mat(cel: float) -> void:
	var mat := mat_vak()
	draw_rect(mat.grow(cel * 0.16), KL_HOUT_D)
	var pad: Array = p.get("pad", [])
	var spoor := clampi(int(p.get("spoor", 0)), 0, pad.size())
	var licht := {}
	for i in spoor:
		licht[_tegel(pad[i])] = i + 1
	var start := _tegel(p.get("start", [0, 0]))
	var gat := maxf(1.0, cel * 0.05)
	for u in RouteBeurt.BREED:
		for v in RouteBeurt.HOOG:
			var t := Vector2i(u, v)
			var kl := KL_MAT if (u + v) % 2 == 0 else KL_MAT_D
			if licht.has(t):
				kl = KL_SPOOR
			elif t == start:
				kl = KL_START
			draw_rect(Rect2(mat.position + Vector2(u, v) * cel, Vector2(cel, cel)).grow(-gat), kl)
	var f := _lettertype()
	# the counted trail: the number of the step on its tile
	for t in licht:
		var r := Rect2(mat.position + Vector2(t) * cel, Vector2(cel, cel))
		_tekst(f, str(licht[t]), r, cel * 0.5)
	# the marks
	var merken: Array = p.get("merken", [])
	for i in mini(merken.size(), 4):
		var m := mat.position + (Vector2(_tegel(merken[i])) + Vector2(0.5, 0.5)) * cel
		_teken_merk(i, m, cel)
	# the cart (may stand between two tiles while it drives)
	var kar: Array = p.get("kar", [start.x, start.y])
	var km := mat.position + (Vector2(float(kar[0]), float(kar[1])) + Vector2(0.5, 0.5)) * cel
	_teken_kar(km, cel)

## The arrow cards; `los`: the piece KAARTEN, arrow and number beside each other.
func _teken_kaarten(cel: float, los: bool) -> void:
	var f := _lettertype()
	var kaarten: Array = p.get("kaarten", [])
	var lit := int(p.get("licht", -1))
	if bool(p.get("lus", false)) and not kaarten.is_empty():
		var a := kaart_vak(-1)
		var z := kaart_vak(kaarten.size() - 1)
		var haak := Rect2(Vector2(a.end.x + cel * 0.1, a.position.y - cel * 0.12),
			Vector2(z.end.x - a.end.x, a.size.y + cel * 0.24))
		draw_style_box(_rand(KL_PIJL, cel * 0.3, maxf(2.0, cel * 0.08)), haak)
		_tekst(f, "%d ×" % int(p.get("k", 1)), a, cel * (1.2 if los else 0.8))
	for i in kaarten.size():
		var r := kaart_vak(i).grow(-cel * 0.08)
		var aan := i == lit
		draw_style_box(_vlak(KL_LICHT if aan else KL_WIT, cel * 0.18), r)
		draw_style_box(_rand(KL_INKT, cel * 0.18, maxf(1.0, cel * 0.04)), r)
		var s: Dictionary = kaarten[i]
		if los:
			_teken_pijl(str(s.get("r", "rechts")), r.position + r.size * Vector2(0.32, 0.5), cel * 0.62)
			_tekst(f, str(int(s.get("n", 1))), Rect2(r.position + Vector2(r.size.x * 0.56, 0.0),
				Vector2(r.size.x * 0.4, r.size.y)), cel * 1.3)
			continue
		var boven := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.55))
		_teken_pijl(str(s.get("r", "rechts")), boven.get_center(), cel * 0.42)
		var onder := Rect2(r.position + Vector2(0, r.size.y * 0.5), Vector2(r.size.x, r.size.y * 0.5))
		_tekst(f, str(int(s.get("n", 1))), onder, cel * 0.62)

## A thick arrow pointing in `richting`, centred on `m`, half-length `l`.
func _teken_pijl(richting: String, m: Vector2, l: float) -> void:
	var d := Vector2(RouteBeurt.RICHTING.get(richting, Vector2i(1, 0)))
	var n := Vector2(-d.y, d.x)
	var dik := l * 0.32
	var punt := m + d * l
	var hals := m + d * (l * 0.1)
	var staart := m - d * l
	draw_colored_polygon(PackedVector2Array([staart + n * dik, hals + n * dik,
		hals - n * dik, staart - n * dik]), KL_PIJL)
	draw_colored_polygon(PackedVector2Array([hals + n * dik * 2.2, punt,
		hals - n * dik * 2.2]), KL_PIJL)

func _teken_kar(m: Vector2, cel: float) -> void:
	var b := Rect2(m - Vector2(cel * 0.4, cel * 0.32), Vector2(cel * 0.8, cel * 0.6))
	draw_circle(m + Vector2(-cel * 0.22, cel * 0.3), cel * 0.12, KL_INKT)
	draw_circle(m + Vector2(cel * 0.22, cel * 0.3), cel * 0.12, KL_INKT)
	draw_style_box(_vlak(KL_KAR_D, cel * 0.1), b.grow(cel * 0.04))
	draw_style_box(_vlak(KL_KAR, cel * 0.1), b)
	var brief := Rect2(m - Vector2(cel * 0.2, cel * 0.14), Vector2(cel * 0.4, cel * 0.26))
	draw_rect(brief, KL_WIT)
	draw_line(brief.position, brief.get_center(), KL_KAR_D, maxf(1.0, cel * 0.04))
	draw_line(Vector2(brief.end.x, brief.position.y), brief.get_center(), KL_KAR_D, maxf(1.0, cel * 0.04))

## Mark `i` as a shape: 0 a star, 1 a flower, 2 a balloon, 3 a melon slice.
func _teken_merk(i: int, m: Vector2, cel: float) -> void:
	var r := cel * 0.36
	var kl: Color = KL_MERK[i]
	match i:
		0:
			var pts := PackedVector2Array()
			for j in 10:
				var h := -PI * 0.5 + TAU * float(j) / 10.0
				pts.append(m + Vector2(cos(h), sin(h)) * (r if j % 2 == 0 else r * 0.45))
			draw_colored_polygon(pts, kl)
		1:
			for j in 5:
				var h := -PI * 0.5 + TAU * float(j) / 5.0
				draw_circle(m + Vector2(cos(h), sin(h)) * r * 0.55, r * 0.42, kl)
			draw_circle(m, r * 0.3, KL_MERK[0])
		2:
			draw_line(m + Vector2(0, r * 0.3), m + Vector2(r * 0.1, r * 1.05), KL_INKT, maxf(1.0, cel * 0.04))
			draw_circle(m - Vector2(0, r * 0.15), r * 0.62, kl)
			draw_circle(m - Vector2(r * 0.22, r * 0.38), r * 0.14, KL_WIT)
		_:
			draw_circle(m, r * 0.8, kl)
			draw_circle(m, r * 0.62, Color("#E86A5C"))
			for j in 3:
				draw_circle(m + Vector2(-r * 0.3 + r * 0.3 * float(j), 0), r * 0.07, KL_INKT)

static func _tegel(t) -> Vector2i:
	if t is Vector2i:
		return t
	if t is Array and (t as Array).size() >= 2:
		return Vector2i(int(t[0]), int(t[1]))
	return Vector2i.ZERO

func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _tekst(f: Font, t: String, r: Rect2, hoog: float, kl := KL_INKT) -> void:
	if f == null:
		return
	var maat := maxi(9, int(hoog))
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

func _rand(kl: Color, hoek: float, dik: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = kl
	s.set_border_width_all(int(maxf(1.0, dik)))
	s.set_corner_radius_all(int(hoek))
	s.anti_aliasing = true
	return s
