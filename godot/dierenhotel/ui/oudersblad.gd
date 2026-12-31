class_name UiOudersBlad
extends RefCounted
## "Voor ouders" (2026-12-17): the grown-up's sheet behind the start sheet's
## `📊 Voor ouders` button (`ui/startblad.gd`).  What the child of one hotel
## PRACTISED and how it went, from the logbook (`hotel/oefenlog.gd`) — never
## shown to the child by itself, never a grade on the child's screen.
##
## Top to bottom: the hotel shown and `✖ Sluiten` (back to the start sheet),
## the other hotels as small buttons when there are more, the level the hotel
## plays at now, how much was measured, then one block per strand in school
## order (`UiTekst.OUDERS_LIJNEN`) — played strands first, never played ones
## last and grey — each with its turns, a drawn bar of the share right first
## time WITH the percentage beside it and a verdict in words, and under it its
## games with their own count and share.  Last, one line that says what "goed"
## means and that nothing here changes the game.
##
## Every button is chrome for the grown-up, like `💾 Bewaar` on the start
## sheet: the rekenwacht lets it through and counts nothing (`systeem:`).  A
## tap beside the sheet does nothing (the start sheet must still be answered);
## the close button is named `Kterug`, so Android's back gesture presses it
## (`UiWeb.TERUG_KNOPPEN`).

const RAND_VRIJ := 14      ## kept free at the right for the sheet's scroll bar
const INSPRONG := 14       ## a game under its strand
const VAK_X := 10          ## a strand block's own padding
const VAK_Y := 6
const BALK_H := 14.0
const SPOOR := Color("#EFE6DC")
const GRIJS := Color("#B3A79C")
## The bar's colour per verdict (`Oefenlog.oordeel`).
const KLEUR := {"goed": UiThema.MUNT_D, "oefent": Color("#F0BE4A"),
	"lastig": UiThema.PERZIK_D, "weinig": Color("#CFC4B8")}

## The hotel this sheet shows when nothing else is asked: the one in use, or
## — when that slot is empty — the first hotel that is not.  0 when none.
static func welk_hotel() -> int:
	if not State.lees_hotel(State.hotel).is_empty() or (State.gestart() and not State.s.is_empty()):
		return State.hotel
	for n in range(1, State.HOTELS + 1):
		if not State.lees_hotel(n).is_empty():
			return n
	return 0

## The save of hotel `n` as it stands now: the running hotel from memory (what
## the child just did, saved or not), another from its file.
static func gegevens(n: int) -> Dictionary:
	if State.gestart() and n == State.hotel:
		return State.s
	return State.lees_hotel(n)

## The level hotel `n` (save `s`) plays at now.
static func niveau(n: int, s: Dictionary) -> int:
	if State.gestart() and n == State.hotel:
		return State.band()
	return clampi(int(s.get("band", State.BAND_MIN)), State.vloer, 5)

## Build the sheet for hotel `n` and open it.  `terug` is what `✖ Sluiten`
## does (the start sheet again).  Returns the sheet.
static func open(n: int, terug: Callable, stil := false) -> UiBlad:
	var s := gegevens(n)
	var mt: Dictionary = Ui.maten
	var w := _binnen(_kader().x)
	var inhoud: Array[Control] = []

	# the hotel, and the way out at the TOP: a long sheet never hides it
	var kop := HBoxContainer.new()
	kop.name = "Kop"
	kop.add_theme_constant_override("separation", 8)
	var naam := _label("Hotel", UiTekst.ouders_hotel(n, int(s.get("dag", 1)),
		(s.get("gasten", []) as Array).size()), int(mt.get("basis", 16)), UiThema.INKT)
	naam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	naam.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	naam.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kop.add_child(naam)
	var sluit := _knop("Kterug", UiTekst.SLUITEN, mt)
	sluit.pressed.connect(func() -> void:
		Reken.laat_door("spel", "systeem:ouders_sluit", sluit)
		Snd.tik()
		if terug.is_valid():
			terug.call())
	kop.add_child(sluit)
	inhoud.append(kop)

	# more than one hotel on this tablet: each child's own, one tap away
	var vol: Array[int] = []
	for h in State.hotels():
		if not bool(h["leeg"]):
			vol.append(int(h["hotel"]))
	if vol.size() > 1:
		var rij := HFlowContainer.new()
		rij.name = "Wissel"
		rij.add_theme_constant_override("h_separation", 8)
		rij.add_theme_constant_override("v_separation", 6)
		for m in vol:
			var b := _knop("Kouders%d" % m, UiTekst.ouders_wissel(m), mt)
			if m == n:
				b.theme_type_variation = "KnopActief"
				b.disabled = true
			else:
				var naar := m
				b.pressed.connect(func() -> void:
					Reken.laat_door("spel", "systeem:ouders_hotel", b)
					Snd.tik()
					UiOudersBlad.open(naar, terug, true))
			rij.add_child(b)
		inhoud.append(rij)

	# the level now, and how much was measured
	inhoud.append(_regel("Niveau", UiTekst.ouders_niveau(niveau(n, s)), int(mt.get("basis", 16)),
		UiThema.INKT, w))
	var tot := Oefenlog.totaal(s)
	var dag := int(s.get("dag", 1))
	var sinds := int(tot["sinds"])
	inhoud.append(_regel("Gedaan", UiTekst.ouders_gedaan(int(tot["n"]),
		maxi(1, dag - sinds + 1) if sinds > 0 else dag, sinds), int(mt.get("basis", 16)),
		UiThema.INKT2, w))

	# the adventure (`hotel/avontuur.gd`): how far this hotel has opened, and
	# the grown-up's switch that opens every room at once (and back)
	if Avontuur.aan:
		inhoud.append(_avontuur(n, s, terug, mt, w))

	# the strands: played ones first, in school order, then the rest
	var gespeeld: Array[Control] = []
	var niet: Array[Control] = []
	for rij in UiTekst.OUDERS_LIJNEN:
		var id := str(rij[0])
		var p := Oefenlog.per_lijn(s, id)
		if (p["ids"] as Array).is_empty():
			continue                    # a strand without games (only "overig", today)
		if int(p["n"]) > 0:
			gespeeld.append(_lijn_vak(s, rij, p, mt, w))
		else:
			niet.append(_lijn_vak(s, rij, p, mt, w))
	inhoud.append_array(gespeeld)
	inhoud.append_array(niet)

	inhoud.append(_regel("Uitleg", UiTekst.OUDERS_UITLEG, int(mt.get("klein", 13)), UiThema.INKT2, w))

	var blad := Ui.blad_open({"titel": UiTekst.OUDERS_TITEL, "inhoud": inhoud,
		"sluitbaar": false, "stil": stil})
	if blad != null:
		blad.set_meta("ouders", n)
	print("[probe] ouders hotel=", n, " beurten=", int(tot["n"]), " goed=", int(tot["g"]),
		" lijnen=", gespeeld.size(), "+", niet.size())
	return blad

## The adventure of hotel `n`: one line — the rank, the stars earned, how many
## of the nineteen rooms are open — and the switch `Kavontuur`, "🔓 Alle kamers
## openen" (a visiting cousin, a child who wants one game in the music room) or
## "🔒 Kamers weer verdienen".  Switched off again, every room in use stays
## open (`Avontuur.zet_vrij`).  `systeem:` for the rekenwacht, like every
## button here.
static func _avontuur(n: int, s: Dictionary, terug: Callable, mt: Dictionary, w: float) -> Control:
	var kolom := VBoxContainer.new()
	kolom.name = "Avontuur"
	kolom.add_theme_constant_override("separation", 4)
	var vrij := Avontuur.is_vrij(s)
	var open := Avontuur.STAPPEN.size() - Avontuur.dicht(s).size()
	var zin := UiTekst.AVONTUUR_OUDERS_VRIJ if vrij else UiTekst.avontuur_ouders(
		Avontuur.rang_tekst(s), Avontuur.sterren(s), open, Avontuur.STAPPEN.size())
	kolom.add_child(_regel("Stand", zin, int(mt.get("basis", 16)), UiThema.INKT2, w))
	var b := _knop("Kavontuur", UiTekst.AVONTUUR_WEER_SLOT if vrij else UiTekst.AVONTUUR_ALLES_OPEN, mt)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func() -> void:
		Reken.laat_door("spel", "systeem:ouders_avontuur", b)
		Snd.tik()
		zet_avontuur(n, not vrij)
		UiOudersBlad.open(n, terug, true))
	kolom.add_child(b)
	return kolom

## The parents' switch for hotel `n`: the running hotel in memory (and its
## doors at once), another one in its file.
static func zet_avontuur(n: int, vrij: bool) -> void:
	if State.gestart() and n == State.hotel:
		Hotel.zet_avontuur_vrij(vrij)
		return
	var s := State.lees_hotel(n)
	if s.is_empty():
		return
	Avontuur.zet_vrij(s, vrij)
	State.zet_hotel(n, s)
	print("[probe] avontuur vrij=", vrij, " hotel=", n)

## One strand: name and turns, the bar with its percentage and verdict, and
## its games — or, never played, the name greyed with "nog niet gespeeld" and
## which games teach it.
static func _lijn_vak(s: Dictionary, rij: Array, p: Dictionary, mt: Dictionary, w: float) -> Control:
	var id := str(rij[0])
	var n := int(p["n"])
	var g := int(p["g"])
	var ids: Array = p["ids"]
	var klein := int(mt.get("klein", 13))
	var basis := int(mt.get("basis", 16))
	var binnen := w - 2 * VAK_X
	var vak := PanelContainer.new()
	vak.name = "Lijn_" + id
	vak.mouse_filter = Control.MOUSE_FILTER_PASS
	var kleur := UiThema.WIT if n > 0 else Color("#F7F2EC")
	vak.add_theme_stylebox_override("panel", UiThema.vulling(
		UiThema.vlak(kleur, 12, 2, UiThema.PAPIER_RAND), VAK_X, VAK_Y))
	var kolom := VBoxContainer.new()
	kolom.name = "Kolom"
	kolom.add_theme_constant_override("separation", 3)
	vak.add_child(kolom)

	var kop := HBoxContainer.new()
	kop.name = "Kop"
	kop.add_theme_constant_override("separation", 8)
	var naam := _label("Naam", "%s %s" % [rij[1], rij[2]], basis, UiThema.INKT if n > 0 else GRIJS)
	naam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	naam.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kop.add_child(naam)
	kolom.add_child(kop)

	if n <= 0:
		var ongemeten: Array[String] = []
		for sid in ids:
			if Oefenlog.ongemeten(s, str(sid)):
				ongemeten.append(_kort(str(sid)))
		var staat := _label("Oordeel", UiTekst.OUDERS_ONGEMETEN if not ongemeten.is_empty()
			else UiTekst.OUDERS_NIET, klein, GRIJS)
		staat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		kop.add_child(staat)
		var namen: Array[String] = []
		for sid in ids:
			if not ongemeten.has(_kort(str(sid))):
				namen.append(_kort(str(sid)))
		if ongemeten.is_empty():
			kolom.add_child(_regel("Spellen", UiTekst.OUDERS_SPELLEN % ", ".join(namen), klein, GRIJS, binnen))
			return vak
		# played before the logbook existed: which ones, and the rest
		kolom.add_child(_regel("Ongemeten", UiTekst.OUDERS_NOG_NIET_GEMETEN % ", ".join(ongemeten),
			klein, GRIJS, binnen))
		if not namen.is_empty():
			kolom.add_child(_regel("Nog", UiTekst.OUDERS_NOG_NIET % ", ".join(namen), klein, GRIJS, binnen))
		return vak

	var keer := _label("Keer", UiTekst.ouders_keer(n), basis, UiThema.INKT2)
	keer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kop.add_child(keer)

	var oordeel := Oefenlog.oordeel(n, g)
	var balkrij := HBoxContainer.new()
	balkrij.name = "Balkrij"
	balkrij.add_theme_constant_override("separation", 8)
	var balk := Balk.new()
	balk.name = "Balk"
	balk.deel = float(g) / float(n)
	balk.kleur = KLEUR.get(oordeel, GRIJS)
	balk.custom_minimum_size = Vector2(56, BALK_H + 6.0)
	balk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	balkrij.add_child(balk)
	var pct := _label("Procent", UiTekst.ouders_procent(Oefenlog.procent(n, g)), basis, UiThema.INKT)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.custom_minimum_size.x = _breedte("100 %", basis)
	balkrij.add_child(pct)
	var woord := _label("Oordeel", str(UiTekst.OUDERS_OORDEEL[oordeel]), klein, UiThema.INKT)
	woord.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	balkrij.add_child(woord)
	kolom.add_child(balkrij)

	# its games: the played ones with their own count and share, then one grey
	# line of those not played yet (or played before the logbook existed)
	var boek := Oefenlog.van(s)
	var nog: Array[String] = []
	var ongemeten: Array[String] = []
	var keer_b := _breedte(UiTekst.ouders_keer(999), klein)
	var pct_b := _breedte("100 %", klein)
	for sid in ids:
		var spel := str(sid)
		if not boek.has(spel):
			if Oefenlog.ongemeten(s, spel):
				ongemeten.append(_kort(spel))
			else:
				nog.append(_kort(spel))
			continue
		var t := Oefenlog.telling(boek[spel])
		if t.x <= 0:
			nog.append(_kort(spel))
			continue
		var r := HBoxContainer.new()
		r.name = "Spel_" + spel
		r.add_theme_constant_override("separation", 6)
		var gat := Control.new()
		gat.custom_minimum_size.x = INSPRONG
		gat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(gat)
		var sn := _label("Naam", "%s %s" % [_icoon(spel), _kort(spel)], klein, UiThema.INKT)
		sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		r.add_child(sn)
		var sk := _label("Keer", UiTekst.ouders_keer(t.x), klein, UiThema.INKT2)
		sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sk.custom_minimum_size.x = keer_b
		r.add_child(sk)
		var sp := _label("Procent", UiTekst.ouders_procent(Oefenlog.procent(t.x, t.y)), klein, UiThema.INKT)
		sp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sp.custom_minimum_size.x = pct_b
		r.add_child(sp)
		kolom.add_child(r)
	if not nog.is_empty():
		kolom.add_child(_regel("Nog", UiTekst.OUDERS_NOG_NIET % ", ".join(nog), klein, GRIJS,
			binnen, INSPRONG))
	if not ongemeten.is_empty():
		kolom.add_child(_regel("Ongemeten", UiTekst.OUDERS_NOG_NIET_GEMETEN % ", ".join(ongemeten),
			klein, GRIJS, binnen, INSPRONG))
	return vak

# ------------------------------------------------------------------ hulp

static func _kort(id: String) -> String:
	if Oefenlog.EIGEN_NAAM.has(id):
		return str(Oefenlog.EIGEN_NAAM[id][1])
	if not Games.definitie(id).is_empty():
		return Plakboek.kort(id)
	return id

static func _icoon(id: String) -> String:
	if Oefenlog.EIGEN_NAAM.has(id):
		return str(Oefenlog.EIGEN_NAAM[id][0])
	return Plakboek.icoon(id)

static func _label(naam: String, tekst: String, maat: int, kleur: Color) -> Label:
	var l := Label.new()
	l.name = naam
	l.text = tekst
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", maxi(UiThema.VLOER, maat))
	l.add_theme_color_override("font_color", kleur)
	return l

## A sentence that may wrap, `breed` wide.  Its height is measured here and set
## as its minimum, so the sheet's own wrap pass (`UiBlad._wrap`, which would
## give every wrapping label the WHOLE width) leaves it alone — inside a strand
## block or after an indent the whole width would stick out.
static func _regel(naam: String, tekst: String, maat: int, kleur: Color, breed: float,
		insprong := 0) -> Control:
	var l := _label(naam, tekst, maat, kleur)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var w := breed - insprong
	if Ui.thema != null:
		l.theme = Ui.thema
	l.custom_minimum_size = Vector2(w, UiThema.wrap_hoogte(l, w))
	l.theme = null
	# the estimate is made off the tree; once laid out the label knows its
	# real lines (a list that just fits one line was estimated at two)
	l.resized.connect(func() -> void: _pas_hoogte(l))
	if insprong <= 0:
		return l
	var r := HBoxContainer.new()
	r.name = naam + "Rij"
	r.add_theme_constant_override("separation", 0)
	var gat := Control.new()
	gat.custom_minimum_size.x = insprong
	gat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(gat)
	r.add_child(l)
	return r

## A wrapping label as tall as its real lines at the width it was given.
static func _pas_hoogte(l: Label) -> void:
	if not is_instance_valid(l) or not l.is_inside_tree() or l.size.x < 1.0:
		return
	var f := l.get_theme_font("font")
	if f == null:
		return
	var regel := f.get_height(l.get_theme_font_size("font_size")) + float(l.get_theme_constant("line_spacing"))
	var h := float(maxi(1, l.get_line_count())) * regel
	if absf(h - l.custom_minimum_size.y) > 0.5:
		l.custom_minimum_size.y = h

static func _knop(naam: String, tekst: String, mt: Dictionary) -> Button:
	var b := Button.new()
	b.name = naam
	b.text = tekst
	b.tooltip_text = tekst
	b.clip_text = false
	b.custom_minimum_size = Vector2(UiThema.TAP, UiThema.TAP)
	b.add_theme_font_size_override("font_size", int(mt.get("klein", 13)))
	return b

static func _breedte(tekst: String, maat: int) -> float:
	var f: Font = Ui.thema.default_font if Ui.thema != null else null
	if f == null:
		return float(maat) * 0.6 * tekst.length()
	return ceilf(f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, maat).x) + 2.0

## The width a sheet gives its content on a screen `breed` wide (`UiBlad`),
## less room for the scroll bar.
static func _binnen(scherm_breed: float) -> float:
	var breed := minf(UiBlad.BREED, maxf(240.0, scherm_breed - 2 * UiBlad.RAND))
	return breed - 2 * UiBlad.VULLING - RAND_VRIJ

static func _kader() -> Vector2:
	if Ui.bladlaag != null and is_instance_valid(Ui.bladlaag) and Ui.bladlaag.size.x >= 1.0:
		return Ui.bladlaag.size
	var boom := Engine.get_main_loop() as SceneTree
	if boom != null:
		return Vector2(boom.root.content_scale_size)
	return Vector2(1024, 768)

## The share right first time as a drawn bar: a pale track, the share filled
## in the verdict's colour, and two faint marks at 50 % and 80 % — the lines
## the verdict words are drawn at.  The number itself stands beside it.
class Balk extends Control:
	var deel := 0.0
	var kleur := UiThema.MUNT_D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var h := UiOudersBlad.BALK_H
		var r := Rect2(Vector2(0, (size.y - h) * 0.5), Vector2(size.x, h))
		var spoor := StyleBoxFlat.new()
		spoor.bg_color = UiOudersBlad.SPOOR
		spoor.set_corner_radius_all(int(h * 0.5))
		draw_style_box(spoor, r)
		var vol := clampf(deel, 0.0, 1.0)
		if vol > 0.0:
			var vul := StyleBoxFlat.new()
			vul.bg_color = kleur
			vul.set_corner_radius_all(int(h * 0.5))
			draw_style_box(vul, Rect2(r.position, Vector2(maxf(h, r.size.x * vol), h)))
		for grens in [Oefenlog.OEFENT_PCT, Oefenlog.GOED_PCT]:
			var x := r.position.x + r.size.x * float(grens) / 100.0
			draw_line(Vector2(x, r.position.y - 2.0), Vector2(x, r.end.y + 2.0),
				Color(0.29, 0.231, 0.2, 0.28), 1.0)
