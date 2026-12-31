class_name BordVlak
extends Control
## The large picture of a tall game (`BordSpel`, 2026-12-31): drawn flat over the
## room part, and — unlike the boards of before — a picture the child can ACT in:
## tap a thing in it, or take hold of a thing and slide it.
##
## A game extends this and overrides:
##   _teken(vak)     draw everything (`p` = the params, `vak` = Rect2 of the paper)
##   _doelen(vak)    what can be tapped now: [{id, vak: Rect2, waarde}], or []
##   _grepen(vak)    what can be slid now: [{id, vak: Rect2, los?: bool}], or []
##   _schuif(id, punt, van)   grip `id` is held, pressed at `van`, now at `punt`:
##                   return the value it stands for (null = nothing yet)
## A grip answers from the first touch (a water level, a corner on a wall); with
## `los: true` only once the finger moved — a wheel, whose rows are targets too: a
## short press on them is a tap.
##
## Everything is in local units of the board.  Targets are drawn by the game as
## large as they are; the finger gets at least VINGER units round each centre
## (never reaching into a neighbour: the NEAREST centre wins).  It is not a set of
## hotspots on purpose: forty floors of a lift shaft are one thing for `Hits`.

const VINGER := 48.0

## The child tapped target `id` with value `waarde`.
signal getikt(id: String, waarde)
## A slide goes on (`klaar` false) or was let go (`klaar` true).
signal geschoven(id: String, waarde, klaar: bool)

var p: Dictionary = {}
var meet := Callable()            ## func() -> Vector2: the size the game gives it
var mag := Callable()             ## func() -> bool: may the child act now
var _houdt := ""                  ## the grip in the hand
var _van := Vector2.ZERO
var _los := false                 ## it answers only once the finger moved
var _laatste_waarde = null
const VEEG := 9.0                 ## units before a press on a loose grip is a slide

func _init() -> void:
	name = "Bord"
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	add_child(Sluier.new())

## While the animal of the turn naps (`UiDutje`) dusk falls over the whole
## picture, with a moon and a few z's: every board draws its own animal and none
## of them lay down, so a child tapped on in a picture that looked wide awake.
class Sluier extends Control:
	var _a := 0.0
	var _t := 0.0
	func _init() -> void:
		name = "Sluier"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		z_index = 1
	func _process(delta: float) -> void:
		var doel := 1.0 if Ui.dutje.slaapt() else 0.0
		if _a == doel and doel == 0.0:
			return
		_a = move_toward(_a, doel, delta * 3.0)
		_t += delta if World.levendig() else 0.0
		queue_redraw()
	func _draw() -> void:
		if _a <= 0.0:
			return
		var o := get_parent_control().size
		draw_rect(Rect2(Vector2.ZERO, o), Color(0.11, 0.13, 0.32, 0.46 * _a))
		var m := Vector2(o.x - 34.0, 32.0)
		draw_circle(m, 19.0, Color(1.0, 0.93, 0.7, 0.95 * _a))
		draw_circle(m + Vector2(8.0, -5.0), 16.0, Color(0.27, 0.3, 0.5, _a))
		var f := UiThema.laad_font(true)
		for i in 3:
			var h := fposmod(_t * 0.35 + float(i) / 3.0, 1.0) if _t > 0.0 else float(i) / 3.0
			draw_string(f, m + Vector2(-30.0 - 20.0 * h, 26.0 - 26.0 * h), "z", HORIZONTAL_ALIGNMENT_LEFT, -1,
				14 + int(12.0 * h), Color(1, 1, 1, _a * (1.0 - h * 0.6)))

func inhoud_maat() -> Vector2:
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

func zet(params: Dictionary) -> void:
	p = params.duplicate(true)
	queue_redraw()

func vak() -> Rect2:
	return Rect2(Vector2.ZERO, size)

# ------------------------------------------------------- wat een spel invult

func _teken(_vak: Rect2) -> void:
	pass

func _doelen(_vak: Rect2) -> Array:
	return []

func _grepen(_vak: Rect2) -> Array:
	return []

func _schuif(_id: String, _punt: Vector2, _van_punt: Vector2):
	return null

# ---------------------------------------------------------------- de vinger

func doelen() -> Array:
	return _doelen(vak())

## The target under the finger: inside its picture, else the nearest whose centre
## is within half a finger; null for a tap beside everything.
func doel_bij(punt: Vector2):
	var beste = null
	var af := INF
	for d in doelen():
		var r: Rect2 = d["vak"]
		var ruim := r.grow_individual(maxf(0.0, (VINGER - r.size.x) * 0.5),
			maxf(0.0, (VINGER - r.size.y) * 0.5), maxf(0.0, (VINGER - r.size.x) * 0.5),
			maxf(0.0, (VINGER - r.size.y) * 0.5))
		if not ruim.has_point(punt):
			continue
		var a := 0.0 if r.has_point(punt) else r.get_center().distance_to(punt)
		if a < af:
			af = a
			beste = d
	return beste

func _gui_input(e: InputEvent) -> void:
	# touch comes in as an emulated mouse press too (project setting): one path
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		if m.pressed:
			druk(m.position)
		else:
			laat_los(m.position)
		accept_event()
	elif e is InputEventMouseMotion and _houdt != "":
		sleep((e as InputEventMouseMotion).position)
		accept_event()

func druk(punt: Vector2) -> void:
	if mag.is_valid() and not mag.call():
		return
	for g in _grepen(vak()):
		if (g["vak"] as Rect2).grow(10.0).has_point(punt):
			_houdt = str(g["id"])
			_van = punt
			_los = bool(g.get("los", false))
			_laatste_waarde = null
			sleep(punt)
			return
	_tik(punt)

func _tik(punt: Vector2) -> void:
	var d = doel_bij(punt)
	if d != null:
		getikt.emit(str(d["id"]), d.get("waarde", d["id"]))

func sleep(punt: Vector2) -> void:
	if _houdt == "":
		return
	if _los:
		if punt.distance_to(_van) < VEEG:
			return
		_los = false
	var w = _schuif(_houdt, punt, _van)
	if w != null and str(w) != str(_laatste_waarde):
		_laatste_waarde = w
		geschoven.emit(_houdt, w, false)

func laat_los(punt: Vector2) -> void:
	if _houdt == "":
		return
	if _los:
		_houdt = ""
		_tik(punt)
		return
	sleep(punt)
	var id := _houdt
	_houdt = ""
	if _laatste_waarde != null:
		geschoven.emit(id, _laatste_waarde, true)

## Is grip `id` in the hand right now?
func houdt(id: String) -> bool:
	return _houdt == id

## A test (and nothing else) slides grip `id` from `van` to `naar`, in five moves.
func proef_schuif(id: String, van: Vector2, naar: Vector2) -> bool:
	druk(van)
	if _houdt != id:
		_houdt = ""
		return false
	for j in range(1, 6):
		sleep(van.lerp(naar, float(j) / 5.0))
	laat_los(naar)
	return true

## A test (and nothing else) taps target `id` as a finger does.
func proef_tik(id: String) -> bool:
	for d in doelen():
		if str(d["id"]) == id:
			druk((d["vak"] as Rect2).get_center())
			laat_los((d["vak"] as Rect2).get_center())
			return true
	return false

# --------------------------------------------------------------- het tekenen

func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0 or p.is_empty():
		return
	_teken(vak())

## The hotel's bold, as its buttons have: thin numbers got lost in a full picture.
func letter() -> Font:
	var f := UiThema.laad_font(true)
	return f if f != null else ThemeDB.fallback_font

## Text with its middle on `mid`; never under 12 units high.
func tekst(mid: Vector2, zin: String, maat: float, kl: Color, omlijn := Color.TRANSPARENT) -> void:
	var f := letter()
	var m := int(maxf(12.0, maat))
	var b := f.get_string_size(zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m)
	var o := mid + Vector2(-b.x * 0.5, (f.get_ascent(m) - f.get_descent(m)) * 0.5)
	if omlijn.a > 0.0:
		draw_string_outline(f, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m, maxi(3, int(m / 4.0)), omlijn)
	draw_string(f, o, zin, HORIZONTAL_ALIGNMENT_LEFT, -1, m, kl)

func tekst_breed(zin: String, maat: float) -> float:
	return letter().get_string_size(zin, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(12.0, maat))).x

## A rounded card.
func paneel(r: Rect2, kl: Color, rond := 10.0, rand := Color.TRANSPARENT, dik := 2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = kl
	s.set_corner_radius_all(int(minf(rond, minf(r.size.x, r.size.y) * 0.5)))
	if rand.a > 0.0:
		s.border_color = rand
		s.set_border_width_all(dik)
	draw_style_box(s, r)

## A guest or an animal as the hotel draws it, its feet in the middle on `voet`,
## `hoog` units high (whole steps of the baker, so it stays sharp).
func dier(gast_id: String, voet: Vector2, hoog: float, pose := "rust", spiegel := false) -> void:
	var g := State.gast_van(gast_id)
	var kind := str(g.get("kind", "hond")) if not g.is_empty() else gast_id
	var acc = g.get("accessoires", []) if not g.is_empty() else []
	_plaat(Art.dier(kind, pose, 6, acc), voet, hoog, spiegel)

## A voxel model of the baker the same way.
func model(naam: String, voet: Vector2, hoog: float, params := {}, spiegel := false) -> void:
	_plaat(World.plaat(naam, 6, params, 0), voet, hoog, spiegel)

func _plaat(pl, voet: Vector2, hoog: float, spiegel: bool) -> void:
	if pl == null:
		return
	var f := hoog / float(pl.h)
	var m := Vector2(pl.w, pl.h) * f
	var r := Rect2(voet - Vector2(m.x * 0.5, m.y), m)
	if spiegel:
		# a negative width flips the picture IN its place (the corner stays)
		r = Rect2(r.position, Vector2(-m.x, m.y))
	draw_texture_rect(pl.tex, r, false)
