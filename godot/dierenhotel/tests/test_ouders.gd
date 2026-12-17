extends Proef
## "Voor ouders" (2026-12-17): the practice logbook (`hotel/oefenlog.gd`, save
## field `oefen`) and the grown-up's sheet behind the start sheet
## (`ui/oudersblad.gd`, the start sheet's `📊 Voor ouders`).
##
## Proven here: an old save loads with an EMPTY logbook (its `gespeeld` is not
## turned into history) and a broken one is cleaned; a finished turn of a real
## game adds one turn — one right-first-time only with zero misses — at the
## band it was played at, and a turn left unfinished adds nothing; the
## check-in, the beds sum at the desk and the bill are logged under their own
## strands; the field survives `bewaar`/`lees` and `exporteer`/`zet_hotel`;
## every game with maths maps to a strand the sheet shows; the verdict
## thresholds; the sheet fits a tablet and a phone both ways, nothing overlaps
## or is cut off, `✖ Sluiten` returns to the start sheet and the rekenwacht
## counts none of it; every text is in the bundled fonts; and the logbook
## changes nothing in the game (band, unlocks).

const SPEL := "kegels"
const STROOK := "kg_som_keuzes"
const KegelBeurt := preload("res://games/kegels/beurt.gd")
const KegelSpel := preload("res://games/kegels/spel.gd")

## The three screens of the brief: tablet, a phone upright and on its side.
const SCHERMEN := [Vector2i(1024, 768), Vector2i(412, 915), Vector2i(915, 412)]
const BLAD := "Bladlaag/Blad/Midden/Blad/Rol/Kolom/"

## A logbook with a mix: tables go well, the clock badly, money in between,
## too few sums of plus and minus, the key board played before the logbook.
const MENGSEL := {
	"kegels": {"n4": 9, "g4": 8, "n5": 3, "g5": 3, "dag": 11, "sinds": 2},
	"koekjes": {"n4": 6, "g4": 5, "dag": 9, "sinds": 3},
	"inchecken": {"n4": 7, "g4": 6, "dag": 12, "sinds": 2},
	"wekker": {"n4": 8, "g4": 2, "dag": 10, "sinds": 4},
	"film": {"n4": 3, "g4": 1, "dag": 12, "sinds": 6},
	"kraam": {"n4": 6, "g4": 4, "dag": 8, "sinds": 3},
	"rekening": {"n4": 10, "g4": 6, "dag": 12, "sinds": 5},
	"hoeden": {"n4": 2, "g4": 1, "dag": 7, "sinds": 7},
	"bedden": {"n4": 3, "g4": 3, "dag": 12, "sinds": 2},
}

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false
var _vp: SubViewport = null
var _shell: Node = null
var _gekozen := false
var _hotel_terug := 1
var _bestanden: Dictionary = {}
var _scherm_terug = null
var _thema_terug := Vector2i(18, 0)

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

## Two dictionaries with the same content, whatever the order of their keys.
func _zelfde(a, b, wat := "") -> void:
	gelijk(JSON.stringify(a), JSON.stringify(b), wat)

func _wacht(s: float) -> void:
	await _boom().create_timer(maxf(0.0, s)).timeout

# ------------------------------------------------------- het logboek zelf

## A save from before the logbook: it loads, with an empty logbook — and what
## `gespeeld` knows stays "not measured", never a made-up share.
func test_een_oude_opslag_heeft_een_leeg_logboek() -> void:
	var oud := State.standaard()
	oud.erase("oefen")
	oud["dag"] = 9
	oud["gespeeld"] = {"kegels": 7, "wekker": 8}
	var uit := State.ontleed(JSON.stringify({"v": 1, "s": oud}))
	waar(not uit.is_empty(), "de oude opslag laadt")
	_zelfde(uit.get("oefen"), {}, "met een leeg logboek")
	gelijk(Oefenlog.totaal(uit)["n"], 0, "geen enkele beurt verzonnen")
	waar(Oefenlog.ongemeten(uit, "kegels"), "kegels: gespeeld, nog niet gemeten")
	waar(not Oefenlog.ongemeten(uit, "sjoel"), "sjoel: nooit gespeeld")
	# a hand-edited or broken logbook is cleaned, never a reason to refuse
	oud["oefen"] = {"kegels": {"n4": 4.0, "g4": 9, "n5": -2, "dag": 3.0, "x": "y"},
		"band": "kapot", "": {"n4": 1}, "wekker": {"n4": 0, "g4": 0}}
	uit = State.ontleed(JSON.stringify({"v": 1, "s": oud}))
	waar(not uit.is_empty(), "een kapot logboek laadt ook")
	_zelfde(uit["oefen"], {"kegels": {"n4": 4, "g4": 4, "dag": 3, "sinds": 3}},
		"alleen hele getallen, goed nooit meer dan gespeeld, de rest weg")
	waar(typeof(uit["oefen"]["kegels"]["n4"]) == TYPE_INT, "als int")
	oud["oefen"] = "kapot"
	gelijk(State.ontleed(JSON.stringify({"v": 1, "s": oud})).get("oefen"), {}, "geen woordenboek: leeg")

## The writer: per band apart, right only when right, the day it was played.
func test_tel_schrijft_per_band() -> void:
	var s := {}
	Oefenlog.tel(s, "kegels", true, 4, 3)
	Oefenlog.tel(s, "kegels", false, 4, 5)
	Oefenlog.tel(s, "kegels", true, 5, 6)
	Oefenlog.tel(s, "", true, 4, 6)
	_zelfde(s["oefen"], {"kegels": {"n4": 2, "g4": 1, "n5": 1, "g5": 1, "dag": 6, "sinds": 3}},
		"twee op groep 4 (één goed), één op groep 5, laatst op dag 6, sinds dag 3")
	gelijk(Oefenlog.telling(s["oefen"]["kegels"]), Vector2i(3, 2), "samen 3, waarvan 2 goed")
	gelijk(Oefenlog.telling(s["oefen"]["kegels"], 5), Vector2i(1, 1), "groep 5 apart")

# ------------------------------------------------------- een echt spel

func _op(kader := Vector2(1000, 648)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	KegelSpel.tempo = 0.1
	_laag = Control.new()
	_laag.size = kader
	_boom().root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af_spel() -> void:
	Games.stop()
	KegelSpel.tempo = 1.0
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	Ui.zet_rust_modus(_rust_voor)
	if "_scherm" in Ui:
		Ui.vergeet_scherm()
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Ui.registreer_lagen(null, null, null)
	if not _bewaard.is_empty():
		State.s = _bewaard
		_bewaard = {}
	Rooms.herstel()
	Games.hersteek()

## `n` guests in real beds; `band` 5 through `sprong` (the band the hotel
## reaches by playing well), so the number of guests does not matter.
func _wereld(n: int, band: int, dag: int) -> void:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	State.s["sprong"] = 5 if band == 5 else 0
	State.s["dag"] = dag
	Rooms.herstel()
	for k in State.slaapkamers():
		while State.alle_bedden().size() < n and Rooms.slots(k, "bed").size() < State.MAX_BEDDEN:
			var p := State.bed_plek(k)
			if p.is_empty() or Rooms.meubel_zet(k, "bed", float(p["x"]), float(p["z"])).is_empty():
				break
	var pool := State.gasten_pool()
	var plekken := State.alle_bedden()
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		g["kamer"] = str(plekken[i]["kamer"])
		g["bed"] = str(plekken[i]["slot"])
		g["waar"] = str(g["kamer"])
		g["nachten"] = 100
		g["behoefte"] = "eten"
		g["blij"] = false
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)
	World.zet_dag(dag)
	gelijk(State.band(), band, "de hotel speelt op band %d" % band)

func _knoop(id: String) -> Control:
	var s = Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _kegels() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _goed() -> int:
	var spel := _kegels()
	if spel == null:
		return -1
	return int(KegelBeurt.kaart(spel.beurt(), str(_stand().get("stap", ""))).get("goed", -1))

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij != null:
		for k in rij.get_children():
			if not k.is_queued_for_deletion():
				uit.append(str(k.name))
	return uit

func _tik(naam: String) -> bool:
	var strook := _knoop(STROOK)
	var k := strook.get_node_or_null("Rij/" + naam) if strook != null else null
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook())])
		return false
	(k as BaseButton).pressed.emit()
	return true

## Until a strip of the game stands open for a card, at most `s` seconds.
func _wacht_op_strook(s := 6.0) -> bool:
	var eind := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < eind:
		if Games.actief() != SPEL:
			return false
		var stap := str(_stand().get("stap", ""))
		if _knoop(STROOK) != null and stap != "af" and _strook().has("Kn%d" % _goed()):
			return true
		await _boom().process_frame
	return false

## Play the turn to the end, every card right — with one miss first on card
## `mis_op` (-1: none).  Returns the number of cards answered.
func _speel_beurt(mis_op := -1) -> int:
	var kaarten := 0
	while await _wacht_op_strook():
		if kaarten == mis_op:
			for k in _strook():
				if k != "Kn%d" % _goed():
					_tik(k)
					break
			await _wacht(Ui.MIS_PAUZE + 0.3)
			var kaart = Ui.kaart_van("kg_som")
			if kaart != null:
				kaart.pauze = false
			mis_op = -1
			continue
		_tik("Kn%d" % _goed())
		kaarten += 1
		if str(_stand().get("stap", "")) == "af":
			break
	return kaarten

func _log(id: String) -> Dictionary:
	var e = Oefenlog.van(State.s).get(id, null)
	return e if typeof(e) == TYPE_DICTIONARY else {}

## A finished turn of the real kegelbaan adds one turn at band 4, right first
## time; a turn with a miss adds a turn but no right one; at band 5 the turn
## goes under band 5.
func test_een_hele_beurt_telt_een_keer() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 3)
	waar(Games.start(SPEL), "de kegelbaan start")
	waar(await _speel_beurt() >= 2, "een hele beurt, elke kaart goed")
	_zelfde(_log(SPEL), {"n4": 1, "g4": 1, "dag": 3, "sinds": 3}, "één beurt op groep 4, in één keer goed")
	await _wacht(KegelSpel.AF_S + 0.5)
	waar(Games.actief() != SPEL, "het spel ging vanzelf dicht")
	# again, with a miss on the second card: a turn, not a right one
	State.s["dag"] = 4
	waar(Games.start(SPEL), "nog een beurt")
	await _speel_beurt(1)
	_zelfde(_log(SPEL), {"n4": 2, "g4": 1, "dag": 4, "sinds": 3}, "twee beurten, één in één keer goed")
	await _wacht(KegelSpel.AF_S + 0.5)
	# band 5
	State.s["sprong"] = 5
	State.herbereken()
	gelijk(State.band(), 5, "nu groep 5")
	State.s["dag"] = 5
	waar(Games.start(SPEL), "een beurt op groep 5")
	await _speel_beurt()
	_zelfde(_log(SPEL), {"n4": 2, "g4": 1, "n5": 1, "g5": 1, "dag": 5, "sinds": 3},
		"de beurt van groep 5 staat apart")
	gelijk(Oefenlog.totaal(State.s)["n"], 3, "drie beurten in het hele logboek")
	_af_spel()

## A turn left halfway — one card right, or a miss — and closed: nothing.
func test_een_halve_beurt_telt_niet() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 3)
	waar(Games.start(SPEL), "de kegelbaan start")
	waar(await _wacht_op_strook(), "de eerste kaart")
	_tik("Kn%d" % _goed())
	waar(await _wacht_op_strook(), "de tweede kaart")
	for k in _strook():
		if k != "Kn%d" % _goed():
			_tik(k)
			break
	Games.stop()
	await _frames(2)
	gelijk(Oefenlog.van(State.s), {}, "een halve beurt met een misser, dan ⬅ Terug: niets")
	gelijk(Oefenlog.totaal(State.s)["n"], 0, "geen beurt")
	_af_spel()

# ------------------------------------------- de balie en de rekening

func _gasten(n: int) -> void:
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var poging := 0
	while bedden.size() < n and poging < 16:
		var k := str(State.slaapkamers()[poging % State.slaapkamers().size()])
		var p := State.bed_plek(k)
		if not p.is_empty():
			Rooms.meubel_zet(k, "bed", float(p["x"]), float(p["z"]))
		bedden = State.alle_bedden()
		poging += 1
	var uit: Array = []
	for i in mini(n, bedden.size()):
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		uit.append(g)
	State.s["gasten"] = uit
	State.s["wachtlijst"] = pool.slice(uit.size())

## The check-in's two questions, the beds sum at the desk and the bill: each
## under its own id and strand, at the hotel's band.
func test_de_balie_en_de_rekening_staan_in_het_logboek() -> void:
	alleen_spellen([])                       # no beds game: the desk's own beds sum
	_op()
	Rooms.herstel()
	State.nieuw_spel()
	State.s["dag"] = 6
	State.s["kunnen"] = 5
	Econ.rekening_stop()
	State.s["taken"] = []
	Hotel.bord_dicht()
	_gasten(3)
	gelijk(State.band(), 4, "groep 4")
	World.naar("receptie")
	Hotel.bel()
	var v = State.s["checkin"]
	waar(v != null, "er checkt iemand in")
	if v != null:
		# question 1 with a miss first, then right
		v["invoer"] = str(int(v["nieuw"]) + 1)
		Hotel.antwoord1()
		gelijk(Oefenlog.van(State.s), {}, "een misser alleen: nog geen beurt")
		v["invoer"] = str(int(v["nieuw"]))
		Hotel.antwoord1()
		_zelfde(_log("inchecken"), {"n4": 1, "dag": 6, "sinds": 6}, "vraag 1: een beurt, niet in één keer")
		Hotel.antwoord2(Sommen.vergelijk(int(v["dagen"]), int(v["nieuw"]), int(v["voorraad"])))
		_zelfde(_log("voorraad"), {"n4": 1, "g4": 1, "dag": 6, "sinds": 6}, "vraag 2: in één keer goed")
		waar(Hotel.kies_kamer("kamer1"), "een kamer")
		Hotel.antwoord_bed(int(v["slapers"]) + 1)
		gelijk(State.s["checkin"], null, "de check-in is klaar")
		_zelfde(_log("bedden"), {"n4": 1, "g4": 1, "dag": 6, "sinds": 6}, "de beddensom als het beddenspel")
	gelijk(Oefenlog.lijn("inchecken"), "tafels", "vraag 1 is een tafel")
	gelijk(Oefenlog.lijn("voorraad"), "plus-min", "vraag 2 is optellen over het tiental")
	gelijk(Oefenlog.lijn("bedden"), "plus-min", "de beddensom: erbij")
	# the bill: nights × price with a miss, then the change
	var g := State.mk_gast("boef", "Boef", "hond", "puppy", 2, "Wandeling", 30)
	g["kamer"] = "kamer1"
	g["bed"] = "bed1"
	g["waar"] = "receptie"
	g["geslapen"] = 4
	g["nachten"] = 4
	g["prijs"] = 2
	g["betaald"] = 10
	State.s["gasten"] = [g]
	State.s["uitcheck"] = ["boef"]
	Hotel.avondronde()
	Hotel.reken_af("boef")
	waar(Econ.rekening_bezig(), "de rekening loopt")
	await Econ.som_ok(9)
	_zelfde(_log("rekening"), {}, "een misser op de rekening: nog niets")
	await Econ.som_ok(8)
	_zelfde(_log("rekening"), {"n4": 1, "dag": 6, "sinds": 6}, "de rekening: een beurt, niet in één keer")
	gelijk(Oefenlog.lijn("rekening"), "geld", "de rekening is geld")
	Econ.rekening_stop()
	_af_spel()

# ------------------------------------------------------------ de opslag

func _paden() -> Array[String]:
	var uit: Array[String] = [State.PAD_KEUZE]
	for n in range(1, State.HOTELS + 1):
		uit.append(State.pad_van(n))
	return uit

func _onthoud_bestanden() -> void:
	_bewaard = State.s.duplicate(true)
	_gekozen = State.gestart()
	_hotel_terug = State.hotel
	_bestanden.clear()
	for pad in _paden():
		if FileAccess.file_exists(pad):
			_bestanden[pad] = FileAccess.get_file_as_string(pad)

func _wis_bestanden() -> void:
	var d := DirAccess.open("user://")
	if d != null:
		for pad in _paden():
			d.remove(pad.get_file())
	State.hotel = 1

func _zet_bestanden_terug() -> void:
	_wis_bestanden()
	for pad in _bestanden.keys():
		var f := FileAccess.open(pad, FileAccess.WRITE)
		if f != null:
			f.store_string(_bestanden[pad])
			f.close()
	State.s = _bewaard
	_bewaard = {}
	State.set("_start_keuze", _gekozen)
	State.hotel = _hotel_terug

## The logbook lives in the hotel's own save: `bewaar`/`lees` and the parent's
## `💾 Bewaar` → `📂 Open` (`exporteer` → `ontleed` → `zet_hotel`) carry it.
func test_het_logboek_reist_mee_met_de_opslag() -> void:
	_onthoud_bestanden()
	_wis_bestanden()
	State.nieuw_spel()
	State.s["dag"] = 12
	State.s["oefen"] = MENGSEL.duplicate(true)
	State.hotel = 2
	State.start_gekozen()
	State.s = State.standaard()
	waar(State.lees(), "hotel 2 wordt gelezen")
	_zelfde(State.s["oefen"], MENGSEL, "bewaar → lees: hetzelfde logboek")
	var tekst := State.exporteer(2)
	waar(not tekst.is_empty(), "💾 Bewaar maakt een bestand")
	var uit := State.ontleed(tekst)
	_zelfde(uit.get("oefen"), MENGSEL, "het bestand draagt het logboek")
	waar(State.zet_hotel(3, uit), "📂 Open zet het in hotel 3")
	_zelfde(State.lees_hotel(3).get("oefen"), MENGSEL, "en hotel 3 heeft hetzelfde logboek")
	_zet_bestanden_terug()

# --------------------------------------------------- lijnen en oordelen

func _lijn_ids() -> Array[String]:
	var uit: Array[String] = []
	for rij in UiTekst.OUDERS_LIJNEN:
		uit.append(str(rij[0]))
	return uit

## Every game with maths has a real strand, and that strand has a row on the
## sheet; so does every strand of `HotelLeerlijnen` and every own moment of the
## hotel.  Every game lands in exactly one strand's list.
func test_elk_spel_heeft_een_lijn_op_het_blad() -> void:
	var lijnen := _lijn_ids()
	waar(not Plakboek.spellen().is_empty(), "er zijn spellen")
	for id in Games.lijst():
		var def := Games.definitie(id)
		if bool(def.get("stub", false)) or bool(def.get("vrij", false)):
			continue
		var l := Oefenlog.lijn(id)
		waar(l != HotelLeerlijnen.STANDAARD, "%s heeft een echte leerlijn (niet %s)" % [id, l])
		waar(lijnen.has(l), "%s: de lijn %s staat op het blad" % [id, l])
	for l in HotelLeerlijnen.alle():
		waar(lijnen.has(l), "de leerlijn %s staat op het blad" % l)
	for id in Oefenlog.EIGEN.keys():
		waar(lijnen.has(Oefenlog.lijn(str(id))), "%s: de lijn staat op het blad" % id)
		gelijk(Ui.mist_tekens(str(Oefenlog.EIGEN_NAAM[id][0]) + str(Oefenlog.EIGEN_NAAM[id][1])).size(), 0,
			"%s: naam in de fonts" % id)
	var gezien := {}
	for l in lijnen:
		for id in Oefenlog.ids_van({}, l):
			waar(not gezien.has(id), "%s staat maar onder één lijn" % id)
			gezien[id] = l
	for id in Plakboek.spellen():
		waar(gezien.has(id), "%s staat onder een lijn van het blad" % id)
	# an id the tables do not know still shows up, under "overig"
	var s := {"oefen": {"nieuw_spel": {"n4": 2, "g4": 1, "dag": 1, "sinds": 1}}}
	waar(Oefenlog.ids_van(s, HotelLeerlijnen.STANDAARD).has("nieuw_spel"), "een onbekend id valt nergens uit")

## The verdicts: under 5 turns nothing yet; 80 % and up goes well; 50–79 %
## still practising; under 50 % hard.  The number shown is rounded down, so it
## never contradicts the verdict.
func test_de_drempels_van_het_oordeel() -> void:
	gelijk(Oefenlog.oordeel(0, 0), Oefenlog.WEINIG_GESPEELD, "niets gespeeld")
	gelijk(Oefenlog.oordeel(4, 4), Oefenlog.WEINIG_GESPEELD, "4 keer, alles goed: te weinig")
	gelijk(Oefenlog.oordeel(5, 4), Oefenlog.GAAT_GOED, "80 %: gaat goed")
	gelijk(Oefenlog.oordeel(5, 5), Oefenlog.GAAT_GOED, "100 %")
	gelijk(Oefenlog.oordeel(100, 79), Oefenlog.OEFENT, "79 %: oefent nog")
	gelijk(Oefenlog.oordeel(10, 5), Oefenlog.OEFENT, "50 %: oefent nog")
	gelijk(Oefenlog.oordeel(100, 49), Oefenlog.LASTIG, "49 %: lastig")
	gelijk(Oefenlog.oordeel(8, 2), Oefenlog.LASTIG, "25 %")
	gelijk(Oefenlog.procent(1000, 799), 79, "79,9 % staat er als 79 %")
	gelijk(Oefenlog.procent(3, 2), 66, "2 van 3")
	gelijk(Oefenlog.procent(0, 0), 0, "niets")
	gelijk(UiTekst.OUDERS_OORDEEL["weinig"], "nog te weinig gespeeld", "de woorden")
	gelijk(UiTekst.OUDERS_OORDEEL["goed"], "gaat goed", "")
	gelijk(UiTekst.OUDERS_OORDEEL["oefent"], "oefent nog", "")
	gelijk(UiTekst.OUDERS_OORDEEL["lastig"], "lastig — samen bekijken?", "")
	var p := Oefenlog.per_lijn({"oefen": MENGSEL}, "tafels")
	gelijk([int(p["n"]), int(p["g"])], [25, 22], "tafels: kegels + koekjes + inchecken")
	gelijk(Oefenlog.oordeel(int(p["n"]), int(p["g"])), Oefenlog.GAAT_GOED, "tafels gaan goed")
	p = Oefenlog.per_lijn({"oefen": MENGSEL}, "klok")
	gelijk(Oefenlog.oordeel(int(p["n"]), int(p["g"])), Oefenlog.LASTIG, "de klok is lastig")

## Every word the sheet can show is in the bundled fonts.
func test_alle_teksten_staan_in_de_fonts() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	var zinnen: Array = [UiTekst.OUDERS, UiTekst.OUDERS_TITEL, UiTekst.SLUITEN,
		UiTekst.OUDERS_NIET, UiTekst.OUDERS_ONGEMETEN, UiTekst.OUDERS_UITLEG,
		UiTekst.OUDERS_NOG_NIET % "Kegels", UiTekst.OUDERS_NOG_NIET_GEMETEN % "Kegels",
		UiTekst.OUDERS_SPELLEN % "Kegels", UiTekst.ouders_niveau(4), UiTekst.ouders_niveau(5),
		UiTekst.ouders_gedaan(86, 12, 1), UiTekst.ouders_gedaan(1, 1, 9), UiTekst.ouders_gedaan(0, 3, 0),
		UiTekst.ouders_keer(12), UiTekst.ouders_procent(83)]
	for n in range(1, State.HOTELS + 1):
		zinnen.append(UiTekst.ouders_hotel(n, 12, 6))
		zinnen.append(UiTekst.ouders_wissel(n))
	for w in UiTekst.OUDERS_OORDEEL.values():
		zinnen.append(w)
	for rij in UiTekst.OUDERS_LIJNEN:
		zinnen.append("%s %s" % [rij[1], rij[2]])
	for id in Plakboek.spellen():
		zinnen.append("%s %s" % [Plakboek.icoon(id), Plakboek.kort(id)])
	for z in zinnen:
		gelijk(Ui.mist_tekens(str(z)), [], "%s: elk teken in de fonts" % z)
	var knop := UiTekst.OUDERS.split(" ", false)
	waar(knop.size() >= 2 and knop[0].unicode_at(0) >= 0x2000, "📊 Voor ouders: pictogram én woord")
	gelijk(UiTekst.ouders_niveau(4), "Speelt nu op: eind groep 4", "")
	gelijk(UiTekst.ouders_niveau(5), "Speelt nu op: groep 5", "")
	gelijk(UiTekst.ouders_gedaan(86, 12, 1), "86 sommen-beurten in 12 speeldagen", "")

## The logbook decides nothing: the band and every unlock are the same with
## it full or empty, and no code outside the logbook, its writer and its sheet
## so much as reads it.
func test_het_logboek_verandert_niets() -> void:
	var bewaard := State.s.duplicate(true)
	State.nieuw_spel()
	State.s["kunnen"] = 4
	State.s["dag"] = 12
	for i in 5:
		(State.s["gasten"] as Array).append(State.gasten_pool()[i])
	var meet := func() -> Array:
		var uit: Array = [State.band(), State.herbereken()]
		for id in Games.lijst():
			uit.append([id, Games.ontgrendeld(id)])
		return uit
	State.s["oefen"] = {}
	var leeg: Array = meet.call()
	State.s["oefen"] = MENGSEL.duplicate(true)
	var vol: Array = meet.call()
	gelijk(vol, leeg, "band en ontgrendeling gelijk, met of zonder logboek")
	State.s["oefen"] = {"kegels": {"n4": 500, "g4": 0, "dag": 12, "sinds": 1}}
	gelijk(meet.call(), leeg, "ook met een rampzalig logboek")
	State.s = bewaard
	# who reads it: only the logbook itself, State (writes, cleans), the start
	# sheet (opens the sheet) and the sheet
	var mag := ["res://hotel/oefenlog.gd", "res://ui/oudersblad.gd", "res://autoload/state.gd",
		"res://ui/startblad.gd"]
	var stapel: Array[String] = ["res://"]
	while not stapel.is_empty():
		var map: String = stapel.pop_back()
		var d := DirAccess.open(map)
		if d == null:
			continue
		for sub in d.get_directories():
			if not sub.begins_with(".") and sub != "tests" and sub != "build":
				stapel.append(map.path_join(sub))
		for f in d.get_files():
			if not f.ends_with(".gd") or f.begins_with("test_"):
				continue
			var pad := map.path_join(f)
			if mag.has(pad):
				continue
			var bron := FileAccess.get_file_as_string(pad)
			waar(not bron.contains("Oefenlog") and not bron.contains("\"oefen\"")
				and not bron.contains("UiOudersBlad"), "%s leest het logboek niet" % pad)

# ------------------------------------------------------------ het blad

func _onthoud_schil() -> void:
	UiIntro.duur_standaard = 600.0
	_onthoud_bestanden()
	_scherm_terug = Ui.get("_scherm")
	_rust_voor = Ui.rust_modus()
	_thema_terug = Vector2i(Ui.basis_maat(), 1 if bool(Ui.get("_ruim")) else 0)
	_wis_bestanden()

func _af_schil() -> void:
	await _weg()
	if Hits.voorrang_van() == UiIntro.EIGENAAR:
		Hits.voorrang("")
	UiIntro.duur_standaard = UiIntro.DUUR
	Ui.zet_rust_modus(_rust_voor)
	for p in Snd.get("_spelers"):
		(p as AudioStreamPlayer).stop()
		(p as AudioStreamPlayer).stream = null
	Snd._sfeer_stop()
	Ui.set("_scherm", _scherm_terug)
	if Ui.basis_maat() != _thema_terug.x or bool(Ui.get("_ruim")) != (_thema_terug.y == 1):
		Ui._bouw_thema(_thema_terug.x, _thema_terug.y == 1)
	_zet_bestanden_terug()

## Hotel `n`: day `dag`, `gasten` guests, logbook `oefen`, the sticker days of
## `gespeeld` — written as the game writes it.
func _hotel(n: int, dag: int, gasten: int, oefen: Dictionary, gespeeld := {}) -> void:
	var voor := State.hotel
	State.nieuw_spel()
	State.s["dag"] = dag
	State.s["kunnen"] = 5
	var pool := State.gasten_pool()
	for i in gasten:
		var g: Dictionary = pool[i]
		g["kamer"] = "kamer1"
		g["waar"] = "kamer1"
		g["behoefte"] = "eten"
		(State.s["gasten"] as Array).append(g)
	State.s["oefen"] = oefen.duplicate(true)
	State.s["gespeeld"] = gespeeld.duplicate(true)
	State.hotel = n
	State.start_gekozen()
	State.hotel = voor
	State.nieuw_spel()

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

func _druk(pad: String) -> bool:
	var k := _shell.get_node_or_null(BLAD + pad) as Button
	if k == null:
		fout("geen knop %s op het blad (titel %s)" % [pad, _titel()])
		return false
	k.pressed.emit()
	await _frames(4)
	return true

## Every single-line label whose text is wider than the label: cut off.
func _afgekapt(k: Node, uit: Array[String]) -> void:
	if k is Label:
		var l := k as Label
		if l.visible and l.autowrap_mode == TextServer.AUTOWRAP_OFF and not l.text.is_empty():
			var f := l.get_theme_font("font")
			var maat := l.get_theme_font_size("font_size")
			var nodig := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, maat).x
			if nodig > l.size.x + 1.0:
				uit.append("%s '%s' %.0f>%.0f" % [l.name, l.text, nodig, l.size.x])
		if l.visible and l.autowrap_mode != TextServer.AUTOWRAP_OFF and not l.text.is_empty() \
				and str(l.name) != "Titel":
			var f := l.get_theme_font("font")
			var regel := f.get_height(l.get_theme_font_size("font_size")) + float(l.get_theme_constant("line_spacing"))
			var nodig := float(l.get_line_count()) * regel
			if nodig > l.size.y + 1.0:
				uit.append("%s '%s' %d regels in %.0f" % [l.name, l.text, l.get_line_count(), l.size.y])
			if l.size.y > nodig + regel * 0.5:
				uit.append("%s '%s' een lege regel (%.0f voor %d)" % [l.name, l.text, l.size.y, l.get_line_count()])
		if l.visible and maxi(0, l.get_theme_font_size("font_size")) < UiThema.VLOER:
			uit.append("%s te klein" % l.name)
	for kind in k.get_children():
		_afgekapt(kind, uit)

func _blad_meten(maat: Vector2i, wat: String) -> void:
	var rol := _shell.get_node_or_null("Bladlaag/Blad/Midden/Blad/Rol") as Control
	waar(rol != null, "%s: een blad" % wat)
	if rol == null:
		return
	var zicht := rol.get_global_rect()
	waar(Rect2(Vector2.ZERO, Vector2(maat)).encloses(zicht), "%s: het blad staat in beeld (%s)" % [wat, str(zicht)])
	var sluit := _shell.get_node_or_null(BLAD + "Kop/Kterug") as Button
	waar(sluit != null, "%s: ✖ Sluiten staat er" % wat)
	if sluit != null:
		gelijk(sluit.text, UiTekst.SLUITEN, "%s: met pictogram en woord" % wat)
		var r := sluit.get_global_rect()
		waar(r.size.x >= 48.0 and r.size.y >= 48.0, "%s: Sluiten is een tikdoel (%s)" % [wat, str(r)])
		waar(zicht.grow(0.5).encloses(r), "%s: Sluiten zonder scrollen te zien" % wat)
	var kolom := _shell.get_node_or_null(BLAD.trim_suffix("/")) as Control
	var breed := zicht.size.x
	var vorige := Rect2()
	var n_lijnen := 0
	for kind in kolom.get_children():
		var c := kind as Control
		if c == null or not c.visible:
			continue
		var r := c.get_global_rect()
		waar(r.position.x >= zicht.position.x - 0.5 and r.end.x <= zicht.position.x + breed + 0.5,
			"%s: %s past in de breedte (%s in %s)" % [wat, c.name, str(r), str(zicht)])
		if vorige.size != Vector2.ZERO:
			waar(r.position.y >= vorige.end.y - 0.5, "%s: %s ligt nergens op" % [wat, c.name])
		vorige = r
		if str(c.name).begins_with("Lijn_"):
			n_lijnen += 1
			for sub in c.find_children("*", "Control", true, false):
				var sc := sub as Control
				if sc.visible and sc.size.x > 0.0:
					waar(r.grow(0.5).encloses(sc.get_global_rect()),
						"%s: %s/%s blijft in zijn vak" % [wat, c.name, sc.name])
	waar(n_lijnen >= 10, "%s: de leerlijnen staan er (%d)" % [wat, n_lijnen])
	var kapot: Array[String] = []
	_afgekapt(kolom, kapot)
	gelijk(kapot, [] as Array[String], "%s: niets afgekapt of te klein" % wat)
	# the strand bar carries its number
	var tafels := kolom.get_node_or_null("Lijn_tafels/Kolom/Balkrij/Procent") as Label
	waar(tafels != null and tafels.text == UiTekst.ouders_procent(88), "%s: tafels 88 %% naast de balk" % wat)

## The sheet on the three screens: opened from the start sheet, in view, the
## close button at the top, every strand inside the column, nothing on top of
## anything, nothing cut off; `✖ Sluiten` brings back the start sheet; the
## other hotel is one tap away; and the rekenwacht counted none of it.
func test_het_blad_past_op_drie_schermen() -> void:
	_onthoud_schil()
	_hotel(1, 12, 6, MENGSEL, {"sleutels": 4, "kegels": 11})
	_hotel(2, 3, 2, {})
	for maat in SCHERMEN:
		await _start(maat)
		var wat := str(maat)
		gelijk(_titel(), UiTekst.START_TERUG, "%s: het startblad" % wat)
		var knop := _shell.get_node_or_null(BLAD + "Knoppen/Kouders") as Button
		waar(knop != null, "%s: 📊 Voor ouders staat op het startblad" % wat)
		if knop == null:
			await _weg()
			continue
		gelijk(knop.text, UiTekst.OUDERS, "%s: de knop" % wat)
		var r := knop.get_global_rect()
		waar(r.size.x >= 48.0 and r.size.y >= 48.0, "%s: een tikdoel" % wat)
		var reken := Reken.totaal()
		await _druk("Knoppen/Kouders")
		gelijk(_titel(), UiTekst.OUDERS_TITEL, "%s: het blad voor ouders" % wat)
		var hotel := _shell.get_node_or_null(BLAD + "Kop/Hotel") as Label
		waar(hotel != null and hotel.text == UiTekst.ouders_hotel(1, 12, 6), "%s: hotel 1, dag 12, 6 gasten" % wat)
		var niveau := _shell.get_node_or_null(BLAD + "Niveau") as Label
		waar(niveau != null and niveau.text == UiTekst.ouders_niveau(4), "%s: speelt op eind groep 4" % wat)
		var gedaan := _shell.get_node_or_null(BLAD + "Gedaan") as Label
		waar(gedaan != null and gedaan.text == UiTekst.ouders_gedaan(57, 11, 2), "%s: %s" % [wat,
			gedaan.text if gedaan != null else "?"])
		await _frames(2)
		_blad_meten(maat, wat)
		# the order: played strands first, the never-played ones last and grey
		var kolom := _shell.get_node_or_null(BLAD.trim_suffix("/"))
		var volgorde: Array[String] = []
		for kind in kolom.get_children():
			if str(kind.name).begins_with("Lijn_"):
				volgorde.append(str(kind.name).trim_prefix("Lijn_"))
		gelijk(volgorde.slice(0, 4), ["plus-min", "tafels", "geld", "klok"] as Array[String],
			"%s: gespeelde lijnen eerst, in schoolvolgorde" % wat)
		var klok := kolom.get_node_or_null("Lijn_klok/Kolom/Balkrij/Oordeel") as Label
		waar(klok != null and klok.text == UiTekst.OUDERS_OORDEEL["lastig"], "%s: de klok is lastig" % wat)
		var plus := kolom.get_node_or_null("Lijn_plus-min/Kolom/Balkrij/Oordeel") as Label
		waar(plus != null and plus.text == UiTekst.OUDERS_OORDEEL["weinig"], "%s: plus en min te weinig" % wat)
		var lijn := kolom.get_node_or_null("Lijn_getallenlijn/Kolom/Kop/Oordeel") as Label
		waar(lijn != null and lijn.text == UiTekst.OUDERS_ONGEMETEN, "%s: het sleutelbord: nog niet gemeten" % wat)
		var welke := kolom.get_node_or_null("Lijn_getallenlijn/Kolom/Ongemeten") as Label
		waar(welke != null and welke.text == UiTekst.OUDERS_NOG_NIET_GEMETEN % Plakboek.kort("sleutels"),
			"%s: welk spel nog niet gemeten is" % wat)
		var delen := kolom.get_node_or_null("Lijn_delen/Kolom/Kop/Oordeel") as Label
		waar(delen != null and delen.text == UiTekst.OUDERS_NIET, "%s: delen nog niet gespeeld" % wat)
		waar(kolom.get_node_or_null("Lijn_tafels/Kolom/Spel_kegels") != null, "%s: kegels onder tafels" % wat)
		# the other hotel, and back
		await _druk("Wissel/Kouders2")
		var h2 := _shell.get_node_or_null(BLAD + "Kop/Hotel") as Label
		waar(h2 != null and h2.text == UiTekst.ouders_hotel(2, 3, 2), "%s: hotel 2" % wat)
		var g2 := _shell.get_node_or_null(BLAD + "Gedaan") as Label
		waar(g2 != null and g2.text == UiTekst.ouders_gedaan(0, 3, 0), "%s: hotel 2 heeft nog niets gemeten" % wat)
		await _druk("Kop/Kterug")
		gelijk(_titel(), UiTekst.START_TERUG, "%s: ✖ Sluiten: terug op het startblad" % wat)
		gelijk(Reken.totaal(), reken, "%s: de rekenwacht telde niets" % wat)
		gelijk(State.gestart(), false, "%s: er is nog niets gekozen" % wat)
		await _weg()
	await _af_schil()

## During play, through `🏨 Hotels`: the sheet shows the running hotel as it
## is now, and `✖ Sluiten` returns to the hotels sheet.
func test_tijdens_het_spelen_het_lopende_hotel() -> void:
	_onthoud_schil()
	_hotel(1, 5, 3, {"kegels": {"n4": 2, "g4": 2, "dag": 5, "sinds": 5}})
	await _start(Vector2i(1024, 768))
	gelijk(_titel(), UiTekst.START_TERUG, "het startblad")
	var tegel := _shell.get_node_or_null(BLAD + "Hotels/Khotel1") as Button
	waar(tegel != null, "hotel 1 staat er")
	if tegel != null:
		tegel.pressed.emit()
		await _frames(6)
	waar(State.gestart(), "hotel 1 speelt")
	Oefenlog.tel(State.s, "kegels", true, 4, 5)        # a turn just played, not saved yet
	_shell.call("_hotels")
	await _frames(4)
	gelijk(_titel(), UiTekst.HOTELS_TITEL, "🏨 Hotels")
	await _druk("Knoppen/Kouders")
	gelijk(_titel(), UiTekst.OUDERS_TITEL, "het blad voor ouders")
	var keer := _shell.get_node_or_null(BLAD + "Lijn_tafels/Kolom/Kop/Keer") as Label
	waar(keer != null and keer.text == UiTekst.ouders_keer(3), "de beurt van zojuist telt mee")
	await _druk("Kop/Kterug")
	gelijk(_titel(), UiTekst.HOTELS_TITEL, "terug op 🏨 Kies een hotel")
	await _af_schil()
