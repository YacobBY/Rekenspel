extends Proef
## The desk during a sum (play tests of 2026-12-17: "the reception in the
## evening has about 9 buttons plus 3 family labels, and the phone has 11 on a
## tiny room"; "on 800x360 a floating card covers the guest it asks about").
##
## While a HOTEL sum is on the glass (the check-in, the bill, any sum card that
## no running game owns) the hotel's game entries, the board on the wall, the
## bell and the lamp step aside, like the door signs and the lift
## (`Hits.plaats`, `Hits.SOM_WIJKT`) — and come back when it is gone.  What a
## game borrowed, the evening's families and everything during a game stay.

const KADERS := [Vector2(1000, 648), Vector2(360, 740), Vector2(733, 340), Vector2(558, 289)]

var _laag: Control = null
var _papier: UiRekenbalk = null
var _bewaard: Dictionary = {}
var _rust := false

# ------------------------------------------------------------------ harnas

## A bare frame of exactly `kader` with the maths bar on it (as `test_balk.gd`).
func _op(kader: Vector2) -> void:
	_bewaard = State.s.duplicate(true)
	_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	_papier = UiRekenbalk.new()
	_papier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_laag.add_child(_papier)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag, _papier)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Games.stop()
	Econ.rekening_stop()
	Hits.voorrang("")
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	Ui.zet_rust_modus(_rust)
	Ui.registreer_lagen(null, null, null)
	if _papier != null:
		_papier.queue_free()
		_papier = null
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Rooms.herstel()
	if not _bewaard.is_empty():
		State.s = _bewaard
		_bewaard = {}
	Games.hersteek()

## `n` guests of the pool, each in a real bed, the receptie in view.
func _wereld(n: int) -> Array:
	Rooms.herstel()
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in mini(n, bedden.size()):
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = str(g["kamer"])
		g["nachten"] = 100
		uit.append(g)
	State.s["gasten"] = uit
	Hotel.herstel_wereld()
	Hotel.naar_kamer("receptie")
	_leg_uit()
	return uit

## Everything the hotel hangs up, laid out as one drawn frame would.
func _leg_uit() -> void:
	Hotel.render()
	Games.hersteek()
	Hits.plaats()
	Hits.plaats()

## The hotel buttons of the room in view that lead away from a sum: the game
## entries, the board, the bell, the lamp, the door signs and the lift.
func _uitgangen() -> Array[String]:
	var uit: Array[String] = []
	for id in Hits.lijst():
		var s := Hits.spot(id)
		if s == null or s.kamer != World.kamer_nu():
			continue
		if id.begins_with("spel_") or id in ["prikbord", "bel", "lamp"] \
				or s.klas.contains("hotdeur"):
			uit.append(id)
	return uit

## On the glass: placed this pass, visible, its catch area too, in the probe.
func _op_het_glas(id: String) -> bool:
	var s := Hits.spot(id)
	return s != null and s.zichtbaar and is_instance_valid(s.knoop) \
		and s.knoop.is_visible_in_tree() and Hits.debug().has(id)

## Off the glass: not drawn, no catch area, not reported, so not tappable and
## not focusable (an invisible Control takes neither).
func _weg(id: String) -> bool:
	var s := Hits.spot(id)
	if s == null:
		return true
	var vang_weg: bool = s.vangvlak == null or not is_instance_valid(s.vangvlak) \
		or not s.vangvlak.visible
	return not s.zichtbaar and is_instance_valid(s.knoop) and not s.knoop.is_visible_in_tree() \
		and not Hits.debug().has(id) and vang_weg

func _keur_weg(ids: Array[String], wat: String) -> void:
	for id in ids:
		waar(_weg(id), "%s: %s staat niet op het glas" % [wat, id])

func _keur_terug(ids: Array[String], wat: String) -> void:
	for id in ids:
		waar(_op_het_glas(id), "%s: %s staat er weer" % [wat, id])

# ----------------------------------------------------- 1. tijdens een hotelsom

## The check-in at the desk, on four frames: before the bell every way out is
## there; while its two sums are up none of them is; the room question (no sum)
## brings them all back — the bell excepted, which stands only while nobody is
## at the desk.
func test_tijdens_de_incheck_wijken_de_hotelknoppen() -> void:
	for kader in KADERS:
		_op(kader)
		_wereld(4)
		var wat := str(kader)
		var voor := _uitgangen()
		var spellen := voor.filter(func(id: String) -> bool: return id.begins_with("spel_"))
		waar(not spellen.is_empty(), "%s: er hangen spelknoppen in de receptie (%s)" % [wat, str(voor)])
		for id in ["prikbord", "bel", Hotel.lift_knop_id("receptie")]:
			waar(voor.has(id), "%s: %s hangt er voor de bel" % [wat, id])
		_keur_terug(voor, "%s, voor de bel" % wat)
		Hotel.bel()
		_leg_uit()
		var v = State.s["checkin"]
		waar(v != null, "%s: er checkt iemand in" % wat)
		if v == null:
			_af()
			continue
		waar(Ui.som_in_beeld(), "%s: de incheckvraag is een som" % wat)
		waar(Hits.debug().has("ci_som") and Hits.debug().has("ci_som_keuzes"),
			"%s: de vraag en haar strook staan er" % wat)
		_keur_weg(voor, "%s, vraag 1" % wat)
		# question 2 is a sum as well
		v["invoer"] = str(int(v["nieuw"]))
		Hotel.antwoord1()
		_leg_uit()
		gelijk(int(v["stap"]), 2, "%s: vraag 2" % wat)
		waar(Ui.som_in_beeld(), "%s: vraag 2 is een som" % wat)
		_keur_weg(voor, "%s, vraag 2" % wat)
		# the room question asks no sum: everything is back
		Hotel.antwoord2(Sommen.vergelijk(int(v["dagen"]), int(v["nieuw"]), int(v["voorraad"])))
		_leg_uit()
		gelijk(int(v["stap"]), 3, "%s: nu de kamer" % wat)
		waar(not Ui.som_in_beeld(), "%s: de kamervraag is geen som" % wat)
		var terug: Array[String] = []
		for id in voor:
			if id != "bel":
				terug.append(id)
		_keur_terug(terug, "%s, na de som" % wat)
		_af()

## The bill in the evening: while its sum is up the ways out are gone, the
## bill's own counter and purse are not in the way, and once the sum is right
## (the coins are counted, no sum on the glass) they are back.
func test_tijdens_de_rekening_wijken_ze_ook() -> void:
	for kader in KADERS:
		_op(kader)
		var gasten := _wereld(3)
		var wat := str(kader)
		var g0: Dictionary = gasten[0]
		g0["nachten"] = 1
		g0["geslapen"] = 1
		g0["prijs"] = 4
		g0["betaald"] = 4
		State.s["uitcheck"] = [str(g0["id"])]
		Hotel.avondronde()
		_leg_uit()
		var voor := _uitgangen()
		waar(voor.has("lamp") and voor.has("prikbord"), "%s: de lamp en het prikbord hangen er (%s)"
			% [wat, str(voor)])
		Hotel.reken_af(str(g0["id"]))
		_leg_uit()
		waar(Ui.som_in_beeld(), "%s: de rekening is een som" % wat)
		gelijk(Ui.som_kaart_in_beeld(), "rek_som", "%s: en het is de rekening" % wat)
		_keur_weg(voor, "%s, de rekening" % wat)
		await Econ.som_ok(4)
		_leg_uit()
		waar(not Ui.som_in_beeld(), "%s: tellen is geen som" % wat)
		_keur_terug(voor.filter(func(id: String) -> bool: return Hits.spot(id) != null),
			"%s, na de som" % wat)
		_af()

## A button a sum's owner borrowed (`Hits.leen`) is its tool and stays; the
## evening's families stay too — tapping one is how the next bill begins.
func test_geleend_en_de_familie_blijven() -> void:
	_op(Vector2(1000, 648))
	var gasten := _wereld(3)
	var g0: Dictionary = gasten[0]
	State.s["uitcheck"] = [str(g0["id"])]
	Hotel.avondronde()
	_leg_uit()
	var spel := ""
	for id in _uitgangen():
		if id.begins_with("spel_"):
			spel = id
			break
	waar(spel != "", "er hangt een spelknop")
	waar(Hits.leen(spel, "proef", func(_s) -> void: pass), "de proef leent %s" % spel)
	Ui.somkaart({"x": 60.0, "z": 60.0}, "3 + 2 =", {"id": "proef_som", "door": "proef",
		"kamer": "receptie", "regel": "Hondje telt 3 + 2", "goed": 5})
	Hits.plaats()
	Hits.plaats()
	waar(Ui.som_in_beeld(), "er staat een som in beeld")
	waar(_op_het_glas(spel), "de geleende %s blijft" % spel)
	waar(_op_het_glas("av_" + str(g0["id"])), "de familie blijft")
	for id in ["prikbord", "lamp"]:
		waar(_weg(id), "%s wijkt" % id)
	Hits.geef_terug("proef")
	Hits.weg("proef_som")
	_af()

## During a GAME nothing changes: a game hides the hotel's buttons itself and
## keeps what the hotel hangs up for it (`data.spel`) — this rule may not take
## that away.  Without a game the same button steps aside.
func test_tijdens_een_spel_verandert_niets() -> void:
	_op(Vector2(1000, 648))
	_wereld(3)
	var maak := func() -> void:
		Hits.maak({"id": "spel_proefje", "door": Games.EIGENAAR, "kamer": "receptie",
			"x": 20.0, "z": 60.0, "y": 12.0, "icoon": "🧪", "label": "Proef",
			"klas": "hotgame", "data": {"spel": "proefspel"}})
	maak.call()
	Ui.somkaart({"x": 60.0, "z": 60.0}, "3 + 2 =", {"id": "proef_som", "door": "proefspel",
		"kamer": "receptie", "regel": "Hondje telt 3 + 2", "goed": 5})
	Hits.voorrang("proefspel")
	Hits.plaats()
	waar(Ui.som_in_beeld(), "de som van het spel staat in beeld")
	waar(_op_het_glas("spel_proefje"), "met een spel: wat het hotel voor het spel ophangt blijft")
	waar(_weg("prikbord"), "met een spel: het prikbord was al weg (het spel heeft voorrang)")
	Hits.voorrang("")
	Hits.plaats()
	waar(_weg("spel_proefje"), "zonder spel: dezelfde knop wijkt voor de som")
	Hits.weg("proef_som")
	Hits.plaats()
	waar(_op_het_glas("spel_proefje"), "zonder som: hij is terug")
	Hits.weg("spel_proefje")
	_af()
