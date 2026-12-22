extends Proef
## poortjes — De poortjes in de tuin, headless.  Phase 1: the pure turn logic
## in `beurt.gd` (the sums per band, determinism, ranges, exactly one right
## gate, the slips, the sentences).

const SPEL := "poortjes"
const KAMER := "tuin"
const KAART := "pt_som"
const STROOK := "pt_som_keuzes"
const BORD := "pt_bord"
const TAG := "pt_tal"
const LEEG := "pt_leeg"
const HEG := "pt_heg"
const RUST := "rust_pt_heg"
const Beurt := preload("res://games/poortjes/beurt.gd")
const Spel := preload("res://games/poortjes/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

const DAGEN := 60

func _poort(op: String, n: int) -> Dictionary:
	return {"op": op, "n": n}

## The worked examples of the spec, by hand: the arithmetic of the gates and
## the sum line on the card.
func test_de_sommen_per_band() -> void:
	groep3()
	var b3 := {"band": 3, "start": 7, "k": 0, "r": 5, "doel": 12, "eerste": {}}
	gelijk(Beurt.uitkomst(b3, _poort(Beurt.PLUS, 5)), 12, "groep 3: 7 + 5 = 12")
	gelijk(Beurt.uitkomst(b3, _poort(Beurt.MIN, 2)), 5, "groep 3: 7 − 2 = 5")
	gelijk(Beurt.som_kies(b3), "7 __ = 12", "groep 3: de kies-som")
	gelijk(Beurt.som_getal(b3), "7 + __ = 12", "groep 3: de getal-som")
	var b4 := {"band": 4, "start": 6, "k": 7, "r": 0, "doel": 42, "eerste": {}, "zijde": [-1, 1]}
	gelijk(Beurt.uitkomst(b4, _poort(Beurt.MAAL, 7)), 42, "groep 4: 6 × 7 = 42")
	gelijk(Beurt.uitkomst(b4, _poort(Beurt.PLUS, 7)), 13, "groep 4: de plus-slip 6 + 7 = 13")
	gelijk(Beurt.som_kies(b4), "6 __ = 42", "groep 4: de kies-som")
	gelijk(Beurt.som_getal(b4), "6 × __ = 42", "groep 4: de getal-som")
	var g4 := Beurt.getal(b4)
	gelijk(int(g4["goed"]), 7, "groep 4: in de poort hoort 7")
	waar((g4["liever"] as Array).has(36), "groep 4: de plus-slip 42 − 6 = 36 staat op de strook")
	var b5 := {"band": 5, "start": 6, "k": 4, "r": 3, "doel": 27,
		"eerste": _poort(Beurt.MAAL, 4), "zijde": [1, 2]}
	gelijk(Beurt.uitkomst(b5, _poort(Beurt.PLUS, 3)), 27, "groep 5: 6 × 4 + 3 = 27")
	gelijk(Beurt.uitkomst(b5, _poort(Beurt.PLUS, 9)), 33, "groep 5: een tafel te laag gerekend: + 9")
	gelijk(Beurt.uitkomst(b5, _poort(Beurt.MIN, 3)), 21, "groep 5: een tafel te hoog gerekend: − 3")
	gelijk(Beurt.som_kies(b5), "6 × 4 __ = 27", "groep 5: de kies-som")
	gelijk(Beurt.som_getal(b5), "6 × __ + 3 = 27", "groep 5: de getal-som")
	gelijk(int(Beurt.getal(b5)["goed"]), 4, "groep 5: in de eerste poort hoort 4")
	gelijk(Beurt.tekst(_poort(Beurt.MAAL, 7)), "× 7", "de woorden op een poort")
	gelijk(Beurt.knop(_poort(Beurt.MIN, 2)), "🚪 − 2", "de knop: pictogram en woord")

## Generated turns: the numbers the spec pins down (band 4 N 6 dag 0, band 5
## N 6 dag 0, band 3 N 4 dag 0), so a change of the generator shows.
func test_vaste_beurten() -> void:
	var o4 := Beurt.maak(6, 4, 0)
	gelijk(str(o4["soort"]), "kies", "dag 0 kiest een poort")
	gelijk(int(o4["doel"]), int(o4["start"]) * int(o4["k"]), "groep 4: T = S × k")
	gelijk(Beurt.uitkomst(o4, (o4["poorten"] as Array)[int(o4["goed"])]), int(o4["doel"]),
		"groep 4: de goede poort maakt T")
	var o5 := Beurt.maak(6, 5, 1)
	gelijk(str(o5["soort"]), "getal", "dag 1 vraagt het getal")
	gelijk(int(o5["doel"]), int(o5["k"]) * int(o5["start"]) + int(o5["r"]), "groep 5: T = k·S + r")
	gelijk(int((o5["getal"] as Dictionary)["goed"]), int(o5["k"]), "groep 5: het getal is k")
	var o3 := Beurt.maak(4, 3, 0)
	gelijk(int(o3["doel"]), int(o3["start"]) + int(o3["r"]), "groep 3: T = S + a")
	# pinned (2026-12-11): a change of the generator shows here
	gelijk(str(o4["som"]), "6 __ = 48", "groep 4, N 6, dag 0")
	gelijk(str((o4["poorten"] as Array).map(func(p): return Beurt.tekst(p))),
		str(["× 10", "× 9", "× 8", "+ 10"]), "groep 4: de vier poorten in volgorde")
	gelijk(str(o5["som"]), "6 × __ + 1 = 19", "groep 5, N 6, dag 1")
	gelijk(str(o3["som"]), "6 __ = 15", "groep 3, N 4, dag 0")
	gelijk(Beurt.tekst(o3["poort"]), "+ 9", "groep 3: de goede poort")

func test_hetzelfde_zaad_dezelfde_beurt() -> void:
	for b in [3, 4, 5]:
		for n in range(1, 9):
			for dag in [0, 1, 7, 33]:
				var a := Beurt.maak(n, b, dag)
				var c := Beurt.maak(n, b, dag)
				gelijk(JSON.stringify(a), JSON.stringify(c), "band %d N %d dag %d: dezelfde beurt" % [b, n, dag])
	var verschil := 0
	for dag in 20:
		if JSON.stringify(Beurt.maak(5, 4, dag, 0)) != JSON.stringify(Beurt.maak(5, 4, dag, 1)):
			verschil += 1
	gelijk(verschil, 20, "de tweede beurt van een dag is een andere")

## N = 1..8, 60 days, every band: the ranges of the spec.
func test_bereik() -> void:
	var k_gezien := {}
	var soorten := {}
	for b in [3, 4, 5]:
		for n in range(1, 9):
			for dag in DAGEN:
				var o := Beurt.maak(n, b, dag)
				var s := int(o["start"])
				var t := int(o["doel"])
				waar(s >= 3 and s <= 9, "band %d N %d dag %d: 3 ≤ S ≤ 9 (%d)" % [b, n, dag, s])
				waar(s >= mini(n, 9) and s <= n + 2 or n > 9, "S = N + 0..2 (N %d, S %d)" % [n, s])
				waar(t >= 1 and t <= 100, "band %d: 1 ≤ T ≤ 100 (%d)" % [b, t])
				soorten[str(o["soort"])] = true
				match b:
					3:
						waar(t <= 20, "groep 3 blijft tot 20 (%d)" % t)
						waar(int(o["r"]) >= 2 and int(o["r"]) <= 9, "groep 3: + 2..9")
					4:
						waar(int(o["k"]) >= 3 and int(o["k"]) <= 9, "groep 4: × 3..9")
						k_gezien[int(o["k"])] = true
					5:
						waar(int(o["k"]) >= 3 and int(o["k"]) <= 9, "groep 5: × 3..9")
						waar(int(o["r"]) >= 1 and int(o["r"]) <= 9, "groep 5: + 1..9")
						gelijk(t, int(o["k"]) * s + int(o["r"]), "groep 5: T = k·S + r")
	gelijk(k_gezien.size(), 7, "groep 4 vraagt elke tafel van 3 tot 9")
	gelijk(soorten.size(), 2, "beide vragen komen voor")

## A "kies" turn: four different gates, exactly one makes T, the slips are
## real ones and the right gate stands on every place of the strip.
func test_precies_een_poort_klopt() -> void:
	var plek := {}
	var midden_goed := 0
	var drie_maal := 0
	for b in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(0, DAGEN * 2, 2):
				var o := Beurt.maak(n, b, dag)
				gelijk(str(o["soort"]), "kies", "even dag: kies")
				var poorten: Array = o["poorten"]
				gelijk(poorten.size(), 4, "vier poorten")
				var goed := 0
				var teksten := {}
				for p in poorten:
					teksten[Beurt.tekst(p)] = true
					if Beurt.uitkomst(o, p) == int(o["doel"]):
						goed += 1
					waar(Beurt.uitkomst(o, p) >= 0, "nooit minder dan nul pups")
					waar(Ui.mist_tekens(Beurt.knop(p)).is_empty(), "de knop %s staat in de fonts" % Beurt.knop(p))
				gelijk(goed, 1, "band %d N %d dag %d: precies één poort maakt %d" % [b, n, dag, int(o["doel"])])
				gelijk(teksten.size(), 4, "vier verschillende poorten")
				gelijk(Beurt.uitkomst(o, poorten[int(o["goed"])]), int(o["doel"]), "`goed` wijst de goede aan")
				if b >= 4:
					plek[int(o["goed"])] = true
				if b == 4:
					# the right × gate is not always the middle of the × gates
					var maal: Array = []
					for p in poorten:
						if str(p["op"]) == Beurt.MAAL:
							maal.append(int(p["n"]))
					if maal.size() == 3:
						drie_maal += 1
						maal.sort()
						if int(maal[1]) == int(o["k"]):
							midden_goed += 1
	gelijk(plek.size(), 4, "de goede poort staat op elke plek van de strook")
	waar(drie_maal > 0 and midden_goed * 2 < drie_maal,
		"groep 4: de middelste ×-poort is niet meestal de goede (%d van %d)" % [midden_goed, drie_maal])

## The slips of a "kies" strip are the ones the spec names.
func test_de_afleiders() -> void:
	var b4 := {"band": 4, "start": 6, "k": 7, "r": 0, "doel": 42, "eerste": {},
		"zijde": [-1, 1], "poort": _poort(Beurt.MAAL, 7)}
	var f4 := Beurt.afleiders(b4)
	waar(f4.has(_poort(Beurt.MAAL, 6)) and f4.has(_poort(Beurt.MAAL, 8)), "groep 4: de buurtafels × 6 en × 8")
	waar(f4.has(_poort(Beurt.PLUS, 7)), "groep 4: de plus voor de keer: + 7")
	var b5 := {"band": 5, "start": 6, "k": 4, "r": 3, "doel": 27, "eerste": _poort(Beurt.MAAL, 4),
		"zijde": [1, 2], "poort": _poort(Beurt.PLUS, 3)}
	var f5 := Beurt.afleiders(b5)
	gelijk(f5, [_poort(Beurt.PLUS, 9), _poort(Beurt.MIN, 3), _poort(Beurt.PLUS, 4)],
		"groep 5: een tafel te laag (+ 9), te hoog (− 3), één ernaast (+ 4)")
	var b3 := {"band": 3, "start": 7, "k": 0, "r": 5, "doel": 12, "eerste": {},
		"zijde": [-2, -1], "poort": _poort(Beurt.PLUS, 5)}
	gelijk(Beurt.afleiders(b3), [_poort(Beurt.PLUS, 3), _poort(Beurt.PLUS, 4), _poort(Beurt.MIN, 5)],
		"groep 3: de buren + 3, + 4 en de verkeerde kant − 5")

## A "getal" turn: the `goed: n` strip of `ui/afleiders.gd` holds the answer
## once, with the plus-slip where it fits.
func test_het_getal_in_de_poort() -> void:
	for b in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, DAGEN * 2, 2):
				var o := Beurt.maak(n, b, dag)
				gelijk(str(o["soort"]), "getal", "oneven dag: getal")
				var g: Dictionary = o["getal"]
				# the strip as the screen builds it: its own seed, `spreid`
				var opties := g.duplicate(true)
				opties["spreid"] = true
				var strook := Afleiders.vier(int(g["goed"]), Spel.strook_zaad(dag, 0), opties)
				gelijk(strook.size(), 4, "vier getallen")
				gelijk(strook.count(int(g["goed"])), 1, "het goede getal één keer")
				var gat := str(o["som"])
				waar(Beurt.GAT in gat, "de som heeft een gat: %s" % gat)
				# the sum with the answer in the gap is true
				var s := int(o["start"])
				var a := int(g["goed"])
				var t := int(o["doel"])
				match b:
					3: gelijk(s + a, t, gat)
					4: gelijk(s * a, t, gat)
					5: gelijk(s * a + int(o["r"]), t, gat)
				for v in strook:
					if v == a:
						continue
					match b:
						4: waar(s * v != t, "een fout getal maakt T niet")
						5: waar(s * v + int(o["r"]) != t, "een fout getal maakt T niet")

## Theme 4 of the golf3 fix round: the right number of the getal card may not
## be found by its place.  The plus-slip is always far above the answer, so
## without `spreid` the right one was NEVER the largest (verifier: 0 of 240).
## N 1..8 × day 1..60 (the getal turn of the day: nr 0 on odd days, nr 1 on
## even ones), the strip the screen builds: every place 10–45 %.
func test_het_goede_getal_staat_overal() -> void:
	for b in [4, 5]:
		var plek := [0, 0, 0, 0]
		var totaal := 0
		for n in range(1, 9):
			for dag in range(1, DAGEN + 1):
				var nr := 0 if dag % 2 == 1 else 1
				var o := Beurt.maak(n, b, dag, nr)
				gelijk(str(o["soort"]), "getal", "band %d dag %d nr %d: de getal-vraag" % [b, dag, nr])
				var g: Dictionary = o["getal"]
				var opties := {"min": g["min"], "max": g["max"], "liever": g["liever"], "spreid": true}
				var strook := Afleiders.vier(int(g["goed"]), Spel.strook_zaad(dag, nr), opties)
				var i := strook.find(int(g["goed"]))
				waar(i >= 0, "het goede getal staat op de strook")
				if i >= 0:
					plek[i] += 1
					totaal += 1
		for i in 4:
			var deel := float(plek[i]) / float(maxi(1, totaal))
			waar(deel >= 0.10 and deel <= 0.45,
				"band %d: het goede getal op plek %d in %d van %d (%s)" % [b, i + 1, plek[i], totaal, str(plek)])

## After a nap the strip shows new wrong gates where the turn has them; the
## same after a reload.
func test_na_een_dutje_andere_poorten() -> void:
	for b in [3, 4, 5]:
		for n in [2, 6]:
			var o := Beurt.maak(n, b, 4)
			var na := Beurt.strook_na_dutje(o, 1)
			gelijk(na.size(), 4, "vier poorten na het dutje")
			waar(na.has(o["poort"]), "de goede poort blijft")
			var nieuw := 0
			for p in na:
				if p != o["poort"] and not (o["fout"] as Array).has(p):
					nieuw += 1
				gelijk(Beurt.uitkomst(o, p) == int(o["doel"]), p == o["poort"], "alleen de goede maakt T")
			gelijk(nieuw, 3, "band %d N %d: drie nieuwe foute poorten" % [b, n])
			gelijk(JSON.stringify(Beurt.strook_na_dutje(o, 1)), JSON.stringify(na), "hetzelfde na herladen")

func test_elke_zin_past() -> void:
	for zin in Beurt.zinnen():
		gelijk(Ui.mist_tekens(zin).size(), 0, "elk teken staat in de fontsubset: %s" % zin)
		waar(Ui.keur_regel(SPEL, zin), "de zin past: %s" % zin)
	waar(Ui.keur_taak(SPEL, Beurt.T_TAAK), "de taakkaart past")
	for b in [3, 4, 5]:
		for n in range(1, 9):
			for dag in 4:
				var o := Beurt.maak(n, b, dag)
				var vraag := "%s %s" % [Beurt.ICOON, str(o["vraag"])]
				waar(Ui.keur_regel(SPEL, vraag), "de vraag past: %s" % vraag)
				gelijk(Ui.mist_tekens(vraag).size(), 0, "de vraag staat in de fonts")
				gelijk(Ui.mist_tekens(str(o["som"])).size(), 0, "de som staat in de fonts: %s" % o["som"])
				waar(Ui.keur_regel(SPEL, "%s %s" % [Beurt.ICOON_AF, Beurt.af(o)]), "de slotzin past")

# ================================================================== fase 2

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

func _bord() -> PoortjesBord:
	return _knoop(BORD) as PoortjesBord

## The turn the running game asks, as the game itself rebuilt it.
func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}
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

## Every spot of the lobby (the `tests/test_hits.gd` rule): inside the frame,
## a real place, no button on any thing, no two elements over each other.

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


func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## The button of the right answer on the strip.
func _goed_knop(b: Dictionary) -> String:
	if str(b["soort"]) == "kies":
		return "Kp%d" % int(b["goed"])
	return "Kn%d" % int((b["getal"] as Dictionary)["goed"])

## A wrong button on the strip.
func _fout_knop(b: Dictionary) -> String:
	var goed := _goed_knop(b)
	for k in _strook():
		if k != goed:
			return k
	return ""

func _af_s() -> float:
	return Spel.TAG_S + Spel.AF_S + 0.5

func test_de_definitie_in_de_tuin() -> void:
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("kamer", "")), KAMER, "de poortjes staan in de tuin")
	gelijk(str((d.get("hotspot", {}) as Dictionary).get("label", "")), Beurt.T_KNOP, "de knop")
	gelijk(str((d.get("hotspot", {}) as Dictionary).get("icoon", "")), Beurt.ICOON, "het pictogram")
	gelijk(str((d.get("taak", {}) as Dictionary).get("tekst", "")), Beurt.T_TAAK, "het briefje")
	waar(Games.lijst().has(SPEL), "het spel staat in het register")

func test_de_heg_bakt() -> void:
	var v := PoortjesModellen.heg()
	waar(v.size() > 100, "de heg heeft voxels (%d)" % v.size())
	for vx in v:
		waar(int(vx["x"]) >= -16 and int(vx["x"]) <= 15 and int(vx["z"]) >= -2 and int(vx["z"]) <= 1,
			"binnen de geclaimde plek: %s" % str(vx))
		if int(vx["x"]) < -16 or int(vx["x"]) > 15:
			break

## A whole turn per band and per kind of question, driven the way a child
## does: one miss (nothing moves, the same strip), then the right answer.
func test_een_beurt_per_band() -> void:
	alleen_spellen([SPEL])
	for geval in [[4, 4, 2], [4, 4, 3], [7, 5, 2], [7, 5, 3], [2, 3, 2]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var dag: int = geval[2]
		var wat := "band %d dag %d" % [band, dag]
		_op()
		_wereld(n, band, dag, band == 5)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		gelijk(World.kamer_nu(), KAMER, "%s: de camera staat in de tuin" % wat)
		waar(not World.decor_plek(HEG, KAMER).is_empty(), "%s: de heg staat er" % wat)
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag" % wat)
		var b := _beurt()
		gelijk(JSON.stringify(b), JSON.stringify(Beurt.maak(n, band, dag, 0)), "%s: de beurt komt uit het zaad" % wat)
		gelijk(str(b["soort"]), "kies" if dag % 2 == 0 else "getal", "%s: de soort vraag" % wat)
		var gast := str(_stand().get("gast", ""))
		var dg = World.dier(gast)
		waar(dg != null and dg.kamer == KAMER, "%s: het dier van de beurt is in de tuin" % wat)
		gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, str(b["vraag"])], "%s: de vraag op de kaart" % wat)
		var som_voor := str(b["som"]) if str(b["soort"]) == "kies" else str(b["som"]).split(Beurt.GAT)[0].strip_edges()
		gelijk(_kaart_tekst("Kolom/Rij/Som"), som_voor, "%s: de som met het gat" % wat)
		var bord := _bord()
		waar(bord != null, "%s: de poorten staan groot in beeld" % wat)
		if bord != null:
			gelijk(bord.voort, 0.0, "%s: de pups wachten bij de heg" % wat)
		var keuzes := _strook()
		gelijk(keuzes.size(), 4, "%s: vier keuzes" % wat)
		if str(b["soort"]) == "getal":
			# the screen's strip is the spread one `test_het_goede_getal_staat_overal` measures
			var g: Dictionary = b["getal"]
			var verwacht: Array[String] = []
			for v in Afleiders.vier(int(g["goed"]), Spel.strook_zaad(dag, 0),
					{"min": g["min"], "max": g["max"], "liever": g["liever"], "spreid": true}):
				verwacht.append("Kn%d" % v)
			gelijk(keuzes, verwacht, "%s: de gespreide strook van het zaad" % wat)
		else:
			gelijk(_bord_namen(), (b["poorten"] as Array).map(func(p): return Beurt.tekst(p)),
				"%s: het bord toont de poorten van de strook" % wat)
		waar(Hits.spot(TAG) == null, "%s: nog geen getal" % wat)
		var voor := beeld(SPEL)
		_druk(_fout_knop(b))
		gelijk(str(_stand().get("stap", "")), "som", "%s: een misser, dezelfde vraag" % wat)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: de misser is geteld" % wat)
		waar(is_sip(gast), "%s: het dier is teleurgesteld" % wat)
		waar(mis_wolk(KAART, gast), "%s: 🔄 Nog een keer" % wat)
		gelijk(_kaart_tekst("Kolom/Hulp"), "", "%s: geen hulpregel" % wat)
		gelijk(int(State.s["sterren"]), sterren, "%s: een misser geeft niets" % wat)
		waar(not State.ster_gehad(SPEL), "%s: geen ster na een misser" % wat)
		if bord != null:
			gelijk(bord.voort, 0.0, "%s: na een misser loopt geen pup" % wat)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), wat)
		gelijk(_strook(), keuzes, "%s: dezelfde vier keuzes in dezelfde volgorde" % wat)
		var hoor := Snd.luister(func() -> void: _druk(_goed_knop(b)))
		waar(hoor.has("ja"), "%s: het klopt, hoorbaar (%s)" % [wat, str(hoor)])
		gelijk(str(_stand().get("stap", "")), "af", "%s: goed" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: één ster voor het meedoen" % wat)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "%s: één keer geteld voor het niveau" % wat)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "%s: niet de eerste keer goed" % wat)
		if bord != null and is_instance_valid(bord):
			gelijk(bord.voort, 1.0, "%s: de pups zijn door de poort" % wat)
		await _wacht(Spel.TAG_S + 0.15)
		var tag := Hits.spot(TAG)
		waar(tag != null, "%s: nu pas het getal op de heg" % wat)
		if tag != null:
			var staat := Proef._wat_er_staat(tag.knoop as Control)
			waar(staat.begins_with(str(int(b["doel"])) + " "), "%s: het doel (%s)" % [wat, staat])
		await _wacht(Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", "%s: het spel sluit zichzelf" % wat)
		waar(not World.decor_plek(RUST, KAMER).is_empty(), "%s: de heg rust weer" % wat)
		_af()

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

## R1 with the real Rekenwacht: one maths tap (more with a miss), nothing else.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true, 2], [3, 3, false, 3], [1, 4, false, 2], [4, 4, true, 3],
			[6, 4, false, 2], [7, 5, true, 2], [8, 5, false, 3]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var dag: int = geval[3]
		var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, dag, band == 5)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := _beurt()
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat er" % wat)
		if mis:
			_tel("reken")
			_druk(_fout_knop(b))
			gelijk(str(_stand().get("stap", "")), "som", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk(_goed_knop(b))
		gelijk(str(_stand().get("stap", "")), "af", "%s: het goede antwoord rondt af" % wat)
		await _wacht(_af_s())
		gelijk(Games.actief(), "", "%s: het spel sloot zichzelf, zonder tik" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("poortjes " + wat, _teller, va_b)
		_af()

## R2: a question answered wrong comes back UNCHANGED after any exit.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	for dag0 in [2, 3]:
		alleen_spellen([SPEL])
		_op()
		var gasten := _wereld(5, 4, dag0)
		var sterren := int(State.s["sterren"])
		waar(Games.start(SPEL), "het spel start")
		var b := _beurt()
		var regel := _kaart_tekst("Kolom/Regel")
		var som := _kaart_tekst("Kolom/Rij/Som")
		var keuzes := _strook()
		var teksten := _strook_teksten()
		var wie := str(_stand().get("gast", ""))
		var ander := ""
		for i in 4:
			if str(gasten[i]["id"]) != wie:
				ander = str(gasten[i]["id"])
				break
		_druk(_fout_knop(b))
		gelijk(int(_stand().get("missers", 0)), 1, "een misser")
		await _wacht(Ui.MIS_PAUZE + 0.25)
		for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder",
				"het dier op de balk"]:
			Games.stop()
			match stap:
				"herladen":
					State.s = JSON.parse_string(JSON.stringify(State.s))
				"een nieuwe dag":
					State.s["dag"] = dag0 + 1
					World.zet_dag(dag0 + 1)
					Hotel.morgen()
				"een andere band":
					groep3()
					State.s["kunnen"] = 2
					gelijk(State.band(), 3, "nu groep 3")
				"een gast minder":
					(State.s["gasten"] as Array).pop_back()
					World.sync(State.s["gasten"])
				"het dier op de balk":
					State.s["speler"] = ander
			Games.stop()
			waar(Games.start(SPEL), "%s: het spel start" % stap)
			gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat nog open" % stap)
			gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
			gelijk(JSON.stringify(_beurt()), JSON.stringify(b), "%s: dezelfde poorten" % stap)
			gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
			gelijk(_kaart_tekst("Kolom/Rij/Som"), som, "%s: dezelfde som" % stap)
			gelijk(_strook(), keuzes, "%s: dezelfde vier keuzes" % stap)
			gelijk(_strook_teksten(), teksten, "%s: in dezelfde volgorde, met dezelfde woorden" % stap)
			gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
			waar(Hits.spot(TAG) == null, "%s: nog geen getal" % stap)
		gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier speelt, dezelfde poorten")
		_druk(_goed_knop(b))
		gelijk(str(_stand().get("stap", "")), "af", "nu goed")
		gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
		Games.stop()
		State.s.erase("speler")
		waar(Games.start(SPEL), "na het goede antwoord")
		gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
		_af()

## The four screens: every element of the game inside the frame, a real
## place, the view never over the card, the strip, the animal or the hedge.
func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		for geval in [[4, 2], [5, 3]]:
			var band: int = geval[0]
			var dag: int = geval[1]
			var vp := SubViewport.new()
			vp.size = maat
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			for _f in 4:
				await boom.process_frame
			_wereld(8 if band == 5 else 4, band, dag, true)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			var wat := "%s groep %d dag %d" % [str(maat), band, dag]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 6:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, wat)
			gelijk(_strook().size(), 4, "%s: vier keuzes op de strook" % wat)
			var dbg := Hits.debug()
			for id in [KAART, STROOK, BORD]:
				if dbg.has(id):
					print("[probe] poortjes ", wat, " ", id, " rect=", dbg[id]["rect"], " krap=",
						dbg[id]["krap"], " balk=", Ui.balk_aan(), " kader=", kader.size)
			waar(dbg.has(BORD), "%s: de poorten staan groot in beeld" % wat)
			if dbg.has(BORD):
				var g: Rect2 = dbg[BORD]["rect"]
				waar(maxf(g.size.x, g.size.y) >= Spel.BORD_MIN - 0.5, "%s: het bord is groot (%s)" % [wat, str(g)])
				var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
				if dier.size.x > 0.0:
					waar(not g.has_point(dier.get_center()),
						"%s: het dier staat niet achter het bord (%s, %s)" % [wat, str(g), str(dier)])
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := g.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: het bord ligt niet over %s (%s, %s)" % [wat, id, str(g), str(andere)])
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

## After a nap against guessing the kies card shows three new wrong gates.
func test_na_een_dutje_andere_poorten_op_de_strook() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(5, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var voor := _strook_teksten()
	var spel := _spel()
	waar(spel != null, "het spel loopt")
	if spel != null:
		var na: Array = spel._keuzes(1)
		var teksten: Array = []
		for k in na:
			teksten.append("%s %s" % [str(k["icoon"]), str(k["tekst"])])
		gelijk(teksten.size(), 4, "vier poorten na een dutje")
		waar(teksten.has(Beurt.knop(b["poort"])), "de goede poort blijft")
		var nieuw := 0
		var oud := " ".join(voor)
		for t in teksten:
			if not ("«%s»" % t.substr(2)) in oud:
				nieuw += 1
		gelijk(nieuw, 3, "drie nieuwe foute poorten (%s -> %s)" % [str(voor), str(teksten)])
	_af()

## The tooltips of the strip's buttons, in order: the gate words ("× 8").
func _strook_titels() -> Array:
	var uit: Array = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str((k as Control).tooltip_text))
	return uit

## A REAL nap (the dutje on, its own clock): three wrong gates, the animal
## sleeps, wakes, the strip has three new wrong gates — and the hedge in the
## large view shows exactly the gates of the strip, in its order (review golf3:
## it kept the old four, so the right gate was the only one on both).  The same
## after ⬅ Terug with the nap behind it, and the right gate lights up.
var _t := 1000.0
func test_na_een_echt_dutje_toont_het_bord_de_poorten_van_de_strook() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(5, 4, 2)
	_t = 1000.0
	Ui.dutje.aan = true
	Ui.dutje.klok = func() -> float: return _t
	waar(Games.start(SPEL), "het spel start")
	var sp := _spel()
	var b := _beurt()
	gelijk(str(b["soort"]), "kies", "dag 2: een poort kiezen")
	gelijk(sp.bord_teksten(), _strook_titels(), "voor het dutje: het bord toont de poorten van de strook")
	var voor: Array = sp.bord_teksten()
	var goed := _goed_knop(b)
	for naam in _strook():
		if naam == goed or Ui.dutje.slaapt():
			continue
		_t += 3.0
		_druk(naam)
		Ui._mis_vrij(sp._kaart)
	waar(Ui.dutje.slaapt(), "drie fout: het dier slaapt")
	_t += UiDutje.SLAAP_S[0] + 0.1
	Ui._dutje_einde()
	await _wacht(0.1)
	gelijk(Ui.dutje_wissel(KAART), 1, "nieuwe foute poorten")
	var na := _strook_titels()
	gelijk(na.size(), 4, "vier poorten na het dutje")
	waar(na != voor, "de strook is veranderd (%s -> %s)" % [str(voor), str(na)])
	gelijk(sp.bord_teksten(), na, "na het dutje: het bord toont de NIEUWE poorten, in dezelfde volgorde")
	var bord := _bord()
	if bord != null:
		var gates: Array = PoortjesBord.poorten(bord._b, false)
		var i := na.find(Beurt.tekst(b["poort"]))
		waar(i >= 0 and bool((gates[i] as Dictionary)["goed"]), "het bord weet welke poort de goede is")
	# ⬅ Terug with the nap behind it: the same new strip, the same hedge
	Games.stop()
	waar(Games.start(SPEL), "het spel start weer")
	sp = _spel()
	gelijk(_strook_titels(), na, "na ⬅ Terug: dezelfde strook als na het dutje")
	gelijk(sp.bord_teksten(), na, "na ⬅ Terug: het bord toont dezelfde poorten")
	var knop := "Kp%d" % na.find(Beurt.tekst(b["poort"]))
	_druk(knop)
	gelijk(str(_stand().get("stap", "")), "af", "de goede poort")
	bord = _bord()
	if bord != null:
		var gates: Array = PoortjesBord.poorten(bord._b, true)
		gelijk(str((gates[na.find(Beurt.tekst(b["poort"]))] as Dictionary)["tekst"]), Beurt.tekst(b["poort"]),
			"de pups lopen door de poort die de goede is op het bord")
	Ui.dutje.aan = false
	_af()

## The gates the large view draws now (texts, left to right).
func _bord_namen() -> Array:
	var sp := _spel()
	return sp.bord_teksten() if sp != null else []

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

## An upright phone (2026-12-22, a frame of 360 × 536): the animal and the hedge
## stand on one line at the foot of the room, so the large view takes the rest —
## its signs are letters of at least 12 and it covers neither of them.
func test_staand_het_bord_is_groot_en_vrij() -> void:
	for geval in [[4, 4, 1], [4, 4, 4], [8, 5, 3], [8, 5, 4]]:
		await _telefoon_op()
		_wereld(int(geval[0]), int(geval[1]), int(geval[2]), true)
		var wat := "groep %d dag %d" % [int(geval[1]), int(geval[2])]
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		await _wacht(0.3)
		Hits.plaats()
		waar(Ui.staand(), "%s: het kader is een staande telefoon" % wat)
		var bord := Hits.rect_van(BORD)
		var u := minf(bord.size.x / PoortjesBord.BREED, bord.size.y / PoortjesBord.hoogte(_beurt()))
		waar(u * 0.8 >= 12.0, "%s: een poortbordje is te lezen (letter %.1f)" % [wat, u * 0.8])
		waar(Ui.kamer_deel().encloses(bord), "%s: het bord staat in de kamer (%s)" % [wat, str(bord)])
		var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
		var p := Spel.heg_plek()
		waar(dier.size.x > 0.0 and not bord.intersects(dier), "%s: niet over het dier (%s, %s)" % [wat, str(bord), str(dier)])
		waar(not bord.intersects(World.vlak_van(Spel.MODEL, p.x, p.y, 0.0, {})), "%s: niet over de heg" % wat)
		waar(Ui.kamer_deel().encloses(dier), "%s: het dier is heel in beeld (%s)" % [wat, str(dier)])
		await _telefoon_af()
	_bedden_terug()

## The groups at the party table are as large as the table allows, and never
## larger than it is high.
func test_staand_de_groepjes_passen_op_de_tafel() -> void:
	for s in range(1, 11):
		for k in range(1, 11):
			var gr := PoortjesBord.groepen({"band": 5, "start": s, "k": k, "r": 9})
			var b := PoortjesBord.groep_breed(gr, PoortjesBord.BREED - 5.4)
			waar(b * float(gr.size()) <= PoortjesBord.BREED - 5.4 + 0.001, "%d × %d past naast de vlag" % [s, k])
			waar(b / 3.7 * ceilf(float(maxi(k, 9)) / 3.0) <= 2.11, "%d × %d past in de hoogte" % [s, k])
