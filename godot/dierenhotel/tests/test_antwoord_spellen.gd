extends Proef
## The chalk board in the REAL games (2026-12-28, `hotel/antwoord.gd`): every game
## that opens with a number card is started on a tablet with "schrijf" as the way
## of answering; a wrong number and then the right one are written on its board.
## What a game does with a number that is NOT one of its four buttons is the
## point: before this day `on_ok` only ever saw the strip's own four numbers.

const TABLET := Vector2(990, 637)
const TELEFOON := Vector2(360, 536)       ## the S23 in a Chrome tab: a panel of 218 units
const WACHT_S := 3.0          ## a game whose first number card is not there by then needs a tap first
const MINSTENS := 20          ## games that must have been written in (of the fifty; 24 on 2026-12-28)

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

func _op(kader: Vector2) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	Ui.zet_antwoord_proef("schrijf")
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	Ui.zet_rust_modus(_rust_voor)
	Ui.antwoord_voor_test()
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Ui.registreer_lagen(null, null, null)
	if not _bewaard.is_empty():
		State.s = _bewaard
		_bewaard = {}
	Games.hersteek()

func _wereld(n: int, band: int) -> void:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = band - 1
	State.s["dag"] = 2
	State.s["munten"] = 40
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		if i < bedden.size():
			g["kamer"] = str(bedden[i]["kamer"])
			g["bed"] = str(bedden[i]["slot"])
		else:
			g["kamer"] = ""
			g["bed"] = ""
		g["waar"] = str(g["kamer"]) if not str(g["kamer"]).is_empty() else "receptie"
		g["nachten"] = 100
		g["behoefte"] = "eten"
		g["blij"] = false
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)
	World.zet_dag(2)

func _wacht(s: float) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(s).timeout

## The docked strip that is a board, or null.
func _bord() -> UiKeuzes:
	for id in Hits.lijst():
		var s := Hits.spot(id)
		if s != null and is_instance_valid(s.knoop) and s.knoop is UiKeuzes \
				and (s.knoop as UiKeuzes).heeft_vlak() and (s.knoop as Control).visible:
			return s.knoop as UiKeuzes
	return null

func _schrijf(getal: int) -> String:
	var st := _bord()
	if st == null:
		return "geen bord"
	var v := st.vlak() as UiSchrijfvlak
	if v == null or v.is_dicht():
		return "dicht"
	v.klok_uit = true
	v.proef_schrijf(str(getal).lpad(v.hokjes))
	return str(v.oordeel_nu().get("soort", ""))

func _speel(id: String, band: int, kader: Vector2) -> bool:
	var def := Games.definitie(id)
	_op(kader)
	_wereld(6, band)
	Hotel.start()
	for _f in 3:
		await (Engine.get_main_loop() as SceneTree).process_frame
	var gelukt := false
	if Games.ontgrendeld(id) and Games.start(id):
		var t := 0.0
		while t < WACHT_S and _bord() == null and Games.actief() == id:
			await _wacht(0.25)
			t += 0.25
		var st := _bord()
		if st == null:
			# a number strip that stayed buttons: say what the bar had for it
			for hid in Hits.lijst():
				var hs := Hits.spot(hid)
				if hs != null and is_instance_valid(hs.knoop) and hs.knoop is UiKeuzes \
						and not (hs.knoop as UiKeuzes).schrijf.is_empty():
					var kn := Ui.balk_kaart_node()
					print("[proef] knoppen: %s groep %d %s hokjes=%d bord_min=%s kaart=%s balk=%s trap=%d baas=%s" % [
						id, band, str(kader), int((hs.knoop as UiKeuzes).schrijf["hokjes"]),
						str((hs.knoop as UiKeuzes).vlak_min()), "-" if kn == null else str(kn.maat_balk()),
						str(Ui.balk_rect().size), int(Ui.get("_trap")), Ui.balk_kaart()])
		if st != null and Games.actief() == id:
			var wat := "%s groep %d %s" % [id, band, str(kader)]
			var v := st.vlak() as UiSchrijfvlak
			var goed := v.goed
			var n := v.hokjes
			waar(str(goed).length() <= n, "%s: het antwoord %d past in %d hokjes" % [wat, goed, n])
			for i in n:
				waar(v.hokje_rect(i).size.x >= UiKeuzes.HOKJE_SMAL, "%s: hokje %d is breed genoeg (%s)" % [wat, i, str(v.hokje_rect(i).size)])
			# another number than any button would have carried: one more, or one less
			var fout_getal := goed + 1 if str(goed + 1).length() <= n else goed - 1
			var voor := Reken.beurt()
			gelijk(_schrijf(fout_getal), "mis", "%s: %d is een misser" % [wat, fout_getal])
			gelijk(int(Reken.beurt()["goed"]), int(voor["goed"]), "%s: een misser betaalt niets terug" % wat)
			await _wacht(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.35)
			if Games.actief() == id:
				var weer := _bord()
				waar(weer != null, "%s: na de misser staat het bord er weer" % wat)
				if weer != null:
					(weer.vlak() as UiSchrijfvlak).verstrijk(UiSchrijfvlak.MIS_S + 0.5)
					gelijk((weer.vlak() as UiSchrijfvlak).goed, goed, "%s: dezelfde vraag" % wat)
					gelijk(_schrijf(goed), "goed", "%s: %d is goed" % [wat, goed])
					gelijk(int(Reken.beurt()["goed"]), int(voor["goed"]) + 1, "%s: het goede antwoord telt een keer" % wat)
					gelukt = true
			await _wacht(0.4)
	_af()
	for _f in 2:
		await (Engine.get_main_loop() as SceneTree).process_frame
	return gelukt

func _spellen() -> Array[String]:
	var uit: Array[String] = []
	for id in Games.lijst():
		var def := Games.definitie(id)
		if bool(def.get("stub", false)) or bool(def.get("vrij", false)) or id == "schooltje":
			continue
		uit.append(id)
	return uit

func test_schrijven_in_elk_spel_groep_4() -> void:
	rekenwacht_uit()
	var geschreven: Array[String] = []
	for id in _spellen():
		if await _speel(id, 4, TABLET):
			geschreven.append(id)
	print("[proef] geschreven in groep 4: %s" % ", ".join(geschreven))
	waar(geschreven.size() >= MINSTENS, "in minstens %d spellen is geschreven (%d: %s)" % [MINSTENS, geschreven.size(), ", ".join(geschreven)])

func test_schrijven_in_elk_spel_groep_5_op_een_telefoon() -> void:
	rekenwacht_uit()
	var geschreven: Array[String] = []
	for id in _spellen():
		if await _speel(id, 5, TELEFOON):
			geschreven.append(id)
	print("[proef] geschreven in groep 5 (telefoon): %s" % ", ".join(geschreven))
	waar(geschreven.size() >= MINSTENS - 4, "in minstens %d spellen is geschreven op een telefoon (%d: %s)" % [MINSTENS - 4, geschreven.size(), ", ".join(geschreven)])
