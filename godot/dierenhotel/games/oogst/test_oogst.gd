extends Proef
## oogst — aardbeien plukken in de kas (games-c.md §2), headless.
##
## Driven the way a child drives it: an answer is a `pressed` on a button of
## the real strip, a pick is a `pressed` on the real pick button that hangs on
## the planter.  Only the pure turn logic in `beurt.gd` is called directly.

const SPEL := "oogst"
const KAMER := "kas"
const KAART := "og_som"
const STROOK := "og_som_keuzes"
const PLUK := "og_pluk"
const LEKKER := "og_lekker"
const LEEG := "og_leeg"
const TAFEL := "og_tafel"
const RUST := "rust_og_tafel"
const Telefoonproef := preload("res://tests/telefoonproef.gd")
const Beurt := preload("res://games/oogst/beurt.gd")
const Modellen := preload("res://games/oogst/modellen.gd")
const Spel := preload("res://games/oogst/spel.gd")
const Raad := preload("res://tests/raad.gd")

## The four ticket screens (tablet both ways, phone both ways).
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

# ------------------------------------------------------------------ harnas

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
	Games.hersteek()

## `n` guests from the pool, the first four in a real bed.  `kunnen` lifts
## the adaptive cap so the band really is the band the test asks for.  The
## save is never written: `start_gekozen()` is not called (see test_kraam).
func _wereld(n: int, band: int, dag := 2, kunnen := 5) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = kunnen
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
	# a groep-3 setup lowers the band floor for this test (`State.BAND_MIN`)
	State.vloer = mini(State.BAND_MIN, band)
	gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _tik(id: String) -> bool:
	var k := _knoop(id)
	if k == null or not (k is BaseButton):
		fout("hotspot %s is geen knop om te tikken" % id)
		return false
	(k as BaseButton).pressed.emit()
	return true

## One number on the real strip under the card.
func _kies(getal: int) -> bool:
	var strook := _knoop(STROOK)
	if strook == null:
		fout("er is geen antwoordstrook")
		return false
	var k := strook.get_node_or_null("Rij/Kn%d" % getal)
	if k == null:
		fout("getal %d staat niet op de strook" % getal)
		return false
	(k as BaseButton).pressed.emit()
	return true

## The numbers on the strip, in order.
func _strook() -> Array[int]:
	var uit: Array[int] = []
	var strook := _knoop(STROOK)
	if strook == null:
		return uit
	var rij := strook.get_node_or_null("Rij")
	if rij == null:
		return uit
	for k in rij.get_children():
		var naam := str(k.name)
		if naam.begins_with("Kn"):
			uit.append(int(naam.substr(2)))
	return uit

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(KAART)
	if k == null:
		return ""
	# the sum line as the game wrote it: with a gap the box stands IN it
	# ("57 +" · box · "= 80", 2026-12-06), so the line is read from the card
	if deel == "Kolom/Rij/Som" and k is UiSomkaart:
		return (k as UiSomkaart).som_tekst()
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _spel() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _tafel() -> Dictionary:
	return World.decor_plek(TAFEL, KAMER)

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## The strip is locked for `Ui.MIS_PAUZE` after a miss (S5): tap again only
## after it, the way a child with a real finger does.
func _wacht_mispauze() -> void:
	await _wacht(Ui.MIS_PAUZE + 0.25)

## The next card comes SOM_S after a right answer.
func _wacht_kaart() -> void:
	await _wacht(Spel.SOM_S + 0.25)

## A number on the strip that is not the answer.
func _fout_getal(goed: int) -> int:
	for k in _strook():
		if k != goed:
			return k
	return goed + 1

## Frames run until the guest has picked everything (the turn is `af`), or
## `max_s` passed; returns every `geplukt` the turn went through, in order.
func _wacht_tot_af(max_s := 8.0) -> Array:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	var reeks: Array = [int(_stand().get("geplukt", 0))]
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		var g := int(_stand().get("geplukt", 0))
		if g != int(reeks[reeks.size() - 1]):
			reeks.append(g)
		if str(_stand().get("stap", "")) == "af":
			break
		await boom.process_frame
	return reeks

## Frames run until the guest has picked at least `n` steps' worth.
func _wacht_tot_geplukt(n: int, max_s := 4.0) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while int(_stand().get("geplukt", 0)) < n and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await boom.process_frame

func _berries(b: Array) -> int:
	var t := 0
	for n in b:
		t += maxi(0, int(n))
	return t

# -------------------------------------------------------------- aanmelding

## The directory scan finds the game, and its registration says where it lives
## and what it hangs on (games-c.md §2.2).
func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt oogst")
	var def := Games.definitie(SPEL)
	gelijk(def.get("naam", ""), "Aardbeien plukken", "naam")
	gelijk(def.get("kamer", ""), KAMER, "kamer")
	gelijk(def.get("stub", true), false, "geen stub")
	var hs: Dictionary = def.get("hotspot", {})
	gelijk(hs.get("obj", ""), "aardbeienbakz", "de ingang is verankerd aan de aardbeienbak")
	gelijk(hs.get("rust", ""), RUST, "en hangt aan de rustende pluktafel")
	gelijk(hs.get("icoon", ""), "🍓", "icoon")
	gelijk(hs.get("label", ""), "Plukken", "label")
	# the planter really stands where the entry is anchored, and the nudge lands
	# on the table
	var bak := World.mik("aardbeienbakz", KAMER)
	waar(not bak.is_empty(), "de aardbeienbak staat in de kas")
	gelijk(float(bak.get("x", 0)) + float(hs["dx"]), float(Spel.TAFEL_X), "x van de tafel")
	gelijk(float(bak.get("z", 0)) + float(hs["dz"]), float(Spel.TAFEL_Z), "z van de tafel")
	var modellen: Dictionary = def.get("modellen", {})
	waar(modellen.has("oogst_tafel"), "het tafelmodel wordt bij de scan aangemeld")
	waar(Art.heeft_model("oogst_tafel"), "en Art kent het")
	var rust: Array = def.get("rust", [])
	gelijk(rust.size(), 1, "één rustspul: de pluktafel")
	gelijk(str((rust[0] as Dictionary).get("id", "")), RUST, "met het id van de ingang")
	var taak: Dictionary = def.get("taak", {})
	gelijk(taak.get("id", ""), "oogst", "taak id")
	gelijk(taak.get("kamer", ""), KAMER, "het briefje zegt: in de kas")
	waar(int(taak.get("prio", 0)) >= 5, "een gewoon klusje (prio ≥ 5)")
	waar(Ui.keur_taak("oogst", str(taak.get("tekst", ""))), "het briefje heeft ≤ 6 woorden")
	var unlock: Callable = def["unlock"]
	waar(not unlock.call(0, 3), "zonder gasten niet")
	waar(unlock.call(1, 3), "vanaf één gast wel")

## The table model bakes at every scale, with and without punnets.  There are
## no ghost berries any more (owner, 2026-09-24: no help after a miss): an old
## `spook` parameter changes nothing.
func test_de_pluktafel_bakt() -> void:
	for g in [2, 3, 4]:
		for params in [{}, {"b": [10, 10, 4, 0, -1]}, {"b": Spel.RUST_BAKJES},
				{"b": [10, 10, 10, 10, 10, 10, 10, 10, 10, 10]}]:
			var p = Art.plaat("oogst_tafel", g, params)
			waar(p != null and p.w > 0 and p.h > 0, "oogst_tafel bakt op g=%d met %s" % [g, str(params)])
	# the berries are really in the model: more berries, more voxels
	var leeg: Array = Modellen.tafel({"b": [0]})
	var vol: Array = Modellen.tafel({"b": [10]})
	waar(vol.size() > leeg.size(), "een vol bakje heeft meer voxels dan een leeg")
	gelijk(Modellen.tafel({"b": [4], "spook": 0}).size(), Modellen.tafel({"b": [4]}).size(),
		"geen bleke spookaardbeien meer in de lege gaatjes")
	# ten places, five per column, none on top of another
	var gezien := {}
	for i in 10:
		var p := Modellen.plek(i)
		waar(not gezien.has(p), "plek %d is een eigen plek" % i)
		gezien[p] = true
		waar(absi(p.x) + Modellen.BAKJE_L / 2 <= 13 and absi(p.y) + Modellen.BAKJE_D_Z / 2 <= 18,
			"plek %d ligt op het tafelblad" % i)

# ------------------------------------------------------------- het rekenen

## Every band, many days and hotel sizes: the table is place value on punnets
## of ten, the second question is the complement, and the numbers stay inside
## the band's range (games-c.md §2.3).
func test_de_getallen_per_band() -> void:
	for dag in range(1, 15):
		for n in [1, 2, 3]:
			var o := Beurt.opzet(n, 3, dag)
			waar(int(o["vol"]) in [0, 1], "groep 3: hooguit één vol bakje")
			waar(int(o["T"]) <= 19, "groep 3: tot 20 (%d)" % int(o["T"]))
			waar(int(o["los"]) >= (3 if int(o["vol"]) == 0 else 1), "een open bakje met genoeg")
			gelijk(int(o["doel"]), int(o["vol"]) + 1, "groep 3 vult het open bakje")
			gelijk(int(o["nodig"]), 10 - int(o["los"]), "splitsen tot 10")
		for n in [1, 4, 5, 6, 8]:
			var o := Beurt.opzet(n, 4, dag)
			waar(int(o["vol"]) >= clampi(n + 1, 3, 8) and int(o["vol"]) <= clampi(n + 2, 3, 8),
				"eind groep 4: een vol bakje per gast plus twee (%d)" % int(o["vol"]))
			waar(int(o["T"]) >= 31 and int(o["T"]) <= 89, "eind groep 4: tot 100 (%d)" % int(o["T"]))
			waar(int(o["doel"]) >= int(o["vol"]) + 2 and int(o["doel"]) <= 10,
				"eind groep 4: aanvullen tot een tiental verder of 100")
			gelijk(int(o["nodig"]), 10 * int(o["doel"]) - int(o["T"]), "aanvullen tot het doel")
			waar(int(o["nodig"]) >= 11 and int(o["nodig"]) <= 39, "over het tiental heen (%d)" % int(o["nodig"]))
			waar(int(o["nodig"]) % 10 + int(o["T"]) % 10 == 10, "de eenheden gaan over de tien")
		for n in [7, 8, 9, 10]:
			# rule 1: a band-5 turn saved before 2026-12-11 (R2)
			var o := Beurt.opzet(n, 5, dag, 1)
			waar(int(o["vol"]) >= 5 and int(o["vol"]) <= 8, "groep 5: vijf tot acht volle bakjes")
			gelijk(int(o["doel"]), 10, "groep 5: tot alle tien vol zijn")
			gelijk(int(o["nodig"]), 100 - int(o["T"]), "aanvullen tot 100")
			waar(int(o["nodig"]) >= 11 and int(o["nodig"]) <= 49, "en dat is 11 … 49")
	for band in [3, 4, 5]:
		for dag in range(1, 8):
			var o := Beurt.opzet(4, band, dag)
			gelijk(int(o["T"]), 100 * int(o["kist"]) + 10 * int(o["vol"]) + int(o["los"]),
				"T is honderdtallen, tientallen en eenheden")
			gelijk(int(o["T"]) + int(o["nodig"]), int(o["D"]), "na het plukken is het doel bereikt")
			if band < 5:
				gelijk(int(o["D"]), 10 * int(o["doel"]), "het doel is een tiental")
				waar(int(o["los"]) >= 1 and int(o["los"]) <= 9, "het open bakje is nooit leeg of vol")
			gelijk(str(Beurt.opzet(4, band, dag)), str(o), "dezelfde dag, dezelfde tafel")

## The four answers carry the slips a child really makes: the digits turned
## round (14 becomes 41), and they never go past 100.
func test_de_vier_antwoorden() -> void:
	for band in [3, 4, 5]:
		for dag in range(1, 10):
			var n: int = [2, 5, 8][band - 3]
			var o := Beurt.opzet(n, band, dag)
			var m := Beurt.max_getal(o)
			var sp := Beurt.spreid(o)
			var tel := Afleiders.vier(int(o["T"]), dag, {"max": m, "liever": Beurt.liever_tel(o),
				"spreid": sp, "min": 1 if sp else 0})
			gelijk(tel.size(), 4, "vier antwoorden op de telvraag")
			waar(tel.has(int(o["T"])), "het goede staat erbij")
			if int(o["vol"]) > 0 and int(o["los"]) != int(o["vol"]) and int(o["kist"]) == 0:
				var om := 10 * int(o["los"]) + int(o["vol"])
				if sp:
					# rule 2 (`spreid`): a slip of its own, behind the punnets off
					waar(Beurt.liever_tel(o).has(om), "de omgedraaide cijfers zijn een slip (%s)"
						% str(Beurt.liever_tel(o)))
				else:
					waar(tel.has(om), "en de omgedraaide cijfers (%s)" % str(tel))
			var bij := Afleiders.vier(int(o["nodig"]), dag, {"max": m, "liever": Beurt.liever_bij(o),
				"spreid": sp, "min": 1 if sp else 0})
			waar(bij.has(int(o["nodig"])), "de aanvulvraag heeft het goede antwoord")
			for v in tel + bij:
				waar(v >= 0 and v <= m, "nooit buiten 0 … %d (%d)" % [m, v])

## The punnets on the table follow the picking: one berry at a time into the
## open punnet, then (band 5) a whole punnet per tap; the table always holds
## what the sum line says.
func test_plukken_via_de_tien() -> void:
	for band in [3, 4, 5]:
		# band 5 here is rule 1 (an old saved turn); rule 2: test_groep_5_plukt_kisten
		var o := Beurt.opzet([2, 4, 8][band - 3], band, 3, 1)
		var geplukt := 0
		var tikken := 0
		while Beurt.pluk_stap(o, geplukt) > 0 and tikken < 100:
			var stap := Beurt.pluk_stap(o, geplukt)
			if geplukt < 10 - int(o["los"]):
				gelijk(stap, 1, "band %d: eerst één aardbei per tik" % band)
			else:
				gelijk(stap, 10, "band %d: daarna een heel bakje per tik" % band)
			geplukt += stap
			tikken += 1
			var b := Beurt.bakjes(o, geplukt)
			gelijk(_berries(b), int(o["T"]) + geplukt, "band %d: op tafel ligt T + geplukt" % band)
		gelijk(geplukt, int(o["nodig"]), "band %d: precies het antwoord geplukt" % band)
		var eind := Beurt.bakjes(o, geplukt)
		for i in int(o["doel"]):
			gelijk(int(eind[i]), 10, "band %d: bakje %d is vol" % [band, i])
		for i in range(int(o["doel"]), 10):
			gelijk(int(eind[i]), -1, "band %d: plek %d blijft leeg" % [band, i])
		if band == 5:
			gelijk(tikken, (10 - int(o["los"])) + int((int(o["nodig"]) - (10 - int(o["los"]))) / 10.0),
				"groep 5: de losse aardbeien en dan per tien")

## Every sentence a child reads fits the budget and has its glyphs.
func test_elke_zin_past() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	var zinnen := [Beurt.T_TEL, Beurt.T_TEL2, Beurt.T_BIJ, Beurt.T_HONDERD, Beurt.T_AF,
		Beurt.T_PLUKT, Beurt.T_AF2 % 100]
	for zin in zinnen:
		waar(Ui.keur_regel("oogst", zin), "binnen het budget: %s" % zin)
		waar((Beurt.ICOON + " " + zin).length() <= 40, "met het pictogram ≤ 40 tekens: %s" % zin)
		gelijk(Ui.mist_tekens(zin).size(), 0, "alle tekens bestaan: %s" % zin)
	for teken in [Beurt.ICOON, Beurt.ICOON_AF, Beurt.ICOON_LEKKER]:
		gelijk(Ui.mist_tekens(teken).size(), 0, "het pictogram %s staat in de fontsubset" % teken)
	var o := {"band": 4, "vol": 3, "los": 7, "T": 37, "doel": 6, "nodig": 23}
	gelijk(Beurt.som_bij(o), "37 + __ = 60", "de aanvulsom met het gat")
	gelijk(str(Beurt.vraag_bij(o)[0]), "Hoeveel nog tot 60?", "de vraag naar het tiental verder")
	var o4 := {"band": 4, "vol": 6, "los": 4, "T": 64, "doel": 10, "nodig": 36}
	gelijk(Beurt.som_bij(o4), "64 + __ = 100", "eind groep 4: ook tot honderd")
	gelijk(str(Beurt.vraag_bij(o4)[0]), Beurt.T_HONDERD, "met de honderdvraag")
	var o3 := {"band": 3, "vol": 1, "los": 4, "T": 14, "doel": 2, "nodig": 6}
	gelijk(Beurt.som_bij(o3), "4 + __ = 10", "groep 3 blijft splitsen tot 10")
	for t in [10, 20, 30, 40, 50, 60, 70, 80, 90]:
		var zin: String = Beurt.T_TOT % t
		waar(Ui.keur_regel("oogst", zin), "binnen het budget: %s" % zin)
		gelijk(Ui.mist_tekens(zin).size(), 0, "alle tekens bestaan: %s" % zin)
	var o5 := {"band": 5, "vol": 6, "los": 3, "T": 63, "doel": 10, "nodig": 37}
	gelijk(Beurt.som_bij(o5), "63 + __ = 100", "de aanvulsom tot honderd")
	var o6 := {"band": 5, "vol": 7, "los": 0, "T": 370, "doel": 50, "nodig": 130,
		"kist": 3, "D": 500}
	gelijk(Beurt.som_bij(o6), "370 + __ = 500", "groep 5: tot 500 in tientallen")
	gelijk(str(Beurt.vraag_bij(o6)[0]), "Hoeveel nog tot 500?", "de vraag naar 500")
	for zin in [Beurt.T_KIST, Beurt.T_TOT % 1000, Beurt.T_TOT % 150]:
		waar(Ui.keur_regel("oogst", zin), "binnen het budget: %s" % zin)
		waar((Beurt.ICOON + " " + zin).length() <= 40, "met het pictogram ≤ 40 tekens: %s" % zin)
		gelijk(Ui.mist_tekens(zin).size(), 0, "alle tekens bestaan: %s" % zin)
	# the help ladder is gone (owner, 2026-09-24): no counting line, no ghost
	var namen: Array[String] = []
	for m in (Beurt as Script).get_script_method_list():
		namen.append(str(m["name"]))
	waar(namen.has("som_bij"), "de methodelijst van beurt.gd is te lezen")
	for weg in ["hulp_tel", "hulp_bij", "spook_tel", "spook_bij"]:
		waar(not namen.has(weg), "geen %s meer in beurt.gd" % weg)

# ------------------------------------------------------------ een hele beurt

## Groep 4, the whole turn by finger: count, one miss, fill, pick, done.
func test_een_beurt_in_groep_4() -> void:
	_op()
	var gasten := _wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var o := Beurt.opzet(4, 4, 2)
	gelijk(_stand().get("stap", ""), "tel", "de telvraag staat er meteen (R1)")
	gelijk(_kaart_tekst("Kolom/Regel"), "🍓 " + Beurt.T_TEL, "de zin op de kaart")
	var keuzes := _strook()
	gelijk(keuzes.size(), 4, "vier antwoorden")
	waar(keuzes.has(int(o["T"])), "het goede staat erbij (%s)" % str(keuzes))
	# the table stands with its punnets: vol full, one open
	var tafel := _tafel()
	waar(not tafel.is_empty(), "de pluktafel staat in de kas")
	gelijk(str(tafel["params"]["b"]), str(Beurt.bakjes(o, 0)), "met de bakjes van vandaag")
	waar(World.decor_plek(RUST, KAMER).is_empty(), "het rustspul is weg zolang er gespeeld wordt")
	# the guest of the turn came in and stands beside the table (the doors are
	# a teleport in reduced motion, the last leg in the room is a short walk)
	await _wacht(1.2)
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de gast van de beurt is in de kas")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "naast de tafel")
	# a miss: nothing lost, the same four choices, the picker disappointed —
	# and no help (owner, 2026-09-24)
	var sterren := int(State.s["sterren"])
	var fout_getal := -1
	for k in keuzes:
		if k != int(o["T"]):
			fout_getal = k
			break
	_kies(fout_getal)
	gelijk(_stand().get("stap", ""), "tel", "een misser: dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	waar(is_sip(gast), "de plukker is teleurgesteld")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "en er komt geen hulpregel")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets")
	var strook := _knoop(STROOK) as UiKeuzes
	waar(strook != null and strook.op_slot, "de strook staat even op slot (S5)")
	await _wacht_mispauze()
	gelijk(str(_strook()), str(keuzes), "daarna dezelfde vier keuzes in dezelfde volgorde")
	# right: the second question
	_kies(int(o["T"]))
	await _wacht_kaart()
	gelijk(_stand().get("stap", ""), "bij", "tweede vraag: hoeveel passen er nog bij")
	gelijk(_kaart_tekst("Kolom/Regel"), "🍓 " + str(Beurt.vraag_bij(o)[0]), "de zin van de tweede vraag")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), "%d + __ = %d" % [int(o["T"]), 10 * int(o["doel"])],
		"de aanvulsom over het tiental heen")
	var kk := _knoop(KAART)
	if kk != null:
		gelijk((kk.get_node("Kolom/Rij/Som") as Label).text, "%d +" % int(o["T"]),
			"voor het vakje: het getal en het plusteken")
		gelijk((kk.get_node("Kolom/Rij/SomNa") as Label).text, "= %d" % (10 * int(o["doel"])),
			"het vakje staat in het gat, de uitkomst erachter")
	waar(_strook().has(int(o["nodig"])), "het goede antwoord staat op de strook")
	_kies(int(o["nodig"]))
	await _wacht_kaart()
	# wave 2: the guest picks by himself — no pick button, and the card gives
	# no number away
	gelijk(_stand().get("stap", ""), "pluk", "nu plukt de gast")
	waar(_knoop(PLUK) == null, "geen plukknop: het kind hoeft niet te tikken")
	gelijk(_kaart_tekst("Kolom/Regel"), "🍓 " + Beurt.T_PLUKT, "kijk, de bakjes worden vol")
	var hoor := Snd.luister(func() -> void: _spel().pluk())
	waar(hoor.has("pluk"), "een aardbei klinkt als plukken (%s)" % str(hoor))
	if str(_stand().get("stap", "")) == "pluk":
		gelijk(_kaart_tekst("Kolom/Rij/Vak"), str(int(o["T"]) + int(_stand().get("geplukt", 0))),
			"het vakje telt mee")
	var reeks := await _wacht_tot_af()
	gelijk(int(reeks[reeks.size() - 1]), int(o["nodig"]), "precies het antwoord geplukt (%s)" % str(reeks))
	gelijk(_stand().get("stap", ""), "af", "alle bakjes vol")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	gelijk(_kaart_tekst("Kolom/Regel"), "✅ " + Beurt.T_AF, "de slotzin")
	gelijk(_kaart_tekst("Kolom/Regel2"), Beurt.T_AF2 % (10 * int(o["doel"])), "zoveel voor de gasten")
	gelijk(_kaart_tekst("Kolom/Rij/Vak"), str(10 * int(o["doel"])), "het totaal in het vakje")
	waar(_knoop(PLUK) == null, "er valt niets meer te plukken")
	waar(_knoop(LEKKER) != null, "de gast proeft")
	var eind: Array = _tafel()["params"]["b"]
	for i in int(o["doel"]):
		gelijk(int(eind[i]), 10, "bakje %d is vol" % i)
	waar(gasten.size() == 4, "vier gasten")
	_af()

## Groep 5 goes to a hundred, and "via the ten": first the loose berries, then
## a whole punnet per step — the guest picks it that way by himself.
func test_een_beurt_in_groep_5() -> void:
	_op()
	_wereld(8, 5)
	waar(Games.start(SPEL), "het spel start")
	var o := Beurt.opzet(8, 5, 2)
	gelijk(int(o["kist"]), 0, "N 8, dag 2: twee stappen, via de honderd")
	waar(int(o["D"]) >= 110 and int(o["D"]) <= 150, "voorbij de honderd (%d)" % int(o["D"]))
	gelijk(int(_stand().get("regel", 0)), Beurt.REGEL, "een nieuwe beurt volgt regel 2")
	_kies(int(o["T"]))
	await _wacht_kaart()
	gelijk(_kaart_tekst("Kolom/Regel"), "🍓 " + Beurt.T_TOT % int(o["D"]), "hoeveel nog tot D")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), "%d + __ = %d" % [int(o["T"]), int(o["D"])],
		"de som voorbij honderd")
	_kies(int(o["nodig"]))
	await _wacht_kaart()
	gelijk(_stand().get("stap", ""), "pluk", "plukken")
	waar(_knoop(PLUK) == null, "geen plukknop")
	var reeks := await _wacht_tot_af()
	var bakjes_stappen := 0
	for i in range(1, reeks.size()):
		var voor := int(reeks[i - 1])
		var stap := int(reeks[i]) - voor
		if voor >= 10 - int(o["los"]):
			gelijk(stap, 10, "na het volle bakje: een heel bakje per stap (%s)" % str(reeks))
			bakjes_stappen += 1
		else:
			gelijk(stap, 1, "eerst één aardbei per stap (%s)" % str(reeks))
	gelijk(_stand().get("stap", ""), "af", "tot het doel")
	gelijk(bakjes_stappen, int((int(o["D"]) - 10 * (int(o["vol"]) + 1)) / 10.0),
		"de lege bakjes elk in één stap")
	gelijk(_kaart_tekst("Kolom/Rij/Vak"), str(int(o["D"])), "het doel aan aardbeien")
	gelijk(_kaart_tekst("Kolom/Regel2"), Beurt.T_AF2 % int(o["D"]), "zoveel voor de gasten")
	_af()

## Groep 3: one open punnet (and sometimes one full one beside it); the only
## band that is told what a full punnet holds, and only when there is one.
func test_een_beurt_in_groep_3() -> void:
	for dag in [2, 3]:
		_op()
		_wereld(2, 3, dag)
		waar(Games.start(SPEL), "het spel start (dag %d)" % dag)
		var o := Beurt.opzet(2, 3, dag)
		var zin2 := _kaart_tekst("Kolom/Regel2")
		if int(o["vol"]) > 0:
			gelijk(zin2, Beurt.T_TEL2, "een vol bakje: de zin wat erin zit")
		else:
			gelijk(zin2, "", "alleen een open bakje: één zin")
		_kies(int(o["T"]))
		await _wacht_kaart()
		gelijk(_kaart_tekst("Kolom/Rij/Som"), "%d + __ = 10" % int(o["los"]), "splitsen tot 10")
		_kies(int(o["nodig"]))
		await _wacht_kaart()
		await _wacht_tot_af()
		gelijk(_stand().get("stap", ""), "af", "het bakje is vol (dag %d)" % dag)
		_af()

## The owner, 2026-09-24: "Nee geef geen hulp na fouten.  Kinderen moeten zelf
## leren rekenen.  Fout antwoord kiezen moet niet beloond worden met hulp maar
## juist een teleurgesteld dier."  One, two and three wrong answers on both
## questions: every time the picker sulks with `🔄 Nog een keer` beside him,
## and after the pause the table, the card and the strip are exactly what
## they were — no counting line, no pale number on the table, no pale berries
## in the open punnet.  The same question stays, nothing is lost, and the
## right answer still goes on.
func test_geen_hulp_na_een_fout() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var o := Beurt.opzet(4, 4, 2)
	await _wacht(1.2)
	var gast := str(_stand().get("gast", ""))
	var sterren := int(State.s["sterren"])
	for vraag in [["tel", int(o["T"])], ["bij", int(o["nodig"])]]:
		var goed := int(vraag[1])
		var regel := _kaart_tekst("Kolom/Regel")
		var keuzes := _strook()
		var voor := beeld(SPEL)
		waar(voor.has(KAART) and voor.has(STROOK) and voor.has("decor " + TAFEL),
			"%s: het beeld kent de kaart, de strook en de tafel (%s)" % [vraag[0], str(voor.keys())])
		for i in 3:
			var wat := "%s, misser %d" % [vraag[0], i + 1]
			_kies(_fout_getal(goed))
			waar(is_sip(gast), "%s: de plukker is teleurgesteld" % wat)
			waar(mis_wolk(KAART), "%s: met 🔄 Nog een keer" % wat)
			gelijk(_kaart_tekst("Kolom/Hulp"), "", "%s: geen hulpregel" % wat)
			await _wacht_mispauze()
			niets_erbij(voor, beeld(SPEL), wat)
			gelijk(_stand().get("stap", ""), vraag[0], "%s: dezelfde vraag" % wat)
			gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde zin" % wat)
			gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier keuzes" % wat)
			waar(not (_tafel()["params"] as Dictionary).has("spook"),
				"%s: geen bleke aardbeien" % wat)
		_kies(goed)
		await _wacht_kaart()
	gelijk(int(_stand().get("missers", 0)), 6, "zes missers geteld, voor het adaptieve signaal")
	gelijk(int(State.s["sterren"]), sterren, "en niets verloren")
	gelijk(_stand().get("stap", ""), "pluk", "het goede antwoord gaat gewoon door")
	_af()

func _wolk_tekst(k: Control) -> String:
	var uit := ""
	for l in k.find_children("*", "Label", true, false):
		uit += (l as Label).text + " "
	return uit

## A reload in the middle of a turn picks up where the child was: the second
## question is still the second question, the picked berries are still there.
func test_herladen_hervat_de_beurt() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var o := Beurt.opzet(4, 4, 2)
	_kies(int(o["T"]))
	await _wacht_kaart()
	Games.stop()
	gelijk(_stand().get("stap", ""), "bij", "de stand is bewaard")
	waar(Games.start(SPEL), "opnieuw gestart")
	gelijk(_stand().get("stap", ""), "bij", "verder bij de tweede vraag")
	gelijk(_kaart_tekst("Kolom/Regel"), "🍓 " + str(Beurt.vraag_bij(o)[0]), "met dezelfde vraag")
	_kies(int(o["nodig"]))
	await _wacht_kaart()
	await _wacht_tot_geplukt(1)
	Games.stop()
	var g1 := int(_stand().get("geplukt", 0))
	waar(g1 >= 1, "de gast plukte al (%d)" % g1)
	waar(Games.start(SPEL), "en nog een keer")
	gelijk(int(_stand().get("geplukt", 0)), g1, "de geplukte aardbeien liggen er nog")
	gelijk(str(_tafel()["params"]["b"]), str(Beurt.bakjes(o, g1)), "ook op de tafel")
	if g1 < int(o["nodig"]):
		gelijk(_stand().get("stap", ""), "pluk", "en de gast plukt verder")
		await _wacht_tot_af()
		gelijk(_stand().get("stap", ""), "af", "tot alles vol is")
		gelijk(int(_stand().get("geplukt", 0)), int(o["nodig"]), "precies het antwoord")
	# the JSON way back: floats in the save are read as numbers
	var d := State.spel_data(SPEL)
	var st: Dictionary = d["stand"]
	st["geplukt"] = 1.0
	st["missers"] = 0.0
	Games.stop()
	waar(Games.start(SPEL), "na een JSON-ronde")
	gelijk(typeof(_stand()["geplukt"]), TYPE_INT, "geplukt is weer een geheel getal")
	# another day is another table
	Games.stop()
	State.s["dag"] = 3
	waar(Games.start(SPEL), "de volgende dag")
	gelijk(_stand().get("stap", ""), "tel", "begint opnieuw met tellen")
	_af()

## "Een methode om te wisselen met welk dier je de spellen speelt" (owner,
## 2026-09-23, world.md §5.8): every guest with a bed may pick, in check-in
## order; the animal on the game bar hands the table to the next one in a
## fresh turn — nothing is taken away — and the next start picks with the
## animal the child chose.
## Eigenaar, 2026-09-23: "Zorg dat de minigame pas begint wanneer het dier er
## is."  De plukker komt uit zijn kamer: de pluktafel met haar bakjes staat er
## al, maar de telvraag komt pas als hij naast de tafel staat.  Tot dan hangt
## het hotelwolkje "komt eraan" met `👀 Volg` aan de kasdeur, ook tijdens het
## spel.
func test_de_telvraag_wacht_op_de_plukker() -> void:
	_op()
	Ui.zet_rust_modus(false)
	var gasten := _wereld(1, 3)
	var id := str(gasten[0]["id"])
	World.zet(id, str(gasten[0]["kamer"]), 60.0, 60.0)   # in zijn eigen kamer
	World.pauzeer(true)                     # de test tikt de wereld zelf
	waar(Games.start(SPEL), "het spel start")
	gelijk(Games.speler(), id, "hij plukt")
	waar(Hits.spot(KAART) == null, "nog geen vraag")
	waar(not _tafel().is_empty(), "de pluktafel staat er al")
	waar(Games.verwacht_dier(id), "het spel wacht op hem")
	waar(_komt_eraan_in_beeld(id), "zijn wolkje 'komt eraan' hangt aan de kasdeur")
	waar(_tik_tot_hij_binnen_is(id, KAMER), "hij stapt de kas in")
	await _wacht(0.35)
	waar(Hits.spot(KAART) == null, "zolang hij naar de tafel loopt, is er geen vraag")
	waar(_tik_tot_hij_staat(id, KAMER), "hij loopt naar de tafel")
	waar(await _staat_er_binnen(STROOK, 1500), "naast de tafel: de telvraag met de strook")
	gelijk(_kaart_tekst("Kolom/Regel"), "🍓 " + Beurt.T_TEL, "hoeveel aardbeien er liggen")
	waar(not Games.verwacht_dier(id), "het spel wacht niet meer")
	World.pauzeer(false)
	_af()

## Tick until `id` stands still in `kamer`: arrived, not walking any more.
func _tik_tot_hij_staat(id: String, kamer: String) -> bool:
	var d = World.dier(id)
	var t := 0
	while d != null and t < 5000 and not (d.kamer == kamer and str(d.reis_doel).is_empty()
			and (d.route as Array).is_empty() and (d.punten as Array).is_empty()):
		World._tik()
		t += 1
	return d != null and d.kamer == kamer and (d.punten as Array).is_empty()

## Tick until `id` has stepped into `kamer` (and may still walk on in it).
func _tik_tot_hij_binnen_is(id: String, kamer: String) -> bool:
	var d = World.dier(id)
	var t := 0
	while d != null and d.kamer != kamer and t < 5000:
		World._tik()
		t += 1
	return d != null and d.kamer == kamer

## Real time, frames running, until hotspot `id` exists.
func _staat_er_binnen(id: String, ms: int) -> bool:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		if Hits.spot(id) != null:
			return true
		await boom.process_frame
	return Hits.spot(id) != null

## The hotel's "komt eraan" bubble of `id` hangs in the room in view, and stands
## on the glass while the game runs.
func _komt_eraan_in_beeld(id: String) -> bool:
	Hotel.komt_eraan()
	Hits.plaats()
	var w := Hits.spot("komt_" + id)
	return w != null and is_instance_valid(w.knoop) and w.knoop.visible

func test_het_kind_kiest_wie_er_plukt() -> void:
	_op()
	var gasten := _wereld(4, 4)
	var ids: Array[String] = []
	for g in gasten:
		ids.append(str(g["id"]))
	waar(Games.start(SPEL), "het spel start")
	gelijk(str(Games.spelers()), str(ids), "wie mag plukken: iedereen met een bed, op volgorde")
	gelijk(Games.speler(), str(_stand().get("gast", "")), "de balk weet wie er plukt")
	var o := Beurt.opzet(4, 4, 2)
	_kies(int(o["T"]))
	await _wacht_kaart()
	gelijk(_stand().get("stap", ""), "bij", "de telvraag is af")
	var sterren := int(State.s["sterren"])
	var volgende := Games.volgende_speler()
	waar(not volgende.is_empty() and volgende != Games.speler(), "er is een ander dier")
	waar(Games.wissel_speler(), "het dier op de balk geeft de beurt door")
	gelijk(Games.actief(), SPEL, "het plukken gaat door")
	gelijk(Games.speler(), volgende, "met het volgende dier")
	gelijk(str(_stand().get("gast", "")), volgende, "in een eigen beurt")
	gelijk(_stand().get("stap", ""), "tel", "die weer bij het tellen begint")
	gelijk(int(State.s["sterren"]), sterren, "er ging geen ster af")
	Games.stop()
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(Games.speler(), volgende, "met het gekozen dier")
	_af()

## Nobody in a bed yet: the game says so on the planter and closes itself.
func test_zonder_gasten() -> void:
	_op()
	State.nieuw_spel()
	State.s["gasten"] = []
	World.sync([])
	waar(Games.start(SPEL), "het spel start")
	waar(_knoop(LEEG) != null, "het wolkje zegt dat er nog geen gasten zijn")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en het spel sluit zichzelf")
	_af()

## The resting table stands while nobody plays; the entry hangs ON it; a turn
## takes it away and puts its own table there; after the turn it is back.
func test_de_rustende_tafel() -> void:
	_op()
	_wereld(3, 3)
	Games.hersteek()
	var rust := World.decor_plek(RUST, KAMER)
	waar(not rust.is_empty(), "de pluktafel staat in de kas als er niet gespeeld wordt")
	gelijk(float(rust.get("x", 0)), float(Spel.TAFEL_X), "op de plek van de tafel")
	waar(Games.start(SPEL), "het spel start")
	waar(World.decor_plek(RUST, KAMER).is_empty(), "het rustspul gaat weg")
	waar(not _tafel().is_empty(), "de eigen tafel staat er")
	Games.stop()
	waar(_tafel().is_empty(), "na het spel is de eigen tafel weg")
	waar(not World.decor_plek(RUST, KAMER).is_empty(), "en staat de rustende tafel er weer")
	# the floor under it is kept free: no wander place, no bought plant
	var r := Rooms.get_kamer(KAMER)
	for p in r.plekken:
		waar(not (p[0] >= 16 and p[0] <= 44 and p[1] >= 19 and p[1] <= 57),
			"geen loopplek op de pluktafel (%s)" % str(p))
	waar(not Rooms.vrij_vak(KAMER, float(Spel.TAFEL_X), float(Spel.TAFEL_Z)),
		"er kan geen meubel op de pluktafel")
	_af()

# ------------------------------------------------------- op vier schermen

## The real shell on the four ticket screens, every step of a turn: every
## button of the game is a real tap target inside the frame, covers nothing,
## found a real place (never `krap`), and the pick button hangs AT its thing
## (owner, 2026-09-23: labels floating where they don't belong).  A miss shows
## no help on any screen (owner, 2026-09-24).
func test_de_knoppen_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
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
		_wereld(4, 4)
		Hotel.start()
		for _f in 4:
			await boom.process_frame
		waar(Games.start(SPEL), "%s: het spel start" % str(maat))
		for _f in 4:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		var o := Beurt.opzet(4, 4, 2)
		_keur(kader.size, "%s tel" % str(maat))
		# Both questions dock in the maths bar (not on the landscape phone: a
		# third of its 289 high frame is lower than any card with a sum line).
		var dok: bool = maat.y >= 400
		if dok:
			gelijk(Ui.balk_kaart(), KAART, "%s: de telvraag staat in de rekenbalk" % str(maat))
		_kies(_fout_getal(int(o["T"])))
		for _f in 3:
			await boom.process_frame
		_keur(kader.size, "%s misser" % str(maat))
		gelijk(_kaart_tekst("Kolom/Hulp"), "", "%s: geen hulpregel op de kaart" % str(maat))
		waar(Hits.spot("og_hulp") == null and Hits.spot("og_spook") == null,
			"%s: geen hulpwolkje en geen spookgetal" % str(maat))
		waar(mis_wolk(KAART), "%s: alleen 🔄 Nog een keer" % str(maat))
		await _wacht_mispauze()
		_kies(int(o["T"]))
		await _wacht_kaart()
		if dok:
			gelijk(Ui.balk_kaart(), KAART, "%s: de bijvraag staat in de rekenbalk" % str(maat))
		_kies(int(o["nodig"]))
		await _wacht_kaart()
		for _f in 3:
			await boom.process_frame
		# wave 2: the guest picks by himself; only the card stands (no button)
		_keur(kader.size, "%s pluk" % str(maat), 1)
		waar(Hits.spot(PLUK) == null, "%s: geen plukknop" % str(maat))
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

## Groep 5 on the phone: the question to a hundred docks in the maths bar too
## ("Hoeveel nog tot 100 aardbeien?" was one line too wide for it, and the card
## floated over the room while the first one stood in the bar).
func test_groep_5_op_de_telefoon() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = Vector2i(360, 740)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(vp)
	var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	vp.add_child(shell)
	for _f in 4:
		await boom.process_frame
	_wereld(8, 5)
	Hotel.start()
	for _f in 4:
		await boom.process_frame
	waar(Games.start(SPEL), "het spel start")
	for _f in 4:
		await boom.process_frame
	var o := Beurt.opzet(8, 5, 2)
	gelijk(Ui.balk_kaart(), KAART, "de telvraag staat in de rekenbalk")
	_kies(int(o["T"]))
	await _wacht_kaart()
	gelijk(_kaart_tekst("Kolom/Regel"), "🍓 " + Beurt.T_TOT % int(o["D"]), "de vraag voorbij 100")
	gelijk(Ui.balk_kaart(), KAART, "en die staat ook in de rekenbalk")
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

## Every spot of the game: inside the frame, never `krap`, a tap target, and
## no button on an object (a card and a number may lie over the world).
func _keur(kader: Vector2, wat: String, min_eigen := 2) -> void:
	var dbg := Hits.debug()
	var vakken: Array[Rect2] = []
	for id in dbg.keys():
		var v: Rect2 = dbg[id]["vlak"]
		if v.size.x > 0.0 and v.size.y > 0.0:
			vakken.append(v)
	var eigen := 0
	for id in dbg.keys():
		var spot := Hits.spot(id)
		if spot == null or spot.door != SPEL:
			continue
		eigen += 1
		var d: Dictionary = dbg[id]
		var r: Rect2 = d["rect"]
		# The one exception: `Ui`'s own miss bubble (S5, "🔄 Nog een keer", 1.2 s)
		# on the landscape phone.  There the maths bar lets go (B3), and the
		# floating card, its strip and that bubble share the
		# five bands of a 289 unit frame; the bubble touches the end of the strip
		# for the length of the pause.  Every element of the game itself still
		# finds a real place there.
		var s5_laag := str(id).begins_with(Ui.MIS_WOLK) and kader.y < 300.0
		waar(not bool(d["krap"]) or s5_laag, "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s)" % [wat, id, str(r)])
		if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
			continue
		# a button that belongs to a BIG thing may stand on it (`op: aan`,
		# world.md §5.4 — the pick button on the planter); anything else
		# covers nothing of its own thing
		waar(Hits.dekking(id) <= 0.0 or str(d["op"]) == "aan",
			"%s: %s dekt zijn voorwerp niet (%s, %.1f %%)" % [wat, id, str(d["op"]), Hits.dekking(id)])
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
		for v in vakken:
			if v == d["vlak"]:
				continue
			var snij := r.intersection(v)
			waar(maxf(0.0, snij.size.x) * maxf(0.0, snij.size.y) <= 0.15 * v.get_area() + 0.5,
				"%s: %s dekt geen ander voorwerp af" % [wat, id])
	waar(eigen >= min_eigen, "%s: het spel staat op het scherm (%d)" % [wat, eigen])

## A button that belongs to a thing touches that thing (on a phone at most one
## band away, like test_hits holds every room to).
func _bij_zijn_ding(id: String, wat: String) -> void:
	var dbg := Hits.debug()
	waar(dbg.has(id), "%s staat er" % wat)
	if not dbg.has(id):
		return
	var r: Rect2 = dbg[id]["rect"]
	var vlak: Rect2 = dbg[id]["vlak"]
	waar(vlak.size.x > 0.0, "%s kent zijn ding" % wat)
	var gat_x := maxf(0.0, maxf(vlak.position.x - r.end.x, r.position.x - vlak.end.x))
	var gat_y := maxf(0.0, maxf(vlak.position.y - r.end.y, r.position.y - vlak.end.y))
	var kader := World.kader_rect().size
	var mag := Hits.GAT + 1.0 if minf(kader.x, kader.y) >= 400.0 else float(Hits.RIJ) + Hits.GAT
	waar(gat_x <= mag and gat_y <= mag, "%s hangt bij zijn ding (gat %.0f, %.0f)" % [wat, gat_x, gat_y])

# ------------------------------------------------ rekenen eerst (wave 2, R1/R2)

## R1: inside one turn (the entry tap not counted) the maths taps outnumber
## the rest by at least one, for groep 3, 4 and 5 with a small and a large
## hotel.  Every tap this test makes is labelled: both strips are maths; the
## picking is the guest's own, so there is nothing else to tap.  (Before wave 2
## the picking was 1 … 50 taps on the planter: 2 maths against up to 10 play.)
var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller[soort]) + 1

func test_rekenaandeel() -> void:
	for geval in [[1, 3], [8, 3], [4, 4], [8, 4], [7, 5], [8, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, 2, band - 1)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "band %d, N %d: het spel start" % [band, n])
		var o := Beurt.opzet(n, band, 2)
		await _wacht(1.2)
		_kies(_fout_getal(int(o["T"])))
		_tel("reken")
		await _wacht_mispauze()
		_kies(int(o["T"]))
		_tel("reken")
		await _wacht_kaart()
		_kies(int(o["nodig"]))
		_tel("reken")
		await _wacht_kaart()
		# whatever is tappable now would be play; the turn must end without it
		waar(Hits.spot(PLUK) == null, "band %d, N %d: niets meer te tikken" % [band, n])
		await _wacht_tot_af()
		gelijk(_stand().get("stap", ""), "af", "band %d, N %d: alle bakjes vol" % [band, n])
		var reken := int(_teller["reken"])
		var spel_tik := int(_teller["spel"])
		waar(reken >= spel_tik + 1, "band %d, N %d: rekenen %d ≥ spel %d + 1" % [band, n, reken, spel_tik])
		_va_eind("oogst band %d, N %d" % [band, n], _teller, va_b)
		_af()

## R2 (the giveaway): after the second answer nothing on the card tells a
## number the child still has to work out, and the punnets fill without a
## single tap — so no tap is play.  (Before wave 2 the card said "Pluk er nog
## 6" and the child tapped the planter six times.)
func test_het_plukken_verklapt_niets() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var o := Beurt.opzet(4, 4, 2)
	await _wacht(1.2)
	_kies(int(o["T"]))
	await _wacht_kaart()
	_kies(int(o["nodig"]))
	await _wacht_kaart()
	var regel := _kaart_tekst("Kolom/Regel")
	waar(not regel.contains(str(int(o["nodig"]))), "de zin noemt geen getal (%s)" % regel)
	waar(Hits.spot(PLUK) == null, "er is geen plukknop om te tikken")
	await _wacht_tot_af()
	gelijk(_stand().get("stap", ""), "af", "de bakjes worden vanzelf vol")
	gelijk(int(_stand().get("geplukt", 0)), int(o["nodig"]), "precies het antwoord")
	_af()

## R2: a question that was missed comes back unchanged after an exit — on the
## next day, with another hotel size, after an animal switch.  (Before wave 2
## each of those started a new table with new numbers.)
func test_een_gemiste_vraag_blijft_na_een_nieuwe_dag() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var o := Beurt.opzet(4, 4, 2)
	await _wacht(1.2)
	_kies(int(o["T"]))
	await _wacht_kaart()
	_kies(_fout_getal(int(o["nodig"])))
	gelijk(int(_stand().get("pog", 0)), 1, "een misser staat open")
	var som := _kaart_tekst("Kolom/Rij/Som")
	Games.stop()
	State.s["dag"] = 3
	World.zet_dag(3)
	waar(Games.start(SPEL), "de volgende dag")
	gelijk(_stand().get("stap", ""), "bij", "nog steeds de tweede vraag")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), som, "dezelfde som")
	Games.stop()
	(State.s["gasten"] as Array).pop_back()   # a guest went home: N = 3, groep 3
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "een kleiner hotel")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), som, "nog steeds dezelfde som")
	var gast := str(_stand().get("gast", ""))
	waar(Games.wissel_speler(), "een ander dier")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), som, "ook dan dezelfde som")
	waar(str(_stand().get("gast", "")) != gast, "met het andere dier")
	await _wacht(1.2)
	_kies(int(o["nodig"]))
	await _wacht_kaart()
	gelijk(_stand().get("stap", ""), "pluk", "pas het goede antwoord gaat verder")
	_af()

# ------------------------------------------- VA: de echte Rekenwacht (R1)

## VA (2026-10-09): next to the in-test counter, the REAL classifier.  Every
## turn starts from a fresh Rekenwacht with half a budget (so a right answer
## has room to pay back); after the turn `Reken.beurt()` must hold R1 by
## itself, agree with the counter tap for tap, and show that a right answer
## paid back (`Reken.goed` fired and the budget rose over the turn).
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
	print("[VA] %s: reken=%d spel=%d goed=%d budget=%d->%d" % [wat, r, s, int(b["goed"]),
		budget_voor, Reken.budget()])
	waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
	gelijk(r, int(teller["reken"]), "%s: Reken.beurt().reken = de teller" % wat)
	gelijk(s, int(teller["spel"]), "%s: Reken.beurt().spel = de teller" % wat)
	waar(int(b["goed"]) >= 1, "%s: Reken.goed() vuurde" % wat)
	waar(Reken.budget() > budget_voor, "%s: het budget steeg (%d -> %d)" % [wat, budget_voor,
		Reken.budget()])

# ------------------------------- groep 5 voorbij de honderd (2026-12-11)

## Concrete tables of rule 2 (audit golf 3 #9: band 5 was always "tot 100").
func test_groep_5_voorbeelden() -> void:
	var gezien := {}
	for dag in range(1, 31):
		for n in [2, 5, 8]:
			var o := Beurt.opzet(n, 5, dag)
			gezien["%d -> %d" % [int(o["T"]), int(o["D"])]] = int(o["nodig"])
	print("[oogst] groep 5 voorbeelden: ", gezien)
	var tientallen := 0
	var twee := 0
	for k in gezien.keys():
		var d := int(str(k).split(" -> ")[1])
		if d >= 200:
			tientallen += 1
		else:
			twee += 1
	waar(tientallen >= 10, "aanvullen tot 200 / 500 / 1000 komt voor (%d)" % tientallen)
	waar(twee >= 10, "aanvullen via 100 komt voor (%d)" % twee)
	var o6 := Beurt.opzet(5, 5, 2)
	gelijk(Beurt.som_bij(o6), "%d + __ = %d" % [int(o6["T"]), int(o6["D"])], "de som met het gat")

## N = 2, 5, 8 over 30 days: the level (never easier than band 4), variety,
## exactly one right answer on both strips, and the slips share the last digit.
func test_groep_5_niveau_en_slips() -> void:
	for n in [2, 5, 8]:
		var paren := {}
		for dag in range(1, 31):
			var o := Beurt.opzet(n, 5, dag)
			var t := int(o["T"])
			var d := int(o["D"])
			var nodig := int(o["nodig"])
			paren["%d/%d" % [t, nodig]] = true
			gelijk(t + nodig, d, "N %d dag %d: T + nodig = doel" % [n, dag])
			waar(t <= 1000 and d <= 1000, "nooit boven 1000 (%d -> %d)" % [t, d])
			waar(nodig >= 21, "groep 5 niet makkelijker dan groep 4 (%d -> %d = %d)" % [t, d, nodig])
			waar(int(t / 100.0) < int(d / 100.0), "over de honderd heen (%d -> %d)" % [t, d])
			if Beurt.tientallen(o):
				waar(d in [200, 500, 1000], "tientallen: tot 200, 500 of 1000 (%d)" % d)
				gelijk(t % 10, 0, "tientallen: hele bakjes (%d)" % t)
				waar(nodig >= 100, "tientallen: minstens honderd te gaan (%d)" % nodig)
			else:
				waar(t >= 51 and t <= 89 and d >= 110 and d <= 150 and d % 10 == 0,
					"twee stappen: %d -> %d" % [t, d])
			var m := Beurt.max_getal(o)
			gelijk(m, 1000, "de strook mag tot 1000")
			for vraag in [[t, Beurt.liever_tel(o)], [nodig, Beurt.liever_bij(o)]]:
				var goed := int(vraag[0])
				var vier := Afleiders.vier(goed, dag, {"max": m, "liever": vraag[1], "spreid": true,
					"min": 1})
				gelijk(vier.size(), 4, "vier keuzes (%s)" % str(vier))
				gelijk(vier.count(goed), 1, "precies één goed antwoord (%d in %s)" % [goed, str(vier)])
				var uniek := {}
				for v in vier:
					uniek[int(v)] = true
					waar(int(v) >= 0 and int(v) <= m, "binnen 0 … %d (%d)" % [m, int(v)])
				gelijk(uniek.size(), 4, "vier verschillende keuzes (%s)" % str(vier))
				var zelfde := 0
				for v in vier:
					if int(v) != goed and int(v) % 10 == goed % 10:
						zelfde += 1
				waar(goed < 20 or zelfde >= 2,
					"%d: twee foute keuzes eindigen op hetzelfde cijfer (%s)" % [goed, str(vier)])
			gelijk(str(Beurt.opzet(n, 5, dag)), str(o), "dezelfde dag, dezelfde tafel")
		waar(paren.size() >= 18, "N %d: genoeg variatie over 30 dagen (%d)" % [n, paren.size()])

## Rule 2 picking: the open punnet berry by berry, then punnets, a full table
## becomes a crate, and from a full table a crate per step while a hundred is
## still to go.  The table plus the crates always hold T + geplukt.
func test_groep_5_plukt_kisten() -> void:
	for n in [2, 5, 8]:
		for dag in range(1, 11):
			var o := Beurt.opzet(n, 5, dag)
			var geplukt := 0
			var stappen := 0
			while Beurt.pluk_stap(o, geplukt) > 0 and stappen < 200:
				var stap := Beurt.pluk_stap(o, geplukt)
				waar(stap in [1, 10, 100], "een aardbei, een bakje of een kist (%d)" % stap)
				geplukt += stap
				stappen += 1
				var b := Beurt.bakjes(o, geplukt)
				gelijk(b.size(), 10, "tien plekken")
				gelijk(_berries(b) + 100 * Beurt.kisten(o, geplukt), int(o["T"]) + geplukt,
					"N %d dag %d: tafel + kisten = T + geplukt" % [n, dag])
			gelijk(geplukt, int(o["nodig"]), "precies het antwoord geplukt")
			waar(stappen <= 25, "het plukken duurt niet te lang (%d stappen)" % stappen)
			gelijk(Beurt.kisten(o, 0), int(o["kist"]), "de kisten van het begin")
	var b370 := {"band": 5, "vol": 7, "los": 0, "T": 370, "doel": 50, "nodig": 130,
		"kist": 3, "D": 500}
	gelijk(Beurt.bakjes(b370, 0), [10, 10, 10, 10, 10, 10, 10, 0, 0, 0], "370: zeven volle, drie lege")
	gelijk(Beurt.kisten(b370, 30), 3, "400: de volle tafel staat er nog")
	gelijk(Beurt.pluk_stap(b370, 30), 100, "dan een hele kist per stap")
	gelijk(Beurt.kisten(b370, 130), 4, "500: vier kisten en een volle tafel")
	waar(Modellen.tafel({"b": Beurt.bakjes(b370, 0), "k": 3}).size()
		> Modellen.tafel({"b": Beurt.bakjes(b370, 0)}).size(), "de kisten staan in het model")

## R2: a band-5 question saved BEFORE rule 2 (no `regel` in the stand) with a
## miss open comes back unchanged — tot 100, the same sum — and only a new
## turn gets the new rule.
func test_oude_beurt_in_groep_5_blijft() -> void:
	_op()
	_wereld(8, 5)
	waar(Games.start(SPEL), "het spel start")
	await _wacht(1.2)
	Games.stop()
	var st: Dictionary = State.spel_data(SPEL)["stand"]
	st.erase("regel")
	st["stap"] = "bij"
	st["pog"] = 1
	st["missers"] = 1
	var oud := Beurt.opzet(8, 5, 2, 1)
	State.s["dag"] = 3                     # a new day: the open miss still holds
	World.zet_dag(3)
	waar(Games.start(SPEL), "de oude beurt")
	await _wacht(1.2)
	gelijk(int(_stand().get("regel", 0)), 1, "de oude beurt blijft regel 1")
	gelijk(_kaart_tekst("Kolom/Rij/Som"), "%d + __ = 100" % int(oud["T"]), "dezelfde oude som")
	# the same four in the same order as on the day it was missed (R2): its own
	# day seeds the strip, rule 1 has no `spreid`, the old slips
	gelijk(_strook(), Afleiders.vier(int(oud["nodig"]), Spel.strook_zaad({"dag": 2}),
		{"max": 100, "liever": Beurt.liever_bij(oud)}), "het oude antwoord met zijn oude strook")
	_kies(int(oud["nodig"]))
	await _wacht_kaart()
	gelijk(_stand().get("stap", ""), "pluk", "het oude antwoord gaat verder")
	await _wacht_tot_af()
	gelijk(_stand().get("stap", ""), "af", "en de oude beurt eindigt op 100")
	gelijk(_kaart_tekst("Kolom/Rij/Vak"), "100", "honderd aardbeien")
	Games.stop()
	waar(Games.start(SPEL), "een nieuwe beurt")
	gelijk(int(_stand().get("regel", 0)), Beurt.REGEL, "een nieuwe beurt volgt regel 2")
	_af()

# ------------------------- raden zonder rekenen (fixronde 2026-12-13, verify golf 3)

## Verify golf 3: in a crate turn the answer of question 2 was always the 2nd
## button (45 of 45), in a two-step turn the middle of three numbers 10 apart.
## Rule 2 now (`Beurt.spreid`, groep 4 and 5): the place comes from the card's
## seed, the slips lie on both sides — over N 1..8 × day 1..60, per band, kind
## and question, every place 10 … 45 % and no rule (`tests/raad.gd`) taps the
## answer in more than 35 % of the strips, built as the card builds them.  And
## the goal 200 is real: 200, 500 and 1000 each in at least one crate turn in
## five.
func test_regel_2_raad_niet_op_de_strook() -> void:
	var doelen := {}
	var kisten := 0
	for band in [4, 5]:
		var per := {}
		for n in range(1, 9):
			for dag in range(1, 61):
				var o := Beurt.opzet(n, band, dag)
				waar(Beurt.spreid(o), "groep %d N %d dag %d: regel 2 is gespreid" % [band, n, dag])
				var soort := "tot een tiental"
				if Beurt.tientallen(o):
					soort = "tientallen"
					kisten += 1
					doelen[int(o["D"])] = int(doelen.get(int(o["D"]), 0)) + 1
				elif Beurt.ver(o):
					soort = "via 100"
				var zaad := Spel.strook_zaad({"dag": dag})
				for vraag in [["tel", int(o["T"]), Beurt.liever_tel(o)],
						["bij", int(o["nodig"]), Beurt.liever_bij(o)]]:
					var sleutel := "%s %s" % [soort, vraag[0]]
					if not per.has(sleutel):
						per[sleutel] = []
					(per[sleutel] as Array).append([Afleiders.vier(int(vraag[1]), zaad, {"min": 1,
						"max": Beurt.max_getal(o), "liever": vraag[2], "spreid": true}), int(vraag[1])])
		for k in per:
			Raad.keur(self, "groep %d %s" % [band, k], per[k])
	print("[oogst] doelen van de kisten-beurten: ", doelen)
	for d in [200, 500, 1000]:
		waar(int(doelen.get(d, 0)) * 5 >= kisten, "tot %d komt voor (%s)" % [d, str(doelen)])

## A second turn on one day is another table (fixronde 2026-12-13: it was the
## very same table, the same two sums): `nr` counts the finished turns of the
## day, and turn 0 is the table it always was.
func test_een_tweede_beurt_op_een_dag() -> void:
	var anders := 0
	var tel := 0
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 31):
				var o0 := Beurt.opzet(n, band, dag)
				gelijk(str(Beurt.opzet(n, band, dag, Beurt.REGEL, 0)), str(o0), "nr 0 is de tafel van altijd")
				var o1 := Beurt.opzet(n, band, dag, Beurt.REGEL, 1)
				tel += 1
				if int(o1["T"]) != int(o0["T"]) or int(o1["D"]) != int(o0["D"]):
					anders += 1
	waar(anders * 10 >= tel * 8, "de tweede beurt is meestal een andere tafel (%d van %d)" % [anders, tel])
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	gelijk(int(_stand().get("nr", -1)), 0, "de eerste beurt van de dag")
	Games.stop()
	State.spel_data(SPEL)["stand"]["stap"] = "af"
	waar(Games.start(SPEL), "nog een beurt")
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt van de dag")
	gelijk(str(_spel().opzet()), str(Beurt.opzet(4, 4, 2, Beurt.REGEL, 1)), "met de tafel van beurt 2")
	_af()

# ------------------------------------------------------- de staande telefoon

## An upright phone (2026-12-22): the camera stands closer, the table is the big
## one, every punnet is in sight and the guest stands in front of none of them.
func test_staande_telefoon() -> void:
	for band in [4, 5]:
		for maat in Telefoonproef.SCHERMEN:
			await Telefoonproef.speel(self, SPEL, maat, func() -> void: _wereld(8 if band == 5 else 4, band), func(wat: String) -> void:
				var w := "%s groep %d" % [wat, band]
				var tafel := _tafel()
				waar(bool(tafel["params"].get("groot", false)), "%s: de grote tafel" % w)
				var p := Vector2(float(tafel["x"]), float(tafel["z"]))
				var a := World.mik_punt(p.x, p.y, 0.0)
				var b := World.mik_punt(p.x + float(Modellen.GROOT["b"]), p.y, 0.0)
				waar(a.distance_to(b) >= 9.0, "%s: een aardbei is te tellen (%.1f px)" % [w, a.distance_to(b)])
				var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
				waar(Ui.kamer_deel().encloses(dier), "%s: de plukker is heel in beeld (%s)" % [w, str(dier)])
				for i in 10:
					var m := p + Vector2(Modellen.plek(i, true))
					for hoek in [Vector2(-8, -4), Vector2(8, -4), Vector2(-8, 4), Vector2(8, 4)]:
						var punt := World.mik_punt(m.x + hoek.x, m.y + hoek.y, float(Modellen.TOP + 2))
						waar(Ui.kamer_deel().has_point(punt), "%s: bakje %d is in beeld (%s)" % [w, i, str(punt)])
						waar(not dier.has_point(punt), "%s: de plukker staat niet voor bakje %d" % [w, i]))

## ... nor in front of a crate of a hundred (groep 5): every crate that stands
## there is counted, so every crate is in sight.
func test_staande_telefoon_kisten() -> void:
	var gezien := 0
	for dag in range(2, 12):
		var o := Beurt.opzet(8, 5, dag, Beurt.REGEL, 0)
		if Beurt.kisten(o, 0) < 1 or gezien >= 3:
			continue
		gezien += 1
		await Telefoonproef.speel(self, SPEL, Vector2i(360, 660), func() -> void: _wereld(8, 5, dag), func(wat: String) -> void:
			var tafel := _tafel()
			var kisten := int(tafel["params"]["k"])
			gelijk(kisten, Beurt.kisten(o, 0), "%s dag %d: de kisten van vandaag" % [wat, dag])
			var gast := str(_stand().get("gast", ""))
			var dier := World.vlak_van_dier(gast)
			var plaat := Telefoonproef.vak(Ui.PLAAT + gast)
			for k in kisten:
				var kp := Modellen.kist_plek(k, true)
				for h in [Vector3(0, 3, 0), Vector3(10, 3, 0), Vector3(0, 3, 9), Vector3(10, 3, 9), Vector3(10, 0, 9)]:
					var punt := World.mik_punt(float(tafel["x"]) + kp.x + h.x, float(tafel["z"]) + kp.z + h.z, kp.y + h.y)
					waar(Ui.kamer_deel().has_point(punt), "%s dag %d: kist %d is in beeld (%s)" % [wat, dag, k, str(punt)])
					waar(not dier.has_point(punt) and not plaat.has_point(punt),
						"%s dag %d: niemand staat voor kist %d" % [wat, dag, k]))
	waar(gezien >= 2, "er zijn dagen met kisten (%d)" % gezien)

## The big table is the same table: ten places, and as many berries.
func test_de_grote_tafel() -> void:
	var tel := func(v: Array) -> int:
		var n := 0
		for x in v:
			n += 1 if x["k"] == Modellen.KROON else 0
		return n
	for n in [1, 4, 10]:
		gelijk(int(tel.call(Modellen.tafel({"b": [n], "groot": true}))), 2 * n, "%d kroontjes" % n)
		gelijk(int(tel.call(Modellen.tafel({"b": [n]}))), n, "%d kroontjes op de gewone tafel" % n)
	for i in 10:
		var p := Modellen.plek(i, true)
		var g: Dictionary = Modellen.GROOT
		waar(p.x - 8 >= int(g["x"]) and p.x + 8 < int(g["x"]) + int(g["br"]) and p.y - 4 >= int(g["z"])
			and p.y + 3 < int(g["z"]) + int(g["dp"]), "bakje %d staat op het blad" % i)
