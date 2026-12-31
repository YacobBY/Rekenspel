class_name UiPlakboekBlad
extends RefCounted
## The sticker album as a sheet (2026-12-17, `.fanout/specs/godot/plakboek.md`):
## the ⭐ badge opens it (`scenes/main.gd`).  Title, one count line, then one
## section per room that has games — in the order of `Rooms.lijst()`, headed by
## the room's own pictogram and name, as the room bar shows them — each a
## wrapping grid of equal sticker tiles, and last the guests met.
##
## A tile (`Tegel`) is drawn, not an emoji frame: a round pastel sticker with a
## white rim (silver at `Plakboek.ZILVER` turns, gold at `Plakboek.GOUD`), the
## game's pictogram large on it and its short name under it.  Not earned yet:
## the pictogram greyed on a grey disc, the name dimmed — and a tap goes to the
## game's room (a free tap, `plakboek:ga`), so the album is also a map of what
## is still to do.  Locked (`Games.ontgrendeld` false): a grey disc with "?"
## and no name.  Earned and guest tiles do nothing on a tap.
##
## Opening it pops the keys of `Plakboek.nieuw` in, one after another with a
## soft plop (only when `World.levendig()`), then empties `nieuw` and saves.

const GAT := 6            ## between two tiles, both ways
const TEGEL_MIN := 84     ## the narrowest tile; the row then shares out the rest
const TEGEL_MAX := 116    ## three on a phone upright fill its row
const SCHIJF_MAX := 64    ## the sticker's diameter
const RAND_VRIJ := 14     ## kept free at the right for the sheet's scroll bar
const POP_S := 0.22       ## one sticker popping in
const POP_TUSSEN_MAX := 0.16
const POP_DUUR_MAX := 2.4 ## all of `nieuw` together never takes longer
## The pastel of a sticker, per room section (and per guest kind).
const KLEUREN := [UiThema.PERZIK, UiThema.MUNT, UiThema.LILA, UiThema.LUCHT,
	UiThema.ROZE, UiThema.ZON]
const GRIJS := Color("#E7E1DA")
const GRIJS_RAND := Color("#D6CDC4")
const VRAAG := Color("#B3A79C")
const ZILVER := [Color("#C3CCD6"), Color("#FAFCFE"), Color("#8692A0")]   ## base, light, shade
const GOUD := [Color("#F2C14E"), Color("#FFEDB0"), Color("#C68F22")]

static var _grijs: ShaderMaterial = null

## Build the album of the running hotel and open it.  Returns the sheet.
static func open() -> UiBlad:
	var s: Dictionary = State.s
	var mt: Dictionary = Ui.maten
	var kader := _kader()
	var maat := tegel_maat(kader.x)
	var nieuw: Array = Plakboek.nieuw(s).duplicate()
	var inhoud: Array[Control] = []
	var tegels: Array[Tegel] = []

	# the count, and the close button beside it: at the TOP, so a long album
	# never hides its way out at the end of the scroll
	var kopregel := HBoxContainer.new()
	kopregel.name = "Kopregel"
	kopregel.add_theme_constant_override("separation", 8)
	var telling := Label.new()
	telling.name = "Telling"
	telling.text = UiTekst.plakboek_telling(Plakboek.verdiend(s), Plakboek.totaal(s))
	telling.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	telling.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	telling.add_theme_font_size_override("font_size", int(mt.get("basis", 16)))
	telling.add_theme_color_override("font_color", UiThema.INKT2)
	kopregel.add_child(telling)
	var sluit := Button.new()
	sluit.name = "Ksluit"
	sluit.text = UiTekst.PLAKBOEK_SLUIT
	sluit.tooltip_text = UiTekst.PLAKBOEK_SLUIT
	sluit.clip_text = false
	sluit.custom_minimum_size = Vector2(UiThema.TAP, UiThema.TAP)
	sluit.pressed.connect(func() -> void:
		Reken.laat_door("spel", "blad:sluit", sluit)
		Snd.tik()
		Ui.blad_dicht())
	kopregel.add_child(sluit)
	inhoud.append(kopregel)

	# the games, room by room
	var per_kamer := {}
	var los: Array[String] = []
	for id in Plakboek.spellen():
		var k := Plakboek.kamer(id)
		if Rooms.get_kamer(k) == null:
			los.append(id)
			continue
		if not per_kamer.has(k):
			per_kamer[k] = []
		(per_kamer[k] as Array).append(id)
	var nr := 0
	for k in Rooms.lijst():
		if not per_kamer.has(k):
			continue
		var r := Rooms.get_kamer(k)
		inhoud.append(_kop("Kop_" + k, kamer_kop(s, k), mt))
		var raster := _raster("Raster_" + k)
		var kleur: Color = KLEUREN[nr % KLEUREN.size()]
		for id in per_kamer[k]:
			var t := _spel_tegel(s, id, kleur, maat, mt)
			raster.add_child(_vak(t))
			tegels.append(t)
		inhoud.append(raster)
		nr += 1
	if not los.is_empty():
		var raster := _raster("Raster_los")
		for id in los:
			var t := _spel_tegel(s, id, KLEUREN[nr % KLEUREN.size()], maat, mt)
			raster.add_child(_vak(t))
			tegels.append(t)
		inhoud.append(raster)

	# the guests met, in the order they came
	var gasten := Plakboek.gasten(s)
	if not gasten.is_empty():
		inhoud.append(_kop("Kop_gasten", UiTekst.PLAKBOEK_GASTEN, mt))
		var raster := _raster("Raster_gasten")
		for naam in gasten.keys():
			var soort := str(gasten[naam])
			var t := Tegel.new()
			t.bouw({"sleutel": Plakboek.GAST + str(naam), "icoon": str(Hotel.DIER_ICOON.get(soort, "🐾")),
				"naam": str(naam), "graad": 1, "kleur": _kleur_van(soort)}, maat, mt)
			t.name = "gast_" + str(naam)
			raster.add_child(_vak(t))
			tegels.append(t)
		inhoud.append(raster)

	var blad := Ui.blad_open({"titel": UiTekst.PLAKBOEK_TITEL, "inhoud": inhoud})
	if blad != null:
		blad.set_meta("plakboek", true)
		if World.levendig() and not nieuw.is_empty():
			_pop_in(tegels, nieuw)
		if OS.has_feature("web"):
			_meld(blad, tegels)
	# what was new has been seen
	if not nieuw.is_empty():
		Plakboek.nieuw_weg(s)
		State.bewaar()
	return blad

## Width and height of one tile for a screen `breed` wide: as many tiles of at
## least `TEGEL_MIN` as fit the sheet's inner width, then the row shared out
## evenly, so every tile of every section is the same size.
static func tegel_maat(scherm_breed: float) -> Vector2:
	var binnen := _binnen(scherm_breed)
	var n := maxi(3, int(floor((binnen + GAT) / float(TEGEL_MIN + GAT))))
	var w := floorf((binnen - (n - 1) * GAT) / float(n))
	w = minf(w, TEGEL_MAX)
	var schijf := minf(SCHIJF_MAX, w - 14.0)
	var klein := int(Ui.maten.get("klein", 14))
	var regel := _regel_hoogte(klein)
	return Vector2(w, 4.0 + schijf + 5.0 + _regels(w, klein) * regel + 2.0)

## One line under every sticker when every name of this album fits on one at
## that width (the tablet), else two for all of them — every tile one size.
static func _regels(w: float, klein: int) -> int:
	var f: Font = Ui.thema.default_font if Ui.thema != null else null
	if f == null:
		return 2
	var namen: Array[String] = []
	for id in Plakboek.spellen():
		namen.append(Plakboek.kort(id))
	for naam in Plakboek.gasten(State.s).keys():
		namen.append(str(naam))
	for naam in namen:
		var m := letter_voor(naam, klein, w - 4.0)
		if f.get_string_size(naam, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x > w - 4.0:
			return 2
	return 1

## The largest letter (≤ `maat`, ≥ the floor) at which every word of `naam`
## fits `breed` on one line: two words may wrap, a word never breaks.
static func letter_voor(naam: String, maat: int, breed: float) -> int:
	var f: Font = Ui.thema.default_font if Ui.thema != null else null
	if f == null or naam.is_empty():
		return maat
	var m := maat
	while m > UiThema.VLOER:
		var past := true
		for woord in naam.split(" ", false):
			if f.get_string_size(woord, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x > breed:
				past = false
		if past:
			break
		m -= 1
	return m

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

static func _regel_hoogte(maat: int) -> float:
	var f: Font = Ui.thema.default_font if Ui.thema != null else null
	if f == null:
		return float(maat) * 1.4
	return f.get_height(maat)

## A room's heading: "🍪 Keuken", with the room's cup behind it once every game
## of the room has its sticker ("🍪 Keuken 🥉", `Avontuur.beker`), and a lock
## in front while the adventure has not opened the room yet ("🔒 Zwembad").
static func kamer_kop(s: Dictionary, kamer: String) -> String:
	var r := Rooms.get_kamer(kamer)
	if r == null:
		return kamer
	if not Avontuur.is_open(s, kamer):
		return "%s %s" % [UiTekst.AVONTUUR_SLOT_ICOON, r.naam]
	var beker := Avontuur.beker(s, kamer) if Avontuur.aan else 0
	if beker > 0:
		return "%s %s %s" % [r.icoon, r.naam, Avontuur.beker_icoon(beker)]
	return "%s %s" % [r.icoon, r.naam]

static func _kop(naam: String, tekst: String, mt: Dictionary) -> Label:
	var l := Label.new()
	l.name = naam
	l.theme_type_variation = "Kop"
	l.text = tekst
	var maat := int(mt.get("knop", 18))
	l.add_theme_font_size_override("font_size", maat)
	# air above a room's name, so it heads its own stickers and does not hang
	# under the names of the room before it
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.custom_minimum_size.y = _regel_hoogte(maat) + 10.0
	return l

static func _raster(naam: String) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.name = naam
	f.add_theme_constant_override("h_separation", GAT)
	f.add_theme_constant_override("v_separation", GAT)
	f.mouse_filter = Control.MOUSE_FILTER_PASS
	return f

## The tile's place in the grid.  A container resets the scale of its own
## children when it lays them out, so the tile sits in a plain holder and
## may grow and shrink in there (`_pop_in`).
static func _vak(t: Tegel) -> Control:
	var vak := Control.new()
	vak.name = "Vak_" + str(t.name)
	vak.custom_minimum_size = t.custom_minimum_size
	vak.mouse_filter = Control.MOUSE_FILTER_PASS
	vak.add_child(t)
	return vak

static func _spel_tegel(s: Dictionary, id: String, kleur: Color, maat: Vector2, mt: Dictionary) -> Tegel:
	var t := Tegel.new()
	var open := Games.ontgrendeld(id)
	var graad := Plakboek.graad(Plakboek.beurten(s, id))
	t.bouw({"sleutel": Plakboek.SPEL + id, "icoon": Plakboek.icoon(id),
		"naam": Plakboek.kort(id) if open or graad > 0 else "",
		"graad": graad, "dicht": not open and graad == 0, "kleur": kleur}, maat, mt)
	t.name = "sticker_" + id
	if graad == 0 and open and mag_weg():
		var kamer := Plakboek.kamer(id)
		t.ga = true
		# PASS, not STOP: it takes its tap, and a swipe goes on to the scroll
		# (the room bar's chips do the same, `UiKamerbalk._zet_chip`)
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		t.pressed.connect(func() -> void: _ga(t, kamer))
	return t

static func _kleur_van(soort: String) -> Color:
	var i: int = ArtGasten.SOORTEN.find(soort)
	return KLEUREN[maxi(0, i) % KLEUREN.size()]

## Is the album a MAP right now — may a sticker take the child to its room?
## Not while a sum is on screen and not during a game: the room bar and the
## door signs step aside for a sum (owner, 2026-09-24), and the album must not
## be the one way out of it (blind check 2026-12-17: a sticker tap ended the
## running game and closed the check-in card).  Then it is a book to look at.
static func mag_weg() -> bool:
	return Games.actief().is_empty() and not Ui.som_in_beeld()

## A sticker still to earn: to its game's room, a free tap.
static func _ga(knop: Control, kamer: String) -> void:
	if not mag_weg():
		return
	if not Reken.laat_door("spel", "plakboek:ga", knop, true):
		return
	Snd.tik()
	Ui.blad_dicht()
	Hotel.naar_kamer(kamer)

## The new stickers pop in, one after another, a soft plop each.
static func _pop_in(tegels: Array[Tegel], nieuw: Array) -> void:
	var rij: Array[Tegel] = []
	for t in tegels:
		if nieuw.has(t.sleutel):
			rij.append(t)
	if rij.is_empty():
		return
	var tussen := minf(POP_TUSSEN_MAX, POP_DUUR_MAX / float(rij.size()))
	for i in rij.size():
		var t := rij[i]
		t.scale = Vector2.ZERO
		var tw := t.create_tween()
		tw.tween_interval(0.25 + i * tussen)
		tw.tween_callback(func() -> void: Snd.plop(mini(i, 8)))
		tw.tween_property(t, "scale", Vector2(1.18, 1.18), POP_S * 0.6) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "scale", Vector2.ONE, POP_S * 0.4)

## `[probe]` lines for the play tools, once the sheet is laid out and has
## popped in: the close button and every sticker that takes a tap.
static func _meld(blad: UiBlad, tegels: Array[Tegel]) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	for _i in 2:
		await boom.process_frame
	await boom.create_timer(0.3).timeout
	if not is_instance_valid(blad) or not blad.is_inside_tree():
		return
	print("[probe] plakboek verdiend=", Plakboek.verdiend(State.s), " totaal=",
		Plakboek.totaal(State.s), " tegels=", tegels.size())
	_meld_knoppen(blad, tegels)
	# a finger that leafs through the album moves every sticker: say again
	# where they are once it has come to rest (`tools/speel.js` step `rol`)
	var rol := blad.get_node_or_null("Midden/Blad/Rol") as ScrollContainer
	if rol != null:
		rol.scroll_ended.connect(func() -> void:
			await boom.create_timer(0.3).timeout
			if is_instance_valid(blad) and blad.is_inside_tree():
				_meld_knoppen(blad, tegels))

static func _meld_knoppen(blad: UiBlad, tegels: Array[Tegel]) -> void:
	var sluit: Control = blad.get_node_or_null("Midden/Blad/Rol/Kolom/Kopregel/Ksluit")
	if sluit != null:
		print("[probe] bladknop ", sluit.name, "=", sluit.get_global_rect())
	for t in tegels:
		if is_instance_valid(t) and t.ga:
			print("[probe] bladknop ", t.name, "=", t.get_global_rect())

## The grey of a sticker not earned yet: the pictogram without its colours.
static func grijs() -> ShaderMaterial:
	if _grijs == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() {\n" \
			+ "\tvec4 c = texture(TEXTURE, UV) * COLOR;\n" \
			+ "\tfloat g = dot(c.rgb, vec3(0.299, 0.587, 0.114));\n" \
			+ "\tCOLOR = vec4(vec3(g), c.a);\n}\n"
		_grijs = ShaderMaterial.new()
		_grijs.shader = sh
	return _grijs

## One sticker.  A Button so the one to earn takes a tap (and shakes when the
## rekenwacht refuses it); every other one lets the finger through to the
## scroll and does nothing — it does not look disabled.
class Tegel extends Button:
	var sleutel := ""
	var graad := 0           ## 0 not earned, 1 sticker, 2 silver, 3 gold
	var dicht := false       ## the hotel has not unlocked the game yet
	var ga := false          ## a tap goes to its room
	var kleur := UiThema.PERZIK
	var schijf := 60.0
	var midden := Vector2.ZERO

	func bouw(o: Dictionary, maat: Vector2, mt: Dictionary) -> void:
		sleutel = str(o.get("sleutel", ""))
		graad = int(o.get("graad", 0))
		dicht = bool(o.get("dicht", false))
		kleur = o.get("kleur", UiThema.PERZIK)
		flat = true
		focus_mode = Control.FOCUS_NONE
		clip_text = false
		custom_minimum_size = maat
		size = maat
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip_text = str(o.get("naam", ""))
		schijf = minf(UiPlakboekBlad.SCHIJF_MAX, maat.x - 14.0)
		midden = Vector2(maat.x * 0.5, 4.0 + schijf * 0.5)
		pivot_offset = midden

		var plaatje := Label.new()
		plaatje.name = "Icoon"
		plaatje.text = "?" if dicht else str(o.get("icoon", ""))
		plaatje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plaatje.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plaatje.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaatje.position = midden - Vector2.ONE * schijf * 0.5
		plaatje.size = Vector2.ONE * schijf
		plaatje.custom_minimum_size = Vector2.ONE * schijf
		if dicht:
			plaatje.theme_type_variation = "Kop"
			plaatje.add_theme_font_size_override("font_size", int(round(schijf * 0.5)))
			plaatje.add_theme_color_override("font_color", UiPlakboekBlad.VRAAG)
		else:
			plaatje.add_theme_font_size_override("font_size", int(round(schijf * 0.5)))
			if graad == 0:
				plaatje.material = UiPlakboekBlad.grijs()
				plaatje.modulate = Color(1, 1, 1, 0.5)
		add_child(plaatje)

		var naam := str(o.get("naam", ""))
		var onder := Label.new()
		onder.name = "Naam"
		onder.text = naam
		onder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		onder.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		onder.autowrap_mode = TextServer.AUTOWRAP_WORD
		onder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var letter := UiPlakboekBlad.letter_voor(naam, int(mt.get("klein", 14)), maat.x - 4.0)
		onder.add_theme_font_size_override("font_size", letter)
		onder.add_theme_color_override("font_color", UiThema.INKT if graad > 0 else UiThema.INKT2)
		if graad == 0:
			onder.modulate = Color(1, 1, 1, 0.75)
		var boven := 4.0 + schijf + 5.0
		onder.position = Vector2(0, boven)
		onder.size = Vector2(maat.x, maat.y - boven)
		# both sizes set: the sheet's wrap pass (`UiBlad._wrap`) leaves a Label
		# with a height alone, and this one must keep the tile's width
		onder.custom_minimum_size = Vector2(maat.x, maat.y - boven)
		onder.visible = not naam.is_empty()
		add_child(onder)

	func _draw() -> void:
		var r := schijf * 0.5
		var c := midden
		# a little shadow under every sticker, so it lies ON the page
		draw_circle(c + Vector2(0, 2), r, Color(0.29, 0.231, 0.2, 0.16 if graad > 0 else 0.08))
		if graad == 0:
			draw_circle(c, r, UiPlakboekBlad.GRIJS_RAND)
			draw_circle(c, r - 2.0, UiPlakboekBlad.GRIJS)
			return
		if graad == 1:
			draw_circle(c, r, UiThema.WIT)
			draw_circle(c, r - 4.0, kleur)
			return
		# silver or gold: a metal rim with a light top-left and a darker
		# bottom-right, a thin white line inside it, then the sticker
		var metaal: Array = UiPlakboekBlad.ZILVER if graad == 2 else UiPlakboekBlad.GOUD
		draw_circle(c, r, metaal[0])
		draw_arc(c, r - 2.5, PI * 0.75, PI * 1.75, 24, metaal[1], 3.0, true)
		draw_arc(c, r - 2.5, PI * -0.25, PI * 0.75, 24, metaal[2], 3.0, true)
		draw_circle(c, r - 5.0, UiThema.WIT)
		draw_circle(c, r - 7.0, kleur)
		if graad == 3:
			# a glint on the gold
			var g := c + Vector2(-r * 0.62, -r * 0.62)
			draw_circle(g, 2.6, Color(1, 1, 1, 0.95))
