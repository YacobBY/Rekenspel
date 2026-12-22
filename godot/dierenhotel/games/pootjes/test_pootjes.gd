extends Proef
## pootjes — Laarsjes voor alle poten (tuin), headless.
##
## Fase 1: de pure beurt van `beurt.gd` voor elke groep, elk aantal gasten
## (1 … 8), zestig dagen en 0 … 2 ganzen: de som van twee producten, de
## klassieke vergissingen als afleiders, de tweede kaart van groep 5 (doosjes
## naar boven afronden of de prijs ≤ €100) en elke zin van het spel.

const Beurt := preload("res://games/pootjes/beurt.gd")
const Spel := preload("res://games/pootjes/spel.gd")

const SPEL := "pootjes"
const KAMER := "tuin"
const KAART := "pj_som"
const STROOK := "pj_som_keuzes"
const TAG := "pj_tal"
const REK := "pj_rek"
const RUST := "rust_pj_rek"

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## The four choices a `goed: n` strip shows for this card, as `Ui` builds them.
func _strook(kaart: Dictionary, zaad: int, mijd: Array = []) -> Array[int]:
	var o := {"liever": kaart["liever"], "min": int(kaart["min"]),
		"max": int(kaart["max"]), "spreid": true}
	if not mijd.is_empty():
		# after a nap Ui drops the slips and draws three new wrong ones
		o["mijd"] = mijd
		o["liever"] = []
	return Afleiders.vier(int(kaart["goed"]), zaad, o)

## The seed the game screen gives card `kaart` (1 or 2) of turn `nr` on `dag`.
func _zaad(dag: int, nr: int, kaart: int) -> int:
	return (hash(Spel.KAART_ID) % 100003) + dag * 17 + nr * 7 + kaart * 3

## Blind check 2026-12-11: with three named slips the right answer was never the
## smallest or largest choice (card 1) and always the third button (the price).
## Over N 1..8 × 60 days per band, every place holds it in 15–35 % of the turns.
func test_het_goede_antwoord_staat_overal() -> void:
	for band in [4, 5]:
		for welke in [1, 2]:
			if band == 4 and welke == 2:
				continue
			var plek := [0, 0, 0, 0]
			var totaal := 0
			for n in range(1, 9):
				for dag in 60:
					var b := Beurt.maak(n, band, dag)
					var kaart: Dictionary = b if welke == 1 else b["kaart2"]
					var vier := _strook(kaart, _zaad(dag, 0, welke))
					plek[vier.find(int(kaart["goed"]))] += 1
					totaal += 1
			for i in 4:
				var deel := float(plek[i]) / float(totaal)
				waar(deel >= 0.15 and deel <= 0.35,
					"groep %d kaart %d: plek %d heeft het antwoord in %d van %d" % [
						band, welke, i + 1, plek[i], totaal])
	# the price card names real slips: the forgotten carry
	waar(Beurt.prijs_kaart(28, 3)["liever"].has(64), "28 × €3: 64 (onthouden vergeten)")

# ------------------------------------------------------------------ fase 1

func test_de_voorbeelden_uit_het_ontwerp() -> void:
	# groep 4: zes viervoeters en drie met twee poten
	gelijk(Beurt.som(6, 3, 4), "6 × 4 + 3 × 2 =", "de som van groep 4")
	gelijk(4 * 6 + 2 * 3, 30, "6 × 4 + 3 × 2 = 30")
	gelijk(Beurt.liever(6, 3)[0], 2 * 6 + 4 * 3, "eerst de verwisselde tafels")
	waar(not Beurt.liever(6, 3).has(30), "het antwoord is geen afleider")
	# groep 3 telt door
	gelijk(Beurt.som(2, 2, 3), "4 + 4 + 2 + 2 =", "de som van groep 3")
	# alleen ganzen / eendjes
	gelijk(Beurt.som(0, 3, 4), "3 × 2 =", "zonder viervoeters")
	# groep 5: doosjes naar boven afronden, de prijs in hele euro's
	var d := Beurt.doos_kaart(30, 8)
	gelijk(int(d["goed"]), 4, "30 laarsjes in doosjes van 8: 4 doosjes")
	gelijk(str(d["som"]), "30 laarsjes, 8 per doosje", "regel 2 van de doosjes")
	gelijk(str(d["regel"]), "Hoeveel doosjes voor alle laarsjes?", "de doosvraag (één lezing: alle laarsjes)")
	waar(d["liever"].has(3), "3 (de rest vergeten) is een afleider")
	gelijk(int(Beurt.doos_kaart(28, 6)["goed"]), 5, "28 in doosjes van 6: 5")
	gelijk(int(Beurt.doos_kaart(24, 6)["goed"]), 4, "24 in doosjes van 6: precies 4")
	var p := Beurt.prijs_kaart(28, 3)
	gelijk(int(p["goed"]), 84, "28 × €3 = €84")
	gelijk(str(p["som"]), "28 × €3 =", "de prijssom")
	# een echte beurt: N 6, de gans Gerrit is de vijfde gast van de pool
	var b := Beurt.maak(6, 4, 2)
	gelijk(int(b["ganzen"]), 1, "bij 6 gasten is er één gans")
	gelijk(int(b["vier"]), 5, "vijf viervoeters")
	gelijk(int(b["twee"]), 1 + int(b["eenden"]), "de gans en de eendjes")
	gelijk(int(b["goed"]), 4 * 5 + 2 * int(b["twee"]), "T = 4·vier + 2·twee")
	gelijk(str(b["som"]), "5 × 4 + %d × 2 =" % int(b["twee"]), "de som op de kaart")
	waar(b["kaart2"].is_empty(), "groep 4 heeft één kaart")
	waar(not Beurt.maak(6, 5, 2)["kaart2"].is_empty(), "groep 5 heeft een tweede kaart")

## Every animal at the rack stands on its own (speeltest 2026-12-17: the row
## along x was one clump, nobody could count legs per animal): for every mix of
## four-legged, geese and ducks, two big animals either stand side by side (far
## enough apart across the screen, x − z) or a row apart (x + z, the heads in
## front clear of the legs behind), the small ducks in front of them; everybody
## stays on the free lawn.
func test_de_dieren_staan_los_van_elkaar() -> void:
	var r := Rooms.get_kamer(KAMER)
	var hinkel: Dictionary = r.zones["hinkel"]
	var vast: Array = []
	for h in Rooms.hindernissen(KAMER):
		if h.has("x"):
			vast.append(Vector2(float(h["x"]), float(h["z"])))
	for vier in range(0, 9):
		for twee in range(0, 9 - vier):
			for eenden in range(0, 7):
				var wat := "%d viervoeters, %d ganzen, %d eendjes" % [vier, twee, eenden]
				var o := Spel.plekken(vier, twee, eenden)
				var dieren: Array = o["dieren"]
				var ducks: Array = o["eenden"]
				gelijk(dieren.size(), vier + twee, "%s: een plek per gast" % wat)
				gelijk(ducks.size(), eenden, "%s: een plek per eendje" % wat)
				var alle: Array = []
				for i in dieren.size():
					alle.append([dieren[i], "vier" if i < vier else "gans"])
				for p in ducks:
					alle.append([p, "eend"])
				for a in alle.size():
					var pa: Vector2 = alle[a][0]
					waar(pa.x >= 10.0 and pa.x <= 126.0 and pa.y >= 10.0 and pa.y <= 126.0,
						"%s: %s staat in de tuin" % [wat, str(pa)])
					waar(not (pa.x >= hinkel["x0"] - 6 and pa.x <= hinkel["x1"] + 6
						and pa.y >= hinkel["z0"] - 6 and pa.y <= hinkel["z1"] + 6),
						"%s: %s niet op het hinkelpad" % [wat, str(pa)])
					waar(not (pa.x >= Spel.REK_X - 14.0 and pa.x <= Spel.REK_X + 14.0
						and pa.y >= Spel.REK_Z - 10.0 and pa.y <= Spel.REK_Z + 10.0),
						"%s: %s niet in het rek" % [wat, str(pa)])
					waar(pa.distance_to(Vector2(Spel.DOOS_X, Spel.DOOS_Z)) >= 11.0,
						"%s: %s niet op de doosjes" % [wat, str(pa)])
					for v in vast:
						waar(pa.distance_to(v) >= 11.0, "%s: %s niet in %s" % [wat, str(pa), str(v)])
					for b in range(a + 1, alle.size()):
						var pb: Vector2 = alle[b][0]
						var opzij := absf((pa.x - pa.y) - (pb.x - pb.y))
						var diep := absf((pa.x + pa.y) - (pb.x + pb.y))
						var eend_a := str(alle[a][1]) == "eend"
						var eend_b := str(alle[b][1]) == "eend"
						if eend_a and eend_b:
							waar(opzij >= 8.5 or diep >= 20.0,
								"%s: eendjes %s en %s staan los (%.1f opzij)" % [wat, str(pa), str(pb), opzij])
						elif eend_a or eend_b:
							# a duck is low: in front of the big ones it hides no leg
							var eend: Vector2 = pa if eend_a else pb
							var groot: Vector2 = pb if eend_a else pa
							waar(eend.x + eend.y - (groot.x + groot.y) >= 24.0,
								"%s: eendje %s staat voor %s" % [wat, str(eend), str(groot)])
						else:
							# side by side (a guest is ~30 across, its plate has a margin) or a
							# row apart (a guest is ~60 deep: the heads in front stay under the
							# legs behind, half a step aside)
							# eight big guests do not fit the lawn without some overlap: the
							# front four stand a little closer to the legs behind
							var mag := 14.0 if vier + twee <= 7 else 9.0
							waar((diep < 1.0 and opzij >= 26.0) or (diep >= 44.0 and opzij >= mag),
								"%s: %s en %s staan los (%.1f opzij, %.1f diep)" % [wat, str(pa), str(pb), opzij, diep])

func test_de_pool_heeft_de_gans_op_plek_vijf() -> void:
	var pool := State.gasten_pool()
	for n in range(1, 9):
		var g := 0
		for i in n:
			if str(pool[i]["kind"]) == "gans":
				g += 1
		gelijk(Beurt.ganzen_in_pool(n), g, "ganzen onder de eerste %d gasten" % n)
	for i in pool.size():
		waar(Beurt.POTEN.has(str(pool[i]["kind"])), "%s heeft een aantal poten" % pool[i]["kind"])

func test_groep3_telt_door() -> void:
	groep3()
	gelijk(State.vloer, 3, "groep3() verlaagt de vloer")
	for n in range(1, 9):
		for dag in 60:
			var b := Beurt.maak(n, 3, dag)
			waar(int(b["vier"]) <= Beurt.VIER_MAX_G3, "groep 3: hoogstens drie viervoeters")
			waar(int(b["goed"]) <= 20, "groep 3 blijft tot 20 (%d)" % int(b["goed"]))
			waar(not str(b["som"]).contains("×"), "groep 3 telt op, geen ×")
			waar(b["kaart2"].is_empty(), "groep 3 heeft één kaart")
			var los := 0
			for deel in str(b["som"]).trim_suffix(" =").split(" + "):
				los += int(deel)
			gelijk(los, int(b["goed"]), "de optelling is het antwoord")

func test_dezelfde_argumenten_dezelfde_beurt() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in [1, 2, 7, 30]:
				gelijk(Beurt.maak(n, band, dag), Beurt.maak(n, band, dag),
					"groep %d, N %d, dag %d is elke keer dezelfde beurt" % [band, n, dag])
	var anders := 0
	for dag in 20:
		if int(Beurt.maak(6, 4, dag)["goed"]) != int(Beurt.maak(6, 4, dag + 1)["goed"]):
			anders += 1
	waar(anders >= 5, "de eendjes wisselen per dag (%d van 20)" % anders)

func test_bereik_voor_elke_n_en_dag() -> void:
	var soorten := {}
	var dozen := {}
	var afgerond := 0
	for band in [4, 5]:
		for n in range(1, 9):
			for ganzen in range(0, mini(n, 2) + 1):
				for dag in 60:
					var b := Beurt.maak(n, band, dag, ganzen)
					var v := int(b["vier"])
					var t := int(b["twee"])
					gelijk(v, n - ganzen, "elke viervoeter-gast doet mee")
					gelijk(int(b["goed"]), 4 * v + 2 * t, "T = 4·vier + 2·twee")
					gelijk(int(b["goed"]), 4 * n + 2 * (int(b["eenden"]) - ganzen),
						"de schaalregel T = 4·N + 2·(e − g)")
					var lo: int = Beurt.EENDEN[band][0]
					var hi: int = Beurt.EENDEN[band][1]
					waar(int(b["eenden"]) >= lo and int(b["eenden"]) <= hi, "eendjes in bereik")
					waar(int(b["goed"]) <= 46, "T ≤ 46 (%d)" % int(b["goed"]))
					waar(v + t <= 14, "hoogstens 14 dieren bij het rek")
					var k: Dictionary = b["kaart2"]
					if band == 4:
						waar(k.is_empty(), "groep 4: één kaart")
						continue
					soorten[str(k["soort"])] = true
					gelijk(int(k["t"]), int(b["goed"]), "kaart 2 gaat over dezelfde laarsjes")
					if str(k["soort"]) == "doos":
						var per := int(k["per"])
						dozen[per] = true
						waar(per in Beurt.DOZEN, "doosjes van 6 of 8")
						var g := int(k["goed"])
						waar((g - 1) * per < int(b["goed"]) and g * per >= int(b["goed"]),
							"%d in doosjes van %d: %d is naar boven afgerond" % [int(b["goed"]), per, g])
						if int(b["goed"]) % per != 0:
							afgerond += 1
					else:
						waar(int(k["goed"]) <= Beurt.PRIJS_MAX, "de prijs ≤ €100")
						gelijk(int(k["goed"]), int(b["goed"]) * int(k["per"]), "prijs = T × p")
						gelijk(dag % 2, 1, "de prijs op een oneven dag")
	waar(soorten.has("doos") and soorten.has("prijs"), "groep 5 kent doosjes en de prijs")
	waar(dozen.has(6) and dozen.has(8), "doosjes van 6 en van 8")
	waar(afgerond > 100, "meestal moet er naar boven worden afgerond (%d)" % afgerond)

func test_precies_een_goed_antwoord_op_de_strook() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in 60:
				var b := Beurt.maak(n, band, dag)
				var kaarten: Array = [b]
				if not b["kaart2"].is_empty():
					kaarten.append(b["kaart2"])
				for kaart in kaarten:
					var goed := int(kaart["goed"])
					var vier := _strook(kaart, _zaad(dag, 0, 1 if kaart == b else 2))
					gelijk(vier.size(), 4, "vier keuzes")
					var keer := 0
					var gezien := {}
					for v in vier:
						if v == goed:
							keer += 1
						waar(v > 0, "geen 0 of minder op de strook")
						waar(not gezien.has(v), "geen dubbele keuze")
						gezien[v] = true
					gelijk(keer, 1, "precies één goed antwoord (%s)" % str(vier))
					# plausibel: de foute keuzes zijn de klassieke vergissingen
					var uit_lijst := 0
					for v in vier:
						if v != goed and kaart["liever"].has(v):
							uit_lijst += 1
					# spread: the slips come first per side, a side without
					# enough of them is filled with neighbours
					waar(uit_lijst >= 1, "een echte vergissing op de strook (%s)" % str(vier))
					# na een dutje: hetzelfde goede antwoord, drie nieuwe foute
					var mijd: Array = []
					for v in vier:
						if v != goed:
							mijd.append(v)
					var na := _strook(kaart, dag, mijd)
					waar(na.has(goed), "na een dutje staat het antwoord er nog")
					var nieuw := 0
					for v in na:
						if v != goed and not mijd.has(v):
							nieuw += 1
					gelijk(nieuw, 3, "na een dutje drie nieuwe foute keuzes")

func test_elke_zin_past() -> void:
	var zinnen: Array[String] = Beurt.zinnen()
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in 4:
				var b := Beurt.maak(n, band, dag)
				zinnen.append(Beurt.zin(b))
				if not Beurt.zin2(b).is_empty():
					zinnen.append(Beurt.zin2(b))
				var tekens: Array[String] = Ui.mist_tekens(str(b["som"]))
				gelijk(tekens, [] as Array[String], "de som %s staat in de fonts" % b["som"])
				if not b["kaart2"].is_empty():
					gelijk(Ui.mist_tekens(str(b["kaart2"]["som"])), [] as Array[String],
						"regel 2 van kaart 2 staat in de fonts")
	for zin in zinnen:
		waar(Ui.keur_regel("pootjes", zin), "%s: ≤ 8 woorden en ≤ 40 tekens" % zin)
		gelijk(Ui.mist_tekens(zin), [] as Array[String], "%s staat in de fonts" % zin)
	waar(Ui.keur_taak("pootjes", Beurt.T_TAAK), "het takenbriefje ≤ 6 woorden")
	gelijk(Beurt.zin(Beurt.maak(3, 4, 1)), "👢 Hoeveel laarsjes voor alle poten?", "de vraag")

func test_keur() -> void:
	var b := Beurt.maak(7, 5, 3)
	waar(Beurt.keur(b, int(b["goed"])), "het goede antwoord")
	waar(not Beurt.keur(b, int(b["goed"]) + 2), "een fout antwoord")
	waar(Beurt.keur(b, int(b["kaart2"]["goed"]), 2), "het goede antwoord van kaart 2")
	waar(not Beurt.keur(Beurt.maak(7, 4, 3), 1, 2), "groep 4 heeft geen kaart 2")

# ------------------------------------------------------------------ fase 2: harnas

func _op(kader := Vector2(1000, 648)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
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
	Hotel.herstel_inrichting()
	Games.hersteek()

## `n` guests from the pool, each in a real bed (every bed place filled first).
func _wereld(n: int, band: int, dag := 2) -> Array:
	State.nieuw_spel()
	Rooms.herstel()
	for kamer in ["kamer1", "kamer2"]:
		for _i in 8:
			if Rooms.vrije_bedplekken(kamer).is_empty():
				break
			if Rooms.meubel_zet(kamer, "bed").is_empty():
				break
	State.s["meubels"] = Rooms.meubels()
	State.s["meubelNr"] = Rooms.nr_stand()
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
		g["waar"] = str(g["kamer"])
		g["nachten"] = 100
		g["behoefte"] = "eten"
		g["blij"] = false
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)
	World.zet_dag(dag)
	if band < State.BAND_MIN:
		groep3()
		State.s["kunnen"] = band
	else:
		State.vloer = State.BAND_MIN
	gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

## The names of the buttons on the strip, in order.
func _knoppen() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _druk(naam: String) -> bool:
	var strook := _knoop(STROOK)
	if strook == null:
		fout("er is geen antwoordstrook")
		return false
	var k := strook.get_node_or_null("Rij/" + naam)
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_knoppen())])
		return false
	(k as BaseButton).pressed.emit()
	return true

func _druk_getal(n: int) -> bool:
	return _druk("Kn%d" % n)

func _fout_getal(goed: int) -> String:
	for k in _knoppen():
		if k != "Kn%d" % goed:
			return k
	return ""

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(KAART)
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _spel() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _laarzen() -> int:
	var n := 0
	for i in 16:
		if not World.decor_plek(Spel.LAARS_ID % i, KAMER).is_empty():
			n += 1
	return n

# ------------------------------------------------------------------ fase 2: het spel

func test_de_definitie_in_de_tuin() -> void:
	waar(Games.lijst().has(SPEL), "pootjes staat in de registry")
	var def: Dictionary = Games.definitie(SPEL)
	gelijk(str(def.get("kamer", "")), KAMER, "in de tuin")
	gelijk(str(def["hotspot"]["icoon"]), "👢", "het pictogram van de ingang")
	gelijk(str(def["hotspot"]["label"]), "Laarsjes", "het woord van de ingang")
	gelijk(str(def["taak"]["tekst"]), Beurt.T_TAAK, "het takenbriefje")
	waar(bool(def["unlock"].call(1, 4)), "open vanaf één gast")
	waar(not bool(def["unlock"].call(0, 4)), "dicht zonder gasten")
	for naam in ["pootjes_rek", "pootjes_eend", "pootjes_laars", "pootjes_doos"]:
		waar(Art.heeft_model(naam), "%s is geregistreerd" % naam)

func test_een_beurt_groep4_met_een_misser() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(6, 4)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	await _wacht(0.3)
	gelijk(World.kamer_nu(), KAMER, "de camera staat in de tuin")
	waar(not World.decor_plek(REK, KAMER).is_empty(), "het rek staat er")
	var b := _beurt()
	gelijk(b, Beurt.maak(6, 4, 2, 1), "de beurt: 6 gasten, Gerrit de gans, dag 2")
	var spel := _spel()
	var rij: Array = spel.rij()
	gelijk(rij.size(), 6, "alle zes gasten bij het rek")
	gelijk(str(State.gast_van(str(rij[5]))["kind"]), "gans", "de gans staat achteraan")
	for i in rij.size():
		waar(ctx_er(str(rij[i]), spel._plek(i)), "%s staat op zijn plek" % rij[i])
	for j in int(b["eenden"]):
		waar(not World.decor_plek(Spel.EEND_ID % j, KAMER).is_empty(), "eendje %d is er" % j)
	gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b), "de vraag op de kaart")
	gelijk(_laarzen(), 0, "nog geen laarsjes uitgedeeld")
	var gast := str(_stand()["gast"])
	var voor := beeld(SPEL)
	_druk(_fout_getal(int(b["goed"])))
	gelijk(str(_stand()["stap"]), "som", "een misser: dezelfde vraag")
	gelijk(int(_stand()["missers"]), 1, "de misser is geteld")
	waar(is_sip(gast), "het dier is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	gelijk(_laarzen(), 0, "een misser deelt niets uit")
	waar(Hits.spot(TAG) == null, "geen getal na een misser")
	gelijk(int(State.s["sterren"]), sterren, "geen ster na een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(beeld(SPEL), voor, "na de pauze: alles als voor de misser, geen hulp")
	_druk_getal(int(b["goed"]))
	gelijk(str(_stand()["stap"]), "af", "goed: de beurt is af")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor meedoen")
	await _wacht(0.2)
	gelijk(_laarzen(), 6, "pas nu laarsjes voor elk dier")
	waar(Hits.spot(TAG) != null, "het getal op het rek")
	await _wacht(Spel.AF_S + 0.4)
	gelijk(Games.actief(), "", "het spel sloot zichzelf")
	_af()

func ctx_er(id: String, plek: Vector2) -> bool:
	var d = World.dier(id)
	return d != null and d.kamer == KAMER and Vector2(d.x, d.z).distance_to(plek) <= 3.0

## Groep 5: card 2 comes BEFORE the boots are handed out, and its own number
## stands in the world — an open sample box with its 6 or 8 boots, or one boot
## with its price — never the answer (review golf3: the boots were on already
## and 8 / €3 were only text).  A miss on card 2 survives ⬅ Terug.
func test_groep5_twee_kaarten() -> void:
	alleen_spellen([SPEL])
	for dag in [2, 3]:
		_op()
		_wereld(7, 5, dag)
		var sterren := int(State.s["sterren"])
		waar(Games.start(SPEL), "dag %d: het spel start" % dag)
		await _wacht(0.3)
		var b := _beurt()
		var k2: Dictionary = b["kaart2"]
		gelijk(str(k2["soort"]), "doos" if dag % 2 == 0 else "prijs", "dag %d: de tweede kaart" % dag)
		waar(World.decor_plek(Spel.VOORBEELD_ID, KAMER).is_empty(), "dag %d: nog geen voorbeeld bij kaart 1" % dag)
		_druk_getal(int(b["goed"]))
		gelijk(str(_stand()["stap"]), "kaart2", "dag %d: na kaart 1 de tweede kaart" % dag)
		gelijk(int(State.s["sterren"]), sterren, "dag %d: nog geen ster na kaart 1" % dag)
		await _wacht(0.9)
		gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin2(b), "dag %d: de tweede vraag" % dag)
		for ronde in ["kaart 2", "na ⬅ Terug"]:
			var wat := "dag %d, %s" % [dag, ronde]
			gelijk(_laarzen(), 0, "%s: de laarsjes staan nog in het rek" % wat)
			waar(Hits.spot(TAG) != null, "%s: het getal van kaart 1 op het rek" % wat)
			var vb := World.decor_plek(Spel.VOORBEELD_ID, KAMER)
			waar(not vb.is_empty(), "%s: het getal van kaart 2 staat in de wereld" % wat)
			if str(k2["soort"]) == "doos":
				gelijk(str(vb.get("model", "")), Spel.DOOS_MODEL, "%s: een open doosje" % wat)
				gelijk(int((vb.get("params", {}) as Dictionary).get("per", 0)), int(k2["per"]),
					"%s: met %d laarsjes erin, niet het antwoord" % [wat, int(k2["per"])])
			else:
				var prijs := Hits.spot(Spel.PRIJS_ID)
				waar(prijs != null, "%s: het prijsje bij het laarsje" % wat)
				if prijs != null:
					gelijk(Proef._wat_er_staat(prijs.knoop as Control).split(" ")[0], "€%d" % int(k2["per"]),
						"%s: de prijs van één laarsje" % wat)
			waar(World.decor_plek(Spel.DOOS_ID, KAMER).is_empty(), "%s: nog geen stapel doosjes" % wat)
			if ronde == "kaart 2":
				_druk(_fout_getal(int(k2["goed"])))
				gelijk(str(_stand()["stap"]), "kaart2", "%s: een misser op kaart 2" % wat)
				gelijk(_laarzen(), 0, "%s: een misser deelt niets uit" % wat)
				await _wacht(Ui.MIS_PAUZE + 0.25)
				Games.stop()
				waar(Games.start(SPEL), "%s: het spel start weer" % wat)
				await _wacht(0.3)
				gelijk(str(_stand()["stap"]), "kaart2", "%s: de tweede vraag staat nog open" % wat)
				gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin2(b), "%s: dezelfde tweede vraag" % wat)
		_druk_getal(int(k2["goed"]))
		gelijk(str(_stand()["stap"]), "af", "dag %d: af" % dag)
		gelijk(int(State.s["sterren"]), sterren + 1, "dag %d: de ster" % dag)
		await _wacht(0.2)
		gelijk(_laarzen(), 7, "dag %d: pas nu laarsjes voor elk dier" % dag)
		gelijk(World.decor_plek(Spel.DOOS_ID, KAMER).is_empty(), dag % 2 == 1,
			"dag %d: doosjes alleen bij de doosvraag" % dag)
		if dag % 2 == 0:
			gelijk(int((World.decor_plek(Spel.DOOS_ID, KAMER).get("params", {}) as Dictionary).get("n", 0)),
				int(k2["goed"]), "dag %d: de doosjes komen, zoveel als het antwoord" % dag)
		_af()

## R1 with the real Rekenwacht: per band a small and a large N, with a miss.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [3, 3, false], [1, 4, false], [4, 4, true], [6, 4, false],
			[7, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_op()
		_wereld(n, band, 2)
		Reken.voor_test()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		await _wacht(0.3)
		var b := _beurt()
		if mis:
			_druk(_fout_getal(int(b["goed"])))
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_druk_getal(int(b["goed"]))
		if not b["kaart2"].is_empty():
			await _wacht(0.9)
			_druk_getal(int(b["kaart2"]["goed"]))
		gelijk(str(_stand()["stap"]), "af", "%s: af" % wat)
		await _wacht(Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", "%s: het spel sloot zichzelf, zonder tik" % wat)
		var rb := Reken.beurt()
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		var kaarten := 1 if b["kaart2"].is_empty() else 2
		gelijk(r, kaarten + (1 if mis else 0), "%s: elke tik is reken" % wat)
		gelijk(s, 0, "%s: geen speltik" % wat)
		waar(r >= s + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(int(rb["goed"]), kaarten, "%s: Reken.goed per kaart" % wat)
		_af()

## R2: a question with a miss comes back UNCHANGED after ⬅ Terug, a reload,
## a new day, another band and a guest fewer; nothing is won before it.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(5, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	await _wacht(0.3)
	var b := _beurt()
	var knoppen := _knoppen()
	var regel := _kaart_tekst("Kolom/Regel")
	_druk(_fout_getal(int(b["goed"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder"]:
		Games.stop()
		match stap:
			"herladen":
				State.s = JSON.parse_string(JSON.stringify(State.s))
			"een nieuwe dag":
				State.s["dag"] = 3
				World.zet_dag(3)
				Hotel.morgen()
			"een andere band":
				groep3()
				State.s["kunnen"] = 3
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		await _wacht(0.3)
		gelijk(str(_stand()["stap"]), "som", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand()["missers"]), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde som" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(_knoppen(), knoppen, "%s: dezelfde vier getallen" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
		gelijk(_laarzen(), 0, "%s: nog geen laarsjes" % stap)
	_druk_getal(int(b["goed"]))
	gelijk(str(_stand()["stap"]), "af", "nu goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	_af()

## The card and its strip inside the frame on the four screens, apart.
func test_op_vier_schermen() -> void:
	alleen_spellen([SPEL])
	for maat in SCHERMEN:
		_op(Vector2(maat))
		_wereld(6, 4)
		waar(Games.start(SPEL), "%s: het spel start" % str(maat))
		await _wacht(0.4)
		var kader := Rect2(Vector2.ZERO, Vector2(maat))
		for id in [KAART, STROOK]:
			var k := _knoop(id)
			waar(k != null and k.visible, "%s: %s staat er" % [str(maat), id])
			if k != null:
				var r := k.get_global_rect()
				waar(kader.grow(1.0).encloses(r), "%s: %s binnen het kader (%s)" % [str(maat), id, str(r)])
		var a := _knoop(KAART)
		var s := _knoop(STROOK)
		if a != null and s != null:
			waar(not a.get_global_rect().grow(-1.0).intersects(s.get_global_rect().grow(-1.0)),
				"%s: kaart en strook overlappen niet" % str(maat))
		_af()
	# groep 5, the price card: the boot with its price tag stays in view, apart
	# from the card and its strip (review golf3: card 2's number in the world)
	for maat in SCHERMEN:
		_op(Vector2(maat))
		_wereld(7, 5, 3)
		waar(Games.start(SPEL), "%s groep 5: het spel start" % str(maat))
		await _wacht(0.3)
		_druk_getal(int(_beurt()["goed"]))
		await _wacht(0.9)
		var kader := Rect2(Vector2.ZERO, Vector2(maat))
		var prijs := _knoop(Spel.PRIJS_ID)
		waar(prijs != null and prijs.visible, "%s groep 5: het prijsje staat er" % str(maat))
		for id in [KAART, STROOK, Spel.PRIJS_ID]:
			var k := _knoop(id)
			waar(k != null, "%s groep 5: %s staat er" % [str(maat), id])
			if k != null:
				waar(kader.grow(1.0).encloses(k.get_global_rect()),
					"%s groep 5: %s binnen het kader (%s)" % [str(maat), id, str(k.get_global_rect())])
				if id != Spel.PRIJS_ID and prijs != null:
					waar(not k.get_global_rect().grow(-1.0).intersects(prijs.get_global_rect().grow(-1.0)),
						"%s groep 5: %s ligt niet over het prijsje" % [str(maat), id])
		_af()

## Review golf3 (2b): every turn of one day asked the SAME sum, right after its
## answer stood on the rack.  The turn number is in the generator: two turns in
## a row on one day are two different sums (a resumed one stays the same).
func test_een_tweede_beurt_op_een_dag_is_een_andere_som() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in 30:
				for nr in 3:
					var a := Beurt.maak(n, band, dag, -1, Beurt.ZAAD, nr)
					var c := Beurt.maak(n, band, dag, -1, Beurt.ZAAD, nr + 1)
					waar(int(a["goed"]) != int(c["goed"]),
						"groep %d N %d dag %d: beurt %d en %d verschillen (%d)" % [band, n, dag, nr, nr + 1, int(a["goed"])])
					gelijk(Beurt.maak(n, band, dag, -1, Beurt.ZAAD, nr), a, "dezelfde beurt, dezelfde som")
	gelijk(Beurt.maak(6, 4, 2, 1, Beurt.ZAAD, 0), Beurt.maak(6, 4, 2, 1), "beurt 0 is de beurt van altijd")
	alleen_spellen([SPEL])
	_op()
	_wereld(6, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	await _wacht(0.3)
	var eerst := _beurt()
	_druk_getal(int(eerst["goed"]))
	gelijk(str(_stand()["stap"]), "af", "de eerste beurt is af")
	Games.stop()
	waar(Games.start(SPEL), "dezelfde dag nog een keer")
	await _wacht(0.3)
	var dan := _beurt()
	waar(int(dan["goed"]) != int(eerst["goed"]),
		"de tweede beurt vraagt een andere som (%s, %s)" % [eerst["som"], dan["som"]])
	gelijk(int(_stand()["nr"]), 1, "met het beurtnummer")
	_af()

## Review golf3 (1): the card came only when EVERY guest stood at the rack —
## with guests upstairs that is half a minute of waiting.  Real walking (no
## reduced motion), the guests in their beds on floor 1: the card stands within
## five seconds, whoever is still on his way walks on.
func test_de_kaart_komt_ook_als_niet_iedereen_er_al_is() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 2)
	# an earlier test may have left these animals at the rack: back to their rooms
	World.sync([])
	World.sync(State.s["gasten"])
	for g in State.s["gasten"]:
		var d = World.dier(str(g["id"]))
		waar(d != null and str(d.kamer) == str(g["kamer"]), "%s begint in %s" % [g["id"], g["kamer"]])
	Ui.zet_rust_modus(false)
	waar(Games.start(SPEL), "het spel start")
	await _wacht(Spel.KAART_NA_S + 0.8)
	waar(_knoop(KAART) != null, "de kaart staat er binnen %.1f s" % (Spel.KAART_NA_S + 0.8))
	gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(_beurt()), "de vraag")
	gelijk(_laarzen(), 0, "nog geen laarsjes")
	_af()

## Review golf3 (4): the animal on the game bar did nothing — a resumed stand
## kept its animal.  Now he takes the same question over.
func test_het_dier_op_de_balk_neemt_de_vraag_over() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	await _wacht(0.3)
	var b := _beurt()
	var wie := str(_stand()["gast"])
	var ander := ""
	for g in gasten:
		if str(g["id"]) != wie:
			ander = str(g["id"])
			break
	Games.stop()
	State.s["speler"] = ander
	waar(Games.start(SPEL), "het spel start met het andere dier")
	await _wacht(0.3)
	gelijk(str(_stand()["gast"]), ander, "het gekozen dier is het dier van de beurt")
	gelijk(Games.speler(), ander, "en de spelbalk toont het")
	gelijk(_beurt(), b, "dezelfde som")
	State.s.erase("speler")
	_af()

## The real shell on the S23 in a Chrome tab: a screen of 360 × 660, so a frame
## of 360 × 536 with a room of 318 (the camera needs the shell's own viewport).
var _telefoon: SubViewport = null

func _telefoon_op() -> void:
	_op()
	var boom := Engine.get_main_loop() as SceneTree
	_telefoon = SubViewport.new()
	_telefoon.size = Vector2i(360, 660)
	_telefoon.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(_telefoon)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	_telefoon.add_child(shell)
	for _f in 4:
		await boom.process_frame

func _telefoon_af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_telefoon.queue_free()
	await (Engine.get_main_loop() as SceneTree).process_frame
	await _af()
	Ui.vergeet_scherm()

## An upright phone (2026-12-22): rows of three over the depth of the lawn, the
## rack as the right-hand place of the back row.  Nobody in anybody's place,
## everybody on the lawn, for every group.
func test_staand_de_rijen_staan_los() -> void:
	for vier in range(0, 9):
		for twee in range(0, 9 - vier):
			for eenden in range(0, 7):
				var wat := "%d viervoeters, %d ganzen, %d eendjes" % [vier, twee, eenden]
				var o := Spel.plekken_staand(vier, twee, eenden)
				var dieren: Array = o["dieren"]
				gelijk(dieren.size(), vier + twee, "%s: een plek per gast" % wat)
				gelijk((o["eenden"] as Array).size(), eenden, "%s: een plek per eendje" % wat)
				var groot: Array = dieren.duplicate()
				groot.append(o["rek"])
				for a in groot.size():
					var pa: Vector2 = groot[a]
					waar(pa.x >= 10.0 and pa.x <= 126.0 and pa.y >= 10.0 and pa.y <= 126.0,
						"%s: %s staat in de tuin" % [wat, str(pa)])
					for b in range(a + 1, groot.size()):
						var pb: Vector2 = groot[b]
						var opzij := absf((pa.x - pa.y) - (pb.x - pb.y))
						var diep := absf((pa.x + pa.y) - (pb.x + pb.y))
						waar(opzij >= 26.0 or diep >= 36.0, "%s: %s en %s staan los (%.0f, %.0f)" % [wat, str(pa), str(pb), opzij, diep])
				for e in o["eenden"]:
					for p in dieren:
						waar((e as Vector2).x + (e as Vector2).y - (p as Vector2).x - (p as Vector2).y >= 20.0,
							"%s: een eendje staat vóór %s" % [wat, str(p)])

## ... and on the phone itself: everyone is in the picture, a goose's foot can be
## counted, the rack and groep 5's own number too.
func test_staand_elke_poot_in_beeld() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 4], [4, 4], [6, 4], [7, 5], [8, 5]]:
		await _telefoon_op()
		_wereld(int(geval[0]), int(geval[1]), 3)
		var wat := "%d gasten" % int(geval[0])
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		await _wacht(0.4)
		Hits.plaats()
		waar(Ui.staand(), "%s: het kader is een staande telefoon" % wat)
		var deel := Ui.kamer_deel()
		var k := float(World.schaal()["k"])
		waar(4.0 * k >= 5.0, "%s: een poot van twee voxels is te zien (%.1f)" % [wat, 4.0 * k])
		for id in _spel().rij():
			var d := World.dier(str(id))
			waar(deel.has_point(World.mik_punt(d.x, d.z)), "%s: %s staat in beeld" % [wat, id])
			var r := World.vlak_van_dier(str(id))
			waar(deel.grow(8.0).encloses(r), "%s: %s staat er heel op (%s)" % [wat, id, str(r)])
		for e in _spel()._plekken()["eenden"]:
			var r := World.vlak_van(Spel.EEND_MODEL, (e as Vector2).x, (e as Vector2).y, 0.0, {})
			waar(deel.grow(1.0).encloses(r), "%s: het eendje staat er heel op (%s)" % [wat, str(r)])
		await _telefoon_af()
