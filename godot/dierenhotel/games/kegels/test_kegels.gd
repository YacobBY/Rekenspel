extends Proef
## kegels — De kegelbaan in de gang, headless.
##
## Phase 1: the pure turn logic in `beurt.gd`, tested directly — the sums
## per band with concrete numbers, determinism, the ranges for N = 1..8 over
## 60 days, the strips (exactly one right answer, the slips distinct and
## plausible) and every child sentence against the text rules.

const SPEL := "kegels"
const KAMER := "gang"
const KAART := "kg_som"
const STROOK := "kg_som_keuzes"
const KEGEL := "kg_kegel_"
const RUST_REK := "rust_kegels_rek"
const Beurt := preload("res://games/kegels/beurt.gd")
const Spel := preload("res://games/kegels/spel.gd")
const Modellen := preload("res://games/kegels/modellen.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]
const TEMPO := 0.1

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

# ------------------------------------------------------------------ rekenen

## The strip a card gets from `Ui` (`_getal_keuzes`): the same options.
func _strook_van(k: Dictionary) -> Array[int]:
	return Afleiders.vier(int(k["goed"]), int(k["zaad"]),
		{"min": k["min"], "max": k["max"], "liever": k["liever"], "spreid": true})

func test_de_sommen_per_band() -> void:
	# band 4: how many fell, then fallen × value
	var o := Beurt.maak(4, 4, 2)
	gelijk(o["soort"], "punten", "band 4 telt punten")
	gelijk(Beurt.stappen(o), ["vallen", "punten"], "band 4: eerst de kegels, dan de punten")
	var f := int(o["vallen"])
	var v := int(o["waarde"])
	gelijk(int(o["staan"]), 10 - f, "wat blijft staan is tien min wat viel")
	var kv := Beurt.kaart(o, "vallen")
	gelijk(int(kv["goed"]), f, "de eerste kaart vraagt wat viel")
	gelijk(kv["som"], "10 − %d =" % (10 - f), "10 − staand =")
	var kp := Beurt.kaart(o, "punten")
	gelijk(int(kp["goed"]), f * v, "de tweede kaart vraagt gevallen × waarde")
	gelijk(kp["som"], "%d × %d =" % [f, v], "de som noemt beide getallen")
	waar(v >= 6 and v <= 9, "band 4: kegels van 6 … 9 (tafels 6–9): %d" % v)
	# concrete: the numbers of this day are fixed for good
	gelijk([f, v, f * v], [8, 8, 64], "band 4, N 4, dag 2: 10 − 2 = 8, 8 × 8 = 64")
	var s1 := Beurt.maak(6, 5, 1)
	gelijk([s1["soort"], Beurt.kaart(s1, "samen")["som"], Beurt.kaart(s1, "samen")["goed"]],
		["samen", "35 + 49 =", 84], "band 5, N 6, dag 1: twee worpen")
	var t2 := Beurt.maak(6, 5, 2)
	gelijk([t2["soort"], Beurt.kaart(t2, "terug")["som"], Beurt.kaart(t2, "terug")["goed"]],
		["terug", "__ × 8 = 48", 6], "band 5, N 6, dag 2: terugrekenen")
	# band 5: both kinds exist; the inverse asks the factor
	var samen := {}
	var terug := {}
	for dag in range(1, 40):
		var b5 := Beurt.maak(6, 5, dag)
		if b5["soort"] == "samen" and samen.is_empty():
			samen = b5
		if b5["soort"] == "terug" and terug.is_empty():
			terug = b5
	waar(not samen.is_empty() and not terug.is_empty(), "band 5 kent twee worpen en terugrekenen")
	gelijk(Beurt.stappen(samen), ["vallen", "punten", "samen"], "twee worpen: drie kaarten")
	var ks := Beurt.kaart(samen, "samen")
	var p2 := int(samen["vallen"]) * int(samen["waarde"])
	gelijk(int(ks["goed"]), int(samen["eerder"]) + p2, "samen = de eerste worp + deze")
	gelijk(ks["som"], "%d + %d =" % [int(samen["eerder"]), p2], "de optelsom")
	gelijk(int(samen["eerder"]) % int(samen["waarde"]), 0, "de eerste worp is ook een tafel van de waarde")
	gelijk(Beurt.stappen(terug), ["terug"], "terugrekenen: één kaart")
	var kt := Beurt.kaart(terug, "terug")
	gelijk(int(kt["goed"]) * int(terug["waarde"]), int(terug["totaal"]), "__ × waarde = punten")
	gelijk(kt["som"], "__ × %d = %d" % [int(terug["waarde"]), int(terug["totaal"])],
		"het vakje staat in het gat")
	# groep 3 (only as a fallback): how many fell, nothing more
	groep3()
	var g3 := Beurt.maak(4, 3, 2)
	gelijk(g3["soort"], "tellen", "groep 3 telt alleen de kegels")
	gelijk(Beurt.stappen(g3), ["vallen"], "groep 3: één kaart")
	waar(int(g3["vallen"]) >= 4 and int(g3["vallen"]) <= 8, "groep 3: 4 … 8 vallen om")
	gelijk(Beurt.kaart(g3, "vallen")["som"], "10 − 2 =", "groep 3, N 4, dag 2: 10 − 2 = 8")

func test_hetzelfde_zaad_dezelfde_beurt() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			gelijk(Beurt.maak(n, band, 7, 1), Beurt.maak(n, band, 7, 1),
				"zelfde N/band/dag/nr → zelfde beurt (band %d, N %d)" % [band, n])
	var anders := 0
	for dag in range(1, 21):
		if Beurt.maak(5, 4, dag, 0) != Beurt.maak(5, 4, dag, 1):
			anders += 1
	waar(anders >= 15, "de tweede beurt van de dag is meestal een andere (%d/20)" % anders)

func test_bereik_over_zestig_dagen() -> void:
	var soorten := {}
	var maxpunten := 0
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var o := Beurt.maak(n, band, dag)
				soorten[o["soort"]] = true
				var f := int(o["vallen"])
				var v := int(o["waarde"])
				waar(f >= 3 and f <= 9, "3 … 9 kegels vallen: %d" % f)
				var staat: Array = o["staat"]
				gelijk(staat.size(), 10, "tien kegels")
				gelijk(staat.count(false), f, "precies de gevallen kegels zijn weg")
				waar(staat[0] == false, "de koppen valt altijd om")
				waar(int(o["werper"]) >= 0 and int(o["werper"]) < n, "de werper is een gast")
				if band >= 4:
					waar(v >= 6 and v <= 9, "kegels van 6 … 9: %d" % v)
				if band == 4:
					waar(f * v <= 81, "band 4 hooguit 81 punten")
				if o["soort"] == "samen":
					var e := int(o["eerder"])
					waar(e >= 24 and e <= 81, "de eerste worp 4 … 9 kegels: %d" % e)
				maxpunten = maxi(maxpunten, int(o["totaal"]))
				for k in o["kaarten"]:
					waar(int(k["goed"]) >= int(k["min"]) and int(k["goed"]) <= int(k["max"]),
						"het antwoord past op de strook: %s" % k["som"])
	gelijk(soorten.keys().size(), 4, "tellen, punten, samen en terug komen allemaal voor")
	waar(maxpunten <= 162, "nooit meer dan 162 punten (%d)" % maxpunten)

func test_de_strook() -> void:
	for band in [3, 4, 5]:
		for n in [1, 4, 8]:
			for dag in range(1, 61):
				var o := Beurt.maak(n, band, dag)
				for k in o["kaarten"]:
					var s := _strook_van(k)
					gelijk(s.size(), 4, "vier keuzes: %s" % k["som"])
					gelijk(s.count(int(k["goed"])), 1, "precies één goed antwoord: %s" % k["som"])
					var uniek := {}
					for g in s:
						uniek[g] = true
						waar(g >= int(k["min"]) and g <= int(k["max"]), "binnen de strook: %d" % g)
					gelijk(uniek.size(), 4, "vier verschillende getallen: %s" % [s])
					# plausible: at least one named slip is on the strip (spreid puts
					# the answer on any place, so one side may hold only one slip)
					var slips := 0
					for l in k["liever"]:
						if s.has(int(l)):
							slips += 1
					waar(slips >= 1, "minstens één echte vergissing op %s: %s" % [k["som"], s])
	# the slips themselves, one example per card
	var o4 := Beurt.maak(4, 4, 2)
	var f := int(o4["vallen"])
	var v := int(o4["waarde"])
	waar(Beurt.kaart(o4, "vallen")["liever"].has(10 - f), "de staande kegels geteld")
	var lp: Array = Beurt.kaart(o4, "punten")["liever"]
	waar(lp.has(f * v + v) and lp.has(f * v - v) and lp.has(f + v),
		"de buurtafel en + in plaats van ×: %s" % [lp])

## Finding 1 (blind check 2026-12-11): the right answer stood on the same
## button every turn (points: always the 3rd).  Over N 1..8 × 60 days per band,
## built as the game screen builds it (spreid), each of the four places holds
## the right answer in 15–35 % of the cards, and on every card kind it is
## sometimes the first and sometimes the last button.
func test_de_plek_van_het_goede_antwoord() -> void:
	for band in [3, 4, 5]:
		var plek := [0, 0, 0, 0]
		var per_soort := {}
		var totaal := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				for k in Beurt.maak(n, band, dag)["kaarten"]:
					var s := _strook_van(k)
					var i := s.find(int(k["goed"]))
					plek[i] += 1
					totaal += 1
					var id := str(k["id"])
					if not per_soort.has(id):
						per_soort[id] = [0, 0, 0, 0]
					per_soort[id][i] += 1
		for i in 4:
			var deel := float(plek[i]) / float(totaal)
			waar(deel >= 0.15 and deel <= 0.35,
				"band %d plek %d: %d van %d" % [band, i + 1, plek[i], totaal])
		for id in per_soort:
			waar(per_soort[id][0] > 0 and per_soort[id][3] > 0,
				"band %d %s: soms eerste, soms laatste %s" % [band, id, str(per_soort[id])])

## Review 2026-12-11 (findings 1 and 2): in band 5 "samen" the board shows the
## first throw for the whole turn.  It may never be the answer of the points
## card nor a button on its strip (f1 is never f or f ± 1), and it says that it
## is the earlier throw.
func test_het_bord_verklapt_niets() -> void:
	var samen := 0
	for n in range(1, 9):
		for dag in range(1, 61):
			for nr in 3:
				var o := Beurt.maak(n, 5, dag, nr)
				if str(o["soort"]) != "samen":
					continue
				samen += 1
				var e := int(o["eerder"])
				var v := int(o["waarde"])
				var kp := Beurt.kaart(o, "punten")
				var wat := "N %d dag %d nr %d: eerst %d" % [n, dag, nr, e]
				waar(absi(e - int(o["vallen"]) * v) >= 2 * v, wat + ": de eerste worp ligt twee kegels of meer van deze")
				waar(e != int(kp["goed"]), wat + ": het bord is niet het antwoord")
				waar(not _strook_van(kp).has(e), wat + ": het bord staat niet op de strook %s" % str(_strook_van(kp)))
	waar(samen > 300, "genoeg beurten met twee worpen (%d)" % samen)
	gelijk(Beurt.T_BORD_EERST % 35, "Eerst 35 punten", "het bord zegt dat het de eerste worp is")

func test_dezelfde_vraag_na_een_misser() -> void:
	# the strip of a card depends only on the turn's own numbers and seed:
	# the same four in the same order, every time it is built (R2)
	for dag in range(1, 11):
		var o := Beurt.maak(5, 5, dag, 2)
		for k in o["kaarten"]:
			gelijk(_strook_van(k), _strook_van(Beurt.kaart(Beurt.maak(5, 5, dag, 2), str(k["id"]))),
				"dezelfde vier in dezelfde volgorde")

func test_elke_zin_past() -> void:
	for zin in Beurt.zinnen():
		waar(Ui.keur_regel(SPEL, zin), "de zin past: %s" % zin)
		gelijk(Ui.mist_tekens(zin), [], "elk teken staat in de fontsubset: %s" % zin)
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 31):
				var o := Beurt.maak(n, band, dag)
				for k in o["kaarten"]:
					var zin := "%s %s" % [k["icoon"], k["regel"]]
					waar(Ui.keur_regel(SPEL, zin), "de vraag past: %s" % zin)
					waar(Ui.keur_regel(SPEL, str(k["regel2"])), "regel 2 past: %s" % k["regel2"])
					gelijk(Ui.mist_tekens(zin + str(k["regel2"]) + str(k["som"])), [],
						"de kaart staat in de fonts: %s" % k["som"])
				var af := "%s %s" % [Beurt.ICOON_AF, Beurt.af(o, "Stampertje")]
				waar(Ui.keur_regel(SPEL, af), "de slotkaart past: %s" % af)
	gelijk(Ui.mist_tekens(Beurt.T_TITEL), [], "de taak staat in de fonts")
	waar(Ui.keur_taak(SPEL, Beurt.T_TITEL), "de taakkaart is kort genoeg")

func test_de_opstelling() -> void:
	var op := Beurt.opstelling()
	gelijk(op.size(), 10, "tien kegels")
	gelijk(op[0], Vector2i(0, 0), "de koppen voorop")
	gelijk(op[9], Vector2i(3, 3), "achteraan een rij van vier")

# ------------------------------------------------------------------ harnas

func _op(kader := Vector2(1000, 648)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
	Spel.tempo = TEMPO
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Games.stop()
	Spel.tempo = 1.0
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

## `n` guests from the pool, all of them in a real bed.
func _wereld(n: int, band: int, dag := 2) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 2 if band == 3 else 5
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
	if band < State.BAND_MIN:
		groep3()
	gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

## A day on which band `band` with `n` guests gives a turn of `soort`.
func _dag_met(n: int, band: int, soort: String) -> int:
	for dag in range(1, 200):
		if str(Beurt.maak(n, band, dag)["soort"]) == soort:
			return dag
	return 1

func _knoop(id: String) -> Control:
	var s = Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _druk(naam: String) -> bool:
	var strook := _knoop(STROOK)
	if strook == null:
		fout("er is geen antwoordstrook")
		return false
	var k := strook.get_node_or_null("Rij/" + naam)
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook())])
		return false
	(k as BaseButton).pressed.emit()
	return true

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _spel() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(maxf(0.0, s)).timeout

## Until the card's strip stands there for card `stap`, at most `s` seconds.
func _wacht_op_kaart(stap: String, s := 6.0) -> bool:
	var boom := Engine.get_main_loop() as SceneTree
	var eind := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < eind:
		if _knoop(STROOK) != null and str(_stand().get("stap", "")) == stap:
			return true
		await boom.process_frame
	return _knoop(STROOK) != null

## The right answer of the card on screen, and a wrong one from its strip.
func _goed() -> int:
	var spel := _spel()
	if spel == null:
		return -1
	return int(Beurt.kaart(spel.beurt(), str(_stand().get("stap", ""))).get("goed", -1))

func _fout() -> String:
	for k in _strook():
		if k != "Kn%d" % _goed():
			return k
	return ""

func _kegels_staan() -> int:
	var n := 0
	var los: Dictionary = World._decor.get(KAMER, {})
	for i in 10:
		if los.has(KEGEL + str(i)):
			n += 1
	return n

## Every card of the turn right, in order; the turn ends by itself.
func _alles_goed() -> void:
	var spel := _spel()
	for stap in Beurt.stappen(spel.beurt()):
		waar(await _wacht_op_kaart(str(stap)), "de kaart %s vraagt" % stap)
		_druk("Kn%d" % _goed())
		await _wacht(Spel.VOLGENDE_S + 0.15)

# -------------------------------------------------------------- het spel

func test_aanmelding() -> void:
	var def := Games.definitie(SPEL)
	waar(not def.is_empty(), "de scan vindt de kegelbaan")
	gelijk(str(def.get("kamer", "")), KAMER, "in de gang")
	gelijk(str(def["hotspot"]["label"]), Beurt.T_KNOP, "de knop heet Kegels")
	waar(bool(def["unlock"].call(1, 4)), "vrij vanaf één gast")
	waar(Art.heeft_model("kegels_rek") and Art.heeft_model("kegels_kegel"), "de modellen staan klaar")

func test_de_modellen_bakken() -> void:
	for naam in Modellen.tabel():
		var v: Array = Modellen.tabel()[naam].call({})
		waar(v.size() > 10, "%s heeft voxels" % naam)

func test_een_hele_beurt() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_kaart("vallen"), "de eerste kaart vraagt")
	var o: Dictionary = _spel().beurt()
	# the real strip on screen is the strip the place test counts (`spreid`
	# reaches the card; review 2026-12-11 finding 3)
	var namen: Array[String] = []
	for g in _strook_van(Beurt.kaart(o, "vallen")):
		namen.append("Kn%d" % g)
	gelijk(_strook(), namen, "de strook op het scherm is de gespreide strook")
	gelijk(_kegels_staan(), int(o["staan"]), "alleen de staande kegels staan er (de rest is weg)")
	gelijk(int(State.s["sterren"]), sterren, "geen ster vóór het goede antwoord")
	_druk("Kn%d" % int(o["vallen"]))
	waar(await _wacht_op_kaart("punten"), "dan de punten")
	gelijk(int(State.s["sterren"]), sterren, "nog geen ster na de eerste kaart")
	_druk("Kn%d" % (int(o["vallen"]) * int(o["waarde"])))
	gelijk(str(_stand()["stap"]), "af", "klaar")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster, pas na het laatste goede antwoord")
	await _wacht(Spel.AF_S + 0.5)
	waar(Games.actief() != SPEL, "het spel gaat vanzelf dicht")
	_af()

func test_een_misser_verandert_niets() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_kaart("vallen"), "de kaart vraagt")
	var voor := _strook()
	var staan := _kegels_staan()
	_druk(_fout())
	gelijk(str(_stand()["stap"]), "vallen", "een misser gaat niet verder")
	gelijk(int(_stand()["missers"]), 1, "de misser telt")
	gelijk(int(State.s["sterren"]), sterren, "niets gewonnen")
	gelijk(_kegels_staan(), staan, "er komt geen kegel terug (geen hulp)")
	await _wacht(Ui.MIS_PAUZE + 0.3)
	gelijk(_strook(), voor, "dezelfde vier in dezelfde volgorde")
	# R2: ⬅ Terug, a reload, a new day, more guests: the same question
	var som := str(Beurt.kaart(_spel().beurt(), "vallen")["som"])
	Games.stop()
	State.s = JSON.parse_string(JSON.stringify(State.s))
	_wereld_meer(6)
	State.s["dag"] = 3
	waar(Games.start(SPEL), "het spel start opnieuw")
	waar(await _wacht_op_kaart("vallen"), "dezelfde kaart vraagt")
	gelijk(str(Beurt.kaart(_spel().beurt(), "vallen")["som"]), som, "dezelfde som")
	gelijk(_strook(), voor, "dezelfde vier in dezelfde volgorde na herladen, dag en N")
	_druk("Kn%d" % _goed())
	waar(await _wacht_op_kaart("punten"), "het goede antwoord gaat door")
	_af()

## R2 across a new hotel day (`Hotel.morgen`) and another band: the question
## with a miss comes back with the same sum and the same four.
func test_na_morgen_en_een_andere_groep_dezelfde_vraag() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_kaart("vallen"), "de kaart vraagt")
	_druk(_fout())
	await _wacht(Ui.MIS_PAUZE + 0.3)
	var voor := _strook()
	var som := str(Beurt.kaart(_spel().beurt(), "vallen")["som"])
	Games.stop()
	Hotel.morgen()
	var data = State.s.get("spel", {}).duplicate(true)
	var dag := int(State.s["dag"])
	_wereld(8, 5, dag)
	State.s["spel"] = data
	gelijk(State.band(), 5, "nu groep 5")
	waar(Games.start(SPEL), "het spel start opnieuw")
	waar(await _wacht_op_kaart("vallen"), "dezelfde kaart vraagt")
	gelijk(str(Beurt.kaart(_spel().beurt(), "vallen")["som"]), som, "dezelfde som na morgen")
	gelijk(_strook(), voor, "dezelfde vier na morgen en in groep 5")
	gelijk(int(_spel().beurt()["band"]), 4, "de beurt houdt haar eigen groep")
	_af()

## Two more guests in a bed, keeping the save drawer of the game.
func _wereld_meer(n: int) -> void:
	var data = State.s.get("spel", {}).duplicate(true)
	_wereld(n, 4, 2)
	State.s["spel"] = data

## Review 2026-12-11 (finding 5): another animal on the game bar after a right
## first card takes over at the SECOND card — the pins it finds are the pins of
## this throw, and the right answer is not asked again.
func test_een_ander_dier_neemt_de_beurt_over() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(4, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_kaart("vallen"), "de eerste kaart")
	_druk("Kn%d" % _goed())
	waar(await _wacht_op_kaart("punten"), "dan de punten")
	var werper := str(_stand().get("gast", ""))
	var ander := ""
	for g in gasten:
		if str(g["id"]) != werper:
			ander = str(g["id"])
			break
	Games.stop()
	State.s["speler"] = ander
	waar(Games.start(SPEL), "het gekozen dier neemt het over")
	waar(await _wacht_op_kaart("punten"), "de punten, niet opnieuw de kegels")
	gelijk(str(_stand().get("stap", "")), "punten", "de beurt staat nog bij de punten")
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier gooit")
	gelijk(_kegels_staan(), int(_spel().beurt()["staan"]), "dezelfde worp: alleen de staande kegels")
	State.s.erase("speler")
	_af()

func test_terug_rolt_pas_na_goed() -> void:
	alleen_spellen([SPEL])
	_op()
	var dag := _dag_met(8, 5, "terug")
	_wereld(8, 5, dag)
	waar(Games.start(SPEL), "het spel start")
	waar(await _wacht_op_kaart("terug"), "de terugvraag")
	gelijk(_kegels_staan(), 10, "alle tien staan: er is nog niet gerold")
	_druk(_fout())
	await _wacht(Spel.ROL_S + 0.3)
	gelijk(_kegels_staan(), 10, "een misser laat de bal niet rollen")
	await _wacht(Ui.MIS_PAUZE + 0.2)
	var o: Dictionary = _spel().beurt()
	_druk("Kn%d" % int(o["vallen"]))
	await _wacht((Spel.ROL_S + Spel.VEEG_S) * TEMPO + 0.4)
	gelijk(_kegels_staan(), int(o["staan"]), "pas na het goede antwoord vallen er precies zoveel")
	_af()

func test_twee_worpen_samen() -> void:
	alleen_spellen([SPEL])
	_op()
	var dag := _dag_met(8, 5, "samen")
	_wereld(8, 5, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	await _alles_goed()
	gelijk(str(_stand()["stap"]), "af", "drie kaarten goed: klaar")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	_af()

func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	# groep 3 last: `groep3()` lowers the band floor for the rest of the test
	for geval in [[1, 4, "punten", false], [6, 4, "punten", true],
			[7, 5, "samen", false], [8, 5, "terug", true], [2, 3, "tellen", true]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[3]
		var wat := "groep %d, %d gasten, %s" % [band, n, geval[2]]
		var dag := _dag_met(n, band, str(geval[2]))
		_op()
		_wereld(n, band, dag)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var tikken := 0
		var eerste := true
		for stap in Beurt.stappen(_spel().beurt()):
			waar(await _wacht_op_kaart(str(stap)), "%s: de kaart %s" % [wat, stap])
			if mis and eerste:
				_druk(_fout())
				tikken += 1
				await _wacht(Ui.MIS_PAUZE + 0.25)
			eerste = false
			_druk("Kn%d" % _goed())
			tikken += 1
			await _wacht(Spel.VOLGENDE_S + 0.15)
		gelijk(str(_stand().get("stap", "")), "af", "%s: klaar zonder een andere tik" % wat)
		var b := Reken.beurt()
		var r := int(b["reken"])
		var s := int(b["spel"])
		print("[VA] kegels %s: reken=%d spel=%d goed=%d" % [wat, r, s, int(b["goed"])])
		waar(r >= s + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(r, tikken, "%s: elke tik was rekenen" % wat)
		gelijk(s, 0, "%s: geen speltik" % wat)
		waar(Reken.budget() > va_b, "%s: het budget steeg" % wat)
		_af()

const VA_BUDGET := 6

func _va_begin() -> int:
	Reken.voor_test()
	for _i in Reken.BUDGET_MAX - VA_BUDGET:
		Reken.tik("spel", "test:va")
	return Reken.budget()

func test_op_vier_schermen() -> void:
	alleen_spellen([SPEL])
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	Spel.tempo = TEMPO
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		var vp := SubViewport.new()
		vp.size = maat
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		boom.root.add_child(vp)
		var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		shell.set_meta("geen_start", true)
		vp.add_child(shell)
		for _f in 4:
			await boom.process_frame
		_wereld(4, 4, 2)
		Hotel.start()
		var wat := "%s" % str(maat)
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		waar(await _wacht_op_kaart("vallen"), "%s: de kaart vraagt" % wat)
		for _f in 6:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		var k := Rect2(Vector2.ZERO, kader.size)
		var dbg := Hits.debug()
		waar(dbg.has(KAART) and dbg.has(STROOK), "%s: de kaart en de strook staan er" % wat)
		for wie in [KAART, STROOK]:
			if not dbg.has(wie):
				continue
			var r: Rect2 = dbg[wie]["rect"]
			waar(r.position.x >= -0.5 and r.end.x <= k.size.x + 0.5 and r.position.y >= -0.5
				and r.end.y <= k.size.y + 0.5, "%s: %s staat in het kader (%s in %s)" % [wat, wie,
				str(r), str(k.size)])
		if dbg.has(KAART) and dbg.has(STROOK):
			var a: Rect2 = dbg[KAART]["rect"]
			var s2: Rect2 = dbg[STROOK]["rect"]
			waar(a.intersection(s2).get_area() < 1.0, "%s: kaart en strook overlappen niet" % wat)
		var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
		for wie in [KAART, STROOK]:
			if dbg.has(wie) and dier.size.x > 0.0:
				var r: Rect2 = dbg[wie]["rect"]
				waar(not r.has_point(dier.get_center()), "%s: de werper staat niet achter %s" % [wat, wie])
		Games.stop()
		Hits.wis_alles()
		vp.queue_free()
		for _f in 2:
			await boom.process_frame
	Spel.tempo = 1.0
	Ui.zet_rust_modus(rust_voor)
	State.s = bewaard
	Rooms.herstel()
	Games.hersteek()

# ------------------------------------------------------------ de beloning

## The payoff (2026-12-17, "levendig"): after the last right answer the fallen
## pins stand up again one by one — never after a miss, gone with `stop()`,
## and with levendig off they stay away as before.
func _tot_de_laatste_kaart(levendig: bool) -> Dictionary:
	alleen_spellen([SPEL])
	_op()
	if levendig:
		Ui.zet_rust_modus(false)
		World.sfeer.aan = true
	_wereld(4, 4, _dag_met(4, 4, "punten"))
	World.naar(KAMER)
	waar(Games.start(SPEL), "het spel start")
	var o: Dictionary = _spel().beurt()
	waar(await _wacht_op_kaart("vallen", 10.0), "de eerste kaart vraagt")
	_druk("Kn%d" % _goed())
	waar(await _wacht_op_kaart("punten"), "dan de punten")
	return o

func _hoogste_kegel() -> float:
	var hoog := 0.0
	for d in World.decor_lijst(KAMER):
		if str(d.get("id", "")).begins_with(KEGEL):
			hoog = maxf(hoog, float(d.get("hoog", 0.0)))
	return hoog

func test_beloning_de_kegels_staan_weer_op() -> void:
	var o: Dictionary = await _tot_de_laatste_kaart(true)
	var spel := _spel()
	var staan := int(o["staan"])
	_druk(_fout())
	await _wacht(Ui.MIS_PAUZE + 0.3)
	gelijk(int(spel.feest_n()), 0, "na een misser staat er geen kegel op")
	gelijk(_kegels_staan(), staan, "alleen de staande kegels")
	_druk("Kn%d" % _goed())
	gelijk(str(_stand()["stap"]), "af", "goed")
	gelijk(_kegels_staan(), staan, "eerst blijft de worp te zien")
	var hoogst := 0.0
	var eind := Time.get_ticks_msec() + int((Spel.FEEST_EERST + Spel.FEEST_KEGEL * 10.0 + 0.5) * 1000.0)
	while Time.get_ticks_msec() < eind:
		hoogst = maxf(hoogst, _hoogste_kegel())
		await (Engine.get_main_loop() as SceneTree).process_frame
	gelijk(int(spel.feest_n()), int(o["vallen"]), "elke gevallen kegel staat op")
	gelijk(_kegels_staan(), 10, "alle tien staan er weer")
	waar(hoogst >= Spel.FEEST_VAL, "elk valt zichtbaar op zijn plek")
	gelijk(_hoogste_kegel(), 0.0, "en staat daarna op de baan")
	gelijk(Games.actief(), SPEL, "het spel is nog niet dicht")
	await _wacht(Spel.AF_S - Spel.FEEST_EERST - Spel.FEEST_KEGEL * 10.0)
	waar(Games.actief() != SPEL, "het spel sluit wanneer het altijd sloot")
	World.sfeer_voor_test()
	_af()

func test_beloning_stop_laat_niets_achter() -> void:
	await _tot_de_laatste_kaart(true)
	var spel := _spel()
	_druk("Kn%d" % _goed())
	var eind := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < eind and int(spel.feest_n()) < 1:
		await (Engine.get_main_loop() as SceneTree).process_frame
	waar(int(spel.feest_n()) >= 1, "de kegels staan op")
	Games.stop()
	await _wacht(1.0)
	gelijk(World.decor_lijst(KAMER).filter(func(d): return d["door"] == SPEL).size(), 0,
		"geen kegel, bal of baan blijft achter")
	waar(Hits.spot(KAART) == null and Hits.spot(STROOK) == null, "de kaart is weg")
	World.sfeer_voor_test()
	_af()

func test_beloning_niet_levendig_zoals_vroeger() -> void:
	var o: Dictionary = await _tot_de_laatste_kaart(false)
	waar(not World.levendig(), "niet levendig")
	var spel := _spel()
	_druk("Kn%d" % _goed())
	await _wacht(Spel.FEEST_EERST + Spel.FEEST_KEGEL * 10.0 + 0.3)
	gelijk(int(spel.feest_n()), 0, "geen kegel staat op")
	gelijk(_kegels_staan(), int(o["staan"]), "de gevallen kegels blijven weg, zoals vroeger")
	await _wacht(Spel.AF_S - Spel.FEEST_EERST - Spel.FEEST_KEGEL * 10.0)
	waar(Games.actief() != SPEL, "het spel sluit zoals vroeger")
	_af()

# --------------------------------------------- een staande telefoon (2026-12-22)

## The S23 in a Chrome tab, the S23 full screen, a Pixel 7.
const STAAND := [Vector2i(360, 660), Vector2i(360, 780), Vector2i(412, 915)]

var _vp: SubViewport = null
var _scherm_terug = null

func _beelden(n: int) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

## The real shell on an upright phone (`Ui.staand`) with the game running and
## its animal at his place (reduced motion: a walk is a teleport).
func _staand_op(maat: Vector2i, n: int, band: int, dag := 2) -> void:
	alleen_spellen([SPEL])
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	_scherm_terug = Ui.get("_scherm")
	_vp = SubViewport.new()
	_vp.size = maat
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(Engine.get_main_loop() as SceneTree).root.add_child(_vp)
	var schil = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	schil.set_meta("geen_start", true)
	_vp.add_child(schil)
	await _beelden(4)
	_wereld(n, band, dag)
	Hotel.start()
	await _beelden(4)
	waar(Ui.staand(), "%s is een staande telefoon" % str(maat))
	waar(Games.start(SPEL), "%s: het spel start" % str(maat))
	await _beelden(8)

func _staand_af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_vp.queue_free()
	await _beelden(1)
	Ui.registreer_lagen(null, null, null)
	State.s = _bewaard
	_bewaard = {}
	Ui.set("_scherm", _scherm_terug)
	Ui.zet_rust_modus(_rust_voor)
	Games.hersteek()

## Whole inside the room part, over the panel.
func _in_de_kamer(r: Rect2) -> bool:
	return Ui.kamer_deel().grow(0.5).encloses(r)

## Upright the camera stands close to the lane (`definitie().dichtbij`): a pin is
## something to count, the bowler stands clear of the plant and the bubbles hang
## in the room.
func test_staand_de_baan_is_dichtbij() -> void:
	Spel.tempo = TEMPO
	for maat in STAAND:
		await _staand_op(maat, 4, 4)
		waar(await _wacht_op_kaart("vallen"), "%s: de kaart vraagt" % str(maat))
		await _beelden(4)
		waar(World.kijkt_dichtbij(), "%s: de camera staat dichtbij" % str(maat))
		var kegels := 0
		var plek_wolk: Rect2 = Hits.debug()[Spel.WAARDE_ID]["rect"]
		for i in 10:
			var p := World.decor_plek(KEGEL + str(i), KAMER)
			if p.is_empty():
				continue
			kegels += 1
			var v := World.vlak_van("kegels_kegel", float(p["x"]), float(p["z"]), 0.0)
			waar(v.size.x >= 12.0 and v.size.y >= 28.0, "%s: een kegel is te tellen (%s)" % [str(maat), str(v.size)])
			waar(_in_de_kamer(v), "%s: kegel %d staat in beeld" % [str(maat), i])
			waar(not plek_wolk.has_point(v.get_center()), "%s: het wolkje ligt niet op kegel %d" % [str(maat), i])
		gelijk(kegels, _kegels_staan(), "%s: alle staande kegels" % str(maat))
		var wie := str(_stand()["gast"])
		var dier := World.vlak_in_rust(wie, Spel.werper().x, Spel.werper().y)
		waar(_in_de_kamer(dier), "%s: het dier staat heel in beeld (%s)" % [str(maat), str(dier)])
		var plant := World.vlak_van("plant", 36.0, 30.0, 0.0)
		waar(dier.intersection(plant).get_area() < 0.2 * dier.get_area(),
			"%s: de plant staat niet voor het dier" % str(maat))
		waar(_in_de_kamer(plek_wolk), "%s: 'elk %d' hangt in de kamer" % [str(maat), 6])
		await _staand_af()
	Spel.tempo = 1.0
