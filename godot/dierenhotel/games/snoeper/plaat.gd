class_name SnoeperPlaat
extends Control
## The large view of Wie heeft er gesnoept?: the baking tray with EVERY cookie
## of the turn, drawn flat (`kind: "eigen"`, no button).
##
## fase:
##   "vol"     the tray as the cook laid it: groep 4 rows of ten (a gap after
##             five), groep 5 a rows of b, groep 3 rows of five;
##   "donker"  the lights are out: the tray under a dark veil;
##   "over"    the lights are back: what is left lies in ONE compact block of
##             rows of ten (groep 3: on its own place, the gaps stay);
##   "terug"   after the right answer only: the eaten cookies come back after
##             the block, with a bite out of them (block + bitten = T).
## `bord` shows the number T on a sign over the tray (groep 5 only after the
## first right answer).

const KL_ACHTER := Color("#FFF6EE")
const KL_ACHTER_D := Color("#EBD9C6")
const KL_PLAAT := Color("#C9D2DB")
const KL_PLAAT_D := Color("#8C97A3")
const KL_KOEK := Color("#E7AE62")
const KL_KOEK_D := Color("#B97A35")
const KL_CHOC := Color("#6B4226")
const KL_KRUIMEL := Color("#D49B5A")
const KL_BORD := Color("#FFFFFF")
const KL_BORD_D := Color("#B98F62")
const KL_TEKST := Color("#5A3A28")
const KL_DONKER := Color(0.10, 0.10, 0.22, 0.90)
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.18)

const PAD := 0.6
const RAND := 0.5          ## the tray's rim
const BORD := 2.0          ## the sign over the tray (always reserved: the view keeps its size)
const SPLEET := 0.5        ## the gap after five in a row of ten
const NAAST := 3.4         ## ... or beside it (an upright phone): this wide

var meet: Callable = Callable()
## `func() -> bool`: the sign stands right of the tray instead of over it.
var naast: Callable = Callable()
var fase := "vol":
	set(w):
		fase = w
		queue_redraw()
var bord := true:
	set(w):
		bord = w
		queue_redraw()

var _b: Dictionary = {}
var _font: Font = null

func _init() -> void:
	name = "SnoeperPlaat"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

func zet(beurt: Dictionary, f: String, met_bord: bool) -> void:
	_b = beurt.duplicate(true)
	fase = f
	bord = met_bord
	if meet.is_valid():
		var m: Variant = meet.call()
		if m is Vector2:
			size = m
	queue_redraw()

func beurt() -> Dictionary:
	return _b

# ------------------------------------------------------------- de indeling

## Columns of the tray in cells (rows of ten have a gap after five).
static func kolommen(beurt: Dictionary) -> float:
	var b := int(beurt.get("band", 4))
	if b <= 3:
		return 5.0
	var tien := 10.0 + SPLEET
	if b >= 5:
		return maxf(tien, float(beurt.get("breed", 6)))
	return tien

## Rows of the tray: room for the cook's layout and for the compact block.
static func rij_aantal(beurt: Dictionary) -> int:
	var t := int(beurt.get("totaal", 1))
	@warning_ignore("integer_division")
	var tien := (t + 9) / 10
	if int(beurt.get("band", 4)) <= 3:
		return maxi(1, int(beurt.get("rijen", 1)))
	return maxi(maxi(1, int(beurt.get("rijen", 1))), tien)

static func cellen(beurt: Dictionary, opzij := false) -> Vector2:
	if opzij:
		return Vector2(PAD * 2.0 + RAND * 2.0 + kolommen(beurt) + NAAST,
			PAD * 2.0 + RAND * 2.0 + float(rij_aantal(beurt)))
	return Vector2(PAD * 2.0 + RAND * 2.0 + kolommen(beurt),
		PAD * 2.0 + BORD + RAND * 2.0 + float(rij_aantal(beurt)))

static func verhouding(beurt: Dictionary) -> float:
	var c := cellen(beurt)
	return c.x / maxf(1.0, c.y)

## Cell (column, row) of cookie `i` in rows of `breed`, a gap after five when
## the row is ten wide.
static func vak(i: int, breed: int) -> Vector2:
	@warning_ignore("integer_division")
	var r := i / breed
	var k := i % breed
	var x := float(k) + (SPLEET if breed == 10 and k >= 5 else 0.0)
	return Vector2(x, float(r))

## The cookies the lights took in groep 3 (their places stay empty): `weg`
## indices, fixed by the turn's seed.
static func weg_plekken(beurt: Dictionary) -> Array:
	var t := int(beurt.get("totaal", 0))
	var idx: Array = []
	for i in t:
		idx.append(i)
	var s := absi(int(beurt.get("zaad", 1))) + 1
	for i in range(t - 1, 0, -1):
		s = (s * 1103515245 + 12345) % 2147483648
		var j := s % (i + 1)
		var tmp = idx[i]
		idx[i] = idx[j]
		idx[j] = tmp
	return idx.slice(0, int(beurt.get("weg", 0)))

## Every cookie to draw now: [{vak, soort}] with soort "koek", "beet" (came
## back after the right answer) or "kruimel" (an empty place in groep 3).
func koekjes() -> Array:
	var uit: Array = []
	if _b.is_empty():
		return uit
	var band := int(_b.get("band", 4))
	var t := int(_b.get("totaal", 0))
	var over := int(_b.get("over", 0))
	var breed := 5 if band <= 3 else (int(_b.get("breed", 10)) if band >= 5 else 10)
	match fase:
		"vol", "donker":
			for i in t:
				uit.append({"vak": vak(i, breed), "soort": "koek"})
		"over":
			if band <= 3:
				var weg := weg_plekken(_b)
				for i in t:
					uit.append({"vak": vak(i, 5), "soort": "kruimel" if weg.has(i) else "koek"})
			else:
				for i in over:
					uit.append({"vak": vak(i, 10), "soort": "koek"})
		"terug":
			if band <= 3:
				var weg3 := weg_plekken(_b)
				for i in t:
					uit.append({"vak": vak(i, 5), "soort": "beet" if weg3.has(i) else "koek"})
			else:
				for i in t:
					uit.append({"vak": vak(i, 10), "soort": "koek" if i < over else "beet"})
	return uit

## How many whole cookies lie on the tray now (the tests read it).
func zichtbaar() -> int:
	var n := 0
	for k in koekjes():
		if str(k["soort"]) == "koek":
			n += 1
	return n

# ------------------------------------------------------------------ tekenen

func _opzij() -> bool:
	return naast.is_valid() and bool(naast.call())

func _cel() -> float:
	var c := cellen(_b, _opzij())
	return minf(size.x / c.x, size.y / c.y)

func _draw() -> void:
	if _b.is_empty() or size.x < 8.0 or size.y < 8.0:
		return
	var cel := _cel()
	if cel <= 0.5:
		return
	var opzij := _opzij()
	var c := cellen(_b, opzij) * cel
	var o := (size - c) * 0.5
	var heel := Rect2(o, c)
	draw_rect(Rect2(heel.position + Vector2(3, 4), heel.size), KL_SCHADUW)
	draw_rect(heel, KL_ACHTER)
	draw_rect(heel, KL_ACHTER_D, false, maxf(1.5, cel * 0.12))
	var plaat := Rect2(o + Vector2(PAD, PAD if opzij else PAD + BORD) * cel,
		Vector2(kolommen(_b) + RAND * 2.0, float(rij_aantal(_b)) + RAND * 2.0) * cel)
	draw_rect(plaat, KL_PLAAT)
	draw_rect(plaat, KL_PLAAT_D, false, maxf(2.0, cel * RAND * 0.6))
	var begin := plaat.position + Vector2(RAND, RAND) * cel
	for k in koekjes():
		var p: Vector2 = begin + ((k["vak"] as Vector2) + Vector2(0.5, 0.5)) * cel
		_koek(p, cel * 0.42, str(k["soort"]))
	if bord:
		_bord(o, cel, opzij)
	if fase == "donker":
		draw_rect(heel, KL_DONKER)

func _koek(p: Vector2, r: float, soort: String) -> void:
	if soort == "kruimel":
		for d in [Vector2(-0.3, 0.1), Vector2(0.2, -0.2), Vector2(0.1, 0.3)]:
			draw_circle(p + d * r * 2.0, r * 0.14, KL_KRUIMEL)
		return
	draw_circle(p, r, KL_KOEK)
	draw_arc(p, r, 0.0, TAU, 16, KL_KOEK_D, maxf(1.0, r * 0.16), true)
	for d in [Vector2(-0.35, -0.25), Vector2(0.3, -0.1), Vector2(-0.05, 0.35)]:
		draw_circle(p + d * r, r * 0.13, KL_CHOC)
	if soort == "beet":
		# a bite out of the top right: this one was eaten and came back
		draw_circle(p + Vector2(r * 0.75, -r * 0.75), r * 0.55, KL_PLAAT)

func _bord(o: Vector2, cel: float, opzij := false) -> void:
	var tekst := str(int(_b.get("totaal", 0)))
	if _font == null:
		_font = UiThema.laad_font(true)
	var fs := int(maxf(10.0, cel * 1.3))
	var w := _font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x + cel * 1.2
	var r := Rect2(Vector2(o.x + (cellen(_b).x * cel - w) * 0.5, o.y + PAD * cel * 0.6),
		Vector2(w, BORD * cel * 0.85))
	if opzij:
		var x := (cellen(_b, true).x - NAAST - PAD * 0.5) * cel
		r = Rect2(o + Vector2(x + (NAAST * cel - w) * 0.5, PAD * cel), r.size)
	draw_rect(r, KL_BORD)
	draw_rect(r, KL_BORD_D, false, maxf(1.5, cel * 0.12))
	var basis := r.position.y + (r.size.y + _font.get_ascent(fs) - _font.get_descent(fs)) * 0.5
	if Ui.staand():
		basis = r.get_center().y + fs * 0.35       # the digits themselves in the middle
	draw_string(_font, Vector2(r.position.x, basis), tekst, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
		fs, KL_TEKST)
