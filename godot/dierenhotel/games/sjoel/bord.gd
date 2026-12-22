class_name SjoelBord
extends Control
## The sjoelbak LARGE and flat while De sjoelbak runs (the way `SterrenKijker`
## brings the sky forward): the board seen from above, the four gates in a row
## with their value over them (2 · 3 · 4 · 1), the discs of the turn in each
## gate in columns of five (a child sees 7 as 5 + 2 at one glance), and the
## discs that slid back lying loose on the board in front — they count nothing.
##
## Groep 5: under the gates the plate "20" with ONE row on it (a disc of each
## gate, each disc carrying its gate's value 2 3 4 1), and on the board ONE row
## outlined in gold across the bottom of the four gates: the rule, shown
## without words (review 2026-12-13; at least two rows lie in every gate, so
## the outlined one gives nothing away).  After the first right answer
## (`zet_rijtjes`) the s complete rows lie on the plate with their points, the
## gates keep the rest.  After the first right answer every gate shows its
## points (`zet_punten`; groep 5: the points of what is left).  At the end the
## score (`juich`).  A miss changes nothing.
##
## Not a button: a tap goes through it.  `Hits` puts it down (`kind: "eigen"`),
## its size it asks the game at every placement (`meet`).

const KL_HOUT := Color("#E9C88F")
const KL_HOUT_D := Color("#C79A5B")
const KL_RAND := Color("#9C6B3A")
const KL_VAK := Color("#F6E2B8")
const KL_SCHIJF := Color("#6B4A2B")
const KL_SCHIJF_L := Color("#A77B4F")
const KL_INKT := Color("#4A3520")
const KL_BORDJE := Color("#FFF3C4")
const KL_PUNT := Color("#FFFFFF")
const KL_GOUD := Color("#E3B04B")

const VERHOUDING := 0.82   ## width / height of the view
## A view at least this much wider than it is high lays itself out WIDE (an
## upright phone, where it gets the whole width over the animal's head): the
## gates take the height, the plate of groep 5 stands beside the loose discs.
const VERHOUDING_BREED := 1.1
const LETTER_MIN := 12.0   ## wide: a disc's value smaller than this is not written

var meet: Callable = Callable()
var _vakken: Array = [0, 0, 0, 0]
var _terug := 0
var _bonus := false
var _rijtjes := 0
var _rijtjes_op_bord := false
var _punten_aan := false
var _score := -1
var _font: Font = null

func _init() -> void:
	name = "SjoelBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## The board of a turn (`SjoelBeurt.maak(...)`).
func zet(beurt: Dictionary) -> void:
	_vakken = (beurt.get("vakken", [0, 0, 0, 0]) as Array).duplicate()
	_terug = int(beurt.get("terug", 0))
	_bonus = int(beurt.get("band", 4)) >= 5
	_rijtjes = int(beurt.get("rijtjes", 0))
	if meet.is_valid():
		var m: Variant = meet.call()
		if m is Vector2:
			size = m
	queue_redraw()

## After card 1: the points of every gate under it (groep 5: of the discs
## left in it after the rows moved to the plate).
func zet_punten(aan: bool) -> void:
	_punten_aan = aan
	queue_redraw()

## Groep 5, after card 1: the complete rows move onto the plate.
func zet_rijtjes(aan: bool) -> void:
	_rijtjes_op_bord = aan
	queue_redraw()

## The end: the score on the rosette.
func juich(score: int) -> void:
	_score = score
	queue_redraw()

# ------------------------------------------------------------- voor de tests

## Discs drawn in each gate now (after the rows moved: what is left).
func in_vakken() -> Array:
	var uit: Array = []
	for c in _vakken:
		uit.append(int(c) - (_rijtjes if _rijtjes_op_bord else 0))
	return uit

func punten_zichtbaar() -> bool:
	return _punten_aan

## The numbers under the gates now ([] while they are hidden).
func pillen() -> Array:
	var uit: Array = []
	if not _punten_aan:
		return uit
	var nu := in_vakken()
	for i in nu.size():
		uit.append(int(nu[i]) * int(SjoelBeurt.WAARDEN[i]))
	return uit

## Groep 5 before the rows moved: one row outlined across the four gates.
func voorbeeld_rij() -> bool:
	return _bonus and not _rijtjes_op_bord and _score < 0

func rijtjes_op_bordje() -> int:
	return _rijtjes if _rijtjes_op_bord else (1 if _bonus else 0)

func bordje() -> bool:
	return _bonus

func score() -> int:
	return _score

func teruggegleden() -> int:
	return _terug

# ------------------------------------------------------------------ tekenen

func _lettertype() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font

func _tekst(t: String, r: Rect2, hoog: float, kl := KL_INKT) -> void:
	var f := _lettertype()
	if f == null:
		return
	var maat := maxi(10, int(hoog))
	var asc := f.get_ascent(maat)
	var desc := f.get_descent(maat)
	var y := r.position.y + (r.size.y + asc - desc) * 0.5
	draw_string(f, Vector2(r.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, maat, kl)

func _schijf(m: Vector2, r: float) -> void:
	draw_circle(m + Vector2(0, r * 0.18), r, Color(0, 0, 0, 0.18))
	draw_circle(m, r, KL_SCHIJF)
	draw_circle(m, r * 0.62, KL_SCHIJF_L)

## The parts of the view, in frame units: {kop, vakken, punten, baan, bordje}.
func indeling() -> Dictionary:
	var w := size.x
	var h := size.y
	var m := minf(w, h) * 0.04
	var binnen := Rect2(m, m, w - 2.0 * m, h - 2.0 * m)
	var hh := binnen.size.y
	var y := binnen.position.y
	if is_breed():
		var delen := [0.12, 0.5, 0.12] if _bonus else [0.12, 0.54, 0.11]
		var r: Array[Rect2] = []
		for deel in delen:
			r.append(Rect2(binnen.position.x, y, binnen.size.x, hh * float(deel)))
			y += hh * float(deel)
		var over := Rect2(binnen.position.x, y, binnen.size.x, binnen.end.y - y)
		var baan_b := over.size.x * (0.2 if _bonus else 1.0)
		return {"kop": r[0], "vakken": r[1], "punten": r[2],
			"baan": Rect2(over.position, Vector2(baan_b, over.size.y)),
			"bordje": Rect2(over.position + Vector2(baan_b, 0.0), Vector2(over.size.x - baan_b, over.size.y))}
	var kop := Rect2(binnen.position.x, y, binnen.size.x, hh * 0.11)
	y += kop.size.y
	var vakken := Rect2(binnen.position.x, y, binnen.size.x, hh * 0.44)
	y += vakken.size.y
	var punten := Rect2(binnen.position.x, y, binnen.size.x, hh * 0.1)
	y += punten.size.y
	var rest := binnen.position.y + hh - y
	var baan := Rect2(binnen.position.x, y, binnen.size.x, rest * (0.45 if _bonus else 1.0))
	var bordje := Rect2(binnen.position.x, y + baan.size.y, binnen.size.x, rest - baan.size.y)
	return {"kop": kop, "vakken": vakken, "punten": punten, "baan": baan, "bordje": bordje}

## Is this the wide view of an upright phone?
func is_breed() -> bool:
	return size.x >= size.y * VERHOUDING_BREED

## The radius of a disc in a gate now, in frame units.
func schijf_straal() -> float:
	var vk: Rect2 = indeling()["vakken"]
	var bw := vk.size.x / 4.0
	return minf((bw - 2.0 * maxf(2.0, bw * 0.06)) / 4.6, vk.size.y / 10.6)

func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var buiten := Rect2(Vector2.ZERO, size)
	var s := StyleBoxFlat.new()
	s.bg_color = KL_HOUT
	s.border_color = KL_RAND
	s.set_border_width_all(maxi(2, int(minf(size.x, size.y) * 0.02)))
	s.set_corner_radius_all(int(minf(size.x, size.y) * 0.04))
	draw_style_box(s, buiten)
	var d := indeling()
	var vk: Rect2 = d["vakken"]
	var bw := vk.size.x / 4.0
	var wand := maxf(2.0, bw * 0.06)
	var nu := in_vakken()
	for i in 4:
		var vak := Rect2(vk.position.x + bw * i + wand, vk.position.y, bw - 2.0 * wand, vk.size.y)
		draw_rect(vak, KL_VAK)
		draw_rect(vak, KL_HOUT_D, false, wand)
		_tekst(str(SjoelBeurt.WAARDEN[i]), Rect2(vak.position.x, (d["kop"] as Rect2).position.y,
			vak.size.x, (d["kop"] as Rect2).size.y), (d["kop"] as Rect2).size.y * 0.8)
		# columns of five, bottom up (from the board's side)
		var r := minf(vak.size.x / 4.6, vak.size.y / 10.6)
		var c := int(nu[i])
		for k in c:
			_schijf(_schijf_plek(vak, r, k), r)
		if _punten_aan:
			var pr: Rect2 = d["punten"]
			var pil := Rect2(vak.position.x + vak.size.x * 0.08, pr.position.y + pr.size.y * 0.1,
				vak.size.x * 0.84, pr.size.y * 0.8)
			draw_rect(pil, KL_PUNT)
			_tekst(str(int(nu[i]) * int(SjoelBeurt.WAARDEN[i])), pil, pil.size.y * 0.8)
	if voorbeeld_rij():
		_teken_voorbeeld(vk, bw, wand)
	# the discs that slid back: loose on the board, in a row
	var baan: Rect2 = d["baan"]
	var rb := minf(baan.size.y * 0.22, bw * 0.16)
	if is_breed():
		rb = minf(baan.size.y * 0.3, minf(schijf_straal(), baan.size.x * 0.13))
	for k in _terug:
		_schijf(Vector2(baan.position.x + baan.size.x * (0.25 + 0.22 * k),
			baan.position.y + baan.size.y * (0.4 + 0.15 * (k % 2))), rb)
	if _bonus:
		_teken_bordje(d["bordje"], bw)
	if _score >= 0:
		var rr := minf(size.x, size.y) * 0.14
		var mid := Vector2(size.x - rr * 1.2, baan.position.y + rr * 0.2)
		if is_breed():
			# wide: the rosette in a corner at the foot, off the points per gate —
			# in groep 5 over the loose discs (they count nothing), not the plate
			rr = minf(baan.size.y * 0.52, size.y * 0.17)
			mid = Vector2(rr * 1.3 if _bonus else size.x - rr * 1.4, baan.get_center().y)
		draw_circle(mid, rr, KL_GOUD)
		draw_circle(mid, rr * 0.8, KL_BORDJE)
		_tekst(str(_score), Rect2(mid.x - rr, mid.y - rr, rr * 2.0, rr * 2.0), rr * 0.8)

## Disc `k` of a gate: columns of five, bottom up (from the board's side).
static func _schijf_plek(vak: Rect2, r: float, k: int) -> Vector2:
	@warning_ignore("integer_division")
	var kol := k / 5
	var rij := k % 5
	return Vector2(vak.get_center().x + (float(kol) - 0.5) * r * 2.25,
		vak.end.y - r * 1.2 - float(rij) * r * 2.05)

## Groep 5, before card 1: the bottom disc of every gate ringed in gold and
## joined by one gold band — "a row" is one disc from EACH gate.
func _teken_voorbeeld(vk: Rect2, bw: float, wand: float) -> void:
	var dikte := maxf(2.0, bw * 0.05)
	var punten: Array[Vector2] = []
	var straal := 0.0
	for i in 4:
		var vak := Rect2(vk.position.x + bw * i + wand, vk.position.y, bw - 2.0 * wand, vk.size.y)
		var r := minf(vak.size.x / 4.6, vak.size.y / 10.6)
		straal = r
		punten.append(_schijf_plek(vak, r, 0))
	draw_line(punten[0], punten[punten.size() - 1], Color(KL_GOUD, 0.55), straal * 0.7)
	for m in punten:
		draw_arc(m, straal * 1.3, 0.0, TAU, 24, KL_GOUD, dikte, true)
		_schijf(m, straal)

## The plate in the wide view: the rows of four in one, two or three columns,
## whichever gives the largest discs.
func _teken_bordje_breed(pl: Rect2, rijen: int) -> void:
	var links := Rect2(pl.position.x, pl.position.y, pl.size.x * 0.74, pl.size.y)
	var kolommen := 1
	var hoog := 1
	var r_s := 0.0
	for k in [1, 2, 3]:
		var n := int(ceil(float(maxi(1, rijen)) / float(k)))
		var r := minf(links.size.x / (9.4 * float(k)), links.size.y / (2.3 * float(n) + 0.5))
		if r > r_s + 0.01:
			r_s = r
			kolommen = k
			hoog = n
	r_s = minf(r_s, links.size.y * 0.36)
	var kol_b := links.size.x / float(kolommen)
	for j in rijen:
		@warning_ignore("integer_division")
		var kol := j / hoog
		var rij := j % hoog
		for i in 4:
			var m := Vector2(links.position.x + kol_b * (float(kol) + 0.5) + (float(i) - 1.5) * r_s * 2.2,
				links.get_center().y + (float(rij) - float(hoog - 1) * 0.5) * r_s * 2.3)
			_schijf(m, r_s)
			if r_s * 1.25 >= LETTER_MIN:
				_tekst(str(SjoelBeurt.WAARDEN[i]), Rect2(m.x - r_s, m.y - r_s, r_s * 2.0, r_s * 2.0),
					r_s * 1.25, KL_PUNT)
	var rechts := Rect2(links.end.x, pl.position.y, pl.size.x - links.size.x, pl.size.y)
	_tekst(str(SjoelBeurt.RIJTJE * rijen), rechts, minf(rechts.size.y * 0.6, rechts.size.x * 0.46))

## The plate of groep 5: rows of four discs (one per gate value, the value on
## each disc) and its points.
func _teken_bordje(r: Rect2, bw: float) -> void:
	var pl := Rect2(r.position.x + r.size.x * 0.04, r.position.y + r.size.y * 0.08,
		r.size.x * 0.92, r.size.y * 0.84)
	draw_rect(pl, KL_BORDJE)
	draw_rect(pl, KL_GOUD, false, maxf(2.0, bw * 0.05))
	var rijen := _rijtjes if _rijtjes_op_bord else 1
	if is_breed():
		_teken_bordje_breed(pl, rijen)
		return
	var links := Rect2(pl.position.x, pl.position.y, pl.size.x * 0.62, pl.size.y)
	var r_s := minf(links.size.x / 11.0, links.size.y / (2.4 * float(maxi(1, rijen)) + 0.6))
	r_s = minf(r_s, links.size.y * 0.2)
	for j in rijen:
		for i in 4:
			var m := Vector2(links.position.x + links.size.x * (0.16 + 0.22 * i),
				links.position.y + links.size.y * 0.5 + (float(j) - float(rijen - 1) * 0.5) * r_s * 2.3)
			_schijf(m, r_s)
			_tekst(str(SjoelBeurt.WAARDEN[i]), Rect2(m.x - r_s, m.y - r_s, r_s * 2.0, r_s * 2.0),
				r_s * 1.25, KL_PUNT)
	var rechts := Rect2(pl.position.x + links.size.x, pl.position.y, pl.size.x - links.size.x, pl.size.y)
	_tekst(str(SjoelBeurt.RIJTJE * rijen), rechts, minf(rechts.size.y * 0.55, rechts.size.x * 0.4))
