extends Proef
## De bezorgroute — de postkamer (golf 3, 2026-12-11), headless.
##
## Fase 1: de pure beurt van `RouteBeurt` per groep en per dag — de route, de
## eindtegel, de vier merktegels, de stappen, de afleiders, de strook na een
## dutje en de tekstregels (HOTEL.md §9).

const SPEL := "route"
const Telefoonproef := preload("res://tests/telefoonproef.gd")
const Beurt := preload("res://games/route/beurt.gd")

func _stuk(paren: Array) -> Array:
	var uit: Array = []
	for p in paren:
		uit.append({"r": str(p[0]), "n": int(p[1])})
	return uit

## Elke beurt van `band` voor N = 1 … 8 en 60 dagen.
func _alle(band: int) -> Array:
	var uit: Array = []
	for n in range(1, 9):
		for dag in range(1, 61):
			uit.append(Beurt.maak(n, band, dag))
	return uit

# ------------------------------------------------------------- de sommen

## Groep 4, het voorbeeld van het ontwerp: 3 × (2 ▸ 1 ▴) uitgeschreven.  De kar
## komt 6 opzij en 3 omhoog uit, 9 stappen; de som op de kaart is `3 × 3 =` (geen
## haakjes: die zijn er pas in groep 6); de afleiders zijn de bekende fouten.
func test_groep4_drie_keer_twee_en_een() -> void:
	var stuk := _stuk([["rechts", 2], ["op", 1]])
	var start := Vector2i(1, 7)
	var pad := Beurt.pad_van(start, stuk, 3)
	gelijk(pad.size(), 9, "3 × (2 + 1) = 9 stappen")
	gelijk(pad[pad.size() - 1], Vector2i(7, 4), "de kar staat 6 rechts en 3 omhoog")
	gelijk(Beurt.som(3, stuk), "3 × 3 =", "de som op de tweede kaartregel")
	var liever := Beurt.liever_stappen(3, stuk)
	waar(liever.has(6), "3 + 3 (opgeteld in plaats van keer) staat erbij: %s" % str(liever))
	waar(liever.has(10), "de starttegel meegeteld (10) staat erbij: %s" % str(liever))
	waar(liever.has(12) and liever.has(6), "slips aan beide kanten (6 onder, 12 boven): %s" % str(liever))
	waar(liever.size() >= 3 and liever.size() <= 5, "drie tot vijf afleiders")
	var fout := Beurt.afleiders(start, stuk, 3)
	gelijk(fout[0], Vector2i(5, 5), "één keer te weinig (2 × het stuk)")
	gelijk(fout[1], Vector2i(7, 6), "alleen de pijl opzij drie keer")
	waar(not fout.has(Vector2i(7, 4)), "het doel is geen afleider")

## Groep 5, het voorbeeld: de luskaart 4 × (3 ▸ 2 ▴) = 20 stappen, en met een
## pijl terug 4 × (3 ▸ 2 ▴ 1 ◂) = 24 stappen, maar maar 8 tegels opzij.
func test_groep5_de_luskaart() -> void:
	var stuk := _stuk([["rechts", 3], ["op", 2]])
	var pad := Beurt.pad_van(Vector2i(0, 8), stuk, 4)
	gelijk(pad.size(), 20, "4 × (3 + 2) = 20")
	gelijk(pad[19], Vector2i(12, 0), "de kar staat in de hoek rechtsboven")
	gelijk(Beurt.som(4, stuk), "4 × 5 =", "de som: k keer de stappen van één stuk")
	var terug := _stuk([["rechts", 3], ["op", 2], ["links", 1]])
	var pad2 := Beurt.pad_van(Vector2i(0, 8), terug, 4)
	gelijk(pad2.size(), 24, "4 × (3 + 2 + 1) = 24 stappen")
	gelijk(Beurt.som(4, terug), "4 × 6 =", "de terugpijl telt mee als stappen")
	gelijk(pad2[23], Vector2i(8, 0), "4 × (3 − 1) = 8 tegels opzij")
	var liever := Beurt.liever_stappen(4, terug)
	waar(liever.has(16), "de terugpijl afgetrokken (4 × 4 = 16): %s" % str(liever))
	waar(liever.has(10), "opgeteld (4 + 6 = 10): %s" % str(liever))
	var fout := Beurt.afleiders(Vector2i(0, 8), terug, 4)
	waar(fout.has(Vector2i(6, 2)), "één keer te weinig: %s" % str(fout))

## Groep 3 (alleen de vloer): één keer, twee pijlen, "2 + 3 =".
func test_groep3_een_korte_route() -> void:
	groep3()
	gelijk(State.vloer, 3, "de vloer is groep 3 in deze test")
	gelijk(Beurt.som(1, _stuk([["links", 2], ["neer", 3]])), "2 + 3 =", "geen keer bij k = 1")
	for o in _alle(3):
		gelijk(int(o["k"]), 1, "groep 3 rijdt het stuk één keer")
		gelijk((o["stuk"] as Array).size(), 2, "twee pijlen")
		waar(int(o["stappen"]) >= 3 and int(o["stappen"]) <= 7,
			"groep 3: 3 … 7 stappen (%d)" % int(o["stappen"]))
		gelijk(str(o["som"]).contains("×"), false, "geen keer in groep 3")

# ------------------------------------------------------------- het bereik

func _keur_beurt(o: Dictionary, wat: String) -> void:
	var pad := Beurt.pad(o)
	var start: Vector2i = o["start"]
	gelijk(pad.size(), int(o["stappen"]), "%s: het pad telt de stappen" % wat)
	gelijk(int(o["stappen"]), int(o["k"]) * int(o["per_stuk"]), "%s: T = k · p" % wat)
	waar(Beurt.in_vloer(start), "%s: de start op de vloer" % wat)
	for t in pad:
		if not Beurt.in_vloer(t):
			fout("%s: de kar rijdt van de vloer af (%s)" % [wat, str(t)])
			return
	gelijk(pad[pad.size() - 1], o["eind"], "%s: het pad eindigt op het doel" % wat)
	var doelen: Array = o["doelen"]
	gelijk(doelen.size(), 4, "%s: vier merktegels" % wat)
	var keer := 0
	for i in doelen.size():
		var t: Vector2i = doelen[i]
		waar(Beurt.in_vloer(t) and t != start, "%s: tegel %s op de vloer, niet de start" % [wat, str(t)])
		gelijk(doelen.count(t), 1, "%s: geen tegel twee keer" % wat)
		if t == o["eind"]:
			keer += 1
			gelijk(int(o["goed_i"]), i, "%s: goed_i wijst het doel aan" % wat)
	gelijk(keer, 1, "%s: precies één goede tegel" % wat)
	var liever: Array = o["liever"]
	waar(liever.size() >= 3 and liever.size() <= 5, "%s: drie tot vijf afleiders" % wat)
	waar(not str(o["som"]).contains("("), "%s: geen haakjes in de som (%s)" % [wat, str(o["som"])])
	if int(o["k"]) > 1:
		gelijk(str(o["som"]), "%d × %d =" % [int(o["k"]), int(o["per_stuk"])], "%s: k × p" % wat)
	for l in liever:
		waar(int(l) > 0 and int(l) != int(o["stappen"]) and liever.count(l) == 1,
			"%s: afleider %d" % [wat, int(l)])
	gelijk(str(Ui.mist_tekens(str(o["som"]))), "[]", "%s: de som in de fonts" % wat)

func test_groep4_bereik_voor_n_1_tot_8() -> void:
	var lo := 999
	var hi := 0
	var starten := {}
	var richtingen := {}
	for o in _alle(4):
		_keur_beurt(o, "groep 4 N%d d%d" % [int(o["n"]), int(o["dag"])])
		waar(int(o["k"]) >= 2 and int(o["k"]) <= 4, "groep 4: k 2 … 4")
		gelijk((o["stuk"] as Array).size(), 2, "groep 4: twee pijlen per stuk")
		gelijk(bool(o["lus"]), false, "groep 4: uitgeschreven kaarten")
		gelijk(Beurt.kaarten(o).size(), 2 * int(o["k"]), "groep 4: k × 2 losse kaarten")
		waar(int(o["stuk"][0]["n"]) != int(o["stuk"][1]["n"]), "groep 4: twee verschillende pijlen")
		lo = mini(lo, int(o["stappen"]))
		hi = maxi(hi, int(o["stappen"]))
		starten[o["start"]] = true
		richtingen["%s%s" % [o["stuk"][0]["r"], o["stuk"][1]["r"]]] = true
	waar(lo >= 6 and hi <= 20, "groep 4: 6 … 20 stappen (%d … %d)" % [lo, hi])
	waar(hi >= 16, "groep 4 haalt de grotere tafels (%d)" % hi)
	waar(starten.size() >= 15, "de start verschilt per dag (%d)" % starten.size())
	waar(richtingen.size() >= 6, "alle richtingen komen voor (%d)" % richtingen.size())
	# k groeit met N
	var k1 := 0
	var k8 := 0
	for dag in range(1, 61):
		k1 += int(Beurt.maak(1, 4, dag)["k"])
		k8 += int(Beurt.maak(8, 4, dag)["k"])
	waar(k8 > k1, "meer gasten, vaker het stuk (%d > %d)" % [k8, k1])

func test_groep5_bereik_voor_n_1_tot_8() -> void:
	var lo := 999
	var hi := 0
	var drie := 0
	for o in _alle(5):
		_keur_beurt(o, "groep 5 N%d d%d" % [int(o["n"]), int(o["dag"])])
		waar(int(o["k"]) >= 3 and int(o["k"]) <= 5, "groep 5: k 3 … 5")
		gelijk(bool(o["lus"]), true, "groep 5: één luskaart")
		gelijk(Beurt.kaarten(o).size(), (o["stuk"] as Array).size(), "groep 5: het stuk één keer")
		var stuk: Array = o["stuk"]
		if stuk.size() == 3:
			drie += 1
			gelijk(str(stuk[2]["r"]), str(Beurt.TEGEN[str(stuk[0]["r"])]), "de derde pijl gaat terug")
			waar(int(stuk[2]["n"]) < int(stuk[0]["n"]), "terug is korter dan heen")
		lo = mini(lo, int(o["stappen"]))
		hi = maxi(hi, int(o["stappen"]))
	waar(lo >= 9 and hi <= 60, "groep 5: 9 … 60 stappen (%d … %d)" % [lo, hi])
	waar(hi >= 40, "groep 5 haalt de veertig (%d)" % hi)
	waar(drie > 240 and drie < 470, "groep 5: meestal een pijl terug (%d van 480)" % drie)

func test_dezelfde_dag_dezelfde_route() -> void:
	for band in [3, 4, 5]:
		for n in [1, 4, 8]:
			for dag in [1, 7, 33]:
				gelijk(str(Beurt.maak(n, band, dag)), str(Beurt.maak(n, band, dag)),
					"groep %d N%d dag %d: dezelfde beurt" % [band, n, dag])
	waar(str(Beurt.maak(4, 4, 1)) != str(Beurt.maak(4, 4, 2)), "een andere dag, een andere route")
	gelijk(int(Beurt.maak(0, 4, 3)["n"]), 1, "N wordt 1 … 8")
	gelijk(int(Beurt.maak(20, 5, 3)["n"]), 8, "N wordt 1 … 8")

## Na een dutje: dezelfde eindtegel, drie nieuwe foute tegels waar de vloer ze
## heeft, elke keer dezelfde (herladen), en nooit de start.
func test_na_een_dutje_nieuwe_foute_tegels() -> void:
	var nieuw := 0
	for band in [4, 5]:
		for n in [2, 6]:
			for dag in range(1, 21):
				var o := Beurt.maak(n, band, dag)
				gelijk(str(Beurt.doelen_na_dutje(o, 0)), str(o["doelen"]), "wissel 0 = de eigen strook")
				for w in [1, 2]:
					var d := Beurt.doelen_na_dutje(o, w)
					gelijk(d.size(), 4, "vier tegels na een dutje")
					gelijk(d.count(o["eind"]), 1, "het doel blijft")
					for t in d:
						waar(Beurt.in_vloer(t) and t != o["start"] and d.count(t) == 1,
							"na een dutje: %s" % str(t))
					gelijk(str(d), str(Beurt.doelen_na_dutje(o, w)), "dezelfde na herladen")
					var oud := 0
					for t in d:
						if (o["fout"] as Array).has(t):
							oud += 1
					if oud == 0:
						nieuw += 1
	waar(nieuw >= 70, "meestal drie nieuwe foute tegels (%d van 80)" % nieuw)

## Blind check 2026-12-11: the steps answer was always the 2nd button (groep 4)
## — `t + 1` and `t + p` above, `k + p` below.  Now the strip is spread and the
## slips stand on both sides: over N 1..8 × 60 days the right answer is on each
## of the four places in 10–45 % of the turns (built as `spel.gd` builds it).
func test_plek_van_het_antwoord_wisselt() -> void:
	for band in [4, 5]:
		var plek := [0, 0, 0, 0]
		var onder := 0
		for o in _alle(band):
			var t := int(o["stappen"])
			var st := Afleiders.vier(t, Spel.stappen_zaad(int(o["dag"])),
				{"liever": o["liever"], "min": 1, "max": 99, "spreid": true})
			gelijk(st.count(t), 1, "groep %d: precies één goed" % band)
			plek[st.find(t)] += 1
			for l in o["liever"]:
				if int(l) < t:
					onder += 1
					break
		print("  stappen, plek van goed, groep %d: %s" % [band, str(plek)])
		for p in 4:
			var deel := float(plek[p]) / 480.0
			waar(deel >= 0.10 and deel <= 0.45, "groep %d: plek %d in %d van 480 (%s)" % [band, p + 1, plek[p], str(plek)])
		waar(onder == 480, "groep %d: altijd een slip onder het antwoord (%d)" % [band, onder])

func _afstand(a: Vector2i, t: Vector2i) -> int:
	return absi(t.x - a.x) + absi(t.y - a.y)

## Blind check 2026-12-11: "tap the mark furthest from the cart" won 65 % in
## groep 4.  Now each turn draws how many wrong marks lie further than the goal
## (`verder`); a goal in a corner of the floor is still the furthest.  Neither
## "the furthest" nor "the nearest" wins more than 35 % (chance: 25 %).
func test_het_doel_is_niet_steeds_de_verste_tegel() -> void:
	for band in [4, 5]:
		var verst := 0
		var naast := 0
		for o in _alle(band):
			var s: Vector2i = o["start"]
			var d := _afstand(s, o["eind"])
			var meer := 0
			var minder := 0
			for t in o["fout"]:
				if _afstand(s, t) > d:
					meer += 1
				elif _afstand(s, t) < d:
					minder += 1
			if minder == 3:
				verst += 1
			if meer == 3:
				naast += 1
		print("  doel het verst: groep %d %d van 480, het dichtst %d" % [band, verst, naast])
		waar(verst <= 168, "groep %d: het doel is niet vaak de verste tegel (%d van 480)" % [band, verst])
		waar(naast <= 168, "groep %d: ook niet vaak de dichtste (%d van 480)" % [band, naast])

## Review 2026-12-11: `maak(N, band, dag)` alone gave the same route all day.  The
## turn number of the day is in the seed; the same number gives the same route.
func test_een_tweede_beurt_op_een_dag_is_een_andere_route() -> void:
	var anders := 0
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 21):
				var a := Beurt.maak(n, band, dag, 0)
				gelijk(str(Beurt.maak(n, band, dag)), str(a), "zonder nummer: beurt 0")
				gelijk(str(Beurt.maak(n, band, dag, 1)), str(Beurt.maak(n, band, dag, 1)), "zelfde nummer, zelfde route")
				if str(a["doelen"]) != str(Beurt.maak(n, band, dag, 1)["doelen"]):
					anders += 1
	waar(anders >= 300, "de tweede beurt rijdt een andere route (%d van 320)" % anders)

# ------------------------------------------------------------- de tekst

func test_zinnen_volgen_de_tekstregels() -> void:
	for zin in Beurt.vragen():
		waar(Ui.keur_regel(SPEL, zin), "keur_regel: %s" % zin)
	for icoon in [Beurt.ICOON, Beurt.ICOON_STAP, Beurt.ICOON_RIJ, Beurt.ICOON_AF]:
		for zin in Beurt.vragen():
			var heel := "%s %s" % [icoon, zin]
			waar(heel.split(" ", false).size() <= 8 and heel.length() <= 40,
				"met het pictogram: %s" % heel)
	var alles: Array = Beurt.zinnen() + [Beurt.ICOON, Beurt.ICOON_STAP, Beurt.ICOON_RIJ,
		Beurt.ICOON_AF, Beurt.ICOON_KNOP, "%s %s" % [Beurt.ICOON_KNOP, Beurt.KNOP]]
	for m in Beurt.MERKEN:
		alles.append("%s %s" % [m["icoon"], m["tekst"]])
	for zin in alles:
		gelijk(str(Ui.mist_tekens(str(zin))), "[]", "elk teken in de fonts: %s" % zin)
		for woord in ["fout", "nee", "jammer", "snel"]:
			waar(not str(zin).to_lower().contains(woord), "%s: niets straffends (%s)" % [zin, woord])
	gelijk(Beurt.T_WAAR, "Waar komt de postkar uit?", "de kaartzin uit het ontwerp")
	# review 2026-12-11: gevraagd als de kar al stilstaat (verleden tijd), en
	# "samen" (alle stappen) — niet "hoe ver van de start"
	gelijk(Beurt.T_STAP, "Hoeveel stappen reed de kar samen?", "de tweede kaartzin")
	waar(Ui.keur_taak(SPEL, Beurt.TAAK), "het briefje heeft ≤ 6 woorden")
	var ks := Beurt.keuzes(Beurt.maak(3, 4, 5)["doelen"])
	gelijk(ks.size(), 4, "vier knoppen")
	for k in ks:
		waar(str(k["icoon"]) != "" and str(k["tekst"]) != "", "pictogram en woord op elke knop")

# =================================================== fase 2: het spel zelf

const KAMER := "postkamer"
const KAART := "ro_kaart"
const STROOK := "ro_kaart_keuzes"
const PLAN := "ro_plan"
const MAT := "ro_mat"
const RUST := "rust_ro_mat"
const Modellen := preload("res://games/route/modellen.gd")
const Spel := preload("res://games/route/spel.gd")
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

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
	State.s["kunnen"] = band - 1 if band > 0 else 5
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

func _strook() -> Array[String]:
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
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook())])
		return false
	(k as BaseButton).pressed.emit()
	return true

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _spel() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _plan() -> RouteKaart:
	return _knoop(PLAN) as RouteKaart

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _wacht_op_stap(stap: String, max_s := 15.0) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while str(_stand().get("stap", "")) != stap and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await boom.process_frame

## The button name of the mark on the right tile (`goed`) or of a wrong one.
func _merk(goed: bool) -> String:
	var sp := _spel()
	if sp == null:
		return ""
	var b: Dictionary = sp.beurt()
	var doelen: Array = sp.doelen()
	for i in doelen.size():
		if (doelen[i] == b["eind"]) == goed:
			return "K" + str(Beurt.MERKEN[i]["id"])
	return ""

## The strip's button that is not `goed`.
func _fout_getal(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt route")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De bezorgroute", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in de postkamer")
	gelijk(bool(d.get("stub", true)), false, "speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("rust", "")), RUST, "de ingang hangt aan de rustende mat")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON_KNOP, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label")
	waar((d.get("modellen", {}) as Dictionary).has("route_mat"), "het model wordt aangemeld")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen bezorger")
	waar(kan.call({"gasten": [{"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de postkamer")
	var kamer := Rooms.get_kamer(KAMER)
	var vrij := false
	for m in kamer.mijd:
		if int(m["x0"]) <= Spel.MAT_X - 14 and int(m["x1"]) >= Spel.MAT_X + 13 \
				and int(m["z0"]) <= Spel.MAT_Z - 10 and int(m["z1"]) >= Spel.MAT_Z + 9:
			vrij = true
	waar(vrij, "de postkamer houdt de vloer van de mat vrij (mijd)")

## The mat bakes: the cart on its tile, the four flags, the trail; no voxel
## outside the mijd area.
func test_de_mat_bakt() -> void:
	var o := Beurt.maak(5, 4, 3)
	var merken: Array = []
	for t in o["doelen"]:
		merken.append([t.x, t.y])
	var spoor: Array = []
	for t in Beurt.pad(o):
		spoor.append([t.x, t.y])
	var vox: Array = Modellen.mat({"start": [o["start"].x, o["start"].y],
		"kar": [o["eind"].x, o["eind"].y], "merken": merken, "spoor": spoor})
	waar(vox.size() > 26 * 18, "de mat heeft voxels (%d)" % vox.size())
	var rood := 0
	for v in vox:
		waar(int(v["x"]) >= -14 and int(v["x"]) <= 13 and int(v["z"]) >= -10 and int(v["z"]) <= 9,
			"voxel op de mat")
		if v["k"] == Modellen.KAR:
			rood += 1
	waar(rood >= 4, "de kar staat erop")
	var leeg: Array = Modellen.mat(Spel.RUST_PARAMS)
	waar(leeg.size() < vox.size(), "in rust: geen vlaggen")

## A real nap (the dutje on, its own clock): three different wrong marks, the
## animal sleeps, wakes, and the strip has new wrong tiles.  The large view must
## show the marks where the BUTTONS now put them, and the button whose mark
## lies on the end tile in the picture is the right one (review golf3).
var _t := 1000.0
func test_na_een_echt_dutje_volgt_het_plaatje() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(5, 4, 3)
	_t = 1000.0
	Ui.dutje.aan = true
	Ui.dutje.klok = func() -> float: return _t
	waar(Games.start(SPEL), "het spel start")
	var sp := _spel()
	var b: Dictionary = sp.beurt()
	var fout: Array[String] = []
	for i in (sp.doelen() as Array).size():
		if sp.doelen()[i] != b["eind"]:
			fout.append("K" + str(Beurt.MERKEN[i]["id"]))
	for naam in fout:
		if Ui.dutje.slaapt():
			break
		_t += 3.0
		_druk(naam)
		Ui._mis_vrij(sp._kaart)
	waar(Ui.dutje.slaapt(), "drie fout: het dier slaapt")
	_t += UiDutje.SLAAP_S[0] + 0.1
	Ui._dutje_einde()
	await _wacht(0.1)
	gelijk(Ui.dutje_wissel(Spel.KAART_ID), 1, "nieuwe foute tegels")
	var verwacht: Array = []
	for t in sp.doelen():
		verwacht.append(Spel._paar(t))
	var plan := _plan()
	waar(plan != null, "de mat staat groot in beeld")
	if plan != null:
		gelijk(str(plan.p["merken"]), str(verwacht), "het plaatje toont de merken van de knoppen")
	var goed := _merk(true)
	waar(_strook().has(goed), "het goede merk staat op de strook")
	_druk(goed)
	waar(str(_stand().get("stap", "")) != "waar", "het merk op de eindtegel is goed")
	# `Kaart.klaar()` forgets the nap: the marks must not jump back to the old
	# tiles while the cart drives (review golf3)
	gelijk(int(_stand().get("wissel", 0)), 1, "de beurt onthoudt de merken van na het dutje")
	await _wacht(Spel.SOM_S + Spel.RIJ_EERST + 0.2)
	plan = _plan()
	if plan != null:
		gelijk(str(plan.p["merken"]), str(verwacht), "tijdens het rijden: dezelfde merken")
	Ui.dutje.aan = false
	_af()

func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(5, 4, 3)
	var b := Beurt.maak(5, 4, 3)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in de postkamer")
	gelijk(str(_stand().get("stap", "")), "waar", "eerst: waar komt de kar uit")
	var gast := str(_stand().get("gast", ""))
	var plan := _plan()
	waar(plan != null, "de mat staat groot in beeld")
	if plan != null:
		gelijk((plan.p["kaarten"] as Array).size(), 2 * int(b["k"]), "groep 4: de kaarten uitgeschreven")
		gelijk(bool(plan.p["lus"]), false, "geen luskaart")
		gelijk(int(plan.p["spoor"]), 0, "nog geen spoor")
	gelijk(_strook().size(), 4, "vier merken")
	# a miss: the courier sulks, the cart stays, nothing helps
	var voor := beeld(SPEL)
	_druk(_merk(false))
	waar(is_sip(gast), "de bezorger is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	gelijk(str(_stand().get("stap", "")), "waar", "dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	if plan != null:
		gelijk(str(plan.p["kar"]), str([float(b["start"].x), float(b["start"].y)]), "de kar staat stil")
	gelijk(int(State.s["sterren"]), sterren, "geen ster")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(beeld(SPEL), voor, "niets erbij, niets veranderd na de pauze")
	_druk(_merk(true))
	gelijk(str(_stand().get("stap", "")), "rijden", "goed: de kar rijdt")
	await _wacht_op_stap("stappen", 20.0)
	gelijk(str(_stand().get("stap", "")), "stappen", "dan: hoeveel stappen")
	if plan != null:
		gelijk(str(plan.p["kar"]), str([float(b["eind"].x), float(b["eind"].y)]), "de kar staat op het doel")
		gelijk(int(plan.p["spoor"]), 0, "nog geen telling")
	gelijk(int(State.s["sterren"]), sterren, "nog geen ster")
	var strook := _strook()
	gelijk(strook.size(), 4, "vier getallen")
	waar(strook.has("Kn%d" % int(b["stappen"])), "het goede getal staat erbij")
	var verwacht: Array[String] = []
	for x in Afleiders.vier(int(b["stappen"]), Spel.stappen_zaad(3),
			{"liever": b["liever"], "min": 1, "max": 99, "spreid": true}):
		verwacht.append("Kn%d" % x)
	gelijk(str(strook), str(verwacht), "de strook op het scherm is de gespreide strook")
	_druk(_fout_getal(int(b["stappen"])))
	gelijk(str(_stand().get("stap", "")), "stappen", "een misser: dezelfde vraag")
	gelijk(str(_strook()), str(strook), "dezelfde vier getallen")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_druk("Kn%d" % int(b["stappen"]))
	await _wacht_op_stap("af", 20.0)
	gelijk(str(_stand().get("stap", "")), "af", "de post is bezorgd")
	gelijk(int(_stand().get("tel", 0)), int(b["stappen"]), "het spoor telde alle stappen")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	gelijk(int(_stand().get("missers", 0)), 2, "twee missers geteld")
	# a second turn on the same day rides another route (`beurt_nr`)
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "de beurt telt")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel is dicht")
	waar(Games.start(SPEL), "nog een keer, dezelfde dag")
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt van de dag")
	gelijk(str(_spel().beurt()), str(Beurt.maak(5, 4, 3, 1)), "de route van beurt 1")
	waar(str(_spel().beurt()["doelen"]) != str(b["doelen"]), "een andere route dan de eerste")
	_af()

func test_een_beurt_in_groep_5_en_3() -> void:
	alleen_spellen([SPEL])
	for band in [5, 3]:
		if band == 3:
			groep3()
		var n := 8 if band == 5 else 3
		_op()
		_wereld(n, band, 4)
		var b := Beurt.maak(n, band, 4)
		waar(Games.start(SPEL), "groep %d: het spel start" % band)
		var plan := _plan()
		if plan != null:
			gelijk(bool(plan.p["lus"]), band == 5, "groep %d: luskaart alleen in groep 5" % band)
		_druk(_merk(true))
		await _wacht_op_stap("stappen", 25.0)
		_druk("Kn%d" % int(b["stappen"]))
		await _wacht_op_stap("af", 25.0)
		gelijk(str(_stand().get("stap", "")), "af", "groep %d: af" % band)
		_af()

## Nothing before a right answer, and a missed question comes back UNCHANGED
## after ⬅ Terug, a reload, `Hotel.morgen()`, another band and a guest fewer —
## each through the game's own save path (`stop()` → `ctx.data()` → `start()`),
## for both questions (review golf3: card 2 only after Terug, card 1 only with a
## hand-made save).
const UITGANGEN := ["terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder"]

func _weg_en_terug(stap: String) -> void:
	Games.stop()
	match stap:
		"herladen":
			State.s = JSON.parse_string(JSON.stringify(State.s))
		"een nieuwe dag":
			State.s["dag"] = int(State.s["dag"]) + 1
			World.zet_dag(int(State.s["dag"]))
			Hotel.morgen()
		"een andere band":
			groep3()
			State.s["kunnen"] = 2
		"een gast minder":
			(State.s["gasten"] as Array).pop_back()
			World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "%s: het spel start" % stap)

func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(5, 4, 6)
	var b := Beurt.maak(5, 4, 6)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	_druk(_merk(false))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	var strook := _strook()
	var doelen := str(_spel().doelen())
	for stap in UITGANGEN:
		_weg_en_terug(stap)
		gelijk(str(_stand().get("stap", "")), "waar", "%s: dezelfde vraag" % stap)
		gelijk([int(_stand().get("N", 0)), int(_stand().get("band", 0)), int(_stand().get("dag", 0))],
			[5, 4, 6], "%s: de N, band en dag van de beurt blijven" % stap)
		gelijk(str(_spel().beurt()), str(b), "%s: dezelfde route" % stap)
		gelijk(str(_spel().doelen()), doelen, "%s: dezelfde tegels" % stap)
		gelijk(str(_strook()), str(strook), "%s: dezelfde vier knoppen" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: geen ster" % stap)
	# the second question
	_druk(_merk(true))
	await _wacht_op_stap("stappen", 20.0)
	_druk(_fout_getal(int(b["stappen"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	var getallen := str(_strook())
	for stap in UITGANGEN:
		_weg_en_terug(stap)
		gelijk(str(_stand().get("stap", "")), "stappen", "%s: de stappenvraag komt terug" % stap)
		gelijk(str(_spel().beurt()), str(b), "%s: dezelfde route en som" % stap)
		gelijk(str(_strook()), getallen, "%s: met dezelfde vier getallen" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
	_druk("Kn%d" % int(b["stappen"]))
	await _wacht_op_stap("af", 25.0)
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	_af()

func test_zonder_gasten() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(0, 0)
	Games.start(SPEL)
	await _wacht(Spel.LEEG_S + 0.4)
	waar(Games.actief() != SPEL, "zonder bezorger gaat het spel weer dicht")
	_af()

func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for band in [4, 5]:
		for maat in SCHERMEN:
			var wat := "%s groep %d" % [str(maat), band]
			var vp := SubViewport.new()
			vp.size = maat
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			for _f in 4:
				await boom.process_frame
			_wereld(8, band)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 4:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, "%s vraag" % wat)
			gelijk(_strook().size(), 4, "%s: vier merken" % wat)
			var dbg := Hits.debug()
			var gast := str(_stand().get("gast", ""))
			var dier := World.vlak_van_dier(gast)
			waar(dbg.has(PLAN), "%s: de mat staat groot in beeld" % wat)
			if dbg.has(PLAN):
				var br: Rect2 = dbg[PLAN]["rect"]
				var c := RouteKaart.cellen(_plan().p)
				waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5,
					"%s: een tegel is groot genoeg (%s)" % [wat, str(br)])
				if dier.size.x > 0.0:
					waar(not br.has_point(dier.get_center()),
						"%s: de mat staat niet over de bezorger (%s, %s)" % [wat, str(br), str(dier)])
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := br.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: de mat ligt niet over %s (%s, %s)" % [wat, id, str(br), str(andere)])
			var b := Beurt.maak(8, band, 2)
			_druk(_merk(true))
			await _wacht_op_stap("stappen", 25.0)
			for _f in 3:
				await boom.process_frame
			_keur(kader.size, "%s stappen" % wat)
			_druk("Kn%d" % int(b["stappen"]))
			await _wacht_op_stap("af", 25.0)
			for _f in 3:
				await boom.process_frame
			_keur(kader.size, "%s af" % wat)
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
		var s5_laag := str(id).begins_with(Ui.MIS_WOLK) and kader.y < 300.0
		waar(not bool(d["krap"]) or s5_laag, "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s)" % [wat, id, str(r)])
		if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
			continue
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
	waar(eigen >= 1, "%s: het spel staat op het scherm (%d)" % [wat, eigen])

# ------------------------------------------- R1 met de echte Rekenwacht

const VA_BUDGET := 6

func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[2, 3, true], [1, 4, true], [8, 4, false], [7, 5, false], [8, 5, true]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		if band == 3:
			groep3()
		_op()
		_wereld(n, band, 2)
		Reken.voor_test()
		for _i in Reken.BUDGET_MAX - VA_BUDGET:
			Reken.tik("spel", "test:va")
		var budget_voor := Reken.budget()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := Beurt.maak(n, band, 2)
		var tikken := 0
		if mis:
			_druk(_merk(false))
			tikken += 1
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_druk(_merk(true))
		tikken += 1
		await _wacht_op_stap("stappen", 25.0)
		_druk("Kn%d" % int(b["stappen"]))
		tikken += 1
		await _wacht_op_stap("af", 25.0)
		gelijk(str(_stand().get("stap", "")), "af", "%s: af" % wat)
		var rb := Reken.beurt()
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		print("[VA] route %s: reken=%d spel=%d goed=%d budget=%d->%d" % [wat, r, s,
			int(rb["goed"]), budget_voor, Reken.budget()])
		waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(r, tikken, "%s: elke tik is een antwoord" % wat)
		gelijk(s, 0, "%s: geen spel-tik" % wat)
		waar(int(rb["goed"]) >= 2, "%s: twee goede antwoorden betaalden terug" % wat)
		waar(Reken.budget() > budget_voor, "%s: het budget steeg" % wat)
		_af()

# ------------------------------------------------------- de staande telefoon

## An upright phone (2026-12-22): the mat over the whole width with tiles of
## more than 20, the arrow cards big beside the courier; nothing on top of
## anything, also at the end, where the trail stays lit.
func test_staande_telefoon() -> void:
	for band in [4, 5]:
		for maat in Telefoonproef.SCHERMEN:
			await Telefoonproef.speel(self, SPEL, maat, func() -> void: _wereld(8, band), func(wat: String) -> void:
				var w := "%s groep %d" % [wat, band]
				_keur_telefoon(w)
				var r := Telefoonproef.vak(PLAN)
				_druk(_merk(false))
				await Telefoonproef.frames(6)
				gelijk(Telefoonproef.vak(PLAN), r, "%s: na een misser ligt de mat waar hij lag" % w)
				if band == 5 or maat.y > 700:
					return
				await _wacht(Ui.MIS_PAUZE + 0.1)
				_druk(_merk(true))
				await _wacht_op_stap("stappen", 25.0)
				_druk("Kn%d" % int(Beurt.maak(8, band, 2)["stappen"]))
				await _wacht_op_stap("af", 25.0)
				await Telefoonproef.frames(3)
				_keur_telefoon(w + " af")
				gelijk(int(_plan().p["spoor"]), (_plan().p["pad"] as Array).size(), "%s: het spoor blijft liggen" % w))

func _keur_telefoon(wat: String) -> void:
	var gast := str(_stand().get("gast", ""))
	Telefoonproef.bord_vrij(self, PLAN, gast, wat)
	Telefoonproef.bord_vrij(self, Spel.PIJL_ID, gast, wat)
	var mat := Telefoonproef.vak(PLAN)
	var pijlen := Telefoonproef.vak(Spel.PIJL_ID)
	waar(not Telefoonproef.raakt(mat, pijlen), "%s: de pijlkaarten liggen naast de mat (%s, %s)" % [wat, str(mat), str(pijlen)])
	var cel := mat.size.x / RouteKaart.cellen(_plan().p).x
	waar(cel >= 20.0, "%s: een tegel is te tellen (%.1f px)" % [wat, cel])
	var los := _knoop(Spel.PIJL_ID) as RouteKaart
	waar(los != null, "%s: de pijlen staan er" % wat)
	if los == null:
		return
	var n := (los.p["kaarten"] as Array).size()
	gelijk(n, (_plan().p["kaarten"] as Array).size(), "%s: alle pijlkaarten" % wat)
	for i in n:
		var k := los.kaart_vak(i)
		waar(k.size.x >= 48.0 and k.size.y >= 32.0 and Rect2(Vector2.ZERO, los.size).grow(0.5).encloses(k),
			"%s: pijlkaart %d is groot en ligt op het papier (%s)" % [wat, i, str(k)])
