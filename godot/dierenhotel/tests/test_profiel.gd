extends Proef
## Van wie is dit hotel?  (2026-12-27, `hotel/eigenaar.gd`, `ui/profielkeuze.gd`;
## the idea of Baab's and Leesspel's profiles.)  A hotel can have an animal and a
## name, so a child knows its own hotel on the start sheet.
##
## Proven here: the name is cleaned; a save without the field, or with nonsense
## in it, loads with none; the choice lands in the right hotel's file and leaves
## the others alone; it rides along in `💾 Bewaar` / `📂 Open`; the tile shows
## it; the sheet `🐾 Dier en naam` works and fits on four screens; and nothing in
## the game reads the field.

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]
const BLAD := "Bladlaag/Blad/Midden/Blad/Rol/Kolom/"

var _vp: SubViewport = null
var _shell: Node = null
var _bewaard: Dictionary = {}
var _gekozen := false
var _hotel_terug := 1
var _bestanden: Dictionary = {}
var _scherm_terug = null
var _rust_terug := false
var _thema_terug := Vector2i(18, 0)
var _wakker_terug := false

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

func _onthoud() -> void:
	UiIntro.duur_standaard = 600.0
	_bewaard = State.s.duplicate(true)
	_gekozen = State.gestart()
	_hotel_terug = State.hotel
	_bestanden.clear()
	for pad in _alle_paden():
		if FileAccess.file_exists(pad):
			_bestanden[pad] = FileAccess.get_file_as_string(pad)
	_scherm_terug = Ui.get("_scherm")
	_rust_terug = Ui.rust_modus()
	_thema_terug = Vector2i(Ui.basis_maat(), 1 if bool(Ui.get("_ruim")) else 0)
	_wakker_terug = Snd.ontgrendeld()
	_wis()

func _alle_paden() -> Array[String]:
	var uit: Array[String] = [State.PAD_KEUZE]
	for n in range(1, State.HOTELS + 1):
		uit.append(State.pad_van(n))
	return uit

func _wis() -> void:
	var d := DirAccess.open("user://")
	if d != null:
		for pad in _alle_paden():
			d.remove(pad.get_file())
	State.hotel = 1

func _af() -> void:
	await _weg()
	if Hits.voorrang_van() == UiIntro.EIGENAAR:
		Hits.voorrang("")
	UiIntro.duur_standaard = UiIntro.DUUR
	Ui.zet_rust_modus(_rust_terug)
	Snd.set("_wakker", _wakker_terug)
	for p in Snd.get("_spelers"):
		(p as AudioStreamPlayer).stop()
		(p as AudioStreamPlayer).stream = null
	Snd._sfeer_stop()
	Ui.set("_scherm", _scherm_terug)
	if Ui.basis_maat() != _thema_terug.x or bool(Ui.get("_ruim")) != (_thema_terug.y == 1):
		Ui._bouw_thema(_thema_terug.x, _thema_terug.y == 1)
	_wis()
	for pad in _bestanden.keys():
		var f := FileAccess.open(pad, FileAccess.WRITE)
		if f != null:
			f.store_string(_bestanden[pad])
			f.close()
	State.s = _bewaard
	State.set("_start_keuze", _gekozen)
	State.hotel = _hotel_terug

func _hotel(n: int, dag: int, sterren: int, gasten: int) -> void:
	var voor := State.hotel
	State.nieuw_spel()
	State.s["dag"] = dag
	State.s["sterren"] = sterren
	var pool := State.gasten_pool()
	for i in gasten:
		var g: Dictionary = pool[i]
		g["kamer"] = "kamer1"
		g["waar"] = "kamer1"
		g["behoefte"] = "eten"
		(State.s["gasten"] as Array).append(g)
	State.hotel = n
	State.start_gekozen()
	State.hotel = voor
	State.nieuw_spel()

func _tekst(n: int) -> String:
	var pad := State.pad_van(n)
	return FileAccess.get_file_as_string(pad) if FileAccess.file_exists(pad) else ""

func _start(maat: Vector2i) -> void:
	_vp = SubViewport.new()
	_vp.size = maat
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_boom().root.add_child(_vp)
	_shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_vp.add_child(_shell)
	await _frames(5)

func _weg() -> void:
	Hits.wis_alles()
	Ui.blad_dicht()
	if _vp != null:
		_vp.queue_free()
		_vp = null
		_shell = null
		await _frames(2)
	Ui.registreer_lagen(null, null, null)
	Ui.registreer_wortels([])

func _titel() -> String:
	var l := _shell.get_node_or_null(BLAD + "Titel") as Label
	return l.text if l != null else ""

func _knop(pad: String) -> Button:
	return _shell.get_node_or_null(BLAD + pad) as Button

func _druk(pad: String) -> bool:
	var k := _knop(pad)
	if k == null:
		fout("geen knop %s op het blad (titel %s)" % [pad, _titel()])
		return false
	k.pressed.emit()
	await _frames(3)
	return true

# ------------------------------------------------------------------ de naam

func test_een_naam_wordt_schoongemaakt() -> void:
	gelijk(Eigenaar.schoon("  Sara  "), "Sara", "spaties eromheen weg")
	gelijk(Eigenaar.schoon("Anne   Fleur"), "Anne Fleur", "een spatie ertussen blijft er een")
	gelijk(Eigenaar.schoon("Maximiliaan de Grote"), "Maximiliaan", "hoogstens twaalf tekens, zonder losse spatie")
	gelijk(Eigenaar.schoon("Zoë\n\tKim"), "ZoëKim", "geen regels of tabs")
	gelijk(Eigenaar.schoon("سارة"), "", "tekens die het lettertype niet heeft vallen weg")
	gelijk(Eigenaar.schoon(""), "", "leeg blijft leeg")
	gelijk(Ui.mist_tekens(Eigenaar.schoon("Yacïnthe-9")), [] as Array[String], "wat overblijft kan getoond worden")
	for d in Eigenaar.DIEREN:
		gelijk(Ui.mist_tekens(d), [] as Array[String], "het lettertype heeft %s" % d)
	for zin in [UiTekst.PROFIEL, UiTekst.PROFIEL_TITEL, UiTekst.PROFIEL_KLAAR, UiTekst.PROFIEL_VRAAG,
			UiTekst.PROFIEL_NAAM % UiTekst.PROFIEL_GEEN_NAAM]:
		gelijk(Ui.mist_tekens(zin), [] as Array[String], "het lettertype heeft alles van: %s" % zin)
		waar(zin.split(" ").size() <= 8 and zin.length() <= 40, "kort genoeg: %s" % zin)

# ------------------------------------------------------------------ de opslag

func test_een_hotel_zonder_eigenaar_laadt_zonder() -> void:
	gelijk(str(State.standaard()["eigenaar"]), str({"naam": "", "dier": ""}), "een nieuw hotel is van niemand")
	var oud := State.standaard()
	oud.erase("eigenaar")
	var terug := State.ontleed(JSON.stringify({"v": State.VERSIE, "s": oud}))
	waar(not terug.is_empty(), "een hotel van voor de profielen laadt")
	gelijk(str(terug.get("eigenaar")), str({"naam": "", "dier": ""}), "zonder dier en naam")
	for raar in [42, "Sara", [], {"naam": 7, "dier": "🦖"}, {"naam": "  Sara\n", "dier": "🦊"}, null]:
		var doc := State.standaard()
		doc["eigenaar"] = raar
		var uit := State.ontleed(JSON.stringify({"v": State.VERSIE, "s": doc}))
		waar(not uit.is_empty(), "onzin in het veld breekt het hotel niet (%s)" % str(raar))
		var e: Dictionary = uit["eigenaar"]
		waar(typeof(e["naam"]) == TYPE_STRING and typeof(e["dier"]) == TYPE_STRING, "het veld is altijd twee teksten")
		waar(str(e["dier"]) == "" or Eigenaar.DIEREN.has(str(e["dier"])), "het dier is er een van de zes of geen")
	var goed := State.standaard()
	goed["eigenaar"] = {"naam": "  Sara\n", "dier": "🦊"}
	var uit2 := State.ontleed(JSON.stringify({"v": State.VERSIE, "s": goed}))
	gelijk(str(uit2["eigenaar"]), str({"naam": "Sara", "dier": "🦊"}), "een goede eigenaar blijft, schoongemaakt")

func test_de_keuze_komt_in_het_goede_hotel() -> void:
	_onthoud()
	_hotel(1, 4, 5, 2)
	_hotel(2, 9, 1, 0)
	var een := _tekst(1)
	waar(State.zet_eigenaar(2, "Sara", "🦊"), "hotel 2 krijgt een dier en een naam")
	gelijk(_tekst(1), een, "hotel 1 is niet aangeraakt")
	gelijk(str(State.samenvatting(2)["naam"]), "Sara", "de naam staat in hotel 2")
	gelijk(str(State.samenvatting(2)["dier"]), "🦊", "het dier ook")
	gelijk(str(State.samenvatting(1)["naam"]), "", "hotel 1 heeft geen naam")
	gelijk(int(State.samenvatting(2)["dag"]), 9, "en hotel 2 is verder wat het was")
	waar(not State.zet_eigenaar(3, "Kim", "🐶"), "een leeg hotel is van niemand")
	waar(State.zet_eigenaar(2, "Sara", "🦖"), "een dier dat er niet bij hoort")
	gelijk(str(State.samenvatting(2)["dier"]), "", "wordt geen dier")
	# the running hotel: in memory and on disk
	State.kies_hotel(1)
	waar(State.lees(), "hotel 1 loopt")
	State.start_gekozen()
	waar(State.zet_eigenaar(1, "Noor", "🐰"), "het lopende hotel")
	gelijk(Eigenaar.naam_van(State.s), "Noor", "in het geheugen")
	gelijk(str(State.samenvatting(1)["naam"]), "Noor", "en op de schijf")
	# a file a parent keeps carries it along
	var bestand := State.exporteer(1)
	var terug := State.ontleed(bestand)
	gelijk(str(terug["eigenaar"]), str({"naam": "Noor", "dier": "🐰"}), "💾 Bewaar en 📂 Open nemen het mee")
	await _af()

## Nothing in the game reads the owner: only the save, the tiles and the sheet.
func test_niets_in_het_spel_leest_de_eigenaar() -> void:
	var mag := ["res://hotel/eigenaar.gd", "res://autoload/state.gd", "res://ui/hotelkeuze.gd",
		"res://ui/profielkeuze.gd", "res://ui/startblad.gd", "res://ui/teksten.gd"]
	var gevonden: Array[String] = []
	var mappen := ["res://autoload", "res://hotel", "res://ui", "res://scenes", "res://spel", "res://wereld", "res://core"]
	var d0 := DirAccess.open("res://games")
	if d0 != null:
		for m in d0.get_directories():
			mappen.append("res://games/" + m)
	for map in mappen:
		var d := DirAccess.open(map)
		if d == null:
			continue
		for naam in d.get_files():
			if not naam.ends_with(".gd") or naam.begins_with("test_"):
				continue
			var pad := "%s/%s" % [map, naam]
			if mag.has(pad):
				continue
			var tekst := FileAccess.get_file_as_string(pad)
			if tekst.contains("eigenaar\"") or tekst.contains("Eigenaar.") or tekst.contains("zet_eigenaar"):
				gevonden.append(pad)
	gelijk(gevonden, [] as Array[String], "alleen de opslag en het startblad kennen de eigenaar")

# ------------------------------------------------------------------ het blad

func test_de_tegel_toont_dier_en_naam() -> void:
	_onthoud()
	_hotel(1, 4, 5, 2)
	_hotel(2, 9, 1, 0)
	State.zet_eigenaar(2, "Sara", "🦊")
	await _start(Vector2i(1024, 768))
	var t1 := _knop("Hotels/Khotel1")
	var t2 := _knop("Hotels/Khotel2")
	waar(t1 != null and t2 != null, "de tegels staan er")
	if t1 != null and t2 != null:
		gelijk((t2.get_node("Icoon") as Label).text, "🦊", "hotel 2 heeft zijn eigen dier")
		gelijk((t2.get_node("Naam") as Label).text, "Sara", "en zijn eigen naam")
		gelijk((t1.get_node("Icoon") as Label).text, UiTekst.HOTEL_ICOON[0], "hotel 1 het dier van zijn plek")
		gelijk((t1.get_node("Naam") as Label).text, "Hotel 1", "en heet Hotel 1")
	await _af()

func test_dier_en_naam_kiezen() -> void:
	_onthoud()
	_hotel(1, 4, 5, 2)
	await _start(Vector2i(1024, 768))
	waar(_knop("Knoppen/Kprofiel") != null, "🐾 Dier en naam staat op het startblad")
	if await _druk("Knoppen/Kprofiel"):
		gelijk(_titel(), UiTekst.PROFIEL_TITEL, "met één hotel meteen zijn blad")
		var keuze := _shell.get_node_or_null(BLAD + "Profiel") as UiProfielkeuze
		waar(keuze != null, "de dieren en de naam staan er")
		if keuze != null:
			gelijk(keuze.hotel, 1, "van hotel 1")
			gelijk(_knop("Profiel/Knaam").text, UiTekst.PROFIEL_NAAM % UiTekst.PROFIEL_GEEN_NAAM, "nog geen naam")
			await _druk("Profiel/Kdier4")
			gelijk(str(State.samenvatting(1)["dier"]), Eigenaar.DIEREN[4], "een tik op een dier kiest het, meteen bewaard")
			var sb := _knop("Profiel/Kdier4").get_theme_stylebox("normal") as StyleBoxFlat
			gelijk(sb.bg_color, UiThema.ZON, "het gekozen dier springt eruit")
			keuze.zet_naam("  Noor ")
			await _frames(2)
			gelijk(str(State.samenvatting(1)["naam"]), "Noor", "de naam is bewaard, schoon")
			gelijk(_knop("Profiel/Knaam").text, UiTekst.PROFIEL_NAAM % "Noor", "en staat op de knop")
			await _druk("Profiel/Kdier4")
			gelijk(str(State.samenvatting(1)["dier"]), "", "nog een tik: weer het dier van zijn plek")
			await _druk("Profiel/Kdier2")
			# outside a browser the name is typed in a field on the sheet
			await _druk("Profiel/Knaam")
			var veld := keuze.get_node_or_null("Veld") as LineEdit
			waar(veld != null, "een veld om de naam in te typen")
			if veld != null:
				gelijk(veld.max_length, Eigenaar.NAAM_MAX, "hoogstens twaalf tekens")
				veld.text_submitted.emit("Kim")
				await _frames(2)
				gelijk(str(State.samenvatting(1)["naam"]), "Kim", "de getypte naam is bewaard")
		if await _druk("Knoppen/Kklaar"):
			gelijk(_titel(), UiTekst.START_TERUG, "✔ Klaar: terug bij de hotels")
			var t1 := _knop("Hotels/Khotel1")
			if t1 != null:
				gelijk((t1.get_node("Icoon") as Label).text, Eigenaar.DIEREN[2], "de tegel toont het dier")
				gelijk((t1.get_node("Naam") as Label).text, "Kim", "en de naam")
	await _af()

func test_met_meer_hotels_eerst_welk() -> void:
	_onthoud()
	_hotel(1, 4, 5, 2)
	_hotel(3, 9, 1, 0)
	await _start(Vector2i(768, 1024))
	if await _druk("Knoppen/Kprofiel"):
		gelijk(_titel(), UiTekst.PROFIEL_TITEL, "van wie is dit hotel?")
		waar(_knop("Hotels/Khotel2") != null and _knop("Hotels/Khotel2").disabled, "een leeg hotel kan niet gekozen worden")
		if await _druk("Hotels/Khotel3"):
			var keuze := _shell.get_node_or_null(BLAD + "Profiel") as UiProfielkeuze
			waar(keuze != null and keuze.hotel == 3, "het blad van hotel 3")
			await _druk("Profiel/Kdier0")
			gelijk(str(State.samenvatting(3)["dier"]), Eigenaar.DIEREN[0], "het dier komt in hotel 3")
			gelijk(str(State.samenvatting(1)["dier"]), "", "en niet in hotel 1")
	await _af()

func test_het_blad_past_op_vier_schermen() -> void:
	_onthoud()
	_hotel(1, 4, 5, 2)
	State.zet_eigenaar(1, "Maximiliaan", "🐷")
	for maat in SCHERMEN:
		await _start(maat)
		var wat := str(maat)
		var schermvak := Rect2(Vector2.ZERO, Vector2(maat))
		var kp := _knop("Knoppen/Kprofiel")
		waar(kp != null and schermvak.grow(0.5).encloses(kp.get_global_rect()), "%s: 🐾 Dier en naam staat in beeld" % wat)
		var t1 := _knop("Hotels/Khotel1")
		if t1 != null:
			var nm := t1.get_node("Naam") as Label
			waar(Rect2(Vector2.ZERO, t1.size).grow(1.0).encloses(Rect2(nm.position, nm.size)), "%s: de langste naam past op de tegel" % wat)
		if await _druk("Knoppen/Kprofiel"):
			var rol := _shell.get_node_or_null("Bladlaag/Blad/Midden/Blad/Rol") as ScrollContainer
			for i in Eigenaar.DIEREN.size():
				var k := _knop("Profiel/Kdier%d" % i)
				waar(k != null and k.size.x >= 47.5 and k.size.y >= 47.5, "%s: dier %d is een tikdoel" % [wat, i])
				if k != null and rol != null:
					waar(rol.get_global_rect().grow(0.5).encloses(k.get_global_rect()) or maat.y < 400,
						"%s: dier %d staat op het blad zonder schuiven (%s)" % [wat, i, str(k.get_global_rect())])
			var kn := _knop("Profiel/Knaam")
			waar(kn != null and kn.size.y >= 48.0, "%s: de naamknop is een tikdoel" % wat)
			var klaar := _knop("Knoppen/Kklaar")
			waar(klaar != null and schermvak.grow(0.5).encloses(klaar.get_global_rect()), "%s: ✔ Klaar staat in beeld" % wat)
		await _weg()
	await _af()

# ------------------------------------------------- hoe geef je antwoord (2026-12-28)

## Under the animals and the name: how this child answers a number card
## (`hotel/antwoord.gd`) — written into the hotel at once, on every screen a row
## of tap targets, and no microphone where the browser cannot listen.
func test_hoe_geef_je_antwoord() -> void:
	_onthoud()
	_hotel(1, 4, 5, 2)
	gelijk(str(State.samenvatting(1)["antwoord"]), "schrijf", "een hotel schrijft, tot het anders kiest")
	for maat in SCHERMEN:
		await _start(maat)
		var wat := str(maat)
		var schermvak := Rect2(Vector2.ZERO, Vector2(maat))
		if not await _druk("Knoppen/Kprofiel"):
			await _weg()
			continue
		var schrijf := _knop("Profiel/Kwijze_schrijf")
		var knop := _knop("Profiel/Kwijze_knop")
		waar(schrijf != null and knop != null, "%s: ✍ Schrijven en 🔢 Kiezen staan er" % wat)
		waar(_knop("Profiel/Kwijze_zeg") == null, "%s: zonder oor geen 🎤 Zeggen" % wat)
		if schrijf == null or knop == null:
			await _weg()
			continue
		for b in [schrijf, knop]:
			waar(b.size.x >= 47.5 and b.size.y >= 47.5, "%s: %s is een tikdoel (%s)" % [wat, b.name, str(b.size)])
			gelijk(Ui.mist_tekens(b.text), [] as Array[String], "%s: het lettertype heeft %s" % [wat, b.text])
		waar(not schrijf.get_global_rect().intersects(knop.get_global_rect()), "%s: de twee raken elkaar niet" % wat)
		var naam := _knop("Profiel/Knaam")
		waar(not naam.get_global_rect().intersects(schrijf.get_global_rect()), "%s: de naamknop en ✍ raken elkaar niet (%s, %s)" % [wat, str(naam.get_global_rect()), str(schrijf.get_global_rect())])
		var klaar := _knop("Knoppen/Kklaar")
		waar(klaar != null and schermvak.grow(0.5).encloses(klaar.get_global_rect()), "%s: ✔ Klaar staat in beeld" % wat)
		await _druk("Profiel/Kwijze_knop")
		gelijk(str(State.samenvatting(1)["antwoord"]), "knop", "%s: kiezen komt in het hotel" % wat)
		await _druk("Profiel/Kwijze_schrijf")
		gelijk(str(State.samenvatting(1)["antwoord"]), "schrijf", "%s: en schrijven weer" % wat)
		gelijk(str(State.samenvatting(1)["dier"]), "", "%s: het dier bleef wat het was" % wat)
		await _weg()
	await _af()

func test_zeggen_waar_de_browser_luistert() -> void:
	_onthoud()
	_hotel(1, 4, 5, 2)
	doe_alsof_oor()
	# ... and the S23 in a Chrome tab: there the sheet is as high as the screen lets it
	for maat in SCHERMEN + [Vector2i(360, 660)]:
		await _start(maat)
		var wat := str(maat)
		var schermvak := Rect2(Vector2.ZERO, Vector2(maat))
		if not await _druk("Knoppen/Kprofiel"):
			await _weg()
			continue
		var zeg := _knop("Profiel/Kwijze_zeg")
		waar(zeg != null, "%s: met een oor staat 🎤 Zeggen er" % wat)
		if zeg == null:
			await _weg()
			continue
		var regel := _shell.get_node_or_null(BLAD + "Profiel/OorRegel") as Label
		waar(regel != null and not regel.visible, "%s: de regel voor ouders staat er nog niet" % wat)
		for naam in ["schrijf", "zeg", "knop"]:
			var b := _knop("Profiel/Kwijze_" + naam)
			waar(b != null and b.size.x >= 47.5 and b.size.y >= 47.5, "%s: %s is een tikdoel" % [wat, naam])
		waar(not zeg.get_global_rect().intersects(_knop("Profiel/Kwijze_schrijf").get_global_rect())
			and not zeg.get_global_rect().intersects(_knop("Profiel/Kwijze_knop").get_global_rect()), "%s: drie knoppen naast elkaar" % wat)
		await _druk("Profiel/Kwijze_zeg")
		gelijk(str(State.samenvatting(1)["antwoord"]), "zeg", "%s: zeggen komt in het hotel" % wat)
		waar(regel.visible and regel.text == UiTekst.ZEG_OUDERS, "%s: nu staat er waar de stem heen gaat" % wat)
		gelijk(Ui.mist_tekens(UiTekst.ZEG_OUDERS), [] as Array[String], "het lettertype heeft de regel")
		var klaar := _knop("Knoppen/Kklaar")
		var rol := _shell.get_node_or_null("Bladlaag/Blad/Midden/Blad/Rol") as ScrollContainer
		waar(klaar != null and schermvak.grow(0.5).encloses(klaar.get_global_rect()), "%s: ✔ Klaar staat in beeld" % wat)
		var paneel := _shell.get_node_or_null("Bladlaag/Blad/Midden/Blad") as Control
		await _frames(3)
		waar(klaar != null and paneel != null and paneel.get_global_rect().grow(0.5).encloses(klaar.get_global_rect()),
			"%s: ✔ Klaar staat op het blad, ook met de regel voor ouders (%s in %s)" % [wat,
			str(klaar.get_global_rect()) if klaar != null else "-", str(paneel.get_global_rect()) if paneel != null else "-"])
		if rol != null and klaar != null:
			# the buttons scroll with the content: in view means inside the scroll box
			waar(rol.get_global_rect().grow(0.5).encloses(klaar.get_global_rect()),
				"%s: ✔ Klaar is niet weggeschoven (%s in %s)" % [wat, str(klaar.get_global_rect()), str(rol.get_global_rect())])
		if rol != null and maat.y >= 400:
			waar(rol.get_global_rect().grow(0.5).encloses(regel.get_global_rect()), "%s: de regel staat op het blad zonder schuiven (%s in %s)" % [wat, str(regel.get_global_rect()), str(rol.get_global_rect())])
		await _druk("Profiel/Kwijze_schrijf")
		await _weg()
	await _af()
