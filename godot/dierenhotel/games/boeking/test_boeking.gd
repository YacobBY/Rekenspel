extends Proef
## boeking — het boekingsbord in de gang (2026-12-11), headless.
##
## Phase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days: the examples of the spec, determinism, the ranges,
## exactly one right answer among four distinct choices, the distractors as the
## known slips (days for nights, the month length), the fresh wrong choices
## after a nap, and every child sentence within the text rules.

const Beurt := preload("res://games/boeking/beurt.gd")
const Spel := preload("res://games/boeking/spel.gd")
const Modellen := preload("res://games/boeking/modellen.gd")

const DAGEN := 60
const SPEL := "boeking"
const KAMER := "gang"
const KAART_1 := "bo_vertrek"
const KAART_2 := "bo_nachten"
const STROOK_1 := "bo_vertrek_keuzes"
const STROOK_2 := "bo_nachten_keuzes"
const BORD := "bo_bord"
const RUST := "rust_bo_bord"
const GROOT := "bo_groot"
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]
## The bar on the board and the cheer (reduced motion halves it), and a margin.
const TOON := Spel.TOON_S * 0.5 + 0.3
const DICHT := Spel.AF_S * 0.5 + 0.6

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## Every turn the tests walk: band × N × day × turn number of the day.
func _beurten(band: int) -> Array:
	var uit: Array = []
	for n in range(1, 9):
		for dag in DAGEN:
			for nr in 3:
				uit.append(Beurt.maak(n, band, dag, nr))
	return uit

# ------------------------------------------------------------------ rekenen

func test_de_voorbeelden_van_het_ontwerp() -> void:
	# groep 4: 16 mei + 5 nachten = 21 mei (inside the month, over the ten)
	gelijk(Beurt.na_nachten(Beurt.code(5, 16), 5), Beurt.code(5, 21), "16 + 5 nachten → 21")
	# groep 4: maandag + 9 nachten = woensdag (more than a week)
	gelijk(Beurt.weekdag_na(0, 9), 2, "ma + 9 nachten → wo")
	# groep 3: maandag + 3 nachten = donderdag
	gelijk(Beurt.weekdag_na(0, 3), 3, "ma + 3 nachten → do")
	# groep 5: 29 mei + 6 nachten = 4 juni (mei has 31 days)
	gelijk(Beurt.na_nachten(Beurt.code(5, 29), 6), Beurt.code(6, 4), "29 mei + 6 → 4 juni")
	# groep 5: 25 mei + twee weken = 8 juni
	gelijk(Beurt.na_nachten(Beurt.code(5, 25), 14), Beurt.code(6, 8), "25 mei + 14 → 8 juni")
	# groep 5: 27 april → 3 mei = 6 nachten (april has 30 days)
	gelijk(Beurt.nachten_tussen(Beurt.code(4, 27), Beurt.code(5, 3)), 6, "27 april → 3 mei")
	# over the year end
	gelijk(Beurt.na_nachten(Beurt.code(12, 30), 4), Beurt.code(1, 3), "30 dec + 4 → 3 jan")
	gelijk(Beurt.datum_tekst(604), "4 juni", "datum in woorden")
	gelijk(Beurt.datum_kort(604), "4 jun", "datum kort")
	gelijk(Beurt.tekst("dag", 2), "woensdag", "weekdag")
	gelijk(Beurt.kort("dag", 2), "wo", "weekdag kort")
	gelijk(Beurt.tekst("nachten", 6), "6 nachten", "nachten")
	# the slips of 29 mei + 6: a day early (the days counted), as if mei had
	# 30 days, the month not turned
	var b := {"band": 5, "vraag": "datum", "soort": "maand", "nachten": 6,
		"aankomst": Beurt.code(5, 29), "goed": Beurt.code(6, 4)}
	var k := Beurt.kandidaten(b, 1)
	waar(k.has(Beurt.code(6, 3)), "een dag te vroeg (dagen geteld): 3 juni")
	waar(k.has(Beurt.code(6, 5)), "mei als 30 dagen: 5 juni")
	waar(k.has(Beurt.code(5, 35)), "de maand niet omgeslagen: 35 mei")
	gelijk(Beurt.datum_tekst(Beurt.code(5, 35)), "35 mei", "de vergissing leest als datum")
	# 27 april → 3 mei: 7 (both ends counted) and 24 (27 − 3)
	var b2 := {"band": 5, "aankomst2": Beurt.code(4, 27), "vertrek2": Beurt.code(5, 3),
		"nachten2": 6, "goed2": 6}
	var k2 := Beurt.kandidaten(b2, 2)
	waar(k2.has(7), "de dagen geteld: 7")
	waar(k2.has(24), "het gewone aftreksommetje: 24")

func test_dezelfde_beurt_bij_dezelfde_dag() -> void:
	for band in [3, 4, 5]:
		for n in [1, 4, 8]:
			for dag in [0, 7, 33]:
				var a := Beurt.maak(n, band, dag, 1)
				var b := Beurt.maak(n, band, dag, 1)
				gelijk(a, b, "groep %d N=%d dag %d: dezelfde beurt" % [band, n, dag])
	var anders := 0
	for dag in 20:
		if Beurt.maak(4, 4, dag) != Beurt.maak(4, 4, dag + 1):
			anders += 1
	waar(anders >= 18, "een andere dag geeft (bijna altijd) een andere beurt: %d/20" % anders)

func _keuzes_kloppen(goed: int, liever: Array, keuzes: Array, wat: String) -> bool:
	if keuzes.size() != 4 or liever.size() != 3:
		fout("%s: vier keuzes en drie afleiders, niet %s / %s" % [wat, keuzes, liever])
		return false
	if keuzes.count(goed) != 1:
		fout("%s: het goede antwoord %d staat er %d keer in %s" % [wat, goed, keuzes.count(goed), keuzes])
		return false
	for v in keuzes:
		if keuzes.count(v) != 1:
			fout("%s: dubbele keuze %s in %s" % [wat, v, keuzes])
			return false
	for v in liever:
		if not keuzes.has(v) or int(v) == goed:
			fout("%s: afleider %s klopt niet" % [wat, v])
			return false
	return true

func test_elke_groep_elke_beurt_klopt() -> void:
	groep3()
	var goed_aantal := 0
	for band in [3, 4, 5]:
		for b in _beurten(band):
			var wat := "groep %d N=%d dag %d nr %d" % [band, b["N"], b["dag"], b["nr"]]
			var nachten := int(b["nachten"])
			var aankomst := int(b["aankomst"])
			var vertrek := int(b["vertrek"])
			var m := Beurt.maand_van(aankomst)
			var l := Beurt.lengte_van(m)
			if not _keuzes_kloppen(int(b["goed"]), b["liever"], b["keuzes"], wat):
				return
			if Beurt.nachten_tussen(aankomst, vertrek) != nachten:
				fout("%s: %d → %d is geen %d nachten" % [wat, aankomst, vertrek, nachten])
				return
			for v in b["keuzes"]:
				if b["vraag"] == "datum" and (Beurt.dag_van(int(v)) < 1 or Beurt.dag_van(int(v)) > 44):
					fout("%s: datum %d buiten het bord" % [wat, v])
					return
			match band:
				3:
					if b["vraag"] != "dag" or nachten < 2 or nachten > 4:
						fout("%s: groep 3 is een weekdag, 2–4 nachten" % wat)
						return
					var w := Beurt.weekdag(aankomst, int(b["eerste"]))
					if w + nachten > 6:
						fout("%s: groep 3 blijft binnen de week (%d + %d)" % [wat, w, nachten])
						return
				4:
					if Beurt.maand_van(vertrek) != m:
						fout("%s: groep 4 blijft binnen de maand" % wat)
						return
					if b["soort"] == "dag":
						if nachten < 8 or nachten > 13 or b["vraag"] != "dag":
							fout("%s: de weekdag na 8–13 nachten" % wat)
							return
					elif nachten < 2 or nachten > int(b["N"]) + 4 or b["vraag"] != "datum":
						fout("%s: N + 1..4 nachten" % wat)
						return
					if b["vraag"] == "datum":
						for v in b["keuzes"]:
							if Beurt.maand_van(int(v)) != m or Beurt.dag_van(int(v)) > l \
									or Beurt.dag_van(int(v)) <= Beurt.dag_van(aankomst):
								fout("%s: keuze %d hoort na de aankomst in de maand" % [wat, v])
								return
				5:
					if Beurt.maand_van(vertrek) == m:
						fout("%s: groep 5 gaat over het eind van de maand" % wat)
						return
					if b["soort"] == "weken" and nachten != 14:
						fout("%s: twee weken zijn 14 nachten" % wat)
						return
					if not _keuzes_kloppen(int(b["goed2"]), b["liever2"], b["keuzes2"], wat + " kaart 2"):
						return
					if Beurt.nachten_tussen(int(b["aankomst2"]), int(b["vertrek2"])) != int(b["goed2"]):
						fout("%s: kaart 2 rekent niet" % wat)
						return
					if Beurt.maand_van(int(b["vertrek2"])) == m:
						fout("%s: kaart 2 gaat over het eind van de maand" % wat)
						return
					for v in b["keuzes2"]:
						if int(v) < 1 or int(v) > 40:
							fout("%s: kaart 2 keuze %d" % [wat, v])
							return
			goed_aantal += 1
	gelijk(goed_aantal, 3 * 8 * DAGEN * 3, "elke beurt klopt")

func test_groep_4_gaat_meestal_over_het_tiental() -> void:
	var over := 0
	var alle := 0
	for b in _beurten(4):
		if b["vraag"] != "datum":
			continue
		alle += 1
		var a := Beurt.dag_van(int(b["aankomst"]))
		if a % 10 + int(b["nachten"]) % 10 >= 10:
			over += 1
	waar(alle > 0 and over * 10 >= alle * 9, "over het tiental: %d van %d" % [over, alle])

func test_de_afleiders_zijn_de_vergissingen() -> void:
	# review golf3: "a day early" ALWAYS on the strip (and "a day late" never)
	# made the answer findable without the sum; now the telling neighbour is the
	# most frequent one, not a constant: card 1 the day before (the days counted
	# instead of the nights), card 2 one night more (both ends counted)
	for band in [4, 5]:
		for kaart in ([1, 2] if band == 5 else [1]):
			var hoofd := 0
			var ander := 0
			var alle := 0
			for b in _beurten(band):
				var s := "" if kaart == 1 else "2"
				var g := int(b["goed" + s])
				var l: Array = b["liever" + s]
				var bu := Beurt._buren(b, kaart, g)
				var h := int(bu[1] if kaart == 2 else bu[0])
				var a := int(bu[0] if kaart == 2 else bu[1])
				alle += 1
				if l.has(h):
					hoofd += 1
				if l.has(a):
					ander += 1
				if band == 4 and kaart == 1 and b["vraag"] == "datum":
					waar(h == g - 1, "groep 4: de dag ervoor is één eerder")
			var wat := "groep %d kaart %d" % [band, kaart]
			waar(hoofd * 100 >= alle * 30 and hoofd * 100 <= alle * 55,
				"%s: de bekende vergissing in %d van %d" % [wat, hoofd, alle])
			waar(ander * 100 >= alle * 15 and ander < hoofd,
				"%s: de andere buur minder vaak (%d, %d)" % [wat, ander, hoofd])
	# card 2 names the real slips: 7 (both ends) and 24 (27 − 3) are in its line
	var b2 := {"band": 5, "aankomst2": Beurt.code(4, 27), "vertrek2": Beurt.code(5, 3),
		"nachten2": 6, "goed2": 6}
	var k2 := Beurt.kandidaten(b2, 2)
	waar(k2.has(3), "alleen de dagen van mei, of alleen de nachten van april: 3")
	# the share of groep-4 weekday turns and groep-5 two-week turns
	var dag := 0
	var weken := 0
	for b in _beurten(4):
		if b["soort"] == "dag":
			dag += 1
	for b in _beurten(5):
		if b["soort"] == "weken":
			weken += 1
	gelijk(dag * 3, 8 * DAGEN * 3, "groep 4: een op de drie beurten de weekdag")
	gelijk(weken * 3, 8 * DAGEN * 3, "groep 5: een op de drie beurten twee weken")

func test_na_een_dutje_nieuwe_foute_keuzes() -> void:
	for band in [4, 5]:
		for n in [1, 5, 8]:
			for dag in [0, 1, 2, 11]:
				var b := Beurt.maak(n, band, dag)
				for kaart in ([1, 2] if band == 5 else [1]):
					var goed := int(b["goed" if kaart == 1 else "goed2"])
					var oud: Array = b["liever" if kaart == 1 else "liever2"]
					var nieuw := Beurt.afleiders(b, kaart, oud)
					var een := Beurt.na_dutje(goed, oud, nieuw, 1)
					gelijk(een.size(), 4, "vier keuzes na een dutje")
					gelijk(een.count(goed), 1, "het goede antwoord blijft")
					var vers := 0
					for v in een:
						if v != goed and not oud.has(v):
							vers += 1
					waar(vers >= 1, "groep %d kaart %d: nieuwe foute keuzes na een dutje" % [band, kaart])
					gelijk(Beurt.na_dutje(goed, oud, nieuw, 1), een, "dezelfde na herladen")
					var twee := Beurt.na_dutje(goed, oud, nieuw, 2)
					for v in oud:
						waar(twee.has(v), "na het tweede dutje de oude drie weer")

# ------------------------------------------------------------------ teksten

func test_elke_zin_past() -> void:
	var zinnen: Array = [Beurt.zin(Beurt.T_DATUM), Beurt.zin(Beurt.T_DAG),
		Beurt.zin(Beurt.T_NACHTEN),
		# the longest second lines the generator can make
		Beurt.uitleg_datum(Beurt.code(9, 25), 13),
		Beurt.uitleg_dag(3, 13),
		Beurt.uitleg_weken(Beurt.code(9, 25)),
		Beurt.uitleg_nachten(Beurt.code(8, 25), Beurt.code(9, 14)),
		Beurt.uitleg_nachten(Beurt.code(11, 28), Beurt.code(12, 14))]
	for band in [3, 4, 5]:
		for b in _beurten(band):
			zinnen.append(Beurt.zin(str(b["regel"])))
			zinnen.append(str(b["uitleg"]))
			if band == 5:
				zinnen.append(Beurt.zin(str(b["regel2"])))
				zinnen.append(str(b["uitleg2"]))
	var gezien := {}
	for zin in zinnen:
		if gezien.has(zin):
			continue
		gezien[zin] = true
		if not Ui.keur_regel("boeking", str(zin)):
			fout("past niet: %s" % zin)
			return
		if Ui.mist_tekens(str(zin)).size() != 0:
			fout("teken mist in de fontsubset: %s" % zin)
			return
	waar(gezien.size() > 50, "veel verschillende zinnen gekeurd: %d" % gezien.size())
	for t in [Beurt.KNOP_ICOON + " " + Beurt.T_KNOP, Beurt.T_TAAK, Beurt.T_NAAM, Beurt.T_LEEG]:
		gelijk(Ui.mist_tekens(t).size(), 0, "elk teken staat in de fontsubset: %s" % t)
	waar(Beurt.T_TAAK.split(" ", false).size() <= 6, "taak ≤ 6 woorden")

func test_elke_knop_past() -> void:
	for band in [3, 4, 5]:
		for b in _beurten(band):
			for kaart in ([1, 2] if band == 5 else [1]):
				var vraag := str(b["vraag" if kaart == 1 else "vraag2"])
				for v in b["keuzes" if kaart == 1 else "keuzes2"]:
					var t := Beurt.icoon(vraag) + " " + Beurt.tekst(vraag, int(v))
					if Ui.mist_tekens(t).size() != 0 or t.length() > 20:
						fout("knop past niet: %s" % t)
						return
					if Beurt.kort(vraag, int(v)).length() > 7:
						fout("korte knop te lang: %s" % Beurt.kort(vraag, int(v)))
						return

# ------------------------------------------------------------------ harnas

func _op(kader := Vector2(1000, 648)) -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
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
	Games.hersteek()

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
	World.zet_dag(dag)
	if band > 0:
		State.vloer = mini(State.BAND_MIN, band)
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _druk(naam: String, strook := STROOK_1) -> bool:
	var st := _knoop(strook)
	if st == null:
		fout("er is geen antwoordstrook %s" % strook)
		return false
	var k := st.get_node_or_null("Rij/" + naam)
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook(strook))])
		return false
	(k as BaseButton).pressed.emit()
	return true

func _strook(strook := STROOK_1) -> Array[String]:
	var uit: Array[String] = []
	var st := _knoop(strook)
	var rij := st.get_node_or_null("Rij") if st != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _knopteksten(strook := STROOK_1) -> Array[String]:
	var uit: Array[String] = []
	var st := _knoop(strook)
	var rij := st.get_node_or_null("Rij") if st != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append((k as Button).text)
	return uit

func _kaart_tekst(kaart: String, deel: String) -> String:
	var k := _knoop(kaart)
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

func _goed(b: Dictionary, kaart := 1) -> String:
	return "Kv%d" % int(b["goed" if kaart == 1 else "goed2"])

func _fout(goed: String, strook := STROOK_1) -> String:
	for k in _strook(strook):
		if k != goed:
			return k
	return ""

func _bord_params() -> Dictionary:
	var p := World.decor_plek(BORD, KAMER)
	return {} if p.is_empty() else (p.get("params", {}) as Dictionary)

# ------------------------------------------------------------------ het spel

func test_de_definitie_in_de_gang() -> void:
	var knoop := (load("res://games/boeking/spel.tscn") as PackedScene).instantiate()
	var d: Dictionary = knoop.definitie()
	knoop.free()
	gelijk(str(d["kamer"]), KAMER, "in de gang")
	gelijk(str(d["naam"]), Beurt.T_NAAM, "de naam")
	gelijk(str((d["hotspot"] as Dictionary)["icoon"]), Beurt.KNOP_ICOON, "pictogram op de knop")
	gelijk(str((d["hotspot"] as Dictionary)["label"]), Beurt.T_KNOP, "woord op de knop")
	waar((d["unlock"] as Callable).call(1, 4), "vanaf één gast")
	gelijk(str((d["taak"] as Dictionary)["tekst"]), Beurt.T_TAAK, "de taak")
	waar(Games.definitie(SPEL).size() > 0, "het spel staat in het register")
	var v: Array = Modellen.bord({})
	waar(v.size() > 50, "het bord heeft voxels")
	waar(Modellen.bord({"balk": 1, "vlag": 1}).size() > v.size(), "de balk en de vlag komen erbij")

func test_een_beurt_groep_4_en_3() -> void:
	for geval in [[5, 4], [2, 4], [2, 3]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var wat := "groep %d, %d gasten" % [band, n]
		_op()
		_wereld(n, band)
		if band == 3:
			groep3()
			State.s["kunnen"] = 2
			gelijk(State.band(), 3, wat + ": nu groep 3")
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), wat + ": het spel start")
		gelijk(World.kamer_nu(), KAMER, wat + ": de camera staat in de gang")
		waar(World.decor_plek(RUST, KAMER).is_empty(), wat + ": het rustende bord is weg")
		gelijk(str(_stand().get("stap", "")), "vertrek", wat + ": de vraag")
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2, 0), wat + ": de beurt komt uit N, band en dag")
		var gast := str(_stand().get("gast", ""))
		var d = World.dier(gast)
		waar(d != null and d.kamer == KAMER, wat + ": het dier van de beurt is in de gang")
		gelijk(_kaart_tekst(KAART_1, "Kolom/Regel"), Beurt.zin(str(b["regel"])), wat + ": de vraag op de kaart")
		gelijk(int(_bord_params().get("vlag", 0)), 1, wat + ": de vlag op de aankomstdag")
		gelijk(int(_bord_params().get("balk", 0)), 0, wat + ": nog geen balk")
		var groot := _knoop(GROOT) as BoekingBord
		waar(groot != null, wat + ": het grote maandbord staat in beeld")
		if groot != null:
			waar(not groot.balk, wat + ": op het grote bord nog geen balk")
			gelijk(groot.vakjes.size(), Beurt.lengte_van(int(b["maand"])), wat + ": de hele maand")
			waar(groot.aankomst >= 0, wat + ": de vlag op de aankomstdag")
			waar(not groot.toon_vertrek, wat + ": de vertrekdag is het antwoord, niet getekend")
			waar(not groot.dicht, wat + ": groep 3/4: de hele maand open")
			# review golf3: the nights stand in the world, not only on the card
			gelijk(groot.nachten_label, str(int(b["nachten"])), wat + ": de nachten in de kop")
		var keuzes := _strook()
		gelijk(keuzes.size(), 4, wat + ": vier keuzes (%s)" % str(keuzes))
		waar(keuzes.has(_goed(b)), wat + ": het goede antwoord staat erbij")
		gelijk(int(State.s["sterren"]), sterren, wat + ": nog geen ster")
		# one miss: the animal sulks, nothing else changes
		var voor := beeld(SPEL)
		_druk(_fout(_goed(b)))
		gelijk(str(_stand().get("stap", "")), "vertrek", wat + ": een misser, dezelfde vraag")
		gelijk(int(_stand().get("missers", 0)), 1, wat + ": de misser is geteld")
		waar(is_sip(gast), wat + ": het dier is teleurgesteld")
		waar(mis_wolk(KAART_1, gast), wat + ": 🔄 Nog een keer")
		gelijk(_kaart_tekst(KAART_1, "Kolom/Hulp"), "", wat + ": geen hulpregel")
		gelijk(int(State.s["sterren"]), sterren, wat + ": een misser kost niets en geeft niets")
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), wat)
		gelijk(int(_bord_params().get("balk", 0)), 0, wat + ": geen balk na een misser")
		if groot != null:
			waar(not groot.balk, wat + ": ook niet op het grote bord")
		gelijk(str(_strook()), str(keuzes), wat + ": dezelfde vier keuzes")
		var hoor := Snd.luister(func() -> void: _druk(_goed(b)))
		waar(hoor.has("ja"), wat + ": het klopt, hoorbaar (%s)" % str(hoor))
		gelijk(str(_stand().get("stap", "")), "af", wat + ": goed")
		gelijk(int(State.s["sterren"]), sterren + 1, wat + ": één ster voor het meedoen")
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, wat + ": één keer geteld voor het niveau")
		gelijk(int((sig.back() as Dictionary)["g"]), 0, wat + ": niet de eerste keer goed")
		gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, wat + ": de volgende beurt is een andere")
		gelijk(int(_bord_params().get("balk", 0)), 1, wat + ": nu pas de balk")
		if groot != null and is_instance_valid(groot):
			waar(groot.balk, wat + ": en de balk met de maantjes op het grote bord")
		await _wacht(TOON + DICHT)
		gelijk(Games.actief(), "", wat + ": het spel sluit zichzelf")
		waar(not World.decor_plek(RUST, KAMER).is_empty(), wat + ": het bord hangt weer in rust")
		_af()

func test_een_beurt_groep_5_twee_kaarten() -> void:
	_op()
	_wereld(7, 5)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	gelijk(str(b["vraag"]), "datum", "kaart 1 vraagt een datum")
	var groot1 := _knoop(GROOT) as BoekingBord
	waar(groot1 != null, "het grote bord staat er")
	if groot1 != null:
		# review golf3: the next month is a closed page before the answer — no
		# boxes to count on from the flag; the nights stand in the title
		waar(groot1.dicht, "kaart 1: de volgende maand is nog dicht")
		gelijk(groot1.nachten_label, "7 + 7" if str(b["soort"]) == "weken" else str(int(b["nachten"])),
			"kaart 1: de nachten in de kop")
	_druk(_goed(b))
	if groot1 != null:
		waar(not groot1.dicht and groot1.balk, "goed: de volgende maand open, de balk erop")
	gelijk(str(_stand().get("stap", "")), "nachten", "dan de tweede kaart")
	gelijk(int(State.s["sterren"]), sterren, "nog geen ster na kaart 1")
	await _wacht(TOON)
	var keuzes := _strook(STROOK_2)
	gelijk(keuzes.size(), 4, "vier keer nachten (%s)" % str(keuzes))
	gelijk(_kaart_tekst(KAART_2, "Kolom/Regel"), Beurt.zin(Beurt.T_NACHTEN), "de tweede vraag")
	var groot := _knoop(GROOT) as BoekingBord
	waar(groot != null and groot.toon_vertrek, "kaart 2: de vertrekdag staat op het bord")
	if groot != null:
		waar(groot.vakjes.size() == 28 and int(groot.vakjes[0]["m"]) != int(groot.vakjes[27]["m"]),
			"groep 5: twee weken van de ene en twee van de volgende maand")
		waar(groot.aankomst >= 0 and groot.vertrek > groot.aankomst, "aankomst en vertrek op het bord")
		waar(not groot.balk, "nog geen balk")
		waar(groot.dicht, "kaart 2: de volgende maand weer dicht (de deur staat op de bladzijde)")
		gelijk(groot.nachten_label, "", "kaart 2: de nachten zijn de vraag, niet in de kop")
	_druk(_fout(_goed(b, 2), STROOK_2), STROOK_2)
	gelijk(str(_stand().get("stap", "")), "nachten", "een misser op kaart 2")
	gelijk(int(State.s["sterren"]), sterren, "geen ster na een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_druk(_goed(b, 2), STROOK_2)
	gelijk(str(_stand().get("stap", "")), "af", "goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	await _wacht(TOON + DICHT)
	gelijk(Games.actief(), "", "het spel sluit zichzelf")
	_af()

func test_zonder_gasten() -> void:
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start ook zonder gasten")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en zegt dat er nog geen gasten zijn, dan dicht")
	_af()

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

const VA_BUDGET := 6

func _va_begin() -> int:
	Reken.voor_test()
	for _i in Reken.BUDGET_MAX - VA_BUDGET:
		Reken.tik("spel", "test:va")
	return Reken.budget()

func _va_eind(wat: String, teller: Dictionary, budget_voor: int) -> void:
	var b := Reken.beurt()
	var r := int(b["reken"])
	var s := int(b["spel"])
	waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
	gelijk(r, int(teller["reken"]), "%s: Reken.beurt().reken = de teller" % wat)
	gelijk(s, int(teller["spel"]), "%s: Reken.beurt().spel = de teller" % wat)
	waar(int(b["goed"]) >= 1, "%s: Reken.goed() vuurde" % wat)
	waar(Reken.budget() > budget_voor, "%s: het budget steeg (%d -> %d)" % [wat, budget_voor,
		Reken.budget()])

func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [2, 3, false], [3, 4, false], [4, 4, true], [6, 4, false],
			[7, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, 2)
		if band == 3:
			groep3()
			State.s["kunnen"] = 2
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := _beurt()
		gelijk(str(_stand().get("stap", "")), "vertrek", "%s: de vraag staat er" % wat)
		if mis:
			_tel("reken")
			_druk(_fout(_goed(b)))
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk(_goed(b))
		if band >= 5:
			gelijk(str(_stand().get("stap", "")), "nachten", "%s: dan de tweede kaart" % wat)
			await _wacht(TOON)
			_tel("reken")
			_druk(_goed(b, 2), STROOK_2)
		gelijk(str(_stand().get("stap", "")), "af", "%s: het goede antwoord rondt af" % wat)
		await _wacht(TOON + DICHT)
		gelijk(Games.actief(), "", "%s: het spel sluit zichzelf, zonder tik" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("boeking " + wat, _teller, va_b)
		_af()

func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var regel := _kaart_tekst(KAART_1, "Kolom/Regel")
	var keuzes := _strook()
	var teksten := _knopteksten()
	var wie := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != wie:
			ander = str(gasten[i]["id"])
			break
	_druk(_fout(_goed(b)))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder",
			"het dier op de balk"]:
		Games.stop()
		match stap:
			"herladen":
				var terug = JSON.parse_string(JSON.stringify(State.s))
				State.s["spel"] = (terug as Dictionary).get("spel", State.s.get("spel", {}))
			"een nieuwe dag":
				Hotel.morgen()
				gelijk(int(State.s["dag"]), 3, "het is de volgende dag")
			"een andere band":
				groep3()
				State.s["kunnen"] = 2
				gelijk(State.band(), 3, "nu groep 3")
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			"het dier op de balk":
				State.s["speler"] = ander
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "vertrek", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde boeking" % stap)
		gelijk(_kaart_tekst(KAART_1, "Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier keuzes" % stap)
		gelijk(str(_knopteksten()), str(teksten), "%s: in dezelfde volgorde" % stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier staat bij het bord, bij dezelfde vraag")
	_druk(_goed(b))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	gelijk(int(_stand().get("dag", -1)), 3, "van vandaag")
	_af()

func test_de_tweede_kaart_komt_ook_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(7, 5, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	_druk(_goed(b))
	await _wacht(TOON)
	var keuzes := _strook(STROOK_2)
	gelijk(keuzes.size(), 4, "de tweede kaart staat er")
	_druk(_fout(_goed(b, 2), STROOK_2), STROOK_2)
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	Hotel.morgen()
	waar(Games.start(SPEL), "terug, de volgende dag")
	gelijk(str(_stand().get("stap", "")), "nachten", "de tweede vraag staat nog open")
	waar(_knoop(KAART_1) == null, "de eerste wordt niet nog eens gevraagd")
	gelijk(str(_strook(STROOK_2)), str(keuzes), "dezelfde vier antwoorden")
	_druk(_goed(b, 2), STROOK_2)
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	_af()

func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		for band in [4, 5]:
			var vp := SubViewport.new()
			vp.size = maat
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			for _f in 4:
				await boom.process_frame
			_wereld(6 if band == 4 else 7, band)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			var wat := "%s groep %d" % [str(maat), band]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 6:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, wat)
			gelijk(_strook().size(), 4, "%s: vier keuzes op de strook" % wat)
			if band == 5:
				Games.stop()
				State.spel_data(SPEL)["stand"]["stap"] = "nachten"
				waar(Games.start(SPEL), "%s: de tweede kaart" % wat)
				for _f in 6:
					await boom.process_frame
				_keur(kader.size, wat + " kaart 2")
				gelijk(_strook(STROOK_2).size(), 4, "%s: vier keer nachten" % wat)
			Games.stop()
			Ui.naamplaten_leeg()
			Hits.wis_alles()
			vp.queue_free()
			await boom.process_frame
			Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

## Every spot of the game: inside the frame, never `krap`, a real tap target,
## and no two of them on top of each other.
func _keur(kader: Vector2, wat: String) -> void:
	var dbg := Hits.debug()
	var eigen: Array = []
	for id in dbg.keys():
		var spot := Hits.spot(id)
		if spot == null or spot.door != SPEL:
			continue
		var d: Dictionary = dbg[id]
		var r: Rect2 = d["rect"]
		eigen.append(r)
		waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s)" % [wat, id, str(r)])
		if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
			continue
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
	waar(eigen.size() >= 2, "%s: het spel staat op het scherm (%d)" % [wat, eigen.size()])
	for i in eigen.size():
		for j in range(i + 1, eigen.size()):
			var snij := (eigen[i] as Rect2).intersection(eigen[j] as Rect2)
			waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
				"%s: geen overlap (%s, %s)" % [wat, str(eigen[i]), str(eigen[j])])

# ------------------------------------------------------------ verificatie 2026-12-11

## Finding 1: the answer was always the middle of "a day early" and "a day
## late" on the strip. Never both neighbours of the answer among the choices,
## for every card the game screen shows (keuzes / keuzes2).
func test_nooit_beide_buren_van_het_antwoord() -> void:
	var slecht := 0
	var voorbeeld := ""
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, DAGEN + 1):
				var b := Beurt.maak(n, band, dag, 0)
				for kaart in ([1, 2] if b.has("keuzes2") else [1]):
					var s := "" if kaart == 1 else "2"
					var g := int(b["goed" + s])
					var buren := Beurt._buren(b, kaart, g)
					var k: Array = b["keuzes" + s]
					if k.has(int(buren[0])) and k.has(int(buren[1])):
						slecht += 1
						if voorbeeld == "":
							voorbeeld = "band %d n %d dag %d kaart %d: %s goed %d" % [band, n, dag, kaart, k, g]
	gelijk(slecht, 0, "het antwoord staat nooit tussen zijn twee buren " + voorbeeld)

## Finding 1, the place: over N = 1..8 × 60 days per band each of the four
## places holds the right answer in 15–35 % of the turns, per card.
func test_plek_van_het_antwoord_verspreid() -> void:
	for band in [4, 5]:
		for kaart in ([1, 2] if band == 5 else [1]):
			var plek := [0, 0, 0, 0]
			var totaal := 0
			for n in range(1, 9):
				for dag in range(1, DAGEN + 1):
					var b := Beurt.maak(n, band, dag, 0)
					var s := "" if kaart == 1 else "2"
					var k: Array = b["keuzes" + s]
					plek[k.find(int(b["goed" + s]))] += 1
					totaal += 1
			for i in 4:
				var deel := float(plek[i]) / totaal
				waar(deel >= 0.15 and deel <= 0.35,
					"band %d kaart %d plek %d: %d/%d" % [band, kaart, i + 1, plek[i], totaal])

## Review golf3: card 2 was always the SMALLEST of the four numbers, card 1
## always the later of the only two days in a row — both found without the sum.
## Over N 1..8 × 60 days × 3 turns a day, per band and card: the rank of the
## answer among the four values (smallest … largest) holds 10–45 % each, and
## every shape a child could learn — "the one whose day before is there", "the
## one whose day after is there", "the one standing alone" — picks the answer
## in at most 45 % of the turns.
func test_geen_vorm_verraadt_het_antwoord() -> void:
	for band in [4, 5]:
		for kaart in ([1, 2] if band == 5 else [1]):
			var rang := [0, 0, 0, 0]
			var regels := {"de dag ervoor staat er": 0, "de dag erna staat er": 0, "staat alleen": 0}
			var alle := 0
			for b in _beurten(band):
				var s := "" if kaart == 1 else "2"
				var g := int(b["goed" + s])
				var k: Array = b["keuzes" + s]
				alle += 1
				var lager := 0
				for v in k:
					if int(v) < g:
						lager += 1
				rang[lager] += 1
				var met_voor: Array = []
				var met_na: Array = []
				var los: Array = []
				for v in k:
					var vb := Beurt._buren(b, kaart, int(v))
					var hv := k.has(int(vb[0]))
					var hn := k.has(int(vb[1]))
					if hv:
						met_voor.append(int(v))
					if hn:
						met_na.append(int(v))
					if not hv and not hn:
						los.append(int(v))
				if met_voor.size() == 1 and int(met_voor[0]) == g:
					regels["de dag ervoor staat er"] += 1
				if met_na.size() == 1 and int(met_na[0]) == g:
					regels["de dag erna staat er"] += 1
				if los.size() == 1 and int(los[0]) == g:
					regels["staat alleen"] += 1
			var wat := "groep %d kaart %d" % [band, kaart]
			for i in 4:
				waar(rang[i] * 100 >= alle * 10 and rang[i] * 100 <= alle * 45,
					"%s: het antwoord als nummer %d van klein naar groot in %d van %d (%s)" % [
						wat, i + 1, rang[i], alle, str(rang)])
			for r in regels:
				waar(int(regels[r]) * 100 <= alle * 45, "%s: '%s' wint %d van %d" % [wat, r,
					int(regels[r]), alle])

## The nap's new strip keeps the rule: never both neighbours of the answer, also
## when it is topped up from the three shown before (open after the fix pass).
func test_na_een_dutje_nooit_beide_buren() -> void:
	for band in [4, 5]:
		for b in _beurten(band):
			for kaart in ([1, 2] if band == 5 else [1]):
				var s := "" if kaart == 1 else "2"
				var g := int(b["goed" + s])
				var oud: Array = b["liever" + s]
				var bu := Beurt._buren(b, kaart, g)
				for wissel in [1, 2, 3]:
					var k := Beurt.na_dutje(g, oud, Beurt.afleiders(b, kaart, oud), wissel, bu)
					if k.has(int(bu[0])) and k.has(int(bu[1])):
						fout("groep %d N %d dag %d kaart %d na dutje %d: %s" % [band, int(b["N"]),
							int(b["dag"]), kaart, wissel, str(k)])
						return
					if k.size() != 4 or k.count(g) != 1:
						fout("na dutje: vier keuzes, één goed: %s" % str(k))
						return
	waar(true, "nooit beide buren na een dutje")

# ------------------------------------------------------------ de beloning

## The payoff (2026-12-17, "levendig"): after the right date the guest's bar
## grows over the big board night by night — never after a miss, gone with
## `stop()`, and with levendig off the bar is there at once, as before.
func _tot_de_vraag(levendig: bool) -> Dictionary:
	_op()
	if levendig:
		Ui.zet_rust_modus(false)
		World.sfeer.aan = true
	_wereld(5, 4)
	World.naar(KAMER)
	waar(Games.start(SPEL), "het spel start")
	var eind := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < eind and _knoop(STROOK_1) == null:
		await (Engine.get_main_loop() as SceneTree).process_frame
	waar(_knoop(STROOK_1) != null, "de vraag staat er")
	return _beurt()

## Frames for `s` seconds: every bar length the big board showed, in order.
func _balken(s: float) -> Array:
	var uit: Array = []
	var eind := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < eind:
		var g := _knoop(GROOT) as BoekingBord
		if g != null:
			var v := int(g.balk_nachten) if g.balk else -2
			if uit.is_empty() or int(uit.back()) != v:
				uit.append(v)
		await (Engine.get_main_loop() as SceneTree).process_frame
	return uit

func test_beloning_de_balk_groeit_nacht_voor_nacht() -> void:
	var b: Dictionary = await _tot_de_vraag(true)
	var spel := _spel()
	_druk(_fout(_goed(b)))
	gelijk(await _balken(Ui.MIS_PAUZE + 0.3), [-2], "na een misser geen balk")
	gelijk(int(spel.feest_n()), 0, "en geen nacht")
	_druk(_goed(b))
	var g := _knoop(GROOT) as BoekingBord
	var n := g.vertrek - g.aankomst
	waar(n >= 1, "%d nachten" % n)
	var gezien := await _balken(Spel.TOON_S + 0.3)
	var verwacht: Array = range(0, n + 1)
	verwacht.append(-1)
	gelijk(gezien, verwacht, "van de vlag tot de deur, nacht voor nacht")
	gelijk(int(spel.feest_n()), n, "een plop per nacht")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel sluit wanneer het altijd sloot")
	World.sfeer_voor_test()
	_af()

func test_beloning_stop_laat_niets_achter() -> void:
	var b: Dictionary = await _tot_de_vraag(true)
	_druk(_goed(b))
	await _wacht(Spel.FEEST_NACHT * 1.5)
	var g := _knoop(GROOT) as BoekingBord
	waar(g != null and g.balk_nachten >= 0, "midden in het groeien")
	Games.stop()
	await _wacht(1.0)
	for id in [GROOT, KAART_1, STROOK_1, KAART_2]:
		waar(_knoop(id) == null, "hotspot %s is opgeruimd" % id)
	gelijk(World.decor_lijst(KAMER).filter(func(d): return d["door"] == SPEL).size(), 0,
		"geen eigen decor blijft achter")
	World.sfeer_voor_test()
	_af()

func test_beloning_niet_levendig_zoals_vroeger() -> void:
	var b: Dictionary = await _tot_de_vraag(false)
	waar(not World.levendig(), "niet levendig")
	var spel := _spel()
	_druk(_goed(b))
	var g := _knoop(GROOT) as BoekingBord
	waar(g != null and g.balk and g.balk_nachten == -1, "de hele balk meteen")
	gelijk(await _balken(Spel.TOON_S * 0.5 + 0.2), [-1], "en hij groeit niet")
	gelijk(int(spel.feest_n()), 0, "geen nachten geteld")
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

## Upright the month board fills the room part beside the animal: a day is a big
## box, the animal is whole, and the board does not jump when he walks.
func test_staand_het_maandbord_is_groot_en_staat_stil() -> void:
	for maat in STAAND:
		for band in [4, 5]:
			await _staand_op(maat, 4 if band == 4 else 7, band)
			var wat := "%s groep %d" % [str(maat), band]
			var dbg := Hits.debug()
			waar(dbg.has(GROOT), "%s: het grote bord staat er" % wat)
			if not dbg.has(GROOT):
				await _staand_af()
				continue
			var r: Rect2 = dbg[GROOT]["rect"]
			waar(r.size.x / 7.0 >= 34.0, "%s: een dag is 34 breed of meer (%.1f)" % [wat, r.size.x / 7.0])
			waar(r.size.y >= (BoekingBord.rijen_van(_beurt()) + 1.6) * r.size.x / 7.0 - 1.0,
				"%s: alle weken passen erop (%s)" % [wat, str(r.size)])
			waar(_in_de_kamer(r), "%s: het bord staat boven het paneel (%s)" % [wat, str(r)])
			var wie := str(_stand()["gast"])
			var dier := World.vlak_van_dier(wie)
			waar(_in_de_kamer(dier), "%s: het dier staat heel in beeld (%s)" % [wat, str(dier)])
			waar(not r.intersects(dier), "%s: het bord dekt het dier niet" % wat)
			World.zet(wie, KAMER, 40.0, 20.0, {})
			World.vuil()
			await _beelden(4)
			waar(r.is_equal_approx(Hits.debug()[GROOT]["rect"]), "%s: het bord blijft staan als hij loopt" % wat)
			await _staand_af()

## The board's rows, counted by hand: a month of 30 days that starts on a Monday
## has five weeks, on a Sunday six; groep 5 sees 28 days.
func test_de_weken_van_het_bord() -> void:
	gelijk(BoekingBord.rijen_van({"maand": 4, "eerste": 0, "band": 4}), 5, "30 dagen vanaf maandag")
	gelijk(BoekingBord.rijen_van({"maand": 4, "eerste": 6, "band": 4}), 6, "30 dagen vanaf zondag")
	gelijk(BoekingBord.rijen_van({"maand": 2, "eerste": 0, "band": 4}), 4, "28 dagen vanaf maandag")
	var bord := BoekingBord.new()
	for band in [4, 5]:
		for dag in range(1, 40):
			var b := Beurt.maak(5, band, dag, 0)
			bord.zet(b)
			gelijk(BoekingBord.rijen_van(b), bord.rijen, "groep %d dag %d: evenveel weken als het bord tekent" % [band, dag])
	bord.free()
