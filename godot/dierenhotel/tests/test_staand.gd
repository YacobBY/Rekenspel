extends Proef
## The upright phone (owner 2026-12-21: "Is het mogelijk om een verticale versie
## voor de telefoon te maken nu is het enkel geoptimaliseerd voor tablet
## formaat"): the frame is a room on top and a PANEL under it, with a border that
## stands still.  AGENTS.md §4 "Staand", `UiThema.is_staand`, `Ui.paneel_rect`,
## `Hits._leg_paneel`, `World.zet_dichtbij`, `ui/tabbalk.gd`, `ui/wachtpaneel.gd`.

## The phones: the S23 in a Chrome tab (address bar), 360x740, the S23 full
## screen, a Pixel 7.
## And the upright TABLETS (owner 2026-12-28: "focussen op verticale telefoon en
## tablet formaat"): one is laid out as a phone of `UiThema.TABLET_BREED` units
## wide (`UiThema.zoom_voor`), so here they are the screens the shell then sees —
## an iPad (768x1024 -> 480x640) and a long Android tablet (800x1280 -> 480x768).
const TELEFOONS := [Vector2i(360, 660), Vector2i(360, 740), Vector2i(360, 780), Vector2i(412, 915),
	Vector2i(480, 640), Vector2i(480, 768)]
## ... and everything that keeps the layout it had.  768x1024 and 800x1280 are
## in it as UNITS: a window that size of nearly square shape, or the tablet with
## `?tablet=0` — the real upright tablet never reaches the shell at that size.
const ANDERE := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(1280, 800),
	Vector2i(800, 1280), Vector2i(740, 360), Vector2i(915, 412)]
## [the window in CSS pixels, the units it is laid out in]; zoom = the ratio.
const TABLETS := [
	[Vector2(768, 1024), Vector2(480, 640)],      # iPad, full screen
	[Vector2(768, 954), Vector2(480, 596)],       # iPad in Safari
	[Vector2(744, 1026), Vector2(480, 662)],      # iPad mini
	[Vector2(800, 1280), Vector2(480, 768)],      # a long Android tablet
	[Vector2(1024, 1366), Vector2(480, 640)],     # iPad Pro 12.9
	[Vector2(600, 960), Vector2(480, 768)],       # a small 7 inch tablet
]

## [frame, room walking, room in a game], by hand: whole bands of 52 plus 6.
## ONE border since 2026-12-29 (the rooms are narrow and long and take the height
## themselves): walking is what a game was.
const MATEN := [
	[Vector2(360, 536), 318.0, 318.0],     # 360x660
	[Vector2(360, 616), 370.0, 370.0],     # 360x740
	[Vector2(360, 656), 422.0, 422.0],     # 360x780, the S23
	[Vector2(412, 791), 526.0, 526.0],     # 412x915
	[Vector2(360, 456), 266.0, 266.0],     # the smallest
	[Vector2(480, 516), 318.0, 318.0],     # an upright iPad: 768x1024 as 480x640
	[Vector2(480, 644), 422.0, 422.0],     # an upright 800x1280 tablet as 480x768
	[Vector2(480, 472), 266.0, 266.0],     # the iPad in Safari: 768x954 as 480x596
]

var _vp: SubViewport = null
var _shell: Node = null
var _bewaard: Dictionary = {}

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

## The real shell on a screen of this size, with `n` guests in bed.
func _op(maat: Vector2i, n := 4) -> void:
	_bewaard = State.s.duplicate(true)
	_vp = SubViewport.new()
	_vp.size = maat
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_boom().root.add_child(_vp)
	_shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_shell.set_meta("geen_start", true)
	_vp.add_child(_shell)
	await _frames(4)
	State.nieuw_spel()
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in mini(n, bedden.size()):
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		g["behoefte"] = "eten"
		uit.append(g)
	State.s["gasten"] = uit
	State.s["kunnen"] = 5
	World.sync(uit)
	Hotel.start()
	await _frames(4)

func _af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_vp.queue_free()
	await _frames(1)
	Ui.registreer_lagen(null, null, null)
	Ui.vergeet_scherm()
	State.nieuw_spel()
	State.s = _bewaard

func _tabbalk() -> UiTabbalk:
	return _shell.get("tabbalk")

# ------------------------------------------------------------------ de maten

func test_de_grens_per_kader() -> void:
	gelijk(UiThema.BAND, float(Hits.RIJ), "een band is een band van de knoppen")
	gelijk(UiThema.BAND_RAND, float(Hits.RAND), "en de rand ook")
	for rij in MATEN:
		var k: Vector2 = rij[0]
		waar(UiThema.is_staand(k), "%s is een staande telefoon" % str(k))
		gelijk(UiThema.kamer_hoog(k), rij[1], "%s: de kamer bij het rondlopen" % str(k))
		gelijk(UiThema.kamer_hoog(k, true), rij[2], "%s: de kamer in een spel" % str(k))
	for y in range(456, 960, 7):
		for x in [320.0, 340.0, 360.0, 393.0, 412.0, 460.0, 480.0]:
			var k := Vector2(x, y)
			if not UiThema.is_staand(k):
				continue
			for spel in [false, true]:
				var h := UiThema.kamer_hoog(k, spel)
				waar(k.y - h >= UiThema.PANEEL_MIN, "%s: het paneel is hoog genoeg (%.0f)" % [str(k), k.y - h])
				waar(h >= 5.0 * UiThema.BAND, "%s: de kamer houdt vijf banden (%.0f)" % [str(k), h])
				waar(is_equal_approx(fmod(h - UiThema.BAND_RAND, UiThema.BAND), 0.0), "%s: hele banden" % str(k))

## An upright tablet is a large upright phone: one unit is `zoom` CSS pixels, the
## window is 480 units wide, and the frame that is left is an upright one.
func test_een_staande_tablet_is_een_grote_telefoon() -> void:
	for rij in TABLETS:
		var css: Vector2 = rij[0]
		var eenheden: Vector2 = rij[1]
		var zoom := UiThema.zoom_voor(css)
		waar(zoom > 1.0, "%s: een eenheid is groter dan een pixel" % str(css))
		gelijk(roundf(css.x / zoom), eenheden.x, "%s: %d eenheden breed" % [str(css), int(eenheden.x)])
		gelijk(roundf(css.y / zoom), eenheden.y, "%s: %d eenheden hoog" % [str(css), int(eenheden.y)])
		# what the shell leaves the world: the badges over it, the tabs under it
		var kader := Vector2(eenheden.x, eenheden.y - 12.0 - UiThema.HOT - UiTabbalk.HOOG - 8.0)
		waar(UiThema.is_staand(kader), "%s: het kader %s is staand" % [str(css), str(kader)])
		waar(kader.y - UiThema.kamer_hoog(kader) >= UiThema.PANEEL_MIN, "%s: het paneel is hoog genoeg" % str(css))
	# a phone, a lying screen and a nearly square window keep one unit = one pixel
	for css in [Vector2(360, 780), Vector2(412, 915), Vector2(519, 900), Vector2(1024, 768),
			Vector2(1280, 800), Vector2(915, 412), Vector2(768, 900), Vector2(820, 880)]:
		gelijk(UiThema.zoom_voor(css), 1.0, "%s: geen zoom" % str(css))
	# the switch to compare with the tablet layout of before
	UiThema.tablet_staand_aan = false
	gelijk(UiThema.zoom_voor(Vector2(768, 1024)), 1.0, "uit: de tablet als tablet")
	UiThema.tablet_staand_aan = true
	gelijk(UiThema.zoom_voor(Vector2(768, 1024)), 1.6, "aan: weer een grote telefoon")

func test_geen_ander_scherm_is_staand() -> void:
	for k in [Vector2(990, 637), Vector2(734, 788), Vector2(1170, 669), Vector2(766, 1044),
			Vector2(558, 289), Vector2(733, 340), Vector2(296, 314), Vector2(326, 402), Vector2(486, 700)]:
		waar(not UiThema.is_staand(k), "%s houdt zijn indeling" % str(k))
	for maat in ANDERE:
		await _op(maat)
		waar(not Ui.staand(), "%s: niet staand" % str(maat))
		gelijk(Ui.paneel_rect(), Rect2(), "%s: geen paneel" % str(maat))
		waar(not _tabbalk().visible, "%s: geen tabbalk" % str(maat))
		var chroom: UiHud = _shell.get_node("Scherm/Kolom/Chroom")
		for b in [chroom.prikbord_knop, chroom.avond_knop, chroom.hotels_knop]:
			gelijk(b.get_parent(), chroom, "%s: %s hangt in de bovenbalk" % [str(maat), b.name])
		for id in Hits.lijst():
			var s := Hits.spot(id)
			waar(s.pip == null and not (s.knoop is UiHotKnop and (s.knoop as UiHotKnop).is_tegel()),
				"%s: %s is geen tegel" % [str(maat), id])
		await _af()

# ---------------------------------------------------------- de vaste grens

## The world never rescales for a card: scale, camera and border are the same
## before, during and after it — walking and in a game.
func test_de_grens_staat_stil() -> void:
	for maat in TELEFOONS:
		await _op(maat)
		var wat := str(maat)
		waar(Ui.staand(), "%s is staand" % wat)
		gelijk(World.kader_rect().size.x, float(maat.x), "%s: het kader loopt van rand tot rand" % wat)
		var schaal := World.schaal()
		var doel := World.cam_doel(Rooms.get_kamer("receptie"))
		var paneel := Ui.paneel_rect()
		var kaart := Ui.somkaart({"x": 60.0, "z": 40.0}, "6 × 7 =", {"id": "gs", "door": "test",
			"goed": 42, "icoon": "🥄", "regel": "Hoeveel scheppen samen?"})
		await _frames(2)
		gelijk(World.schaal(), schaal, "%s: de schaal met een kaart" % wat)
		gelijk(World.cam_doel(Rooms.get_kamer("receptie")), doel, "%s: de camera met een kaart" % wat)
		gelijk(Ui.paneel_rect(), paneel, "%s: het paneel met een kaart" % wat)
		kaart.weg()
		await _frames(2)
		gelijk(World.schaal(), schaal, "%s: de schaal erna" % wat)
		gelijk(Ui.paneel_rect(), paneel, "%s: het paneel erna" % wat)
		await _af()

## A game gets its own border before it lays itself out, and gives it back.
func test_een_spel_krijgt_zijn_eigen_grens() -> void:
	await _op(Vector2i(360, 780))
	var lopen := Ui.paneel_rect()
	Ui.zet_staand_spel(true)
	# one border since 2026-12-29: a game starts and the room does not move
	gelijk(Ui.paneel_rect(), lopen, "in een spel staat de grens waar hij stond (%s)" % str(Ui.paneel_rect()))
	gelijk(lopen.size.y, 234.0, "op de S23 is het paneel 234 hoog, de kamer 422")
	gelijk(World.balk_hoog(), Ui.paneel_rect().size.y, "de wereld weet het meteen")
	Ui.zet_staand_spel(false)
	gelijk(Ui.paneel_rect(), lopen, "en erna is het terug")
	gelijk(World.balk_hoog(), lopen.size.y, "ook voor de wereld")
	await _af()

# ----------------------------------------------------------------- de kaarten

## The worst cards of the game, on every phone, walking and in a game: each one
## docks, whole, card over answers, nothing under 48 units or 12 px.
func test_elke_kaart_past_in_het_paneel() -> void:
	var niets := func(_id, _k) -> void: pass
	var keuzes := func(woorden: Array) -> Array:
		var uit: Array = []
		for w in woorden:
			uit.append({"id": "k%d" % uit.size(), "icoon": "🕒", "tekst": str(w), "kies": niets})
		return uit
	var kaarten := {
		"een zin en een som": {"regel": "Hoeveel koekjes op de plaat?", "som": "5 × 5 =", "goed": 25},
		"twee zinnen en een som": {"regel": "Hoeveel scheppen eten ze per dag?",
			"regel2": "Met Pip: 6 gasten, elk 7", "som": "6 × 7 =", "goed": 42},
		"een lange som": {"regel": "Hoeveel punten zijn het samen?", "som": "29 + 25 + 21 + 14 =", "goed": 89},
		"grote getallen": {"regel": "Hoeveel gram is het pakje?", "goed": 1350, "max": 4},
		"alleen een getal": {"regel": "Hoe hoog is de ballon?", "goed": 55},
		"vier tijden": {"regel": "Hoe laat is hij wakker?", "regel2": "Boef slaapt nog 3 uur",
			"keuzes": keuzes.call(["half 12", "half 10", "kwart over 5", "kwart voor 11"])},
		"drie namen": {"regel": "Wie gaan er op de foto?", "keuzes": keuzes.call(["Wolkje", "Gerrit", "Vlam"])},
		"twee antwoorden": {"regel": "Is dat genoeg?", "keuzes": keuzes.call(["ja, genoeg", "nee, te weinig"])},
		"geen antwoorden": {"regel": "Leg nu de munten neer", "som": "€24"},
	}
	for maat in TELEFOONS:
		await _op(maat)
		for spel in [false, true]:
			Ui.zet_staand_spel(spel)
			for naam in kaarten:
				for hulp in [false, true]:
					var o: Dictionary = (kaarten[naam] as Dictionary).duplicate()
					var som := str(o.get("som", ""))
					o.erase("som")
					o.merge({"id": "kp", "door": "test", "icoon": "🥄"})
					var kaart := Ui.somkaart({"x": 60.0, "z": 40.0}, som, o)
					if hulp:
						kaart.hulp("tel met de sprongen mee")
					await _frames(2)
					_keur_kaart("%s %s%s%s" % [str(maat), naam, " spel" if spel else "", " hulp" if hulp else ""], "kp")
					kaart.weg()
		Ui.zet_staand_spel(false)
		await _af()

func _keur_kaart(wat: String, id: String) -> void:
	var paneel := Ui.paneel_rect()
	var s := Hits.spot(id)
	var d: Dictionary = Hits.debug().get(id, {})
	waar(s != null and not d.is_empty(), "%s: de kaart staat er" % wat)
	if s == null or d.is_empty():
		return
	gelijk(str(d["op"]), "balk", "%s: in het paneel" % wat)
	var k := s.knoop as UiSomkaart
	var kr := Rect2(k.position, k.size)
	waar(paneel.grow(0.5).encloses(kr), "%s: de kaart %s binnen %s" % [wat, str(kr), str(paneel)])
	for l in [k.regel_label, k.regel2_label, k.som_label, k.hulp_label]:
		if (l as Label).visible:
			waar(l.get_theme_font_size("font_size") >= UiThema.VLOER, "%s: letter >= 12" % wat)
	var st := Hits.spot(id + "_keuzes")
	if st == null:
		return
	var strook := st.knoop as Control
	var sr := Rect2(strook.position, strook.size)
	waar(paneel.encloses(sr), "%s: de strook %s binnen %s" % [wat, str(sr), str(paneel)])
	waar(kr.end.y <= sr.position.y + 0.5, "%s: de kaart (tot %.0f) boven de strook (vanaf %.0f)" % [wat, kr.end.y, sr.position.y])
	var knopen := strook.get_node("Rij").get_children()
	for i in knopen.size():
		var b := knopen[i] as Button
		waar(b.size.x >= 48.0 and b.size.y >= 48.0, "%s: knop %s is een tikdoel (%s)" % [wat, b.text, str(b.size)])
		waar(b.get_theme_font_size("font_size") >= UiThema.VLOER, "%s: knopletter >= 12" % wat)
		for j in i:
			waar(not b.get_rect().intersects((knopen[j] as Button).get_rect()), "%s: knoppen los van elkaar" % wat)

## Four numbers in one row, wide words in two rows of two with their whole words.
func test_de_vorm_volgt_de_breedte_van_het_antwoord() -> void:
	await _op(Vector2i(360, 660))
	var kaart := Ui.somkaart({"x": 60.0, "z": 40.0}, "5 × 5 =", {"id": "kv", "door": "test",
		"goed": 25, "icoon": "🍪", "regel": "Hoeveel koekjes op de plaat?"})
	await _frames(2)
	var rij := (Hits.spot("kv_keuzes").knoop as Control).get_node("Rij") as GridContainer
	gelijk(rij.columns, 4, "vier getallen naast elkaar, als een getallenlijn")
	kaart.weg()
	var tijden: Array = []
	for w in ["half 12", "half 10", "half 5", "half 11"]:
		tijden.append({"id": w, "icoon": "🕦", "tekst": w, "kort": "11:30", "kies": func(_i, _k) -> void: pass})
	kaart = Ui.somkaart({"x": 60.0, "z": 40.0}, "", {"id": "kv", "door": "test",
		"icoon": "⏰", "regel": "Hoe laat is hij wakker?", "keuzes": tijden})
	await _frames(2)
	rij = (Hits.spot("kv_keuzes").knoop as Control).get_node("Rij") as GridContainer
	gelijk(rij.columns, 2, "tijden twee aan twee")
	waar((rij.get_child(0) as Button).text.contains("half 12"), "met het hele woord (%s)" % (rij.get_child(0) as Button).text)
	kaart.weg()
	await _af()

## The answers stay where they are and the card too when it is ticked; a second
## card waits; a card of another room never holds the panel.
func test_een_kaart_tegelijk() -> void:
	await _op(Vector2i(360, 740))
	var een := Ui.somkaart({"x": 60.0, "z": 40.0}, "2 + 3 =", {"id": "k1", "door": "test", "goed": 5,
		"icoon": "🥄", "regel": "Hoeveel samen?"})
	await _frames(2)
	var plek := (Hits.spot("k1").knoop as Control).position
	var twee := Ui.somkaart({"x": 60.0, "z": 40.0}, "4 + 3 =", {"id": "k2", "door": "test", "goed": 7,
		"icoon": "🥄", "regel": "En nu?", "prio": 5})
	await _frames(2)
	gelijk(Ui.balk_kaart(), "k1", "de belangrijkste kaart heeft het paneel")
	waar(not (Hits.spot("k2").knoop as Control).visible, "de andere wacht")
	waar(not (Hits.spot("k2_keuzes").knoop as Control).visible, "met haar strook")
	een.klaar()
	await _frames(2)
	gelijk((Hits.spot("k1").knoop as Control).position, plek, "een afgevinkte kaart blijft staan")
	een.weg()
	await _frames(2)
	gelijk(Ui.balk_kaart(), "k2", "nu is de andere aan de beurt")
	waar((Hits.spot("k2").knoop as Control).visible and (Hits.spot("k2_keuzes").knoop as Control).visible, "en te zien")
	Hotel.naar_kamer("tuin")
	await _frames(3)
	gelijk(Ui.balk_kaart(), "", "in een andere kamer is het paneel vrij")
	waar(Hits.debug().has("spel_tobbe") and str(Hits.debug()["spel_tobbe"]["op"]) == "paneel", "en staan daar de spellen")
	twee.weg()
	await _af()

# ----------------------------------------------------------------- de tegels

## Every room on every phone: the games stand in the panel, whole, apart and big
## enough, with the word unbroken; everything else stands in the room part.
func test_de_spellen_van_elke_kamer_staan_in_het_paneel() -> void:
	for maat in TELEFOONS:
		await _op(maat)
		var kamer_deel := Ui.kamer_deel()
		var paneel := Ui.paneel_rect()
		for kamer in Rooms.lijst():
			Hotel.naar_kamer(kamer)
			await _frames(3)
			var wat := "%s %s" % [str(maat), kamer]
			var dbg := Hits.debug()
			var tegels: Array[Rect2] = []
			for id in dbg:
				var s := Hits.spot(id)
				var r: Rect2 = dbg[id]["rect"]
				waar(not bool(dbg[id]["krap"]), "%s: %s vond een plek" % [wat, id])
				if str(id).begins_with("spel_") or id == "bel":
					gelijk(str(dbg[id]["op"]), "paneel", "%s: %s is een tegel" % [wat, id])
					waar(paneel.encloses(r), "%s: %s binnen het paneel (%s)" % [wat, id, str(r)])
					waar(r.size.x >= 72.0 and r.size.y >= 48.0, "%s: %s is groot genoeg (%s)" % [wat, id, str(r.size)])
					var b := s.knoop as UiHotKnop
					gelijk(Rect2(b.position, b.size), r, "%s: %s staat echt in zijn vak" % [wat, id])
					var letter := b.get_theme_font_size("font_size")
					waar(letter >= UiThema.VLOER, "%s: %s letter %d" % [wat, id, letter])
					for w in b.text.split(" ", false):
						waar(b.get_theme_font("font").get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, letter).x <= r.size.x,
							"%s: %s breekt niet (%s)" % [wat, id, w])
					for t in tegels:
						waar(not t.intersects(r), "%s: %s los van de andere tegels" % [wat, id])
					tegels.append(r)
				else:
					waar(kamer_deel.grow(0.5).encloses(r), "%s: %s staat in de kamer (%s)" % [wat, id, str(r)])
			var wil := 0
			for sleutel in Games.lijst():
				var def := Games.definitie(sleutel)
				if str(def.get("kamer", "")) == kamer and not (def.get("hotspot", {}) as Dictionary).is_empty() \
						and not bool(def.get("stub", false)) and Games.ontgrendeld(sleutel) and Games.speelbaar_nu(sleutel):
					wil += 1
			gelijk(tegels.size() - (1 if dbg.has("bel") else 0), wil, "%s: alle spellen staan er" % wat)
		await _af()

## The thing glitters (since 2026-12-29, `Hits.PIPS`; a small round pictogram
## before), and the thing itself starts the game too.
func test_het_voorwerp_start_het_spel() -> void:
	await _op(Vector2i(360, 660))
	Hotel.naar_kamer("tuin")
	await _frames(3)
	var s := Hits.spot("spel_tobbe")
	waar(s.pip != null and s.pip.visible, "de tobbe is gemerkt")
	if Hits.PIPS:
		gelijk((s.pip as Label).text, (s.knoop as UiHotKnop).icoon(), "met het pictogram van de tegel")
	else:
		waar(s.pip is UiGlinster, "de tobbe glinstert")
		waar(s.vlak_nu.grow(1.5).encloses(Rect2(s.pip.position, s.pip.size)), "op de tobbe zelf")
	waar(s.vangvlak != null and s.vangvlak.visible, "de tobbe zelf neemt een tik")
	waar(Ui.kamer_deel().intersects(Rect2(s.vangvlak.position, s.vangvlak.size)), "in de kamer, niet in het paneel")
	gelijk(s.vangvlak.knop, s.knoop, "en drukt op de knop")
	Hotel.naar_kamer("receptie")
	await _frames(3)
	waar(Hits.spot("spel_tobbe") == null, "in een andere kamer is alles weg")
	await _af()

## While a card stands in the panel no tile does: also for a card that is no sum.
func test_de_tegels_wijken_voor_een_kaart() -> void:
	await _op(Vector2i(360, 660))
	waar(Hits.debug().has("spel_sleutels"), "eerst staan de tegels er")
	var kaart := Ui.somkaart({"x": 60.0, "z": 40.0}, "", {"id": "kk", "door": "test", "icoon": "🛏",
		"regel": "In welke kamer?", "keuzes": [
			{"id": "a", "icoon": "🛏", "tekst": "Kamer 1", "kies": func(_i, _k) -> void: pass},
			{"id": "b", "icoon": "🛏", "tekst": "Kamer 2", "kies": func(_i, _k) -> void: pass}]})
	await _frames(2)
	waar(not Hits.debug().has("spel_sleutels"), "bij een vraag zijn ze weg")
	waar(not Hits.debug().has("bel"), "de bel ook")
	kaart.weg()
	await _frames(2)
	waar(Hits.debug().has("spel_sleutels"), "en erna terug")
	await _af()

## While the child owes a sum the big button has the panel to itself.
func test_de_rekenknop_heeft_het_paneel() -> void:
	await _op(Vector2i(360, 660))
	Reken.zet_wacht(true)
	Reken.verstrijk(Reken.TIJD_MAX + 5.0)
	for i in Reken.BUDGET_MAX + 2:
		Reken.tik("spel", "test:%d" % i)
	await _frames(4)
	if waar_moment():
		var r: Rect2 = Hits.debug()[Reken.KNOP]["rect"]
		waar(Ui.paneel_rect().encloses(r) and r.size.x > 300.0 and r.size.y >= 80.0, "groot in het paneel (%s)" % str(r))
		waar(not Hits.debug().has("spel_sleutels"), "zonder tegels ernaast")
	await _af()

func waar_moment() -> bool:
	waar(Hits.spot(Reken.KNOP) != null and Hits.debug().has(Reken.KNOP), "de rekenknop staat er")
	return Hits.debug().has(Reken.KNOP)

# ---------------------------------------------------------------- de tabbalk

func test_vier_knoppen_onderaan() -> void:
	for maat in TELEFOONS:
		await _op(maat)
		var t := _tabbalk()
		waar(t.is_visible_in_tree(), "%s: de tabbalk staat er" % str(maat))
		var namen: Array = []
		var vorige := -1.0
		for k in t.get_children():
			var b := k as Button
			namen.append(str(b.name))
			var r := b.get_global_rect()
			waar(r.size.x >= 64.0 and r.size.y >= 48.0, "%s: %s is een tikdoel (%s)" % [str(maat), b.name, str(r.size)])
			waar(r.position.x >= 0.0 and r.end.x <= maat.x and r.end.y <= maat.y, "%s: %s in beeld" % [str(maat), b.name])
			waar(r.position.x > vorige, "%s: op een rij" % str(maat))
			vorige = r.end.x - 0.5
		gelijk(namen, ["Kaart", "Prikbord", "Avond", "Hotels"], "%s: altijd dezelfde vier" % str(maat))
		waar(not (_shell.get_node("Scherm/Kolom/Kamerbalk") as Control).visible, "%s: geen rij kamers" % str(maat))
		var kaart := _shell.get_node("Scherm/Kolom/Chroom") as UiHud
		waar(kaart.size.y <= 56.0, "%s: de bovenbalk is één rij (%.0f)" % [str(maat), kaart.size.y])
		t.kaart_knop.pressed.emit()
		await _frames(2)
		waar(_shell.get_node_or_null("Bladlaag/Blad") != null, "%s: Kaart opent de plattegrond" % str(maat))
		Ui.blad_dicht()
		await _af()

## Turned on its side and back: every button hangs where that layout has it.
func test_draaien_en_terug() -> void:
	await _op(Vector2i(360, 740))
	var chroom: UiHud = _shell.get_node("Scherm/Kolom/Chroom")
	for maat in [Vector2i(740, 360), Vector2i(360, 740), Vector2i(740, 360)]:
		_vp.size = maat
		await _frames(6)
		var staand: bool = maat.y > maat.x
		gelijk(Ui.staand(), staand, "%s: staand %s" % [str(maat), staand])
		for b in [chroom.prikbord_knop, chroom.avond_knop, chroom.hotels_knop]:
			gelijk(b.get_parent(), _tabbalk() if staand else chroom, "%s: %s" % [str(maat), b.name])
			gelijk(b.text.contains("\n"), staand, "%s: %s geschreven voor deze vorm" % [str(maat), b.name])
		var s := Hits.spot("spel_sleutels")
		if s != null:
			gelijk((s.knoop as UiHotKnop).is_tegel(), staand, "%s: de sleutels een tegel: %s" % [str(maat), staand])
			if not staand:
				waar((s.knoop as Control).size.y < 60.0, "%s: de knop is weer een gewone knop (%s)" % [str(maat), str((s.knoop as Control).size)])
				waar(s.pip == null or not s.pip.visible, "%s: zonder rondje" % str(maat))
	await _af()

# ---------------------------------------------------------------- dichterbij

## A game whose numbers lie in the room stands closer to them on an upright
## phone, keeps that place, and gives the whole room back.
func test_de_camera_komt_dichterbij() -> void:
	await _op(Vector2i(360, 660))
	Hotel.naar_kamer("kas")
	await _frames(2)
	var k := float(World.schaal()["k"])
	var vak := {"van": Vector2(24, 26), "tot": Vector2(78, 56), "hoog": 26}
	World.zet_dichtbij(vak, "kas")
	var dichtbij := float(World.schaal()["k"])
	waar(dichtbij > k * 1.3, "dichterbij (%.2f naar %.2f)" % [k, dichtbij])
	waar(dichtbij <= k * World.DICHTBIJ_MAX + 0.001, "maar niet te dicht")
	var deel := Ui.kamer_deel()
	for p in [Vector2(24, 26), Vector2(78, 26), Vector2(24, 56), Vector2(78, 56)]:
		waar(deel.has_point(World.mik_punt(p.x, p.y)), "%s is in beeld (%s)" % [str(p), str(World.mik_punt(p.x, p.y))])
	var r := Rooms.get_kamer("kas")
	waar(World.mik_punt(r.w, r.d).y >= deel.size.y - 5.0, "geen lucht onder de vloer")
	World.zet_dichtbij({})
	gelijk(float(World.schaal()["k"]), k, "en weer de hele kamer")
	World.zet_dichtbij(vak, "tuin")
	gelijk(float(World.schaal()["k"]), k, "een vak van een andere kamer telt niet")
	World.zet_dichtbij({})
	await _af()

## Every game that names a part names one inside its own room.
func test_elk_dichtbij_vak_klopt() -> void:
	var n := 0
	for id in Games.lijst():
		var def := Games.definitie(id)
		var vak: Dictionary = def.get("dichtbij", {})
		if vak.is_empty():
			continue
		n += 1
		var r := Rooms.get_kamer(str(def["kamer"]))
		var van: Vector2 = vak["van"]
		var tot: Vector2 = vak["tot"]
		waar(van.x < tot.x and van.y < tot.y, "%s: een vak" % id)
		waar(van.x >= -30.0 and van.y >= -30.0 and tot.x <= r.w + 40.0 and tot.y <= r.d + 40.0, "%s: in de kamer (%s, %s)" % [id, str(van), str(tot)])
	waar(n >= 8, "de spellen zonder groot bord hebben er een (%d)" % n)

# ------------------------------------------------------------------ wachten

## While a game waits for its animal the panel shows it; never an empty paper.
func test_het_paneel_is_nooit_leeg() -> void:
	await _op(Vector2i(360, 660))
	var wacht := _shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader/Balklaag/Wacht") as UiWachtpaneel
	waar(not wacht.visible, "met tegels hoeft er niets te wachten")
	Hotel.naar_kamer("kas")
	waar(Games.start("weeg"), "het weegspel start")
	await _frames(3)
	if Ui.balk_kaart() == "":
		waar(wacht.visible, "het paneel zegt wie eraan komt")
		waar(wacht.tekst.text.contains("komt eraan"), "in woorden (%s)" % wacht.tekst.text)
		waar(wacht.beeld.visible and wacht.beeld.texture != null, "met het dier erbij")
		waar(Ui.paneel_rect().encloses(Rect2(wacht.position, wacht.size)), "binnen het paneel")
	Games.stop()
	await _frames(3)
	waar(not wacht.visible, "en erna staan de tegels er weer")
	await _af()

# ----------------------------------------------------------- draaien in een spel

## The phone is turned in the middle of a game: the game opens again on its own
## turn, laid out for the new frame, with the same question and the same answers.
func test_draaien_midden_in_een_spel() -> void:
	for geval in [["spiegel", 360, 740], ["wekker", 412, 915], ["hekjes", 360, 740], ["taart", 412, 915], ["film", 360, 780]]:
		var id: String = geval[0]
		var recht := Vector2i(geval[1], geval[2])
		await _op(recht)
		State.start_gekozen()
		waar(Games.start(id), "%s start" % id)
		await _wacht_kaart(id)
		var vraag := _vraag(id)
		for maat in [Vector2i(recht.y, recht.x), recht]:
			_vp.size = maat
			await _frames(8)
			gelijk(Games.actief(), id, "%s %s: het spel draait nog" % [id, str(maat)])
			await _wacht_kaart(id)
			gelijk(_vraag(id), vraag, "%s %s: dezelfde vraag met dezelfde antwoorden" % [id, str(maat)])
			if maat.y > maat.x or maat.x >= 900:
				waar(Ui.balk_kaart() != "", "%s %s: de kaart staat in het paneel of de kolom" % [id, str(maat)])
			var kader := World.kader_rect().size
			for spot_id in Hits.debug():
				var s := Hits.spot(spot_id)
				if s.door == id and s.kind in ["kaart", "keuzes", "eigen"]:
					var r: Rect2 = Hits.debug()[spot_id]["rect"]
					waar(r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= kader.x + 1.0 and r.end.y <= kader.y + 1.0,
						"%s %s: %s binnen het kader (%s in %s)" % [id, str(maat), spot_id, str(r), str(kader)])
			var strook: Dictionary = {}
			for spot_id in Hits.debug():
				if Hits.spot(spot_id).kind == "keuzes" and Hits.spot(spot_id).door == id:
					strook = Hits.debug()[spot_id]
			for spot_id in Hits.debug():
				if Hits.spot(spot_id).kind == "eigen" and not strook.is_empty():
					waar(not (Hits.debug()[spot_id]["rect"] as Rect2).intersects((strook["rect"] as Rect2).grow(-2.0)),
						"%s %s: het bord ligt niet over de antwoorden" % [id, str(maat)])
		State.set("_start_keuze", false)
		await _af()

func _wacht_kaart(id: String) -> void:
	var eind := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < eind and _vraag(id) == "":
		await _boom().process_frame
	await _frames(3)

## The words of the open question of game `id` and of its answers.
func _vraag(id: String) -> String:
	for spot_id in Hits.lijst():
		var s := Hits.spot(spot_id)
		if s.kind != "keuzes" or s.door != id or not is_instance_valid(s.knoop):
			continue
		var k := Hits.spot(s.kleef_aan)
		if k == null:
			continue
		var uit: Array[String] = [(k.knoop as UiSomkaart).som_tekst()]
		for keuze in (s.knoop as UiKeuzes)._keuzes:
			uit.append(str(keuze.get("id", "")))
		return " ".join(uit)
	return ""

## A long phone turned during a game with a long name: the name wrapped into a
## column that made the frame twice as high for one pass, and big theme and small
## theme then built the shell anew without end (found 2026-12-22, much older).
func test_draaien_op_een_lange_telefoon_blijft_niet_hangen() -> void:
	for id in ["hekjes", "taart", "knikkers"]:
		await _op(Vector2i(412, 915))
		waar(Games.start(id), "%s start" % id)
		await _frames(3)
		_vp.size = Vector2i(915, 412)
		await _frames(6)
		waar(World.kader_rect().size.y <= 412.0, "%s: het kader is nooit hoger dan het scherm" % id)
		_vp.size = Vector2i(412, 915)
		await _frames(6)
		waar(Ui.staand(), "%s: en weer staand" % id)
		await _af()

## The floor is built once, on the roof too (it is outdoors without a lawn).
func test_de_vloer_wordt_niet_elk_beeld_gebouwd() -> void:
	await _op(Vector2i(360, 660))
	for kamer in ["dakterras", "tuin", "dakterras", "receptie"]:
		Hotel.naar_kamer(kamer)
		await _frames(3)
		var vloer := _shell.get_node("Wereld/Kamer").find_child("Vloer", true, false)
		waar(vloer != null, "de vloer is er")
		if vloer == null:
			break
		vloer.queue_redraw()
		await _frames(2)
		var mesh = vloer.get("_mesh")
		for i in 5:
			vloer.queue_redraw()
			await _frames(1)
		waar(is_same(vloer.get("_mesh"), mesh), "%s: dezelfde vloer in elk beeld" % kamer)
	await _af()

## The one card on the glass is the right one: the running game's before the
## hotel's, an open question before a ticked one, the newest of equals.
func test_de_juiste_kaart_heeft_het_paneel() -> void:
	await _op(Vector2i(360, 660))
	var o := func(id: String, door: String) -> Dictionary:
		return {"id": id, "door": door, "goed": 5, "icoon": "🥄", "regel": "Hoeveel samen?"}
	var een := Ui.somkaart({"x": 60.0, "z": 40.0}, "2 + 3 =", o.call("k1", "test"))
	var twee := Ui.somkaart({"x": 60.0, "z": 40.0}, "1 + 4 =", o.call("k2", "test"))
	await _frames(2)
	gelijk(Ui.balk_kaart(), "k2", "van twee gelijke de nieuwste")
	twee.klaar()
	await _frames(2)
	gelijk(Ui.balk_kaart(), "k1", "een open vraag gaat voor een afgevinkte")
	een.weg()
	twee.weg()
	await _af()
