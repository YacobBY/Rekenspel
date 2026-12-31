class_name UiKamerbalk
extends ScrollContainer
## The room bar (world.md §6.3): the map chip, then one chip per room.
##
## Built ONCE and only updated afterwards — in the HTML a rebuild scrolled the
## row back to the left on every event and the child tapped the wrong room.
##
## It has three shapes (architecture.md §4.5):
##   * a wrapping grid, the default: every chip visible, as many columns as fit;
##   * a two-column rail beside the frame in the compact landscape shell, which
##     scrolls up and down once the hotel has more rooms than it can show (R1);
##   * ONE SCROLLING ROW on a phone in portrait (I1 finding 4) — nine wrapped
##     chips cost 152 units of a 740 unit screen there, which pushed the world
##     frame down to 54 %.  The row keeps the whole chip (picture AND word,
##     HOTEL.md §9), the current room is always scrolled into view, and the map
##     chip opens the sheet that lists every room, so nothing becomes
##     unreachable by scrolling.
##   * and the same scrolling row on a screen held SIDEWAYS whose row does not
##     fit even at the smallest step (2026-10-07: sixteen chips with the four
##     new rooms; the 1000 unit tablet row needs some 1150 at its smallest).  A
##     landscape screen has no height to spare: a second row would take a whole
##     band from the world frame (990 x 637 became 990 x 585 and the check-in
##     card lost its guest), so the row keeps the smallest step — as many
##     rooms in view as it can show — and scrolls.  Upright, where there is
##     height, the bar still wraps.
##   * and TWO scrolling rows on an upright screen where two rows do not hold
##     every chip (2026-12-31: twenty-six chips made four rows of it on a 768
##     unit tablet and took a hundred units from the world frame).  Never more
##     than `RIJEN_MAX` rows: the second goes on where the first ends, both roll
##     together, and the room you are in is rolled into view.
##
## THE MAP CHIP STAYS (2026-12-31): it opens the row and it does not roll away
## with it.  With twenty-five rooms the last place of a rolling row is a place no
## child gets to, and the map is the one chip that leads everywhere.  In a bar
## that scrolls it is held at the edge the row starts at, on the paper of the
## bar, and the room you are in is rolled clear of it.  So it is not in the grid:
## it lies over it (the last child, so it is drawn over what rolls under it AND
## takes the tap there), and an empty cell of its size (`_kaartcel`) keeps its
## place at the head of the grid.  In the rail it takes the whole first row
## (`_kaartcel2` is the other half), low, its picture beside its word: a map chip
## of one column would hide the room that rolls up beside it.
##
## The scrolling is why this is a `ScrollContainer` with the grid inside it: with
## both scroll modes disabled it measures and lays out exactly like the plain
## grid it used to be.
##
## The hotel is a tower (owner, 2026-09-24, `Kamer.etage`), and the bar shows
## it: the chips come per floor — the ground floor first, so the receptie where
## the child starts stays the first chip, then up the tower (1, 2, 3), then the
## cellar — and every floor after the first opens with a small round badge with
## the floor's sign, the way the tower's floor buttons write it (`Rooms.etage_teken`).
## The first group needs none: it is the floor the child starts on, and on the
## 1000 unit tablet row every badge costs 18 units of a row that has none to
## spare (`_rij_trappen`).  The badge only SAYS something: flat, see-through, a
## thin outline, no key edge (the quiet style of `UiThema.info_vlak`), it takes
## no finger and no focus — a swipe that starts on it scrolls the row — and it
## fades with the chips during a sum.
##
## The badge shares ONE cell of the grid with its floor's first chip (`_cel`):
## a GridContainer gives every column the width of its widest cell, so a badge
## with a cell of its own would float in a wide empty column once the bar
## wraps, or end a row while its floor starts the next one.  In a row the cell
## lies (badge, chip); in the rail it stands, the badge above the chip, so the
## rail keeps its two columns of `RAIL_BREED` units.

signal kamer_gekozen(kamer: String)
signal kaart_gevraagd()
## The chips stepped aside for a sum, or came back (`verstop`).
signal verstopt_veranderd(aan: bool)

const GAT := 4
## The most rows the bar ever takes; what does not fit in them scrolls sideways.
const RIJEN_MAX := 2
## The rail was three columns of 48 units (art-sound-rules.md §16.4, the HTML's
## `repeat(3, 48px)`).  48 units hold six letters: "Recep/tie", "Keuke/n",
## "Postk/amer" were cut in two on every phone held sideways.  Two columns of 84
## hold every room name on ONE line (the longest, "Muziekkamer", at the 12 px
## floor), cost the frame 20 units of width it has to spare there (the room is
## fitted to the frame's height), and are no taller: eight rows of one-line
## chips against six rows of two-line ones (2026-12-17).
##
## A shell under `RAIL_RUIM_VANAF` units wide (the 740x360 phone) has no 20
## units to spare — its games lay their boards out to the unit — so there the
## two columns are 74 wide: the same 152 units the three columns took, and only
## the longest names still wrap.
const RAIL_KOLOMMEN := 2
const RAIL_BREED := 84
const RAIL_BREED_SMAL := 74
const RAIL_RUIM_VANAF := 770.0
## The column width in use (`rail_breedte` sets it from the shell's width).
var _rail_kolom := RAIL_BREED
const VULLING := 6            ## the chip's own padding, both sides
## ... and the tighter padding a row of chips takes before it wraps (R3): with
## the kas the hotel has eleven chips, one row needs 1029 units, and a 1000
## unit tablet (1024 × 768) would put the last chip on a second row — which
## takes a whole band of height from the world frame (990 × 637 → 990 × 585).
const VULLING_KRAP := 4

var _chips: Dictionary = {}   ## kamer id -> Button ("" = the map chip)
## floor -> Control, the badge that opens that floor's chips (never a Button);
## the first floor in the bar has none
var _merken: Dictionary = {}
## The badge's diameter in units: a 12 px sign in a circle, far smaller than a
## chip, so it reads as a label and costs the row little.
const MERK := 16
const MERK_GAT := 2           ## between a badge and its floor's first chip
var _rail := false
var _strook := false
var _rolt := false            ## the rail ran out of height and scrolls (R1)
## a row on a landscape screen that does not fit even at the smallest step
## scrolls sideways instead of wrapping (2026-10-07, see the top)
var _rij_rolt := false
## Frames until the bar looks once more whether the room you are in is on screen: new
## chips (`vul`: every reload of bought furniture) and a new size have no place of their
## own before the containers laid them out, and rolling to a chip at 0,0 rolls nowhere.
var _kijk_over := 0
var _maten: Dictionary = {}
var _raster: GridContainer = null
var _kaart: Button = null     ## the map chip, over the grid ...
var _kaartcel: Control = null ## ... and the cell that keeps its place in it
var _kaartcel2: Control = null ## ... and in the rail the second one of its row
var _verstopt := false        ## a sum is being answered: the chips step aside
var _gedimd := false          ## the rekenwacht shut the gate: the chips dim (`dim`)
## A finger is swiping the row (`scroll_started` .. `scroll_ended`): the chip it
## lifts off from is not a tap (owner, 2026-09-24: "Op mobile kan ik de map
## shortcuts niet swipen onderaan het scherm").
var _veegt := false
## How far (units) a finger may tremble on a chip before the row scrolls; under
## it a tap stays a tap.
const VEEG_DODE_ZONE := 10
var _muis := Control.MOUSE_FILTER_STOP   ## the bar's own filter, while shown
var _vervaag: Tween = null

## How long the chips take to fade out and back in (not in reduced motion).
const VERVAAG_S := 0.15

func bouw(mt: Dictionary) -> void:
	name = "Kamerbalk"
	_maten = mt
	if _raster == null or not is_instance_valid(_raster):
		_raster = GridContainer.new()
		_raster.name = "Raster"
		add_child(_raster)
		# the bar lays its children out behind its scroll, the map chip too
		sort_children.connect(_houd_kaart)
		_raster.sort_children.connect(_houd_kaart)
	_raster.add_theme_constant_override("h_separation", GAT)
	_raster.add_theme_constant_override("v_separation", GAT)
	_raster.columns = 1
	follow_focus = true
	# Swiping (owner, 2026-09-24): Godot's ScrollContainer scrolls under a
	# finger only when the touch reaches IT — the chips let it through
	# (`_zet_chip`: MOUSE_FILTER_PASS) — and it tells us when a swipe starts
	# and ends, so the chip under the lifting finger does not navigate.
	scroll_deadzone = VEEG_DODE_ZONE
	if not scroll_started.is_connected(_op_veeg_begin):
		scroll_started.connect(_op_veeg_begin)
		scroll_ended.connect(_op_veeg_eind)
	_zet_rollen(false)
	vul()

## The bar scrolls in the phone row, and in the rail when the hotel has grown
## more rooms than the rail can show (`_meet_rail`); everywhere else it is a
## plain grid that reports its full size, so the shell can give it exactly that.
func _zet_rollen(strook: bool, rol_v := false) -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if strook \
		else ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if rol_v \
		else ScrollContainer.SCROLL_MODE_DISABLED

## (Re)create the chips.  Called once at boot and again when `Rooms` changes.
func vul() -> void:
	_kijk_over = 2
	for k in _raster.get_children():
		_raster.remove_child(k)
		k.queue_free()
	_chips.clear()
	_merken.clear()
	if _kaart != null and is_instance_valid(_kaart):
		remove_child(_kaart)
		_kaart.queue_free()
	_kaartcel = Control.new()
	_kaartcel.name = "Kaartcel"
	_kaartcel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raster.add_child(_kaartcel)
	_kaartcel2 = Control.new()
	_kaartcel2.name = "Kaartcel2"
	_kaartcel2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kaartcel2.visible = false
	_raster.add_child(_kaartcel2)
	_kaart = _chip("", "🗺️", "Plattegrond", UiTekst.KAART_TITEL, self)
	_leg_rug(_kaart)
	_chips[""] = _kaart
	for e in etage_volgorde():
		var groep: Array[String] = []
		for id in Rooms.op_etage(e):
			if Rooms.get_kamer(id) != null:
				groep.append(id)
		if groep.is_empty():
			continue
		var ouder: Control = _raster
		if _chips.size() > 1:
			ouder = _cel(e)
			_merken[e] = _merk(e, ouder)
		for id in groep:
			var r := Rooms.get_kamer(id)
			_chips[id] = _chip(id, r.icoon, r.naam, UiTekst.ga_naar(r.naam), ouder)
			ouder = _raster
	pas_aan(size.x, _rail, 0.0, _strook)

## The floors in the order the bar shows them: the ground floor first (the
## receptie, where the child starts), then up the tower, then down into the
## cellar.  Within a floor the rooms keep `Rooms.lijst()` order (`op_etage`).
static func etage_volgorde() -> Array[int]:
	var boven: Array[int] = []
	var onder: Array[int] = []
	for e in Rooms.etages():
		if e >= 0:
			boven.append(e)
		else:
			onder.append(e)
	boven.sort()
	onder.sort()
	onder.reverse()
	boven.append_array(onder)
	return boven

## `kamer id -> Button` ("" = the map chip), for the probe.
func chips() -> Dictionary:
	return _chips

## `floor -> Control`: the badge that opens each floor's chips, the first
## floor's excepted.  Its sign is the child `Teken` (a Label); its parent is the
## grid cell it shares with the floor's first chip.
func merken() -> Dictionary:
	return _merken

## The grid cell a floor's badge shares with the floor's first chip.  A
## Container, so it passes the finger on (MOUSE_FILTER_PASS) like the grid.
## The badge stands closer to its own chip (MERK_GAT) than to the chip before
## it (GAT), so it reads as the start of its floor and not the end of the last.
func _cel(e: int) -> BoxContainer:
	var cel := BoxContainer.new()
	cel.name = "Etage" + Rooms.etage_teken(e)
	cel.add_theme_constant_override("separation", MERK_GAT)
	cel.vertical = _rail
	cel.set_meta("etage", e)
	_raster.add_child(cel)
	return cel

## The floor badge: the floor's sign in a small quiet circle.  No `Button`
## anywhere in it, so it is no tap target (`test_ui` walks the shell's
## buttons), and every part is `MOUSE_FILTER_IGNORE`: the finger lands on the
## grid behind it, which passes it on to this ScrollContainer — a swipe that
## starts on the badge scrolls the row like a swipe between two chips.
##
## The circle is a fixed MERK x MERK `Panel` and the sign a `Label` centred on
## it: a Label alone is as tall as its line (21 units at 12 px, the emoji
## fallback's), which would make the badge an oval and the row wider.
func _merk(e: int, ouder: Control) -> Control:
	var teken := Rooms.etage_teken(e)
	var m := Control.new()
	m.name = "Merk"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.focus_mode = Control.FOCUS_NONE
	m.custom_minimum_size = Vector2(MERK, MERK)
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.set_meta("etage", e)
	ouder.add_child(m)
	var rond := Panel.new()
	rond.name = "Rond"
	rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rond.add_theme_stylebox_override("panel", UiThema.vlak(
		Color(UiThema.WOLK_INFO, UiThema.INFO_VUL_ALFA), 999, 1, UiThema.INFO_LIJN))
	m.add_child(rond)
	rond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var l := _tekst("Teken", teken, UiThema.VLOER)
	m.add_child(l)
	# anchored on the centre and growing both ways: the Label takes its own
	# height and stays centred on the circle whatever that height is
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	return m

## What stands in the grid, in its order: chips, and the cells in which a
## floor's badge leads its first chip.
func _cellen() -> Array[Control]:
	var uit: Array[Control] = []
	if _raster == null:
		return uit
	for k in _raster.get_children():
		if k is Control and (k as Control).visible and not k.is_queued_for_deletion():
			uit.append(k)
	return uit

## Every chip of the bar (the badges left out), in grid order.
func _knoppen() -> Array[Button]:
	var uit: Array[Button] = []
	for k in _cellen():
		if k is Button:
			uit.append(k)
		elif k == _kaartcel:
			uit.append(_kaart)
		elif k == _kaartcel2:
			continue
		else:
			for kk in k.get_children():
				if kk is Button and not kk.is_queued_for_deletion():
					uit.append(kk)
	return uit

## Where a chip stands in the grid, also when it shares a floor's cell.
func _in_raster(c: Control) -> Rect2:
	if c == _kaart:
		return _kaartcel.get_rect()
	var p := c.position
	var o := c.get_parent()
	while o != null and o != _raster and o is Control:
		p += (o as Control).position
		o = o.get_parent()
	return Rect2(p, c.size)

## `ouder` is the grid, or the floor cell the chip shares with its badge.
func _chip(id: String, icoon: String, naam: String, titel: String,
		ouder: Control = null) -> Button:
	var b := Button.new()
	b.name = "C" + (id if id != "" else "kaart")
	b.theme_type_variation = "Kamerchip"
	b.tooltip_text = titel
	b.focus_mode = Control.FOCUS_ALL
	b.toggle_mode = true
	if ouder == self:
		add_child(b)                   # the map chip, over the grid
	elif ouder != null and ouder != _raster:
		# in its floor's cell the chip takes what the badge leaves of the column
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ouder.add_child(b)
	else:
		_raster.add_child(b)
	# A Button is not a Container, so the content is anchored to its rectangle
	# and the chip's minimum size is taken from that content once, here.
	var rij := BoxContainer.new()
	rij.name = "Rij"
	rij.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rij.add_theme_constant_override("separation", 3)
	rij.set_anchors_preset(Control.PRESET_FULL_RECT)
	rij.offset_left = VULLING
	rij.offset_right = -VULLING
	rij.offset_top = 2
	rij.offset_bottom = -2
	rij.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(rij)
	rij.add_child(_tekst("Icoon", icoon, _maten["icoon"]))
	# the rail shrinks the picture, never the word (see pas_aan)
	var nm := _tekst("Naam", naam, maxi(UiThema.VLOER, _maten["klein"]))
	nm.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	rij.add_child(nm)
	var bdg := _tekst("Wacht", "", UiThema.VLOER)
	bdg.add_theme_stylebox_override("normal",
		UiThema.vulling(UiThema.vlak(UiThema.PERZIK, 999, 2, UiThema.WIT), 4, 0))
	bdg.visible = false
	rij.add_child(bdg)
	b.pressed.connect(func() -> void:
		if _verstopt:
			return            # a chip that stepped aside does nothing
		if _veegt:
			return            # the end of a swipe, not a tap
		# the adventure: a room that is still shut says how many stars are
		# still to earn — no free tap for the rekenwacht, and no dead end
		if id != "" and not Avontuur.is_open(State.s, id):
			Hotel.zeg_slot(id)
			ververs()
			return
		# a room is a free tap: the rekenwacht counts it, and while the child
		# owes a sum it refuses it (the chip shakes, nothing else happens) —
		# a chip is a toggle, so the refused one must not stay lit beside the
		# room you are really in
		if not Reken.laat_door("spel", "chip:" + (id if id != "" else "kaart"), b):
			ververs()
			return
		Snd.tik()
		if id == "":
			# a chip is a toggle, and the map is no place you are in: it does not
			# stay lit when its sheet closes again
			b.set_pressed_no_signal(false)
			kaart_gevraagd.emit()
		else:
			kamer_gekozen.emit(id))
	_zet_chip(b, _verstopt)
	return b

func _tekst(naam: String, tekst: String, maat: int) -> Label:
	var l := Label.new()
	l.name = naam
	l.text = tekst
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", maxi(UiThema.VLOER, maat))
	l.add_theme_color_override("font_color", UiThema.INKT)
	return l

## The waiting-guest counter per room; `Hotel` owns the number (W2).
func ververs() -> void:
	for id in _chips.keys():
		var b: Button = _chips[id]
		var bdg: Label = b.get_node_or_null("Rij/Wacht")
		if bdg != null:
			var n := 0
			if id != "" and Hotel.has_method("wacht_in"):
				n = int(Hotel.call("wacht_in", id))
			var nieuw_tekst := str(n)
			if bdg.text != nieuw_tekst and n > 0 and not Ui.rust_modus() and DisplayServer.get_name() != "headless" and bdg.is_inside_tree():
				bdg.pivot_offset = bdg.size * 0.5
				bdg.scale = Vector2(1.2, 1.2)
				var tw := bdg.create_tween()
				tw.tween_property(bdg, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			bdg.text = nieuw_tekst
			bdg.visible = n > 0
		b.set_pressed_no_signal(id != "" and id == World.kamer_nu())
		_zet_slot(b, str(id))
	_toon_huidige()

## The adventure (`hotel/avontuur.gd`): the chip of a room that is still shut
## wears a lock where its pictogram was — as wide, so the bar keeps its layout
## to the unit — and is pale; it still takes the tap that asks "how far yet?".
const SLOT_ALFA := 0.5
func _zet_slot(b: Button, id: String) -> void:
	if id.is_empty():
		return
	var r = Rooms.get_kamer(id)
	var ic: Label = b.get_node_or_null("Rij/Icoon")
	if r == null or ic == null:
		return
	var slot := not Avontuur.is_open(State.s, id)
	var wil := UiTekst.AVONTUUR_SLOT_ICOON if slot else str(r.icoon)
	if ic.text != wil:
		ic.text = wil
	b.modulate.a = SLOT_ALFA if slot else 1.0
	b.tooltip_text = UiTekst.avontuur_slot(Avontuur.nog(State.s, id), Avontuur.met_lidwoord(id)) \
		if slot else UiTekst.ga_naar(str(r.naam))

## Is the chip of room `id` shown as shut?  (For the tests.)
func op_slot(id: String) -> bool:
	var b: Button = _chips.get(id)
	var ic: Label = b.get_node_or_null("Rij/Icoon") if b != null else null
	return ic != null and ic.text == UiTekst.AVONTUUR_SLOT_ICOON

## The map chip over its cell at the head of the grid, wherever the grid has
## rolled to.
func _houd_kaart() -> void:
	if _kaart == null or not is_instance_valid(_kaart) or not is_instance_valid(_kaartcel):
		return
	var rug := _kaart.get_node_or_null("Rug") as Control
	if rug != null:
		rug.visible = _strook or _rij_rolt or _rolt
	_kaart.position = Vector2.ZERO
	_kaart.size = Vector2(_raster.size.x, _kaartcel.size.y) if _rail else _kaartcel.size

## The cell of the map chip takes the size the chip was given.
func _spiegel_kaart() -> void:
	if _kaart != null and is_instance_valid(_kaart) and is_instance_valid(_kaartcel):
		_kaartcel.custom_minimum_size = _kaart.custom_minimum_size

## The paper of the bar under the map chip, a gap wider than the chip, so that
## what rolls under it does not show round its corners.
func _leg_rug(b: Button) -> void:
	var rug := ColorRect.new()
	rug.name = "Rug"
	rug.color = UiThema.BG
	rug.show_behind_parent = true
	rug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rug.set_anchors_preset(Control.PRESET_FULL_RECT)
	rug.offset_right = GAT
	rug.offset_bottom = GAT
	rug.visible = false
	b.add_child(rug)

## In a scrolling bar the room you are in must be on screen — clear of the map
## chip held at the edge — and only then is anything scrolled, so the bar never
## jumps back under the child's finger.  The row scrolls sideways, the
## overflowing rail up and down.
func _toon_huidige() -> void:
	var rij := _strook or _rij_rolt
	if (not rij and not _rolt) or size.x <= 0.0:
		return
	var b: Button = _chips.get(World.kamer_nu())
	if b == null or not is_instance_valid(b):
		return
	var plek := _in_raster(b)
	var as_n := 0 if rij else 1
	var begin := _kaartcel.size[as_n] + GAT
	var nu := scroll_horizontal if rij else scroll_vertical
	if plek.position[as_n] - nu >= begin - 0.5 and plek.end[as_n] - nu <= size[as_n] + 0.5:
		return
	var naar := _rol_naar(plek, as_n, begin)
	if rij:
		scroll_horizontal = naar
	else:
		scroll_vertical = naar

## Where the bar rolls to for a chip at `plek`: the chip about in the middle, so
## that its neighbours on both sides are there too, and right after the map chip
## the beginning of a cell — never the tail of a word.
func _rol_naar(plek: Rect2, as_n: int, begin: float) -> int:
	var midden := plek.get_center()[as_n] - (begin + size[as_n]) * 0.5
	var beste := 0.0
	for c in _cellen():
		if c == _kaartcel or c == _kaartcel2:
			continue
		var kan := c.position[as_n] - begin
		# the chip itself must stay whole behind the map chip and before the edge
		if kan > plek.position[as_n] - begin + 0.5 or plek.end[as_n] - kan > size[as_n] + 0.5:
			continue
		if absf(kan - midden) < absf(beste - midden) or plek.end[as_n] - beste > size[as_n] + 0.5:
			beste = kan
	return int(round(beste))

# ------------------------------------------------------------ een som in beeld

## Owner, 2026-09-24: "Kan je tijdens een rekensom de hotkeys voor mappen
## verbergen".  While a sum is being answered (`Ui.som_in_beeld()`, the one
## rule, shared with the door signs in `Hits`) every chip — the map chip too —
## fades out and can be neither tapped nor focused: disabled,
## `MOUSE_FILTER_IGNORE`, `FOCUS_NONE`, and the bar itself lets the finger
## through.  The chips keep their place and their size, so the shell measures
## the same bar and the world frame does not move by a unit.  When the sum is
## answered or closed they come back exactly as they were.
##
## The bar asks once per drawn frame instead of listening to every card event:
## the answer also changes when the camera changes room (a card in another room
## does not count), and one question over the few open cards costs nothing.
func _process(_delta: float) -> void:
	if _kijk_over > 0:
		_kijk_over -= 1
		if _kijk_over == 0 and not _veegt:
			_toon_huidige()
	verstop(Ui.som_in_beeld())
	dim(Reken.dimt())

func verstopt() -> bool:
	return _verstopt

## The rekenwacht shut the gate (`Reken.dimt`): the chips stay where they are
## and still take a tap — which shakes the chip and says "first a sum" — but
## they dim, so the big ➕ button is what stands out.  A sum on screen hides
## them altogether (`verstop`), which wins.
func dim(aan: bool) -> void:
	if aan == _gedimd:
		return
	_gedimd = aan
	_vervaag_naar(_alfa())

func gedimd() -> bool:
	return _gedimd

func _alfa() -> float:
	if _verstopt:
		return 0.0
	return Reken.DIM if _gedimd else 1.0

func _op_veeg_begin() -> void:
	_veegt = true

## A frame later: the chip under the lifting finger hears its release first
## (a child before its parent), and has to find `_veegt` still set.
func _op_veeg_eind() -> void:
	set_deferred("_veegt", false)
	if OS.has_feature("web"):
		# the browser probe steers on these: where the chips are after the swipe
		print("[probe] kamerbalk veeg scroll=", scroll_horizontal, ",", scroll_vertical)
		for id in _chips:
			var b: Button = _chips[id]
			if is_instance_valid(b):
				print("[probe] chip ", id if id != "" else "kaart", "=", b.get_global_rect())

## Is a finger swiping the row right now?  (For the probe and the tests.)
func veegt() -> bool:
	return _veegt

func verstop(aan: bool) -> void:
	if aan == _verstopt:
		return
	_verstopt = aan
	for b in _chips.values():
		_zet_chip(b, aan)
	if aan:
		_muis = mouse_filter
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		mouse_filter = _muis
	_vervaag_naar(_alfa())
	verstopt_veranderd.emit(aan)

func _zet_chip(b: Button, aan: bool) -> void:
	if b == null or not is_instance_valid(b):
		return
	if aan and b.has_focus():
		b.release_focus()
	b.disabled = aan
	b.focus_mode = Control.FOCUS_NONE if aan else Control.FOCUS_ALL
	# PASS, not STOP: a chip still takes its tap, and the touch goes on to the
	# ScrollContainer, which is what lets a finger swipe the row on a phone
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE if aan else Control.MOUSE_FILTER_PASS

## A short fade, so the row does not blink; at once in reduced motion and
## headless, where a test reads the state on the next line.
func _vervaag_naar(alfa: float) -> void:
	if _vervaag != null and _vervaag.is_valid():
		_vervaag.kill()
	_vervaag = null
	if Ui.rust_modus() or DisplayServer.get_name() == "headless" or not is_inside_tree():
		modulate.a = alfa
		return
	_vervaag = create_tween()
	_vervaag.tween_property(self, "modulate:a", alfa, VERVAAG_S)

## Lay the chips out for the space they got.  `rail` is the compact landscape
## shell: two fixed columns of `RAIL_BREED` units beside the frame, the word
## wrapping whole under the picture.  `hoogte` is what the rail may use: it
## keeps its width and shrinks its PICTURE (and, at the last step, its word to
## the 12 px floor) until the chips fit — the word is never cut, and a bar that
## still does not fit scrolls rather than eat the world frame.
## `strook` is the phone row: every chip at its natural width, one line, scrolled.
func pas_aan(breedte: float, rail: bool, hoogte: float = 0.0, strook: bool = false) -> void:
	_rail = rail
	_strook = strook and not rail
	_rij_rolt = false
	_kijk_over = 2
	if not rail:
		_rail_rolt(false, 0.0)
	_zet_rollen(_strook, _rolt)
	for c in _cellen():
		if c is BoxContainer:
			(c as BoxContainer).vertical = rail   # the badge beside or above its chip
	_kaartcel2.visible = rail
	for b in _knoppen():
		var rij: BoxContainer = b.get_node_or_null("Rij")
		if rij != null:
			rij.vertical = rail and b != _kaart
		var ic: Label = b.get_node_or_null("Rij/Icoon")
		if ic != null and not rail:
			_letter(ic, int(_maten["icoon"]))
		var nm: Label = b.get_node_or_null("Rij/Naam")
		if nm != null:
			if not rail:
				_letter(nm, maxi(UiThema.VLOER, int(_maten["klein"])))
			# In the rail the word wraps under the picture instead of the chip
			# growing sideways; outside it the word must NOT wrap, or its
			# minimum width collapses to one letter and the bar turns into a
			# column of very tall chips.
			nm.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY if rail and b != _kaart \
				else TextServer.AUTOWRAP_OFF
			nm.custom_minimum_size = Vector2.ZERO
			nm.max_lines_visible = -1
			_ververs(nm)
	if rail:
		_zet_vulling(VULLING)
		_meet_rail(hoogte)
		_raster.columns = RAIL_KOLOMMEN
		return
	var breedtes := _chip_breedtes(VULLING)
	# One row that overflows by a few units takes the tighter padding before it
	# wraps (VULLING_KRAP, R3).  Only then: every row that fits today keeps its
	# chips exactly as they were, and a bar that needs two rows anyway keeps
	# them too.
	# Since 2026-10-07 (sixteen chips) the same holds for every row a bar would
	# add, not only the second: an upright tablet that needs a third row at the
	# full sizes takes the tighter padding — or the next step of the ladder —
	# when that keeps it at two, so the world frame keeps its height there too
	# (734 x 788, `tests/test_opslag.gd`).  Held sideways the target stays ONE
	# row, and a row that does not get there scrolls (see the top).
	var rijen_vol := _rijen_bij(breedtes, breedte)
	if not _strook and not breedtes.is_empty() and rijen_vol > 1:
		var doel := 1 if _liggend() else mini(rijen_vol - 1, RIJEN_MAX)
		var krap := _chip_breedtes(VULLING_KRAP)
		if _rijen_bij(krap, breedte) <= doel:
			breedtes = krap
		else:
			# With the shopping arcade the hotel has twelve chips (2026-09-24),
			# and the tight padding alone no longer fits a 1000 unit tablet.
			# Before the row wraps — which costs the world frame a whole band —
			# the picture and then the word take a step down, the way the rail
			# does (`_meet_rail`); the word never goes under the 12 px floor and
			# is never cut.  A row that fits with the full sizes keeps them.
			var gepast := false
			for trap in _rij_trappen():
				_zet_letters(int(trap[0]), int(trap[1]))
				krap = _chip_breedtes(int(trap[2]))
				if _rijen_bij(krap, breedte) <= doel:
					breedtes = krap
					gepast = true
					break
			if not gepast and (_liggend() or rijen_vol > RIJEN_MAX):
				# held sideways: the row keeps its smallest step and scrolls
				# (see the top) — the last step of the ladder is still set;
				# upright the same with two rows
				_rij_rolt = true
				_zet_rollen(true, false)
			elif not gepast:
				_zet_letters(int(_maten["icoon"]), maxi(UiThema.VLOER, int(_maten["klein"])))
				breedtes = _chip_breedtes(VULLING)
	if _strook or _rij_rolt:
		# one row (upright on a wide screen two), as wide as it needs to be: the
		# ScrollContainer takes the overflow instead of the world frame taking
		# three rows of chips
		var n_rijen := RIJEN_MAX if _rij_rolt and not _liggend() else 1
		_raster.columns = maxi(1, ceili(_cellen().size() / float(n_rijen)))
		_toon_huidige()
		return
	# A GridContainer sizes each column to its OWN widest chip, so the honest
	# question is "how many columns still fit", not "how many chips of the
	# widest size fit".  With nine chips that is nine cheap sums, and it is the
	# difference between one row and two on a 1000 unit tablet.
	_raster.columns = 1
	for k in range(breedtes.size(), 0, -1):
		if _rij_breedte(breedtes, k) <= breedte:
			_raster.columns = k
			break
	# A bar that wraps anyway breaks its rows where a floor starts, when a few
	# columns less give the same number of rows (the upright tablet: the top
	# floor opens the second row instead of ending the first) — the world frame
	# keeps its height, the floors read as floors.
	var n := breedtes.size()
	var rijen_n := ceili(n / float(_raster.columns))
	if rijen_n > 1 and not _rijen_op_etage(_raster.columns):
		for k in range(_raster.columns - 1, 0, -1):
			if ceili(n / float(k)) != rijen_n:
				break
			if _rij_breedte(breedtes, k) <= breedte and _rijen_op_etage(k):
				_raster.columns = k
				break

## Is the screen held sideways?  The shell tells `Ui` the screen's size before
## it lays this bar out; without one, the world frame stands in.
func _liggend() -> bool:
	var s := Ui.scherm_maat()
	return s.x > s.y

## Does the row scroll sideways — the phone's row, or a landscape row that
## did not fit even at its smallest step?  (For the probe and the tests.)
func rolt_zijwaarts() -> bool:
	return _strook or _rij_rolt

## Does every row after the first start where a floor starts, in
## `kolommen_n` columns?
func _rijen_op_etage(kolommen_n: int) -> bool:
	var cellen := _cellen()
	var i := kolommen_n
	while i < cellen.size():
		if not cellen[i] is BoxContainer:
			return false
		i += kolommen_n
	return true

## How many columns the bar ended up with — one machine-readable number for the
## browser probe and the layout test.
func kolommen() -> int:
	return _raster.columns if _raster != null else 0

func rijen() -> int:
	return int(ceil(_cellen().size() / float(maxi(1, kolommen()))))

## Give every chip `vulling` units of padding on both sides and its minimum
## size for that padding; returns the widths of the grid's cells in grid order
## — a floor's cell is its badge, the gap and its chip.  The content is
## anchored to the chip with offsets (a Button lays out no children), so the
## offsets follow the padding or the word would be cut.
func _chip_breedtes(vulling: int) -> Array[float]:
	_zet_vulling(vulling)
	for b in _knoppen():
		var rij: BoxContainer = b.get_node_or_null("Rij")
		if rij == null:
			continue
		var nodig := rij.get_combined_minimum_size()
		b.custom_minimum_size = Vector2(maxf(UiThema.HOT, nodig.x + 2 * vulling),
			maxf(UiThema.HOT, nodig.y + 4.0))
	_spiegel_kaart()
	var uit: Array[float] = []
	for c in _cellen():
		uit.append(c.get_combined_minimum_size().x)
	return uit

## The smaller steps a ROW takes before it wraps: [picture, word, padding].
## The last three came with the floor badges (2026-09-24): twelve chips and
## four badges fill 966 of the 1000 unit tablet row with pictures of 17, and
## every waiting guest's counter (`Wacht`, 18 units) on a chip when the shell
## lays the bar out again (a game starts) must not push it onto a second row —
## the world frame would lose a band.  They go down to the rail's smallest
## picture (14) and, only then, a unit less padding: four counters still fit.
func _rij_trappen() -> Array:
	var ic := int(_maten["icoon"])
	var kl := maxi(UiThema.VLOER, int(_maten["klein"]))
	return [
		[maxi(16, int(round(ic * 0.85))), kl, VULLING_KRAP],
		[maxi(16, int(round(ic * 0.8))), maxi(UiThema.VLOER, kl - 1), VULLING_KRAP],
		[maxi(16, int(round(ic * 0.75))), UiThema.VLOER, VULLING_KRAP],
		[maxi(16, int(round(ic * 0.7))), UiThema.VLOER, VULLING_KRAP],
		[maxi(14, int(round(ic * 0.6))), UiThema.VLOER, VULLING_KRAP],
		[maxi(14, int(round(ic * 0.6))), UiThema.VLOER, VULLING_KRAP - 1],
	]

## A new text size for a chip's picture or word, measured at once.  Godot 4.7:
## the first minimum size a Label reports after its size (or wrapping) changed
## still has the old WIDTH, and the containers above it keep that number — so
## every step of the row's ladder measured the step before it, and a bar laid
## out a second time (the shell does, whenever a game starts or ends) got its
## full-size words in chips cut for the smaller step.  Asking once and then
## dropping the cached sizes makes the next measurement the real one.
func _letter(l: Label, maat: int) -> void:
	l.add_theme_font_size_override("font_size", maat)
	_ververs(l)

func _ververs(l: Label) -> void:
	l.get_minimum_size()
	l.update_minimum_size()

## Picture and word size of every chip in a row (not the rail).
func _zet_letters(icoon_maat: int, naam_maat: int) -> void:
	for b in _knoppen():
		var ic: Label = b.get_node_or_null("Rij/Icoon")
		if ic != null:
			_letter(ic, icoon_maat)
		var nm: Label = b.get_node_or_null("Rij/Naam")
		if nm != null:
			_letter(nm, maxi(UiThema.VLOER, naam_maat))

func _zet_vulling(vulling: int) -> void:
	for b in _knoppen():
		var rij: BoxContainer = b.get_node_or_null("Rij")
		if rij != null:
			rij.offset_left = vulling
			rij.offset_right = -vulling

## How many rows these cells take in `breedte`: as many columns as fit (the
## column search of `pas_aan`), at least one.
func _rijen_bij(breedtes: Array[float], breedte: float) -> int:
	var n := breedtes.size()
	if n == 0:
		return 0
	for k in range(n, 0, -1):
		if _rij_breedte(breedtes, k) <= breedte:
			return ceili(n / float(k))
	return n

func _rij_breedte(breedtes: Array[float], kolommen_n: int) -> float:
	var som := float((kolommen_n - 1) * GAT)
	for k in kolommen_n:
		var breedst := 0.0
		var i := k
		while i < breedtes.size():
			breedst = maxf(breedst, breedtes[i])
			i += kolommen_n
		som += breedst
	return som

## The rail is exactly `RAIL_KOLOMMEN` columns of `RAIL_BREED` units, so it
## costs the world 172 units of width and not a unit more.  The word stays —
## it wraps under the picture, whole, across as many lines as it needs.  What
## gives way when nine chips do not fit the height is the PICTURE, and only at
## the last step the word, down to the 12 px floor and never below it.
##
## A `Label` with autowrap reports one line as its minimum, so the wrapped
## height is measured with `UiThema.wrap_hoogte` and written into the label's
## own minimum; a colour-emoji line is much taller than its font size (35 units
## at size 20), which is why the picture is the first thing to shrink.
##
## And when even the smallest step does not fit, the bar scrolls (R1).  The
## hotel counts its own rooms, so this has to survive the room after the next:
## at 740 x 360 the rail has 295 units, and eleven chips need 328 of them with
## the picture at 14 and the word on the floor — a word of two lines is 48 units
## and there is nothing left to take away without breaking HOTEL.md §9.  Growing
## past the height it was given would push the world frame out of the shell, so
## the rail keeps that height and scrolls instead, exactly as the phone row does.
func _meet_rail(hoogte: float) -> void:
	var rijen_n := int(ceil(_cellen().size() / float(RAIL_KOLOMMEN)))
	var trappen := [
		[int(_maten["icoon_keuze"]), int(_maten["klein"])],
		[18, maxi(UiThema.VLOER, int(_maten["klein"]) - 1)],
		[16, UiThema.VLOER],
		[14, UiThema.VLOER],
	]
	for trap in trappen:
		_zet_rail(int(trap[0]), int(trap[1]))
		if hoogte <= 0.0 or _raster_hoogte(RAIL_KOLOMMEN, rijen_n) <= hoogte:
			_rail_rolt(false, hoogte)
			return
	_rail_rolt(true, hoogte)

## The height the grid needs in `kolommen_n` columns: every row as tall as its
## tallest cell — in the rail a floor's cell carries its badge above the chip.
## With no badges in the grid this is exactly rows x (tallest chip + gap).
func _raster_hoogte(kolommen_n: int, rijen_n: int) -> float:
	var cellen := _cellen()
	var som := float(maxi(0, rijen_n - 1) * GAT)
	for r in rijen_n:
		var hoogst := 0.0
		for k in kolommen_n:
			var i := r * kolommen_n + k
			if i < cellen.size():
				hoogst = maxf(hoogst, cellen[i].get_combined_minimum_size().y)
		som += hoogst
	return som

## Scrolling rail on or off.  A `ScrollContainer` reports no minimum at all on
## the axis it scrolls, so the height it may use has to become its minimum —
## otherwise the bar collapses to nothing in the shell's rail column.
func _rail_rolt(aan: bool, hoogte: float) -> void:
	_rolt = aan and hoogte > 0.0
	_zet_rollen(false, _rolt)
	custom_minimum_size = Vector2(0.0, hoogte if _rolt else 0.0)
	if _rolt:
		_toon_huidige()

## One rail step: give every chip this picture and word size, and return the
## height the tallest chip then needs.
func _zet_rail(icoon_maat: int, naam_maat: int) -> float:
	var tekst_breed := _rail_kolom - 2 * VULLING
	var hoogst := float(UiThema.HOT)
	for b in _knoppen():
		var rij: BoxContainer = b.get_node_or_null("Rij")
		var ic: Label = b.get_node_or_null("Rij/Icoon")
		var nm: Label = b.get_node_or_null("Rij/Naam")
		if rij == null or nm == null:
			continue
		if ic != null:
			_letter(ic, icoon_maat)
		_letter(nm, maxi(UiThema.VLOER, naam_maat))
		if b == _kaart:
			continue            # its row is its own: one line, beside its picture
		# a word that would be cut in two at this size ("Muziekkamer") takes
		# the 12 px floor on its own before it wraps
		var f := nm.get_theme_font("font")
		if f != null and naam_maat > UiThema.VLOER and f.get_string_size(nm.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(UiThema.VLOER, naam_maat)).x > tekst_breed:
			_letter(nm, UiThema.VLOER)
		nm.custom_minimum_size = Vector2(tekst_breed, UiThema.wrap_hoogte(nm, tekst_breed))
		hoogst = maxf(hoogst, rij.get_combined_minimum_size().y + 4.0)
	for b in _knoppen():
		b.custom_minimum_size = Vector2(_rail_kolom, float(UiThema.HOT) if b == _kaart else hoogst)
	_spiegel_kaart()
	return hoogst

## The width the rail takes of the shell.  `scherm_breed` is the shell's own
## width (0 = unknown: the roomy columns).
func rail_breedte(scherm_breed: float = 0.0) -> float:
	_rail_kolom = RAIL_BREED_SMAL if scherm_breed > 0.0 and scherm_breed < RAIL_RUIM_VANAF \
		else RAIL_BREED
	return RAIL_KOLOMMEN * _rail_kolom + (RAIL_KOLOMMEN - 1) * GAT
