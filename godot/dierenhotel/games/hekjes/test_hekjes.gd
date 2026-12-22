extends Proef
## Hekjes om de aardbeien — de kas (2026-11-19), headless.
##
## The beds of `HekjesBeurt` per group and per day, the fence order, the text
## rules (HOTEL.md §9), the voxel bed and the big plan, the registration and
## the resting bed, and whole turns driven the way a child drives them: an
## answer is a `pressed` on a button of the real strip under the card.  Only
## the pure turn logic in `beurt.gd` is called directly.

const SPEL := "hekjes"
const KAMER := "kas"
const KAART := "hk_kaart"
const STROOK := "hk_kaart_keuzes"
const PLAN := "hk_plan"
const BAK := "hk_bak"
const RUST := "rust_hk_bak"
const LEKKER := "hk_lekker"
const LEEG := "hk_leeg"
const TAG_A := "hk_maat_a"
const TAG_B := "hk_maat_b"
const Telefoonproef := preload("res://tests/telefoonproef.gd")
const Beurt := preload("res://games/hekjes/beurt.gd")
const Modellen := preload("res://games/hekjes/modellen.gd")
const Spel := preload("res://games/hekjes/spel.gd")
const Raad := preload("res://tests/strookraad.gd")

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

## `n` guests from the pool (boef, muis, wolkje the rabbit, vlam, gerrit, pip,
## knor the pig, vlok), the first ones in a real bed; `kunnen` lifts the
## adaptive cap so the band really is the band the test asks for.  The save is
## never written: `start_gekozen()` is not called, except in the reload test.
func _wereld(n: int, band: int, dag := 2) -> Array:
	State.nieuw_spel()
	State.s["taken"] = []
	# the band's ceiling: N decides up to `kunnen` + 1 (`State.band`)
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
		# a groep-3 setup lowers the band floor for this test (`State.BAND_MIN`)
		State.vloer = mini(State.BAND_MIN, band)
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

## The first day (from 1) on which `n` guests in group `band` get a bed of
## `a` tiles long.
func _dag_voor(n: int, band: int, a: int) -> int:
	for dag in range(1, 200):
		if int(Beurt.maak(n, band, dag)["a"]) == a:
			return dag
	fout("geen dag met a = %d voor %d gasten in groep %d" % [a, n, band])
	return 1

## The first day (from 1) on which `n` guests in group `band` get a bed of
## exactly `a` × `b` tiles (the bed comes from the day since 2026-12-11).
func _dag_met(n: int, band: int, a: int, b: int) -> int:
	for dag in range(1, 400):
		var bak := Beurt.maak(n, band, dag)
		if int(bak["a"]) == a and int(bak["b"]) == b:
			return dag
	fout("geen dag met %d × %d voor %d gasten in groep %d" % [a, b, n, band])
	return 1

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

## One number on the real strip under the card.
func _kies(getal: int) -> bool:
	return _druk("Kn%d" % getal)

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

## The four buttons the card shows for `goed` in step `stap` of a turn on `dag`
## (`spel.gd::_kaart_neer`: min 1, max 99, the turn's own seed).
func _vier_knoppen(goed: int, liever: Array, stap: String, dag: int) -> Array[String]:
	var uit: Array[String] = []
	var zaad := (hash(KAART + stap) % 100003) + dag * 17
	for v in Afleiders.vier(goed, zaad, {"min": 1, "max": 99, "liever": liever}):
		uit.append("Kn%d" % v)
	return uit

## A button on the strip that is not the answer — the first known mistake
## (`liever`) when it is there.
func _foute_knop(goed: int, liever: Array = []) -> String:
	for l in liever:
		if _strook().has("Kn%d" % int(l)):
			return "Kn%d" % int(l)
	for k in _strook():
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

func _bak() -> Dictionary:
	return World.decor_plek(BAK, KAMER)

func _plan() -> HekjesPlan:
	return _knoop(PLAN) as HekjesPlan

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## Frames run until the turn is at step `stap`, or `max_s` passed.
func _wacht_op_stap(stap: String, max_s := 12.0) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while str(_stand().get("stap", "")) != stap and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await boom.process_frame

## Everything the band plays while `fn` runs and for `s` seconds after it: the
## band is woken for it (tests run with it asleep) and put back after.
func _hoor(s: float, fn: Callable) -> Array[String]:
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	var was := [Snd._wakker, Snd._uit]
	Snd._wakker = true
	Snd._uit = false
	for naam in Snd.WERELD_MS:
		Snd._laatst.erase(naam)
	Snd.gespeeld.connect(hoor)
	fn.call()
	if s > 0.0:
		await _wacht(s)
	Snd.gespeeld.disconnect(hoor)
	Snd._wakker = bool(was[0])
	Snd._uit = bool(was[1])
	if not Snd._wakker or Snd._uit:
		Snd._zwijg()
	return gehoord

## Listen until the turn reaches step `stap` (or `max_s` passed).
func _luister_tot(stap: String, max_s: float) -> Array[String]:
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	var was := [Snd._wakker, Snd._uit]
	Snd._wakker = true
	Snd._uit = false
	for naam in Snd.WERELD_MS:
		Snd._laatst.erase(naam)
	Snd.gespeeld.connect(hoor)
	await _wacht_op_stap(stap, max_s)
	Snd.gespeeld.disconnect(hoor)
	Snd._wakker = bool(was[0])
	Snd._uit = bool(was[1])
	if not Snd._wakker or Snd._uit:
		Snd._zwijg()
	return gehoord

# ------------------------------------------------------------- het rekenen

## Every group, N 1..8 and days 1..30: the perimeter is 2a + 2b and the area
## a × b, three distinct wrong answers above zero, the same day gives the same
## bed, and the four numbers hold the answer exactly once.
func _elke(band: int, fn: Callable) -> void:
	for n in range(1, 9):
		for dag in range(1, 31):
			var b := Beurt.maak(n, band, dag)
			var wat := "groep %d, %d gasten, dag %d: %d × %d" % [band, n, dag, int(b["a"]), int(b["b"])]
			gelijk(str(b), str(Beurt.maak(n, band, dag)), "%s: dezelfde dag, dezelfde bak" % wat)
			gelijk(int(b["omtrek"]), 2 * int(b["a"]) + 2 * int(b["b"]), "%s: de omtrek" % wat)
			gelijk(int(b["opp"]), int(b["a"]) * int(b["b"]), "%s: de oppervlakte" % wat)
			waar(int(b["a"]) >= 2 and int(b["a"]) <= 9, "%s: 2 … 9 lang" % wat)
			for sleutel in ["liever_hek", "liever_plant"]:
				var goed := int(b["omtrek"]) if sleutel == "liever_hek" else int(b["opp"])
				var liever: Array = b[sleutel]
				gelijk(liever.size(), 3, "%s: drie afleiders (%s)" % [wat, sleutel])
				for l in liever:
					waar(int(l) != goed and int(l) > 0, "%s: afleider %s naast %d" % [wat, str(l), goed])
				var vier := Afleiders.vier(goed, dag, {"min": 1, "max": 999, "liever": liever})
				gelijk(vier.size(), 4, "%s: vier getallen op de strook" % wat)
				gelijk(vier.count(goed), 1, "%s: het goede getal staat er één keer bij" % wat)
				for l in liever:
					waar(vier.has(int(l)), "%s: de bekende fout %s staat erbij" % [wat, str(l)])
				# audit §0.1: from 20 on, a wrong one ends on the same digit (a ten
				# too few or too many); how often the last digit alone would do is
				# counted in `test_de_strook_is_niet_te_raden`
				if goed >= 20 and band >= 4:
					waar(liever.has(goed - 10) or liever.has(goed + 10),
						"%s: een tien ernaast (%s)" % [wat, str(liever)])
			fn.call(n, b)

## The bed of a new turn comes from the DAY (2026-12-11, audit §0.4): for a fixed
## hotel of 2, 5 and 8 guests, over 30 days, groep 4 and 5 get many beds, never
## the same one every day; a ≥ N (up to 7), b always shorter than a.
func test_de_bak_komt_uit_de_dag() -> void:
	for band in [4, 5]:
		for n in [2, 5, 8]:
			var bakken := {}
			var omtrekken := {}
			for dag in range(1, 31):
				var b := Beurt.maak(n, band, dag)
				var a := int(b["a"])
				var br := int(b["b"])
				var wat := "groep %d, %d gasten, dag %d: %d × %d" % [band, n, dag, a, br]
				waar(a >= Beurt.A_MIN and a <= Beurt.A_MAX, "%s: 4 … 9 lang" % wat)
				waar(a >= mini(n, 7), "%s: N schuift a op" % wat)
				waar(br >= (Beurt.B5_MIN if band == 5 else Beurt.B_MIN) and br <= Beurt.B_MAX,
					"%s: 3 … 6 (groep 5: 4 … 6) breed" % wat)
				waar(br < a, "%s: lang boven, kort links" % wat)
				waar(int(b["omtrek"]) <= 30 and int(b["opp"]) <= 54, "%s: ≤ 30 hekjes, ≤ 54 plantjes" % wat)
				bakken["%dx%d" % [a, br]] = true
				omtrekken[int(b["omtrek"])] = true
			waar(bakken.size() >= 6, "groep %d, %d gasten: %d bakken in 30 dagen" % [band, n, bakken.size()])
			waar(omtrekken.size() >= 4, "groep %d, %d gasten: %d omtrekken" % [band, n, omtrekken.size()])

## Band 5 is nowhere easier than band 4 (PLAN.md §7 2026-11-15): for the same
## N every band-5 bed is at least as large as the smallest band-4 bed (a ≥ 5,
## b ≥ 4: never a strip of 3 wide), it lies under straw and asks the area too.
func test_groep5_nooit_makkelijker_dan_groep4() -> void:
	for n in range(1, 9):
		var lo := clampi(n, Beurt.A_MIN, Beurt.A_MAX - 2)
		var kleinste4 := Beurt.omtrek(lo, Beurt.B_MIN)
		for dag in range(1, 31):
			var b4 := Beurt.maak(n, 4, dag)
			var b5 := Beurt.maak(n, 5, dag)
			var wat := "%d gasten, dag %d: %d × %d" % [n, dag, int(b5["a"]), int(b5["b"])]
			waar(int(b4["omtrek"]) >= kleinste4, "groep 4, %s: de kleinste bak is %d" % [wat, kleinste4])
			waar(int(b5["b"]) >= 4 and int(b5["a"]) >= maxi(lo, 5), "groep 5, %s: minstens 5 × 4" % wat)
			waar(int(b5["omtrek"]) > kleinste4, "groep 5, %s: meer hekjes dan de kleinste groep-4-bak" % wat)
			waar(bool(b5["stro"]) and bool(b5["tweede"]), "groep 5, %s: stro en de oppervlakte" % wat)

## Groep 4 (end of groep 4, the floor): a × b, b 3 … 6, the tiles visible, one
## question.  7 × 3 asks 20, 9 × 5 asks 28 — with a ten too few or too many
## among the wrong ones; 4 × 3 asks 14, its wrong ones even (a fence round a
## bed always is) and two apart from a neighbour (fix-ronde 2026-12-13,
## `Beurt.strook_rond`: which ones comes from the bed and the day).
func test_groep4_telt_de_hekjes_om_een_bak_van_a_bij_b() -> void:
	_elke(4, func(_n: int, b: Dictionary) -> void:
		waar(int(b["b"]) >= 3 and int(b["b"]) <= 6, "groep 4: drie tot zes tegels breed")
		waar(not bool(b["stro"]) and not bool(b["tweede"]), "groep 4: de tegels te zien, één vraag"))
	for dag in range(1, 31):
		var b := Beurt.bak_van(7, 3, 4, dag)
		gelijk(int(b["omtrek"]), 20, "7 × 3: 20 hekjes")
		var l: Array = b["liever_hek"]
		waar(l.has(10) or l.has(30), "7 × 3, dag %d: een tien ernaast (%s)" % [dag, str(l)])
		b = Beurt.bak_van(9, 5, 4, dag)
		gelijk(int(b["omtrek"]), 28, "9 × 5: 28 hekjes")
		l = b["liever_hek"]
		waar(l.has(18) or l.has(38), "9 × 5, dag %d: een tien ernaast (%s)" % [dag, str(l)])
		b = Beurt.bak_van(4, 3, 4, dag)
		gelijk(int(b["omtrek"]), 14, "4 × 3: 14 hekjes")
		l = b["liever_hek"]
		for x in l:
			waar(int(x) % 2 == 0 and int(x) > 0, "4 × 3, dag %d: %d hekjes kan om een bak" % [dag, int(x)])
		waar(l.has(12) or l.has(16), "4 × 3, dag %d: twee meer of minder (%s)" % [dag, str(l)])

## Groep 5: a × b under straw, b 4 … 6, the sides as numbers, and a second
## question: the area.  8 × 5 asks 26 hekjes and then 40 plantjes, 9 × 6 asks
## 54 plantjes — each with a ten too few or too many among the wrong ones, and
## over the days a row too few or too many (40 ± 5) as well.
func test_groep5_omtrek_en_dan_oppervlakte() -> void:
	_elke(5, func(_n: int, b: Dictionary) -> void:
		waar(int(b["b"]) >= 4 and int(b["b"]) <= 6, "groep 5: vier tot zes tegels breed")
		waar(bool(b["stro"]) and bool(b["tweede"]), "groep 5: stro, en een tweede vraag"))
	var rij_mis := 0
	for dag in range(1, 31):
		var b := Beurt.bak_van(8, 5, 5, dag)
		gelijk(int(b["omtrek"]), 26, "8 × 5: 26 hekjes")
		var l: Array = b["liever_hek"]
		waar(l.has(16) or l.has(36), "8 × 5, dag %d: een tien ernaast (%s)" % [dag, str(l)])
		gelijk(int(b["opp"]), 40, "8 × 5: 40 plantjes")
		l = b["liever_plant"]
		waar(l.has(30) or l.has(50), "8 × 5, dag %d: plantjes, een tien ernaast (%s)" % [dag, str(l)])
		if l.has(35) or l.has(45):
			rij_mis += 1
		b = Beurt.bak_van(9, 6, 5, dag)
		gelijk(int(b["opp"]), 54, "9 × 6: 54 plantjes")
		l = b["liever_plant"]
		waar(l.has(44) or l.has(64), "9 × 6, dag %d: een tien ernaast (%s)" % [dag, str(l)])
	waar(rij_mis >= 3, "een rij te weinig of te veel staat soms op de strook (%d/30)" % rij_mis)

## Fix-ronde 2026-12-13 (verify-w2, hekjes): the answer stood third of four on
## nearly every card (between t − 10 and t + 10).  Over N = 1..8 × sixty days,
## per band and per question, the strip exactly as the card asks `Ui` for it
## (min 1, 99, the turn's own seed): every place 10 … 45 %, "the middle of
## three with the same last digit", "ten below the largest", "the only
## odd/even one" and "the middle of three in a row" each ≤ 35 % (with the best
## blind place where they say nothing), only the last digit ≤ 50 % from 20 on.
func test_de_strook_is_niet_te_raden() -> void:
	var regels := {"middelste van drie op hetzelfde cijfer": Raad.midden_van_drie_cijfers,
		"tien onder het grootste": Raad.tien_onder_het_grootste,
		"de enige even/oneven": Raad.alleen_in_pariteit,
		"middelste van drie op een rij": Raad.midden_van_drie_op_rij}
	for band in [4, 5]:
		var per := {"hek": [], "plant": []}
		for n in range(1, 9):
			for dag in range(1, 61):
				var b := Beurt.maak(n, band, dag)
				for stap in ["hek", "plant"]:
					if stap == "plant" and not bool(b["tweede"]):
						continue
					var goed := int(b["omtrek"]) if stap == "hek" else int(b["opp"])
					var zaad := (hash(KAART + stap) % 100003) + dag * 17
					var strook := Afleiders.vier(goed, zaad, {"min": 1, "max": 99,
						"liever": b["liever_" + stap]})
					gelijk(strook.count(goed), 1, "groep %d N %d dag %d: één goed antwoord" % [band, n, dag])
					(per[stap] as Array).append([strook, goed])
		for stap in per:
			if (per[stap] as Array).is_empty():
				continue
			var k := Raad.keur(per[stap], "groep %d %s" % [band, stap], regels)
			for m in k["fouten"]:
				fout(m)
			print("[hekjes raad] ", k["log"])

## A turn of an older save (no a/b in its stand) is rebuilt with the rule it was
## asked under: the old bed and the old four choices (R2).
func test_een_oude_beurt_houdt_de_oude_bak() -> void:
	var oud := Beurt.maak_oud(8, 5, 2)
	gelijk(int(oud["a"]), 8, "de oude regel: 8 lang")
	gelijk(int(oud["b"]), 4, "de oude regel: 4 breed")
	gelijk(str(oud["liever_hek"]), str([12, 28, 32]), "de oude afleiders van het hek")
	gelijk(str(oud["liever_plant"]), str([24, 12, 36]), "de oude afleiders van de plantjes")
	var st := {"gast": "g1", "dag": 2, "N": 8, "band": 5, "stap": "hek", "pog": 1}
	gelijk(str(Spel.bak_van_stand(st)), str(oud), "een stand zonder a/b: de oude bak")
	var nu := Beurt.maak(8, 5, 2)
	var st2 := st.merged({"a": int(nu["a"]), "b": int(nu["b"])}, true)
	gelijk(str(Spel.bak_van_stand(st2)), str(nu), "een stand met a/b: die bak")
	# the band of the strip is the turn's own, the stand's sides win over today
	var st3 := st.merged({"a": 6.0, "b": 4.0}, true)
	gelijk(int(Spel.bak_van_stand(st3)["omtrek"]), 20, "JSON-floats: 6 × 4 → 20")

## Groep 3 (only as a floor, `groep3()`): a strip of 1 × a, counted round.
func test_groep3_telt_rond_een_strook() -> void:
	_elke(3, func(_n: int, b: Dictionary) -> void:
		gelijk(int(b["b"]), 1, "groep 3: een strook")
		waar(int(b["omtrek"]) <= 14, "groep 3: hooguit 14 hekjes"))
	var b := Beurt.maak(2, 3, _dag_voor(2, 3, 4))
	gelijk(int(b["omtrek"]), 10, "1 × 4: 10 hekjes")

## The fence pieces run once round the bed, every piece one tile side, each
## one starting where the last one ended — the same order in the world and on
## the plan; the plants fill every tile once.
func test_de_rand_en_de_tegels() -> void:
	for a in range(1, 10):
		for b in range(1, 7):
			var om := Beurt.omtrek(a, b)
			var gezien := {}
			var vorig := Vector2i(-1, -1)
			for k in om:
				var z := Beurt.zijde(k, a, b)
				gelijk(absi(z[1].x - z[0].x) + absi(z[1].y - z[0].y), 1, "%d × %d, stuk %d: één tegelzijde" % [a, b, k])
				waar(z[0].x == 0 or z[0].x == a or z[0].y == 0 or z[0].y == b, "%d × %d: op de rand" % [a, b])
				if k > 0:
					gelijk(z[0], vorig, "%d × %d, stuk %d sluit aan" % [a, b, k])
				vorig = z[1]
				var sleutel := "%s-%s" % [str(mini(z[0].x, z[1].x)) + "," + str(mini(z[0].y, z[1].y)),
					str(z[0].x == z[1].x)]
				waar(not gezien.has(sleutel), "%d × %d: stuk %d maar één keer" % [a, b, k])
				gezien[sleutel] = true
			gelijk(vorig, Beurt.zijde(0, a, b)[0], "%d × %d: het hek is rond" % [a, b])
			var tegels := {}
			for t in a * b:
				var tp := Beurt.tegel(t, b)
				waar(tp.x >= 0 and tp.x < a and tp.y >= 0 and tp.y < b, "%d × %d: tegel %d in de bak" % [a, b, t])
				tegels[tp] = true
			gelijk(tegels.size(), a * b, "%d × %d: elke tegel één plantje" % [a, b])
	gelijk(Beurt.stapel(20, 0), 4, "een volle stapel")
	gelijk(Beurt.stapel(20, 19), 1, "het laatste hekje")
	gelijk(Beurt.stapel(20, 20), 0, "rond: de stapel is op")

## Every child-facing sentence: pictogram first, ≤ 8 words and ≤ 40 characters
## (`Ui.keur_regel`), every glyph in the fonts, nothing punishing.
func test_zinnen_volgen_de_tekstregels() -> void:
	for zin in Beurt.vragen():
		waar(Ui.keur_regel(SPEL, zin), "keur_regel: %s" % zin)
	for icoon in [Beurt.ICOON, Beurt.ICOON_ZET, Beurt.ICOON_GROEI, Beurt.ICOON_AF]:
		for zin in Beurt.vragen():
			var heel := "%s %s" % [icoon, zin]
			waar(heel.split(" ", false).size() <= 8 and heel.length() <= 40,
				"met het pictogram: %s" % heel)
	for zin in Beurt.zinnen() + [Beurt.ICOON, Beurt.ICOON_ZET, Beurt.ICOON_GROEI,
			Beurt.ICOON_AF, Beurt.ICOON_LEKKER, "🛏"]:
		gelijk(str(Ui.mist_tekens(zin)), "[]", "elk teken in de fonts: %s" % zin)
		for woord in ["fout", "nee", "jammer", "snel"]:
			waar(not zin.to_lower().contains(woord), "%s: niets straffends (%s)" % [zin, woord])
	gelijk(Beurt.T_HEK, "Hoeveel hekjes moeten eromheen?", "de kaartzin uit het ontwerp")
	gelijk(Beurt.T_PLANT, "Hoeveel plantjes passen in de bak?", "de tweede kaartzin uit het ontwerp")
	waar(Ui.keur_taak(SPEL, Beurt.TAAK), "het briefje heeft ≤ 6 woorden")

# ------------------------------------------------------------- de modellen

## The bed bakes for every size and step: a white post on every tile corner
## of the fence that stands, the stack shrinks, the plants stand on the tiles,
## no voxel twice — and the biggest bed with its stack stays on the floor the
## kas keeps free for it (`mijd`), off the table, the can, the barrow and the path.
func test_de_bak_bakt() -> void:
	var kas := Rooms.get_kamer(KAMER)
	var vlak := {}
	for m in kas.mijd:
		if int(m["x0"]) <= Spel.BAK_X and int(m["x1"]) >= Spel.BAK_X \
				and int(m["z0"]) <= Spel.BAK_Z and int(m["z1"]) >= Spel.BAK_Z:
			vlak = m
	waar(not vlak.is_empty(), "de kas houdt de vloer van de bak vrij (mijd)")
	for b in [1, 3, 4, 5, 6]:
		for a in range(2, 10):
			var om := Beurt.omtrek(a, b)
			for hek in [0, 1, om]:
				var p := {"a": a, "b": b, "stro": b >= 4, "hek": hek, "plant": a * b if hek == om else 0,
					"stapel": Beurt.stapel(om, hek)}
				var v := Art.model("hekjes_bak", p)
				var wat := "%d × %d, %d hekjes" % [a, b, hek]
				waar(v.size() > 0, "%s: het model heeft voxels" % wat)
				var plek := {}
				var palen := 0
				var bladeren := 0
				var x0 := 999
				var x1 := -999
				var z0 := 999
				var z1 := -999
				for q in v:
					var s := Vector3i(int(q["x"]), int(q["y"]), int(q["z"]))
					waar(not plek.has(s), "%s: geen voxel dubbel (%s)" % [wat, str(s)])
					plek[s] = true
					if int(q["y"]) == Modellen.PAAL_TOP:
						palen += 1
					if Color(q["k"]) == Modellen.AARDBEI:
						bladeren += 1
					x0 = mini(x0, int(q["x"]))
					x1 = maxi(x1, int(q["x"]))
					z0 = mini(z0, int(q["z"]))
					z1 = maxi(z1, int(q["z"]))
				gelijk(palen, 0 if hek == 0 else (2 if hek == 1 else om), "%s: de paaltjes" % wat)
				gelijk(bladeren, int(p["plant"]), "%s: een aardbei per plantje" % wat)
				if not vlak.is_empty():
					waar(Spel.BAK_X + x0 >= int(vlak["x0"]) and Spel.BAK_X + x1 <= int(vlak["x1"])
						and Spel.BAK_Z + z0 >= int(vlak["z0"]) and Spel.BAK_Z + z1 <= int(vlak["z1"]),
						"%s: past op de vrije vloer (%d..%d, %d..%d)" % [wat, Spel.BAK_X + x0,
							Spel.BAK_X + x1, Spel.BAK_Z + z0, Spel.BAK_Z + z1])
	waar(not Art.is_wereldmodel("hekjes_bak"), "het model is van het spel")
	waar(Art.heeft_model("hekjes_tuin"), "de afgemaakte tuin in rust ook")

## The plan measures itself: a cell per tile, room for the numbers in groep 5.
func test_de_plattegrond_meet_zich() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			var b := Beurt.maak(n, band, 2)
			var p := {"a": int(b["a"]), "b": int(b["b"]), "stro": bool(b["stro"]),
				"maten": bool(b["stro"]), "hek": 0, "plant": 0}
			var c := HekjesPlan.cellen(p)
			waar(c.x >= float(b["a"]) and c.y >= float(b["b"]), "groep %d, %d gasten: een vak per tegel" % [band, n])
			waar(c.x <= 12.0 and c.y <= 9.0, "groep %d: hooguit 12 bij 9 vakken (%s)" % [band, str(c)])
			gelijk(HekjesPlan.maat_bij(20.0, p), (c * 20.0).floor(), "maat_bij")
	var vier := {"a": 5, "b": 3, "stro": false, "maten": false}
	waar(HekjesPlan.cellen(vier.merged({"maten": true}, true)).x > HekjesPlan.cellen(vier).x,
		"de getallen van groep 5 krijgen ruimte")

# ------------------------------------------------------------ aanmelding

## The directory scan finds the game: in the kas, its entry anchored to the
## wheelbarrow and hanging ON the resting bed; the bed is its resting prop.
func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt hekjes")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "Hekjes om de aardbeien", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in de kas")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), Spel.ANKER, "de ingang is verankerd aan de kruiwagen")
	gelijk(str(hs.get("rust", "")), RUST, "en hangt aan de rustende bak")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON_ZET, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	var anker := World.mik(Spel.ANKER, KAMER)
	waar(not anker.is_empty(), "de kruiwagen staat in de kas")
	gelijk(float(anker.get("x", 0)) + float(hs["dx"]), float(Spel.BAK_X), "x van de bak")
	gelijk(float(anker.get("z", 0)) + float(hs["dz"]), float(Spel.BAK_Z), "z van de bak")
	var modellen: Dictionary = d.get("modellen", {})
	for m in [Spel.MODEL_BAK, Spel.MODEL_TUIN]:
		waar(modellen.has(m), "%s wordt aangemeld" % m)
		waar(Art.heeft_model(m), "en Art kent %s" % m)
	gelijk((d.get("rust", []) as Array).size(), 1, "één rustspul: de bak")
	waar(d.get("rust_nu", null) is Callable, "de bak in rust volgt de opslag")
	var unlock: Callable = d["unlock"]
	waar(unlock.call(0, 4), "de bak staat er ook zonder gasten")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen tuinier")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de kas")
	waar(int(taak.get("prio", 0)) >= HotelPrikbord.LAAG, "een gewoon spelkaartje, geen wens")
	waar(not d.has("wens"), "het spel vervult geen wens")

## Rabbit first, then the pig, then anybody else — never the gardener; alone,
## nobody.  The gardener the game picks is no rabbit while there is another.
func test_het_brutale_konijn() -> void:
	var pool := State.gasten_pool()
	var boef: Dictionary = pool[0]
	var wolkje: Dictionary = pool[2]
	var knor: Dictionary = pool[6]
	gelijk(Spel.kies_konijn([boef, wolkje, knor], "boef"), "wolkje", "een konijn als het er is")
	gelijk(Spel.kies_konijn([boef, knor], "boef"), "knor", "anders wroet Knor")
	gelijk(Spel.kies_konijn([boef, pool[1]], "boef"), "muis", "anders een andere gast")
	gelijk(Spel.kies_konijn([wolkje, boef], "wolkje"), "boef", "nooit de tuinier zelf")
	gelijk(Spel.kies_konijn([boef], "boef"), "", "alleen: geen konijn")
	for dag in range(1, 6):
		waar(Spel._kies_tuinier([wolkje, boef, knor], dag, 3) != "wolkje",
			"dag %d: het konijn is niet de tuinier" % dag)

## The resting bed stands while nobody plays — also with no guest at all, the
## entry hangs ON it only when there is a gardener; a turn takes it away and
## puts its own there; after a finished turn the fenced garden stays.
func test_de_rustende_bak() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(0, 0)
	Games.hersteek()
	var rust := World.decor_plek(RUST, KAMER)
	waar(not rust.is_empty(), "de bak staat er zonder gasten")
	gelijk(str(rust.get("model", "")), Spel.MODEL_BAK, "een lege bak")
	gelijk(int((rust.get("params", {}) as Dictionary).get("hek", -1)), 0, "nog zonder hek")
	waar(int((rust.get("params", {}) as Dictionary).get("stapel", 0)) > 0, "met de stapel hekjes")
	World.naar(KAMER)
	Games.hersteek()
	Hits.plaats()
	waar(Hits.spot("spel_hekjes") == null, "maar zonder tuinier geen knop")
	_wereld(3, 4)
	World.naar(KAMER)
	Games.hersteek()
	Hits.plaats()
	var knop := Hits.spot("spel_hekjes")
	waar(knop != null, "met een gast met een bed hangt 🪵 Hekjes er")
	if knop != null:
		gelijk(str(knop.obj), RUST, "aan de rustende bak")
	gelijk(Hotel.spel_taken().filter(func(q): return str(q["spel"]) == SPEL).size(), 1,
		"en het briefje kan op het prikbord")
	waar(Games.start(SPEL), "het spel start")
	waar(World.decor_plek(RUST, KAMER).is_empty(), "de rustende bak gaat weg")
	waar(not _bak().is_empty(), "de eigen bak staat er")
	var b := Beurt.maak(3, 4, 2)
	_kies(int(b["omtrek"]))
	await _wacht_op_stap("af")
	Games.stop()
	waar(_bak().is_empty(), "na het spel is de eigen bak weg")
	rust = World.decor_plek(RUST, KAMER)
	gelijk(str(rust.get("model", "")), Spel.MODEL_TUIN, "en staat de afgemaakte tuin er")
	var p: Dictionary = rust.get("params", {})
	gelijk(int(p.get("a", 0)), int(b["a"]), "zo lang als de bak van de beurt")
	gelijk(int(p.get("hek", 0)), int(b["omtrek"]), "met het hek rond")
	gelijk(int(p.get("plant", 0)), int(b["opp"]), "en op elke tegel een plantje")
	gelijk(int(p.get("stapel", -1)), 0, "de stapel is op")
	_af()

# ------------------------------------------------------------ een hele beurt

## Groep 4 through the real strip: the gardener walks to the stack, the rabbit
## to the bed and sniffs; the card asks the fence, the plan shows the bed; one
## miss first (the gardener sulks, the same four numbers, no fence, nothing
## helps and nothing is given), then the right answer: the fence goes up piece
## by piece and is counted out loud, the rabbit bumps, sits and nibbles, the
## plants grow, one star — and the game closes itself.
func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := _dag_met(5, 4, 7, 3)
	_op()
	_wereld(5, 4, dag)
	var b := Beurt.maak(5, 4, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in de kas")
	gelijk(str(_stand().get("stap", "")), "hek", "eerst het hek")
	var gast := str(_stand().get("gast", ""))
	var konijn := str(_stand().get("konijn", ""))
	gelijk(konijn, "wolkje", "Wolkje is het brutale konijn")
	waar(gast != konijn and not gast.is_empty(), "een andere gast is de tuinier")
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de tuinier is in de kas")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "bij de stapel")
	gelijk(Games.speler(), gast, "de tuinier staat op de spelbalk")
	await _wacht(0.2)
	var k = World.dier(konijn)
	waar(k != null and k.kamer == KAMER, "het konijn is in de kas")
	if k != null:
		var p: Vector2 = _spel().konijn_plek()
		waar(Vector2(k.x, k.z).distance_to(p) <= 1.5, "voor de bak (%s, %s)" % [str(Vector2(k.x, k.z)), str(p)])
		# he may first look round on arrival; within two looks he sniffs
		var boom := Engine.get_main_loop() as SceneTree
		var t0 := Time.get_ticks_msec()
		while str(k.pose) != "snuif" and Time.get_ticks_msec() - t0 < int(Spel.BLIJF_S * 2500.0):
			await boom.process_frame
		gelijk(str(k.pose), "snuif", "en snuffelt aan de aardbeien")
	# the bed lies there with its tiles, and large on the plan
	var bp: Dictionary = _bak().get("params", {})
	gelijk(int(bp.get("a", 0)), 7, "de bak is 7 lang")
	gelijk(int(bp.get("b", 0)), 3, "en 3 breed")
	gelijk(int(bp.get("hek", -1)), 0, "nog geen hek")
	waar(not bool(bp.get("stro", true)), "de tegels zijn te zien")
	var plan := _plan()
	waar(plan != null, "de bak staat groot in beeld")
	if plan != null:
		gelijk(int(plan.p.get("a", 0)), 7, "het plan toont dezelfde bak")
		waar(not bool(plan.p.get("maten", true)), "zonder getallen: tellen")
	waar(_knoop(TAG_A) == null and _knoop(TAG_B) == null, "geen getallen aan de bak")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_HEK], "de vraag")
	var keuzes := _strook()
	gelijk(keuzes.size(), 4, "vier getallen")
	gelijk(str(keuzes), str(_vier_knoppen(20, b["liever_hek"], "hek", dag)), "20 en de drie van de beurt")
	# a miss: the gardener sulks, nothing else changes, nothing helps
	var voor := beeld(SPEL)
	var fout_knop := _foute_knop(20, b["liever_hek"])
	var gehoord := await _hoor(0.0, func() -> void: _druk(fout_knop))
	waar(is_sip(gast), "de tuinier is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	waar(gehoord.has("%s_sip" % Snd.soort_van(gast)) or gehoord.has("zacht"),
		"een zacht, teleurgesteld geluidje (%s)" % str(gehoord))
	gelijk(str(_stand().get("stap", "")), "hek", "dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(int(_stand().get("hek", -1)), 0, "geen hek na een misser")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets en geeft niets")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "geen hulpregel")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "groep 4")
	gelijk(str(_strook()), str(keuzes), "dezelfde vier getallen")
	gelijk(int(_bak().get("params", {}).get("hek", -1)), 0, "nog steeds geen hek")
	# the right answer
	var signaal := (State.s["signaal"] as Array).size()
	var goed_gehoord := await _hoor(0.0, func() -> void: _kies(20))
	waar(goed_gehoord.has("ja"), "dat klopt! (%s)" % str(goed_gehoord))
	gelijk(str(_stand().get("stap", "")), "zet", "het hek gaat erom")
	gelijk(int(State.s["sterren"]), sterren, "de ster komt aan het eind")
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_ZET, Beurt.T_ZET], "tel mee met de tuinier")
	var later := await _luister_tot("af", 15.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	for i in range(1, 17):
		waar(later.has("plop%d" % i), "hekje %d hoorbaar geteld (%s)" % [i, str(later)])
	waar(later.has("au"), "het konijn botst zachtjes tegen het hek (%s)" % str(later))
	waar(later.has("knabbel"), "en krijgt een aardbei (%s)" % str(later))
	waar(later.has("pluk"), "de plantjes groeien (%s)" % str(later))
	waar(later.has("hoera"), "hoera (%s)" % str(later))
	gelijk(int(_stand().get("hek", 0)), 20, "twintig hekjes")
	gelijk(int(_stand().get("plant", 0)), 21, "op elke tegel een plantje")
	bp = _bak().get("params", {})
	gelijk(int(bp.get("hek", 0)), 20, "het hek is rond")
	gelijk(int(bp.get("stapel", -1)), 0, "de stapel is op")
	plan = _plan()
	waar(plan != null and int(plan.p.get("hek", 0)) == 20 and int(plan.p.get("plant", 0)) == 21,
		"en zo op het plan")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	var sig: Array = State.s["signaal"]
	gelijk(sig.size(), mini(signaal + 1, State.SIGNAAL_MAX), "één keer geteld (State.tel)")
	if not sig.is_empty():
		gelijk(int((sig[sig.size() - 1] as Dictionary)["g"]), 0, "niet in één keer goed")
	k = World.dier(konijn)
	waar(k != null and str(k.pose) == "zit", "het konijn zit (%s)" % (str(k.pose) if k != null else "-"))
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF], "de slotzin")
	gelijk(_kaart_tekst("Kolom/Rij/Vak"), "20", "met het aantal hekjes")
	waar(_knoop(STROOK) == null, "geen strook meer")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel is vanzelf dicht")
	gelijk(int(State.s["sterren"]), sterren + 1, "nog steeds één ster")
	gelijk(str(World.decor_plek(RUST, KAMER).get("model", "")), Spel.MODEL_TUIN,
		"de tuin blijft staan")
	_af()

## Groep 5: straw over the tiles, the two sides as numbers on the bed and on
## the plan; the fence, then the second question — the plants; a miss there
## keeps the fence and asks again with the same four numbers.
func test_een_beurt_in_groep_5() -> void:
	alleen_spellen([SPEL])
	_op()
	var dag := _dag_met(8, 5, 8, 4)
	_wereld(8, 5, dag)
	var b := Beurt.maak(8, 5, dag)
	waar(Games.start(SPEL), "het spel start")
	gelijk(int(_stand().get("a", 0)), 8, "de stand bewaart de lengte")
	gelijk(int(_stand().get("b", 0)), 4, "en de breedte")
	gelijk(str(_stand().get("konijn", "")), "wolkje", "het konijn")
	var bp: Dictionary = _bak().get("params", {})
	waar(bool(bp.get("stro", false)), "de tegels liggen onder stro")
	var plan := _plan()
	waar(plan != null and bool(plan.p.get("maten", false)), "het plan draagt de maten")
	waar(_knoop(TAG_A) != null and _knoop(TAG_B) != null, "de zijden dragen hun getal")
	if _knoop(TAG_A) != null:
		waar(Hits.spot(TAG_A).kind == "tag", "als getallabel")
	gelijk(str(_strook()), str(_vier_knoppen(24, b["liever_hek"], "hek", dag)), "24 en de drie van de beurt")
	_kies(24)
	await _wacht_op_stap("plant", 12.0)
	gelijk(str(_stand().get("stap", "")), "plant", "de tweede vraag")
	gelijk(int(_stand().get("hek", 0)), 24, "het hek staat")
	gelijk(int(_stand().get("plant", -1)), 0, "nog geen plantjes")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_PLANT], "hoeveel plantjes")
	var vier := _vier_knoppen(32, b["liever_plant"], "plant", dag)
	gelijk(str(_strook()), str(vier), "32 en de drie van de beurt")
	var gast := str(_stand().get("gast", ""))
	_druk(_foute_knop(32, b["liever_plant"]))
	waar(is_sip(gast), "een fout getal: de tuinier is sip")
	gelijk(str(_stand().get("stap", "")), "plant", "dezelfde vraag")
	gelijk(int(_stand().get("plant", -1)), 0, "er groeit niets")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(str(_strook()), str(vier), "dezelfde vier")
	_kies(32)
	await _wacht_op_stap("af", 12.0)
	gelijk(int(_stand().get("plant", 0)), 32, "32 plantjes")
	gelijk(int(_stand().get("missers", 0)), 1, "één misser in de hele beurt")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF5], "de slotzin")
	gelijk(_kaart_tekst("Kolom/Rij/Vak"), "32", "met het aantal plantjes")
	var tuin = State.spel_data(SPEL).get("tuin", {})
	gelijk(int((tuin as Dictionary).get("a", 0)), int(b["a"]), "de tuin is bewaard")
	_af()

## Groep 3 (`groep3()`, only as a floor): a strip, one question, no straw.
func test_een_beurt_in_groep_3() -> void:
	alleen_spellen([SPEL])
	groep3()
	_op()
	_wereld(2, 3, 2)
	var b := Beurt.maak(2, 3, 2)
	waar(Games.start(SPEL), "het spel start")
	gelijk(int(_bak().get("params", {}).get("b", 0)), 1, "een strook")
	_kies(int(b["omtrek"]))
	await _wacht_op_stap("af", 10.0)
	gelijk(str(_stand().get("stap", "")), "af", "één vraag, dan af")
	_af()

## Nothing is given before a right answer: no star, no task ticked, no fence,
## no garden in the save (R2) — and the task is ticked only at the end.
func test_niets_voor_een_goed_antwoord() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(7, 5, 2)
	var b := Beurt.maak(7, 5, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	for i in 3:
		_druk(_foute_knop(int(b["omtrek"]), b["liever_hek"]))
		await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(int(State.s["sterren"]), sterren, "geen ster na missers")
	waar(not State.spel_data(SPEL).has("tuin"), "geen tuin in de opslag")
	gelijk(int(_stand().get("hek", -1)), 0, "geen hek")
	_kies(int(b["omtrek"]))
	await _wacht_op_stap("plant", 12.0)
	gelijk(int(State.s["sterren"]), sterren, "na de eerste vraag nog geen ster")
	waar(not State.spel_data(SPEL).has("tuin"), "en nog geen tuin")
	_kies(int(b["opp"]))
	await _wacht_op_stap("af", 12.0)
	gelijk(int(State.s["sterren"]), sterren + 1, "pas na de laatste goede: de ster")
	waar(State.spel_data(SPEL).has("tuin"), "en de tuin")
	_af()

## A reload in the middle of the question: start, answer wrongly, the save is
## written and read back from the file, and the SAME question is back — the
## same gardener and rabbit, the same bed, the same four numbers in the same
## order, the miss still counted.  A reload while the fence goes up goes on
## from the pieces that stand.
func test_herladen_geeft_dezelfde_vraag() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gast := str(_stand().get("gast", ""))
	var b := Beurt.maak(4, 4, 2)
	var keuzes := _strook()
	_druk(_foute_knop(int(b["omtrek"])))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	State.start_gekozen()                   # writes user://dierenhotel.json
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(typeof(_stand()["missers"]), TYPE_INT, "JSON gaf komma-getallen; ze zijn weer geheel")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is er nog")
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde tuinier")
	gelijk(str(_stand().get("stap", "")), "hek", "dezelfde vraag staat er")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	gelijk(int(_bak().get("params", {}).get("a", 0)), int(b["a"]), "en dezelfde bak")
	_kies(int(b["omtrek"]))
	await _wacht(Spel.SOM_S + Spel.HEK_EERST + Spel.HEK_S * 3.0)
	var half := int(_stand().get("hek", 0))
	waar(half > 0 and half < int(b["omtrek"]), "het hek staat half (%d)" % half)
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(str(_stand().get("stap", "")), "zet", "het hek gaat verder")
	waar(int(_stand().get("hek", 0)) >= half, "vanaf de hekjes die staan")
	await _wacht_op_stap("af", 12.0)
	gelijk(int(_stand().get("hek", 0)), int(b["omtrek"]), "en wordt rond")
	# never leave a save file behind for the next test file
	Games.stop()
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.remove("dierenhotel.json")
		dir.remove("dierenhotel.json.tmp")
	State.nieuw_spel()                      # `start_gekozen` off again
	_af()

## R2 (wave 2): a question that was answered wrong comes back UNCHANGED after
## any exit — ⬅ Terug, a new day (`Hotel.morgen`), another band, another hotel
## size, the animal on the game bar — until it is answered right; only then is
## the next turn new.  The same for the second question of groep 5.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	for stap in ["hek", "plant"]:
		_op()
		var gasten := _wereld(7, 5, 2)
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		var b := Beurt.maak(7, 5, 2)
		if stap == "plant":
			_kies(int(b["omtrek"]))
			await _wacht_op_stap("plant", 12.0)
		var goed := int(b["omtrek"]) if stap == "hek" else int(b["opp"])
		var regel := _kaart_tekst("Kolom/Regel")
		var keuzes := _strook()
		var tuinier := str(_stand().get("gast", ""))
		var ander := ""
		for i in 4:
			if str(gasten[i]["id"]) != tuinier:
				ander = str(gasten[i]["id"])
				break
		_druk(_foute_knop(goed))
		gelijk(int(_stand().get("pog", 0)), 1, "%s: een misser" % stap)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		for weg in ["⬅ Terug", "een nieuwe dag", "een andere band", "een gast minder",
				"het dier op de balk"]:
			Games.stop()
			match weg:
				"een nieuwe dag":
					Hotel.morgen()
				"een andere band":
					# the floor down too, or the band stays at end of groep 4
					groep3()
					State.s["kunnen"] = 2
					gelijk(State.band(), 3, "nu groep 3")
				"een gast minder":
					(State.s["gasten"] as Array).pop_back()
					World.sync(State.s["gasten"])
				"het dier op de balk":
					State.s["speler"] = ander
			waar(Games.start(SPEL), "%s, %s: het spel start" % [stap, weg])
			var wat := "%s, %s" % [stap, weg]
			gelijk(str(_stand().get("stap", "")), stap, "%s: de vraag staat nog open" % wat)
			gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % wat)
			gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % wat)
			gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier getallen" % wat)
			gelijk(int(_bak().get("params", {}).get("a", 0)), int(b["a"]), "%s: dezelfde bak" % wat)
			if stap == "plant":
				gelijk(int(_bak().get("params", {}).get("hek", 0)), int(b["omtrek"]),
					"%s: het verdiende hek staat er nog" % wat)
		gelijk(str(_stand().get("gast", "")), ander, "%s: het gekozen dier is de tuinier" % stap)
		_kies(goed)
		waar(str(_stand().get("stap", "")) != stap, "%s: nu goed" % stap)
		Games.stop()
		State.s.erase("speler")
		_af()

func test_zonder_gasten() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	waar(_knoop(LEEG) != null, "het wolkje zegt dat er nog geen gasten zijn")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en het spel sluit zichzelf")
	_af()

## One guest only: he is the gardener, there is no rabbit, and the turn still
## runs through.
func test_alleen_een_tuinier() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(1, 4, 2)
	var b := Beurt.maak(1, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	gelijk(str(_stand().get("konijn", "?")), "", "geen konijn")
	_kies(int(b["omtrek"]))
	await _wacht_op_stap("af", 12.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt loopt toch rond")
	_af()

# ------------------------------------------------------- op vier schermen

## The real shell on the four screens, the question (groep 4 and 5) and the
## end: every element of the game is inside the frame, finds a real place and
## is a real tap target, and the plan is large enough to count on and stands
## over neither the gardener nor the card.
func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for band in [4, 5]:
		# the largest bed of the day rule (2026-12-11): 9 × 6, the plan at its widest
		var dag := _dag_met(8, band, 9, 6)
		for maat in SCHERMEN:
			var wat := "%s groep %d, 9 × 6" % [str(maat), band]
			var vp := SubViewport.new()
			vp.size = maat
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			for _f in 4:
				await boom.process_frame
			_wereld(8, band, dag)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 4:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, "%s vraag" % wat)
			gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % wat)
			var dbg := Hits.debug()
			var gast := str(_stand().get("gast", ""))
			var dier := World.vlak_van_dier(gast)
			waar(dbg.has(PLAN), "%s: het plan staat er" % wat)
			if dbg.has(PLAN):
				var br: Rect2 = dbg[PLAN]["rect"]
				var c := HekjesPlan.cellen(_plan().p)
				waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5,
					"%s: een tegel op het plan is groot genoeg (%s)" % [wat, str(br)])
				if dier.size.x > 0.0:
					waar(not br.has_point(dier.get_center()),
						"%s: het plan staat niet over de tuinier (%s, %s)" % [wat, str(br), str(dier)])
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := br.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: het plan ligt niet over %s (%s, %s)" % [wat, id, str(br), str(andere)])
			var b := Beurt.maak(8, band, dag)
			gelijk(int(_stand().get("a", 0)) * 10 + int(_stand().get("b", 0)), 96, "%s: de bak" % wat)
			_kies(int(b["omtrek"]))
			if band == 5:
				await _wacht_op_stap("plant", 12.0)
				for _f in 3:
					await boom.process_frame
				_keur(kader.size, "%s tweede vraag" % wat)
				_kies(int(b["opp"]))
			await _wacht_op_stap("af", 12.0)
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

## Every spot of the game: inside the frame, never `krap` (the miss bubble on
## the landscape phone aside, as in every game), and a real tap target.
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

# ------------------------------------------- golf 2: rekenen eerst (R1, R2)

var _teller := {"reken": 0, "spel": 0}

## Every tap the test performs, labelled the way R1 counts it: an answer on a
## maths strip is "reken", everything else "spel".
func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

## R1 (wave 2, owner: "rekenen moet minstens 50% van de interactie zijn"): in a
## whole turn — from the start, the entry tap not counted — the maths taps
## outnumber everything else by at least one, in every group and for a small
## and a large hotel.  Groep 4 needs one tap (the fence), groep 5 two (the
## fence and the plants); the fence, the rabbit and the plants play by
## themselves.  A miss is a maths tap too.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[2, 3, true], [3, 4, false], [1, 4, true], [8, 4, false], [7, 5, false],
			[8, 5, true]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		if band == 3:
			groep3()
		_op()
		_wereld(n, band, 2)
		var va_b := _va_begin()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := Beurt.maak(n, band, 2)
		gelijk(str(_stand().get("stap", "")), "hek", "%s: de vraag staat er" % wat)
		if mis:
			_tel("reken")
			_druk(_foute_knop(int(b["omtrek"])))
			gelijk(str(_stand().get("stap", "")), "hek", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_kies(int(b["omtrek"]))
		if band >= 5:
			await _wacht_op_stap("plant", 12.0)
			_tel("reken")
			_kies(int(b["opp"]))
		await _wacht_op_stap("af", 12.0)
		gelijk(str(_stand().get("stap", "")), "af", "%s: de beurt is af" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("hekjes " + wat, _teller, va_b)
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

# ------------------------------------------------------- de staande telefoon

## An upright phone (2026-12-22): the plan stands over the whole width, the
## gardener, the bed and the rabbit under it; a miss does not make it jump.
func test_staande_telefoon() -> void:
	for band in [4, 5]:
		for maat in Telefoonproef.SCHERMEN:
			await Telefoonproef.speel(self, SPEL, maat, func() -> void: _wereld(8 if band == 5 else 5, band, 1), func(wat: String) -> void:
				var w := "%s groep %d" % [wat, band]
				Telefoonproef.bord_vrij(self, PLAN, str(_stand().get("gast", "")), w)
				var r := Telefoonproef.vak(PLAN)
				var c := HekjesPlan.cellen(_plan().p)
				var cel := r.size.x / c.x
				var vak := Ui.kamer_deel().size
				waar(cel >= minf(Spel.CEL_MAX - 1.0, minf((vak.x - 14.0) / c.x, vak.y * 0.55 / c.y)),
					"%s: het plan neemt de breedte of de bovenste helft (%.1f px)" % [w, cel])
				waar(cel >= 22.0, "%s: een tegel is te tellen (%.1f px)" % [w, cel])
				var bak := World.mik_punt(float(Spel.BAK_X), float(Spel.BAK_Z))
				waar(Ui.kamer_deel().has_point(bak) and not r.has_point(bak), "%s: de bak ligt onder het plan (%s)" % [w, str(bak)])
				_druk(_foute_knop(int(Beurt.maak(8 if band == 5 else 5, band, 1)["omtrek"])))
				await Telefoonproef.frames(6)
				gelijk(Telefoonproef.vak(PLAN), r, "%s: na een misser staat het plan waar het stond" % w))
