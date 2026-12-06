class_name FilmBord
extends Control
## De grote klok en de affiche van de Zomerbioscoop, zolang er gespeeld wordt
## (docs/SPELLEN-ONDERZOEK-2026-11.md §A3).
##
## Links de wekker van VOREN (`WekkerKlok`, dezelfde als in de wekkerdienst):
## hij wijst de begintijd van de film aan, en na het goede antwoord draaien de
## wijzers echt vooruit naar de eindtijd.  Er staat GEEN tijd in woorden bij:
## het kind leest de wijzers.  Rechts de affiche met hoe lang de film duurt:
##   * groep 3 en 4: klokjes — een heel klokje is een uur, een half klokje een
##     half uur, een kwart klokje een kwartier (de weg van de grote wijzer);
##   * groep 5: "1 uur 50 min";
##   * groep 5, de tweede kaart: de vlag van de finish en de eindtijd (🏁 22:20).
## Bovenaan de affiche een plaatje van de film (de raket of de vis), zodat je
## ziet welke film het is.  Geen aftelklok.
##
## Het is geen knop: een tik gaat erdoorheen.  `Hits` legt het neer en ruimt het
## op zoals elk ander element van het spel (`kind: "eigen"`); de grootte vraagt
## het het spel elke plaatsing (`meet`).

const KL_PAPIER := Color("#FFF7E4")
const KL_STROOK := Color("#2E3340")      ## the film strip down both sides
const KL_GAATJE := Color("#FFF7E4")
const KL_INKT := Color("#4A3B33")
const KL_PLAAT := Color("#FFFFFF")
const KL_RAND := Color("#7E6255")
const KL_TAART := Color("#F2A541")       ## the part of the clock the minute hand travels
const KL_SCHADUW := Color(0.29, 0.231, 0.2, 0.16)

## The board: a clock `b` wide (and `WekkerKlok.VORM · b` tall), a gap and the
## poster.  Width : height = (1 + GAT + AFFICHE) : VORM.
const GAT := 0.06
const AFFICHE := 0.8
const DRAAI_S := 1.8         ## seconds: the hands turn from the start to the end

var klok: WekkerKlok = null
## What sets the size: `func() -> Vector2`, from the game.
var meet: Callable = Callable()
## What the poster shows: "blokjes" (clocks, groep 3/4), "duur" (groep 5) or
## "eind" (groep 5, the second card: the finish flag and the end time).
var soort := "blokjes"
var blokjes: Array = []          ## minutes per clock: 60, 45, 30 or 15
var tekst := ""                  ## "1 uur 50 min" or "22:20"
var film := 1                    ## 1 the rocket, 2 the fish
## While the film plays the poster is a little cinema of its own: frame
## `film_beeld` (1 … 6, `Modellen.beeld_van`) fills it, so a phone that shows
## the sheet on the roof small still sees the film large.  0 = the poster.
var film_beeld := 0

var _draai_tw: Tween = null
static var _font: Font = null
const Modellen := preload("res://games/film/modellen.gd")

func _init() -> void:
	name = "FilmBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	klok = WekkerKlok.new()
	add_child(klok)
	resized.connect(_leg_uit)

## Width / height of the whole board.
static func verhouding() -> float:
	return (1.0 + GAT + AFFICHE) / WekkerKlok.VORM

## How big `Hits` must lay it down (`hits.gd:_maat_van`).
## `Hits` pins the size it placed me at into `custom_minimum_size` and never
## lays me down smaller than that; the board must be able to shrink (another
## frame, the card that docks), so the pin goes before every measurement.
func inhoud_maat() -> Vector2:
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## The clock shows `t` (minutes since midnight) at once.
func zet_tijd(t: int) -> void:
	_stop_draai()
	@warning_ignore("integer_division")
	klok.zet(t / 60, t % 60)

## The minutes since 12 o'clock the hands show now (the clock's own count).
func getoond() -> float:
	return klok.getoond

## The poster: the clocks of a duration (groep 3/4).
func zet_blokjes(lijst: Array, welke_film: int) -> void:
	soort = "blokjes"
	blokjes = lijst.duplicate()
	tekst = ""
	film = welke_film
	queue_redraw()

## The poster: a duration or an end time in digits (groep 5).
func zet_tekst(welke: String, t: String, welke_film: int) -> void:
	soort = welke
	blokjes = []
	tekst = t
	film = welke_film
	queue_redraw()

## The film on the poster (`n` > 0) or the poster again (0).
func zet_film(n: int) -> void:
	film_beeld = n
	queue_redraw()

## After the right answer: the hands turn forward `minuten` to the end time, a
## real turn of the minute hand per hour.  Headless or in reduced motion they
## are there at once.
func draai(van: int, minuten: int) -> void:
	_stop_draai()
	var eind := van + minuten
	@warning_ignore("integer_division")
	klok.zet(van / 60, van % 60)
	var vanaf := klok.getoond
	@warning_ignore("integer_division")
	klok.uur = eind / 60
	klok.minuut = eind % 60
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		klok.getoond = vanaf + float(minuten)
		klok.queue_redraw()
		return
	_draai_tw = create_tween()
	_draai_tw.tween_method(_zet_getoond, vanaf, vanaf + float(minuten), DRAAI_S) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _zet_getoond(v: float) -> void:
	klok.getoond = v
	klok.queue_redraw()

func _stop_draai() -> void:
	if _draai_tw != null:
		_draai_tw.kill()
		_draai_tw = null

## The clock's rectangle and the poster's, in my own coordinates.
func klok_rect() -> Rect2:
	return Rect2(klok.position, klok.size)

func affiche_rect() -> Rect2:
	var b := klok.size.x
	return Rect2(Vector2(b * (1.0 + GAT), 0.0), Vector2(b * AFFICHE, klok.size.y))

func _leg_uit() -> void:
	var b := minf(size.x / (1.0 + GAT + AFFICHE), size.y / WekkerKlok.VORM)
	b = maxf(8.0, floorf(b))
	klok.position = Vector2.ZERO
	klok.size = WekkerKlok.maat_bij(b)
	klok.queue_redraw()
	queue_redraw()

# ------------------------------------------------------------------ tekenen

func _draw() -> void:
	var r := affiche_rect()
	if r.size.x < 16.0 or r.size.y < 16.0:
		return
	# the poster on the wall: paper with a shadow, a film strip down each side
	draw_rect(Rect2(r.position + Vector2(r.size.x * 0.03, r.size.x * 0.04), r.size), KL_SCHADUW)
	draw_rect(r, KL_PAPIER)
	var strook := maxf(6.0, r.size.x * 0.11)
	for kant in [r.position.x, r.end.x - strook]:
		var x: float = kant
		draw_rect(Rect2(Vector2(x, r.position.y), Vector2(strook, r.size.y)), KL_STROOK)
		var gat := strook * 0.42
		var stap := gat * 2.2
		var y := r.position.y + stap * 0.5
		while y + gat < r.end.y:
			draw_rect(Rect2(Vector2(x + (strook - gat) * 0.5, y), Vector2(gat, gat)), KL_GAATJE)
			y += stap
	draw_rect(r, KL_RAND, false, maxf(1.0, r.size.x * 0.012))
	var binnen := Rect2(r.position + Vector2(strook, 0.0), Vector2(r.size.x - 2.0 * strook, r.size.y))
	if film_beeld > 0:
		_teken_film(binnen)
		draw_rect(r, KL_RAND, false, maxf(1.0, r.size.x * 0.012))
		return
	# the film's picture at the top
	var plaatje := Rect2(binnen.position + Vector2(binnen.size.x * 0.12, binnen.size.y * 0.04),
		Vector2(binnen.size.x * 0.76, binnen.size.y * 0.24))
	_teken_plaatje(plaatje)
	var vak := Rect2(Vector2(binnen.position.x, plaatje.end.y + binnen.size.y * 0.04),
		Vector2(binnen.size.x, binnen.end.y - plaatje.end.y - binnen.size.y * 0.08))
	match soort:
		"blokjes":
			_teken_blokjes(vak)
		"eind":
			_teken_eind(vak)
		_:
			_teken_duur(vak)

## The frame of the film on the poster, as large as fits, on black.
func _teken_film(binnen: Rect2) -> void:
	draw_rect(binnen, KL_STROOK)
	var cel := floorf(minf(binnen.size.x / float(Modellen.BREED),
		binnen.size.y / float(Modellen.HOOG)) * 4.0) / 4.0
	if cel <= 0.0:
		return
	var maat := Vector2(cel * Modellen.BREED, cel * Modellen.HOOG)
	var hoek := binnen.position + (binnen.size - maat) * 0.5
	var beeld := Modellen.beeld_van(film_beeld)
	for j in Modellen.HOOG:
		for i in Modellen.BREED:
			# row 0 is the bottom of the sheet
			var p := hoek + Vector2(cel * i, cel * (Modellen.HOOG - 1 - j))
			draw_rect(Rect2(p, Vector2(cel + 0.5, cel + 0.5)), beeld[j * Modellen.BREED + i])

## Groep 3/4: one clock per part of the duration, stacked; the travelled part
## of each face is filled from 12 o'clock round, as the minute hand goes.
func _teken_blokjes(vak: Rect2) -> void:
	var n := maxi(1, blokjes.size())
	var d := minf(vak.size.x * 0.78, vak.size.y / float(n) * 0.86)
	var stap := vak.size.y / float(n)
	for i in blokjes.size():
		var c := Vector2(vak.get_center().x, vak.position.y + stap * (float(i) + 0.5))
		_teken_taart(c, d * 0.5, float(int(blokjes[i])) / 60.0)

func _teken_taart(c: Vector2, r: float, deel: float) -> void:
	draw_circle(c, r, KL_RAND)
	draw_circle(c, r * 0.88, KL_PLAAT)
	if deel >= 0.999:
		draw_circle(c, r * 0.88, KL_TAART)
	elif deel > 0.0:
		var punten := PackedVector2Array([c])
		var stappen := maxi(4, int(48.0 * deel))
		for s in stappen + 1:
			var a := TAU * deel * float(s) / float(stappen)
			punten.append(c + Vector2(sin(a), -cos(a)) * r * 0.88)
		draw_colored_polygon(punten, KL_TAART)
	# the four quarter marks, and the hand's starting line at 12
	for q in 4:
		var a := TAU * float(q) / 4.0
		var dir := Vector2(sin(a), -cos(a))
		draw_line(c + dir * r * 0.66, c + dir * r * 0.88, KL_RAND, maxf(1.5, r * 0.07), true)
	draw_circle(c, maxf(1.5, r * 0.09), KL_RAND)

## Groep 5: "1 uur" over "50 min", as large as the poster allows.
func _teken_duur(vak: Rect2) -> void:
	var regels := _regels(tekst)
	_teken_regels(vak, regels)

## Groep 5, the second card: the finish flag over the end time.
func _teken_eind(vak: Rect2) -> void:
	var vlag_h := vak.size.y * 0.36
	var vlag := Rect2(Vector2(vak.get_center().x - vlag_h * 0.55, vak.position.y + vlag_h * 0.12),
		Vector2(vlag_h * 1.1, vlag_h * 0.76))
	_teken_vlag(vlag)
	var rest := Rect2(Vector2(vak.position.x, vlag.end.y + vak.size.y * 0.06),
		Vector2(vak.size.x, vak.end.y - vlag.end.y - vak.size.y * 0.06))
	_teken_regels(rest, [tekst])

func _teken_vlag(r: Rect2) -> void:
	# the pole, and a checkered cloth of 4 × 3
	draw_rect(Rect2(Vector2(r.position.x, r.position.y), Vector2(maxf(2.0, r.size.x * 0.08), r.size.y * 1.3)),
		KL_INKT)
	var doek := Rect2(r.position + Vector2(r.size.x * 0.08, 0.0), Vector2(r.size.x * 0.92, r.size.y))
	var cw := doek.size.x / 4.0
	var ch := doek.size.y / 3.0
	for i in 4:
		for j in 3:
			var kl := KL_INKT if (i + j) % 2 == 0 else KL_PLAAT
			draw_rect(Rect2(doek.position + Vector2(cw * i, ch * j), Vector2(cw, ch)), kl)
	draw_rect(doek, KL_INKT, false, maxf(1.0, r.size.x * 0.03))

## "1 uur 50 min" → ["1 uur", "50 min"]; anything else one line.
static func _regels(t: String) -> Array:
	var i := t.find(" uur ")
	if i > 0:
		return [t.substr(0, i + 4), t.substr(i + 5)]
	return [t]

func _teken_regels(vak: Rect2, regels: Array) -> void:
	var f := _letter()
	if f == null or regels.is_empty():
		return
	var n := regels.size()
	var langst := 1.0
	var fs := 64
	for regel in regels:
		langst = maxf(langst, f.get_string_size(str(regel), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var schaal := minf(vak.size.x * 0.9 / langst, vak.size.y / float(n) * 0.8 / float(fs))
	fs = maxi(10, int(floor(float(fs) * schaal)))
	var hoog := f.get_height(fs)
	var top := vak.get_center().y - hoog * float(n) * 0.5
	for k in n:
		var regel := str(regels[k])
		var w := f.get_string_size(regel, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(vak.get_center().x - w * 0.5, top + hoog * float(k) + f.get_ascent(fs)),
			regel, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, KL_INKT)

## The film's picture: the rocket under the moon, or the fish over a wave.
func _teken_plaatje(r: Rect2) -> void:
	var lucht := Color("#3C55A8") if film == 1 else Color("#9AD7F5")
	draw_rect(r, lucht)
	var u := r.size.y / 8.0
	if film == 1:
		draw_circle(r.position + Vector2(r.size.x * 0.78, u * 2.6), u * 1.6, Color("#FFE27A"))
		for s in [Vector2(0.12, 0.25), Vector2(0.4, 0.15), Vector2(0.55, 0.6), Vector2(0.9, 0.75)]:
			draw_rect(Rect2(r.position + Vector2(r.size.x * s.x, r.size.y * s.y), Vector2(u * 0.5, u * 0.5)),
				KL_PLAAT)
		var x := r.position.x + r.size.x * 0.3
		var y := r.position.y + u * 1.4
		draw_rect(Rect2(Vector2(x, y + u), Vector2(u * 1.6, u * 4.2)), Color("#F4F4F4"))
		draw_colored_polygon(PackedVector2Array([Vector2(x, y + u), Vector2(x + u * 0.8, y - u * 0.3),
			Vector2(x + u * 1.6, y + u)]), Color("#E84A4A"))
		draw_circle(Vector2(x + u * 0.8, y + u * 2.5), u * 0.45, Color("#4F86D9"))
		draw_rect(Rect2(Vector2(x - u * 0.6, y + u * 4.0), Vector2(u * 0.6, u * 1.2)), Color("#E84A4A"))
		draw_rect(Rect2(Vector2(x + u * 1.6, y + u * 4.0), Vector2(u * 0.6, u * 1.2)), Color("#E84A4A"))
		draw_rect(Rect2(Vector2(x + u * 0.4, y + u * 5.2), Vector2(u * 0.8, u * 1.0)), Color("#FF8A3D"))
	else:
		draw_rect(Rect2(r.position + Vector2(0.0, r.size.y * 0.55), Vector2(r.size.x, r.size.y * 0.45)),
			Color("#2E86C8"))
		draw_circle(r.position + Vector2(r.size.x * 0.82, u * 2.0), u * 1.2, Color("#FFD23F"))
		var c := r.position + Vector2(r.size.x * 0.45, r.size.y * 0.42)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 3.4, -u * 1.3), c + Vector2(-u * 2.0, 0.0),
			c + Vector2(-u * 3.4, u * 1.3)]), Color("#F26B1D"))
		var lijf := PackedVector2Array()
		for s in 20:
			var a := TAU * float(s) / 20.0
			lijf.append(c + Vector2(cos(a) * u * 2.2, sin(a) * u * 1.3))
		draw_colored_polygon(lijf, Color("#FF8A3D"))
		draw_circle(c + Vector2(u * 1.2, -u * 0.35), u * 0.3, KL_STROOK)
	draw_rect(r, KL_RAND, false, maxf(1.0, r.size.x * 0.02))

static func _letter() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
	return _font
