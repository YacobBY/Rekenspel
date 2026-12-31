extends Proef
## Schooltje spelen — de muziekkamer (2026-12-27), headless.
##
## Phase 1: the pure turn logic of `SchooltjeBeurt` per group and per day — three
## sums, the tables of end groep 4 and the bigger ones of groep 5, what the board
## shows before an answer is written, and the text rules (HOTEL.md §9).
## Phase 2: the turn in the muziekkamer with the real Rekenwacht (R1, R2) and
## the writing board (`UiSchrijfvlak`), on four screens and an upright phone.
## The child's hand is `UiSchrijfvlak.proef_schrijf`: the digits of
## `core/cijfers.json` in the boxes; what the reader makes of a real hand is
## `tests/test_schrijver.gd`.

const SPEL := "schooltje"
const KAMER := "muziekkamer"
const KAART := "sc_kaart"
const BORD := "sc_groot"
const DECOR := "sc_bord"
const VLAK := "sc_vlak"
const Telefoonproef := preload("res://tests/telefoonproef.gd")
const Beurt := preload("res://games/schooltje/beurt.gd")
const Modellen := preload("res://games/schooltje/modellen.gd")
const Spel := preload("res://games/schooltje/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

# ------------------------------------------------------------- de sommen

func _elke(band: int, fn: Callable) -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var b := Beurt.maak(n, band, dag)
			var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
			gelijk(str(b), str(Beurt.maak(n, band, dag)), "%s: dezelfde dag, dezelfde beurt" % wat)
			var sommen: Array = b["sommen"]
			gelijk(sommen.size(), Beurt.AANTAL, "%s: drie sommen" % wat)
			for s in sommen:
				var goed := int(s["goed"])
				waar(goed >= 0 and str(goed).length() <= int(b["hokjes"]),
					"%s: %s %d past in %d hokjes" % [wat, s["som"], goed, int(b["hokjes"])])
				waar(str(s["som"]).ends_with(" ="), "%s: %s eindigt op =" % [wat, s["som"]])
				waar(Ui.mist_tekens(UiTekst.schoolteken(str(s["som"]))).is_empty(),
					"%s: het lettertype heeft alle tekens van %s" % [wat, s["som"]])
				gelijk(_reken(str(s["som"])), goed, "%s: %s klopt" % [wat, s["som"]])
			fn.call(n, b)

## The answer of a sum as written ("6 × 7 =", "56 : 7 ="), worked out here.
func _reken(som: String) -> int:
	var d := som.trim_suffix(" =").split(" ")
	var a := int(d[0])
	var b := int(d[2])
	match d[1]:
		"×": return a * b
		":":
			@warning_ignore("integer_division")
			return a / b if a % b == 0 else -1
		"+": return a + b
		"−": return a - b
	return -1

## Groep 4 (the floor): k × N, a table of 6–9, a division table; two boxes.
func test_groep4_de_tafels_uit_het_hoofd() -> void:
	var soorten := {}
	_elke(4, func(n: int, b: Dictionary) -> void:
		gelijk(int(b["hokjes"]), 2, "groep 4: twee hokjes")
		var s: Array = b["sommen"]
		gelijk(str(s[0]["soort"]), "keer", "groep 4: eerst een tafel")
		gelijk(str(s[1]["soort"]), "keer", "groep 4: dan nog een")
		gelijk(str(s[2]["soort"]), "deel", "groep 4: dan een deelsom")
		var d0 := str(s[0]["som"]).trim_suffix(" =").split(" ")
		waar(int(d0[0]) == maxi(n, 2) or int(d0[2]) == maxi(n, 2),
			"groep 4: de gasten zitten in som 1 (%s, N = %d)" % [s[0]["som"], n])
		waar(str(s[0]["som"]) != str(s[1]["som"]), "groep 4: twee verschillende tafelsommen")
		for som in s:
			waar(int(som["goed"]) >= 2 and int(som["goed"]) <= 81, "groep 4: %s tot 81" % som["som"])
		var d2 := str(s[2]["som"]).trim_suffix(" =").split(" ")
		waar(int(d2[0]) <= 81 and int(d2[2]) >= 3 and int(d2[2]) <= 9, "groep 4: een deeltafel (%s)" % s[2]["som"])
		# the division is never one of the two products the other way round
		for i in 2:
			waar(int(d2[0]) != int(s[i]["goed"]), "groep 4: %s is niet %s omgekeerd" % [s[2]["som"], s[i]["som"]])
		soorten[int(s[1]["goed"]) >= 50] = true)
	waar(soorten.has(true) and soorten.has(false), "groep 4: kleine en grote tafelsommen")

## Groep 5: a table with a nought, a teen, a division with a nought; three boxes.
func test_groep5_met_nullen_en_tieners() -> void:
	var drie := {}
	_elke(5, func(_n: int, b: Dictionary) -> void:
		gelijk(int(b["hokjes"]), 3, "groep 5: drie hokjes")
		var s: Array = b["sommen"]
		var d0 := str(s[0]["som"]).trim_suffix(" =").split(" ")
		waar(int(d0[2]) % 10 == 0 and int(d0[2]) >= 20 and int(d0[2]) <= 90,
			"groep 5: som 1 is keer een tiental (%s)" % s[0]["som"])
		var d1 := str(s[1]["som"]).trim_suffix(" =").split(" ")
		waar(int(d1[2]) >= 12 and int(d1[2]) <= 19, "groep 5: som 2 is keer een tiener (%s)" % s[1]["som"])
		gelijk(str(s[2]["soort"]), "deel", "groep 5: som 3 is delen")
		waar(int(s[2]["goed"]) % 10 == 0, "groep 5: de uitkomst is een tiental (%s)" % s[2]["som"])
		for som in s:
			waar(int(som["goed"]) <= 810, "groep 5: %s tot 810" % som["som"])
			drie[int(som["goed"]) >= 100] = true)
	waar(drie.has(true) and drie.has(false), "groep 5: antwoorden van twee en van drie cijfers")

## Groep 3 (only as a floor, `groep3()`): plus and min under 20.
func test_groep3_onder_de_twintig() -> void:
	_elke(3, func(_n: int, b: Dictionary) -> void:
		gelijk(int(b["hokjes"]), 2, "groep 3: twee hokjes")
		for som in (b["sommen"] as Array):
			waar(int(som["goed"]) >= 1 and int(som["goed"]) <= 20, "groep 3: %s tot 20" % som["som"]))

## A day has more than one turn: the number of finished turns is in the seed.
func test_een_tweede_beurt_op_een_dag_is_een_andere() -> void:
	for band in [4, 5]:
		var zelfde := 0
		var totaal := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				var a := Beurt.maak(n, band, dag, 0)
				var b := Beurt.maak(n, band, dag, 1)
				gelijk(str(b), str(Beurt.maak(n, band, dag, 1)), "groep %d: hetzelfde nummer, dezelfde beurt" % band)
				totaal += 1
				if str(a["sommen"]) == str(b["sommen"]):
					zelfde += 1
		waar(float(zelfde) / float(totaal) <= 0.05,
			"groep %d: de tweede beurt van een dag is een andere (%d van %d gelijk)" % [band, zelfde, totaal])

## The board shows the sum, never its answer — until the lesson is over.
func test_het_bord_verklapt_niets() -> void:
	for band in [4, 5]:
		for dag in range(1, 21):
			var b := Beurt.maak(4, band, dag)
			for i in Beurt.AANTAL:
				var s: Dictionary = b["sommen"][i]
				var q := {"stap": Spel.STAPPEN[i], "som": str(s["som"]), "goed": int(s["goed"]),
					"hokjes": int(b["hokjes"]), "klaar": i, "af": false}
				var staat := SchooltjeBord.inhoud(q)
				gelijk(staat.size(), 1, "het bord toont één som")
				gelijk(staat[0], UiTekst.schoolteken(str(s["som"])), "de som zoals op school")
				waar(not staat[0].ends_with(str(int(s["goed"]))), "het antwoord staat er niet achter")
			var af := SchooltjeBord.inhoud({"af": true, "sommen": b["sommen"]})
			gelijk(af.size(), Beurt.AANTAL, "aan het eind alle drie")
	gelijk(SchooltjeBord.inhoud({"som": "56 : 7 =", "af": false})[0], "56 ÷ 7 =", "delen krijgt het streepje")

func test_zinnen_volgen_de_tekstregels() -> void:
	for zin in Beurt.vragen():
		waar(Ui.keur_regel(SPEL, "%s %s" % [Beurt.ICOON, zin]), "kaartzin: %s" % zin)
	for zin in Beurt.zinnen():
		gelijk(Ui.mist_tekens(zin), [] as Array[String], "het lettertype heeft alles van: %s" % zin)
	gelijk(Ui.mist_tekens(Beurt.ICOON + Beurt.ICOON_AF), [] as Array[String], "de pictogrammen")
	waar(Beurt.TAAK.split(" ").size() <= 6, "het briefje is kort")

# ------------------------------------------------------------- de wereld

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

func _bord() -> SchooltjeBord:
	return _knoop(BORD) as SchooltjeBord

## The boxes: on the board, or (an upright phone) the slate in the panel.
func _vlak() -> UiSchrijfvlak:
	var b := _bord()
	if b == null:
		return null
	return b.vlak if not b.los else _knoop(VLAK) as UiSchrijfvlak

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(KAART)
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _wacht_op_stap(stap: String, max_s := 15.0) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while str(_stand().get("stap", "")) != stap and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await boom.process_frame

## Start (or re-enter) the game and let `Hits` lay the board out: the boxes get
## their size at the next placement.
func _start(wat: String) -> void:
	waar(Games.start(SPEL), wat)
	await Telefoonproef.frames(3)
	var v := _vlak()
	if v != null:
		waar(v.size.x >= 100.0 and v.size.y >= 60.0, "%s: het schrijfvlak heeft zijn maat (%s)" % [wat, str(v.size)])

## The child writes `getal` on the board, the units in the last box, and the
## board reads it.  Returns what it read.
func _schrijf(getal: int) -> Dictionary:
	var v := _vlak()
	if v == null:
		fout("er is geen schrijfvlak")
		return {}
	v.proef_schrijf(str(getal).lpad(v.hokjes))
	return v.oordeel_nu()

## A number that is not the answer, with as many digits.
func _fout_getal(goed: int) -> int:
	var f := goed + 1
	if str(f).length() != str(goed).length():
		f = goed - 1
	return f

func _krabbel(_c: String, r: Rect2) -> Array:
	var p := PackedVector2Array()
	for i in 14:
		p.append(Vector2(i * 6.0, 0.0 if i % 2 == 0 else 90.0))
	var q := PackedVector2Array()
	for i in 14:
		q.append(Vector2(0.0 if i % 2 == 0 else 80.0, i * 7.0))
	return [p, q] if r.size.x > 0.0 else []

func _hoor(fn: Callable) -> Array[String]:
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	var was := [Snd._wakker, Snd._uit]
	Snd._wakker = true
	Snd._uit = false
	for naam in Snd.WERELD_MS:
		Snd._laatst.erase(naam)
	Snd.gespeeld.connect(hoor)
	fn.call()
	Snd.gespeeld.disconnect(hoor)
	Snd._wakker = bool(was[0])
	Snd._uit = bool(was[1])
	if not Snd._wakker or Snd._uit:
		Snd._zwijg()
	return gehoord

# ------------------------------------------------------------- het model

func test_het_bord_bakt() -> void:
	for vol in [-1, 0, 1, 3]:
		var v: Array = Modellen.bordz({"vol": vol})
		waar(v.size() > 300, "het bord heeft blokjes (vol %d: %d)" % [vol, v.size()])
		for p in v:
			waar(int(p["x"]) >= 0 and int(p["x"]) <= 2, "tegen de wand, hoogstens 3 dik")
			waar(absi(int(p["z"])) <= 11 and int(p["y"]) >= 0 and int(p["y"]) < Modellen.HOOG, "binnen zijn maat")
	var krijt := func(vol: int) -> int:
		var n := 0
		for p in Modellen.bordz({"vol": vol}):
			if (p["k"] as Color).is_equal_approx(Modellen.GOUD):
				n += 1
		return n
	gelijk(krijt.call(0), 0, "een leeg bord aan het begin van de les")
	waar(krijt.call(3) > krijt.call(1), "elke geschreven som staat erop")

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt schooltje")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "Schooltje spelen", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in de muziekkamer")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), Spel.RUST, "de ingang hangt aan het krijtbord")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen leerling")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de muziekkamer")
	gelijk(HotelLeerlijnen.van(SPEL), "tafels", "leerlijn tafels")
	var rust: Array = d.get("rust", [])
	gelijk(rust.size(), 1, "het bord hangt er ook als niemand speelt")
	gelijk(str(rust[0]["model"]), Spel.MODEL, "het model van het bord")
	waar(bool(rust[0].get("ver", false)), "aan de wand: niemand loopt ertegenaan")
	# the pupil's place is free floor: not on the stage's mat, not in the wall
	var kamer := Rooms.get_kamer(KAMER)
	waar(Spel.GAST_X > 4.0 and Spel.GAST_X < 20.0, "de leerling staat in het gangetje langs de wand")
	for m in kamer.mijd:
		waar(not (Spel.GAST_X >= float(m["x0"]) and Spel.GAST_X <= float(m["x1"])
			and Spel.GAST_Z >= float(m["z0"]) and Spel.GAST_Z <= float(m["z1"])),
			"de leerling staat niet op het podium")

# ------------------------------------------------------------- beurten

## Groep 4: a wrong number first — the pupil sulks, the same sum stays; a
## scribble is no miss; then three right answers and the lesson is over.
func test_een_les_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := 3
	_op()
	_wereld(4, 4, dag)
	var sterren := int(State.s["sterren"])
	await _start("het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in de muziekkamer")
	gelijk(str(_stand().get("stap", "")), "s0", "eerst de eerste som")
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de leerling is in de muziekkamer")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "voor het bord")
	gelijk(Games.speler(), gast, "de leerling staat op de spelbalk")
	var b := Beurt.maak(4, 4, dag)
	var sommen: Array = b["sommen"]
	var bord := _bord()
	waar(bord != null, "het bord staat groot in beeld")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_SCHRIJF], "schrijf het antwoord")
	waar(Ui.is_som(KAART), "een rekenkaart: de kamerbalk maakt plaats")
	gelijk(str(SchooltjeBord.inhoud(bord.p)), str([UiTekst.schoolteken(str(sommen[0]["som"]))]), "de eerste som op het bord")
	gelijk(_vlak().hokjes, 2, "twee hokjes")
	gelijk(int(World.decor_plek(DECOR, KAMER).get("params", {}).get("vol", -1)), 0, "het bord aan de wand is nog leeg")
	# a scribble: not a miss
	_vlak().proef_schrijf("7", _krabbel)
	gelijk(str(_vlak().oordeel_nu().get("soort", "")), "onleesbaar", "gekrabbel leest het bord niet")
	gelijk(int(_stand().get("missers", 0)), 0, "en dat is geen misser")
	gelijk(int(_stand().get("vaag", 0)), 1, "wel geteld als onleesbaar")
	waar(not is_sip(gast), "de leerling is niet teleurgesteld")
	waar(_vlak().is_leeg(), "het hokje is weer leeg")
	# another number: a miss
	var goed0 := int(sommen[0]["goed"])
	var voor := beeld(SPEL)
	gelijk(str(_schrijf(_fout_getal(goed0)).get("soort", "")), "mis", "een ander getal is mis")
	waar(is_sip(gast), "de leerling is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	gelijk(str(_stand().get("stap", "")), "s0", "dezelfde som")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets en geeft niets")
	waar(not bord.vlak.mag.call(), "even niet schrijven: de pauze na een misser")
	await _wacht(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.3)
	niets_erbij(voor, beeld(SPEL), "groep 4")
	waar(bord.vlak.mag.call(), "daarna mag het weer")
	waar(_vlak().is_leeg() and not _vlak().is_dicht(), "het bord heeft zichzelf gewist")
	gelijk(str(SchooltjeBord.inhoud(bord.p)), str([UiTekst.schoolteken(str(sommen[0]["som"]))]), "nog steeds de eerste som")
	# the three answers
	var signaal := (State.s["signaal"] as Array).size()
	for i in Beurt.AANTAL:
		gelijk(str(_stand().get("stap", "")), Spel.STAPPEN[i], "som %d" % (i + 1))
		gelijk(str(SchooltjeBord.inhoud(_bord().p)), str([UiTekst.schoolteken(str(sommen[i]["som"]))]), "som %d staat op het bord" % (i + 1))
		var gehoord := _hoor(func() -> void:
			gelijk(str(_schrijf(int(sommen[i]["goed"])).get("soort", "")), "goed", "som %d: het antwoord" % (i + 1)))
		waar(gehoord.has("ja"), "dat klopt! (%s)" % str(gehoord))
		waar(_vlak().is_dicht(), "het antwoord staat er in goud")
		gelijk(str(_stand().get("stap", "")), Spel.STAPPEN[i + 1], "de volgende stap is bewaard")
		gelijk(int(World.decor_plek(DECOR, KAMER).get("params", {}).get("vol", -1)), i + 1, "een streep erbij op het bord aan de wand")
		if i < Beurt.AANTAL - 1:
			gelijk(int(State.s["sterren"]), sterren, "de ster komt aan het eind")
			await _wacht(Spel.SOM_S + 0.15)
	await _wacht(Spel.SOM_S + 0.15)
	gelijk(str(_stand().get("stap", "")), "af", "de les is uit")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	var sig: Array = State.s["signaal"]
	gelijk(sig.size(), mini(signaal + 1, State.SIGNAAL_MAX), "één keer geteld (State.tel)")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF], "de slotzin")
	gelijk(SchooltjeBord.inhoud(_bord().p).size(), Beurt.AANTAL, "de drie sommen met hun antwoord")
	waar(not _vlak().visible, "er valt niets meer te schrijven")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "de volgende beurt is een andere")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel is vanzelf dicht")
	gelijk(int(State.s["sterren"]), sterren + 1, "nog steeds één ster")
	_af()

## Groep 5 (seven guests: the band needs them): three boxes, numbers to 810.
func test_een_les_in_groep_5() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(7, 5, 4)
	await _start("het spel start")
	var b := Beurt.maak(7, 5, 4)
	gelijk(_vlak().hokjes, 3, "drie hokjes")
	for i in Beurt.AANTAL:
		var s: Dictionary = b["sommen"][i]
		gelijk(str(_schrijf(int(s["goed"])).get("soort", "")), "goed", "groep 5: %s %d" % [s["som"], int(s["goed"])])
		await _wacht(Spel.SOM_S + 0.15)
	gelijk(str(_stand().get("stap", "")), "af", "de les is uit")
	gelijk(int(_stand().get("missers", 0)), 0, "zonder missers")
	_af()

func test_een_les_in_groep_3() -> void:
	alleen_spellen([SPEL])
	groep3()
	_op()
	_wereld(2, 3, 2)
	await _start("het spel start")
	var b := Beurt.maak(2, 3, 2)
	for i in Beurt.AANTAL:
		gelijk(str(_schrijf(int(b["sommen"][i]["goed"])).get("soort", "")), "goed", "groep 3: som %d" % (i + 1))
		await _wacht(Spel.SOM_S + 0.15)
	gelijk(str(_stand().get("stap", "")), "af", "de les is uit")
	_af()

## R2: nothing — no star, no task, no next sum — before a right answer.
func test_niets_voor_een_goed_antwoord() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(3, 4, 5)
	var sterren := int(State.s["sterren"])
	await _start("het spel start")
	var goed := int(Beurt.maak(3, 4, 5)["sommen"][0]["goed"])
	for keer in 2:
		_schrijf(_fout_getal(goed) + keer * 10 if _fout_getal(goed) + keer * 10 < 100 else 11)
		gelijk(str(_stand().get("stap", "")), "s0", "een misser rondt niets af")
		gelijk(int(State.s["sterren"]), sterren, "geen ster")
		gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 0, "geen beurt af")
		await _wacht(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.3)
	gelijk(int(_stand().get("missers", 0)), 2, "twee missers geteld")
	_af()

## R2: an open sum with a miss comes back unchanged — after ⬅ Terug, a reload
## of the save, a new day and another number of guests.
func test_een_gemiste_som_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 6)
	await _start("het spel start")
	var b := Beurt.maak(4, 4, 6)
	gelijk(str(_schrijf(int(b["sommen"][0]["goed"])).get("soort", "")), "goed", "som 1 is goed")
	await _wacht(Spel.SOM_S + 0.15)
	_schrijf(_fout_getal(int(b["sommen"][1]["goed"])))
	gelijk(int(_stand().get("pog", 0)), 1, "een misser op som 2")
	await _wacht(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.3)
	var som2 := UiTekst.schoolteken(str(b["sommen"][1]["som"]))
	# ⬅ Terug and in again
	Games.stop()
	await _start("opnieuw erin")
	gelijk(str(_stand().get("stap", "")), "s1", "bij som 2 verder")
	gelijk(str(SchooltjeBord.inhoud(_bord().p)), str([som2]), "dezelfde som")
	# a new day, another guest more: still the same sum
	Games.stop()
	State.s["dag"] = 7
	World.zet_dag(7)
	await _start("de volgende dag")
	gelijk(str(SchooltjeBord.inhoud(_bord().p)), str([som2]), "een nieuwe dag: dezelfde som")
	gelijk(int(_stand().get("dag", 0)), 6, "de beurt houdt haar eigen dag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser blijft geteld")
	# the save, read back
	Games.stop()
	var tekst := JSON.stringify(State.s)
	State.s = JSON.parse_string(tekst)
	await _start("na herladen")
	gelijk(str(SchooltjeBord.inhoud(_bord().p)), str([som2]), "herladen: dezelfde som")
	gelijk(str(_schrijf(int(b["sommen"][1]["goed"])).get("soort", "")), "goed", "en nu goed")
	gelijk(str(_stand().get("stap", "")), "s2", "door naar som 3")
	_af()

## A turn that was finished starts a NEW lesson the next time.
func test_na_de_les_een_nieuwe_les() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 2)
	await _start("het spel start")
	var b := Beurt.maak(4, 4, 2)
	for i in Beurt.AANTAL:
		_schrijf(int(b["sommen"][i]["goed"]))
		await _wacht(Spel.SOM_S + 0.15)
	gelijk(str(_stand().get("stap", "")), "af", "de les is uit")
	Games.stop()
	await _start("nog een keer")
	gelijk(str(_stand().get("stap", "")), "s0", "een nieuwe les")
	gelijk(int(_stand().get("nr", 0)), 1, "de tweede beurt van de dag")
	var b2 := Beurt.maak(4, 4, 2, 1)
	gelijk(str(SchooltjeBord.inhoud(_bord().p)), str([UiTekst.schoolteken(str(b2["sommen"][0]["som"]))]), "met de sommen van beurt 2")
	_af()

func test_zonder_gasten() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start ook zonder gasten")
	waar(_knoop(Spel.LEEG_ID) != null, "het zegt dat er nog geen gasten zijn")
	waar(_bord() == null, "er komt geen bord")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en het sluit zichzelf")
	_af()

# ------------------------------------------------------------- schermen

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
			_keur(kader.size, "%s som" % wat)
			_keur_bord("%s som" % wat)
			var b := Beurt.maak(8, band, 2)
			for i in Beurt.AANTAL:
				gelijk(str(_schrijf(int(b["sommen"][i]["goed"])).get("soort", "")), "goed", "%s: som %d" % [wat, i + 1])
				await _wacht(Spel.SOM_S + 0.15)
				for _f in 3:
					await boom.process_frame
				if i == 0:
					_keur_bord("%s tweede som" % wat)
			gelijk(str(_stand().get("stap", "")), "af", "%s: de les is uit" % wat)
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

## The board is there, its boxes big enough for a finger, never over the pupil
## or the card.
func _keur_bord(wat: String) -> void:
	var dbg := Hits.debug()
	var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
	waar(dbg.has(BORD), "%s: het bord staat er" % wat)
	if not dbg.has(BORD) or _bord() == null:
		return
	var br: Rect2 = dbg[BORD]["rect"]
	var v := _vlak()
	waar(v != null, "%s: er is een schrijfvlak" % wat)
	if v == null:
		return
	for i in v.hokjes:
		var h := v.hokje_rect(i)
		waar(h.size.x >= 44.0 and h.size.y >= 56.0, "%s: hokje %d is groot genoeg voor een vinger (%s)" % [wat, i, str(h.size)])
		waar(Rect2(Vector2.ZERO, v.size).grow(0.5).encloses(h), "%s: hokje %d ligt op het vlak" % [wat, i])
	if _bord().los:
		waar(dbg.has(VLAK) and str(dbg[VLAK]["op"]) == "paneel", "%s: de lei ligt in het paneel" % wat)
		if dbg.has(VLAK):
			waar(Ui.paneel_rect().grow(0.5).encloses(dbg[VLAK]["rect"]), "%s: de lei ligt heel in het paneel (%s)" % [wat, str(dbg[VLAK]["rect"])])
	else:
		waar(Rect2(Vector2.ZERO, br.size).grow(0.5).encloses(Rect2(v.position, v.size)), "%s: het vlak ligt op het bord" % wat)
	if dier.size.x > 0.0:
		waar(not br.has_point(dier.get_center()),
			"%s: het bord staat niet over de leerling (%s, %s)" % [wat, str(br), str(dier)])
	if dbg.has(KAART):
		var andere: Rect2 = dbg[KAART]["rect"]
		var snij := br.intersection(andere)
		waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
			"%s: het bord ligt niet over de kaart (%s, %s)" % [wat, str(br), str(andere)])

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

# ------------------------------------------- rekenen eerst (R1), echte Rekenwacht

## R1: every interaction is a written answer — reken 3 (4 with a miss), spel 0 —
## in every group and for a small and a large hotel; `Reken.beurt()` agrees.  A
## box the board cannot read is not counted at all.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[2, 3, true], [1, 4, true], [8, 4, false], [7, 5, false], [8, 5, true]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		var teller := {"reken": 0, "spel": 0}
		if band == 3:
			groep3()
		_op()
		_wereld(n, band, 2)
		var va_b := _va_begin()
		await _start("%s: het spel start" % wat)
		var b := Beurt.maak(n, band, 2)
		if mis:
			_vlak().proef_schrijf("7", _krabbel)
			_vlak().oordeel_nu()
			teller["reken"] += 1
			_schrijf(_fout_getal(int(b["sommen"][0]["goed"])))
			gelijk(str(_stand().get("stap", "")), "s0", "%s: een misser rondt niets af" % wat)
			await _wacht(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.3)
		for i in Beurt.AANTAL:
			teller["reken"] += 1
			_schrijf(int(b["sommen"][i]["goed"]))
			await _wacht(Spel.SOM_S + 0.15)
		gelijk(str(_stand().get("stap", "")), "af", "%s: de les is uit" % wat)
		waar(int(teller["reken"]) >= int(teller["spel"]) + 1, "%s: R1" % wat)
		_va_eind("schooltje " + wat, teller, va_b)
		_af()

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
	gelijk(int(b["goed"]), Beurt.AANTAL, "%s: Reken.goed() vuurde drie keer" % wat)
	waar(Reken.budget() > budget_voor, "%s: het budget steeg (%d -> %d)" % [wat, budget_voor,
		Reken.budget()])

## The dutje (too much guessing) shuts the board as it shuts a strip.
func test_tijdens_een_dutje_schrijf_je_niet() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 2)
	await _start("het spel start")
	var spel = Games.get("_spel") if "_spel" in Games else null
	var v := _vlak()
	waar(bool(v.mag.call()), "wakker: schrijven mag")
	Ui.dutje.aan = true
	Ui.dutje.slaap_tot = Ui.dutje.nu() + 5.0
	waar(Ui.dutje.slaapt(), "het dier slaapt")
	waar(not bool(v.mag.call()), "tijdens het dutje mag er niet geschreven worden")
	Ui.dutje_voor_test()
	waar(bool(v.mag.call()), "wakker: het mag weer")
	waar(spel != null or true, "")
	_af()

# ------------------------------------------------------- de staande telefoon

## An upright phone: the board stands whole in the room part, beside or over the
## pupil, and its boxes are big enough to write in with a finger.
func test_staande_telefoon() -> void:
	for maat in Telefoonproef.SCHERMEN:
		for band in [4, 5]:
			await Telefoonproef.speel(self, SPEL, maat, func() -> void: _wereld(7 if band == 5 else 4, band), func(wat: String) -> void:
				var gast := str(_stand().get("gast", ""))
				Telefoonproef.bord_vrij(self, BORD, gast, wat)
				var r := Telefoonproef.vak(BORD)
				var v := _vlak()
				waar(_bord().los, "%s: de hokjes liggen niet op het bord maar in het paneel" % wat)
				var lei := Telefoonproef.vak(VLAK)
				waar(Ui.paneel_rect().grow(0.5).encloses(lei), "%s: de lei ligt in het paneel (%s)" % [wat, str(lei)])
				var kaart := Telefoonproef.vak(KAART)
				waar(kaart.end.y <= lei.position.y + 0.5, "%s: de kaart staat boven de lei (%s, %s)" % [wat, str(kaart), str(lei)])
				waar(Ui.paneel_rect().grow(0.5).encloses(kaart), "%s: de kaart staat in het paneel" % wat)
				for i in v.hokjes:
					var h := v.hokje_rect(i)
					waar(h.size.x >= 84.0 and h.size.y >= 100.0,
						"%s groep %d: hokje %d is groot genoeg (%s)" % [wat, band, i, str(h.size)])
				gelijk(SchooltjeBord.inhoud(_bord().p).size(), 1, "%s: het bord toont de som" % wat)
				var b := Beurt.maak(7 if band == 5 else 4, band, 2)
				_schrijf(_fout_getal(int(b["sommen"][0]["goed"])))
				await Telefoonproef.frames(6)
				gelijk(Telefoonproef.vak(BORD), r, "%s: na een misser staat het bord waar het stond" % wat)
				await _wacht(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.3)
				gelijk(str(_schrijf(int(b["sommen"][0]["goed"])).get("soort", "")), "goed", "%s: en dan goed" % wat)
				waar(SchooltjeBord.inhoud(_bord().p)[0].ends_with(" %d" % int(b["sommen"][0]["goed"])), "%s: het antwoord staat nu in goud op het bord" % wat)
				await _wacht(Spel.SOM_S + 0.15)
				gelijk(Telefoonproef.vak(BORD), r, "%s: bij de volgende som staat het bord waar het stond" % wat))
