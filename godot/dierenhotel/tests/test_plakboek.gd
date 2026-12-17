extends Proef
## Het plakboek (2026-12-17, `hotel/plakboek.gd`, `ui/plakboekblad.gd`,
## `.fanout/specs/godot/plakboek.md`): a sticker per game for a COMPLETED turn
## (silver at 3, gold at 6), a sticker per guest at the end of the check-in,
## the field in the save and the old hotel that gets it filled, the sheet
## behind the ⭐ badge, its texts, its tap to a game's room, the rekenwacht,
## and the sheet's layout on the tablet and on a phone both ways.

const SPEL := "snoeppot"
const Snoep := preload("res://games/snoeppot/spel.gd")
const STROOK := "sp_som_keuzes"
## Tablet landscape, phone upright (pixel7), phone on its side.
const SCHERMEN := [Vector2i(1024, 768), Vector2i(412, 915), Vector2i(915, 412)]

var _h: Dictionary = {}
var _laag: Control = null
var _bewaard: Dictionary = {}
var _gekozen := false
var _rust := false

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

func _wacht(s: float) -> void:
	await _boom().create_timer(s).timeout

# ------------------------------------------------------------------ harnas

## The real shell in a SubViewport and a fresh hotel, motion reduced.
func _op(maat: Vector2i = SCHERMEN[0]) -> void:
	_bewaar()
	var vp := SubViewport.new()
	vp.size = maat
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_boom().root.add_child(vp)
	var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	vp.add_child(shell)
	await _frames(4)
	Rooms.herstel()
	State.nieuw_spel()
	Hotel.start()
	await _frames(4)
	_h = {"vp": vp, "shell": shell}

## A bare layer for a game turn (the shape of the games' own tests).
func _op_laag(kader := Vector2(1000, 648)) -> void:
	_bewaar()
	_laag = Control.new()
	_laag.size = kader
	_boom().root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _bewaar() -> void:
	_bewaard = State.s.duplicate(true)
	_gekozen = State.gestart()
	_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)

func _af() -> void:
	if not Games.actief().is_empty():
		Games.stop()
	Reken.voor_test()
	Econ.rekening_stop()
	Ui.blad_dicht()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	World.decor_wis_eigenaar(Reken.EIGENAAR)
	if _h.has("vp"):
		(_h["vp"] as SubViewport).queue_free()
		await _frames(2)
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Ui.registreer_lagen(null, null, null)
	Ui.registreer_wortels([])
	Ui.vergeet_scherm()
	Ui.zet_rust_modus(_rust)
	World.sfeer_voor_test()
	if not _bewaard.is_empty():
		State.s = _bewaard
		State.set("_start_keuze", _gekozen)
	World.naar("receptie")
	Games.hersteek()
	_h = {}

## `n` guests from the pool, each in a real bed; the band as asked.
func _wereld(n: int, band: int, dag := 2) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	State.s["dag"] = dag
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		g["behoefte"] = "eten"
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)
	World.zet_dag(dag)
	State.vloer = State.BAND_MIN
	gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _druk(naam: String) -> bool:
	var strook := _knoop(STROOK)
	var k := strook.get_node_or_null("Rij/" + naam) if strook != null else null
	if k == null:
		fout("%s staat niet op de strook" % naam)
		return false
	(k as BaseButton).pressed.emit()
	return true

func _fout_knop(goed: int) -> String:
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return ""
	for k in rij.get_children():
		if str(k.name) != "Kn%d" % goed:
			return str(k.name)
	return ""

func _goed() -> int:
	var spel = Games._knoop if Games.actief() == SPEL else null
	return int(spel.beurt()["goed"]) if spel != null else -1

## Every sticker tile of the open album, by node name.
func _tegels() -> Dictionary:
	var uit := {}
	var blad := Ui.huidig_blad()
	if blad != null:
		_zoek_tegels(blad.inhoud(), uit)
	return uit

func _zoek_tegels(k: Node, uit: Dictionary) -> void:
	for kind in k.get_children():
		if kind is UiPlakboekBlad.Tegel:
			uit[str(kind.name)] = kind
		else:
			_zoek_tegels(kind, uit)

func _zin_ok(zin: String) -> bool:
	return zin.strip_edges().split(" ", false).size() <= 8 and zin.length() <= 40

## A played hotel: five games, three of them with grades, two guests.
func _zet_plakboek() -> void:
	State.s["plakboek"] = {"spel": {"snoeppot": 1, "sleutels": 3, "bouwplan": 6,
		"koekjes": 2, "bedden": 2}, "gast": {"Boef": "hond", "Muis": "poes"},
		"nieuw": ["spel:bouwplan", "gast:Muis"]}

# ------------------------------------------------------------------ opslag

## A hotel from before the album: every game in `gespeeld` is one turn, every
## guest in the hotel a sticker, the beds game once — all of it new; a second
## read changes nothing.  A hotel that writes `null` keeps it byte for byte,
## and a field of a strange shape is cleaned or filled.
func test_een_oud_hotel_krijgt_zijn_plakboek() -> void:
	State.nieuw_spel()
	var s := State.s.duplicate(true)
	var pool := State.gasten_pool()
	s["gasten"] = [pool[0], pool[1]]
	s["gespeeld"] = {"snoeppot": 3, "zwembad": 2}
	s["gezien"] = {"ster_koekjes": 4}
	s.erase("plakboek")
	var uit := State.ontleed(JSON.stringify({"v": 1, "s": s}))
	waar(not uit.is_empty(), "het oude hotel wordt gelezen")
	var p: Dictionary = uit.get("plakboek", {})
	gelijk(p.get("spel", {}), {"snoeppot": 1, "zwembad": 1, "koekjes": 1, "bedden": 1},
		"elk gespeeld spel één beurt, het beddenspel één keer")
	gelijk(p.get("gast", {}), {"Boef": "hond", "Muis": "poes"}, "de gasten in het hotel")
	gelijk((p.get("nieuw", []) as Array).size(), 6, "alles is nieuw: %s" % str(p.get("nieuw", [])))
	waar((p.get("nieuw", []) as Array).has("gast:Muis"), "ook Muis")
	gelijk(JSON.stringify(State.ontleed(JSON.stringify({"v": 1, "s": uit}))), JSON.stringify(uit),
		"nog een keer lezen verandert niets")
	# a hotel without any sticker yet keeps its null, byte for byte
	State.nieuw_spel()
	var nieuw := State.s.duplicate(true)
	gelijk(JSON.stringify(State.ontleed(JSON.stringify({"v": 1, "s": nieuw}))), JSON.stringify(nieuw),
		"een nieuw hotel blijft byte voor byte")
	# an old hotel without games or guests opens an empty album
	nieuw.erase("plakboek")
	gelijk(State.ontleed(JSON.stringify({"v": 1, "s": nieuw}))["plakboek"], Plakboek.leeg(),
		"een leeg oud hotel heeft een leeg plakboek")
	# hand-edited: floats, a zero, a key of nobody, a wrong type
	nieuw["plakboek"] = {"spel": {"wip": 2.0, "film": 0, "kegels": "x"}, "gast": {"Pip": "hond"},
		"nieuw": ["spel:wip", "spel:film", "gast:Pip", "gast:Pip", "gast:Nemo", 3]}
	gelijk(JSON.stringify(State.ontleed(JSON.stringify({"v": 1, "s": nieuw}))["plakboek"]),
		JSON.stringify({"spel": {"wip": 2}, "gast": {"Pip": "hond"}, "nieuw": ["spel:wip", "gast:Pip"]}),
		"schoongemaakt")
	nieuw["plakboek"] = "kapot"
	waar(not State.ontleed(JSON.stringify({"v": 1, "s": nieuw})).is_empty(),
		"een kapot plakboek kost nooit het hotel")

## 1 completed turn = the sticker, 3 = silver, 6 = gold; only those three
## turns are news, and the key is in `nieuw` once.
func test_rangen_bij_een_drie_en_zes() -> void:
	var s := {}
	var omhoog: Array = []
	var graden: Array = []
	for i in 7:
		var r := Plakboek.spel_klaar(s, SPEL)
		omhoog.append(bool(r["omhoog"]))
		graden.append(int(r["graad"]))
	gelijk(graden, [1, 1, 2, 2, 2, 3, 3], "de rangen per beurt")
	gelijk(omhoog, [true, false, true, false, false, true, false], "nieuws bij 1, 3 en 6")
	gelijk(Plakboek.nieuw(s), ["spel:" + SPEL], "één keer in nieuw")
	gelijk(Plakboek.beurten(s, SPEL), 7, "zeven beurten")
	gelijk(Plakboek.graad(0), 0, "nul beurten: nog geen sticker")
	gelijk(Plakboek.spel_klaar(s, "paskamer"), {}, "de paskamer rekent niet: geen sticker")
	gelijk(Plakboek.spel_klaar(s, "_voorbeeld"), {}, "het voorbeeld is geen spel")
	gelijk(Plakboek.spel_klaar(s, "bestaat-niet"), {}, "wat er niet is ook niet")
	waar(not Plakboek.spellen().has("paskamer") and not Plakboek.spellen().has("_voorbeeld"),
		"de paskamer en het voorbeeld staan niet in het boek")
	for id in Games.lijst():
		var def := Games.definitie(id)
		if not bool(def.get("stub", false)) and not bool(def.get("vrij", false)):
			waar(Plakboek.spellen().has(id), "%s heeft een sticker" % id)
	# counting: games + guests met
	Plakboek.gast_klaar(s, {"id": "boef", "naam": "Boef", "kind": "hond"})
	gelijk(Plakboek.gast_klaar(s, {"id": "boef", "naam": "Boef", "kind": "hond"}), {}, "één keer per naam")
	gelijk(Plakboek.verdiend(s), 2, "een spel en een gast")
	gelijk(Plakboek.totaal(s), Plakboek.spellen().size() + 1, "alle spellen en de gasten die er waren")
	gelijk(Plakboek.punten(s), 4, "goud telt drie, de gast één")
	Plakboek.nieuw_weg(s)
	gelijk(Plakboek.nieuw(s), [], "gezien")

# ------------------------------------------------------------- een beurt af

## Opening a game and leaving, or a miss, adds nothing (R2); the right answer
## that completes the turn adds one turn, puts the sticker in `nieuw`, sounds,
## and toasts "✨ Nieuwe sticker!" a moment later.  A second turn the same day
## counts too, without a second toast.
func test_een_beurt_telt_alleen_als_hij_af_is() -> void:
	_op_laag()
	_wereld(4, 4)
	gelijk(Plakboek.beurten(State.s, SPEL), 0, "nog nooit gespeeld")
	waar(Games.start(SPEL), "het spel start")
	gelijk(Plakboek.beurten(State.s, SPEL), 0, "openen telt niet")
	var goed := _goed()
	var hoor := Snd.luister(func() -> void: _druk(_fout_knop(goed)))
	gelijk(Plakboek.beurten(State.s, SPEL), 0, "een misser telt niet")
	gelijk(Plakboek.nieuw(State.s), [], "en is geen nieuws")
	waar(not hoor.has("sticker"), "geen stickergeluid na een misser (%s)" % str(hoor))
	Games.stop()                                   # ⬅ Terug
	gelijk(Plakboek.beurten(State.s, SPEL), 0, "weggaan telt niet")
	await _wacht(Ui.MIS_PAUZE + 0.2)
	waar(Games.start(SPEL), "terug naar het spel")
	gelijk(_goed(), goed, "dezelfde vraag")
	hoor = Snd.luister(func() -> void: _druk("Kn%d" % goed))
	gelijk(Plakboek.beurten(State.s, SPEL), 1, "goed: de beurt is af")
	gelijk(Plakboek.nieuw(State.s), ["spel:" + SPEL], "en de sticker is nieuw")
	waar(hoor.has("sticker"), "hoorbaar (%s)" % str(hoor))
	await _wacht(Plakboek.TOAST_WACHT + 0.25)
	var t := _laag.get_node_or_null("Toast")
	waar(t != null and Proef._wat_er_staat(t as Control).contains(UiTekst.PLAKBOEK_NIEUW),
		"de toast zegt het (%s)" % (Proef._wat_er_staat(t as Control) if t != null else "geen"))
	await _wacht(Snoep.TAG_S + Snoep.HAP_S * Snoep.HAPPEN + Snoep.AF_S + 0.5)
	gelijk(Games.actief(), "", "het spel sluit zichzelf")
	waar(Games.start(SPEL), "een tweede beurt")
	var hoor2 := Snd.luister(func() -> void: _druk("Kn%d" % _goed()))
	gelijk(Plakboek.beurten(State.s, SPEL), 2, "telt ook")
	waar(not hoor2.has("sticker"), "maar is geen nieuwe sticker (%s)" % str(hoor2))
	await _af()

## The sticker's toast never pushes away a toast that stands there: a game
## that toasts in the same frame keeps its toast; the sticker's comes after.
func test_de_stickertoast_wacht_op_zijn_beurt() -> void:
	_op_laag()
	Plakboek.toast_straks()
	Ui.toast("Precies! 🎉", "happy")
	await _wacht(Plakboek.TOAST_WACHT + 0.2)
	var t := _laag.get_node_or_null("Toast")
	gelijk(Proef._wat_er_staat(t as Control) if t != null else "", "Precies! 🎉", "de toast van het spel blijft")
	await _wacht(Ui.TOAST_MS / 1000.0)
	var nu := ""
	for k in _laag.get_children():
		if k is PanelContainer and not k.is_queued_for_deletion():
			nu = Proef._wat_er_staat(k as Control)
	gelijk(nu, UiTekst.PLAKBOEK_NIEUW, "daarna die van de sticker")
	await _af()

# ------------------------------------------------------------- de check-in

## The guest's sticker comes at the END of the check-in — not at the bell,
## not at the room — and the beds game counts a turn there too.
func test_de_gast_komt_in_het_boek_als_hij_een_bed_heeft() -> void:
	var bewaard := State.s.duplicate(true)
	alleen_spellen([])                   # no beds game: the beds question at the desk itself
	Rooms.herstel()
	State.nieuw_spel()
	State.start_gekozen()
	State.s["taken"] = []
	groep3()
	var pool := State.gasten_pool()
	var boef: Dictionary = pool[0]
	boef["kamer"] = "kamer1"
	boef["bed"] = "bed1"
	State.s["gasten"] = [boef]
	var muis: Dictionary = pool[1]
	State.s["nieuweGast"] = muis
	Hotel.init_checkin(muis)
	var v: Dictionary = State.s["checkin"]
	gelijk(Plakboek.gasten(State.s), {}, "aan de balie: nog geen sticker")
	v["invoer"] = str(v["nieuw"])
	Hotel.antwoord1()
	Hotel.antwoord2(Sommen.vergelijk(int(v["dagen"]), int(v["nieuw"]), int(v["voorraad"])))
	gelijk(int(v["stap"]), 3, "de twee vragen goed")
	waar(Hotel.kies_kamer("kamer2"), "kamer 2 gekozen")
	gelijk(Plakboek.gasten(State.s), {}, "een kamer gekozen: nog geen sticker")
	Hotel.antwoord_bed(int(v["slapers"]) + 5)
	gelijk(Plakboek.gasten(State.s), {}, "een misser bij de bedden: nog geen sticker")
	Hotel.antwoord_bed(int(v["slapers"]) + 1)
	gelijk(State.s["checkin"], null, "de check-in is klaar")
	gelijk(Plakboek.gasten(State.s), {"Muis": "poes"}, "nu wel: Muis de poes")
	waar(Plakboek.nieuw(State.s).has("gast:Muis"), "en ze is nieuw")
	gelijk(Plakboek.beurten(State.s, "bedden"), 0, "zonder beddenspel geen beddensticker")
	herstel_spellen()
	# the beds game: its sticker at the end of every check-in
	State.s = State.standaard()
	Plakboek.ingecheckt({"id": "pip", "naam": "Pip", "kind": "hond"})
	gelijk(Plakboek.beurten(State.s, "bedden"), 1, "het beddenspel telt een beurt")
	gelijk(Plakboek.gasten(State.s), {"Pip": "hond"}, "en Pip is erbij")
	State.s = bewaard
	Rooms.herstel()
	Hotel.herstel_inrichting()

# ---------------------------------------------------------------- het blad

## Every game with a sticker exactly once, under its own room, in the order of
## the rooms; locked games a "?" without a name; the guests last; the count
## line right; and every text within the rules and the fonts.
func test_het_blad_toont_elk_spel_een_keer() -> void:
	await _op()
	_zet_plakboek()
	var chroom: UiHud = _h["shell"].chroom
	waar(chroom.ster_badge is Button, "de ster is een knop")
	gelijk(chroom.ster_badge.text, "⭐ %d" % int(State.s["sterren"]), "en zegt nog steeds het aantal sterren")
	chroom.ster_badge.pressed.emit()
	await _frames(3)
	var blad := Ui.huidig_blad()
	waar(blad != null and blad.has_meta("plakboek"), "het plakboek staat open")
	if blad == null:
		await _af()
		return
	var tegels := _tegels()
	for id in Plakboek.spellen():
		var t: UiPlakboekBlad.Tegel = tegels.get("sticker_" + id)
		waar(t != null, "%s heeft een sticker" % id)
		if t == null:
			continue
		gelijk(str(t.get_parent().get_parent().name), "Raster_" + Plakboek.kamer(id), "%s staat bij zijn kamer" % id)
		var graad := Plakboek.graad(Plakboek.beurten(State.s, id))
		gelijk(t.graad, graad, "%s: de rang" % id)
		var icoon := (t.get_node("Icoon") as Label).text
		var naam := t.get_node("Naam") as Label
		if not Games.ontgrendeld(id) and graad == 0:
			gelijk(icoon, "?", "%s: nog dicht, een vraagteken" % id)
			waar(not naam.visible, "%s: en geen naam" % id)
			waar(not t.ga, "%s: een dichte tikt nergens heen" % id)
		else:
			gelijk(icoon, Plakboek.icoon(id), "%s: zijn eigen pictogram" % id)
			gelijk(naam.text, Plakboek.kort(id), "%s: zijn naam" % id)
			waar(naam.text.length() <= 14, "%s: een korte naam (%s)" % [id, naam.text])
			gelijk(t.ga, graad == 0, "%s: alleen een lege tikt naar zijn kamer" % id)
	var spel_tegels := 0
	for k in tegels.keys():
		if str(k).begins_with("sticker_"):
			spel_tegels += 1
	gelijk(spel_tegels, Plakboek.spellen().size(), "elk spel precies één keer")
	waar(not tegels.has("sticker_paskamer") and not tegels.has("sticker__voorbeeld"), "geen paskamer, geen voorbeeld")
	waar(tegels.has("gast_Boef") and tegels.has("gast_Muis"), "de gasten")
	waar(not tegels.has("gast_Wolkje"), "wie er nog niet was staat er niet")
	gelijk((tegels["gast_Muis"].get_node("Icoon") as Label).text, Hotel.DIER_ICOON["poes"], "Muis is een poes")
	# the sections, in the order of the rooms, the guests last
	var koppen: Array[String] = []
	for c in blad.inhoud().get_children():
		if str(c.name).begins_with("Kop_"):
			koppen.append(str(c.name).substr(4))
	var verwacht: Array[String] = []
	for k in Rooms.lijst():
		for id in Plakboek.spellen():
			if Plakboek.kamer(id) == k:
				verwacht.append(k)
				break
	verwacht.append("gasten")
	gelijk(koppen, verwacht, "een stuk per kamer met spellen, de gasten achteraan")
	var receptie := blad.inhoud().get_node("Kop_receptie") as Label
	var r := Rooms.get_kamer("receptie")
	gelijk(receptie.text, "%s %s" % [r.icoon, r.naam], "de kamer met haar eigen pictogram en naam")
	# the count line: games with a turn + guests, of all games + guests
	var telling := blad.inhoud().get_node("Kopregel/Telling") as Label
	gelijk(telling.text, UiTekst.plakboek_telling(7, Plakboek.spellen().size() + 2), "de telling")
	# texts: ≤ 8 words, ≤ 40 characters, every glyph in the fonts
	var zinnen: Array[String] = [UiTekst.PLAKBOEK_TITEL, UiTekst.PLAKBOEK_NIEUW,
		UiTekst.PLAKBOEK_GASTEN, UiTekst.PLAKBOEK_SLUIT, UiTekst.plakboek_telling(999, 999), telling.text]
	for c in blad.inhoud().get_children():
		if c is Label:
			zinnen.append((c as Label).text)
	for t in tegels.values():
		zinnen.append((t.get_node("Icoon") as Label).text)
		zinnen.append((t.get_node("Naam") as Label).text)
	for zin in zinnen:
		waar(_zin_ok(zin), "kort genoeg: %s" % zin)
		gelijk(str(Ui.mist_tekens(zin)), "[]", "elk teken in het font: %s" % zin)
	var sluit := blad.inhoud().get_node("Kopregel/Ksluit") as Button
	waar(sluit.text.begins_with("✖ ") and sluit.text.length() > 2, "sluiten: pictogram en woord")
	# nothing new any more, and saved
	gelijk(Plakboek.nieuw(State.s), [], "het nieuws is gezien")
	sluit.pressed.emit()
	await _frames(2)
	waar(not Ui.blad_open_nu(), "✖ Sluiten sluit het")
	await _af()

## While a sum is on screen the album is a book, not a way out: no sticker is a
## link, so nothing leaves the room, ends the game or closes the card (blind
## check 2026-12-17).  The moment the sum is gone the stickers are links again.
func test_tijdens_een_som_is_het_boek_geen_uitweg() -> void:
	await _op()
	_zet_plakboek()
	var kaart := Ui.somkaart({"x": 20.0, "z": 20.0}, "3 + 2 =", {
		"id": "pb_som", "regel": "Hondje telt 3 + 2", "goed": 5, "door": "test",
		"kamer": World.kamer_nu()})
	Hits.plaats()
	waar(Ui.som_in_beeld(), "er staat een som in beeld")
	waar(not UiPlakboekBlad.mag_weg(), "dan is het boek geen kaart van het hotel")
	var chroom: UiHud = _h["shell"].chroom
	var kamer_voor := World.kamer_nu()
	chroom.ster_badge.pressed.emit()
	await _frames(3)
	waar(Ui.blad_open_nu(), "het boek gaat wel open")
	for t in _tegels().values():
		waar(not t.ga, "%s: geen sticker is een uitweg tijdens een som" % str(t.name))
	gelijk(World.kamer_nu(), kamer_voor, "de kamer blijft")
	waar(Hits.spot("pb_som") != null, "en de som staat er nog")
	Ui.blad_dicht()
	kaart.weg()
	Hits.plaats()
	await _frames(2)
	waar(UiPlakboekBlad.mag_weg(), "zonder som is het boek weer een kaart")
	await _af()

## A sticker still to earn takes the child to its game's room — a free tap,
## counted as play by the rekenwacht; an earned one does nothing.
func test_een_lege_sticker_brengt_je_naar_zijn_kamer() -> void:
	await _op()
	_zet_plakboek()
	var chroom: UiHud = _h["shell"].chroom
	var spel_voor := int(Reken.totaal()["spel"])
	chroom.ster_badge.pressed.emit()
	await _frames(3)
	gelijk(int(Reken.totaal()["spel"]), spel_voor + 1, "de ster telt als een vrije tik")
	var tegels := _tegels()
	var doel: UiPlakboekBlad.Tegel = null
	for t in tegels.values():
		if t.ga and Plakboek.kamer(str(t.sleutel).substr(5)) != World.kamer_nu():
			doel = t
			break
	waar(doel != null, "er is een lege sticker in een andere kamer")
	var verdiend: UiPlakboekBlad.Tegel = tegels.get("sticker_bouwplan")
	waar(verdiend != null and not verdiend.ga and verdiend.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"een verdiende sticker neemt geen tik")
	if doel == null:
		await _af()
		return
	gelijk(doel.mouse_filter, Control.MOUSE_FILTER_PASS, "een lege sticker neemt een vinger, en laat hem door naar de scroll")
	var kamer := Plakboek.kamer(str(doel.sleutel).substr(5))
	var doel_naam := str(doel.name)
	doel.pressed.emit()
	await _frames(2)
	waar(not Ui.blad_open_nu(), "het boek gaat dicht")
	gelijk(World.kamer_nu(), kamer, "naar de kamer van %s" % doel_naam)
	gelijk(int(Reken.totaal()["spel"]), spel_voor + 2, "en ook dat is een vrije tik")
	await _af()

## During a rekenmoment the ⭐ badge is refused like the 💌 badge, and a
## sticker on an album that is open anyway goes nowhere.
func test_een_rekenmoment_weigert_het_boek() -> void:
	await _op()
	_zet_plakboek()
	for _i in Reken.BUDGET_MAX:
		Reken.tik("spel", "proef")
	await _frames(2)
	var chroom: UiHud = _h["shell"].chroom
	var geweigerd := int(Reken.totaal()["geweigerd"])
	chroom.brief_badge.pressed.emit()
	await _frames(2)
	waar(not Ui.blad_open_nu(), "de brievenmuur gaat niet open")
	gelijk(int(Reken.totaal()["geweigerd"]), geweigerd + 1, "geweigerd")
	chroom.ster_badge.pressed.emit()
	await _frames(2)
	waar(not Ui.blad_open_nu(), "het plakboek ook niet")
	gelijk(int(Reken.totaal()["geweigerd"]), geweigerd + 2, "net zo geweigerd")
	UiPlakboekBlad.open()
	await _frames(2)
	var kamer := World.kamer_nu()
	for t in _tegels().values():
		if t.ga:
			t.pressed.emit()
			break
	await _frames(2)
	gelijk(World.kamer_nu(), kamer, "een lege sticker brengt je nergens heen")
	gelijk(int(Reken.totaal()["geweigerd"]), geweigerd + 3, "ook geweigerd")
	await _af()

## The new stickers pop in when the world is `levendig` (and are there at
## once when it is not), with a soft plop each; then nothing is new.
func test_de_nieuwe_stickers_ploppen_erin() -> void:
	await _op()
	_zet_plakboek()
	UiPlakboekBlad.open()
	await _frames(2)
	for t in _tegels().values():
		gelijk(t.scale, Vector2.ONE, "zonder levendig staat %s er meteen" % t.name)
	Ui.blad_dicht()
	_zet_plakboek()
	World.sfeer.aan = true
	Ui.zet_rust_modus(false)
	waar(World.levendig(), "levendig aan")
	var hoor := Snd.luister(func() -> void: UiPlakboekBlad.open())
	await _frames(2)
	var tegels := _tegels()
	waar(tegels["sticker_bouwplan"].scale.x < 0.01, "de nieuwe gouden wacht op zijn plop")
	waar(tegels["gast_Muis"].scale.x < 0.01, "Muis ook")
	gelijk(tegels["sticker_sleutels"].scale, Vector2.ONE, "een oude staat er al")
	waar(hoor.has("zwiep"), "het blad schuift open (%s)" % str(hoor))
	var was_wakker: bool = Snd._wakker
	var was_uit: bool = Snd._uit
	Snd._wakker = true
	Snd._uit = false
	var plops: Array[String] = []
	var luister := func(naam: String) -> void:
		if naam.begins_with("plop"):
			plops.append(naam)
	Snd.gespeeld.connect(luister)
	await _wacht(1.0)
	Snd.gespeeld.disconnect(luister)
	Snd._wakker = was_wakker
	Snd._uit = was_uit
	gelijk(tegels["sticker_bouwplan"].scale, Vector2.ONE, "gepopt")
	gelijk(tegels["gast_Muis"].scale, Vector2.ONE, "gepopt")
	gelijk(plops.size(), 2, "twee zachte plops (%s)" % str(plops))
	gelijk(Plakboek.nieuw(State.s), [], "en niets is meer nieuw")
	await _af()

## The ⭐ badge learns a new sticker from `Hotel.hud()`: with `levendig` the
## pictogram flies to it; another hotel just takes its number.
func test_de_sticker_vliegt_naar_de_ster() -> void:
	await _op()
	World.sfeer.aan = true
	Ui.zet_rust_modus(false)
	var chroom: UiHud = _h["shell"].chroom
	Plakboek.beurt_klaar("koekjes")
	await _wacht(UiHud.STICKER_NA_S + 0.1)
	var vlieg := chroom.ster_badge.get_node_or_null("Vlieg") as Label
	waar(vlieg != null, "er vliegt iets naar de ster")
	if vlieg != null:
		gelijk(vlieg.text, Plakboek.icoon("koekjes"), "het pictogram van het spel")
	await _wacht(UiHud.VLIEG_S + 0.2)
	waar(chroom.ster_badge.get_node_or_null("Vlieg") == null, "en het is geland")
	# another hotel with more stickers: no flight
	var ander := State.standaard()
	ander["plakboek"] = {"spel": {"wip": 6}, "gast": {}, "nieuw": ["spel:wip"]}
	State.s = ander
	Hotel.hud()
	await _wacht(UiHud.STICKER_NA_S + 0.1)
	waar(chroom.ster_badge.get_node_or_null("Vlieg") == null, "een ander hotel vliegt niet")
	await _af()

# -------------------------------------------------------------- de schermen

## On the tablet, a phone upright and a phone on its side: the sheet inside
## the screen, the close button in view without scrolling, every tile the
## same size and inside the sheet, nothing on top of anything, and every name
## on at most two lines with no word cut.
func test_het_blad_past_op_drie_schermen() -> void:
	for maat in SCHERMEN:
		await _op(maat)
		_zet_plakboek()
		UiPlakboekBlad.open()
		await _frames(4)
		var blad := Ui.huidig_blad()
		waar(blad != null, "%s: het boek staat open" % str(maat))
		if blad == null:
			await _af()
			continue
		var scherm := Rect2(Vector2.ZERO, Vector2(maat))
		var paneel := (blad.get_node("Midden/Blad") as Control).get_global_rect()
		var rol := (blad.get_node("Midden/Blad/Rol") as Control).get_global_rect()
		var kolom := blad.inhoud().get_global_rect()
		waar(scherm.encloses(paneel), "%s: het blad in het scherm (%s)" % [str(maat), str(paneel)])
		waar(rol.size.y >= 120.0, "%s: ruimte om te bladeren (%s)" % [str(maat), str(rol)])
		var sluit := (blad.inhoud().get_node("Kopregel/Ksluit") as Control).get_global_rect()
		waar(rol.encloses(sluit), "%s: ✖ Sluiten zonder scrollen in beeld (%s in %s)"
			% [str(maat), str(sluit), str(rol)])
		waar(sluit.size.x >= 48.0 and sluit.size.y >= 48.0, "%s: een heel tikdoel" % str(maat))
		# the column: one child under the other, nothing beside the sheet
		var vorige := -1.0
		for c in blad.inhoud().get_children():
			var cc := c as Control
			if cc == null or not cc.visible:
				continue
			var rc := cc.get_global_rect()
			waar(rc.position.y >= vorige - 0.5, "%s: %s staat onder het vorige" % [str(maat), cc.name])
			vorige = rc.end.y
			waar(rc.position.x >= kolom.position.x - 0.5 and rc.end.x <= kolom.end.x + 0.5,
				"%s: %s binnen het blad (%s, %s)" % [str(maat), cc.name, str(rc), str(kolom)])
		var maat_tegel := Vector2.ZERO
		var rects: Array[Rect2] = []
		var tegels := _tegels()
		for t in tegels.values():
			var rt: Rect2 = t.get_global_rect()
			if maat_tegel == Vector2.ZERO:
				maat_tegel = rt.size
			gelijk(rt.size, maat_tegel, "%s: %s even groot als de rest" % [str(maat), t.name])
			waar(rt.position.x >= kolom.position.x - 0.5 and rt.end.x <= minf(kolom.end.x, rol.end.x) + 0.5,
				"%s: %s binnen het blad (%s)" % [str(maat), t.name, str(rt)])
			for ander in rects:
				waar(not ander.grow(-0.5).intersects(rt.grow(-0.5)), "%s: %s ligt op niets (%s)"
					% [str(maat), t.name, str(rt)])
			rects.append(rt)
			var naam := t.get_node("Naam") as Label
			if naam.visible:
				waar(naam.get_line_count() <= 2, "%s: %s op hooguit twee regels" % [str(maat), naam.text])
				var f := naam.get_theme_font("font")
				var m := naam.get_theme_font_size("font_size")
				waar(m >= UiThema.VLOER, "%s: %s niet kleiner dan de vloer" % [str(maat), naam.text])
				for woord in naam.text.split(" ", false):
					waar(f.get_string_size(woord, HORIZONTAL_ALIGNMENT_LEFT, -1, m).x <= rt.size.x,
						"%s: %s past heel (%s)" % [str(maat), woord, naam.text])
		waar(maat_tegel.x >= 76.0 and maat_tegel.y >= 76.0, "%s: grote stickers (%s)" % [str(maat), str(maat_tegel)])
		await _af()
