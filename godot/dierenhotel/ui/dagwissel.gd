class_name UiDagwissel
extends Control
## The turn of the day, for a moment over the room (owner 2026-12-15, "extra
## animaties en geluid om het allemaal levendig te laten voelen"): a sun that
## comes up with "☀️ Dag 4" when the morning starts, a moon and a handful of
## stars with "🌙 Avond" when the evening round does.
##
## Decoration only: it catches no finger (`MOUSE_FILTER_IGNORE`), holds no
## state, makes no hotspot and frees itself after `DUUR` seconds.  `Ui` only
## builds it while `World.levendig()` — never under the test runner, never in
## reduced motion.

const DUUR := 2.4
const STERREN := 9

var soort := "dag"       ## "dag" | "avond"
var tekst := ""
var t := 0.0
var _label: Label = null
var _zaad := 1

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func bouw(welke: String, woorden: String, maat: int) -> void:
	soort = welke
	tekst = woorden
	_zaad = woorden.hash() & 0xffff
	_label = Label.new()
	_label.text = woorden
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", maat)
	_label.add_theme_color_override("font_color",
		UiThema.INKT if soort == "dag" else UiThema.WIT)
	_label.add_theme_stylebox_override("normal", UiThema.vulling(UiThema.vlak(
		Color(1.0, 0.97, 0.86, 0.96) if soort == "dag" else Color(0.2, 0.2, 0.42, 0.92),
		999, 0), 22, 10))
	add_child(_label)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)

func _process(delta: float) -> void:
	t += delta
	if t >= DUUR:
		queue_free()
		return
	queue_redraw()
	if _label != null:
		var m := _label.get_combined_minimum_size()
		_label.size = m
		_label.pivot_offset = m * 0.5
		# in with a little bounce, out with a fade
		var erin := clampf(t / 0.35, 0.0, 1.0)
		var s := 0.6 + 0.4 * _terug(erin)
		_label.scale = Vector2(s, s)
		_label.modulate.a = _alfa()
		_label.position = Vector2(size.x * 0.5 - m.x * 0.5, size.y * 0.42 - m.y * 0.5)

## 0 → 1 → 0 over the life of the overlay: quick in, slow out.
func _alfa() -> float:
	return clampf(t / 0.3, 0.0, 1.0) * clampf((DUUR - t) / 0.7, 0.0, 1.0)

## Ease-out-back: a little past 1 and home again.
static func _terug(x: float) -> float:
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)

func _draw() -> void:
	var a := _alfa()
	if a <= 0.0 or size.x < 2.0:
		return
	var op := clampf(t / 1.1, 0.0, 1.0)          # how far the sun or moon has risen
	var op_zacht := 1.0 - pow(1.0 - op, 3.0)
	if soort == "dag":
		# a warm light from below, the sun coming up behind the words
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.86, 0.45, 0.16 * a))
		var zon := Vector2(size.x * 0.5, lerpf(size.y * 1.05, size.y * 0.42, op_zacht))
		var r := minf(size.x, size.y) * 0.2
		for i in 12:
			var hoek := TAU * float(i) / 12.0 + t * 0.5
			var ri := Vector2(cos(hoek), sin(hoek))
			draw_line(zon + ri * r * 1.2, zon + ri * r * (1.55 + 0.1 * sin(t * 5.0 + i)),
				Color(1.0, 0.82, 0.3, 0.55 * a), maxf(3.0, r * 0.09), true)
		draw_circle(zon, r * 1.12, Color(1.0, 0.9, 0.55, 0.35 * a))
		draw_circle(zon, r, Color(1.0, 0.84, 0.36, 0.85 * a))
	else:
		# dusk over the room, a moon and a handful of stars
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.15, 0.4, 0.3 * a))
		var maan := Vector2(size.x * 0.5, lerpf(size.y * 1.05, size.y * 0.42, op_zacht))
		var r := minf(size.x, size.y) * 0.17
		draw_circle(maan, r * 1.15, Color(0.95, 0.95, 1.0, 0.22 * a))
		draw_circle(maan, r, Color(0.98, 0.96, 0.84, 0.9 * a))
		for krater in [Vector3(-0.3, -0.25, 0.2), Vector3(0.28, 0.1, 0.26), Vector3(-0.1, 0.42, 0.14)]:
			draw_circle(maan + Vector2(krater.x, krater.y) * r, r * krater.z,
				Color(0.86, 0.84, 0.72, 0.7 * a))
		var gen := RandomNumberGenerator.new()
		gen.seed = _zaad
		for i in STERREN:
			var p := Vector2(gen.randf_range(0.08, 0.92) * size.x, gen.randf_range(0.06, 0.6) * size.y)
			var fonkel := 0.55 + 0.45 * sin(t * 6.0 + float(i) * 1.7)
			var sr := (2.0 + gen.randf() * 2.5) * (0.7 + 0.3 * fonkel)
			var kl := Color(1.0, 0.97, 0.8, a * fonkel * clampf(t * 2.0 - float(i) * 0.12, 0.0, 1.0))
			draw_line(p - Vector2(sr * 1.8, 0), p + Vector2(sr * 1.8, 0), kl, 1.5, true)
			draw_line(p - Vector2(0, sr * 1.8), p + Vector2(0, sr * 1.8), kl, 1.5, true)
			draw_circle(p, sr * 0.6, kl)
