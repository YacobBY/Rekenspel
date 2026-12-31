class_name UiWolk
extends Button
## A speech bubble on an object or an animal (world.md §5.6).
## One row: pictogram · number · sentence — the pictogram always sits in the
## same bubble as its word or number (HOTEL.md §9), never scattered.
##
## It is a real `Button` and not a panel (I1 finding 1).  A prikbord task card,
## the check-in question and every hotel bubble reach the child through
## `Hits.hotspot_getikt`, and that signal is only wired for a `BaseButton`; as a
## `PanelContainer` the bubble swallowed the tap with its own `mouse_filter` and
## nothing happened — the board was decoration.  Being a Button also gives it
## focus, the keyboard and the pressed sound for free.
##
## A Button lays out no children, so the row lives in a Control anchored to the
## whole rectangle and that row's size becomes this node's `custom_minimum_size`.

const BREED := 290
const BREED_KLEIN := 274
const ZIN_BREED := 228
const ZIN_BREED_KLEIN := 216
const RAND_X := 10       ## the bubble's own padding
const RAND_Y := 6

var icoon_label: Label
var getal_label: Label
var zeg_label: Label
var balk: ProgressBar = null    ## only on a "komt eraan" bubble (`voortgang`)
var knop_label: Label = null    ## the "👀 Volg" pill of a bubble a tap acts on (`knop`)
## Does a tap DO something (a real `tik`)?  Then the bubble looks pressable, like
## every button in the world; otherwise it only speaks: flat, a little
## see-through, and a tap goes straight through it (owner, 2026-09-23: "heel
## veel textboxen die allemaal klikbaar lijken").
var actie := false
var _doos: MarginContainer
var _smal := false

func bouw(o: Dictionary, mt: Dictionary, smal: bool) -> void:
	var soort := str(o.get("klas", ""))
	var kleur := UiThema.WOLK_INFO if not bool(o.get("actie", false)) else UiThema.WIT
	if soort.contains("goed"):
		kleur = UiThema.WOLK_GOED
	elif soort.contains("hulp"):
		kleur = UiThema.WOLK_HULP
	text = ""
	clip_text = false
	actie = bool(o.get("actie", false))
	if actie:
		var sb := UiThema.knop_vlak(kleur, 20)
		sb.corner_radius_bottom_left = 6
		var staten := UiThema.knop_staten(sb)
		for staat in staten:
			add_theme_stylebox_override(staat, staten[staat])
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
	else:
		# the Button itself draws nothing: `_draw()` draws the bubble with its
		# tail as ONE shape, so the tail and the body share one outline
		var vlak := _vel_info()
		for staat in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(staat, vlak)
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vul = Color(kleur, UiThema.INFO_VUL_ALFA)
		resized.connect(queue_redraw)

	_doos = MarginContainer.new()
	_doos.name = "Doos"
	_doos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_doos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_doos.add_theme_constant_override("margin_left", RAND_X)
	_doos.add_theme_constant_override("margin_right", RAND_X)
	_doos.add_theme_constant_override("margin_top", RAND_Y)
	_doos.add_theme_constant_override("margin_bottom", RAND_Y)
	add_child(_doos)

	var rij := HBoxContainer.new()
	rij.name = "Rij"
	rij.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rij.add_theme_constant_override("separation", 6)
	if o.get("voortgang", null) == null:
		_doos.add_child(rij)
	else:
		# the row, and under it a bar that fills while a guest walks in from a
		# room you cannot see (owner, 2026-09-14)
		var kolom := VBoxContainer.new()
		kolom.name = "Kolom"
		kolom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kolom.add_theme_constant_override("separation", 4)
		_doos.add_child(kolom)
		kolom.add_child(rij)
		balk = ProgressBar.new()
		balk.name = "Balk"
		balk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		balk.min_value = 0.0
		balk.max_value = 1.0
		balk.step = 0.001
		balk.show_percentage = false
		balk.custom_minimum_size = Vector2(0, 10)
		balk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		balk.add_theme_stylebox_override("background", UiThema.vlak(UiThema.KURK, 5))
		balk.add_theme_stylebox_override("fill", UiThema.vlak(UiThema.MUNT_D, 5))
		kolom.add_child(balk)
		zet_voortgang(float(o["voortgang"]))

	# A bubble that only speaks says it a size quieter than a button: its
	# pictogram at the size of a button's, its words regular (a `Label`, not the
	# bold of a `Button`) and `INFO_KLEINER` smaller.
	icoon_label = _regel("Icoon", str(o.get("icoon", "")),
		mt["icoon_wolk"] if actie else mt["icoon"])
	rij.add_child(icoon_label)

	getal_label = _regel("Getal", "" if o.get("getal", null) == null else str(o.get("getal")),
		mt["getal"])
	rij.add_child(getal_label)

	zeg_label = _regel("Zeg", str(o.get("tekst", "")),
		mt["wereld"] if actie else UiThema.info_maat(mt["wereld"]))
	zeg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zeg_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	rij.add_child(zeg_label)
	# A bubble whose tap DOES something says so at its right end: the whole
	# bubble is the button, the pill is what tells a child it is one ("👀 Volg"
	# on a "komt eraan" bubble, owner 2026-09-23).
	var knop := str(o.get("knop", ""))
	if not knop.is_empty():
		knop_label = _regel("Knop", knop, mt["wereld"])
		knop_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		knop_label.add_theme_stylebox_override("normal",
			UiThema.vulling(UiThema.vlak(UiThema.ZON, 999, 2, UiThema.WIT), 10, 3))
		rij.add_child(knop_label)
	_smal = smal
	zet_badge(o.get("badge", null))
	tooltip_text = str(o.get("titel", ("%s %s %s" % [icoon_label.text, getal_label.text,
		zeg_label.text]).strip_edges()))

## How many this bubble stands for (2026-12-28: on an upright phone one wish
## bubble for every animal in the room that wants the same): a small round
## number on its top right corner, as a hot button has; `null`, 0 or 1 = none.
var badge_label: Label = null

func zet_badge(n: Variant) -> void:
	var aantal := 0 if n == null else int(n)
	if aantal <= 1:
		if badge_label != null:
			badge_label.visible = false
		return
	if badge_label == null:
		badge_label = Label.new()
		badge_label.name = "Badge"
		badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge_label.add_theme_font_size_override("font_size", UiThema.VLOER)
		badge_label.add_theme_color_override("font_color", UiThema.INKT)
		badge_label.add_theme_stylebox_override("normal",
			UiThema.vulling(UiThema.vlak(UiThema.ZON, 999, 2, UiThema.WIT), 5, 0))
		badge_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		add_child(badge_label)
	badge_label.text = str(aantal)
	badge_label.visible = true
	# inside the bubble's own corner: outside it the number fell off the glass
	# for a bubble at the right edge
	var m := badge_label.get_combined_minimum_size()
	badge_label.offset_left = -m.x - 1.0
	badge_label.offset_right = -1.0
	badge_label.offset_top = -7.0
	badge_label.offset_bottom = -7.0 + m.y

## How big the bubble has to be, asked by `Hits` every placement pass.
##
## Two Godot facts make this a method instead of a minimum size: a `Button`
## computes its minimum in C++ and never asks the script, and a `Label` has no
## font at all until it hangs in a themed tree — measured in `bouw()` the
## sentence is 8 units wide and the bubble collapses to an empty 48 x 48 button.
## Asked here, in the tree, both are true.
func inhoud_maat() -> Vector2:
	if _doos == null or zeg_label == null:
		return Vector2.ZERO
	var breed := ZIN_BREED_KLEIN if _smal else ZIN_BREED
	var f := zeg_label.get_theme_font("font")
	if f != null and not zeg_label.text.is_empty():
		var nodig := f.get_string_size(zeg_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			zeg_label.get_theme_font_size("font_size")).x
		# BOTH sides, always: an autowrapping Label reports its height for the
		# width it happens to have, and a bubble built between two layout passes
		# has none — the board cards came back 441 units tall after "Verder
		# spelen" until this line pinned the height too (architecture.md §4.4).
		# A `Label` with autowrap reports its height for the width it CURRENTLY
		# has, and a bubble built between two layout passes has width 1: one
		# character per line, 375 units for four words — the board cards came
		# back 441 units tall after "Verder spelen".  So the sentence is measured
		# at the width it will really get, that measurement becomes its minimum,
		# and `clip_text` takes the Label's own guess out of the sum (Godot
		# reports height 1 for a clipping autowrap label).  It never actually
		# clips: the minimum below is the height it needs.
		var zin_breed := minf(nodig, float(breed))
		zeg_label.clip_text = true
		zeg_label.custom_minimum_size = Vector2(zin_breed,
			UiThema.wrap_hoogte(zeg_label, zin_breed))
	# the row measures itself, never the size a previous pass handed the button
	custom_minimum_size = Vector2.ZERO
	var nodig_maat := _doos.get_combined_minimum_size()
	# and then it is PINNED: a bubble that `Hits` never got to place (its guest
	# was in another room when it was made) must still be its own content and a
	# real tap target, not a 0 x 0 stylebox blob with the sentence spilling out
	# of it (V1 finding 1).
	custom_minimum_size = Vector2(maxf(nodig_maat.x, UiThema.HOT),
		maxf(nodig_maat.y, UiThema.HOT))
	return nodig_maat

## Pin the size the moment the bubble is in a themed tree, so it is never drawn
## before `Hits` has measured it.
func _ready() -> void:
	inhoud_maat()
	if not Ui.rust_modus() and DisplayServer.get_name() != "headless" and is_inside_tree() and not Engine.is_editor_hint():
		pivot_offset = custom_minimum_size * 0.5
		scale = Vector2(0.9, 0.9)
		modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "modulate:a", 1.0, 0.12)

## How far the guest is, 0..1.
func zet_voortgang(f: float) -> void:
	if balk != null:
		balk.value = clampf(f, 0.0, 1.0)

func _regel(naam: String, tekst: String, maat: int) -> Label:
	var l := Label.new()
	l.name = naam
	l.text = tekst
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", maxi(UiThema.VLOER, maat))
	l.add_theme_color_override("font_color", UiThema.INKT)
	l.visible = not tekst.is_empty()
	return l

## The Button's own box for a bubble that only speaks: nothing at all — no
## face, no edge, no shadow, the same in every state.  The bubble is drawn by
## `_draw()` instead: nothing about it says "press me", because there is
## nothing to press.
func _vel_info() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.bg_color = Color(0, 0, 0, 0)
	return sb

# ------------------------------------------------------------ het staartje

## A speech bubble, not a key (owner, 2026-09-24: "Hints als 'tik op een deur'
## ... lijken erg op bubbeltjes waar interactie voor is").  A bubble that only
## speaks is ONE shape: a light, see-through body with small corners and a thin
## soft outline, and a comic tail that points at what it talks about — the
## trolley, the bowl, the guest.  `Hits` hands it that point after every
## placement (`richt`); the tail is drawn outside the rectangle `Hits` placed,
## so the bubble's size, and with it every placement, stays what it was.
const STAART_VOET := 14.0   ## the width of the tail where it leaves the body
const STAART_MIN := 7.0     ## its length, at least and ...
const STAART_MAX := 16.0    ## ... at most — it points, it never reaches over the thing

var _vul := Color(UiThema.WOLK_INFO, UiThema.INFO_VUL_ALFA)

## Not see-through: a bubble that lies over a sentence instead of over the room.
func ondoorzichtig() -> void:
	var rij := icoon_label.get_parent() as HBoxContainer if icoon_label != null else null
	if rij != null:
		rij.alignment = BoxContainer.ALIGNMENT_CENTER
	if _vul.a < 1.0:
		_vul.a = 1.0
		queue_redraw()
var _doel := Vector2.INF     ## what the tail points at, in this bubble's own units

## Point the tail at `doel` (in this bubble's own coordinates); `Vector2.INF`
## takes it away (the thing lies under the bubble, or there is none).
func richt(doel: Vector2) -> void:
	if actie:
		return
	var had := _doel != Vector2.INF
	var heeft := doel != Vector2.INF
	if had == heeft and (not heeft or _doel.distance_to(doel) <= 0.5):
		return
	_doel = doel
	queue_redraw()

## The tip of the tail in this bubble's own coordinates, `Vector2.INF` when it
## has none (a bubble a tap acts on is a key and has no tail).
func staart_punt() -> Vector2:
	if actie:
		return Vector2.INF
	var st := _staart(Rect2(Vector2.ZERO, size), _ronding())
	return Vector2.INF if st.is_empty() else st["punt"]

func _draw() -> void:
	if actie or size.x < 8.0 or size.y < 8.0:
		return
	var vorm := _vorm()
	if vorm.size() < 3:
		return
	draw_colored_polygon(vorm, _vul)
	var lijn := vorm.duplicate()
	lijn.append(vorm[0])
	draw_polyline(lijn, UiThema.INFO_LIJN, UiThema.INFO_LIJN_DIK, true)

func _ronding() -> float:
	return minf(float(UiThema.INFO_RONDING), minf(size.x, size.y) * 0.5 - 1.0)

## The side of the body that faces the target, where on it the tail starts and
## where it points to: {kant, a, b, punt}, or {} for no tail.  `a` and `b` are
## the foot of the tail in the order the outline walks round (clockwise).
func _staart(r: Rect2, straal: float) -> Dictionary:
	if _doel == Vector2.INF or r.has_point(_doel):
		return {}
	var d := _doel
	var voorbij := {
		"onder": d.y - r.end.y, "boven": r.position.y - d.y,
		"rechts": d.x - r.end.x, "links": r.position.x - d.x,
	}
	var kant := "onder"
	for k in voorbij:
		if float(voorbij[k]) > float(voorbij[kant]):
			kant = k
	var half := STAART_VOET * 0.5
	var horizontaal := kant == "onder" or kant == "boven"
	var lo := (r.position.x if horizontaal else r.position.y) + straal + half
	var hi := (r.end.x if horizontaal else r.end.y) - straal - half
	if lo > hi:
		return {}
	var voet := Vector2.ZERO
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var normaal := Vector2.ZERO
	match kant:
		"onder":
			voet = Vector2(clampf(d.x, lo, hi), r.end.y)
			a = voet + Vector2(half, 0)
			b = voet - Vector2(half, 0)
			normaal = Vector2.DOWN
		"boven":
			voet = Vector2(clampf(d.x, lo, hi), r.position.y)
			a = voet - Vector2(half, 0)
			b = voet + Vector2(half, 0)
			normaal = Vector2.UP
		"rechts":
			voet = Vector2(r.end.x, clampf(d.y, lo, hi))
			a = voet - Vector2(0, half)
			b = voet + Vector2(0, half)
			normaal = Vector2.RIGHT
		_:
			voet = Vector2(r.position.x, clampf(d.y, lo, hi))
			a = voet + Vector2(0, half)
			b = voet - Vector2(0, half)
			normaal = Vector2.LEFT
	var naar := d - voet
	var lang := clampf(naar.length(), STAART_MIN, STAART_MAX)
	var richting := naar.normalized() if naar.length() > 0.01 else normaal
	# never flatter than 45 degrees to its side, so the tip stays well outside
	if richting.dot(normaal) < 0.7071:
		richting = (normaal + (richting - normaal * richting.dot(normaal)).normalized()).normalized()
	return {"kant": kant, "a": a, "b": b, "punt": voet + richting * lang}

## The outline of body and tail, clockwise from the top-left corner.
func _vorm() -> PackedVector2Array:
	var r := Rect2(Vector2.ZERO, size)
	var straal := _ronding()
	var st := _staart(r, straal)
	var kant := str(st.get("kant", ""))
	var p := PackedVector2Array()
	_hoek(p, Vector2(r.position.x + straal, r.position.y + straal), straal, PI, PI * 1.5)
	if kant == "boven":
		p.append_array(PackedVector2Array([st["a"], st["punt"], st["b"]]))
	_hoek(p, Vector2(r.end.x - straal, r.position.y + straal), straal, PI * 1.5, TAU)
	if kant == "rechts":
		p.append_array(PackedVector2Array([st["a"], st["punt"], st["b"]]))
	_hoek(p, Vector2(r.end.x - straal, r.end.y - straal), straal, 0.0, PI * 0.5)
	if kant == "onder":
		p.append_array(PackedVector2Array([st["a"], st["punt"], st["b"]]))
	_hoek(p, Vector2(r.position.x + straal, r.end.y - straal), straal, PI * 0.5, PI)
	if kant == "links":
		p.append_array(PackedVector2Array([st["a"], st["punt"], st["b"]]))
	return p

func _hoek(p: PackedVector2Array, midden: Vector2, straal: float, van: float, tot: float) -> void:
	const STAPPEN := 4
	for i in STAPPEN + 1:
		var hoek := lerpf(van, tot, float(i) / STAPPEN)
		p.append(midden + Vector2(cos(hoek), sin(hoek)) * straal)
