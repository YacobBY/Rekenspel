class_name MozaiekBord
extends BordVlak
## Het mozaïek — the tall picture: a wall of 5 × 7 empty places between two
## pillars, a shell in its bottom-left corner with a gold frame round it, and at
## the foot the animal that lays the tiles, the crate with its number and a duck.
##
## THE ACT: the finger goes on the place that becomes the opposite corner of the
## rectangle; the frame runs along from the shell to the finger and is judged when
## it is let go (a tap on a place is the same thing).  Beside the wall is nothing.
##
## What the picture shows before the answer: the wall, the crate's number, how many
## stones are in a tile (groep 5) and the child's own frame.  Tiles, counts, the sum over the wall and the animal in the
## tiles come only with `film` (`spel.gd::feest`).
##
## The film is state-driven: `p.film` says HOW FAR it is (rows laid, turned round,
## squirting, away), this node remembers when each step came and moves in between
## by itself.  With reduced motion every step is simply there.

const W := MozaiekBeurt.BREED
const H := MozaiekBeurt.HOOG
const VLIEG := 0.30          ## seconds a tile is in the air
const NA_ELKAAR := 0.045     ## and the next one of its row this much later
const STEEN_X := 6           ## little stones of the picture across one tile

const DONKER := Color("#1E6672")
const DONKER_L := Color("#2C8089")
const KALK := Color("#FCF1E0")
const KALK_D := Color("#F3E2C9")
const LIJN := Color("#DEC4A2")
const ZUIL := Color("#FFF3E0")
const ZUIL_D := Color("#E6D0B4")
const KORAAL := Color("#F2856B")
const KORAAL_D := Color("#D9684F")
const GOUD := Color("#FFC233")
const GOUD_D := Color("#D9921E")
const INKT := Color("#4B3A36")
const VLOER := Color("#93D3C8")
const VLOER_D := Color("#7FC5BA")
const RIJ := [Color("#36B3B5"), Color("#64CDC2"), Color("#46B4DE"), Color("#7ED3E6"),
	Color("#3D9FD6"), Color("#5CC6AE"), Color("#54BCD8")]

var _tijd := 0.0
var _sinds := {}             ## step of the film -> the moment it came
var _rijen: Array[float] = []
var _dieren := {}            ## the painted animals of this moment: [MozaiekBeest, its texture]
var _fond: Fond = null       ## the still background, on a layer of its own
var _dier_bij := -1
var _teller := 0.0

const BEELDEN_S := 8.0       ## pictures a second of an animal in stones

## The wall of the bath house behind it all and its wet floor: drawn once, not at
## every step of the film.
class Fond extends Control:
	func _init() -> void:
		name = "Fond"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = true
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var v := Rect2(Vector2.ZERO, size)
		var vloer_y: float = (get_parent() as MozaiekBord).vloer(v)
		draw_rect(v, DONKER)
		var t := 38.0
		var y := 0.0
		var rij := 0
		while y < vloer_y:
			var x := -t * 0.5 * float(rij % 2)
			while x < v.size.x:
				draw_rect(Rect2(x + 1.0, y + 1.0, t - 2.0, t * 0.62 - 2.0),
					DONKER.lerp(DONKER_L, 0.25 + 0.55 * KamerBadhuis.ruis(x + 3.0, y + 1.0)))
				x += t
			y += t * 0.62
			rij += 1
		var grond := Rect2(0, vloer_y, v.size.x, v.size.y - vloer_y)
		draw_rect(grond, VLOER)
		var b := 26.0
		for i in int(v.size.x / b) + 2:
			for j in int(grond.size.y / 13.0) + 1:
				if (i + j) % 2 == 0:
					var r := Rect2(i * b - 8.0, vloer_y + j * 13.0, b, 13.0).intersection(grond)
					if r.has_area():
						draw_rect(r, VLOER_D)
		draw_rect(Rect2(0, vloer_y, v.size.x, 4.0), Color(0, 0.2, 0.25, 0.18))

func _init() -> void:
	super()
	_fond = Fond.new()
	add_child(_fond)

## Where the floor begins.
func vloer(v: Rect2) -> float:
	if str(p.get("fase", "")) == "af":
		return v.size.y * 0.70
	var m := maat(v)
	return float((m["muur"] as Rect2).end.y) if m["staand"] else v.size.y * 0.70

# ------------------------------------------------------------------- de maten

## Everything the picture is made of, from its size alone.
func maat(v: Rect2) -> Dictionary:
	var m := {}
	var b := v.size.x
	var h := v.size.y
	var staand := h > b * 0.8
	m["staand"] = staand
	if staand:
		var pil := 27.0
		# (a higher beam where it carries the sign: the sum hangs on it)
		var kop := clampf(h * 0.075, 32.0, 44.0) if per() <= 1 else clampf(h * 0.115, 48.0, 60.0)
		var voet := clampf(h * 0.215, 84.0, 126.0)
		var ch := floorf((h - kop - voet) / H)
		var cw := floorf(minf((b - 2.0 * pil) / W, ch * 1.36))
		ch = minf(ch, cw)
		pil = minf(34.0, (b - cw * W) * 0.5)
		var onder := kop + ch * H + maxf(0.0, (h - kop - voet - ch * H) * 0.35)
		m["muur"] = Rect2(floorf((b - cw * W) * 0.5), onder - ch * H, cw * W, ch * H)
		m["pil"] = pil
		m["voet"] = Rect2(0.0, onder, b, h - onder)
	else:
		var kop2 := clampf(h * 0.085, 30.0, 42.0)
		var sok := clampf(h * 0.035, 5.0, 18.0)
		if per() > 1:
			kop2 = maxf(kop2, minf(clampf(h * 0.12, 34.0, 60.0), h - sok - 28.0 * H))
		var ch2 := floorf((h - kop2 - sok) / H)
		var cw2 := floorf(clampf(ch2 * 1.2, 46.0, 92.0))
		var pil2 := clampf(ch2 * 0.62, 27.0, 40.0)
		var blok := cw2 * W + pil2 * 2.0
		var kant := clampf(b - blok - 24.0, 120.0, minf(380.0, h * 0.9))
		var x0 := floorf((b - blok - kant) * 0.5)
		m["muur"] = Rect2(x0 + pil2, kop2, cw2 * W, ch2 * H)
		m["pil"] = pil2
		m["voet"] = Rect2(x0 + blok + 8.0, h * 0.3, kant - 8.0, h * 0.7)
	m["cel"] = Vector2((m["muur"] as Rect2).size.x / W, (m["muur"] as Rect2).size.y / H)
	var f: Rect2 = m["voet"]
	if staand:
		m["dier"] = Vector2(f.position.x + f.size.x * 0.155, f.end.y - 5.0)
		m["dier_hoog"] = minf(f.size.y * 0.94, 112.0)
		m["krat"] = Vector2(f.position.x + f.size.x * 0.535, f.end.y - 4.0)
		m["krat_hoog"] = f.size.y * 0.80
		m["eend"] = Vector2(f.position.x + f.size.x * 0.88, f.end.y - 5.0)
		m["eend_breed"] = 70.0
	else:
		var hoog := minf(f.size.y * 0.42, f.size.x * 0.5)
		m["dier"] = Vector2(f.position.x + f.size.x * 0.25, f.end.y - 6.0)
		m["dier_hoog"] = hoog
		m["krat_hoog"] = minf(h * 0.34, f.size.x * 0.52)
		m["eend"] = Vector2(f.position.x + f.size.x * 0.80, f.end.y - 6.0)
		m["eend_breed"] = clampf(f.size.x * 0.32, 56.0, 100.0)
		# on a phone on its side the plate of the crate lay over the duck: further back then
		m["krat"] = Vector2(f.position.x + f.size.x * 0.60, h * 0.80)
		m["krat"].y -= maxf(0.0, krat_plaat(m, "2 × 10").end.y - eend_vak(m).position.y - 4.0)
	return m

## The plate with the number, on the front of the crate.
func krat_plaat(m: Dictionary, op: String) -> Rect2:
	var kr: Vector2 = m["krat"]
	var kh := float(m["krat_hoog"])
	var lm := krat_letter(m)
	var pb := maxf(tekst_breed(op, lm) + 26.0, lm * 1.9)
	return Rect2(kr.x - pb * 0.5, kr.y - kh * 0.30 - lm * 0.72, pb, lm * 1.36)

func krat_letter(m: Dictionary) -> float:
	return clampf(float(m["krat_hoog"]) * 0.42, 26.0, 46.0)

## The place (column from the left, row from the FLOOR, both from 0) on the glass.
func plek(m: Dictionary, x: int, y: int) -> Rect2:
	var c: Vector2 = m["cel"]
	var r: Rect2 = m["muur"]
	return Rect2(r.position.x + c.x * x, r.end.y - c.y * (y + 1), c.x, c.y)

# ------------------------------------------------------------------- de vinger

func _doelen(v: Rect2) -> Array:
	var uit: Array = []
	if str(p.get("fase", "")) != "vraag":
		return uit
	var m := maat(v)
	for y in H:
		for x in W:
			var vorm := "%dx%d" % [x + 1, y + 1]
			uit.append({"id": vorm, "waarde": vorm, "vak": plek(m, x, y)})
	uit.append({"id": "eend", "waarde": "eend", "vak": eend_vak(m)})
	return uit

func eend_vak(m: Dictionary) -> Rect2:
	var e: Vector2 = m["eend"]
	var b := float(m["eend_breed"])
	return Rect2(e.x - b * 0.5, e.y - b * 0.88, b, b * 0.86)

func _grepen(v: Rect2) -> Array:
	if str(p.get("fase", "")) != "vraag":
		return []
	return [{"id": "muur", "vak": maat(v)["muur"]}]

## The rectangle under the finger, or "weg" beside the wall (a little over its edge
## still counts: a finger is thick).
func _schuif(_id: String, punt: Vector2, _van_punt: Vector2):
	var m := maat(vak())
	var r: Rect2 = m["muur"]
	if not r.grow(16.0).has_point(punt):
		return "weg"
	var c: Vector2 = m["cel"]
	return "%dx%d" % [clampi(int(floor((punt.x - r.position.x) / c.x)), 0, W - 1) + 1,
		clampi(int(floor((r.end.y - punt.y) / c.y)), 0, H - 1) + 1]

# --------------------------------------------------------------- wat beweegt

func film() -> Dictionary:
	return p.get("film", {})

func stil() -> bool:
	return Ui.rust_modus()

func zet(params: Dictionary) -> void:
	if str(p.get("fase", "")) != str(params.get("fase", "")):
		_fond.queue_redraw()
	super(params)
	var f := film()
	for wat in ["beeld", "straal", "weg", "mis"]:
		var aan := str(p.get("mis", "")) != "" if wat == "mis" else bool(f.get(wat, false))
		if not aan:
			_sinds.erase(wat)
		elif not _sinds.has(wat):
			_sinds[wat] = _tijd
	var n := int(f.get("rijen", 0))
	if n < _rijen.size():
		_rijen.clear()
	while _rijen.size() < n:
		_rijen.append(_tijd)

## Seconds since step `wat` of the film came; −1 = not yet, large = done.
func _na(wat: String) -> float:
	if not _sinds.has(wat):
		return -1.0
	return 99.0 if stil() else _tijd - float(_sinds[wat])

func _process(delta: float) -> void:
	if stil() or not is_visible_in_tree():
		return
	_tijd += delta
	_teller += delta
	# the film at full speed, the breathing of the picture at fifteen a second
	if not film().is_empty() or _sinds.has("mis") or _teller > 0.066:
		_teller = 0.0
		queue_redraw()

static func _zacht(f: float) -> float:
	var q := clampf(f, 0.0, 1.0)
	return q * q * (3.0 - 2.0 * q)

## 0 → 1 with a little too much in the middle: something that lands.
static func _veer(f: float) -> float:
	var q := clampf(f, 0.0, 1.0)
	return 1.0 + 1.6 * pow(q - 1.0, 3.0) + 0.6 * pow(q - 1.0, 2.0)

# ------------------------------------------------------------------ het tekenen

func _teken(v: Rect2) -> void:
	if str(p.get("fase", "")) == "af":
		_teken_eind(v)
		return
	var m := maat(v)
	var weg := _na("weg")
	var f := _zacht(weg / 0.55) if weg >= 0.0 else 0.0
	if f < 1.0:
		draw_set_transform(Vector2(-f * v.size.x, 0.0))
		_muur(m, true)
	if f > 0.0:
		draw_set_transform(Vector2((1.0 - f) * v.size.x, 0.0))
		_muur(m, false)
	draw_set_transform(Vector2.ZERO)
	_voet(m)
	_vliegend(m)
	_water(m)

## The wall itself; `vol` = this turn's (the frame, the tiles), else a bare one.
func _muur(m: Dictionary, vol: bool) -> void:
	var r: Rect2 = m["muur"]
	var pil := float(m["pil"])
	var c: Vector2 = m["cel"]
	draw_rect(r.grow(3.0), LIJN.darkened(0.12))
	draw_rect(r, LIJN.lerp(KALK, 0.35))
	for y in H:
		for x in W:
			var q := plek(m, x, y)
			draw_rect(q.grow(-0.8), KALK if (x + y) % 2 == 0 else KALK.lerp(KALK_D, 0.45))
	_balk(m, vol)
	for kant in 2:
		var px := r.position.x - pil if kant == 0 else r.end.x
		draw_rect(Rect2(px + 1.5, r.position.y, pil - 3.0, r.size.y), ZUIL_D.darkened(0.10))
		for y in H:
			var s := Rect2(px + 1.5, r.end.y - c.y * (y + 1) + 0.8, pil - 3.0, c.y - 1.6)
			draw_rect(s, ZUIL)
			draw_rect(Rect2(s.end.x - s.size.x * 0.28, s.position.y, s.size.x * 0.28, s.size.y), ZUIL_D)
		draw_rect(Rect2(px, r.end.y - 2.0, pil, 7.0), KORAAL_D)
		draw_rect(Rect2(px, r.position.y - 7.0, pil, 8.0), KORAAL)
	if not vol:
		_schelp(plek(m, 0, 0))
		return
	var vorm := MozaiekBeurt.maten(str(film().get("vak", "")))
	if vorm.x > 0:
		_lijst(m, Vector2(vorm), GOUD, 0.16)
		_gelegd(m, vorm)
		_tellers(m, vorm)
		return
	_schelp(plek(m, 0, 0))
	_kader(m)

## The beam over the wall; after the answer the sum stands on it.  Where a tile is ten
## stones it says so, drawn and as a number, from the start.
func _balk(m: Dictionary, vol: bool) -> void:
	var r: Rect2 = m["muur"]
	var pil := float(m["pil"])
	var hoog := r.position.y - 6.0
	var b := Rect2(r.position.x - pil - 3.0, 3.0, r.size.x + 2.0 * pil + 6.0, maxf(8.0, hoog - 3.0))
	paneel(b, ZUIL, 6.0, ZUIL_D)
	var som := str(film().get("som", "")) if vol else ""
	if som == "" and per() > 1:
		var hoog_ := b.size.y - 7.0
		var letter_ := clampf(b.size.y * 0.62, 18.0, 27.0)
		var zin := "= %d stenen" % per()
		var breed := hoog_ * 1.35
		var x0 := b.get_center().x - (breed + 9.0 + tekst_breed(zin, letter_)) * 0.5
		_tegel(Rect2(x0, b.get_center().y - hoog_ * 0.5, breed, hoog_), RIJ[0])
		_voegen(Rect2(x0, b.get_center().y - hoog_ * 0.5, breed, hoog_))
		tekst(Vector2(x0 + breed + 9.0 + tekst_breed(zin, letter_) * 0.5, b.get_center().y), zin, letter_, INKT)
	elif som == "":
		var n := int(b.size.x / 24.0)
		for i in n:
			var x := b.position.x + (float(i) + 0.5) * b.size.x / n
			draw_arc(Vector2(x, b.get_center().y + 3.0), minf(7.0, b.size.y * 0.24), PI, TAU, 10, KORAAL if i % 2 == 0 else RIJ[1], 3.0)
	else:
		tekst(b.get_center(), som, clampf(b.size.y * 0.80, 18.0, 30.0), INKT)

## Stones in one tile: 1 = the tile is one piece.
func per() -> int:
	return int(p.get("per", 1))

## The ten stones of a tile: two rows of five.
func _voegen(q: Rect2, schaal := Vector2.ONE) -> void:
	if per() <= 1:
		return
	var r := q.grow(-1.6)
	r = Rect2(r.get_center() - r.size * schaal * 0.5, r.size * schaal)
	if r.size.x < 12.0:
		return
	var kl := Color(1.0, 1.0, 1.0, 0.75)
	var d := clampf(r.size.x * 0.035, 1.0, 2.0)
	for i in range(1, 5):
		draw_rect(Rect2(r.position.x + r.size.x * float(i) / 5.0 - d * 0.5, r.position.y, d, r.size.y), kl)
	draw_rect(Rect2(r.position.x, r.get_center().y - d * 0.5, r.size.x, d), kl)

func _schelp(q: Rect2) -> void:
	_tegel(q, KORAAL)
	_voegen(q)
	var c := q.get_center() + Vector2(0.0, q.size.y * 0.24)
	var r := minf(q.size.x, q.size.y) * 0.52
	var pt := PackedVector2Array()
	for j in 11:
		var h := PI + PI * float(j) / 10.0
		pt.append(c + Vector2(cos(h), sin(h)) * r * (1.0 if j % 2 == 0 else 0.93))
	pt.append(c + Vector2(r * 0.22, r * 0.26))
	pt.append(c + Vector2(-r * 0.22, r * 0.26))
	draw_colored_polygon(pt, Color("#FFF7EC"))
	for j in 5:
		var h2 := PI + PI * (float(j) + 1.0) / 6.0
		draw_line(c + Vector2(0, r * 0.1), c + Vector2(cos(h2), sin(h2)) * r * 0.86, Color("#F4B9A6"), 2.0)

## One glazed tile.
func _tegel(q: Rect2, kl: Color, schaal := Vector2.ONE) -> void:
	var r := q.grow(-1.6)
	r = Rect2(r.get_center() - r.size * schaal * 0.5, r.size * schaal)
	if r.size.x < 1.5 or r.size.y < 1.5:
		return
	draw_rect(r, kl.darkened(0.22))
	draw_rect(Rect2(r.position, r.size - Vector2(0.0, minf(3.0, r.size.y * 0.2))), kl)
	draw_rect(Rect2(r.position + r.size * Vector2(0.10, 0.12), r.size * Vector2(0.62, 0.13)), kl.lightened(0.38))

## The gold frame from the shell to the finger, and the knob it is pulled by.  Inside
## it is one plain surface: no tiles to count one by one.  Notches along its sides say
## how wide and how high it is, and that is the sum.
func _kader(m: Dictionary) -> void:
	var mis := str(p.get("mis", ""))
	var vorm := MozaiekBeurt.maten(mis if mis != "" else str(p.get("kader", "")))
	var los := vorm.x <= 0
	if los:
		vorm = Vector2i(1, 1)
	var tril := 0.0
	if mis != "":
		var t := _na("mis")
		tril = sin(t * 26.0) * 4.0 * maxf(0.0, 1.0 - t / 0.5) if t < 5.0 else 0.0
	if not los:
		_vulling(m, vorm, Color("#DCD3C4") if mis != "" else Color("#BFE6E2"), tril)
	# at rest it shows now and then what it can: a place wider and higher and back
	# (2 × 2 is never an answer)
	var rek := 0.0
	if los and mis == "" and not stil():
		var q0 := fmod(_tijd, 5.0) - 2.6
		rek = pow(sin(PI * q0 / 2.4), 2.0) if q0 > 0.0 else 0.0
	_lijst(m, Vector2(vorm) + Vector2(rek, rek), GOUD if mis == "" else Color("#C9B79C"), 0.0, tril)
	if mis != "":
		return
	var hoek := plek(m, vorm.x - 1, vorm.y - 1)
	var k := Vector2(hoek.end.x, hoek.position.y) + hoek.size * Vector2(rek, -rek)
	if los:
		# at rest: it breathes, and two arrows say where it wants to go
		var f := 0.5 + 0.5 * sin(_tijd * 3.2)
		_pijl(k + Vector2(24.0 + 7.0 * f, 0.0), Vector2.RIGHT)
		_pijl(k + Vector2(0.0, -24.0 - 7.0 * f), Vector2.UP)
		_knop(k, 13.0 + 1.6 * f)
	else:
		_knop(k, 13.0)

func _vulling(m: Dictionary, vorm: Vector2i, kl: Color, dx: float) -> void:
	var c: Vector2 = m["cel"]
	var r: Rect2 = m["muur"]
	var q := Rect2(r.position.x + dx, r.end.y - c.y * vorm.y, c.x * vorm.x, c.y * vorm.y)
	draw_rect(q, kl)
	var donker := kl.darkened(0.38)
	var l := minf(9.0, minf(c.x, c.y) * 0.2)
	for x in range(1, vorm.x):
		for y in [q.position.y + 2.0, q.end.y - 2.0 - l]:
			draw_rect(Rect2(q.position.x + c.x * x - 1.5, y, 3.0, l), donker)
	for y in range(1, vorm.y):
		for x in [q.position.x + 2.0, q.end.x - 2.0 - l]:
			draw_rect(Rect2(x, q.end.y - c.y * y - 1.5, l, 3.0), donker)
	var s := plek(m, 0, 0)
	s.position.x += dx
	_schelp(s)

func _lijst(m: Dictionary, vorm: Vector2, kl: Color, vul := 0.0, dx := 0.0) -> void:
	var c: Vector2 = m["cel"]
	var r: Rect2 = m["muur"]
	var q := Rect2(r.position.x + dx, r.end.y - c.y * vorm.y, c.x * vorm.x, c.y * vorm.y).grow(2.0)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(kl, vul)
	s.draw_center = vul > 0.0
	s.set_corner_radius_all(7)
	s.set_border_width_all(6)
	s.border_color = Color(kl.darkened(0.3), 0.9)
	draw_style_box(s, Rect2(q.position + Vector2(0, 1.5), q.size))
	s.set_border_width_all(4)
	s.border_color = kl
	draw_style_box(s, q)

func _knop(k: Vector2, r: float) -> void:
	draw_circle(k + Vector2(0, 2.0), r, GOUD_D)
	draw_circle(k, r, Color.WHITE)
	draw_circle(k, r - 2.5, KORAAL)
	var a := (r - 6.0)
	draw_line(k + Vector2(-a, a) * 0.62, k + Vector2(a, -a) * 0.62, Color.WHITE, 3.0)
	draw_colored_polygon(PackedVector2Array([k + Vector2(a, -a) * 0.95, k + Vector2(a * 0.95, a * 0.05), k + Vector2(-a * 0.05, -a * 0.95)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([k + Vector2(-a, a) * 0.95, k + Vector2(-a * 0.95, -a * 0.05), k + Vector2(a * 0.05, a * 0.95)]), Color.WHITE)

func _pijl(k: Vector2, op: Vector2) -> void:
	var d := Vector2(-op.y, op.x)
	for q in [[9.0, KORAAL_D], [7.0, GOUD]]:
		draw_colored_polygon(PackedVector2Array([k + op * float(q[0]), k - op * float(q[0]) * 0.55 + d * float(q[0]) * 0.95,
			k - op * float(q[0]) * 0.55 - d * float(q[0]) * 0.95]), q[1])

# ------------------------------------------------------- na het goede antwoord

func _rij_klaar(y: int, breed: int) -> float:
	if y >= _rijen.size():
		return -1.0
	return 99.0 if stil() else _tijd - _rijen[y] - VLIEG - NA_ELKAAR * (breed - 1)

func _gelegd(m: Dictionary, vorm: Vector2i) -> void:
	var om := _na("beeld")
	var n := _steen(m)
	var beest: Array = []
	if om >= 0.0:
		beest = _beest(str(film().get("beest", "vis")), vorm, n, om, _na("straal") >= 0.0)
		if om > 0.06 * (vorm.x + vorm.y) + 0.34:
			# all of them round: one picture
			var c: Vector2 = m["cel"]
			var r: Rect2 = m["muur"]
			_mozaiek(Rect2(r.position.x, r.end.y - c.y * vorm.y, c.x * vorm.x, c.y * vorm.y), beest[1], vorm, n)
			return
	for y in vorm.y:
		for x in vorm.x:
			var q := plek(m, x, y)
			var f := (om - 0.06 * (x + y)) / 0.34 if om >= 0.0 else -1.0
			var plat := absf(cos(PI * clampf(f, 0.0, 1.0))) if f > 0.0 else 1.0
			if f > 0.5:
				var r2 := Rect2(q.get_center().x - q.size.x * plat * 0.5, q.position.y, q.size.x * plat, q.size.y)
				_mozaiek(r2, beest[1], Vector2i.ONE, n, Vector2i(x, vorm.y - 1 - y))
				continue
			if x + y == 0:
				if plat > 0.99:
					_schelp(q)
				else:
					_tegel(q, KORAAL, Vector2(plat, 1.0))
				continue
			if y >= _rijen.size():
				continue
			var t := 99.0 if stil() else _tijd - _rijen[y] - NA_ELKAAR * x - VLIEG
			if t < 0.0:
				continue
			var plof := 1.0 + 0.16 * maxf(0.0, 1.0 - t / 0.14)
			_tegel(q, RIJ[y % 7].lightened(0.07 * float(x % 2)), Vector2(plat, 1.0) * plof)
			_voegen(q, Vector2(plat, 1.0) * plof)

## Little stones in one tile: across, and down (five where a place is flat).
func _steen(m: Dictionary) -> Vector2i:
	var c: Vector2 = m["cel"]
	return Vector2i(STEEN_X, 5 if c.y / c.x < 0.92 else 6)

## `vorm` tiles of the animal's picture in `r`, from tile `van` (counted from the top
## left): the stones, the joints between them and the wider ones between the tiles.
func _mozaiek(r: Rect2, tex: Texture2D, vorm: Vector2i, n: Vector2i, van := Vector2i.ZERO) -> void:
	var px := Vector2(n * MozaiekBeest.PX)
	draw_texture_rect_region(tex, r, Rect2(Vector2(van) * px, Vector2(vorm) * px))
	var s := Vector2(r.size.x / (vorm.x * n.x), r.size.y / (vorm.y * n.y))
	var voeg := minf(1.0, s.x * 0.16)
	var kl := Color("#EADCC4")
	for i in vorm.x * n.x + 1:
		var d := voeg * (1.9 if i % n.x == 0 else 1.0)
		draw_rect(Rect2(r.position.x + s.x * i - d * 0.5, r.position.y, d, r.size.y), kl)
	for i in vorm.y * n.y + 1:
		var d := voeg * (1.9 if i % n.y == 0 else 1.0)
		draw_rect(Rect2(r.position.x, r.position.y + s.y * i - d * 0.5, r.size.x, d), kl)

func _beest(soort: String, vorm: Vector2i, n: Vector2i, t: float, spuit: bool) -> Array:
	var nu := int(_tijd * BEELDEN_S)
	if nu != _dier_bij:
		_dier_bij = nu
		_dieren.clear()
	var sleutel := "%s%s%s%s" % [soort, vorm, n, spuit]
	if not _dieren.has(sleutel):
		var b := MozaiekBeest.maak(soort, vorm.x * n.x, vorm.y * n.y, 0.35 if stil() else maxf(0.0, t), spuit)
		_dieren[sleutel] = [b, b.plaat()]
	return _dieren[sleutel]

## The count climbs along the left pillar: 4, 8, 12 … or in stones 40, 80, 120 …
func _tellers(m: Dictionary, vorm: Vector2i) -> void:
	var r: Rect2 = m["muur"]
	var pil := float(m["pil"])
	var c: Vector2 = m["cel"]
	for y in vorm.y:
		var t := _rij_klaar(y, vorm.x)
		if t < 0.0:
			continue
		var laatst := y == vorm.y - 1
		var g := _veer(t / 0.22)
		var mid := Vector2(r.position.x - pil * 0.5, r.end.y - c.y * (y + 0.5))
		var getal := str(vorm.x * (y + 1) * per())
		var letter_ := (18.0 if pil < 32.0 else 21.0) if getal.length() < 3 else 17.0
		var maatje := Vector2(maxf(pil - 1.0, tekst_breed(getal, letter_) + 7.0), minf(c.y - 5.0, 30.0)) * maxf(0.1, g)
		# (three figures are wider than the pillar: over the edge of the wall, not off the paper)
		mid.x = maxf(mid.x, maatje.x * 0.5 + 1.0)
		paneel(Rect2(mid - maatje * 0.5, maatje), GOUD if laatst else Color.WHITE, 7.0, GOUD_D)
		if g > 0.5:
			tekst(mid, getal, letter_ * g, INKT)

## Tiles on their way from the crate to their place.
func _vliegend(m: Dictionary) -> void:
	var vorm := MozaiekBeurt.maten(str(film().get("vak", "")))
	if vorm.x <= 0 or stil():
		return
	var van: Vector2 = m["krat"] - Vector2(0.0, float(m["krat_hoog"]) * 0.85)
	for y in _rijen.size():
		for x in vorm.x:
			if x + y == 0:
				continue
			var f := (_tijd - _rijen[y] - NA_ELKAAR * x) / VLIEG
			if f <= 0.0 or f >= 1.0:
				continue
			var q := plek(m, x, y)
			var pt := van.lerp(q.get_center(), _zacht(f)) - Vector2(0.0, sin(PI * f) * 34.0)
			var g := lerpf(0.55, 1.08, f)
			draw_set_transform(pt, (1.0 - f) * 2.6 * (1.0 if x % 2 == 0 else -1.0), Vector2(g, g))
			_tegel(Rect2(-q.size * 0.5, q.size), RIJ[y % 7].lightened(0.07 * float(x % 2)))
			_voegen(Rect2(-q.size * 0.5, q.size))
			draw_set_transform(Vector2.ZERO)

# -------------------------------------------------------------------- de voet

func _voet(m: Dictionary) -> void:
	var nat := _na("straal")
	_eendenbad(m, nat)
	# the crate with its number: the only number there is before the answer
	var kr: Vector2 = m["krat"]
	var kh := float(m["krat_hoog"])
	_schaduw(kr - Vector2(0, kh * 0.18), kh * 0.72)
	model("badhuis_krat", kr, kh)
	var op := str(p.get("op", ""))
	var plaat := krat_plaat(m, op)
	paneel(Rect2(plaat.position + Vector2(0, 3), plaat.size), GOUD_D, 11.0)
	paneel(plaat, Color.WHITE, 11.0, GOUD, 4)
	tekst(plaat.get_center(), op, krat_letter(m), INKT)
	_gast(m["dier"], float(m["dier_hoog"]), (m["voet"] as Rect2).size.x * (0.31 if m["staand"] else 0.48), nat)

func _schaduw(mid: Vector2, straal: float) -> void:
	draw_set_transform(mid, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, straal, Color(0.05, 0.25, 0.28, 0.16))
	draw_set_transform(Vector2.ZERO)

## The animal of the turn: it looks up at the wall, shakes its head at a wrong
## frame, and gets the water over its ears.
func _gast(voet: Vector2, hoog0: float, breed: float, nat: float) -> void:
	# a long animal (the fox, the goose) is drawn a little smaller, or its nose
	# lies on the number
	var hoog := hoog0
	var g := State.gast_van(str(p.get("gast", "")))
	var pl = Art.dier(str(g.get("kind", "hond")), "rust", 6, g.get("accessoires", []))
	if pl != null and float(pl.w) * hoog / float(pl.h) > breed:
		hoog = breed * float(pl.h) / float(pl.w)
	var pose := "rust"
	var spiegel := false
	var v := voet
	if str(p.get("mis", "")) != "":
		pose = "sip"
		var t := _na("mis")
		spiegel = t < 0.9 and int(t / 0.15) % 2 == 1
	elif nat >= 0.0:
		if nat < RAAK:
			pose = "kijk"
		elif nat < RAAK + 0.75:
			pose = "tril"
			spiegel = int(nat / 0.07) % 2 == 1
			v.x += sin(nat * 60.0) * 2.0
		else:
			pose = "blijA" if int(nat / 0.18) % 2 == 0 else "blijB"
			v.y -= absf(sin((nat - RAAK) * 7.0)) * 9.0 if nat < 90.0 else 0.0
	elif not film().is_empty():
		pose = "hap1" if not _rijen.is_empty() and _na("beeld") < 0.0 and int(_tijd / 0.16) % 2 == 0 else "kijk"
	elif fmod(_tijd, 4.3) > 4.12:
		pose = "knipper"
	elif fmod(_tijd, 7.0) > 5.6:
		pose = "kijk"
	_schaduw(voet - Vector2(0, hoog * 0.13), hoog * 0.42)
	dier(str(p.get("gast", "hond")), v, hoog, pose, spiegel)

## A small tub with the rubber duck: tap it and it says something (once a turn).
func _eendenbad(m: Dictionary, nat: float) -> void:
	var e: Vector2 = m["eend"]
	var b := float(m["eend_breed"])
	var piep := float(p.get("piep", -9.0))
	var t := _tijd - piep if piep >= 0.0 and not stil() else 99.0
	var dob := sin(_tijd * 2.0) * 1.6
	if t < 0.5:
		dob = -absf(sin(t * TAU * 2.0)) * 13.0
	elif nat > RAAK:
		dob = -absf(sin(nat * 12.0)) * 6.0 if nat < 2.0 else dob
	_schaduw(e - Vector2(0, b * 0.05), b * 0.58)
	draw_set_transform(e - Vector2(0, b * 0.36), 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, b * 0.5, ArtDecor.HOUT_D)
	draw_circle(Vector2.ZERO, b * 0.44, KamerBadhuis.WATER_D)
	draw_circle(Vector2(-b * 0.04, -b * 0.06), b * 0.36, KamerBadhuis.WATER)
	draw_set_transform(Vector2.ZERO)
	model("badhuis_eend", e + Vector2(0, -b * 0.26 + dob), b * 0.62, {}, true)
	# the front of the tub, over the duck's foot
	var pt := PackedVector2Array()
	for j in 13:
		var h := PI * float(j) / 12.0
		pt.append(e + Vector2(cos(h) * b * 0.5, -b * 0.36 + sin(h) * b * 0.17))
	for j in 13:
		var h := PI * float(12 - j) / 12.0
		pt.append(e + Vector2(cos(h) * b * 0.44, -b * 0.10 + sin(h) * b * 0.12))
	draw_colored_polygon(pt, ArtDecor.HOUT)
	for j in range(1, 6):
		var x := lerpf(-0.42, 0.42, float(j) / 6.0) * b
		draw_line(e + Vector2(x * 1.08, -b * 0.20), e + Vector2(x, 0.0), ArtDecor.HOUT_D, 1.5)
	var hoep := PackedVector2Array()
	for j in 13:
		var h := PI * float(j) / 12.0
		hoep.append(e + Vector2(cos(h) * b * 0.47, -b * 0.24 + sin(h) * b * 0.15))
	draw_polyline(hoep, KamerBadhuis.KOPER, 3.0)

const RAAK := 0.5            ## seconds until the water is on the animal's head

## The water jet from the mosaic animal's mouth onto the animal at the foot.
func _water(m: Dictionary) -> void:
	var t := _na("straal")
	if t < 0.0 or t > 1.9:
		return
	var vorm := MozaiekBeurt.maten(str(film().get("vak", "")))
	if vorm.x <= 0:
		return
	var c: Vector2 = m["cel"]
	var stenen := _steen(m)
	var b: MozaiekBeest = _beest(str(film().get("beest", "vis")), vorm, stenen, _na("beeld"), true)[0]
	var r: Rect2 = m["muur"]
	var van := Vector2(r.position.x, r.end.y - c.y * vorm.y) + b.mond * Vector2(c.x / stenen.x, c.y / stenen.y)
	var kop: Vector2 = m["dier"] - Vector2(-float(m["dier_hoog"]) * 0.10, float(m["dier_hoog"]) * 0.86)
	var top := maxf(26.0, (kop.y - van.y) * 0.18)
	# the jet itself, then the drops round it
	var straal := PackedVector2Array()
	for j in 25:
		var g0 := float(j) / 24.0
		if t / RAAK >= g0 and (t - 0.78) / RAAK <= g0:
			straal.append(van.lerp(kop, g0) - Vector2(0.0, 4.0 * top * g0 * (1.0 - g0)))
	if straal.size() > 1:
		draw_polyline(straal, KamerBadhuis.WATER_D, 12.0, true)
		draw_polyline(straal, KamerBadhuis.WATER, 8.0, true)
		draw_polyline(straal, KamerBadhuis.WATER_L, 3.0, true)
	for i in 34:
		var f := (t - float(i) * 0.024) / RAAK
		if f < 0.0:
			break
		if f <= 1.0:
			var pt := van.lerp(kop, f) - Vector2(0.0, 4.0 * top * f * (1.0 - f))
			pt += Vector2(sin(i * 2.3), cos(i * 3.1)) * (3.0 + 9.0 * f)
			var s := 3.4 + float(i % 3) * 1.3
			draw_circle(pt, s, KamerBadhuis.WATER_D)
			draw_circle(pt - Vector2(1, 1.4), s * 0.62, KamerBadhuis.WATER_L)
		elif f < 1.7:
			var g := f - 1.0
			var h := PI + PI * KamerBadhuis.ruis(i, 3.0)
			var pt2 := kop + Vector2(cos(h) * 84.0, sin(h) * 62.0) * g + Vector2(0.0, 120.0 * g * g)
			draw_circle(pt2, 6.0 * (1.0 - g), KamerBadhuis.WATER_L)

# --------------------------------------------------------------------- het eind

## The end: both walls of this turn side by side, their animals alive, and the
## one who laid them in a warm bath under them.
func _teken_eind(v: Rect2) -> void:
	var b := v.size.x
	var h := v.size.y
	var muren: Array = p.get("muren", [])
	var bad := Vector2(b * 0.5, h - 6.0)
	var bh := minf(h * 0.38, 170.0)
	var vrij := Rect2(10.0, 4.0, b - 20.0, h - bh * 0.98 - 8.0)
	if h < b * 0.7:
		# lying: the bath stands between the two
		vrij = Rect2(10.0, 8.0, b - 20.0, h - 30.0)
	var helft := vrij.size.x * (0.5 if h >= b * 0.7 else 0.36)
	# one size of tile for both, as large as the larger of the two allows
	var grootst := Vector2i.ONE
	for q in muren:
		grootst = Vector2i(maxi(grootst.x, MozaiekBeurt.maten(str(q[0])).x), maxi(grootst.y, MozaiekBeurt.maten(str(q[0])).y))
	for i in muren.size():
		var vorm := MozaiekBeurt.maten(str(muren[i][0]))
		if vorm.x <= 0:
			continue
		var cw := floorf(minf(minf((helft - 26.0) / grootst.x, (vrij.size.y - 36.0) / grootst.y * 1.08), 64.0))
		var ch := floorf(cw * 0.92)
		var mid := vrij.position.x + helft * 0.5 if i == 0 else vrij.end.x - helft * 0.5
		var r := Rect2(mid - cw * vorm.x * 0.5, vrij.position.y + 8.0 + (vrij.size.y - 38.0 - ch * vorm.y) * 0.5, cw * vorm.x, ch * vorm.y)
		paneel(r.grow(8.0), GOUD_D, 8.0)
		paneel(r.grow(6.0), ZUIL, 6.0, GOUD, 3)
		var n := Vector2i(STEEN_X, 5)
		_mozaiek(r, _beest(str(muren[i][1]), vorm, n, _tijd + i * 0.4, false)[1], vorm, n)
		var som := str(muren[i][2])
		var sb := tekst_breed(som, 18.0) + 20.0
		var bord := Rect2(mid - sb * 0.5, r.end.y + 1.0, sb, 26.0)
		paneel(bord, Color.WHITE, 9.0, GOUD, 3)
		tekst(bord.get_center(), som, 18.0, INKT)
	_bad(bad, bh)

func _bad(e: Vector2, h: float) -> void:
	var b := h * 1.5
	_schaduw(e - Vector2(0, 4), b * 0.58)
	draw_set_transform(e - Vector2(0, h * 0.52), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, b * 0.5, ArtDecor.HOUT_D)
	draw_circle(Vector2.ZERO, b * 0.46, KamerBadhuis.WATER_D)
	draw_set_transform(Vector2.ZERO)
	var pose := "blijA" if int(_tijd / 0.4) % 2 == 0 else "blijB"
	dier(str(p.get("gast", "hond")), e - Vector2(0, h * 0.24 + absf(sin(_tijd * 3.0)) * 4.0), h * 0.80, pose)
	model("badhuis_eend", e + Vector2(b * 0.31, -h * 0.40 + sin(_tijd * 2.2) * 2.0), h * 0.30, {}, true)
	var pt := PackedVector2Array()
	for j in 17:
		var a := PI * float(j) / 16.0
		pt.append(e + Vector2(cos(a) * b * 0.5, -h * 0.52 + sin(a) * b * 0.12))
	for j in 17:
		var a := PI * float(16 - j) / 16.0
		pt.append(e + Vector2(cos(a) * b * 0.43, -b * 0.10 + sin(a) * b * 0.09))
	draw_colored_polygon(pt, ArtDecor.HOUT)
	for j in range(1, 10):
		var x := lerpf(-0.47, 0.47, float(j) / 10.0) * b
		var diep := sqrt(maxf(0.0, 1.0 - pow(x / (b * 0.5), 2.0)))
		draw_line(e + Vector2(x, -h * 0.52 + diep * b * 0.12), e + Vector2(x * 0.88, -b * 0.10 + diep * b * 0.09), ArtDecor.HOUT_D, 1.5)
	for q in [0.30, 0.72]:
		var hoep := PackedVector2Array()
		for j in 17:
			var a := PI * float(j) / 16.0
			hoep.append(e + Vector2(cos(a) * b * lerpf(0.5, 0.43, q), lerpf(-h * 0.52, -b * 0.10, q) + sin(a) * b * lerpf(0.12, 0.09, q)))
		draw_polyline(hoep, KamerBadhuis.KOPER, 4.0)
	# foam over the rim
	for j in 9:
		var a := PI * (float(j) + 0.5) / 9.0
		var c := e + Vector2(cos(a) * b * 0.40, -h * 0.54 + sin(a) * b * 0.085)
		var s := h * (0.075 + 0.03 * KamerBadhuis.ruis(j, 5.0))
		draw_circle(c, s, Color("#E4F5FA"))
		draw_circle(c - Vector2(1.5, 2.5), s * 0.82, Color.WHITE)
