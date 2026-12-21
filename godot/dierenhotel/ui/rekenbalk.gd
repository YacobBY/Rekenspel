class_name UiRekenbalk
extends Control
## De rekenbalk: het papier onder de wereld (PLAN.md §3.1).
##
## One `Control` over the WHOLE world frame, sitting between the catch areas
## and the buttons, that paints nothing but a strip along the bottom edge.  It
## carries no hotspot and catches no finger (`MOUSE_FILTER_IGNORE`), and that
## is the whole reason it is built this way: `Hits.MAX_PER_KAMER` is 16 and the
## kitchen already sits against that ceiling, so the bar may not become one
## more hotspot.  §3.1: "de balk kost nul hotspots".
##
## This node is NOT what makes the bar exist.  `Ui.balk_rect()` is a pure
## function of `World.kader_rect()` and of the card that is docked, so the bar
## is just as real in the test files that never build this node — the geometry
## lives in `Ui`, this layer only paints it.
##
## The owner's rule of 2026-09-19, which is what this whole task turns on:
## **the bar may only cost the world space while a card really stands in it.**
## With no card docked, `Ui.balk_kost()` is 0, the world is fitted into the
## whole frame, and this node paints nothing at all.
##
## Two slots are left empty here so the tasks after this one have a home:
## `zet_kaart()` (`B5`: the pointer from the bar to the object it is about,
## and the ring around that object) and the `Nu` chip (`B6`:
## `Hotel.volgende_stap()`).

const RONDING := 18      ## the two top corners of the strip
const RAND := 2          ## the line along the top edge
const LIJN := 22         ## the ruled pitch while no docked card sets one
const VOET := 4.0        ## the ruling stops this far above the frame's bottom

var _kaart := Rect2()    ## where the card docks; `B5` draws the pointer from here
var _nu: Button = null   ## the `Nu` chip of `B6`; hidden until it has words
var _vlak: StyleBoxFlat = null
var _wacht: UiWachtpaneel = null   ## the panel of an upright phone without a card or a tile

## The name of the room, over it, on an upright phone: the row of room chips that
## said where you are is not there.  Quiet, it only says something, and it lies
## under every button.
var _naam: Label = null

func _process(delta: float) -> void:
	_wacht.ververs(Ui.paneel_rect(), delta)
	var toon := Ui.staand() and Games.actief() == "" and Ui.balk_kaart() == ""
	if toon != _naam.visible:
		_naam.visible = toon
	if not toon:
		return
	var r := Rooms.get_kamer(World.kamer_nu())
	var tekst := "" if r == null else "%s %s" % [r.icoon, r.naam]
	if tekst != _naam.text:
		_naam.text = tekst
		_naam.reset_size()
	# in the middle, else in the corner where no sign hangs
	for x in [floorf((size.x - _naam.size.x) * 0.5), 6.0, size.x - _naam.size.x - 6.0]:
		_naam.position = Vector2(x, 6.0)
		if not Hits.staat_iets(Rect2(_naam.position, _naam.size)):
			break

func kamernaam() -> Label:
	return _naam
var _vlak_zij: StyleBoxFlat = null

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nu = Button.new()
	_nu.name = "Nu"
	_nu.visible = false
	_nu.focus_mode = Control.FOCUS_NONE
	_nu.theme_type_variation = &"Kamerchip"
	add_child(_nu)
	# The strip is a function of the frame, so a frame change is a redraw; the
	# node keeps no size of its own to compare against.
	World.kader_veranderd.connect(_op_kader)
	resized.connect(queue_redraw)
	_wacht = UiWachtpaneel.new()
	add_child(_wacht)
	_naam = Label.new()
	_naam.name = "Kamernaam"
	_naam.visible = false
	_naam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_naam.add_theme_font_size_override("font_size", 15)
	_naam.add_theme_color_override("font_color", UiThema.INKT)
	_naam.add_theme_stylebox_override("normal", UiThema.vulling(UiThema.info_vlak(), 10, 3))
	add_child(_naam)
	queue_redraw()

func _op_kader(_rect: Rect2, _schaal: Dictionary) -> void:
	queue_redraw()

## The strip in this layer's own coordinates.  `Ui` owns the geometry; this
## node only ever asks.  Empty while there is no frame or no docked card.
func balk_rect() -> Rect2:
	return Ui.balk_rect()

## `B3`/`B5` hand in where the sum card landed; `B5` draws the pointer from
## there to the object.  An empty rectangle means no card is in the bar.
func zet_kaart(rect: Rect2) -> void:
	if rect.is_equal_approx(_kaart):
		return
	_kaart = rect
	queue_redraw()

func kaart_rect() -> Rect2:
	return _kaart

## The chip `B6` fills with words.  It exists from now on so that task only
## has to give it a label, not a place.
func nu_knop() -> Button:
	return _nu

func _draw() -> void:
	var r := balk_rect()
	if r.size.x < 1.0 or r.size.y < 1.0:
		return
	if _vlak == null:
		_vlak = StyleBoxFlat.new()
		_vlak.bg_color = UiThema.PAPIER
		_vlak.corner_radius_top_left = RONDING
		_vlak.corner_radius_top_right = RONDING
		_vlak.border_width_top = RAND
		_vlak.border_color = UiThema.PAPIER_RAND
	# One rounded rectangle drawn by the engine: the strip runs off the bottom
	# of the frame, so only its two top corners are rounded.  The side column
	# of a phone on its side (`Ui.balk_zij`) runs off the right edge instead:
	# its two left corners are rounded and the line is along its left edge.
	if Ui.balk_zij() > 0.0:
		if _vlak_zij == null:
			_vlak_zij = StyleBoxFlat.new()
			_vlak_zij.bg_color = UiThema.PAPIER
			_vlak_zij.corner_radius_top_left = RONDING
			_vlak_zij.corner_radius_bottom_left = RONDING
			_vlak_zij.border_width_left = RAND
			_vlak_zij.border_color = UiThema.PAPIER_RAND
		draw_style_box(_vlak_zij, r)
	else:
		draw_style_box(_vlak, r)
	# The panel of an upright phone is only ruled while a card is written on it:
	# lines behind the tiles are noise.
	if Ui.staand() and Ui.balk_kaart() == "":
		return
	# Ruled paper in the same pale blue as the card standing on it, so the two
	# read as one sheet torn from the same pad.
	for y in lijnen():
		draw_line(Vector2(r.position.x + 12.0, y), Vector2(r.end.x - 12.0, y),
			UiThema.PAPIER_LIJN, 1.0)

## The ruled lines of the strip in this layer's own coordinates, top to
## bottom.  §3.1: "lijnen op de regelhoogtes van de balk zelf, dus nooit meer
## dwars door een letter".  The docked card says where its text stands
## (`UiSomkaart.lijn_ys`): a line lies under every line of it, and the ruling
## goes on at the card's sentence pitch above and below — behind the answer
## buttons — to the edges of the paper.  The old ruling counted a fixed pitch
## up from the bottom edge and ran through the letters of every row.  With
## no card to follow (the moment between a card leaving and the bar letting
## go) the plain pitch from the bottom edge is left.
func lijnen() -> PackedFloat32Array:
	var uit := PackedFloat32Array()
	var r := balk_rect()
	if r.size.x < 1.0 or r.size.y < 1.0:
		return uit
	var stap := float(LIJN)
	var eigen := PackedFloat32Array()
	var kaart := Ui.balk_kaart_node()
	if kaart != null and kaart.in_balk:
		stap = maxf(8.0, kaart.lijn_afstand())
		# The card's resting place: `position`, never its drawn transform, so
		# its appear-scale does not drag the lines along for 0.16 s.
		var naar := get_global_transform().affine_inverse()
		var ouder := kaart.get_parent() as CanvasItem
		if ouder != null:
			naar = naar * ouder.get_global_transform()
		for ky in kaart.lijn_ys():
			var hier := (naar * (kaart.position + Vector2(0.0, ky))).y
			if hier > r.position.y and hier < r.end.y - VOET:
				eigen.append(hier)
	var dak := r.position.y + stap * 0.5
	if eigen.is_empty():
		var t := r.end.y - stap
		while t > dak:
			uit.append(t)
			t -= stap
		uit.reverse()
		return uit
	var y := eigen[0] - stap
	while y > dak:
		uit.append(y)
		y -= stap
	uit.reverse()
	uit.append_array(eigen)
	y = eigen[eigen.size() - 1] + stap
	while y <= r.end.y - VOET:
		uit.append(y)
		y += stap
	return uit
