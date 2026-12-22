extends Proef
## machine — De gekke wasmachine in de wasserij, headless.
##
## Phase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days: the rule, the two examples, the question, the three
## classic slips, the four choices, the sentences and the new choices after a
## nap.

const Beurt := preload("res://games/machine/beurt.gd")
const Spel := preload("res://games/machine/spel.gd")

const SPEL := "machine"
const KAMER := "wasserij"
const KAART := "ma_som"
const STROOK := "ma_som_keuzes"
const GLAS := "ma_bord"
const LEEG := "ma_leeg"

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

const DAGEN := 60

## Every turn of one band: N 1..8, day 1..60, the first two turns of a day.
func _alle(band: int) -> Array:
	var uit: Array = []
	for n in range(1, 9):
		for dag in range(1, DAGEN + 1):
			for nr in 2:
				uit.append(Beurt.maak(n, band, dag, nr))
	return uit

## The checks every turn of every band must pass.
func _keur_beurt(b: Dictionary, wat: String) -> void:
	var goed := int(b["goed"])
	var keuzes: Array = b["keuzes"]
	var plafond := int(Beurt.PLAFOND[int(b["band"])])
	gelijk(keuzes.size(), 4, wat + ": vier keuzes")
	gelijk(keuzes.count(goed), 1, wat + ": precies één goed antwoord")
	var anders := {}
	for v in keuzes:
		anders[int(v)] = true
		waar(int(v) >= 1 and int(v) <= plafond, wat + ": keuze %d tussen 1 en %d" % [int(v), plafond])
	gelijk(anders.size(), 4, wat + ": vier verschillende getallen")
	var liever: Array = b["liever"]
	gelijk(liever.size(), 3, wat + ": drie vergissingen")
	waar(not liever.has(goed), wat + ": een vergissing is nooit het antwoord")
	# the examples follow the rule, and they are not the question itself
	var vb: Array = b["voorbeelden"]
	gelijk(vb.size(), 2, wat + ": twee voorbeelden")
	for p in vb:
		gelijk(int(p[1]), Beurt.toepas(b, int(p[0])), wat + ": voorbeeld volgt de regel")
		waar(int(p[1]) >= 1, wat + ": een voorbeeld geeft minstens 1")
		waar(int(p[0]) != int(b["in"]), wat + ": een voorbeeld is niet de vraag")
	waar(int(vb[0][0]) < int(vb[1][0]), wat + ": voorbeelden klein naar groot")
	gelijk(int(b["uit"]), Beurt.toepas(b, int(b["in"])), wat + ": de uitkomst volgt de regel")
	waar(goed >= 1 and goed <= plafond, wat + ": antwoord %d tussen 1 en %d" % [goed, plafond])
	waar(Beurt.keur(b, goed), wat + ": keur neemt het antwoord")
	for v in liever:
		waar(not Beurt.keur(b, int(v)), wat + ": keur weigert %d" % int(v))
	var zin := Beurt.zin(b)
	waar(zin.begins_with(Beurt.ICOON + " "), wat + ": pictogram eerst")
	waar(Ui.keur_regel("machine_test", zin), wat + ": kaartzin <= 8 woorden en 40 tekens: " + zin)
	gelijk(Ui.mist_tekens(zin), [], wat + ": elk teken in de fonts: " + zin)
	gelijk(Ui.mist_tekens(Beurt.regel_bord(b)), [], wat + ": het bord past in de fonts")

## Every rule of the families the child knows that fits both examples.
func _passende_regels(vb: Array, band: int) -> Array:
	var uit: Array = []
	var x1 := int(vb[0][0])
	var y1 := int(vb[0][1])
	var x2 := int(vb[1][0])
	var y2 := int(vb[1][1])
	for m in range(1, 11):
		if m * x1 == y1 and m * x2 == y2:
			uit.append("× %d" % m)
	for d in range(0, 100):
		if x1 + d == y1 and x2 + d == y2:
			uit.append("+ %d" % d)
		if d > 0 and x1 - d == y1 and x2 - d == y2:
			uit.append("− %d" % d)
	if band >= 5:
		for m in range(2, 11):
			for s in range(1, 10):
				if m * x1 + s == y1 and m * x2 + s == y2:
					uit.append("× %d + %d" % [m, s])
	return uit

## The named slips of a spec example: every one is a candidate on its own side,
## and the three chosen ones take the first slip of each side they use.
func _keur_slips(b: Dictionary, slips: Array, wat: String) -> void:
	var goed := int(b["goed"])
	var kand: Array = Beurt.vergissingen(b)
	for v in slips:
		waar(kand.has(int(v)), wat + ": %d is een vergissing" % int(v))
	var af := Beurt.afleiders(b)
	gelijk(af.size(), 3, wat + ": drie")
	for v in af:
		waar(not af.has(2 * goed - int(v)), wat + ": het antwoord ligt niet midden tussen twee")
	# the first chosen slip on a side is the first named slip on that side
	for kant in [true, false]:
		var gekozen := af.filter(func(x): return (int(x) < goed) == kant)
		var genoemd := slips.filter(func(x): return (int(x) < goed) == kant)
		if gekozen.size() > 0 and genoemd.size() > 0:
			waar(kand.has(int(gekozen[0])), wat + ": aan elke kant eerst een vergissing")

# ------------------------------------------------------------------ de getallen van de spec

func test_de_voorbeelden_uit_de_spec() -> void:
	# groep 4, keer: 3 → 21, 5 → 35, 8 gaat erin → 56
	var keer := {"band": 4, "soort": "keer", "k": 7, "r": 0, "in": 8, "uit": 56, "goed": 56,
		"voorbeelden": [[3, 21], [5, 35]]}
	gelijk(Beurt.toepas(keer, 8), 56, "8 × 7")
	gelijk(Beurt.regel_bord(keer), "× 7", "het bord")
	# opgeteld i.p.v. keer (15), een rij te veel (63) of te weinig (49)
	_keur_slips(keer, [15, 63, 49], "de vergissingen bij × 7")
	# groep 4, plus over het tiental: 47 + 17 = 64; het tiental vergeten = 54
	var plus := {"band": 4, "soort": "plus", "k": 17, "in": 47, "uit": 64, "goed": 64,
		"voorbeelden": [[4, 21], [15, 32]]}
	gelijk(Beurt.toepas(plus, 47), 64, "47 + 17")
	_keur_slips(plus, [54, 30, 65], "tiental vergeten, verkeerd om, één te veel")
	# groep 4, min met lenen: 52 − 13 = 39; niet geleend = 49; kleinste van grootste = 41
	var min_ := {"band": 4, "soort": "min", "k": 13, "in": 52, "uit": 39, "goed": 39,
		"voorbeelden": [[25, 12], [38, 25]]}
	gelijk(Beurt.toepas(min_, 52), 39, "52 − 13")
	gelijk(Beurt.cijfer_fout(43, 17), 34, "43 − 17 per cijfer de kleinste van de grootste")
	_keur_slips(min_, [49, 41, 65], "niet geleend, per cijfer, verkeerd om")
	gelijk(Beurt.regel_bord(min_), "− 13", "het bord bij min")
	# groep 5, twee stappen: × 7 + 3; 6 gaat erin → 45; +3 vergeten = 42
	var twee := {"band": 5, "soort": "twee", "k": 7, "r": 3, "in": 6, "uit": 45, "goed": 45,
		"voorbeelden": [[2, 17], [4, 31]]}
	gelijk(Beurt.toepas(twee, 6), 45, "6 × 7 + 3")
	gelijk(Beurt.regel_bord(twee), "× 7 + 3", "het bord bij twee stappen")
	_keur_slips(twee, [42, 52, 38], "+3 vergeten, een rij te veel, te weinig")
	# groep 5, terug: 56 kwam eruit bij × 7 → 8 ging erin
	var terug := {"band": 5, "soort": "terug", "k": 7, "in": 8, "uit": 56, "goed": 8,
		"voorbeelden": [[3, 21], [5, 35]]}
	_keur_slips(terug, [9, 7, 38], "buren in de tafel, opgeteld gelezen")
	gelijk(Beurt.regel_bord(terug), "× 7", "het bord bij terug")

# ------------------------------------------------------------------ per groep

func test_groep4_elke_gast_en_dag() -> void:
	var soorten := {}
	for b in _alle(4):
		var wat := "g4 N%d dag%d nr%d %s" % [int(b["n"]), int(b["dag"]), int(b["nr"]), str(b["soort"])]
		gelijk(int(b["band"]), 4, wat + ": groep 4")
		_keur_beurt(b, wat)
		soorten[str(b["soort"])] = true
		var k := int(b["k"])
		var c := int(b["in"])
		gelijk(str(b["vraag"]), "uit", wat + ": vraagt wat eruit komt")
		match str(b["soort"]):
			"keer":
				waar(k >= 2 and k <= 10, wat + ": alle tafels 2 … 10")
				waar(c >= 2 and c <= 10, wat + ": er gaat 2 … 10 in")
				waar(int(b["goed"]) <= 100, wat + ": tafel ≤ 10 × 10")
			"plus":
				waar(k >= 6 and k <= 19 and k != 10, wat + ": + 6 … 19")
				waar(c % 10 + k % 10 >= 10, wat + ": over het tiental")
				waar(int(b["goed"]) <= 100, wat + ": ≤ 100")
			"min":
				waar(k >= 6 and k <= 19 and k != 10, wat + ": − 6 … 19")
				waar(c % 10 < k % 10, wat + ": met lenen")
				waar(int(b["goed"]) >= 1, wat + ": niet onder 1")
			_:
				fout(wat + ": onbekende soort")
	gelijk(soorten.size(), 3, "groep 4: keer, plus en min komen alle drie voor")

func test_groep5_elke_gast_en_dag() -> void:
	var soorten := {}
	for b in _alle(5):
		var wat := "g5 N%d dag%d nr%d %s" % [int(b["n"]), int(b["dag"]), int(b["nr"]), str(b["soort"])]
		gelijk(int(b["band"]), 5, wat + ": groep 5")
		_keur_beurt(b, wat)
		soorten[str(b["soort"])] = true
		var k := int(b["k"])
		var c := int(b["in"])
		waar(c >= 2 and c <= 10, wat + ": er gaat 2 … 10 in")
		match str(b["soort"]):
			"twee":
				waar(k >= 2 and k <= 9 and int(b["r"]) >= 1 and int(b["r"]) <= 9, wat + ": × k + r")
				gelijk(int(b["goed"]), k * c + int(b["r"]), wat + ": twee stappen")
				gelijk(str(b["vraag"]), "uit", wat + ": vraagt wat eruit komt")
			"terug":
				waar(k >= 3 and k <= 9, wat + ": × 3 … 9")
				gelijk(int(b["goed"]), c, wat + ": wat ging erin")
				gelijk(int(b["uit"]), k * c, wat + ": wat kwam eruit")
				gelijk(str(b["vraag"]), "in", wat + ": vraagt wat erin ging")
				waar(str(b["regel"]).contains(str(int(b["uit"]))), wat + ": de uitkomst staat in de zin")
			_:
				fout(wat + ": onbekende soort")
	gelijk(soorten.size(), 2, "groep 5: twee stappen en terug komen allebei voor")

func test_groep3_als_vloer() -> void:
	groep3()
	for b in _alle(3):
		var wat := "g3 N%d dag%d nr%d" % [int(b["n"]), int(b["dag"]), int(b["nr"])]
		gelijk(str(b["soort"]), "plus", wat + ": groep 3 telt erbij")
		_keur_beurt(b, wat)
		waar(int(b["goed"]) <= 20, wat + ": tot 20")
		waar(int(b["k"]) >= 2 and int(b["k"]) <= 5, wat + ": + 2 … 5")

# ------------------------------------------------------------------ de regel

## Two examples fix the rule: among × m, + d, − d (and in groep 5 × m + s)
## exactly ONE rule fits both — the turn's own.
func test_de_twee_voorbeelden_leggen_de_regel_vast() -> void:
	for band in [3, 4, 5]:
		for b in _alle(band):
			var wat := "g%d N%d dag%d %s" % [band, int(b["n"]), int(b["dag"]), str(b["soort"])]
			var past := _passende_regels(b["voorbeelden"], band)
			gelijk(past, [Beurt.regel_bord(b)], wat + ": één regel past")

func test_dezelfde_beurt_bij_dezelfde_stand() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			var a := Beurt.maak(n, band, 7, 1)
			var b := Beurt.maak(n, band, 7, 1)
			gelijk(a, b, "groep %d N %d: zelfde stand, zelfde beurt" % [band, n])
	# another day is another turn (the rule or the numbers change)
	var anders := 0
	for dag in range(1, DAGEN):
		if Beurt.maak(4, 4, dag) != Beurt.maak(4, 4, dag + 1):
			anders += 1
	waar(anders >= DAGEN - 3, "bijna elke dag een andere beurt (%d)" % anders)
	# the right answer stands on every place of the strip
	var plekken := {}
	for b in _alle(4):
		plekken[(b["keuzes"] as Array).find(int(b["goed"]))] = true
	gelijk(plekken.size(), 4, "het goede getal staat op elke plek")

# ------------------------------------------------------------------ na een dutje

func test_na_een_dutje_drie_nieuwe_foute() -> void:
	for band in [4, 5]:
		for b in _alle(band):
			var wat := "g%d N%d dag%d" % [band, int(b["n"]), int(b["dag"])]
			gelijk(Beurt.keuzes_na_dutje(b, 0), b["keuzes"], wat + ": zonder dutje dezelfde vier")
			var een := Beurt.keuzes_na_dutje(b, 1)
			gelijk(een.size(), 4, wat + ": vier na een dutje")
			gelijk(een.count(int(b["goed"])), 1, wat + ": het antwoord blijft erbij")
			var nieuw := 0
			for v in een:
				if int(v) != int(b["goed"]) and not (b["liever"] as Array).has(int(v)):
					nieuw += 1
			gelijk(nieuw, 3, wat + ": drie nieuwe foute")
			gelijk(Beurt.keuzes_na_dutje(b, 1), een, wat + ": zelfde na herladen")
			var twee := Beurt.keuzes_na_dutje(b, 2)
			var oud: Array = (b["liever"] as Array) + [int(b["goed"])]
			oud.sort()
			twee.sort()
			gelijk(twee, oud, wat + ": na een tweede dutje de oude drie terug")

# ------------------------------------------------------------------ teksten

func test_de_teksten() -> void:
	waar(Ui.keur_taak("machine_taak", Beurt.T_TAAK), "taakkaart <= 6 woorden")
	for t in [Beurt.T_TAAK, Beurt.T_KNOP, Beurt.T_LEEG, Beurt.T_NAAM, Beurt.ICOON,
			Beurt.T_UIT % 100, Beurt.T_IN % 100]:
		gelijk(Ui.mist_tekens(t), [], "elk teken in de fonts: " + t)
	# the longest card sentences the numbers can make
	waar(Ui.keur_regel("machine_lang", "%s %s" % [Beurt.ICOON, Beurt.T_UIT % 100]), "langste vraag uit")
	waar(Ui.keur_regel("machine_lang", "%s %s" % [Beurt.ICOON, Beurt.T_IN % 100]), "langste vraag in")


# ------------------------------------------------------------------ harnas (fase 2)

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

## `n` guests from the pool, each in a real bed; `kunnen` lifts the adaptive
## cap so the band really is the band the test asks for (groep 3 lowers the
## band floor for this test, `groep3()`).
func _wereld(n: int, band: int, dag := 2, vol := false) -> Array:
	State.nieuw_spel()
	if vol:
		_alle_bedden()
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
		if band < State.BAND_MIN:
			groep3()
			State.s["kunnen"] = band
		else:
			State.vloer = State.BAND_MIN    # an earlier case of this test may have lowered it
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

## A grown hotel (groep 5 comes at seven guests): every bed place in both
## guest rooms has its bed, so every guest sleeps in one and nobody is left
## standing in the lobby — the hotel a child really has by then.
func _alle_bedden() -> void:
	Rooms.herstel()
	for kamer in ["kamer1", "kamer2"]:
		for _i in 8:
			if Rooms.vrije_bedplekken(kamer).is_empty():
				break
			if Rooms.meubel_zet(kamer, "bed").is_empty():
				break
	State.s["meubels"] = Rooms.meubels()
	State.s["meubelNr"] = Rooms.nr_stand()

## The rooms back to the furniture of the save the test started from.
func _bedden_terug() -> void:
	Rooms.herstel()
	Hotel.herstel_inrichting()

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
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

## The names of the buttons on the strip, in order.
func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

## What the buttons of the strip say, in order.
func _strook_teksten() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(Proef._wat_er_staat(k as Control) if k is Control else str(k.name))
	return uit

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

func _bord() -> MachineBord:
	return _knoop(GLAS) as MachineBord

## The turn the running game asks, as the game itself rebuilt it.
func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _knopnamen(b: Dictionary) -> Array[String]:
	var uit: Array[String] = []
	for g in (b["keuzes"] as Array):
		uit.append("Kn%d" % int(g))
	return uit

func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func _zin_ok(zin: String) -> bool:
	var woorden := zin.strip_edges().split(" ", false)
	return woorden.size() <= 8 and zin.length() <= 40

# ------------------------------------------------------------- het rekenen
func _keur(kader: Vector2, wat: String) -> void:
	var dbg := Hits.debug()
	var eigen := 0
	for id in dbg.keys():
		var spot := Hits.spot(id)
		if spot == null or spot.door != SPEL:
			continue
		eigen += 1
		var d: Dictionary = dbg[id]
		var r: Rect2 = d["rect"]
		waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s)" % [wat, id, str(r)])
		if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
			continue
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
	waar(eigen >= 2, "%s: het spel staat op het scherm (%d)" % [wat, eigen])
var _teller := {"reken": 0, "spel": 0}

## Every tap the test performs, labelled the way R1 counts it: an answer on a
## maths strip is "reken", everything else "spel".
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
	print("[VA] %s: reken=%d spel=%d goed=%d budget=%d->%d" % [wat, r, s, int(b["goed"]),
		budget_voor, Reken.budget()])
	waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
	gelijk(r, int(teller["reken"]), "%s: Reken.beurt().reken = de teller" % wat)
	gelijk(s, int(teller["spel"]), "%s: Reken.beurt().spel = de teller" % wat)
	gelijk(int(b["goed"]), 1, "%s: Reken.goed() vuurde precies één keer" % wat)
	waar(Reken.budget() > budget_voor, "%s: het budget steeg (%d -> %d)" % [wat, budget_voor,
		Reken.budget()])


## How long a right answer takes to close the game (rust mode: no drum turn).
func _sluit_s() -> float:
	return 0.2 + Spel.AF_S + 0.5

# ------------------------------------------------------------------ fase 2: het spel

func test_de_definitie_in_de_wasserij() -> void:
	var d: Dictionary = Games.definitie(SPEL)
	waar(not d.is_empty(), "het spel staat in het register")
	gelijk(str(d.get("kamer", "")), KAMER, "in de wasserij")
	gelijk(bool(d.get("stub", true)), false, "geen stub")
	var h: Dictionary = d.get("hotspot", {})
	gelijk(str(h.get("obj", "")), "wasmachine", "de ingang hangt aan de wasmachine")
	gelijk(str(h.get("icoon", "")), Beurt.ICOON, "met het pictogram")
	gelijk(str(h.get("label", "")), Beurt.T_KNOP, "en het woord")
	waar(not World.mik("wasmachine", KAMER).is_empty(), "de wasmachine staat in de wasserij")
	var unlock: Callable = d["unlock"]
	waar(not unlock.call(0, 4), "zonder gasten niet")
	waar(unlock.call(1, 4), "vanaf één gast")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("tekst", "")), Beurt.T_TAAK, "het briefje")
	waar(Ui.keur_taak("machine", str(taak.get("tekst", ""))), "het briefje is kort")

func test_een_beurt_per_band() -> void:
	for geval in [[2, 3], [4, 4], [7, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		_op()
		_wereld(n, band)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "band %d: het spel start" % band)
		gelijk(World.kamer_nu(), KAMER, "band %d: de camera staat in de wasserij" % band)
		gelijk(str(_stand().get("stap", "")), "som", "band %d: de vraag" % band)
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2, 0), "band %d: de beurt komt uit de stand" % band)
		var gast := str(_stand().get("gast", ""))
		var dg = World.dier(gast)
		waar(dg != null and dg.kamer == KAMER, "band %d: het dier is in de wasserij" % band)
		if dg != null:
			waar(absf(dg.x - Spel.GAST_X) + absf(dg.z - Spel.GAST_Z) <= 3.0, "band %d: bij de machine" % band)
		gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b), "band %d: de vraag op de kaart" % band)
		var bord := _bord()
		waar(bord != null, "band %d: de machine staat groot in beeld" % band)
		var vb: Array = b["voorbeelden"]
		if bord != null:
			var rijen := bord.rijen()
			gelijk(rijen.size(), 3, "band %d: twee voorbeelden en de vraag" % band)
			gelijk(rijen[0], "%d ▸ %d" % [int(vb[0][0]), int(vb[0][1])], "band %d: voorbeeld 1" % band)
			gelijk(rijen[1], "%d ▸ %d" % [int(vb[1][0]), int(vb[1][1])], "band %d: voorbeeld 2" % band)
			waar(str(rijen[2]).contains("?"), "band %d: de vraag heeft een ? (%s)" % [band, rijen[2]])
			gelijk(bord.bord_tekst(), "?", "band %d: de regel staat er nog niet" % band)
		var keuzes := _strook()
		var goed := int(b["goed"])
		gelijk(keuzes, _knopnamen(b), "band %d: de vier getallen van de beurt" % band)
		# one miss: the animal sulks, nothing else changes
		var voor := beeld(SPEL)
		_druk(_foute_keuze(goed))
		gelijk(str(_stand().get("stap", "")), "som", "band %d: een misser, dezelfde vraag" % band)
		gelijk(int(_stand().get("missers", 0)), 1, "band %d: de misser is geteld" % band)
		waar(is_sip(gast), "band %d: het dier is teleurgesteld" % band)
		waar(mis_wolk(KAART, gast), "band %d: 🔄 Nog een keer" % band)
		gelijk(_kaart_tekst("Kolom/Hulp"), "", "band %d: geen hulpregel" % band)
		gelijk(int(State.s["sterren"]), sterren, "band %d: een misser geeft niets" % band)
		waar(not State.ster_gehad(SPEL), "band %d: geen ster na een misser" % band)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), "band %d" % band)
		gelijk(_strook(), keuzes, "band %d: dezelfde vier getallen in dezelfde volgorde" % band)
		if bord != null:
			gelijk(bord.bord_tekst(), "?", "band %d: na een misser geen regel" % band)
			waar(str(bord.rijen()[2]).contains("?"), "band %d: na een misser geen antwoord" % band)
		# the right one
		var hoor := Snd.luister(func() -> void: _druk("Kn%d" % goed))
		waar(hoor.has("ja"), "band %d: het klopt, hoorbaar (%s)" % [band, str(hoor)])
		gelijk(str(_stand().get("stap", "")), "af", "band %d: goed" % band)
		gelijk(int(State.s["sterren"]), sterren + 1, "band %d: één ster voor het meedoen" % band)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "band %d: één keer geteld voor het niveau" % band)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "band %d: niet de eerste keer goed" % band)
		gelijk(_kaart_tekst("Kolom/Rij/Som"), str(goed), "band %d: het antwoord op de kaart" % band)
		if bord != null:
			gelijk(bord.bord_tekst(), Beurt.regel_bord(b), "band %d: nu de regel op de machine" % band)
			waar(not str(bord.rijen()[2]).contains("?"), "band %d: nu het antwoord" % band)
		await _wacht(_sluit_s())
		gelijk(Games.actief(), "", "band %d: het spel sluit zichzelf" % band)
		_af()

func test_meteen_goed_en_een_tweede_beurt() -> void:
	_op()
	_wereld(4, 4)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	_druk("Kn%d" % int(b["goed"]))
	var sig: Array = State.s["signaal"]
	gelijk(int((sig.back() as Dictionary)["g"]), 1, "meteen goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	await _wacht(_sluit_s())
	gelijk(Games.actief(), "", "dicht")
	waar(Games.start(SPEL), "nog een keer")
	var b2 := _beurt()
	gelijk(int(b2["nr"]), 1, "de tweede beurt")
	waar(b2 != b, "een andere vraag")
	_druk("Kn%d" % int(b2["goed"]))
	gelijk(int(State.s["sterren"]), sterren + 1, "geen tweede ster op één dag")
	gelijk(str(_stand().get("stap", "")), "af", "maar wel goed")
	_af()

func test_herladen_toont_dezelfde_machine() -> void:
	_op()
	_wereld(5, 4)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var keuzes := _strook()
	_druk(_foute_keuze(int(b["goed"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	# the save through JSON: every number a float
	State.s = JSON.parse_string(JSON.stringify(State.s))
	waar(Games.start(SPEL), "na herladen")
	gelijk(_beurt(), b, "dezelfde machine")
	gelijk(_strook(), keuzes, "dezelfde vier getallen")
	gelijk(int(_stand().get("missers", 0)), 1, "met zijn misser")
	_af()

func test_zonder_gasten() -> void:
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	waar(Hits.spot(LEEG) != null, "een wolkje: nog geen gasten")
	waar(Hits.spot(KAART) == null, "geen kaart")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en weer dicht")
	_af()

func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [3, 3, false], [1, 4, false], [4, 4, true], [6, 4, false],
			[5, 4, true], [7, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, 2)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := _beurt()
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat er" % wat)
		if mis:
			_tel("reken")
			_druk(_foute_keuze(int(b["goed"])))
			gelijk(str(_stand().get("stap", "")), "som", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk("Kn%d" % int(b["goed"]))
		gelijk(str(_stand().get("stap", "")), "af", "%s: het goede antwoord rondt af" % wat)
		await _wacht(_sluit_s())
		gelijk(Games.actief(), "", "%s: het spel sloot zichzelf, zonder tik" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("machine " + wat, _teller, va_b)
		_af()

func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var regel := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	var teksten := _strook_teksten()
	var wie := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != wie:
			ander = str(gasten[i]["id"])
			break
	_druk(_foute_keuze(int(b["goed"])))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"een nieuwe dag":
				State.s["dag"] = 3
				World.zet_dag(3)
				Hotel.morgen()
			"een andere band":
				State.vloer = State.BAND_MIN
				State.s["kunnen"] = 5
				State.s["dag"] = 3
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			"het dier op de balk":
				State.s["speler"] = ander
		Games.stop()
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde machine" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(_strook(), keuzes, "%s: dezelfde vier getallen" % stap)
		gelijk(_strook_teksten(), teksten, "%s: in dezelfde volgorde, met dezelfde woorden" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
		var bord := _bord()
		if bord != null:
			gelijk(bord.bord_tekst(), "?", "%s: nog geen regel" % stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier, dezelfde machine")
	_druk("Kn%d" % int(b["goed"]))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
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
			_wereld(8 if band == 5 else 4, band, 2, true)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			var wat := "%s groep %d" % [str(maat), band]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 6:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, wat)
			gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % wat)
			var dbg := Hits.debug()
			waar(dbg.has(GLAS), "%s: de machine staat groot in beeld" % wat)
			if dbg.has(GLAS):
				var g: Rect2 = dbg[GLAS]["rect"]
				print("[probe] machine ", wat, " bord=", g, " kader=", kader.size)
				waar(maxf(g.size.x, g.size.y) >= Spel.BORD_MIN - 0.5, "%s: het bord is groot (%s)" % [wat, str(g)])
				var gast := str(_stand().get("gast", ""))
				var dier := World.vlak_van_dier(gast)
				if dier.size.x > 0.0:
					waar(not g.has_point(dier.get_center()),
						"%s: het dier staat niet achter het bord (%s, %s)" % [wat, str(g), str(dier)])
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := g.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: het bord ligt niet over %s (%s, %s)" % [wat, id, str(g), str(andere)])
			_druk("Kn%d" % int(_beurt()["goed"]))
			for _f in 4:
				await boom.process_frame
			Games.stop()
			Ui.naamplaten_leeg()
			Hits.wis_alles()
			vp.queue_free()
			await boom.process_frame
			Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	_bedden_terug()
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

# ------------------------------------------------------------------ fix 2026-12-11 (verificatie)

## Finding 1: the right answer could be picked by its place.  Over N = 1..8 ×
## 60 days per band, each of the four places on the strip (as the screen shows
## it: `keuzes_na_dutje(b, 0)`) and each rank among the four sorted numbers
## holds the answer in 15–35 % of the turns; the answer is never exactly
## halfway between two wrong numbers.
func test_de_plek_verraadt_het_antwoord_niet() -> void:
	for band in [4, 5]:
		var plek := [0, 0, 0, 0]
		var rang := [0, 0, 0, 0]
		var totaal := 0
		var midden := 0
		for n in range(1, 9):
			for dag in range(1, DAGEN + 1):
				var b := Beurt.maak(n, band, dag)
				var goed := int(b["goed"])
				var strook := Beurt.keuzes_na_dutje(b, 0)
				plek[strook.find(goed)] += 1
				var sorted := strook.duplicate()
				sorted.sort()
				rang[sorted.find(goed)] += 1
				totaal += 1
				for v in strook:
					if int(v) != goed and strook.has(2 * goed - int(v)):
						midden += 1
						break
		for i in 4:
			var p := float(plek[i]) / totaal
			var r := float(rang[i]) / totaal
			waar(p >= 0.15 and p <= 0.35, "groep %d: plek %d heeft het antwoord in %.2f" % [band, i, p])
			waar(r >= 0.15 and r <= 0.35, "groep %d: rang %d heeft het antwoord in %.2f" % [band, i, r])
		gelijk(midden, 0, "groep %d: het antwoord ligt nooit midden tussen twee" % band)

## Finding 2: the input (and the "terug" answer) was always N + 2.  Now the
## day picks it: at a fixed N at least four different inputs, and no sum more
## than 6 times in 60 days.
func test_de_dag_kiest_de_invoer() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			var invoer := {}
			var sommen := {}
			for dag in range(1, DAGEN + 1):
				var b := Beurt.maak(n, band, dag)
				var sleutel := "%s k%d r%d in%d" % [str(b["soort"]), int(b["k"]), int(b["r"]), int(b["in"])]
				sommen[sleutel] = int(sommen.get(sleutel, 0)) + 1
				if str(b["soort"]) in ["keer", "terug", "twee"]:
					invoer[int(b["in"])] = true
			waar(invoer.size() >= 4, "groep %d N%d: %d verschillende invoer" % [band, n, invoer.size()])
			for s in sommen:
				waar(int(sommen[s]) <= 6, "groep %d N%d: %s %d keer" % [band, n, s, int(sommen[s])])

## Review 2026-12-11 (1): a wrong number on the strip could stand on the
## machine already (`5 ▸ 35` with 35 on the strip for "8 ▸ ?"; in "terug" an
## example's input) and be struck out without working out the rule.  No wrong
## choice is a number of the machine — also after a nap.
func test_geen_foute_keuze_staat_op_de_machine() -> void:
	groep3()
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, DAGEN + 1):
				for nr in [0, 1]:
					var b := Beurt.maak(n, band, dag, nr)
					var bord := Beurt.op_het_bord(b)
					for w in 3:
						for v in Beurt.keuzes_na_dutje(b, w):
							if int(v) != int(b["goed"]):
								waar(not bord.has(int(v)), "g%d N%d dag%d wissel %d: %d staat op de machine (%s)"
									% [band, n, dag, w, int(v), str(b["voorbeelden"])])

## What a child who picks by the SHAPE of the strip alone wins, on average:
## among the numbers with a next-door number (`buur`), among the loners
## (`eenling`), the middle / top / bottom of three in a row, the one halfway
## between two others (`helft`), the middle of three with the same last digit
## (`eind`), and the number farthest from the other three (`ver`).  Each falls
## back to any of the four when its rule finds nothing.
static func vorm_kansen(strook: Array, g: int) -> Dictionary:
	var k := strook.duplicate()
	k.sort()
	var lijsten := {"buur": [], "eenling": [], "midden": [], "top": [], "bodem": [],
		"helft": [], "eind": [], "ver": []}
	var verst := -1
	var ver_v := 0
	for c in k:
		var v := int(c)
		(lijsten["buur" if (k.has(v - 1) or k.has(v + 1)) else "eenling"] as Array).append(v)
		if k.has(v - 1) and k.has(v + 1):
			(lijsten["midden"] as Array).append(v)
		if k.has(v - 1) and k.has(v - 2):
			(lijsten["top"] as Array).append(v)
		if k.has(v + 1) and k.has(v + 2):
			(lijsten["bodem"] as Array).append(v)
		if k.has(v - 10) and k.has(v + 10):
			(lijsten["eind"] as Array).append(v)
		var dichtst := 1000
		for a in k:
			if int(a) != v:
				dichtst = mini(dichtst, absi(int(a) - v))
			if int(a) < v and k.has(2 * v - int(a)) and not (lijsten["helft"] as Array).has(v):
				(lijsten["helft"] as Array).append(v)
		if dichtst > verst:
			verst = dichtst
			ver_v = v
	(lijsten["ver"] as Array).append(ver_v)
	var uit := {}
	for regel in lijsten.keys():
		var pool: Array = lijsten[regel] if not (lijsten[regel] as Array).is_empty() else k
		uit[regel] = (1.0 / float(pool.size())) if pool.has(g) else 0.0
	return uit

## BRIEF 2026-12-13 (theme 4), and review 2026-12-11 (2): after a nap with a
## small answer nothing new was left below it, so the answer stood alone at
## the end.  No rule on the strip's shape alone wins more than 40 % (blind
## tapping: 25 %), on the turn's own strip and after a nap, over N 1..8 ×
## 60 days × two turns a day.
func test_de_vorm_van_de_strook_verraadt_niets() -> void:
	for band in [4, 5]:
		for w in [0, 1]:
			var som := {}
			var totaal := 0
			for n in range(1, 9):
				for dag in range(1, DAGEN + 1):
					for nr in [0, 1]:
						var b := Beurt.maak(n, band, dag, nr)
						var kans := vorm_kansen(Beurt.keuzes_na_dutje(b, w), int(b["goed"]))
						for regel in kans.keys():
							som[regel] = float(som.get(regel, 0.0)) + float(kans[regel])
						totaal += 1
			print("[vorm] machine groep %d wissel %d: %s van %d" % [band, w, str(som), totaal])
			for regel in som.keys():
				var pct := 100.0 * float(som[regel]) / float(totaal)
				waar(pct <= 40.0, "groep %d wissel %d: de regel \"%s\" wint %.1f %%" % [band, w, regel, pct])

## Review 2026-12-11 (3): the right answer right after a miss cut the wobble
## off half-way; the machine stood crooked while it turned.
func test_goed_na_een_misser_staat_de_machine_recht() -> void:
	var bord := MachineBord.new()
	bord.zet(Beurt.maak(4, 4, 2))
	bord.wiebel_t = 0.6
	bord.draai_af()
	gelijk(bord.wiebel_t, 0.0, "geen wiebel meer")
	gelijk(bord.draai, 1.0, "de trommel draait af")
	bord.free()

## Minor: in "twee" the two examples lie one or two apart (the step reads off).
func test_twee_stappen_voorbeelden_dichtbij() -> void:
	for b in _alle(5):
		if str(b["soort"]) == "twee":
			var vb: Array = b["voorbeelden"]
			var gat := int(vb[1][0]) - int(vb[0][0])
			waar(gat >= 1 and gat <= 2, "N%d dag%d: voorbeelden %d uit elkaar" % [int(b["n"]), int(b["dag"]), gat])

## The upright phone (2026-12-22): the view takes the width of the room over the
## head of the animal, who stands in front — it was 180 wide with numbers of
## 10 — and he is called back when he strolls off behind it.
func test_staand_is_de_machine_groot() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for kader in [Vector2i(360, 660), Vector2i(360, 780)]:
		var vp := SubViewport.new()
		vp.size = kader
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		boom.root.add_child(vp)
		var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		shell.set_meta("geen_start", true)
		vp.add_child(shell)
		for _f in 4:
			await boom.process_frame
		_wereld(4, 4)
		Hotel.start()
		World.naar("wasserij")
		waar(Games.start(SPEL), "%s: het spel start" % str(kader))
		await _wacht(0.4)
		waar(Ui.staand(), "%s: staand" % str(kader))
		Hits.plaats()
		var bord: Rect2 = Hits.debug()[GLAS]["rect"]
		var gast := str(_stand()["gast"])
		var dier := World.vlak_van_dier(gast)
		waar(bord.size.x >= 250.0, "%s: het bord is groot (%s)" % [str(kader), str(bord)])
		# the smallest number on it: the tag over the funnel (`_teken_trechter`)
		waar(bord.size.y * 0.25 * 0.42 * 0.66 >= 12.0, "%s: elk cijfer minstens 12" % str(kader))
		waar(Ui.kamer_deel().encloses(bord), "%s: in de kamer (%s)" % [str(kader), str(bord)])
		waar(Ui.kamer_deel().encloses(dier), "%s: het dier staat in beeld (%s)" % [str(kader), str(dier)])
		waar(not bord.intersects(dier), "%s: het bord ligt niet over het dier (%s, %s)" % [str(kader), str(bord), str(dier)])
		var d = World.dier(gast)
		d.x = 30.0
		d.z = 40.0
		d.staat = "wacht"
		await _wacht(1.9)
		waar(Vector2(d.x, d.z).distance_to(Spel.GAST_STAAND) <= 2.0, "%s: hij komt terug" % str(kader))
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
