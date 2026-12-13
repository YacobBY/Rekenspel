class_name MachineBord
extends Control
## De gekke wasmachine, groot in beeld (`kind: "eigen"`, games-g-machine.md §2).
##
## Left the machine: a funnel on top (IN) with the number of socks that goes
## in, the body with its round door, a sign with the RULE on top of the body
## ("?" until the right answer) and the basket in front (UIT).  Right a table
## of three slips, the machine's own memory: the two examples (`3 → 21`,
## `5 → 35`) and the question (`8 → ?`, or `? → 56` when the child turns the
## machine round).  Everything is drawn: socks and arrows are shapes, only the
## numbers are text, so no glyph can go missing.
##
## A miss: the machine wobbles for a moment, the same to both sides, and
## nothing comes out (`wiebel`).  Right: the drum turns, the sign shows the
## rule and the question's slip gets its number (`draai_af`).

const VERHOUDING := 1.35      ## width / height
const DRAAI_S := 1.6          ## the drum turns this long after the right answer
const WIEBEL_S := 0.5

const KL_PAPIER := Color("#F4FAFB")
const KL_RAND := Color("#8FB8C2")
const KL_KAST := Color("#FFFFFF")
const KL_KAST_D := Color("#B9CDD3")
const KL_DEUR := Color("#BFE6F2")
const KL_RING := Color("#7E97A0")
const KL_SOP := Color("#E6F6FB")
const KL_BORD := Color("#FFE9A8")
const KL_BORD_D := Color("#C9A03D")
const KL_BRIEF := Color("#FFFFFF")
const KL_VRAAG := Color("#FFF6D6")
const KL_TEKST := Color("#24343A")
const KL_PIJL := Color("#5C7780")
const SOKKEN := [Color("#F08A8A"), Color("#7FC7E8"), Color("#9BD88A"), Color("#F6C35B"),
	Color("#C49BE6")]

## What the size is: `func() -> Vector2`, from the game.
var meet: Callable = Callable()
## 0 … 1: how far the drum has turned after the right answer.
var draai := 0.0:
	set(w):
		draai = clampf(w, 0.0, 1.0)
		queue_redraw()
## 0 … 1: the wobble of a miss (symmetric, it never leans to a side).
var wiebel_t := 0.0:
	set(w):
		wiebel_t = clampf(w, 0.0, 1.0)
		queue_redraw()

var _b: Dictionary = {}
var _klaar := false
var _tw: Tween = null
var _font: Font = null

func _init() -> void:
	name = "MachineBord"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

## How large `Hits` must put it down (`hits.gd:_maat_van`).
func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## Show this turn (`MachineBeurt.maak`); `klaar` shows the answer at once (a
## reload after the right answer).
func zet(beurt: Dictionary, klaar := false) -> void:
	_b = beurt.duplicate(true)
	_klaar = klaar
	draai = 1.0 if klaar else 0.0
	if meet.is_valid():
		var m: Variant = meet.call()
		if m is Vector2:
			size = m
	queue_redraw()

## The right answer: the drum turns, the rule and the number appear.
func draai_af() -> void:
	_klaar = true
	_stop_tw()
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		draai = 1.0
		return
	_tw = create_tween()
	_tw.tween_property(self, "draai", 1.0, DRAAI_S).from(0.0)

## A miss: a short wobble, the same to both sides; nothing comes out.
func wiebel() -> void:
	_stop_tw()
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		wiebel_t = 0.0
		return
	_tw = create_tween()
	_tw.tween_property(self, "wiebel_t", 1.0, WIEBEL_S).from(0.0)
	_tw.tween_callback(func() -> void: wiebel_t = 0.0)

## A tween cut off (the right answer right after a miss) leaves no wobble
## behind: the machine stands straight while it turns (review 2026-12-11).
func _stop_tw() -> void:
	if _tw != null:
		_tw.kill()
		_tw = null
	wiebel_t = 0.0

# ------------------------------------------------------------- wat er staat

## The three slips as text (the tests read them): the examples, then the
## question with `?` where the answer goes until it is right.
func rijen() -> Array:
	if _b.is_empty():
		return []
	var uit: Array = []
	for p in _b["voorbeelden"]:
		uit.append("%d ▸ %d" % [int(p[0]), int(p[1])])
	var c := str(int(_b["in"]))
	var u := str(int(_b["uit"]))
	if not _klaar:
		if str(_b["vraag"]) == "in":
			c = "?"
		else:
			u = "?"
	uit.append("%s ▸ %s" % [c, u])
	return uit

## The sign on the machine: "?" until the right answer, then the rule.
func bord_tekst() -> String:
	if _b.is_empty():
		return ""
	return MachineBeurt.regel_bord(_b) if _klaar else "?"

func klaar() -> bool:
	return _klaar

# ------------------------------------------------------------- tekenen

func _draw() -> void:
	if _b.is_empty() or size.x < 8.0 or size.y < 8.0:
		return
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), KL_PAPIER)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), KL_RAND, false, maxf(2.0, w * 0.006))
	# the wobble: left, right, left, right, still — never a lean to one side
	var dx := sin(wiebel_t * TAU * 3.0) * w * 0.012 * (1.0 - wiebel_t)
	var kast := Rect2(w * 0.07 + dx, h * 0.30, w * 0.40, h * 0.56)
	_teken_trechter(kast)
	_teken_kast(kast)
	_teken_bak(kast)
	_teken_tabel(Rect2(w * 0.53, h * 0.08, w * 0.43, h * 0.84))

func _teken_trechter(kast: Rect2) -> void:
	var mid := kast.position.x + kast.size.x * 0.5
	var top := size.y * 0.05
	var bodem := kast.position.y
	var breed := kast.size.x * 0.62
	var smal := kast.size.x * 0.18
	var pts := PackedVector2Array([Vector2(mid - breed * 0.5, top + (bodem - top) * 0.35),
		Vector2(mid + breed * 0.5, top + (bodem - top) * 0.35), Vector2(mid + smal * 0.5, bodem),
		Vector2(mid - smal * 0.5, bodem)])
	draw_colored_polygon(pts, KL_KAST_D)
	# the number that goes in, on a tag over the funnel
	var tag := Rect2(mid - breed * 0.38, top, breed * 0.76, (bodem - top) * 0.42)
	var c := "?" if (str(_b["vraag"]) == "in" and not _klaar) else str(int(_b["in"]))
	_label(tag, c, KL_BRIEF)
	_sok(Vector2(tag.position.x - tag.size.y * 0.55, tag.get_center().y), tag.size.y * 0.42, 0)

func _teken_kast(kast: Rect2) -> void:
	draw_rect(Rect2(kast.position + Vector2(4, 5), kast.size), Color(0, 0, 0, 0.12))
	draw_rect(kast, KL_KAST)
	draw_rect(kast, KL_KAST_D, false, maxf(2.0, kast.size.x * 0.02))
	# the sign with the rule on the control strip
	var bord := Rect2(kast.position.x + kast.size.x * 0.12, kast.position.y + kast.size.y * 0.04,
		kast.size.x * 0.76, kast.size.y * 0.2)
	_label(bord, bord_tekst(), KL_BORD, KL_BORD_D)
	# the door with the socks going round
	var mid := Vector2(kast.get_center().x, kast.position.y + kast.size.y * 0.62)
	var r := minf(kast.size.x, kast.size.y) * 0.3
	draw_circle(mid, r * 1.12, KL_RING)
	draw_circle(mid, r, KL_DEUR)
	var hoek := draai * TAU * 3.0
	for i in 5:
		var a := hoek + TAU * float(i) / 5.0
		var p := mid + Vector2(cos(a), sin(a)) * r * 0.55
		_sok(p, r * 0.28, i)
	if draai > 0.0 and draai < 1.0:
		for i in 6:
			var a := -hoek * 0.7 + TAU * float(i) / 6.0
			draw_circle(mid + Vector2(cos(a), sin(a)) * r * 0.82, r * 0.1, KL_SOP)

func _teken_bak(kast: Rect2) -> void:
	# the basket in front: what came out (only after the right answer)
	var bak := Rect2(kast.position.x + kast.size.x * 0.18, kast.end.y + size.y * 0.015,
		kast.size.x * 0.64, size.y * 0.11)
	var u := "?" if (str(_b["vraag"]) == "uit" and not _klaar) else str(int(_b["uit"]))
	if not _klaar and str(_b["vraag"]) == "uit":
		u = ""
	_label(bak, u, Color("#E9D2B0"), Color("#A9825A"))
	if _klaar and draai >= 1.0:
		_sok(Vector2(bak.end.x + bak.size.y * 0.5, bak.get_center().y), bak.size.y * 0.4, 2)

func _teken_tabel(vak: Rect2) -> void:
	var rij_h := vak.size.y / 3.0
	var lijst := rijen()
	for i in lijst.size():
		var r := Rect2(vak.position.x, vak.position.y + rij_h * float(i) + rij_h * 0.1,
			vak.size.x, rij_h * 0.8)
		var vraag := i == 2
		draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.1))
		draw_rect(r, KL_VRAAG if vraag else KL_BRIEF)
		draw_rect(r, KL_BORD_D if vraag else KL_RAND, false, maxf(2.0, r.size.y * (0.05 if vraag else 0.03)))
		var delen := str(lijst[i]).split(" ▸ ")
		var links := Rect2(r.position.x + r.size.x * 0.04, r.position.y, r.size.x * 0.36, r.size.y)
		var rechts := Rect2(r.position.x + r.size.x * 0.6, r.position.y, r.size.x * 0.36, r.size.y)
		_tekst(links, delen[0] if delen.size() > 0 else "")
		_tekst(rechts, delen[1] if delen.size() > 1 else "")
		_pijl(Vector2(r.position.x + r.size.x * 0.42, r.get_center().y),
			Vector2(r.position.x + r.size.x * 0.58, r.get_center().y), r.size.y * 0.12)

func _pijl(a: Vector2, b: Vector2, dik: float) -> void:
	draw_line(a, b - Vector2(dik * 1.4, 0), KL_PIJL, maxf(2.0, dik * 0.6))
	draw_colored_polygon(PackedVector2Array([b, b + Vector2(-dik * 2.0, -dik * 1.3),
		b + Vector2(-dik * 2.0, dik * 1.3)]), KL_PIJL)

## A sock: a leg and a foot, in one of five colours.
func _sok(p: Vector2, s: float, i: int) -> void:
	var kl: Color = SOKKEN[posmod(i + int(_b.get("k", 0)), SOKKEN.size())]
	draw_rect(Rect2(p + Vector2(-s * 0.35, -s), Vector2(s * 0.7, s * 1.4)), kl)
	draw_rect(Rect2(p + Vector2(-s * 0.35, s * 0.1), Vector2(s * 1.2, s * 0.6)), kl)
	draw_rect(Rect2(p + Vector2(-s * 0.35, -s), Vector2(s * 0.7, s * 0.3)), kl.lightened(0.45))

func _label(r: Rect2, tekst: String, kl: Color, rand := KL_RAND) -> void:
	draw_rect(r, kl)
	draw_rect(r, rand, false, maxf(1.5, r.size.y * 0.06))
	_tekst(r, tekst)

func _tekst(r: Rect2, tekst: String) -> void:
	if tekst.is_empty():
		return
	if _font == null:
		_font = UiThema.laad_font(true)
		if _font == null:
			_font = ThemeDB.fallback_font
	if _font == null:
		return
	var fs := maxi(10, int(r.size.y * 0.66))
	var w := _font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while w > r.size.x * 0.92 and fs > 8:
		fs -= 1
		w = _font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var hoog := _font.get_ascent(fs) - _font.get_descent(fs)
	draw_string(_font, Vector2(r.get_center().x - w * 0.5,
		r.get_center().y + hoog * 0.5 - _font.get_descent(fs) * 0.15),
		tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_TEKST)
