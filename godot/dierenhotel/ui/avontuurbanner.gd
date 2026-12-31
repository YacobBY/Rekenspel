class_name UiAvontuurBanner
extends Control
## A room of the adventure opens (`Hotel._vier_opening`, 2026-12-28): for a
## moment over the room a warm glow, rays behind the words "🔓 Het zwembad is
## open!" and under them the present, "🎁 5 munten".  On the roof (`feest`) the
## sky goes dark and a firework goes up instead, a little longer; and at the very
## top (`raket`, 2026-12-31) the rocket itself takes off behind the words, with
## the firework where it went.  Several rooms at once share one banner, with
## their pictograms in a row (`iconen`).
##
## Decoration only, like `UiDagwissel`: it catches no finger
## (`MOUSE_FILTER_IGNORE`), holds no state, makes no hotspot and frees itself.
## The hotel only builds it while `World.levendig()`; the room is open, the
## present given and the save written BEFORE it shows.

const DUUR := 3.2
const DUUR_FEEST := 5.2
const DUUR_RAKET := 6.4
const RAKET_WEG := 3.0        ## seconds before the rocket is out of the picture
const NAAM := "AvontuurBanner"
const PIJLEN := 7             ## rockets of the firework
const VONKEN := 14            ## sparks a rocket bursts into
const KLEUREN := [Color("#FFD54A"), Color("#F27BA0"), Color("#7CC4F2"), Color("#8EDB8A"),
	Color("#C6A6F2"), Color("#FFA65A"), Color("#FFF1A8")]

var feest := false
var raket := false
var t := 0.0
var _kop: Label = null
var _rij: Label = null
var _kado: Label = null
var _zaad := 1

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Put the banner on `laag` (the toast layer), under a toast, replacing one
## that still plays.  Returns it.
static func toon(laag: Control, zin: String, kado: String, vuurwerk: bool, maat: int,
		iconen := "", met_raket := false) -> UiAvontuurBanner:
	for kind in laag.get_children():
		if kind is UiAvontuurBanner:
			kind.queue_free()
	var b := UiAvontuurBanner.new()
	b.name = NAAM
	b.raket = met_raket
	b.bouw(zin, kado, vuurwerk, maat, iconen)
	laag.add_child(b)
	laag.move_child(b, 0)
	return b

func bouw(zin: String, kado: String, vuurwerk: bool, maat: int, iconen := "") -> void:
	feest = vuurwerk
	_zaad = zin.hash() & 0xffff
	_kop = _label(zin, maat, UiThema.INKT, Color(1.0, 0.97, 0.86, 0.97))
	add_child(_kop)
	if not iconen.is_empty():
		_rij = _label(iconen, maat + 4, UiThema.INKT, Color(1.0, 0.97, 0.86, 0.97))
		add_child(_rij)
	if not kado.is_empty():
		_kado = _label(kado, maxi(UiThema.VLOER, maat - 6), UiThema.INKT, Color(1.0, 0.86, 0.45, 0.97))
		add_child(_kado)

func duur() -> float:
	return duur_van(feest, raket)

static func duur_van(vuurwerk: bool, met_raket: bool) -> float:
	return DUUR_RAKET if met_raket else (DUUR_FEEST if vuurwerk else DUUR)

## The words of the banner, top down (tests).
func regels() -> Array[String]:
	var uit: Array[String] = []
	for l in [_kop, _rij, _kado]:
		if l != null:
			uit.append((l as Label).text)
	return uit

func _label(tekst: String, maat: int, inkt: Color, vul: Color) -> Label:
	var l := Label.new()
	l.text = tekst
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", maat)
	l.add_theme_color_override("font_color", inkt)
	l.add_theme_stylebox_override("normal", UiThema.vulling(UiThema.vlak(vul, 999, 0), 20, 9))
	return l

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)

func _process(delta: float) -> void:
	t += delta
	if t >= duur():
		queue_free()
		return
	queue_redraw()
	var a := _alfa()
	var erin := clampf(t / 0.35, 0.0, 1.0)
	var s := 0.6 + 0.4 * UiDagwissel._terug(erin)
	# the words never wider than the room part: a long room name on a phone
	var breed := maxf(120.0, size.x - 16.0)
	var y := size.y * 0.36
	for l in [_kop, _rij, _kado]:
		if l == null:
			continue
		var m: Vector2 = l.get_combined_minimum_size()
		var past := minf(1.0, breed / maxf(1.0, m.x))
		l.size = m
		l.pivot_offset = m * 0.5
		l.scale = Vector2(s * past, s * past)
		l.modulate.a = a
		l.position = Vector2(size.x * 0.5 - m.x * 0.5, y - m.y * 0.5)
		y += m.y * past + 8.0

## 0 → 1 → 0 over the life of the banner: quick in, slow out.
func _alfa() -> float:
	return clampf(t / 0.3, 0.0, 1.0) * clampf((duur() - t) / 0.7, 0.0, 1.0)

func _draw() -> void:
	var a := _alfa()
	if a <= 0.0 or size.x < 2.0:
		return
	if raket:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.3, 0.55 * a))
		_vlucht(a)
		_vuurwerk(a, RAKET_WEG - 0.6)
	elif feest:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.3, 0.5 * a))
		_vuurwerk(a, 0.0)
	else:
		_stralen(a)

## A warm glow and turning rays behind the words: a door opens.
func _stralen(a: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.86, 0.45, 0.2 * a))
	var c := Vector2(size.x * 0.5, size.y * 0.36)
	var r := minf(size.x, size.y) * 0.3
	for i in 14:
		var hoek := TAU * float(i) / 14.0 + t * 0.6
		var ri := Vector2(cos(hoek), sin(hoek))
		draw_line(c + ri * r * 0.55, c + ri * r * (1.25 + 0.12 * sin(t * 5.0 + i)),
			Color(1.0, 0.82, 0.3, 0.5 * a), maxf(4.0, r * 0.1), true)
	draw_circle(c, r * 0.62, Color(1.0, 0.92, 0.6, 0.3 * a))

## The rocket of the last room takes off: it shakes on its fire, climbs faster
## and faster behind the words and is gone, and its smoke stays for a moment.
func _vlucht(a: float) -> void:
	var h := minf(size.y * 0.36, 190.0)
	var f := clampf((t - 0.7) / (RAKET_WEG - 0.7), 0.0, 1.0)
	var op := pow(f, 2.2)
	var voet := Vector2(size.x * 0.5 + (2.0 * sin(t * 47.0) if f < 0.4 else 0.0),
		lerpf(size.y - 16.0, -40.0, op))
	for i in 22:                            # the smoke, where the rocket has been
		var y := lerpf(size.y - 4.0, 0.0, float(i) / 21.0)
		if y < voet.y + 14.0 and f < 1.0 and i > 2:
			break
		var oud := clampf(t - 0.7 - (RAKET_WEG - 0.7) * pow(float(i) / 21.0, 1.0 / 2.2), 0.0, 2.2)
		var weg := 1.0 - oud / 2.2
		if weg <= 0.0:
			continue
		var r := (12.0 + 22.0 * (1.0 - weg)) * (1.6 if i < 3 else 1.0)
		for k in 2:
			draw_circle(Vector2(size.x * 0.5 + (k - 0.5) * r * 1.1 + 5.0 * sin(i * 2.3 + k), y), r,
				Color(1.0, 0.98, 0.94, 0.5 * weg * a))
	if f >= 1.0:
		return
	var vlam := h * (0.26 + 0.06 * sin(t * 38.0)) * clampf(t / 0.6, 0.0, 1.0)
	var b := h * UiTorenbeeld.RAKET_BREED * 0.5
	for laag in [[1.0, Color("#FFA65A")], [0.62, Color("#FFE27A")], [0.3, Color("#FFFBEA")]]:
		var d: float = laag[0]
		draw_colored_polygon(PackedVector2Array([voet + Vector2(-b * d, -4.0), voet + Vector2(b * d, -4.0),
			voet + Vector2(b * 0.5 * d, vlam * d * 0.6), voet + Vector2(0.0, vlam * d),
			voet + Vector2(-b * 0.5 * d, vlam * d * 0.6)]), Color(laag[1], a))
	UiTorenbeeld.raket(self, voet, h)

## The top of the hotel: a dusk sky and rockets that go up one after the other
## and burst into a ring of sparks that sink and fade.
func _vuurwerk(a: float, na: float) -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed = _zaad
	for i in PIJLEN:
		var start := 0.25 + float(i) * 0.55 + gen.randf() * 0.2
		var top := Vector2(gen.randf_range(0.14, 0.86) * size.x, gen.randf_range(0.1, 0.5) * size.y)
		var kl: Color = KLEUREN[i % KLEUREN.size()]
		var groot := minf(size.x, size.y) * gen.randf_range(0.14, 0.24)
		var lt := t - na - start
		if lt < 0.0:
			continue
		if lt < 0.45:
			# the rocket climbs: a short bright tail
			var f := lt / 0.45
			var p := Vector2(top.x, lerpf(size.y, top.y, 1.0 - pow(1.0 - f, 2.0)))
			draw_line(p + Vector2(0, 14), p, Color(1.0, 0.95, 0.75, 0.9 * a), 3.0, true)
			continue
		var bt := lt - 0.45
		if bt > 1.5:
			continue
		var uit := 1.0 - pow(1.0 - clampf(bt / 0.7, 0.0, 1.0), 3.0)
		var dof := clampf(1.0 - bt / 1.5, 0.0, 1.0)
		for k in VONKEN:
			var hoek := TAU * float(k) / float(VONKEN) + float(i)
			var p := top + Vector2(cos(hoek), sin(hoek)) * groot * uit + Vector2(0, 26.0 * bt * bt)
			draw_circle(p, 2.0 + 2.5 * dof, Color(kl, a * dof))
			draw_circle(top + Vector2(cos(hoek), sin(hoek)) * groot * uit * 0.55
				+ Vector2(0, 20.0 * bt * bt), 1.5 + 1.5 * dof, Color(1.0, 1.0, 0.9, a * dof * 0.8))
