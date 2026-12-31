class_name UiPlattegrond
extends Control
## The map sheet (world.md §6.3/§7.3): the hotel as a TOWER, seen from the side.
##
## Owner, 2026-09-24: the hotel has to feel big and tall, like Habbo Hotel, so
## the map is a cross-section of the building — one row per floor
## (`Kamer.etage`), the top floor at the top and the cellar at the bottom.  In
## every row the room the lift stops in comes first; the floor's other rooms
## follow in the order their doors join them, so a door between two cells side
## by side is drawn in the gap between them (a gate dashed).  Down the left runs
## the lift shaft: a line through one small round floor button per row
## (`Rooms.etage_teken`), lit on the floor the child is on, and that floor's
## whole row wears a faint sunny band.  Every cell wears its own floor colour
## and the room you are in is the sunny one, so the plan reads as a building
## and not as a menu (`scenes/main.gd::_toren`).  It is the lift's panel too
## (2026-09-24..25, and again since 2026-11-19: "Ik wil de trap weghalen en
## weer vervangen voor een selectie menu").
##
## The table is COMPUTED from `Rooms` (`kaart()`), never written down: a room
## added later gets a cell on its own floor without anyone touching this file.
##
## A FLOOR WRAPS (2026-10-07, the four new rooms: five on the ground floor and
## five on the first).  `kaart()` stays the tower's table — one row per floor,
## a column per room — but on a sheet too narrow for that many cells a floor
## goes on over a second LINE, under its first one and inside its own sunny
## band: a floor wraps before a cell drops under `CEL_MIN` or a room's name has
## to break (HOTEL.md §9: the word stays whole).  The phone sheet then shows
## three cells a line.
##
## THE TOWER SCROLLS (2026-12-31, ten rooms more: eleven floors fit no screen).
## Until then the cells gave up their air so that the whole tower fitted the
## sheet; now every cell keeps its roomy size and this control is a WINDOW on the
## tower (`_vel`, the whole plan, in a `ScrollContainer`): the sheet's title and
## its button stay where they are, the window shows as much of the tower as the
## sheet has left, a finger rolls it.  It opens on the floor the child is on — or on the room that just
## opened (`doel_kamer`) — in the middle, and the building simply runs on out of
## the window, under a soft fade where there is more.
##
## WHY THIS LAYS ITSELF OUT.  This used to be a `GridContainer` of `Button`s
## with an anchored `VBoxContainer` inside every button.  A `Button` is not a
## `Container`: it never sorts that child, so the column kept the size the
## anchors gave it at the moment it was added and the words ended up half a
## sheet to the right of their own cell, while the grid stretched its columns to
## 530 units inside the sheet's `ScrollContainer`.  There is no container here
## round the cells and no child carries an anchor: `_leg_uit()` gives every button
## and every label its `position` and its `size` in units, measured first
## (`get_minimum_size`, `UiThema.wrap_hoogte`), and the control reports the
## height of its window as its own minimum so the sheet can measure it.

signal kamer_gekozen(kamer: String)
## A room the adventure has not opened yet was tapped: the map said how many
## stars are still to earn (`zin`) and went nowhere.
signal slot_getikt(kamer: String, zin: String)
## A finger rolled the tower and it stands still again (the probe, `scenes/main.gd`).
signal gerold()

## THE ADVENTURE'S MAP (2026-12-28, `hotel/avontuur.gd`).  A room that is still
## shut keeps its cell and its name, wears a lock where its pictogram was, is
## pale, and carries the stars still to earn in its corner ("3 ⭐").  The room
## that opens NEXT has the sunny rim and a small bar along its foot that fills
## as the stars come in.  A tap on a shut room is no dead end and no counted
## tap: a line appears over the map, "🔒 Nog 3 ⭐ voor het zwembad", and the
## map stays.  A room with a cup (`Avontuur.beker`) shows it in its corner.
const SLOT_GRIJS := Color("#E9E2DA")
const SLOT_INKT := Color("#6F645C")
const BALK_HOOG := 5.0
const ZEG_S := 2.8

const GAT := 8            ## air between two cells — the doors are drawn in it
const GAT_KRAP := 4       ## ... and this little on a phone
const CEL_WENS := 64      ## the width a cell would like: a 48 tap target plus air
const CEL_MIN := 56       ## ... and the least it takes, when a phone has no more
const CEL_MAX := 120
const CEL_HOOG := 0.6     ## a floor of a tower is wide and low
const CEL_HOOG_MIN := 70  ## the picture at its full size over a whole word (2026-12-31: the tower rolls)
const LUCHT := 4.0        ## between a cell's edge and its text
const LUCHT_KRAP := 2.0   ## ... in a cell under CEL_WENS, where "Zwembad" needs it all
const SCHACHT := 36       ## the lift shaft column on the left, its air included
const SCHACHT_KRAP := 24  ## ... on a phone
const KABEL_DIK := 2.0    ## the cable in the shaft
const KNOP_R_MAX := 14.0  ## radius of a floor button in the shaft
const ICOON_MIN := 16     ## the picture never shrinks past this — the cell grows
const DEUR_DIK := 6.0     ## the doorway stroke in the gap
const DEUR_DEEL := 0.4    ## ... spanning this much of the shared edge
const BADGE_MIN := 18.0
const BAND_ALFA := 0.35   ## the sunny band behind the floor the child is on

## THE TOWER IS A BUILDING (2026-12-28, owner: "progressie dat het kind steeds
## hoger op in het hotel kan komen"; 2026-12-31: eleven floors).  Behind the
## cells `UiTorenbeeld` draws it: the cellars in the earth, the hotel's walls up
## to its roof with the fair on it, and over the roof a slim tower through the
## sky to the rocket.  The air for that stands between the floors:
const TOP_LUCHT := 58.0     ## over the top floor: the nose of the rocket, the stars
const TOREN_LUCHT := 26.0   ## over every other floor of the slim tower
const FEEST_LUCHT := 40.0   ## over the roof's own floor: the wheel, the tent, the lights
const DAK := 20.0           ## the roof edge, between the hotel's top floor and the roof
const GROND := 14.0         ## grass, between the ground floor and the cellar
const VOET := 12.0          ## earth under the deepest cellar
## The window: the fade at an edge with more behind it, the round corners where
## the tower ends, and the least it is high.
const WAAS := 30.0
const RONDING := 12.0
const VENSTER_MIN := 96.0
## The room on the roof: what stands higher is the slim tower.
const DAK_KAMER := "dakterras"

var _maten: Dictionary = {}
var _cellen: Dictionary = {}   ## kamer id -> {knop, icoon, naam, badge, plek}
var _deuren: Array = []        ## [{a: Vector2i, b: Vector2i, poort: bool, sleutel}], each pair once
var _etages: Array[int] = []   ## the floors top-down: row r is `_etages[r - 1]`
var _kolommen := 1
## The layout: cells per line (`_kolommen`, unless the sheet is too narrow and
## a floor wraps), the first line of every floor row (0-based, row r of
## `kaart()` starts at `_lijn_start[r - 1]`) and the number of lines in all.
var _per_lijn := 1
var _lijn_start: Array[int] = []
var _lijnen := 1
## Where every line of cells starts (0-based, as `_vak` counts them), and the
## height of the whole tower.
var _lijn_y: Array[float] = []
var _hoog := 0.0
var _beeld: Dictionary = {}   ## `beeld_maten()` of this layout: the picture is drawn many times
var _cel := Vector2(CEL_MAX, CEL_MAX * CEL_HOOG)
var _gat := float(GAT)
var _schacht := float(SCHACHT)
var _lucht := LUCHT
var _bezig := false
## The window (`_rol`), the whole plan that rolls in it (`_vel`: the picture, the
## cells), what moves in the picture, and the fade over the window's edges.
var _rol: ScrollContainer = null
var _vel: Control = null
var _leven: Leven = null
var _over: Control = null
## A finger is rolling the tower: the cell it lifts off from is no tap, and
## neither is the touch that stops a tower still rolling (`_neer_rolt`).
var _veegt := false
var _neer_rolt := false
var _volgt := true            ## still on its opening place: no finger yet

# ------------------------------------------------------------------ de toren

## `kamer id -> Vector2i(kolom, rij)`, one-based: row 1 is the top floor
## (`Rooms.etages()`), column 1 the room the lift stops in on that floor.
## Computed from `Rooms` every time, so every room of `lijst()` has a cell.
static func kaart() -> Dictionary:
	var uit: Dictionary = {}
	var rij := 0
	for e in Rooms.etages():
		rij += 1
		var kol := 0
		for id in rij_van(int(e)):
			kol += 1
			uit[id] = Vector2i(kol, rij)
	return uit

## As many columns as the widest floor has rooms.
static func kolommen() -> int:
	var n := 1
	for e in Rooms.etages():
		n = maxi(n, Rooms.op_etage(int(e)).size())
	return n

## One row per floor.
static func rijen() -> int:
	return maxi(1, Rooms.etages().size())

## The rooms of floor `e` from left to right.  The lift's room first; every next
## cell is then a room with a door to the cell before it when there is one, so
## rooms joined by a door stand side by side wherever one row allows it (the
## door is drawn in their gap); otherwise the nearest room left on the floor —
## breadth-first over the floor's own doors from the lift — and a room without
## a door on its floor last, in `lijst()` order.
static func rij_van(e: int) -> Array[String]:
	var alle := Rooms.op_etage(e)
	var rij: Array[String] = []
	if alle.is_empty():
		return rij
	var begin := Rooms.lift_kamer(e)
	if begin.is_empty():
		begin = alle[0]
	var dichtbij: Array[String] = [begin]
	var i := 0
	while i < dichtbij.size():
		for n in _deur_buren(dichtbij[i], alle):
			if not dichtbij.has(n):
				dichtbij.append(n)
		i += 1
	for id in alle:
		if not dichtbij.has(id):
			dichtbij.append(id)
	rij.append(begin)
	while rij.size() < dichtbij.size():
		var volgende := ""
		for n in _deur_buren(rij[rij.size() - 1], alle):
			if not rij.has(n):
				volgende = n
				break
		if volgende.is_empty():
			for id in dichtbij:
				if not rij.has(id):
					volgende = id
					break
		rij.append(volgende)
	return rij

## The rooms of `alle` (one floor) this room has a door to, in door order.
static func _deur_buren(id: String, alle: Array[String]) -> Array[String]:
	var uit: Array[String] = []
	var r := Rooms.get_kamer(id)
	if r == null:
		return uit
	for dr in r.deuren:
		var naar := str(dr.get("naar", ""))
		if alle.has(naar) and not uit.has(naar):
			uit.append(naar)
	return uit

# ------------------------------------------------------------------ bouwen

func bouw(mt: Dictionary) -> void:
	name = "Plattegrond"
	_maten = mt
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# The gaps are not a tap target; the buttons are tested on their own.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	for k in get_children():
		remove_child(k)
		k.queue_free()
	_cellen.clear()
	_deuren.clear()
	_maak_venster()
	_etages = Rooms.etages()
	_kolommen = kolommen()
	var plaatsen := kaart()
	for id in Rooms.lijst():
		if plaatsen.has(id):
			_maak_cel(id, plaatsen[id])
	_zoek_deuren()
	_leg_uit()

## The window and the plan in it.  The plan is one block, centred in the window,
## as wide as its own cells.
func _maak_venster() -> void:
	_rol = ScrollContainer.new()
	_rol.name = "Torenrol"
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_rol.scroll_deadzone = UiBlad.VEEG_DODE_ZONE
	add_child(_rol)
	_vel = Control.new()
	_vel.name = "Vel"
	_vel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vel.clip_contents = true        # a mountain does not stand outside the sky
	_vel.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_vel.draw.connect(_teken)
	_rol.add_child(_vel)
	_leven = Leven.new(self)
	_vel.add_child(_leven)           # behind every cell
	_over = Control.new()
	_over.name = "Waas"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_teken_waas)
	add_child(_over)
	_rol.scroll_started.connect(func() -> void:
		_volgt = false
		_veegt = true)
	# a frame later: the cell under the lifting finger hears its release first
	_rol.scroll_ended.connect(func() -> void:
		set_deferred("_veegt", false)
		gerold.emit())
	_rol.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed \
				and (ev as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
			_volgt = false)          # the wheel
	_rol.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _over.queue_redraw())
	_rol.sort_children.connect(_na_sorteren)

func _maak_cel(id: String, plek: Vector2i) -> void:
	var r := Rooms.get_kamer(id)
	if r == null:
		return
	var slot := not Avontuur.is_open(State.s, id)
	var eerst := slot and Avontuur.volgende(State.s) == id
	var nog := Avontuur.nog(State.s, id)
	var b := Button.new()
	b.name = "P" + id
	b.text = ""                      # the two labels below are the whole cell
	b.tooltip_text = UiTekst.avontuur_slot(nog, Avontuur.met_lidwoord(id)) if slot \
		else UiTekst.ga_naar(r.naam)
	b.focus_mode = Control.FOCUS_ALL
	_kleed(b, id, r, slot, eerst)
	_vel.add_child(b)
	var icoon := _label("Icoon", UiTekst.AVONTUUR_SLOT_ICOON if slot else r.icoon,
		maxi(UiThema.VLOER, int(_maten.get("icoon", 20))))
	b.add_child(icoon)
	var naam := _label("Naam", r.naam,
		maxi(UiThema.VLOER, int(_maten.get("klein", UiThema.VLOER))))
	naam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if slot:
		naam.add_theme_color_override("font_color", SLOT_INKT)
		icoon.modulate.a = 0.75
	b.add_child(naam)
	var badge: Label = null
	var beker := 0 if slot or not Avontuur.aan else Avontuur.beker(State.s, id)
	if slot:
		# the stars still to earn, where a waiting guest's counter would hang
		badge = _label("Slot", UiTekst.avontuur_nog(nog), UiThema.VLOER)
		badge.add_theme_stylebox_override("normal", UiThema.vulling(UiThema.vlak(
			UiThema.ZON if eerst else UiThema.WIT, 999, 2, UiThema.WIT), 5, 1))
		b.add_child(badge)
	elif Avontuur.onbezocht(State.s).has(id):
		# open, and the child has not been there yet (2026-12-31: six rooms can open
		# at once, two of them in the cellar, and the map showed them like any other)
		badge = _label("Nieuw", UiTekst.NIEUW_ICOON, UiThema.VLOER + 1)
		badge.add_theme_stylebox_override("normal",
			UiThema.vulling(UiThema.vlak(UiThema.ZON, 999, 2, UiThema.WIT), 5, 1))
		b.add_child(badge)
	elif _wacht(id) > 0:
		badge = _label("Wacht", str(_wacht(id)), UiThema.VLOER)
		badge.add_theme_stylebox_override("normal",
			UiThema.vulling(UiThema.vlak(UiThema.PERZIK, 999, 2, UiThema.WIT), 5, 1))
		b.add_child(badge)
	elif beker > 0:
		# the room's cup (every game of it has its sticker, silver or gold rim)
		badge = _label("Beker", Avontuur.beker_icoon(beker), UiThema.VLOER + 2)
		b.add_child(badge)
	var balk: Control = null
	if eerst:
		balk = _voortgang(Avontuur.voortgang(State.s, id))
		b.add_child(balk)
	b.button_down.connect(func() -> void: _neer_rolt = _veegt)
	b.pressed.connect(func() -> void:
		if _veegt or _neer_rolt:
			return            # the end of a swipe, or the touch that stops the roll
		if not Avontuur.is_open(State.s, id):
			_zeg_slot(id)
			return
		Snd.tik()
		kamer_gekozen.emit(id))
	_cellen[id] = {"knop": b, "icoon": icoon, "naam": naam, "badge": badge, "plek": plek,
		"slot": slot, "balk": balk}

## The bar along the foot of the room that opens next: a pale track and a
## sunny fill, `deel` (0..1) of the way from the step before it.
func _voortgang(deel: float) -> Control:
	var spoor := Panel.new()
	spoor.name = "Voortgang"
	spoor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spoor.add_theme_stylebox_override("panel", UiThema.vlak(UiThema.WIT, 999, 0))
	var vul := Panel.new()
	vul.name = "Vul"
	vul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vul.add_theme_stylebox_override("panel", UiThema.vlak(UiThema.PERZIK_D, 999, 0))
	spoor.add_child(vul)
	spoor.set_meta("deel", clampf(deel, 0.0, 1.0))
	return spoor

## A shut room was tapped: a line over the map says how far it still is, for a
## moment, and the map stays as it is.  Not a toast — a toast hangs UNDER a
## sheet — and not a tap the rekenwacht counts or refuses.
var _zeg: Label = null
var _zeg_tw: Tween = null
func _zeg_slot(id: String) -> void:
	var zin := Hotel.zeg_slot(id, false)
	if _zeg == null or not is_instance_valid(_zeg):
		_zeg = _label("Zeg", zin, maxi(UiThema.VLOER, int(_maten.get("klein", UiThema.VLOER)) + 1))
		_zeg.add_theme_color_override("font_color", UiThema.WIT)
		_zeg.add_theme_stylebox_override("normal",
			UiThema.vulling(UiThema.vlak(UiThema.PERZIK_D, 999, 0), 14, 7))
		_zeg.z_index = 2
		_vel.add_child(_zeg)
	_zeg.text = zin
	_zeg.visible = true
	_zeg.modulate.a = 1.0
	var m := _zeg.get_combined_minimum_size()
	_zeg.size = m
	# over the tapped room, inside what the window shows of the plan, never over
	# the cell's own word
	var cel: Button = _cellen[id]["knop"]
	var zicht := in_beeld()
	var x := clampf(cel.position.x + cel.size.x * 0.5 - m.x * 0.5, 0.0, maxf(0.0, _vel.size.x - m.x))
	var y := cel.position.y - m.y - 2.0
	if y < zicht.position.y + 2.0:
		y = cel.position.y + cel.size.y + 2.0
	_zeg.position = Vector2(x, y)
	if _zeg_tw != null and _zeg_tw.is_valid():
		_zeg_tw.kill()
	_zeg_tw = null
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_zeg_tw = create_tween()
		_zeg_tw.tween_interval(ZEG_S)
		_zeg_tw.tween_property(_zeg, "modulate:a", 0.0, 0.4)
	slot_getikt.emit(id, zin)

## What the map said about the last shut room tapped ("" = nothing on it now).
func zegt() -> String:
	return _zeg.text if _zeg != null and is_instance_valid(_zeg) and _zeg.visible else ""

## Is room `id` drawn as shut?  (For the tests and the probe.)
func op_slot(id: String) -> bool:
	return _cellen.has(id) and bool(_cellen[id].get("slot", false))

func _label(naam: String, tekst: String, maat: int) -> Label:
	var l := Label.new()
	l.name = naam
	l.text = tekst
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", maxi(UiThema.VLOER, maat))
	l.add_theme_color_override("font_color", UiThema.INKT)
	return l

## A cell wears its own floor (art-sound-rules.md §2.3), lightened towards the
## paper so the ink on it stays readable; the room the child is in is the sunny
## one, exactly like the pressed chip in the room bar.
##
## A room that is still shut (`slot`) is pale grey with a faint memory of its
## floor; the one that opens next (`eerst`) has the sunny rim of a goal.
func _kleed(b: Button, id: String, r, slot := false, eerst := false) -> void:
	var kl := _vloerkleur(r).lerp(UiThema.WIT, 0.35)
	var nu := id == World.kamer_nu()
	if nu:
		kl = kl.lerp(UiThema.ZON, 0.45)
	var rand := 3 if nu else 2
	var randkl := UiThema.PERZIK_D if nu else UiThema.KURK
	if slot:
		kl = SLOT_GRIJS.lerp(_vloerkleur(r), 0.12)
		rand = 3 if eerst else 2
		randkl = UiThema.ZON.darkened(0.12) if eerst else SLOT_GRIJS.darkened(0.12)
	b.add_theme_stylebox_override("normal", UiThema.vlak(kl, 10, rand, randkl))
	b.add_theme_stylebox_override("hover", UiThema.vlak(kl.darkened(0.06), 10, rand, randkl))
	var in_druk := UiThema.vlak(kl.darkened(0.12), 10, maxi(rand, 3), UiThema.PERZIK_D)
	b.add_theme_stylebox_override("pressed", in_druk)
	b.add_theme_stylebox_override("hover_pressed", in_druk)
	b.add_theme_stylebox_override("focus",
		UiThema.vlak(Color(0, 0, 0, 0), 10, 3, UiThema.PERZIK_D))

## The first colour of the room's floor pattern — the pool is its water, not the
## lawn it stands on, or it would be the garden twice.
static func _vloerkleur(r) -> Color:
	if r == null:
		return ArtVloer.PLANK[0]
	# a room with colours of its own (the ten of 2026-12-31)
	var eigen: Array = (r.kleuren as Dictionary).get("vloer", [])
	if not eigen.is_empty():
		return eigen[0]
	var bad: Dictionary = r.bad
	if not bad.is_empty():
		return ArtVloer.BADWATER[0]
	var soort := str(r.vloer)
	if soort == "loper":
		return ArtVloer.LOPER_M[0]
	if soort == "zacht":
		return ArtVloer.ZACHT[0]
	if soort == "tegel":
		return ArtVloer.TEGEL[0]
	if soort == "gras":
		return ArtVloer.GRAS[0]
	return ArtVloer.PLANK[0]

## The waiting-guest counter per room; `Hotel` owns the number (W2).
func _wacht(id: String) -> int:
	if not Hotel.has_method("wacht_in"):
		return 0
	return int(Hotel.call("wacht_in", id))

## Every door between two cells side by side on one line, once per pair.  A
## door the tower cannot show (two rooms of one floor that are not side by
## side, like the gang's doors to kamer 2 and the kitchen, or two rooms a
## wrapped floor put on different lines) is left out rather than drawn across
## the map; the lift is no door and is the lift shaft instead.  Found again
## with every layout: where a floor wraps decides who stands side by side.
func _zoek_deuren() -> void:
	_deuren.clear()
	var gezien: Dictionary = {}
	for id in _cellen:
		var r := Rooms.get_kamer(id)
		if r == null:
			continue
		for dr in r.deuren:
			var naar := str(dr.get("naar", ""))
			if not _cellen.has(naar):
				continue
			var a: Vector2i = _cellen[id]["plek"]
			var b: Vector2i = _cellen[naar]["plek"]
			var va := _vak(a)
			var vb := _vak(b)
			if va.y != vb.y or absi(va.x - vb.x) != 1:
				continue
			var sleutel := "%s|%s" % [id, naar] if id < naar else "%s|%s" % [naar, id]
			if gezien.has(sleutel):
				continue
			gezien[sleutel] = true
			_deuren.append({"a": a, "b": b, "poort": bool(dr.get("poort", false)),
				"sleutel": sleutel})

# ------------------------------------------------------------------ meten

func _ready() -> void:
	_leg_uit()
	# What the sheet leaves the window is only known once the sheet's column has
	# laid out its other children, and that does not resize this control: so every
	# sort of the column looks once more, a frame later.  Stable: an unchanged
	# plan changes no minimum size, and the column does not sort again.
	var kolom := get_parent() as Container
	if kolom != null and not kolom.sort_children.is_connected(_na_sorteren):
		kolom.sort_children.connect(_na_sorteren)

func _na_sorteren() -> void:
	if not _bezig:
		_leg_uit.call_deferred()

func _notification(wat: int) -> void:
	if wat == NOTIFICATION_RESIZED and _rol != null:
		_rol.size = size
		_over.size = size
		_na_sorteren()

## The width the sheet really gives the plan.  Before the first layout pass the
## parent has no size yet, so the sheet's own rule (`UiBlad`) answers instead —
## that way the height this control reports to `UiBlad._meet()` is already the
## height it will have, and the sheet does not end up with a hole in it.
func _beschikbaar() -> float:
	var ouder := get_parent() as Control
	if ouder != null and ouder.size.x > 1.0:
		return ouder.size.x
	var kader := _blad_kader()
	if kader.x > 1.0:
		return minf(float(UiBlad.BREED), maxf(240.0, kader.x - 2.0 * UiBlad.RAND)) \
			- 2.0 * UiBlad.VULLING
	return float(SCHACHT) + GAT + float(_kolommen * CEL_MAX + (_kolommen - 1) * GAT)

## The screen the sheet is on; zero without one.
static func _blad_kader() -> Vector2:
	if Ui.bladlaag != null and is_instance_valid(Ui.bladlaag):
		return Ui.bladlaag.size
	return Vector2.ZERO

## The whole plan: cell size from the width, then every button and every label
## placed by hand.  Re-entrant-safe — writing `custom_minimum_size` makes the
## sheet sort again, which comes straight back here as NOTIFICATION_RESIZED.
func _leg_uit() -> void:
	if _bezig or _cellen.is_empty():
		return
	_bezig = true
	# On a narrow sheet this gives way in turn: first the gaps, then the lift
	# shaft, then the air round the text, and only then the cells — a floor
	# with more rooms than fit wraps onto a second line rather than one cell
	# dropping under 56 (a 48 tap target plus air) or one name breaking in two.
	var keus := _breedte_keus(_beschikbaar())
	_per_lijn = int(keus["k"])
	_gat = float(keus["gat"])
	_schacht = float(keus["schacht"])
	_lucht = float(keus["lucht"])
	var cel_w := float(keus["cel"])
	_cel = Vector2(cel_w, maxf(maxf(CEL_HOOG_MIN, round(cel_w * CEL_HOOG)),
		ceilf(_tekst_hoogte(cel_w) + 2.0 * _lucht)))
	_tel_lijnen()
	var maat := Vector2(_breedte(), _hoog)
	if _vel.custom_minimum_size != maat:
		_vel.custom_minimum_size = maat
	for id in _cellen:
		_zet_cel(_cellen[id])
	_zoek_deuren()
	_beeld = beeld_maten()
	_vel.queue_redraw()
	_leven.size = maat
	_leven.queue_redraw()
	_over.queue_redraw()
	# ... and the window on it, as high as the sheet leaves it
	var venster := Vector2(0.0, minf(_ruimte(), _hoog))
	if absf(custom_minimum_size.y - venster.y) > 0.5:
		custom_minimum_size = venster
	if not (get_parent() is Container):
		size = Vector2(maat.x, venster.y)
	# a Control keeps the size its minimum once forced on it: the plan was wider
	# before it knew its fonts
	if size.x > 1.0:
		_rol.size = size
		_over.size = size
	_bezig = false
	if _volgt and is_inside_tree():
		_zet_midden.call_deferred()

## The height the sheet has for this window: the sheet's own limit, minus
## everything else in its column — its title, its hint, its button — and the gaps
## between them.  The whole tower outside a sheet.
func _ruimte() -> float:
	var kader := _blad_kader()
	var kolom := get_parent() as BoxContainer
	if kader.y <= 1.0 or kolom == null:
		return _hoog
	var vrij := UiBlad._hoogst(kader) - 2.0
	var n := 0
	for kind in kolom.get_children():
		var c := kind as Control
		if c == null or not c.visible:
			continue
		n += 1
		if c == self:
			continue
		var l := c as Label
		if l != null and l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			# an autowrapping label claims one letter a line until it is laid out
			vrij -= UiThema.wrap_hoogte(l, _beschikbaar())
			continue
		var h := c.get_combined_minimum_size().y
		for kk in c.get_children():       # a row that is not laid out yet says 0
			if kk is Control and (kk as Control).visible:
				h = maxf(h, (kk as Control).get_combined_minimum_size().y)
		vrij -= h
	return maxf(VENSTER_MIN, vrij - float(kolom.get_theme_constant("separation")) * float(maxi(0, n - 1)))

## How many cells a line gets and with which gaps, shaft and air: the most
## cells per line (every floor on one line if it can), each step of air given
## up before a line loses a cell, and a step only taken when the cell is under
## `CEL_WENS` without it.  A layout is good when the cell is a tap target with
## air (`CEL_MIN`) and the longest room name fits it on one line at the 12 px
## floor.  `{k, gat, schacht, lucht, cel}`.
func _breedte_keus(breedte: float) -> Dictionary:
	var trappen := [[GAT, SCHACHT, LUCHT], [GAT_KRAP, SCHACHT, LUCHT],
		[GAT_KRAP, SCHACHT_KRAP, LUCHT], [GAT_KRAP, SCHACHT_KRAP, LUCHT_KRAP]]
	var woord := _langste_naam(UiThema.VLOER)
	for k in range(_kolommen, 0, -1):
		for i in trappen.size():
			var trap: Array = trappen[i]
			var cel := minf(_cel_breed(breedte, float(trap[1]), float(trap[0]), k), float(CEL_MAX))
			var laatste := i == trappen.size() - 1
			if cel < float(CEL_WENS) and not laatste:
				continue
			if cel >= float(CEL_MIN) and woord <= cel - 2.0 * float(trap[2]):
				return {"k": k, "gat": trap[0], "schacht": trap[1], "lucht": trap[2], "cel": cel}
	# not even one cell a line fits: the tightest step, and the cell keeps its
	# minimum (the sheet is narrower than any phone this game knows)
	var krap: Array = trappen[trappen.size() - 1]
	return {"k": 1, "gat": krap[0], "schacht": krap[1], "lucht": krap[2],
		"cel": clampf(_cel_breed(breedte, float(krap[1]), float(krap[0]), 1),
			float(CEL_MIN), float(CEL_MAX))}

## The widest room name at this font size, in units.
func _langste_naam(maat: int) -> float:
	var breedst := 0.0
	for id in _cellen:
		var naam: Label = _cellen[id]["naam"]
		var f := naam.get_theme_font("font")
		if f != null:
			breedst = maxf(breedst,
				f.get_string_size(naam.text, HORIZONTAL_ALIGNMENT_CENTER, -1, maat).x)
	return breedst

## The floor of the roof; over it the slim tower.  A hotel without that room (a
## test's own) has its roof on the top floor.
func dak_etage() -> int:
	if Rooms.bestaat(DAK_KAMER):
		return Rooms.etage(DAK_KAMER)
	return _etages[0] if not _etages.is_empty() else 0

## Does floor `e` stand in the slim tower over the roof?
func in_toren(e: int) -> bool:
	return e > dak_etage()

## Which line every floor starts on and where every line stands: a floor takes
## as many lines as its rooms need at `_per_lijn` cells a line, and over it the
## air its part of the building asks for (`_lucht_boven`).
func _tel_lijnen() -> void:
	_lijn_start.clear()
	_lijn_y.clear()
	var y := 0.0
	for i in _etages.size():
		_lijn_start.append(_lijn_y.size())
		y += _lucht_boven(i)
		for _n in maxi(1, ceili(Rooms.op_etage(_etages[i]).size() / float(maxi(1, _per_lijn)))):
			_lijn_y.append(y)
			y += _cel.y + _gat
	_lijnen = maxi(1, _lijn_y.size())
	_hoog = y - _gat * 0.5 + VOET

## The air over floor row `i` (0-based), besides the gap every line has.
func _lucht_boven(i: int) -> float:
	var e := _etages[i]
	var dak := dak_etage()
	if i == 0:
		return TOP_LUCHT if e > dak else FEEST_LUCHT
	if e > dak:
		return TOREN_LUCHT
	if e == dak:
		return FEEST_LUCHT
	if _etages[i - 1] == dak:
		return DAK
	if e < 0 and _etages[i - 1] >= 0:
		return GROND
	return 0.0

## The word is measured BEFORE the height is fixed: a cell that cannot show
## its picture and its word without them overlapping is a taller cell, not a
## smaller picture.  On a phone "Muziekkamer" drops to the 12 px floor rather
## than breaking in two (HOTEL.md §9: pictogram AND word, always readable).
func _tekst_hoogte(cel_w: float) -> float:
	var nodig := 0.0
	for id in _cellen:
		nodig = maxf(nodig, _meet_tekst(_cellen[id], cel_w - 2.0 * _lucht))
	return nodig

## The cell width that fills `breedte` with this shaft and these gaps, `k` a line.
func _cel_breed(breedte: float, schacht_b: float, gat_b: float, k: int) -> float:
	var n := float(maxi(1, k))
	return floor((breedte - schacht_b - gat_b - (n - 1.0) * gat_b) / n)

## Where column 1 begins: after the shaft and half a gap.
func _links() -> float:
	return _schacht + _gat * 0.5

## The width of the whole plan: shaft, the cells of a line, the gaps between
## them and half a gap of wall on their right.
func _breedte() -> float:
	var k := float(_per_lijn)
	return _links() + k * _cel.x + (k - 0.5) * _gat

## ... and of the slim tower over the roof: its shaft and as many cells as its
## widest floor has.
func toren_breed() -> float:
	var n := 1
	for e in _etages:
		if in_toren(e):
			n = maxi(n, mini(_per_lijn, Rooms.op_etage(e).size()))
	return _links() + n * _cel.x + (n - 0.5) * _gat

## Where a cell of `kaart()` stands on the sheet: `Vector2i(column, line)`,
## both 0-based — its floor's first line, and the next one after `_per_lijn`
## rooms.
func _vak(plek: Vector2i) -> Vector2i:
	var k := maxi(1, _per_lijn)
	var rij := clampi(plek.y - 1, 0, maxi(0, _lijn_start.size() - 1))
	var begin: int = _lijn_start[rij] if not _lijn_start.is_empty() else plek.y - 1
	return Vector2i((plek.x - 1) % k, begin + (plek.x - 1) / k)

## The top of line `n` (0-based).
func _lijn(n: int) -> float:
	return _lijn_y[clampi(n, 0, _lijn_y.size() - 1)] if not _lijn_y.is_empty() else 0.0

## The top-left corner of a cell.
func _hoek(plek: Vector2i) -> Vector2:
	var v := _vak(plek)
	return Vector2(_links() + v.x * (_cel.x + _gat), _lijn(v.y))

## The lines floor row `rij` (1-based) takes: `Vector2i(first, last)`, 0-based.
func _lijnen_van(rij: int) -> Vector2i:
	if _lijn_start.is_empty():
		return Vector2i(rij - 1, rij - 1)
	var i := clampi(rij - 1, 0, _lijn_start.size() - 1)
	var eind := (_lijn_start[i + 1] if i + 1 < _lijn_start.size() else _lijnen) - 1
	return Vector2i(_lijn_start[i], eind)

## How much height this cell's picture and word need at this width, and what
## font size the word gets: the biggest that still keeps the name on one line,
## never under the 12 px floor.  `naam_h` is remembered for `_zet_cel`.
func _meet_tekst(c: Dictionary, breed: float) -> float:
	var naam: Label = c["naam"]
	var maat := maxi(UiThema.VLOER, int(_maten.get("klein", UiThema.VLOER)))
	var f := naam.get_theme_font("font")
	if f != null:
		while maat > UiThema.VLOER \
				and f.get_string_size(naam.text, HORIZONTAL_ALIGNMENT_CENTER, -1, maat).x > breed:
			maat -= 1
	naam.add_theme_font_size_override("font_size", maat)
	var naam_h := UiThema.wrap_hoogte(naam, breed)
	c["naam_h"] = naam_h
	# and the smallest picture this map is willing to show under it
	var icoon: Label = c["icoon"]
	icoon.add_theme_font_size_override("font_size", ICOON_MIN)
	return naam_h + 2.0 + icoon.get_minimum_size().y

## One cell: the picture centred at the top, the word centred under it, the
## waiting badge in the corner — all of it inside the button's rectangle, which
## is what `tests/test_plattegrond.gd` measures.
func _zet_cel(c: Dictionary) -> void:
	var plek: Vector2i = c["plek"]
	var knop: Button = c["knop"]
	knop.position = _hoek(plek)
	knop.size = _cel
	var breed := _cel.x - 2.0 * _lucht
	var binnen := _cel.y - 2.0 * _lucht
	var naam: Label = c["naam"]
	naam.size = Vector2(breed, naam.size.y)
	var naam_h := minf(float(c.get("naam_h", 0.0)), binnen)
	# The picture is capped at 45 % of the cell and then shrinks until the word
	# fits under it — a colour-emoji line is much taller than its font size.
	var icoon: Label = c["icoon"]
	var maat := maxi(ICOON_MIN,
		int(minf(float(_maten.get("icoon", 20)), floor(_cel.y * 0.45))))
	var ic_h := 0.0
	while true:
		icoon.add_theme_font_size_override("font_size", maat)
		ic_h = icoon.get_minimum_size().y
		if ic_h + 2.0 + naam_h <= binnen or maat <= ICOON_MIN:
			break
		maat -= 1
	ic_h = minf(ic_h, maxf(0.0, binnen - naam_h - 2.0))
	# the room that opens next keeps its foot for the bar of the adventure
	var voet := BALK_HOOG + 3.0 if c.get("balk", null) is Control else 0.0
	var y := maxf(_lucht, (_cel.y - voet - (ic_h + 2.0 + naam_h)) * 0.5)
	icoon.position = Vector2(_lucht, y)
	icoon.size = Vector2(breed, ic_h)
	naam.position = Vector2(_lucht,
		clampf(y + ic_h + 2.0, _lucht, _cel.y - voet - _lucht - naam_h))
	# The word's minimum is its OWN measurement, written down: `UiBlad._wrap()`
	# hands every autowrapping label without one the full width of the sheet,
	# and a Control is never smaller than its minimum — that is how the names
	# ended up 532 units wide, half a sheet to the right of their cells.
	naam.custom_minimum_size = Vector2(breed, naam_h)
	naam.size = Vector2(breed, naam_h)
	var badge: Label = c["badge"]
	if badge != null:
		var m := badge.get_combined_minimum_size()
		badge.size = Vector2(clampf(m.x, BADGE_MIN, _cel.x - 6.0),
			clampf(m.y, BADGE_MIN, _cel.y - 6.0))
		badge.position = Vector2(_cel.x - badge.size.x - 3.0, 3.0)
		# a shut room: its lock stands in what the stars in the corner leave of
		# the cell's width, never under them
		if bool(c.get("slot", false)):
			icoon.size.x = maxf(icoon.get_minimum_size().x, badge.position.x - _lucht)
	var balk = c.get("balk", null)
	if balk is Control:
		var bb := balk as Control
		bb.position = Vector2(8.0, _cel.y - BALK_HOOG - 4.0)
		bb.size = Vector2(maxf(8.0, _cel.x - 16.0), BALK_HOOG)
		var vul := bb.get_node_or_null("Vul") as Control
		if vul != null:
			vul.position = Vector2.ZERO
			vul.size = Vector2(maxf(BALK_HOOG, bb.size.x * float(bb.get_meta("deel", 0.0))), BALK_HOOG)

# ------------------------------------------------------------------ tekenen

## What the picture is drawn from (`UiTorenbeeld`): the plan's own measures, one
## row per floor — `top` .. `vloer` is the slice of the building it stands in —
## and per row the places no cell stands in (windows, a door, a bone).
func beeld_maten() -> Dictionary:
	var rijen_l: Array = []
	var vorige := 0.0
	var dak := dak_etage()
	for i in _etages.size():
		var e := _etages[i]
		var lijnen_v := _lijnen_van(i + 1)
		var vloer := _lijn(lijnen_v.y) + _cel.y + _gat * 0.5
		var ids := rij_van(e)
		var kamers := {}
		var dicht := {}
		for id in ids:
			if _cellen.has(id):
				var plek: Vector2i = _cellen[id]["plek"]
				kamers[id] = Rect2(_hoek(plek), _cel)
				dicht[id] = bool(_cellen[id]["slot"])
		var leeg: Array = []
		if e <= dak:
			var n := (lijnen_v.y - lijnen_v.x + 1) * _per_lijn
			for k in range(ids.size(), n):
				leeg.append(Rect2(_hoek(Vector2i(k + 1, i + 1)), _cel))
		var top := vorige
		if i > 0 and _etages[i - 1] == dak:
			top += DAK
		if e < 0 and i > 0 and _etages[i - 1] >= 0:
			top += GROND
		rijen_l.append({"e": e, "top": top, "y": _lijn(lijnen_v.x), "vloer": vloer,
			"kamers": kamers, "dicht": dicht, "leeg": leeg,
			"op_slot": not ids.is_empty() and bool(dicht.get(ids[0], false))})
		vorige = vloer
	return {"breed": _breedte(), "hoog": _hoog, "toren": toren_breed(), "schacht": _schacht,
		"gat": _gat, "dak": dak, "dak_y": dak_y(), "grond": grond_y(), "rijen": rijen_l}

## Under the cells, back to front: the building, the sunny band of the floor the
## child is on, the lift shaft with its floor buttons, and the doors in the gaps.
func _teken() -> void:
	if _cellen.is_empty() or _beeld.is_empty():
		return
	UiTorenbeeld.teken(_vel, _beeld)
	_teken_band()
	_teken_schacht()
	_teken_deuren()

## Where the roof's own floor ends and the roof edge begins.
func dak_y() -> float:
	var i := _etages.find(dak_etage())
	return _lijn(_lijnen_van(i + 1).y) + _cel.y + _gat * 0.5 if i >= 0 else 0.0

## Where the ground is: over the first floor under the ground floor (the
## cellar), or the foot of the tower when the hotel has no cellar.
func grond_y() -> float:
	for i in _etages.size():
		if _etages[i] < 0:
			return _lijn(_lijn_start[i]) - _gat * 0.5 - GROND
	return _hoog - VOET

## The row of the floor the child is on, a faint sunny band from the shaft to
## the last column that sticks out half a gap above and below its cells — over
## every line of that floor when it wraps, and no wider than the slim tower
## over the roof.
func _teken_band() -> void:
	var rij := band_rij()
	if rij <= 0:
		return
	var lijnen_v := _lijnen_van(rij)
	var y := _lijn(lijnen_v.x) - _gat * 0.5
	var breed := toren_breed() if in_toren(_etages[rij - 1]) else _breedte()
	var band := Rect2(2.0, y, breed - 4.0, _lijn(lijnen_v.y) + _cel.y + _gat * 0.5 - y)
	_vel.draw_style_box(UiThema.vlak(Color(UiThema.ZON, BAND_ALFA), 10), band)

## The lift shaft: one glass tube from the rocket down to the deepest cellar with
## its cable, and on it a small round button per floor with the floor's sign
## (`Rooms.etage_teken`) — like the floor signs on a tall building's landings.
## The button of the floor the child is on is lit, one of a floor that is still
## shut pale.  They are drawn, not tapped: the whole row of a floor is where a
## finger goes.
func _teken_schacht() -> void:
	if _etages.is_empty():
		return
	var x := _schacht * 0.5
	var boven := _lijn(0) - 6.0
	var onder := _lijn(_lijnen - 1) + _cel.y
	var buis := StyleBoxFlat.new()
	buis.bg_color = Color(1.0, 1.0, 1.0, 0.5)
	buis.border_color = Color(UiThema.KNOP_RAND, 0.8)
	buis.set_border_width_all(1)
	buis.set_corner_radius_all(7)
	_vel.draw_style_box(buis, Rect2(x - 7.0, boven, 14.0, onder - boven))
	_vel.draw_line(Vector2(x, boven + 4.0), Vector2(x, onder - 4.0), UiThema.KNOP_RAND, KABEL_DIK, true)
	var nu := band_rij()
	var f := get_theme_font("font", "Label")
	var maat := maxi(UiThema.VLOER, int(_maten.get("klein", UiThema.VLOER)))
	for i in _etages.size():
		var vak := etage_knop(_etages[i])
		var c := vak.get_center()
		var r := vak.size.x * 0.5
		var hier := i + 1 == nu
		var dicht := not hier
		for id in Rooms.op_etage(_etages[i]):
			dicht = dicht and op_slot(id)
		_vel.draw_circle(c, r, UiThema.ZON if hier else (SLOT_GRIJS if dicht else UiThema.WIT), true, -1.0, true)
		_vel.draw_circle(c, r, UiThema.PERZIK_D if hier else UiThema.KNOP_RAND, false, 2.0, true)
		if f != null:
			var basis := c.y + (f.get_ascent(maat) - f.get_descent(maat)) * 0.5
			_vel.draw_string(f, Vector2(c.x - r, basis), Rooms.etage_teken(_etages[i]),
				HORIZONTAL_ALIGNMENT_CENTER, 2.0 * r, maat, SLOT_INKT if dicht else UiThema.INKT)

## The doors, in the gaps between the cells: a short thick stroke on the shared
## edge, dashed and lighter when it is a gate (`poort`) to the outside.
func _teken_deuren() -> void:
	for d in _deuren:
		var a: Vector2i = d["a"]
		var b: Vector2i = d["b"]
		var poort: bool = d["poort"]
		var kl: Color = ArtDecor.DEURKL.lerp(UiThema.WIT, 0.5 if poort else 0.08)
		var hoek := _hoek(Vector2i(mini(a.x, b.x), a.y))
		var x := hoek.x + _cel.x + _gat * 0.5
		var mid := hoek.y + _cel.y * 0.5
		var half := _cel.y * DEUR_DEEL * 0.5
		var p1 := Vector2(x, mid - half)
		var p2 := Vector2(x, mid + half)
		if poort:
			_streepjes(p1, p2, kl)
		else:
			_vel.draw_line(p1, p2, kl, DEUR_DIK, true)

func _streepjes(p1: Vector2, p2: Vector2, kl: Color) -> void:
	var stap := (p2 - p1) / 5.0
	for i in [0, 2, 4]:
		_vel.draw_line(p1 + stap * float(i), p1 + stap * float(i + 1), kl, DEUR_DIK, true)

## The small life of the picture (stars that twinkle, the wheel on the roof,
## snow): behind the cells, a few pictures a second, standing still in reduced
## motion.  Drawn only, no finger, no state.
class Leven extends Control:
	const TEMPO := 1.0 / 14.0
	var t := 0.0
	var _rest := 0.0
	var plan: UiPlattegrond = null

	func _init(p: UiPlattegrond) -> void:
		name = "Leven"
		plan = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not World.levendig():
			return
		t += delta
		_rest += delta
		if _rest >= TEMPO:
			_rest = 0.0
			queue_redraw()

	func _draw() -> void:
		if plan != null and not plan._beeld.is_empty():
			UiTorenbeeld.leven(self, plan._beeld, t)

# ------------------------------------------------------------------ het venster

## The part of the plan the window shows now, in the plan's own units.
func in_beeld() -> Rect2:
	return Rect2(0.0, float(_rol.scroll_vertical), _vel.size.x, minf(_rol.size.y, _hoog))

## The room the map opens on: the one that opened last and was not visited yet,
## else the one in view.
func doel_kamer() -> String:
	var nw := Avontuur.nieuw(State.s)
	if _cellen.has(nw):
		return nw
	return World.kamer_nu()

func _zet_midden() -> void:
	if _volgt and is_inside_tree():
		midden_op(doel_kamer())

## Roll the tower so that room `id` stands in the middle of the window, as far as
## the tower reaches.
func midden_op(id: String) -> void:
	var knop := knop_van(id)
	if knop == null or _rol.size.y <= 1.0:
		return
	var hoogst := maxf(0.0, _hoog - _rol.size.y)
	var y := clampf(round(knop.position.y + knop.size.y * 0.5 - _rol.size.y * 0.5), 0.0, hoogst)
	# a sliver of the tower behind an edge is no more tower: show its end
	if y < WAAS:
		y = 0.0
	elif hoogst - y < WAAS:
		y = hoogst
	_rol.scroll_vertical = int(ceilf(y))
	_over.queue_redraw()

## Does the tower go on above / below the window?
func meer_boven() -> bool:
	return _rol.scroll_vertical > 1

func meer_onder() -> bool:
	return _rol.scroll_vertical + _rol.size.y < _hoog - 1.0

## What says that there is more: a soft fade into the sheet's own paper at an
## edge the building runs on behind; round corners where it ends.
func _teken_waas() -> void:
	var b := _over.size.x
	var h := minf(_over.size.y, _hoog)
	var vol := UiThema.KAART
	var leeg := Color(vol, 0.0)
	var x0 := _vel.position.x
	var x1 := x0 + _vel.size.x
	if meer_boven():
		UiTorenbeeld.verloop(_over, Rect2(0.0, 0.0, b, WAAS), vol, leeg)
	else:
		_hoek_weg(Vector2(x0, 0.0), Vector2(1, 1), vol)
		_hoek_weg(Vector2(x1, 0.0), Vector2(-1, 1), vol)
	if meer_onder():
		UiTorenbeeld.verloop(_over, Rect2(0.0, h - WAAS, b, WAAS), leeg, vol)
	else:
		_hoek_weg(Vector2(x0, h), Vector2(1, -1), vol)
		_hoek_weg(Vector2(x1, h), Vector2(-1, -1), vol)

## The corner of the picture cut round: the paper of the sheet over what lies
## outside the quarter circle.
func _hoek_weg(p: Vector2, naar: Vector2, kl: Color) -> void:
	var punten := PackedVector2Array([p])
	for i in 7:
		var hoek := PI * 0.5 * float(i) / 6.0
		punten.append(p + naar * RONDING * Vector2(1.0 - sin(hoek), 1.0 - cos(hoek)))
	_over.draw_colored_polygon(punten, kl)

# ------------------------------------------------------------------ meetlat

## What the plan came out at — one machine-readable number for the tests.
func celmaat() -> Vector2:
	return _cel

func gat() -> float:
	return _gat

## The width of the shaft column on the left.
func schacht() -> float:
	return _schacht

func knop_van(id: String) -> Button:
	return _cellen[id]["knop"] if _cellen.has(id) else null

## Where a room sits on this map, `Vector2i(kolom, rij)` as in `kaart()`;
## `Vector2i.ZERO` for a room without a cell.
func plek_van(id: String) -> Vector2i:
	return _cellen[id]["plek"] if _cellen.has(id) else Vector2i.ZERO

## How many cells a line holds in this layout (`kolommen()` unless a floor
## wraps), and how many lines the tower takes (`rijen()` unless one does).
func per_lijn() -> int:
	return _per_lijn

func lijnen() -> int:
	return _lijnen

## The plan that rolls in the window: the cells are its children.
func vel() -> Control:
	return _vel

## The floor button of floor `e` in the lift shaft, as the square around its circle
## in this control's own units, on the middle of the floor's first line (where
## the lift's room stands); an empty rectangle for a floor not on the map.
func etage_knop(e: int) -> Rect2:
	var i := _etages.find(e)
	if i < 0:
		return Rect2()
	var r := minf(KNOP_R_MAX, minf(_schacht * 0.5 - 1.0, _cel.y * 0.5 - 2.0))
	var c := Vector2(_schacht * 0.5, _hoek(Vector2i(1, i + 1)).y + _cel.y * 0.5)
	return Rect2(c - Vector2(r, r), Vector2(2.0 * r, 2.0 * r))

## The row that wears the sunny band — the floor of the room in view — or 0
## when the camera is in no room of the map.
func band_rij() -> int:
	var nu := World.kamer_nu()
	if not Rooms.bestaat(nu):
		return 0
	return _etages.find(Rooms.etage(nu)) + 1

func deurparen() -> int:
	return _deuren.size()

## The doors the map draws, each as "a|b" (the two room ids, sorted), sorted.
func deursleutels() -> Array[String]:
	var uit: Array[String] = []
	for d in _deuren:
		uit.append(str(d["sleutel"]))
	uit.sort()
	return uit
