extends Proef
## film — de Zomerbioscoop op het dakterras (2026-11-19), headless.
##
## The pure turn logic of `beurt.gd` for every band, every number of guests and
## many turns; the big clock and poster (`FilmBord`) through their public
## getters; the screen and the chairs on the roof; and whole turns driven the
## way a child drives them: an answer is a `pressed` on a button of the real
## strip under the card.

const SPEL := "film"
const KAMER := "dakterras"
const KAART_UIT := "fi_uit"
const KAART_DUUR := "fi_duur"
const STROOK_UIT := "fi_uit_keuzes"
const STROOK_DUUR := "fi_duur_keuzes"
const BORD := "fi_bord"
const SCHERM := "fi_scherm"
const RUST := "rust_fi_scherm"
const LEEG := "fi_leeg"
const Beurt := preload("res://games/film/beurt.gd")
const Spel := preload("res://games/film/spel.gd")
const Modellen := preload("res://games/film/modellen.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

## How long the film, the hands and the applause take in reduced motion (the
## tests run in it), and a margin.
const BEELDEN_S := 3.0 * Spel.BEELD_S * 0.5                 ## the three frames
const KLAP_KLAAR_S := BEELDEN_S + 0.2 + Spel.KLAP_S * 0.5    ## the hands, the applause
const FILM_S := KLAP_KLAAR_S + 0.3                           ## ... and a margin
const DICHT_S := Spel.AF_S * 0.5 + 0.6                       ## then it closes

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
## cap so the band really is the band the test asks for.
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
		# a groep-3 setup lowers the band floor for this test (`State.BAND_MIN`)
		State.vloer = mini(State.BAND_MIN, band)
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

## Press button `naam` on the strip `strook`.
func _druk(naam: String, strook := STROOK_UIT) -> bool:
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

## The names of the buttons on a strip, in order.
func _strook(strook := STROOK_UIT) -> Array[String]:
	var uit: Array[String] = []
	var st := _knoop(strook)
	var rij := st.get_node_or_null("Rij") if st != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

## The words on the buttons of a strip, in order.
func _knopteksten(strook := STROOK_UIT) -> Array[String]:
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

func _bord() -> FilmBord:
	return _knoop(BORD) as FilmBord

func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _goed_uit(b: Dictionary) -> String:
	return "Kt%d" % int(b["eind"])

func _goed_duur(b: Dictionary) -> String:
	return "Km%d" % int(b["duur2"])

func _fout(goed: String, strook := STROOK_UIT) -> String:
	for k in _strook(strook):
		if k != goed:
			return k
	return ""

func _zin_ok(zin: String) -> bool:
	var woorden := zin.strip_edges().split(" ", false)
	return woorden.size() <= 8 and zin.length() <= 40

## The frame on the sheet now (0 = blank), -1 when the game's screen is not there.
func _beeld_op_scherm() -> int:
	var p := World.decor_plek(SCHERM, KAMER)
	if p.is_empty():
		return -1
	return int((p.get("params", {}) as Dictionary).get("beeld", -1))

## The minutes since 12 o'clock the big clock shows, modulo 12 hours.
func _klok() -> int:
	var b := _bord()
	return -1 if b == null else posmod(int(round(b.getoond())), 720)

# ------------------------------------------------------------- het rekenen

## The examples of the design (§A3), in numbers.
func test_de_voorbeelden_van_het_ontwerp() -> void:
	# groep 4: 8 uur, anderhalf uur → 9:30; 9:00, 10:00 and 10:30 beside it
	gelijk(Beurt.blokjes(90), [60, 30], "anderhalf uur: een heel en een half klokje")
	gelijk(Beurt.afleiders_eind(4, 8 * 60, 90), [10 * 60, 9 * 60, 10 * 60 + 30],
		"elk klokje een uur, alleen het hele uur, een uur te veel")
	gelijk(Beurt.tijd(9 * 60 + 30, 4), "9:30", "groep 4 leest 9:30")
	gelijk(Beurt.klokje(9 * 60 + 30), "🕤", "half tien heeft zijn eigen klokje")
	gelijk(Beurt.klokje(21 * 60), "🕘", "negen uur 's avonds ook")
	gelijk(Beurt.klokje(9 * 60 + 15), Beurt.KLOK_ANDERS, "kwart over: het horloge")
	# groep 5: 19:45 + 1 uur 50 min → 21:35; an hour too few or many, and 1,5 uur
	gelijk(Beurt.duur_tekst(110), "1 uur 50 min", "de affiche van groep 5")
	gelijk(Beurt.afleiders_eind(5, 19 * 60 + 45, 110), [20 * 60 + 35, 22 * 60 + 35, 21 * 60 + 15],
		"de overgang vergeten, een uur te veel, 1 uur 50 min = 1,5 uur")
	gelijk(Beurt.tijd(21 * 60 + 35, 5), "21:35", "groep 5 leest 21:35")
	# groep 5, the other way round: 18:50 → 20:25 is 1 uur 35 min
	gelijk(Beurt.afleiders_duur(18 * 60 + 50, 95), [2 * 60 + 25, 155, 35],
		"uren min uren en minuten min minuten, een uur te veel, een uur te weinig")
	gelijk(Beurt.duur_tekst(95), "1 uur 35 min", "zo staat hij op de knop")
	gelijk(Beurt.duur_tekst(35), "35 min", "korter dan een uur")
	gelijk(Beurt.duur_tekst(120), "2 uur", "precies twee uur")
	# groep 3: 7 uur, 2 uur lang → 9 uur
	gelijk(Beurt.afleiders_eind(3, 7 * 60, 120), [10 * 60, 8 * 60, 11 * 60], "hele uren")
	gelijk(Beurt.blokjes(105), [60, 45], "een uur en een kwart klokje dat drie kwart is")
	gelijk(Beurt.komma_fout(110), 90, "1 uur 50 min als anderhalf uur")
	gelijk(Beurt.komma_fout(90), 110, "anderhalf uur als 1:50")

## Rule 1 (a turn from an older save): the scale rule T = k·N + r, per band —
## it must keep giving exactly these numbers (R2).
func test_de_duur_groeit_met_de_gasten() -> void:
	for n in range(1, 9):
		var b5 := Beurt.maak(5, n, 0, Beurt.ZAAD, 1)
		gelijk(int(b5["duur"]), 15 * n + 5, "regel 1, groep 5, %d gasten: 15·N + 5" % n)
		gelijk(int(b5["duur2"]), 10 * n + 35, "regel 1, groep 5, %d gasten: de tweede film 10·N + 35" % n)
		for nr in 3:
			var b4 := Beurt.maak(4, n, nr, Beurt.ZAAD, 1)
			var basis := 30 * ceili(float(n) / 2.0)
			var d4 := int(b4["duur"])
			waar(d4 == basis or d4 == basis + 15,
				"regel 1, groep 4, %d gasten, %s: 30·⌈N/2⌉ of een kwartier erbij (%d)" % [n, b4["soort"], d4])
		var b3 := Beurt.maak(3, n, 0, Beurt.ZAAD)
		gelijk(int(b3["duur"]), 60 * ceili(float(n) / 3.0), "groep 3: hele uren")
		gelijk(Beurt.maak(3, n, 0, Beurt.ZAAD), Beurt.maak(3, n, 0, Beurt.ZAAD, 1),
			"groep 3 (de terugval) is in beide regels gelijk")
	# rule 1, written out: groep 4 at 5 guests 1½ uur (a `heel` turn), groep 5 at 8 guests 125 min
	gelijk(Beurt.maak(4, 5, 2, Beurt.ZAAD + 2, 1)["soort"], "heel", "regel 1, groep 4, beurt 2 van dag 2: heel")
	gelijk(Beurt.maak(4, 5, 2, Beurt.ZAAD + 2, 1)["duur"], 90, "regel 1, groep 4, N 5: 30·3")
	gelijk(Beurt.maak(5, 8, 0, Beurt.ZAAD + 2, 1)["duur"], 125, "regel 1, groep 5, N 8: 125")

## Rule 2 (2026-12-11, audit §0 finding 4): the duration comes from the day,
## N only caps it.  N = 2, 5, 8 over 30 days per band: the level (groep 4 30 …
## 150 min in quarters, starts on quarter hours; groep 5 25 … 145 in fives,
## never a whole hour, 24-hour times), the variety (no longer one film per
## hotel size), exactly one right answer, and the slips (at least two of the
## three wrong ones end in the same digit as the right one).
func test_de_duur_komt_uit_de_dag() -> void:
	gelijk(Beurt.REGEL, 2, "een nieuwe beurt rekent met regel 2")
	gelijk(Beurt.duren(4, 8), [30, 45, 60, 75, 90, 105, 120, 135, 150], "groep 4: 30 … 150 per kwartier")
	gelijk(Beurt.duren(4, 2), [30, 45, 60, 75, 90], "groep 4, twee gasten: tot anderhalf uur")
	gelijk((Beurt.duren(5, 8) as Array).front(), 25, "groep 5 vanaf 25 min")
	gelijk((Beurt.duren(5, 8) as Array).back(), 145, "groep 5 tot 145 min")
	waar(not (Beurt.duren(5, 8) as Array).has(60) and not (Beurt.duren(5, 8) as Array).has(120),
		"groep 5 nooit een heel uur")
	for band in [4, 5]:
		for n in [2, 5, 8]:
			var duren := {}
			var duren2 := {}
			var opzet := {}
			for dag in range(1, 31):
				var b := Beurt.maak(band, n, 0, Beurt.ZAAD + dag)
				var wat := "groep %d, N %d, dag %d" % [band, n, dag]
				gelijk(b, Beurt.maak(band, n, 0, Beurt.ZAAD + dag), wat + ": dezelfde dag, dezelfde beurt")
				var begin := int(b["begin"])
				var duur := int(b["duur"])
				var eind := int(b["eind"])
				duren[duur] = true
				opzet["%d+%d" % [begin, duur]] = true
				waar((Beurt.duren(band, n) as Array).has(duur), wat + ": de duur %d hoort bij de band" % duur)
				gelijk(eind, begin + duur, wat + ": uit = begin + duur")
				_een_goede(b["keuzes"], eind, b["liever"], wat + " (uit)")
				if band == 4:
					waar(duur >= 30 and duur <= mini(150, 60 + 15 * n) and duur % 15 == 0,
						wat + ": 30 … 150 per kwartier, N is de bovengrens (%d)" % duur)
					gelijk(begin % 15, 0, wat + ": begin op een kwartier")
					waar(begin >= 6 * 60 and eind <= 11 * 60, wat + ": van 6 tot 11 uur (%d → %d)" % [begin, eind])
				else:
					waar(duur >= 25 and duur <= mini(145, 55 + 15 * n) and duur % 5 == 0 and duur % 60 != 0,
						wat + ": 25 … 145 per vijf, geen heel uur (%d)" % duur)
					var duur2 := int(b["duur2"])
					duren2[duur2] = true
					waar((Beurt.duren(5, n) as Array).has(duur2), wat + ": de tweede duur %d hoort bij de band" % duur2)
					waar(int(b["eind2"]) < 24 * 60, wat + ": de tweede film is voor middernacht uit")
					_een_goede(b["keuzes2"], duur2, b["liever2"], wat + " (hoe lang)")
			var wat_n := "groep %d, N %d" % [band, n]
			# N = 2 in groep 4 has five durations (30 … 90); otherwise more
			waar(duren.size() >= (4 if band == 4 and n == 2 else 6),
				"%s: %d verschillende duren in 30 dagen (%s)" % [wat_n, duren.size(), str(duren.keys())])
			waar(opzet.size() >= 12, "%s: %d verschillende films in 30 dagen" % [wat_n, opzet.size()])
			if band == 5:
				waar(duren2.size() >= 6, "%s: %d verschillende tweede duren" % [wat_n, duren2.size()])

## Exactly one right answer among four different choices, and the three wrong
## ones the turn's own slips, at least two of them in the answer's last digit.
func _een_goede(keuzes: Array, goed: int, liever: Array, wat: String) -> void:
	gelijk(keuzes.size(), 4, wat + ": vier keuzes")
	var goede := 0
	var uniek := {}
	for v in keuzes:
		uniek[int(v)] = true
		if int(v) == goed:
			goede += 1
	gelijk(goede, 1, wat + ": precies één goed antwoord")
	gelijk(uniek.size(), 4, wat + ": vier verschillende")
	gelijk(liever.size(), 3, wat + ": drie vergissingen")
	var zelfde := 0
	for v in liever:
		waar(keuzes.has(int(v)), wat + ": de vergissing %d staat op de strook" % int(v))
		if posmod(int(v), 10) == posmod(goed, 10):
			zelfde += 1
	waar(zelfde >= 2, wat + ": %d van de drie foute eindigen als het goede (%d, %s)" % [zelfde, goed, str(liever)])

## R2 across the rule change: a turn saved under rule 1 (no `regel` in the
## stand) with a miss comes back with rule 1's numbers — the same film, the same
## four times — and keeps them through a reload; a new turn takes rule 2.
func test_een_oude_beurt_blijft_regel_1() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	var oud := {"gast": str(gasten[0]["id"]), "dag": 2, "N": 5, "band": 4, "nr": 2,
		"zaad": Beurt.ZAAD + 2, "stap": "uit", "missers": 1, "mis_open": 1, "ster": 0}
	State.spel_data(SPEL)["stand"] = oud
	var verwacht := Beurt.maak(4, 5, 2, Beurt.ZAAD + 2, 1)
	gelijk(int(verwacht["duur"]), 90, "regel 1 gaf anderhalf uur")
	waar(str(verwacht) != str(Beurt.maak(4, 5, 2, Beurt.ZAAD + 2)), "regel 2 zou een andere beurt geven")
	for stap in ["de start", "herladen", "een nieuwe dag"]:
		match stap:
			"herladen":
				Games.stop()
				var terug = JSON.parse_string(JSON.stringify(State.s))
				State.s["spel"] = (terug as Dictionary).get("spel", State.s.get("spel", {}))
			"een nieuwe dag":
				Games.stop()
				Hotel.morgen()
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(_beurt(), verwacht, "%s: de oude film, de oude tijden" % stap)
		gelijk(int(_stand().get("regel", -1)), 1, "%s: de beurt blijft regel 1" % stap)
		var namen: Array[String] = []
		for t in verwacht["keuzes"]:
			namen.append("Kt%d" % int(t))
		gelijk(str(_strook()), str(namen), "%s: dezelfde vier tijden in dezelfde volgorde" % stap)
	_druk(_goed_uit(verwacht))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	Games.stop()
	waar(Games.start(SPEL), "een nieuwe beurt")
	gelijk(int(_stand().get("regel", -1)), Beurt.REGEL, "een nieuwe beurt rekent met regel 2")
	_af()

## Every band, 1..8 guests, twelve turns, three seeds: the answer is the start
## plus the duration, four different times, the distractors are the known
## slips and every word and every clock face is in the fonts.
func test_elke_groep_elke_beurt_klopt() -> void:
	var soorten := {}
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for nr in 12:
				for zaad in [Beurt.ZAAD, Beurt.ZAAD + 1, Beurt.ZAAD + 2]:
					var b := Beurt.maak(band, n, nr, zaad)
					var wat := "groep %d, N %d, beurt %d, zaad %d (%s)" % [band, n, nr, zaad, b["soort"]]
					soorten["%d %s" % [band, b["soort"]]] = true
					var begin := int(b["begin"])
					var duur := int(b["duur"])
					gelijk(int(b["eind"]), begin + duur, wat + ": uit = begin + duur")
					var keuzes: Array = b["keuzes"]
					gelijk(keuzes.size(), 4, wat + ": vier tijden")
					waar(keuzes.has(int(b["eind"])), wat + ": het goede antwoord staat erbij")
					var uniek := {}
					for t in keuzes:
						uniek[int(t)] = true
						waar(int(t) >= begin, wat + ": nooit vóór het begin (%d)" % int(t))
						var woord := Beurt.tijd(int(t), band)
						gelijk(Ui.mist_tekens(Beurt.klokje(int(t)) + " " + woord).size(), 0,
							wat + ": %s staat in de letters" % woord)
						if band < 5:
							waar(int(t) <= Beurt.LAATST_12, wat + ": op de klok van twaalf uur (%s)" % woord)
					gelijk(uniek.size(), 4, wat + ": vier verschillende tijden")
					gelijk(keuzes, Beurt.maak(band, n, nr, zaad)["keuzes"], wat + ": steeds dezelfde volgorde")
					gelijk((b["liever"] as Array).size(), 3, wat + ": drie afleiders")
					var deel := 0
					for blok in b["blokjes"]:
						deel += int(blok)
						if band < 5:
							waar(int(blok) in [15, 30, 45, 60], wat + ": een klokje is een uur of een deel")
					gelijk(deel, duur, wat + ": de klokjes zijn samen de duur")
					match band:
						3:
							gelijk(begin % 60, 0, wat + ": op het hele uur")
							gelijk(duur % 60, 0, wat + ": hele uren")
						4:
							waar(begin % 15 == 0 and duur % 15 == 0, wat + ": hele, halve en kwartieren")
							waar(begin >= 6 * 60 and int(b["eind"]) <= 11 * 60, wat + ": 's avonds")
						5:
							gelijk(begin % 5, 0, wat + ": op vijf minuten")
							waar(begin >= 18 * 60 and begin < 20 * 60, wat + ": om 18 of 19 uur")
							var duur2 := int(b["duur2"])
							gelijk(int(b["begin2"]), int(b["eind"]), wat + ": de tweede film begint als de eerste uit is")
							gelijk(int(b["eind2"]), int(b["begin2"]) + duur2, wat + ": en duurt duur2")
							waar(int(b["eind2"]) < 24 * 60, wat + ": voor middernacht")
							var k2: Array = b["keuzes2"]
							gelijk(k2.size(), 4, wat + ": vier tijdsduren")
							waar(k2.has(duur2), wat + ": de goede duur staat erbij")
							var u2 := {}
							for m in k2:
								u2[int(m)] = true
								waar(int(m) > 0, wat + ": een duur is meer dan nul")
								gelijk(Ui.mist_tekens(Beurt.ICOON + " " + Beurt.duur_tekst(int(m))).size(), 0,
									wat + ": de duur staat in de letters")
							gelijk(u2.size(), 4, wat + ": vier verschillende tijdsduren")
	for s in ["3 uren", "4 heel", "4 half", "4 kwart", "5 over", "5 los"]:
		waar(soorten.has(s), "soort %s komt voor" % s)

## Groep 5 mostly crosses the hour: that is where the forgotten hour is.
func test_groep_5_gaat_meestal_over_het_uur() -> void:
	var over := 0
	var alle := 0
	for n in range(1, 9):
		for nr in 9:
			var b := Beurt.maak(5, n, nr, Beurt.ZAAD + nr)
			alle += 1
			if int(b["begin"]) % 60 + int(b["duur"]) % 60 >= 60:
				over += 1
				# (the hotel plays groep 5 from seven guests on: films of an hour
				# and more, so the forgotten hour is never before the start)
				if int(b["duur"]) >= 60:
					waar((b["liever"] as Array).has(int(b["eind"]) - 60),
						"N %d: het vergeten uur is een afleider" % n)
	waar(over * 2 > alle, "meestal over het uur heen (%d van %d)" % [over, alle])

# -------------------------------------------------------------- aanmelding

func test_de_definitie_op_het_dakterras() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt film")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "Zomerbioscoop", "de naam")
	gelijk(str(d.get("kamer", "")), KAMER, "het spel staat op het dakterras")
	gelijk(d.get("stub", true), false, "geen stub: de beurt loopt van begin tot eind")
	waar(not bool(d.get("vrij", false)), "een rekenspel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), RUST, "de knop hangt aan het scherm")
	gelijk(str(hs.get("rust", "")), RUST, "aan het opgerolde scherm")
	gelijk(str(hs.get("icoon", "")), Beurt.KNOP_ICOON, "pictogram")
	gelijk(str(hs.get("label", "")), Beurt.T_KNOP, "pictogram én woord")
	for m in ["film_scherm", "film_stoel"]:
		waar((d.get("modellen", {}) as Dictionary).has(m), "%s wordt aangemeld" % m)
		waar(Art.heeft_model(m), "en Art kent %s" % m)
	var rust: Array = d.get("rust", [])
	gelijk(rust.size(), 1, "één rustspul: het scherm")
	gelijk(str((rust[0] as Dictionary).get("id", "")), RUST, "met het id van de knop")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), "film", "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: op het dakterras")
	waar(Ui.keur_taak("film", str(taak.get("tekst", ""))), "het briefje heeft ≤ 6 woorden")
	var unlock: Callable = d["unlock"]
	waar(not unlock.call(0, 4), "zonder gasten niet")
	waar(unlock.call(1, 4), "vanaf de eerste gast")

## The screen stands against the back railing under the lights, between the
## lantern and the lift house, its sheet over the flower box; the chairs stand
## on the deck clear of the bench, the lift's way out and the telescope corner.
func test_het_scherm_en_de_stoelen_staan_vrij() -> void:
	var r := Rooms.get_kamer(KAMER)
	waar(r != null, "het dakterras bestaat")
	if r == null:
		return
	var lift: Dictionary = r.lift
	var x0 := 999
	var x1 := -999
	var hoog := 0
	for vox in Modellen.scherm({"open": 1, "beeld": 2}):
		x0 = mini(x0, int(vox["x"]))
		x1 = maxi(x1, int(vox["x"]))
		hoog = maxi(hoog, int(vox["y"]))
	waar(Spel.SCHERM_X + x1 < float(lift["at"]) - 7.0, "het scherm laat het lifthuis vrij")
	waar(Spel.SCHERM_X + x0 > 10.0, "en de lantaarn in de hoek")
	waar(hoog >= 30, "het hangt hoog, onder de lampjes (%d)" % hoog)
	waar(not Rooms._in_mijd(r, Spel.SCHERM_X, Spel.SCHERM_Z, 0.0), "niet in de hoek van de telescoop")
	var zone: Dictionary = r.zones["sterren"]
	for i in Spel.STOELEN.size():
		var p: Vector2 = Spel.STOELEN[i]
		var wat := "stoel %d (%s)" % [i, str(p)]
		waar(p.x - 5.0 > 11.0, wat + ": vrij van het bankje")
		waar(p.x + 5.0 < float(zone["x0"]) or p.y - 16.0 > float(zone["z1"]), wat + ": vrij van de telescoop")
		waar(p.y - 17.0 > 12.0, wat + ": een rij voor het scherm")
		waar(p.x + 5.0 < float(lift["at"]), wat + ": vrij van de weg uit de lift")
		waar(p.y < float(r.d) - 10.0 and p.x < float(r.w) - 10.0, wat + ": op het dek")
		var zit := Spel.zitplek(i)
		waar(zit.y < p.y and zit.y > p.y - 16.0, wat + ": het dier zit erin")
		for j in range(i + 1, Spel.STOELEN.size()):
			var q: Vector2 = Spel.STOELEN[j]
			waar(absf(p.x - q.x) >= 10.0 or absf(p.y - q.y) >= 16.0, wat + ": los van stoel %d" % j)

## Every model bakes at every scale, closed, open and with every frame; the
## frames differ from each other and from the blank sheet.
func test_de_modellen_bakken() -> void:
	var gezien := {}
	for beeld in range(0, Modellen.BEELDEN + 1):
		var g := Modellen.beeld_van(beeld)
		gelijk(g.size(), Modellen.BREED * Modellen.HOOG, "beeld %d vult het laken" % beeld)
		gezien[str(g)] = true
		for s in [2, 3, 4]:
			var p = Art.plaat("film_scherm", s, {"open": 1, "beeld": beeld})
			waar(p != null and p.w > 0 and p.h > 0, "het scherm met beeld %d bakt op g=%d" % [beeld, s])
	gelijk(gezien.size(), Modellen.BEELDEN + 1, "zeven verschillende beelden")
	waar(Art.plaat("film_scherm", 2, {}) != null, "het opgerolde scherm bakt")
	gelijk(Modellen.scherm({}).size() < Modellen.scherm({"open": 1}).size(), true, "opgerold is kleiner")
	for s in [2, 3, 4]:
		var p = Art.plaat("film_stoel", s)
		waar(p != null and p.w > 0 and p.h > 0, "de stoel bakt op g=%d" % s)
	var z1 := -999
	for vox in Modellen.stoel():
		z1 = maxi(z1, int(vox["z"]))
	gelijk(z1, -1, "het anker van de stoel is net achter zijn rugleuning")

# ------------------------------------------------------------- het bord

func test_het_bord_is_geen_knop_en_draait() -> void:
	var bord := FilmBord.new()
	gelijk(bord.mouse_filter, Control.MOUSE_FILTER_IGNORE, "een tik gaat erdoorheen")
	bord.meet = func() -> Vector2: return Vector2(340.0, 200.0)
	gelijk(bord.inhoud_maat(), Vector2(340.0, 200.0), "Hits vraagt de maat aan het spel")
	bord.size = Vector2(340.0, floorf(340.0 / FilmBord.verhouding()))
	bord._leg_uit()
	var k := bord.klok_rect()
	var a := bord.affiche_rect()
	waar(k.size.x > 100.0, "de klok is groot (%s)" % str(k))
	waar(not k.intersects(a), "klok en affiche liggen naast elkaar")
	waar(Rect2(Vector2.ZERO, bord.size).grow(1.0).encloses(a), "de affiche past op het bord")
	bord.zet_tijd(20 * 60)
	gelijk(posmod(int(bord.getoond()), 720), 8 * 60, "acht uur")
	bord.draai(20 * 60, 90)
	gelijk(posmod(int(bord.getoond()), 720), 9 * 60 + 30, "de wijzers draaien naar half tien")
	waar(bord.getoond() > 8.0 * 60.0, "vooruit, niet terug")
	bord.zet_blokjes([60, 30], 1)
	gelijk(bord.soort, "blokjes", "groep 4: klokjes")
	gelijk(bord.blokjes, [60, 30], "een heel en een half klokje")
	bord.zet_tekst("duur", "1 uur 50 min", 1)
	gelijk(FilmBord._regels(bord.tekst), ["1 uur", "50 min"], "op twee regels")
	gelijk(FilmBord._regels("35 min"), ["35 min"], "korter dan een uur: één regel")
	bord.free()

# ------------------------------------------------------------- de zinnen

func test_elke_zin_past() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	for zin in [Beurt.T_UIT, Beurt.T_DUUR]:
		var heel := Beurt.zin(zin)
		waar(Ui.keur_regel(SPEL, zin), "past: %s" % zin)
		waar(_zin_ok(heel), "past met pictogram: %s" % heel)
		waar(not zin.contains(Beurt.ICOON), "de kaart zet het pictogram er zelf voor")
	gelijk(Beurt.zin(Beurt.T_UIT), "🎞 Hoe laat is de film uit?", "de kaart van het ontwerp")
	gelijk(Beurt.zin(Beurt.T_DUUR), "🎞 Hoe lang duurt de film?", "en de omgekeerde")
	waar(Ui.keur_taak(SPEL, Beurt.T_TAAK), "het briefje: %s" % Beurt.T_TAAK)
	var alles: Array = [Beurt.ICOON, Beurt.KNOP_ICOON, Beurt.T_KNOP, Beurt.T_TAAK, Beurt.T_LEEG,
		Beurt.T_NAAM, Beurt.KLOK_ANDERS, "🛏", "0123456789:", "uur min"]
	for t in range(0, 24 * 60, 30):
		alles.append(Beurt.klokje(t))
	for zin in alles:
		gelijk(Ui.mist_tekens(str(zin)).size(), 0, "elk teken staat in de fontsubset: %s" % zin)

# ------------------------------------------------------------ een hele beurt

## A whole turn of groep 4 (and the groep-3 fallback) through the real strip:
## the animal sits in the front row, the clock shows the start, the poster the
## clocks, the card asks with four times; one wrong time first — the animal
## sulks, nothing else changes, no film, the same four times come back — then
## the right one: the tick, one star, the film, the hands to the end, the
## applause, and the game closes.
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
		gelijk(World.kamer_nu(), KAMER, wat + ": de camera staat op het dak")
		gelijk(_beeld_op_scherm(), 0, wat + ": het laken hangt, leeg")
		waar(World.decor_plek(RUST, KAMER).is_empty(), wat + ": het opgerolde scherm is weg")
		var stoelen := 0
		for i in 8:
			if not World.decor_plek(Spel.STOEL_ID + str(i), KAMER).is_empty():
				stoelen += 1
		gelijk(stoelen, n, wat + ": een stoel per gast")
		gelijk(str(_stand().get("stap", "")), "uit", wat + ": de vraag")
		var b := _beurt()
		gelijk(b, Beurt.maak(band, n, 0, Beurt.ZAAD + 2), wat + ": de beurt komt uit het zaad")
		var gast := str(_stand().get("gast", ""))
		var d = World.dier(gast)
		waar(d != null and d.kamer == KAMER, wat + ": het dier van de beurt is op het dak")
		if d != null:
			var plek := Spel.zitplek(0)
			waar(absf(d.x - plek.x) + absf(d.z - plek.y) <= 3.0, wat + ": in de voorste stoel")
			gelijk(str(d.pose), "zit", wat + ": het zit")
		gelijk(Games.speler(), gast, wat + ": de spelbalk toont het dier")
		gelijk(_kaart_tekst(KAART_UIT, "Kolom/Regel"), Beurt.zin(Beurt.T_UIT), wat + ": de vraag op de kaart")
		var bord := _bord()
		waar(bord != null, wat + ": de grote klok en de affiche")
		if bord != null:
			gelijk(_klok(), posmod(int(b["begin"]), 720), wat + ": de klok wijst het begin")
			gelijk(bord.soort, "blokjes", wat + ": de affiche toont klokjes")
			gelijk(bord.blokjes, b["blokjes"], wat + ": zoveel klokjes als de film duurt")
		var keuzes := _strook()
		gelijk(keuzes.size(), 4, wat + ": vier tijden (%s)" % str(keuzes))
		waar(keuzes.has(_goed_uit(b)), wat + ": de goede tijd staat erbij")
		for tekst in _knopteksten():
			var delen := tekst.split(" ", false)
			waar(delen.size() == 2 and delen[1].contains(":"), wat + ": klokje en cijfers (%s)" % tekst)
		gelijk(int(State.s["sterren"]), sterren, wat + ": nog geen ster")
		# one miss: the animal sulks, nothing else changes, no film
		var voor := beeld(SPEL)
		_druk(_fout(_goed_uit(b)))
		gelijk(str(_stand().get("stap", "")), "uit", wat + ": een misser, dezelfde vraag")
		gelijk(int(_stand().get("missers", 0)), 1, wat + ": de misser is geteld")
		waar(is_sip(gast), wat + ": het dier is teleurgesteld")
		waar(mis_wolk(KAART_UIT, gast), wat + ": 🔄 Nog een keer")
		gelijk(_kaart_tekst(KAART_UIT, "Kolom/Hulp"), "", wat + ": geen hulpregel")
		gelijk(int(State.s["sterren"]), sterren, wat + ": een misser kost niets en geeft niets")
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), wat)
		gelijk(_beeld_op_scherm(), 0, wat + ": geen film na een misser")
		if bord != null:
			gelijk(bord.film_beeld, 0, wat + ": ook niet op de affiche")
		gelijk(_klok(), posmod(int(b["begin"]), 720), wat + ": de wijzers blijven staan")
		gelijk(str(_strook()), str(keuzes), wat + ": dezelfde vier tijden")
		# the right one
		var hoor := Snd.luister(func() -> void: _druk(_goed_uit(b)))
		waar(hoor.has("ja"), wat + ": het klopt, hoorbaar (%s)" % str(hoor))
		gelijk(str(_stand().get("stap", "")), "af", wat + ": goed")
		gelijk(int(State.s["sterren"]), sterren + 1, wat + ": één ster voor het meedoen")
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, wat + ": één keer geteld voor het niveau")
		gelijk(int((sig.back() as Dictionary)["g"]), 0, wat + ": niet de eerste keer goed")
		gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, wat + ": de volgende beurt is een andere")
		waar(_beeld_op_scherm() >= 1 and _beeld_op_scherm() <= 3, wat + ": de film speelt (%d)" % _beeld_op_scherm())
		if bord != null:
			gelijk(bord.film_beeld, _beeld_op_scherm(), wat + ": en groot op de affiche")
		var gezien := {_beeld_op_scherm(): true}
		for _i in 8:
			await _wacht(0.3)
			gezien[_beeld_op_scherm()] = true
		waar(gezien.has(1) and gezien.has(2) and gezien.has(3), wat + ": drie beelden (%s)" % str(gezien.keys()))
		await _wacht(BEELDEN_S + 0.3 - 2.4)
		gelijk(Games.actief(), SPEL, wat + ": de film is net uit")
		gelijk(_klok(), posmod(int(b["eind"]), 720), wat + ": de wijzers staan op het eind")
		if bord != null:
			gelijk(bord.film_beeld, 0, wat + ": de affiche is weer de affiche")
		await _wacht(FILM_S - BEELDEN_S - 0.3 + DICHT_S)
		gelijk(Games.actief(), "", wat + ": het spel sluit zichzelf")
		waar(not World.decor_plek(RUST, KAMER).is_empty(), wat + ": het scherm is weer opgerold")
		_af()

## Groep 5: the first card (when does it end), the film, then the second card
## the other way round: the clock stands at the start of the second film, the
## poster shows its end, and the child chooses how long it lasts.
func test_een_beurt_groep_5_twee_kaarten() -> void:
	_op()
	_wereld(7, 5)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	gelijk(int(b["band"]), 5, "groep 5")
	var bord := _bord()
	if bord != null:
		gelijk(bord.soort, "duur", "de affiche toont de duur in uren en minuten")
		gelijk(bord.tekst, Beurt.duur_tekst(int(b["duur"])), "zo lang duurt hij")
	for tekst in _knopteksten():
		waar(tekst.contains(":") and tekst.split(":")[0].right(2).to_int() >= 18, "24 uur: %s" % tekst)
	_druk(_goed_uit(b))
	gelijk(str(_stand().get("stap", "")), "duur", "de eerste kaart goed: de tweede vraag is bewaard")
	gelijk(int(State.s["sterren"]), sterren, "de ster komt na de laatste kaart")
	waar(_knoop(KAART_DUUR) == null, "de tweede kaart wacht op de film")
	await _wacht(FILM_S)
	waar(_knoop(KAART_DUUR) != null, "na de film de tweede kaart")
	gelijk(_kaart_tekst(KAART_DUUR, "Kolom/Regel"), Beurt.zin(Beurt.T_DUUR), "hoe lang duurt de film?")
	if bord != null:
		gelijk(_klok(), posmod(int(b["begin2"]), 720), "de klok wijst het begin van de tweede film")
		gelijk(bord.soort, "eind", "de affiche toont de finish")
		gelijk(bord.tekst, Beurt.tijd(int(b["eind2"]), 5), "en hoe laat hij uit is")
	var keuzes := _strook(STROOK_DUUR)
	gelijk(keuzes.size(), 4, "vier tijdsduren")
	waar(keuzes.has(_goed_duur(b)), "de goede staat erbij")
	var voor := beeld(SPEL)
	_druk(_fout(_goed_duur(b), STROOK_DUUR), STROOK_DUUR)
	gelijk(str(_stand().get("stap", "")), "duur", "een misser op de tweede kaart")
	waar(mis_wolk(KAART_DUUR, str(_stand().get("gast", ""))), "🔄 Nog een keer")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "kaart 2")
	gelijk(str(_strook(STROOK_DUUR)), str(keuzes), "dezelfde vier tijdsduren")
	_druk(_goed_duur(b), STROOK_DUUR)
	gelijk(str(_stand().get("stap", "")), "af", "goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	var sig: Array = State.s["signaal"]
	gelijk(int((sig.back() as Dictionary)["g"]), 0, "met een misser: niet de eerste keer goed")
	waar(_beeld_op_scherm() >= 4, "de tweede film speelt (%d)" % _beeld_op_scherm())
	await _wacht(BEELDEN_S + 0.3)
	gelijk(_klok(), posmod(int(b["eind2"]), 720), "de wijzers op het eind van de tweede film")
	await _wacht(FILM_S - BEELDEN_S - 0.3 + DICHT_S)
	gelijk(Games.actief(), "", "en dicht")
	_af()

## The audience: who is awake comes up and sits in a chair facing the screen;
## who sleeps stays in bed; after the right answer they clap.
func test_het_publiek_zit_in_de_stoelen() -> void:
	_op()
	var gasten := _wereld(5, 4)
	var slaper := str(gasten[1]["id"])
	World.slaap(slaper, str(gasten[1]["kamer"]), str(gasten[1]["bed"]))
	waar(World.slaapt(slaper), "één gast slaapt")
	var wakker := 0
	for g in gasten:
		if not str(g["bed"]).is_empty() and str(g["id"]) != slaper:
			wakker += 1
	waar(Games.start(SPEL), "het spel start")
	waar(str(_stand().get("gast", "")) != slaper, "het dier van de beurt is wakker")
	var spel := _spel()
	var plaatsen: Dictionary = spel.stoelen() if spel != null else {}
	gelijk(plaatsen.size(), wakker, "elke wakkere gast met een bed krijgt een stoel")
	waar(not plaatsen.has(slaper), "wie slaapt blijft in bed")
	waar(World.slaapt(slaper), "en slaapt door")
	gelijk(int(plaatsen.get(str(_stand().get("gast", "")), -1)), 0, "het dier van de beurt vooraan")
	for id in plaatsen.keys():
		var d = World.dier(str(id))
		var p := Spel.zitplek(int(plaatsen[id]))
		waar(d != null and d.kamer == KAMER, "%s is op het dak" % id)
		if d != null:
			waar(absf(d.x - p.x) + absf(d.z - p.y) <= 3.0, "%s in zijn stoel" % id)
			gelijk(str(d.pose), "zit", "%s zit" % id)
			gelijk(int(d.face), 1, "%s kijkt naar het scherm" % id)
	_druk(_goed_uit(_beurt()))
	await _wacht(BEELDEN_S + 0.5)
	var klappen := 0
	for id in plaatsen.keys():
		var d = World.dier(str(id))
		if d != null and str(d.staat) == "blij":
			klappen += 1
	gelijk(klappen, plaatsen.size(), "na de film klapt iedereen")
	await _wacht(FILM_S + DICHT_S)
	gelijk(Games.actief(), "", "dicht")
	for id in plaatsen.keys():
		var d = World.dier(str(id))
		waar(d == null or str(d.pose) != "zit" or str(d.staat) != "pose", "%s zit niet meer op de grond" % id)
	_af()

## Whoever strays from his chair during the turn is sent back to it and sits
## down again (a guest starts to wander after a cheer or a long wait).
func test_wie_wegloopt_gaat_terug_naar_zijn_stoel() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gast := str(_stand().get("gast", ""))
	World.ga(gast, 70.0, 80.0)
	var d = World.dier(gast)
	waar(d != null and absf(d.x - 70.0) < 1.0, "het dier loopt weg")
	await _wacht(Spel.BLIJF_S + 0.3)
	d = World.dier(gast)
	var p := Spel.zitplek(0)
	waar(d != null and absf(d.x - p.x) + absf(d.z - p.y) <= 2.0, "het dier is terug in zijn stoel")
	if d != null:
		gelijk(str(d.pose), "zit", "en zit weer")
	_af()

func test_meteen_goed() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	_druk(_goed_uit(_beurt()))
	var sig: Array = State.s["signaal"]
	gelijk(int((sig.back() as Dictionary)["g"]), 1, "meteen goed")
	await _wacht(FILM_S + DICHT_S)
	gelijk(Games.actief(), "", "dicht")
	waar(Games.start(SPEL), "nog een keer")
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt")
	waar(str(_beurt()["soort"]) != str(Beurt.maak(4, 4, 0, Beurt.ZAAD + 2)["soort"]),
		"vraagt iets anders")
	_af()

## Nobody with a bed: the screen says there are no guests yet and closes.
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

## The rolled-up screen stands on the roof while nobody plays and the entry
## hangs ON it; a turn takes it away and lets its own down; afterwards it is
## rolled up again.
func test_het_opgerolde_scherm() -> void:
	_op()
	_wereld(3, 4)
	World.naar(KAMER)
	Games.hersteek()
	var rust := World.decor_plek(RUST, KAMER)
	waar(not rust.is_empty(), "het scherm staat op het dak als er niet gespeeld wordt")
	gelijk(float(rust.get("x", 0)), Spel.SCHERM_X, "op zijn plek")
	gelijk(int((rust.get("params", {}) as Dictionary).get("open", 0)), 0, "opgerold")
	var knop := Hits.spot("spel_" + SPEL)
	waar(knop != null, "de knop hangt op het dakterras")
	if knop != null:
		gelijk(knop.obj, RUST, "aan het scherm")
	waar(Hits.spot("spel_sterren") != null, "naast de knop van de telescoop")
	waar(Games.start(SPEL), "het spel start")
	waar(World.decor_plek(RUST, KAMER).is_empty(), "het rustspul gaat weg")
	waar(not World.decor_plek(SCHERM, KAMER).is_empty(), "het eigen scherm hangt er")
	Games.stop()
	waar(World.decor_plek(SCHERM, KAMER).is_empty(), "na het spel is het eigen scherm weg")
	waar(World.decor_plek(Spel.STOEL_ID + "0", KAMER).is_empty(), "en de stoelen")
	waar(not World.decor_plek(RUST, KAMER).is_empty(), "en is het scherm weer opgerold")
	_af()

# ------------------------------------------------------- op vier schermen

## The real shell on the four screens: every element of the game is inside the
## frame and finds a real place, the board stands clear of the card and its
## strip, and neither the animal of the turn nor the screen hides behind it.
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
			gelijk(_strook().size(), 4, "%s: vier tijden op de strook" % wat)
			_keur_bord(wat)
			if band == 5:
				# straight to the second card, as a reload during the film would
				Games.stop()
				State.spel_data(SPEL)["stand"]["stap"] = "duur"
				waar(Games.start(SPEL), "%s: de tweede kaart" % wat)
				for _f in 6:
					await boom.process_frame
				_keur(kader.size, wat + " kaart 2")
				gelijk(_strook(STROOK_DUUR).size(), 4, "%s: vier tijdsduren op de strook" % wat)
				_keur_bord(wat + " kaart 2")
				var st := _knoop(STROOK_DUUR)
				if st != null:
					var r: Rect2 = Hits.debug().get(STROOK_DUUR, {}).get("rect", Rect2())
					waar(r.end.x <= kader.size.x + 0.5, "%s: de strook past in de breedte (%s)" % [wat, str(r)])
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

## The board: big enough, clear of the card, the strip, the animal and the screen.
func _keur_bord(wat: String) -> void:
	var dbg := Hits.debug()
	waar(dbg.has(BORD), "%s: het bord staat er" % wat)
	if not dbg.has(BORD):
		return
	var b: Rect2 = dbg[BORD]["rect"]
	waar(b.size.x >= Spel.BORD_MIN - 0.5, "%s: het bord is groot (%s)" % [wat, str(b)])
	var gast := str(_stand().get("gast", ""))
	var dier := World.vlak_van_dier(gast)
	if dier.size.x > 0.0:
		waar(not b.has_point(dier.get_center()),
			"%s: het dier zit niet achter het bord (%s, %s)" % [wat, str(b), str(dier)])
	var scherm := World.vlak_van("film_scherm", Spel.SCHERM_X, Spel.SCHERM_Z, 0.0, {"open": 1, "beeld": 0})
	if Ui.staand():
		# an upright phone (2026-12-22): the board lies OVER the small sheet, or its
		# clock has numbers of nine units; the film plays on the poster (`_film`),
		# which is far larger than the sheet ever was there
		# 2026-12-29: the roof got a core and is drawn 1.4 times larger on a phone,
		# the sheet with it (57 -> 80 units wide), while the poster kept its size —
		# the board already had the whole width.  So the poster is as large as it
		# was (twice the old sheet, 114) and still far larger than the sheet is now.
		var affiche := _bord().affiche_rect().size.x if _bord() != null else 0.0
		waar(affiche >= 114.0 and affiche >= 1.4 * scherm.size.x,
			"%s: de film is groot te zien op de affiche (%.1f, %s)" % [wat, affiche, str(scherm)])
	elif scherm.size.x > 0.0:
		waar(not b.has_point(scherm.get_center()),
			"%s: de film is te zien (%s, %s)" % [wat, str(b), str(scherm)])
	for id in [KAART_UIT, STROOK_UIT, KAART_DUUR, STROOK_DUUR]:
		if dbg.has(id):
			var andere: Rect2 = dbg[id]["rect"]
			var snij := b.intersection(andere)
			waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
				"%s: het bord ligt niet over %s (%s, %s)" % [wat, id, str(b), str(andere)])

## Every spot of the game: inside the frame, never `krap`, and a real tap target.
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

# ------------------------------------------- golf 2: rekenen eerst (R1, R2)

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

## R1 (wave 2, owner: "rekenen moet minstens 50% van de interactie zijn"): in a
## whole turn — from the start, the entry tap not counted — the maths taps
## outnumber everything else by at least one, in every group and for a small
## and a large hotel.  A turn needs one tap per card (groep 5: two): the film
## plays by itself and the game closes by itself.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	# the hotel plays groep 5 from seven guests on (`Sommen.band_van_n`)
	for geval in [[1, 3, true], [2, 3, false], [3, 4, false], [4, 4, true], [6, 4, false],
			[7, 5, true], [8, 5, false]]:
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
		gelijk(str(_stand().get("stap", "")), "uit", "%s: de vraag staat er" % wat)
		if mis:
			_tel("reken")
			_druk(_fout(_goed_uit(b)))
			gelijk(str(_stand().get("stap", "")), "uit", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk(_goed_uit(b))
		if band >= 5:
			gelijk(str(_stand().get("stap", "")), "duur", "%s: dan de tweede kaart" % wat)
			await _wacht(FILM_S)
			_tel("reken")
			_druk(_goed_duur(b), STROOK_DUUR)
		gelijk(str(_stand().get("stap", "")), "af", "%s: het goede antwoord rondt af" % wat)
		await _wacht(FILM_S + DICHT_S)
		gelijk(Games.actief(), "", "%s: het spel sluit zichzelf, zonder tik" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("film " + wat, _teller, va_b)
		_af()

## R2 (wave 2): a question that was answered wrong comes back UNCHANGED after
## any exit — ⬅ Terug, a reload, a new day (`Hotel.morgen`), another band,
## another hotel size, the animal on the game bar — until it is answered right;
## only then is the next turn new.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var regel := _kaart_tekst(KAART_UIT, "Kolom/Regel")
	var keuzes := _strook()
	var teksten := _knopteksten()
	var kijker := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != kijker:
			ander = str(gasten[i]["id"])
			break
	_druk(_fout(_goed_uit(b)))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder",
			"het dier op de balk"]:
		Games.stop()
		match stap:
			"herladen":
				var terug = JSON.parse_string(JSON.stringify(State.s))
				State.s["spel"] = (terug as Dictionary).get("spel", State.s.get("spel", {}))
				gelijk(typeof(_stand().get("N", 0)), TYPE_FLOAT, "na JSON is N een kommagetal")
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
		gelijk(str(_stand().get("stap", "")), "uit", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde film, dezelfde tijden" % stap)
		gelijk(_kaart_tekst(KAART_UIT, "Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier tijden" % stap)
		gelijk(str(_knopteksten()), str(teksten), "%s: in dezelfde volgorde" % stap)
		gelijk(_klok(), posmod(int(b["begin"]), 720), "%s: dezelfde begintijd op de klok" % stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier zit vooraan, bij dezelfde vraag")
	_druk(_goed_uit(b))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	gelijk(int(_stand().get("dag", -1)), 3, "van vandaag")
	_af()

## R2 on the second card of groep 5: a miss there, ⬅ Terug and a new day — the
## same second question comes back; the first one is not asked again.
func test_de_tweede_kaart_komt_ook_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(7, 5, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	_druk(_goed_uit(b))
	await _wacht(FILM_S)
	var keuzes := _strook(STROOK_DUUR)
	gelijk(keuzes.size(), 4, "de tweede kaart staat er")
	_druk(_fout(_goed_duur(b), STROOK_DUUR), STROOK_DUUR)
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	Hotel.morgen()
	waar(Games.start(SPEL), "terug, de volgende dag")
	gelijk(str(_stand().get("stap", "")), "duur", "de tweede vraag staat nog open")
	waar(_knoop(KAART_UIT) == null, "de eerste wordt niet nog eens gevraagd")
	gelijk(str(_strook(STROOK_DUUR)), str(keuzes), "dezelfde vier tijdsduren")
	gelijk(_klok(), posmod(int(b["begin2"]), 720), "de klok op het begin van de tweede film")
	_druk(_goed_duur(b), STROOK_DUUR)
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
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

## After a nap against guessing (`ui/dutje.gd`, owner 2026-11-19: "1 na dutje")
## both cards come back with the right answer and three wrong ones that were
## not shown before (where there are three more slips in line), in an order of
## their own — the same every time it is built (a reload).
func test_na_een_dutje_nieuwe_foute_keuzes() -> void:
	for geval in [[4, 3, 0], [4, 6, 1], [5, 7, 0], [5, 8, 2]]:
		var band: int = geval[0]
		var b: Dictionary = Beurt.maak(band, int(geval[1]), int(geval[2]), 11)
		var wat := "band %d N %d" % [band, int(geval[1])]
		var nieuw := Beurt.na_dutje(int(b["eind"]), b["liever"], Beurt.afleiders_eind(band,
			int(b["begin"]), int(b["duur"]), b["liever"]), 1)
		gelijk(nieuw.size(), 4, "%s: vier tijden" % wat)
		waar(nieuw.has(int(b["eind"])), "%s: de goede tijd staat erop" % wat)
		var oud_fout := 0
		for v in nieuw:
			if (b["liever"] as Array).has(v):
				oud_fout += 1
		waar(oud_fout < 3, "%s: niet dezelfde drie foute tijden (%s, was %s)" % [wat, str(nieuw), str(b["keuzes"])])
		gelijk(nieuw, Beurt.na_dutje(int(b["eind"]), b["liever"], Beurt.afleiders_eind(band,
			int(b["begin"]), int(b["duur"]), b["liever"]), 1), "%s: elke keer dezelfde" % wat)
		if band >= 5:
			var nieuw2 := Beurt.na_dutje(int(b["duur2"]), b["liever2"], Beurt.afleiders_duur(
				int(b["begin2"]), int(b["duur2"]), b["liever2"]), 1)
			waar(nieuw2.has(int(b["duur2"])), "%s: de goede duur staat op kaart 2" % wat)
			gelijk(nieuw2.size(), 4, "%s: vier duren" % wat)

# ------------------------------------------------- de staande telefoon

## An upright phone (AGENTS.md §4 "Staand"), in the real shell: the S23 in a
## Chrome tab (the room 318 high in a game) and full screen (422).
const STAANDE := [Vector2i(360, 660), Vector2i(360, 780)]
var _st_vp: SubViewport = null
var _st_bewaard: Dictionary = {}
var _st_rust := false

func _st_beelden(n: int) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

func _staand_op(maat: Vector2i) -> void:
	_st_bewaard = State.s.duplicate(true)
	_st_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
	_st_vp = SubViewport.new()
	_st_vp.size = maat
	_st_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(Engine.get_main_loop() as SceneTree).root.add_child(_st_vp)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	_st_vp.add_child(shell)
	await _st_beelden(4)

## A fresh hotel of `n` guests in this shell, and the game started in it.
func _staand_beurt(n: int, band: int, dag := 2) -> bool:
	Games.stop()
	_wereld(n, band, dag)
	Hotel.start()
	await _st_beelden(3)
	var ok := Games.start(SPEL)
	await _st_beelden(6)
	Hits.plaats()
	return ok

func _staand_af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_st_vp.queue_free()
	await _st_beelden(1)
	Ui.registreer_lagen(null, null, null)
	Ui.vergeet_scherm()
	Ui.zet_rust_modus(_st_rust)
	State.nieuw_spel()
	State.s = _st_bewaard
	Games.hersteek()

## The board, laid out on an upright phone, lies whole in the ROOM part, never
## over the animal of the turn, and the animal stands whole in the room.
func _keur_staand(bord_id: String, gast: String, wat: String) -> Rect2:
	Hits.plaats()
	waar(Ui.staand(), "%s: een staande telefoon" % wat)
	var d: Dictionary = Hits.debug().get(bord_id, {})
	waar(not d.is_empty(), "%s: het bord staat er" % wat)
	if d.is_empty():
		return Rect2()
	var b: Rect2 = d["rect"]
	var kamer := Ui.kamer_deel()
	waar(kamer.grow(0.5).encloses(b), "%s: het bord %s in de kamer %s" % [wat, str(b), str(kamer)])
	var dier := World.vlak_van_dier(gast)
	var snij := b.intersection(dier)
	waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
		"%s: het bord %s ligt niet over het dier van de beurt %s" % [wat, str(b), str(dier)])
	waar(kamer.grow(2.0).encloses(dier), "%s: het dier %s staat heel in de kamer" % [wat, str(dier)])
	return b

func test_staand_is_de_klok_groot_en_zit_het_dier_eronder() -> void:
	for maat in STAANDE:
		await _staand_op(maat)
		for band in [4, 5]:
			var wat := "%s groep %d" % [str(maat), band]
			waar(await _staand_beurt(5 if band == 4 else 7, band), "%s: het spel start" % wat)
			var b := _keur_staand(BORD, str(_stand().get("gast", "")), wat)
			# in the corner beside the screen the clock was 88 wide, its numbers 9 high
			waar(_bord() != null and _bord().klok_rect().size.x >= 160.0, "%s: de klok is groot (%s)" % [wat, str(b)])
		await _staand_af()

## The chairs of an upright phone: on the deck, apart from each other, and off
## the lift's way out.
func test_staand_staan_de_stoelen_op_het_dak() -> void:
	gelijk(Spel.STOELEN_STAAND.size(), Spel.STOELEN.size(), "evenveel stoelen")
	var r := Rooms.get_kamer(KAMER)
	for i in Spel.STOELEN_STAAND.size():
		var p: Vector2 = Spel.STOELEN_STAAND[i]
		waar(p.x - 5.0 >= 0.0 and p.x + 5.0 <= float(r.w) and p.y <= float(r.d) and p.y - 17.0 >= 0.0, "stoel %d %s op het dak" % [i, str(p)])
		waar(p.y - 17.0 > 20.0, "stoel %d laat de lift vrij" % i)
		for j in range(i + 1, Spel.STOELEN_STAAND.size()):
			var q: Vector2 = Spel.STOELEN_STAAND[j]
			waar(absf(p.x - q.x) >= 11.0 or absf(p.y - q.y) >= 17.0, "stoel %d en %d los van elkaar" % [i, j])
