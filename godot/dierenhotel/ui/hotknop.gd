class_name UiHotKnop
extends Button
## A hotspot button: pictogram, word, and optionally a waiting badge.
##
## Never a lone pictogram (HOTEL.md §9), never under 48 × 48 units (44 only
## below a 360 unit frame, world.md §6.5), and its label never below 12 px —
## the floor lives here, not in a stylesheet a game could escape.

var badge_label: Label = null
## A drawn pictogram is this many times the font size wide (an emoji is about
## 1.2 em including its own margin).
const BEELD_MAAT := 1.25
var _icoon := ""
var _label := ""
## `puls`: the button asks to be pressed — the bell in the morning, the thing a
## tapped wish points at (owner, 2026-09-23).  Seconds; -1 for as long as it
## stands, 0 not at all.
var puls := 0.0
var _puls_tw: Tween = null

func _ready() -> void:
	pressed.connect(_op_getikt)
	# the pulse grows from the middle, whatever size `Hits` hands the button
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	if not is_zero_approx(puls):
		_start_puls()

## A gentle breath, a little bigger and back, with a rest in between — never a
## blink.  Nothing moves in reduced motion (the `!` badge still says it).
func _start_puls() -> void:
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	_stop_puls()
	pivot_offset = size * 0.5
	_puls_tw = create_tween().set_loops()
	# a tile breathes five units a side, whatever its width: two beside each other
	# never touch, and one as wide as the phone stays on the glass
	var groei := 1.09 if not is_tegel() else 1.0 + 8.0 / maxf(80.0, _tegel.x)
	_puls_tw.tween_property(self, "scale", Vector2(groei, groei), 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_puls_tw.tween_property(self, "scale", Vector2.ONE, 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_puls_tw.tween_interval(0.5)
	if puls > 0.0:
		get_tree().create_timer(puls).timeout.connect(_stop_puls)

func _stop_puls() -> void:
	if _puls_tw != null:
		_puls_tw.kill()
		_puls_tw = null
	if is_inside_tree():
		scale = Vector2.ONE

## Whether the button is asking to be pressed right now (for the tests, which
## run headless and so never see the movement itself).
func pulseert() -> bool:
	return not is_zero_approx(puls)

func _op_getikt() -> void:
	_stop_puls()
	puls = 0.0
	if not Ui.rust_modus() and DisplayServer.get_name() != "headless" and is_inside_tree():
		pivot_offset = size * 0.5
		scale = Vector2(0.92, 0.92)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func bouw(o: Dictionary, mt: Dictionary, tap: int) -> void:
	theme_type_variation = "Hotknop"
	_icoon = str(o.get("icoon", ""))
	_label = str(o.get("label", ""))
	text = ("%s %s" % [_icoon, _label]).strip_edges()
	tooltip_text = str(o.get("titel", _label))
	custom_minimum_size = Vector2(tap, tap)
	clip_text = false
	add_theme_font_size_override("font_size", mt["wereld"])
	# A drawn pictogram where no emoji exists (the stairs' sign carried one until
	# 2026-10-01): as wide as an emoji of this size, left of the word with an
	# emoji's space.
	var beeld = o.get("beeld", null)
	if beeld is Texture2D:
		icon = beeld
		expand_icon = false
		add_theme_constant_override("icon_max_width", int(round(float(mt["wereld"]) * BEELD_MAAT)))
	focus_mode = Control.FOCUS_ALL
	zet_badge(o.get("badge", null))
	puls = float(o.get("puls", 0.0))
	_tap = tap
	_letter = int(mt["wereld"])
	_met_icoon = (o.get("data", {}) as Dictionary).get("beeld") is Texture2D

func icoon() -> String:
	return _icoon

# ------------------------------------------------------- een tegel (staand)

## On an upright phone the hotel's game entries stand as tiles in the panel
## under the room (`Hits._leg_paneel`): a picture of the THING the game hangs on
## — two games can share a pictogram, never a thing — and its word, beside it in
## a wide tile and under it in a narrow one.  Called every pass, so it only
## works when the cell or the picture changed.
var _tap := 48
var _letter := 14
var _tegel := Vector2.ZERO
var _tegel_beeld: Texture2D = null
var _tegel_letter := 0
## A tile with a picture of its own (`data.beeld`) keeps its pictogram as well:
## the picture says who, the pictogram what ("👪 Boef").
var _met_icoon := false
var _plaatje: TextureRect = null
var _stempel: Label = null

func is_tegel() -> bool:
	return _tegel != Vector2.ZERO

## The biggest letter with which no word of this tile is broken (a word never is):
## `Hits` takes the smallest over the panel, so all tiles are written alike.
func tegel_letter(maat: Vector2, met_beeld: bool) -> int:
	if theme_type_variation == &"KnopActief":
		return 24            # "➕ Rekenen" has the panel to itself
	var letter := 18
	var f := get_theme_font("font")
	if f == null:
		return letter
	var vrij := maat.x - 14.0
	if met_beeld and _naast(maat):
		vrij -= _beeld_kant(maat) + 4.0
	while letter > UiThema.VLOER:
		var past := true
		for w in _label.split(" ", false):
			past = past and f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x <= vrij
		if past:
			break
		letter -= 1
	return letter

## A low wide tile has its word beside the picture, every other one under it.
static func _naast(maat: Vector2) -> bool:
	return maat.y < 84.0 and maat.x >= 150.0

func zet_tegel(maat: Vector2, beeld: Texture2D, letter: int) -> void:
	if maat == _tegel and beeld == _tegel_beeld and letter == _tegel_letter:
		return
	_tegel = maat
	_tegel_beeld = beeld
	_tegel_letter = letter
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_size_override("font_size", letter)
	if _plaatje == null:
		_plaatje = TextureRect.new()
		_plaatje.name = "Beeld"
		_plaatje.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_plaatje.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_plaatje.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_plaatje.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(_plaatje)
	_plaatje.visible = beeld != null
	_plaatje.texture = beeld
	# the pictogram as well, small in the corner: it is what marks the thing in the
	# room (`Spot.pip`), and toy blocks or a window do not say marbles or a balloon
	if _stempel == null:
		_stempel = Label.new()
		_stempel.name = "Stempel"
		_stempel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stempel.position = Vector2(8.0, 4.0)
		_stempel.add_theme_font_size_override("font_size", 17)
		add_child(_stempel)
	_stempel.visible = beeld != null and not _met_icoon
	_stempel.text = _icoon
	var links := 6
	var boven := 4
	text = ("%s %s" % [_icoon, _label]).strip_edges()
	if beeld != null:
		var hoog := maat.y - UiThema.KNOP_LIP
		if not _met_icoon:
			text = _label
		if _naast(maat):
			var kant := _beeld_kant(maat)
			_plaatje.position = Vector2(6.0, (hoog - kant) * 0.5)
			_plaatje.size = Vector2(kant, kant)
			links = int(kant) + 10
		else:
			# room for the word under it, two lines when it has two that do not fit
			var f := get_theme_font("font")
			var regels := 1
			if f != null and f.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x > maat.x - 14.0:
				regels = 2
			var kant := maxf(20.0, hoog - regels * letter * 1.4 - 10.0)
			_plaatje.position = Vector2(6.0, 5.0)
			_plaatje.size = Vector2(maat.x - 12.0, kant)
			boven = int(kant) + 4
	if theme_type_variation == &"Hotknop":
		var staten := UiThema.knop_staten(UiThema.vulling(
			UiThema.knop_vlak(UiThema.WIT, 18), links, boven, 6, 4))
		for toestand in staten:
			add_theme_stylebox_override(toestand, staten[toestand])
	custom_minimum_size = maat
	size = maat
	if badge_label != null:
		_badge_op(Vector2(-28, 6))
	if pulseert():
		_start_puls()            # over again, now that the width is known

## The side of the picture in a wide tile.
static func _beeld_kant(maat: Vector2) -> float:
	return minf(maat.y - UiThema.KNOP_LIP - 8.0, maat.x * 0.36)

func geen_tegel() -> void:
	_tegel = Vector2.ZERO
	_tegel_beeld = null
	if _plaatje != null:
		_plaatje.visible = false
	if _stempel != null:
		_stempel.visible = false
	_badge_in = false
	autowrap_mode = TextServer.AUTOWRAP_OFF
	text = ("%s %s" % [_icoon, _label]).strip_edges()
	add_theme_font_size_override("font_size", _letter)
	for toestand in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		remove_theme_stylebox_override(toestand)
	custom_minimum_size = Vector2(_tap, _tap)
	size = Vector2.ZERO
	if badge_label != null:
		_badge_op(Vector2(-6, -6))

## At the right edge of the glass half of the badge fell off it: there it hangs
## inside the button's corner.
func badge_binnen(aan: bool) -> void:
	if badge_label == null or aan == _badge_in:
		return
	_badge_in = aan
	_badge_op(Vector2(-18, -6) if aan else Vector2(-6, -6))

var _badge_in := false

## The badge's corner, counted from the button's own top right corner.
func _badge_op(van_hoek: Vector2) -> void:
	var m := badge_label.get_combined_minimum_size()
	badge_label.offset_left = van_hoek.x
	badge_label.offset_top = van_hoek.y
	badge_label.offset_right = van_hoek.x + m.x
	badge_label.offset_bottom = van_hoek.y + m.y

## `badge` is the waiting-guest counter; `null` or 0 hides it.
func zet_badge(n: Variant) -> void:
	var tekst := "" if n == null else str(n)
	if tekst == "0":
		tekst = ""
	if tekst.is_empty():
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
			UiThema.vulling(UiThema.vlak(UiThema.ZON, 999, 2, UiThema.WIT), 4, 0))
		badge_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge_label.position = Vector2(-6, -6)
		add_child(badge_label)
	badge_label.text = tekst
	badge_label.visible = true

func zet_label(icoon: String, label: String) -> void:
	_icoon = icoon
	_label = label
	text = ("%s %s" % [icoon, label]).strip_edges()

# ------------------------------------------------------------------ slepen

## A hotspot button stands OVER its own catch area, and Godot stops a drop at
## the first MOUSE_FILTER_STOP Control it meets — so a drop that landed on the
## button, exactly where a child aims, was refused in silence (Z1).  The button
## hands it on to the catch area under the finger itself: `Hits.vang_onder`
## picks the smallest one and lights it up while the finger hovers.
func _can_drop_data(at: Vector2, lading: Variant) -> bool:
	return Hits.vang_onder(get_global_position() + at, lading) != null

## In the TARGET's own coordinates, never the source's `at`.
func _drop_data(at: Vector2, lading: Variant) -> void:
	var punt := get_global_position() + at
	var v := Hits.vang_onder(punt, lading)
	if v != null:
		v._drop_data(punt - v.get_global_position(), lading)
