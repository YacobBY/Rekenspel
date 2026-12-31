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

var _bezet_tel := 0
var _bezet_was := 0

func _process(delta: float) -> void:
	_wacht.ververs(Ui.paneel_rect(), delta)
	# the paw prints stay off whatever stands on the paper: when that moved, again
	_bezet_tel += 1
	if _bezet_tel >= 5 and UiThema.BALK_STIJL != "papier":
		_bezet_tel = 0
		var nu := 0 if balk_rect().size.y < 1.0 else hash(_bezet())
		if nu != _bezet_was:
			_bezet_was = nu
			queue_redraw()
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
	# in the middle, else in the corner where no sign hangs, else beside the
	# middle step by step (2026-12-29: a room that fills the glass can have a
	# door sign in both corners)
	var midden := floorf((size.x - _naam.size.x) * 0.5)
	var plekken: Array = [midden, 6.0, size.x - _naam.size.x - 6.0]
	var stap := 8.0
	while midden - stap >= 6.0:
		plekken.append(midden - stap)
		plekken.append(midden + stap)
		stap += 8.0
	# first a place off every glittering thing too (its stars are drawn over the
	# name), then any place free of signs
	var kies: float = plekken[2]
	var gevonden := false
	for met_glans in [true, false]:
		for x in plekken:
			var vak := Rect2(Vector2(float(x), 6.0), _naam.size)
			if Hits.staat_iets(vak) or Hits.staat_pip(vak) or (met_glans and Hits.staat_glans(vak)):
				continue
			kies = x
			gevonden = true
			break
		if gevonden:
			break
	_naam.position = Vector2(kies, 6.0)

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
	elif UiThema.BALK_STIJL != "papier":
		# under the awning the paper is a plain rectangle: rounded corners would
		# show the room in two little notches beside it
		draw_rect(r, UiThema.PAPIER)
	else:
		draw_style_box(_vlak, r)
	if UiThema.BALK_STIJL != "papier":
		_teken_luifel(r)
		return
	# The panel of an upright phone is only ruled while a card is written on it:
	# lines behind the tiles are noise.
	if Ui.staand() and Ui.balk_kaart() == "":
		return
	# Ruled paper in the same pale blue as the card standing on it, so the two
	# read as one sheet torn from the same pad.
	for y in lijnen():
		draw_line(Vector2(r.position.x + 12.0, y), Vector2(r.end.x - 12.0, y),
			UiThema.PAPIER_LIJN, 1.0)

# ------------------------------------------------------------------ de luifel

const SCHULP := 9.0          ## the radius of one scallop of the awning
const SCHULP_BAND := 6.0     ## the awning's band, over the edge of the paper
const SCHULP_IN := 6.0       ## how far the scallops reach into the paper
const POOT_STAP := Vector2(74.0, 58.0)   ## the pitch of the paw prints
const POOT_MAAT := 1.0

## The hotel's own look of the bar (`UiThema.BALK_STIJL` "luifel", owner
## 2026-12-28): no ruling.  Faint paw prints walk over the paper — never under
## the card, its answers or a tile: text stands on clean paper — and along the
## top edge hangs a scalloped awning, peach and cream in turn, over the last
## units of the room.  The side column of a phone on its side has no awning (it
## would hang sideways), only the prints.  Decoration: no node, no hotspot, and
## `lijnen()` still says where the text lines are for whoever asks.
func _teken_luifel(r: Rect2) -> void:
	var k := 0
	for p in poot_plekken():
		_pootje(p, (-0.32 if k % 2 == 0 else 0.28), POOT_MAAT)
		k += 1
	if Ui.balk_zij() > 0.0:
		return
	# The awning: a band just over the edge of the paper and a row of scallops
	# hanging from it.  It lies over the last units of the room, and only
	# `SCHULP_IN` units of it reach into the paper: a tile or a sentence that
	# stands right under the edge keeps its air.
	var n := maxi(1, int(round(r.size.x / (2.0 * SCHULP))))
	var stap := r.size.x / float(n)
	var straal := stap * 0.5
	var lijn := r.position.y + SCHULP_IN - straal        # the scallops hang from here
	for i in n:
		var midden := Vector2(r.position.x + (float(i) + 0.5) * stap, lijn)
		var kl := UiThema.LUIFEL_A if i % 2 == 0 else UiThema.LUIFEL_B
		draw_circle(midden, straal, UiThema.LUIFEL_RAND)
		draw_circle(midden, straal - 1.5, kl)
	for i in n:
		var kl2 := UiThema.LUIFEL_A if i % 2 == 0 else UiThema.LUIFEL_B
		draw_rect(Rect2(r.position.x + float(i) * stap, lijn - SCHULP_BAND, stap + 0.5, SCHULP_BAND), kl2)
	draw_line(Vector2(r.position.x, lijn - SCHULP_BAND), Vector2(r.end.x, lijn - SCHULP_BAND), UiThema.LUIFEL_RAND, 1.5)

## Where the paw prints are, in this layer's coordinates: a staggered grid over
## the paper, without the ones that would lie under the card, its answers, a tile
## or a field (`_bezet`) — text and buttons stand on clean paper.
func poot_plekken() -> Array[Vector2]:
	var uit: Array[Vector2] = []
	var r := balk_rect()
	if r.size.x < 1.0 or r.size.y < 1.0:
		return uit
	var vrij: Array[Rect2] = _bezet()
	var rij := 0
	var y := r.position.y + 30.0
	while y < r.end.y - 14.0:
		var x := r.position.x + 30.0 + (POOT_STAP.x * 0.5 if rij % 2 == 1 else 0.0)
		while x < r.end.x - 16.0:
			var p := Vector2(x, y)
			var mag := true
			for v in vrij:
				if v.has_point(p):
					mag = false
					break
			if mag:
				uit.append(p)
			x += POOT_STAP.x
		y += POOT_STAP.y
		rij += 1
	return uit

## One paw print: a pad and four toes.
func _pootje(p: Vector2, hoek: float, maat: float) -> void:
	var kl := UiThema.POOTJE
	var t := Transform2D(hoek, p)
	draw_circle(t * (Vector2(0.0, 2.5) * maat), 5.2 * maat, kl)
	for teen in [Vector2(-6.0, -3.0), Vector2(-2.3, -6.6), Vector2(2.3, -6.6), Vector2(6.0, -3.0)]:
		draw_circle(t * (teen * maat), 2.3 * maat, kl)

## Where something stands on the paper (in this layer's coordinates, with air):
## the docked card, its strip, every tile and field of the panel.
func _bezet() -> Array[Rect2]:
	var uit: Array[Rect2] = []
	var naar := get_global_transform().affine_inverse()
	var papier := balk_rect()
	for id in Hits.lijst():
		var s = Hits.spot(id)
		if s == null or not is_instance_valid(s.knoop):
			continue
		var c := s.knoop as Control
		if c == null or not c.is_visible_in_tree():
			continue
		var vak := naar * c.get_global_rect()
		if vak.intersects(papier):
			uit.append(vak.grow(10.0))
	return uit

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
