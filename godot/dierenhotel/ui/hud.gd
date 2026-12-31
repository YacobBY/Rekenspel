class_name UiHud
extends HFlowContainer
## The chrome row: day, coins, stars, letters, sound, the round name and the two
## round buttons (world.md §3.8 and §7.1, architecture.md §5).
##
## `Hotel.hud()` writes five numbers and nothing else; this Control owns the
## wording and reads the numbers straight from `State`, so W2 never has to know
## a node path.  It wraps to a second row rather than letting a button fall
## under 48 units (art-sound-rules.md §16.4).

var dag_badge: Label
var munt_badge: Button
## The stars, and since 2026-12-17 the door to the sticker album (`ui/plakboekblad.gd`):
## a Button like the 💌 badge; its text stays "⭐ n".
var ster_badge: Button
var brief_badge: Button
## The adventure's next goal (`hotel/avontuur.gd`, 2026-12-28): a small pill on
## the corner of the ⭐ badge with the pictogram of the room that opens next and
## the stars still to earn, "🏊 3".  A child of the badge that takes no finger
## and no place in the row: the chrome keeps its width on every screen.  Gone
## when the whole hotel is open (and under the test runner, where it always is).
var doel_pil: Label
var geluid_knop: Button
var ronde_label: Label
var prikbord_knop: Button
var avond_knop: Button
## The hotels (save slots, 2026-10-01): another hotel, a new one, or 💾/📂.
var hotels_knop: Button
var logo: Label

## Safe to call again: the breakpoint moved and every label wants a new size.
func bouw(mt: Dictionary) -> void:
	_maten = mt
	for k in get_children():
		remove_child(k)
		k.queue_free()
	# on an upright phone the three buttons hang in the tab bar, not in here
	for k in [prikbord_knop, avond_knop, hotels_knop]:
		if k != null and is_instance_valid(k) and not k.is_queued_for_deletion():
			k.get_parent().remove_child(k)
			k.queue_free()
	_in_tabbalk = false
	name = "Chroom"
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 4)

	logo = Label.new()
	logo.name = "Logo"
	logo.theme_type_variation = "Logo"
	logo.text = UiTekst.LOGO
	logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", mt["logo"])
	add_child(logo)

	dag_badge = _plaatje("Dag", "%s 1" % UiTekst.DAG, UiTekst.DAG_TITEL, mt)
	munt_badge = _badge("Munt", "💰 0", UiTekst.MUNT_TITEL, mt)
	ster_badge = _badge("Ster", "⭐ 0", UiTekst.STER_TITEL, mt)
	doel_pil = Label.new()
	doel_pil.name = "Doel"
	doel_pil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doel_pil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	doel_pil.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	doel_pil.add_theme_font_size_override("font_size", UiThema.VLOER)
	doel_pil.add_theme_color_override("font_color", UiThema.INKT)
	doel_pil.add_theme_stylebox_override("normal",
		UiThema.vulling(UiThema.vlak(UiThema.ZON, 999, 2, UiThema.WIT), 5, 0))
	doel_pil.visible = false
	ster_badge.add_child(doel_pil)
	brief_badge = _badge("Brieven", "💌 0", UiTekst.BRIEVEN_TITEL, mt)
	geluid_knop = _badge("Geluid", UiTekst.GELUID_AAN, UiTekst.GELUID_TITEL, mt)
	geluid_knop.set_meta("uitleg", UiTekst.GELUID_UITLEG)

	ronde_label = Label.new()
	ronde_label.name = "Ronde"
	ronde_label.theme_type_variation = "Ronde"
	ronde_label.text = UiTekst.RONDE_OCHTEND
	ronde_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ronde_label.add_theme_font_size_override("font_size", mt["ronde"])
	ronde_label.add_theme_stylebox_override("normal",
		UiThema.vulling(UiThema.vlak(UiThema.ZON, 999, 0), 12, 5))
	add_child(ronde_label)

	prikbord_knop = _knop("Prikbord", UiTekst.PRIKBORD, mt)
	avond_knop = _knop("Avond", UiTekst.AVOND, mt)
	hotels_knop = _knop("Hotels", UiTekst.HOTELS, mt)
	hotels_knop.tooltip_text = UiTekst.HOTELS_UITLEG
	ververs()

## A badge that opens something is a real button, so it is a real tap target
## (48 x 48).  A badge that only shows a number is a Label and keeps the 38 unit
## chrome height — it is not a target and must not pretend to be one
## (art-sound-rules.md §16.4, world.md §7.1).
func _badge(naam: String, tekst: String, titel: String, mt: Dictionary) -> Button:
	var b := Button.new()
	b.name = naam
	b.theme_type_variation = "Badge"
	b.text = tekst
	b.tooltip_text = titel
	b.clip_text = false
	b.add_theme_font_size_override("font_size", mt["badge"])
	b.custom_minimum_size = Vector2(UiThema.HOT, UiThema.HOT)
	b.focus_mode = Control.FOCUS_ALL
	add_child(b)
	return b

func _plaatje(naam: String, tekst: String, titel: String, mt: Dictionary) -> Label:
	var l := Label.new()
	l.name = naam
	l.text = tekst
	l.tooltip_text = titel
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", mt["badge"])
	l.add_theme_color_override("font_color", UiThema.INKT)
	l.add_theme_stylebox_override("normal",
		UiThema.vulling(UiThema.vlak(UiThema.KAART, 999, 2, UiThema.WIT), 9, 4))
	l.custom_minimum_size = Vector2(0, 38)
	add_child(l)
	return l

func _knop(naam: String, tekst: String, mt: Dictionary) -> Button:
	var b := Button.new()
	b.name = naam
	b.text = tekst
	b.tooltip_text = tekst
	b.clip_text = false
	b.custom_minimum_size = Vector2(0, UiThema.HOT)
	b.add_theme_font_size_override("font_size", mt["knop"])
	add_child(b)
	return b

## The tab bar of an upright phone (`UiTabbalk`, made by the shell): Prikbord,
## Avond and Hotels stand in it there — the same nodes, the same names.
var tabbalk: UiTabbalk = null
var _in_tabbalk := false
var _maten: Dictionary = {}

func _zet_tabbalk(aan: bool) -> void:
	if tabbalk == null or aan == _in_tabbalk:
		return
	_in_tabbalk = aan
	alignment = FlowContainer.ALIGNMENT_CENTER if aan else FlowContainer.ALIGNMENT_BEGIN
	for b in [prikbord_knop, avond_knop, hotels_knop]:
		b.reparent(tabbalk if aan else self, false)
		if aan:
			UiTabbalk.maak_tab(b, _maten)
		else:
			UiTabbalk.geen_tab(b, _maten)

var _munten_was := -1
var _sterren_was := -1
## The album's stickers and rims (`Plakboek.punten`) of the hotel `_plak_s`:
## one more flies to the ⭐ badge; another hotel just takes its number.
var _plak_was := -1
var _plak_s = null

## The five numbers of world.md §3.8, plus the round name.  A coin or a star
## that comes IN flies to its badge and the badge pops (owner 2026-12-15,
## "levendig"); spending, a new hotel or a reload just shows the number.
func ververs() -> void:
	var s: Dictionary = State.s
	var munten := int(s.get("munten", 0))
	var sterren := int(s.get("sterren", 0))
	if _munten_was >= 0 and munten > _munten_was:
		_erbij(munt_badge, "🪙")
	if _sterren_was >= 0 and sterren > _sterren_was:
		_erbij(ster_badge, "⭐")
	_munten_was = munten
	_sterren_was = sterren
	var plak := Plakboek.punten(s)
	if _plak_was >= 0 and plak > _plak_was and is_same(_plak_s, s):
		var lijst := Plakboek.nieuw(s)
		if not lijst.is_empty():
			_sticker_erbij(Plakboek.icoon_van(s, str(lijst.back())))
	_plak_was = plak
	_plak_s = s
	dag_badge.text = "%s %d" % [UiTekst.DAG, int(s.get("dag", 1))]
	# while a card asks "how many euro do you have?" the badge keeps it secret
	munt_badge.text = "💰 ?" if Ui.munten_geheim else "💰 %d" % int(s.get("munten", 0))
	ster_badge.text = "⭐ %d" % int(s.get("sterren", 0))
	_ververs_doel(s)
	brief_badge.text = "💌 %d" % (s.get("brieven", []) as Array).size()
	geluid_knop.text = UiTekst.GELUID_AAN if bool(s.get("geluid", true)) else UiTekst.GELUID_UIT
	match str(s.get("ronde", "ochtend")):
		"avond": ronde_label.text = UiTekst.RONDE_AVOND
		"vrij": ronde_label.text = UiTekst.RONDE_VRIJ
		_: ronde_label.text = UiTekst.RONDE_OCHTEND

## The pill of the adventure's next goal on the ⭐ badge's top right corner,
## half over the edge so the number of stars stays free.
func _ververs_doel(s: Dictionary) -> void:
	if doel_pil == null or not is_instance_valid(doel_pil):
		return
	var kamer := Avontuur.volgende(s)
	var r = Rooms.get_kamer(kamer) if not kamer.is_empty() else null
	doel_pil.visible = r != null
	if r == null:
		return
	doel_pil.text = UiTekst.avontuur_doel(str(r.icoon), Avontuur.nog(s, kamer))
	ster_badge.tooltip_text = UiTekst.avontuur_slot(Avontuur.nog(s, kamer),
		Avontuur.met_lidwoord(kamer))
	var m := doel_pil.get_combined_minimum_size()
	doel_pil.size = m
	doel_pil.position = Vector2(maxf(ster_badge.size.x, UiThema.HOT) - m.x * 0.62, -5.0)

## What the chrome drops when the screen is small (architecture.md §4.5).
##
## `compact` is the landscape shell under 450 units high; `telefoon` is a
## portrait phone.  Both hide the title, which is decoration.  A phone hides the
## round name as well: it is the only other item that carries no number and no
## action, and with it gone the five badges fit on ONE row and the two round
## buttons on a second — 100 units instead of 152, which is what gives the world
## frame back its 60 % of a 740 unit screen (I1 finding 4).  Seven items of at
## least 48 units cannot share one 336 unit row, so two is the floor here.
##
## The compact landscape shell (a phone on its side) drops the round name too
## since `🏨 Hotels` joined the row (2026-10-01): with it the row was 38 units
## short and wrapped, and a second chrome row there costs the world frame 52 of
## its 289 units.  The round name is the one item without a number or an
## action; the evening button and the pulsing bell still say which round it is.
func zet_vorm(compact: bool, telefoon: bool = false, staand: bool = false) -> void:
	_zet_tabbalk(staand)
	logo.visible = not compact and not telefoon
	ronde_label.visible = not telefoon and not compact

## Kept for the older call sites: the compact landscape shell.
func zet_compact(compact: bool) -> void:
	zet_vorm(compact, false)

## Where the NEXT coin flight starts, in canvas units, for a moment: the till of
## a bill that was just paid (`Hotel._munt_van_kassa`, 2026-12-17).  Otherwise
## a coin comes from the middle of the screen.
static var _munt_van := Vector2.INF
static var _munt_van_tot := 0
const MUNT_VAN_MS := 800

static func munt_van(punt: Vector2) -> void:
	_munt_van = punt
	_munt_van_tot = Time.get_ticks_msec() + MUNT_VAN_MS

## One coin (or star) flies from the middle of the screen to `badge`, which
## pops when it lands.  Only when the world is `levendig` and the badge is shown.
const VLIEG_S := 0.55
func _erbij(badge: Control, icoon: String) -> void:
	if badge == null or not badge.is_inside_tree() or not badge.is_visible_in_tree() \
			or not World.levendig():
		return
	var van := get_viewport_rect().size * Vector2(0.5, 0.55)
	if badge == munt_badge and is_finite(_munt_van.x) and Time.get_ticks_msec() <= _munt_van_tot:
		van = _munt_van - Vector2(15, 20)
		_munt_van_tot = 0
	var vlieg := Label.new()
	vlieg.name = "Vlieg"
	vlieg.text = icoon
	vlieg.top_level = true
	vlieg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vlieg.add_theme_font_size_override("font_size", 30)
	badge.add_child(vlieg)
	var naar := badge.get_global_rect().get_center() - Vector2(15, 20)
	vlieg.global_position = van
	vlieg.scale = Vector2(1.4, 1.4)
	var tw := vlieg.create_tween()
	tw.set_parallel(true)
	tw.tween_property(vlieg, "global_position", naar, VLIEG_S) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(vlieg, "scale", Vector2(0.8, 0.8), VLIEG_S)
	tw.chain().tween_callback(func() -> void:
		vlieg.queue_free()
		_pop(badge))

## A sticker or a new rim of the album: its pictogram flies to the ⭐ badge a
## moment after the star of the same turn (`Plakboek.vier`).
const STICKER_NA_S := 0.4
func _sticker_erbij(icoon: String) -> void:
	if not World.levendig() or not is_inside_tree():
		return
	await get_tree().create_timer(STICKER_NA_S).timeout
	if is_instance_valid(ster_badge):
		_erbij(ster_badge, icoon)

func _pop(badge: Control) -> void:
	if not is_instance_valid(badge):
		return
	badge.pivot_offset = badge.size * 0.5
	var tw := badge.create_tween()
	tw.tween_property(badge, "scale", Vector2(1.22, 1.22), 0.09)
	tw.tween_property(badge, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)

