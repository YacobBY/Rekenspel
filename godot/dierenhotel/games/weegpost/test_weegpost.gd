extends Proef
## De pakjesweger — de postkamer (2026-12-15), headless.
##
## Phase 1: the pure turn logic of `WeegpostBeurt` per group and per day — the
## scale rule, the questions with their known slips, the real strip
## (`Afleiders.vier`, `spreid`) with exactly one right answer, what the board
## shows before each tap, and the text rules (HOTEL.md §9).  Phase 2: the turn
## in the postkamer with the real Rekenwacht (R1, R2), on four screens.

const SPEL := "weegpost"
const KAMER := "postkamer"
const KAART := "wp_kaart"
const STROOK := "wp_kaart_keuzes"
const BORD := "wp_bord"
const WEGER := "wp_weger"
const LEEG := "wp_leeg"
const Telefoonproef := preload("res://tests/telefoonproef.gd")
const Beurt := preload("res://games/weegpost/beurt.gd")
const Modellen := preload("res://games/weegpost/modellen.gd")
const Spel := preload("res://games/weegpost/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## Every N (1 … 8) and sixty days of one group: same day, same turn; two
## questions, at least three distinct plausible slips each, the real strip of
## four holds the answer exactly once, everything inside the card's range.
func _elke(band: int, fn: Callable) -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var b := Beurt.maak(n, band, dag)
			var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
			gelijk(str(b), str(Beurt.maak(n, band, dag)), "%s: dezelfde dag, dezelfde beurt" % wat)
			var vragen: Array = b["vragen"]
			gelijk(vragen.size(), 2, "%s: twee vragen" % wat)
			for v in vragen:
				var goed := int(v["goed"])
				var liever: Array = v["liever"]
				var laag := int(v["min"])
				var hoog := int(v["max"])
				waar(goed >= laag and goed <= hoog, "%s, %s: antwoord %d in %d … %d" % [wat, v["soort"], goed, laag, hoog])
				waar(hoog <= 2000, "%s, %s: de strook gaat niet boven 2000" % [wat, v["soort"]])
				waar(liever.size() >= 3, "%s, %s: minstens drie afleiders" % [wat, v["soort"]])
				var gezien := {}
				for l in liever:
					waar(int(l) >= laag and int(l) <= hoog and int(l) != goed,
						"%s, %s: afleider %d in bereik en niet %d" % [wat, v["soort"], int(l), goed])
					waar(not gezien.has(int(l)), "%s, %s: afleider %d één keer" % [wat, v["soort"], int(l)])
					gezien[int(l)] = true
				var i := vragen.find(v)
				var strook := _getallen(v, i, dag)
				gelijk(strook.size(), 4, "%s, %s: een strook van vier" % [wat, v["soort"]])
				gelijk(strook.count(goed), 1, "%s, %s: het antwoord precies één keer" % [wat, v["soort"]])
				var uniek := {}
				for s in strook:
					uniek[s] = true
					waar(s >= laag and s <= hoog, "%s, %s: %d op de strook ligt in bereik" % [wat, v["soort"], s])
				gelijk(uniek.size(), 4, "%s: vier verschillende" % wat)
				gelijk(str(strook), str(_getallen(v, i, dag)), "%s: dezelfde strook na een misser" % wat)
				var genoemd := 0
				for l in liever:
					if strook.has(int(l)):
						genoemd += 1
				waar(genoemd >= 1, "%s, %s: een genoemde fout staat op de strook" % [wat, v["soort"]])
				waar(Ui.keur_regel(SPEL, "%s %s" % [str(v["icoon"]), str(v["zin"])]), "%s: kaartzin %s" % [wat, v["zin"]])
			fn.call(n, b)

## The strip of question `i` (0 = v1, 1 = v2) on day `dag`, built exactly as the
## game screen builds it (`spel.gd::_kaart_neer` → `Ui._getal_keuzes`).
func _getallen(v: Dictionary, i: int, dag: int, nr := 0) -> Array[int]:
	var stap := "v1" if i == 0 else "v2"
	var zaad: int = Beurt.kaart_zaad(KAART + stap, dag, nr)
	return Afleiders.vier(int(v["goed"]), zaad, {"liever": v["liever"], "min": int(v["min"]),
		"max": int(v["max"]), "spreid": true})

func _namen(v: Dictionary, i: int, dag: int) -> Array[String]:
	var uit: Array[String] = []
	for g in _getallen(v, i, dag):
		uit.append("Kn%d" % g)
	return uit

## `spreid`: over N = 1 … 8 × 60 days per group each of the four places holds
## the right answer in 10–45 % of the turns, per card.
func test_de_plek_van_het_antwoord_wisselt() -> void:
	for band in [4, 5]:
		for i in 2:
			var plek := [0, 0, 0, 0]
			var totaal := 0
			for n in range(1, 9):
				for dag in range(1, 61):
					var v: Dictionary = (Beurt.maak(n, band, dag)["vragen"] as Array)[i]
					var strook := _getallen(v, i, dag)
					plek[strook.find(int(v["goed"]))] += 1
					totaal += 1
			for p in 4:
				var deel := float(plek[p]) / float(totaal)
				waar(deel >= 0.10 and deel <= 0.45,
					"groep %d, kaart %d: plek %d heeft %.0f %% (%s)" % [band, i + 1, p + 1, deel * 100.0, str(plek)])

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
				gelijk(str(a), str(Beurt.maak(n, band, dag)), "groep %d: nummer 0 is de beurt zonder nummer" % band)
				totaal += 1
				if str(a["vragen"]) == str(b["vragen"]):
					zelfde += 1
		waar(float(zelfde) / float(totaal) <= 0.25,
			"groep %d: de tweede beurt van een dag is meestal een andere (%d van %d gelijk)" % [band, zelfde, totaal])

## Groep 4: whole kilos on a dial to 20 kg, never on a number of the dial;
## card 2 together or heavier, always across the ten.
func test_groep4_hele_kilos() -> void:
	var soorten := {}
	_elke(4, func(n: int, b: Dictionary) -> void:
		var w := int(b["W"])
		var q := int(b["Q"])
		var a := int(b["uitkomst"])
		gelijk(str(b["eenheid"]), "kg", "groep 4: kilo's")
		gelijk(int(b["max"]), 20, "groep 4: de plaat tot 20 kg")
		waar(w >= n + 6 and w <= n + 11, "groep 4: W = N + 6 + r (%d, %d)" % [n, w])
		waar(w % 5 != 0 and w < 20, "groep 4: W staat nooit op een getal van de plaat (%d)" % w)
		gelijk(str(b["vragen"][0]["soort"]), "lees_kg", "groep 4: eerst aflezen")
		gelijk(int(b["vragen"][0]["goed"]), w, "groep 4: kaart 1 is W")
		gelijk(str(b["vragen"][0]["zin"]), Beurt.T_KILO, "groep 4: hoeveel kilo?")
		var soort := str(b["soort"])
		soorten[soort] = true
		gelijk(int(b["vragen"][1]["goed"]), a, "groep 4: kaart 2 is de uitkomst")
		waar(a != q and a != w, "groep 4: de uitkomst is geen kaartje (%d, %d, %d)" % [w, q, a])
		if a <= 20:
			waar(a % 5 != 0, "groep 4: de uitkomst staat niet op de plaat (%d)" % a)
		if soort == Beurt.SAMEN:
			gelijk(a, w + q, "groep 4: samen")
			waar(w % 10 + q % 10 >= 10, "groep 4: %d + %d gaat over het tiental" % [w, q])
			waar(a <= 39, "groep 4: samen hooguit 39 (%d)" % a)
			gelijk(str(b["vragen"][1]["zin"]), Beurt.T_SAMEN, "groep 4: samen?")
		else:
			gelijk(soort, Beurt.ZWAARDER, "groep 4: samen of zwaarder")
			gelijk(a, w - q, "groep 4: zwaarder")
			waar(w % 10 < q, "groep 4: %d − %d gaat over het tiental" % [w, q])
			waar(a >= 2, "groep 4: minstens 2 kilo zwaarder")
			gelijk(str(b["vragen"][1]["zin"]), Beurt.T_ZWAARDER, "groep 4: zwaarder?"))
	waar(soorten.has(Beurt.SAMEN) and soorten.has(Beurt.ZWAARDER), "groep 4: samen en zwaarder komen allebei voor")
	gelijk(str(Beurt.liever_kilo(13, 20)), str([16, 12, 8, 15, 9, 19]),
		"13: halve streepjes als kilo's, terug vanaf 15, een getal — nooit 12 én 14")
	# never a slip at w − d AND one at w + d (review 2026-12-15: "12, 13, 14")
	for w in [7, 8, 9, 11, 12, 13, 14, 16, 17, 18]:
		var l: Array = Beurt.liever_kilo(w, 20)
		for v in l:
			waar(not l.has(2 * w - int(v)), "%d: niet %d én %d" % [w, int(v), 2 * w - int(v)])
	gelijk(str(Beurt.liever_samen(13, 8, 40)), str([11, 20, 23, 24, 25]), "13 + 8: het tiental vergeten, de buren (niet 20 én 22)")
	gelijk(str(Beurt.liever_zwaarder(13, 6, 20)), str([13, 19, 6, 9, 4, 17, 3]), "13 − 6: per kolom, erbij, de buren (niet 6 én 8)")

## Groep 5: grams on a dial to 2000 g, multiples of 50, never on a number of
## the dial; card 2 the postage step or a weight in kg and g.
func test_groep5_grammen() -> void:
	var soorten := {}
	_elke(5, func(n: int, b: Dictionary) -> void:
		var w := int(b["W"])
		var a := int(b["uitkomst"])
		gelijk(str(b["eenheid"]), "g", "groep 5: grammen")
		gelijk(int(b["max"]), 2000, "groep 5: de plaat tot 2000 g")
		waar(w >= 150 * n + 250 and w <= 150 * n + 650, "groep 5: W = 150·N + 250 + r (%d, %d)" % [n, w])
		waar(w % 50 == 0 and w % 500 != 0 and w <= 1800, "groep 5: W per 50, nooit een getal van de plaat (%d)" % w)
		gelijk(str(b["vragen"][0]["soort"]), "lees_g", "groep 5: eerst aflezen")
		gelijk(int(b["vragen"][0]["goed"]), w, "groep 5: kaart 1 is W")
		var soort := str(b["soort"])
		soorten[soort] = true
		waar(a % 50 == 0 and a % 500 != 0 and a >= 200 and a <= 1850,
			"groep 5: de uitkomst per 50, niet op de plaat (%d)" % a)
		waar(a != w, "groep 5: de uitkomst is niet het kaartje van het pakje")
		if soort == Beurt.TOT:
			var doel := int(b["doel"])
			gelijk(doel, 1 if w < 850 else 2, "groep 5: tot 1 kg of tot 2 kg")
			gelijk(a, doel * 1000 - w, "groep 5: tot de posttrap")
			gelijk(str(b["vragen"][1]["zin"]), Beurt.T_TOT % doel, "groep 5: hoeveel gram nog?")
		else:
			gelijk(soort, Beurt.GRAM, "groep 5: tot of gram")
			gelijk(a, int(b["Q"]), "groep 5: het tweede pakje in gram")
			waar(a > 1000 and a < 2000, "groep 5: tussen 1 en 2 kg (%d)" % a)
			gelijk(str(b["vragen"][1]["zin"]), Beurt.T_IN_GRAM % Beurt.maat(a, "g"), "groep 5: 1 kg 300 g in gram")
		# reading a dial and the postage step: only multiples of 50 on the strip
		var strook := _getallen(b["vragen"][0], 0, 0)
		for i in 2:
			var v: Dictionary = b["vragen"][i]
			if i == 1 and soort == Beurt.GRAM:
				continue
			for l in (v["liever"] as Array):
				waar(int(l) % 50 == 0, "groep 5, %s: afleider %d per 50" % [v["soort"], int(l)])
		waar(strook.size() == 4, "groep 5: een strook"))
	waar(soorten.has(Beurt.TOT) and soorten.has(Beurt.GRAM), "groep 5: tot en gram komen allebei voor")
	gelijk(Beurt.maat(1300, "g"), "1 kg 300 g", "1300 = 1 kg 300 g")
	gelijk(Beurt.maat(1050, "g"), "1 kg 50 g", "1050 = 1 kg 50 g")
	gelijk(Beurt.maat(750, "g"), "750 g", "750 g")
	gelijk(Beurt.maat(13, "kg"), "13 kg", "13 kg")
	gelijk(str(Beurt.liever_gram(1350, 2000)), str([1700, 1150, 1300, 1400, 1250, 1450, 850, 1850]),
		"1350: elk streepje als 100, terug vanaf 1500, één streepje, honderd, een getal")
	gelijk(str(Beurt.liever_tot(1350, 2, 2000)), str([750, 600, 700, 550, 1650, 500, 800, 450]),
		"2000 − 1350: het lenen vergeten, een streepje, een kilo vergeten")
	gelijk(str(Beurt.liever_in_gram(1300, 2000)), str([1030, 1200, 1400, 301, 1350, 1250, 300, 1450]),
		"1 kg 300 g: 1030, 301, 300 en de buren")
	gelijk(str(Beurt.liever_in_gram(1050, 2000)).begins_with("[1500"), true, "1 kg 50 g: 1500 (50 als 500)")

## In groep 5 the reading strip and the postage strip show only multiples of
## 50 (a 1349 beside 1350 would give the answer away).
func test_de_grammenstrook_is_per_50() -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var b := Beurt.maak(n, 5, dag)
			for i in 2:
				if i == 1 and str(b["soort"]) == Beurt.GRAM:
					continue
				for s in _getallen(b["vragen"][i], i, dag):
					waar(s % 50 == 0, "groep 5, %d gasten, dag %d, kaart %d: %d per 50" % [n, dag, i + 1, s])

## Groep 3 (only as a floor, `groep3()`): a dial to 10 kg, together within ten.
func test_groep3_binnen_de_tien() -> void:
	groep3()
	_elke(3, func(_n: int, b: Dictionary) -> void:
		var w := int(b["W"])
		gelijk(int(b["max"]), 10, "groep 3: de plaat tot 10 kg")
		waar(w >= 2 and w <= 9 and w != 5, "groep 3: W in 2 … 9 (%d)" % w)
		gelijk(str(b["soort"]), Beurt.SAMEN, "groep 3: samen")
		waar(int(b["uitkomst"]) <= 9, "groep 3: binnen de tien (%d)" % int(b["uitkomst"])))

## No answer can be read off the board before its tap: card 1 has no tags and
## the weight is never a number of the dial; from card 2 on there are no fine
## marks to count, and neither a tag nor a dial number is the answer.
func test_het_bord_verklapt_niets() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var b := Beurt.maak(n, band, dag)
				var q := {"band": band, "eenheid": str(b["eenheid"]), "max": int(b["max"]),
					"W": int(b["W"]), "soort": str(b["soort"]), "Q": int(b["Q"]), "doel": int(b["doel"])}
				var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
				q["stap"] = "v1"
				var v1 := WeegpostBord.inhoud(q)
				waar(bool(v1["fijn"]), "%s: kaart 1 heeft de fijne streepjes" % wat)
				gelijk((v1["tags"] as Array).size(), 0, "%s: kaart 1 heeft geen kaartjes" % wat)
				var w := int(b["W"])
				waar(not (v1["getallen"] as Array).has(w), "%s: %d staat niet op de plaat" % [wat, w])
				q["stap"] = "v2"
				var v2 := WeegpostBord.inhoud(q)
				var a := int(b["uitkomst"])
				waar(not bool(v2["fijn"]), "%s: bij kaart 2 geen fijne streepjes om te tellen" % wat)
				waar(not (v2["getallen"] as Array).has(a), "%s: %d staat niet op de plaat" % [wat, a])
				for t in v2["tags"]:
					waar(not _noemt(str(t), a), "%s: kaart 2, %s noemt %d niet" % [wat, t, a])
				gelijk(str(v2["tags"][0]), Beurt.maat(w, "kg") if band == 4 else Beurt.in_gram(w),
					"%s: het pakje draagt wat kaart 1 vond" % wat)
				gelijk((v2["tags"] as Array).size(), 2, "%s: en rechts een kaartje of bordje" % wat)

## The needle never covers a number on the dial (speeltest 2026-12-17: near
## 10 kg it ran through the "10"): for every weight on the plate, every face
## size from a phone to a tablet, no point of the needle or its tip lies in the
## digits of a number, and every number stays on the white face.
func test_de_naald_bedekt_geen_getal() -> void:
	var bord := WeegpostBord.new()
	for band in [3, 4, 5]:
		for binnen: float in [40.0, 60.0, 90.0, 140.0]:
			_naald_vrij(bord, binnen, band, "groep %d, %d px" % [band, binnen])
	bord.free()

func _naald_vrij(bord: WeegpostBord, binnen: float, band: int, wat: String) -> void:
	var plaat: Dictionary = Beurt.PLAAT[band]
	var hoogste := float(int(plaat["max"]))
	var wm := bord.wijzer_maten(binnen, band)
	var punt := float(wm["punt"])
	waar(punt > binnen * 0.25, "%s: de naald is lang genoeg (%.1f)" % [wat, punt])
	for g in wm["getallen"]:
		var vak: Rect2 = g[1]
		for hoekpunt in [vak.position, vak.end, Vector2(vak.position.x, vak.end.y),
				Vector2(vak.end.x, vak.position.y)]:
			waar((hoekpunt as Vector2).length() <= binnen + 1.0,
				"%s: %s blijft op de plaat" % [wat, g[0]])
	var w := 0.0
	while w <= hoogste:
		var a := WeegpostBord.hoek(w, hoogste)
		var rich := Vector2(cos(a), sin(a))
		var dwars: Vector2 = rich.orthogonal() * binnen * 0.06
		for i in 41:
			var d := lerpf(-binnen * 0.15, punt, float(i) / 40.0)
			for pt in [rich * d, rich * d + dwars, rich * d - dwars]:
				for g in wm["getallen"]:
					if (g[1] as Rect2).grow(1.0).has_point(pt):
						fout("%s, %s: de naald bedekt %s" % [wat, w, g[0]])
						return
		w += float(plaat["kort"])

## Does text `t` contain the number `n` as a whole number?
func _noemt(t: String, n: int) -> bool:
	var re := RegEx.new()
	re.compile("\\d+")
	for m in re.search_all(t):
		if int(m.get_string()) == n:
			return true
	return false

func test_zinnen_volgen_de_tekstregels() -> void:
	for zin in Beurt.vragen():
		for icoon in [Beurt.ICOON, Beurt.ICOON_LEES, Beurt.ICOON_KAR, Beurt.ICOON_AF]:
			var heel := "%s %s" % [icoon, zin]
			waar(Ui.keur_regel(SPEL, heel), "keur_regel: %s" % heel)
	for zin in Beurt.zinnen() + [Beurt.ICOON, Beurt.ICOON_LEES, Beurt.ICOON_KAR, Beurt.ICOON_AF, "🛏"]:
		gelijk(str(Ui.mist_tekens(zin)), "[]", "elk teken in de fonts: %s" % zin)
		for woord in ["fout", "nee", "jammer", "snel"]:
			waar(not zin.to_lower().contains(woord), "%s: niets straffends (%s)" % [zin, woord])
	waar(Ui.keur_taak(SPEL, Beurt.TAAK), "het briefje heeft ≤ 6 woorden")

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

## `n` guests from the pool, the first ones in a real bed; `kunnen` lifts the
## adaptive cap so the band really is the band the test asks for.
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

func _kies(getal: int) -> bool:
	return _druk("Kn%d" % getal)

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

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

func _weger() -> Dictionary:
	return World.decor_plek(WEGER, KAMER)

func _params() -> Dictionary:
	return _weger().get("params", {})

func _bord() -> WeegpostBord:
	return _knoop(BORD) as WeegpostBord

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _wacht_op_stap(stap: String, max_s := 15.0) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var t0 := Time.get_ticks_msec()
	while str(_stand().get("stap", "")) != stap and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await boom.process_frame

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

# ------------------------------------------------------------- het model

## The scale stands in front of the shelf's right half, inside its own `mijd`,
## clear of the shelf, the sack, nota's desk and the clerk's place; the stamp
## and the cart come only with their params.
func test_de_weger_bakt() -> void:
	var mijd: Dictionary = {}
	for m in Rooms.get_kamer(KAMER).mijd:
		if int(m["x0"]) == 63:
			mijd = m
	waar(not mijd.is_empty(), "de postkamer houdt de vloer onder de weger vrij")
	for params in [{}, {"zegel": true}, {"zegel": true, "kar": 0}, {"zegel": true, "kar": 2, "pakje": "kar"}]:
		var vox := Modellen.weger(params)
		waar(vox.size() > 0, "de weger heeft voxels")
		for v in vox:
			var wx := Spel.WEGER_X + int(v["x"])
			var wz := Spel.WEGER_Z + int(v["z"])
			waar(wx >= 1 and wz >= 1 and wx < 96 and wz < 88, "binnen de postkamer (%d, %d)" % [wx, wz])
			waar(wz > 14, "niet in de vakkenkast (%d, %d)" % [wx, wz])
			waar(wz < 37, "niet bij de zak of de lessenaar (%d, %d)" % [wx, wz])
			if not mijd.is_empty():
				waar(wx >= int(mijd["x0"]) and wx <= int(mijd["x1"]) and wz >= int(mijd["z0"])
					and wz <= int(mijd["z1"]), "binnen de eigen vloer (%d, %d)" % [wx, wz])
			waar(absf(wx - Spel.GAST_X) + absf(wz - Spel.GAST_Z) > 4.0, "niet op de plek van de klerk")
	waar(Modellen.weger({"zegel": true}).size() > Modellen.weger({}).size(), "de zegel komt erbij")
	waar(Modellen.weger({"kar": 0}).size() > Modellen.weger({}).size(), "de kar komt erbij")
	var dubbel := {}
	for v in Modellen.weger({"zegel": true, "kar": 1, "pakje": "kar"}):
		var sl := Vector3i(int(v["x"]), int(v["y"]), int(v["z"]))
		waar(not dubbel.has(sl), "geen voxel twee keer (%s)" % str(sl))
		dubbel[sl] = true

# ------------------------------------------------------------- aanmelding

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt weegpost")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De pakjesweger", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in de postkamer")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), Spel.RUST, "de ingang hangt aan de weger")
	gelijk(str(hs.get("rust", "")), Spel.RUST, "die er in rust staat")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	var rust: Array = d.get("rust", [])
	gelijk(rust.size(), 1, "één stuk rustspul")
	waar(Art.heeft_model(Spel.MODEL), "Art kent de weger")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen klerk")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de postkamer")
	waar(not d.has("wens"), "het spel vervult geen wens")
	gelijk(HotelLeerlijnen.van(SPEL), "meten", "leerlijn meten")

## In rest the scale stands in the postkamer with a parcel on it, and the entry
## button hangs on it.
func test_de_ingang_hangt_aan_de_weger() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(2, 4)
	World.naar(KAMER)
	Games.hersteek()
	var plek := World.decor_plek(Spel.RUST, KAMER)
	waar(not plek.is_empty(), "de weger staat in de postkamer")
	gelijk(str(plek.get("model", "")), Spel.MODEL, "met zijn eigen model")
	waar(Hits.spot("spel_" + SPEL) != null, "de knop 📦 Pakjes hangt eraan")
	_af()

# ------------------------------------------------------------- beurten

## Groep 4: read the dial, a miss first: the clerk sulks, nothing moves; then
## the second parcel joins and the sum is asked; then stamp, cart, star.
func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := 3
	_op()
	_wereld(4, 4, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in de postkamer")
	gelijk(str(_stand().get("stap", "")), "v1", "eerst de eerste vraag")
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de klerk is in de postkamer")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "bij de weger")
	gelijk(Games.speler(), gast, "de klerk staat op de spelbalk")
	waar(not bool(_params().get("zegel", true)), "nog geen zegel")
	gelijk(int(_params().get("kar", 0)), -1, "nog geen kar")
	var bord := _bord()
	waar(bord != null, "de weger staat groot in beeld")
	if bord != null:
		waar(WeegpostBord.fijn(bord.p), "met alle streepjes")
	var b4 := Beurt.maak(4, 4, dag)
	var v1: Dictionary = (b4["vragen"] as Array)[0]
	var v2: Dictionary = (b4["vragen"] as Array)[1]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_LEES, Beurt.T_KILO], "de eerste vraag")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "W en zijn fouten, gebouwd zoals het scherm")
	var w := int(v1["goed"])
	var voor := beeld(SPEL)
	_druk(_foute_knop(w, v1["liever"]))
	waar(is_sip(gast), "de klerk is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets en geeft niets")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "geen hulpregel")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "groep 4")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "dezelfde vier getallen")
	_kies(w)
	gelijk(str(_stand().get("stap", "")), "v2", "nu de tweede vraag")
	await _wacht(Spel.SOM_S + 0.1)
	var zin := Beurt.T_SAMEN if str(b4["soort"]) == Beurt.SAMEN else Beurt.T_ZWAARDER
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, zin], "de tweede vraag")
	gelijk(str(_strook()), str(_namen(v2, 1, dag)), "de uitkomst en zijn fouten")
	bord = _bord()
	if bord != null:
		waar(not WeegpostBord.fijn(bord.p), "de fijne streepjes zijn weg")
		gelijk(str(WeegpostBord.inhoud(bord.p)["tags"]),
			str([Beurt.maat(w, "kg"), Beurt.maat(int(b4["Q"]), "kg")]), "de twee kaartjes")
	waar(not bool(_params().get("zegel", true)), "nog geen zegel na de eerste")
	var signaal := (State.s["signaal"] as Array).size()
	var goed_gehoord := await _hoor(0.0, func() -> void: _kies(int(v2["goed"])))
	waar(goed_gehoord.has("ja"), "dat klopt! (%s)" % str(goed_gehoord))
	gelijk(str(_stand().get("stap", "")), "kar", "de zegel en de kar")
	gelijk(int(State.s["sterren"]), sterren, "de ster komt aan het eind")
	var later := await _luister_tot("af", 15.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	waar(later.has("hoera"), "hoera (%s)" % str(later))
	waar(later.has("sticker") and later.has("kar"), "de zegel en de kar klinken (%s)" % str(later))
	waar(bool(_params().get("zegel", false)), "de zegel zit op het pakje")
	gelijk(str(_params().get("pakje", "")), "kar", "het pakje staat op de kar")
	gelijk(int(_stand().get("kar", 0)), Spel.KAR_N, "de kar is weggereden")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	var sig: Array = State.s["signaal"]
	gelijk(sig.size(), mini(signaal + 1, State.SIGNAAL_MAX), "één keer geteld (State.tel)")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF], "de slotzin")
	waar(_knoop(STROOK) == null, "geen strook meer")
	waar(_bord() == null, "het bord is weg bij de slotkaart")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "de volgende beurt is een andere")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel is vanzelf dicht")
	gelijk(int(State.s["sterren"]), sterren + 1, "nog steeds één ster")
	_af()

## Groep 5 (seven guests: the band needs them): grams, then the postage step
## or a weight in kg and g.
func test_een_beurt_in_groep_5() -> void:
	alleen_spellen([SPEL])
	var dag := 4
	_op()
	_wereld(7, 5, dag)
	var b := Beurt.maak(7, 5, dag)
	waar(Games.start(SPEL), "het spel start")
	var bord := _bord()
	waar(bord != null and int(bord.p.get("max", 0)) == 2000, "groep 5: de plaat tot 2000 g")
	var v1: Dictionary = b["vragen"][0]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_LEES, Beurt.T_GRAM], "in gram")
	waar(_strook().has("Kn%d" % int(v1["goed"])), "het antwoord staat erop")
	_druk(_foute_knop(int(v1["goed"]), v1["liever"]))
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_kies(int(v1["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	var v2: Dictionary = b["vragen"][1]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, str(v2["zin"])], "de tweede vraag")
	bord = _bord()
	if bord != null:
		gelijk((WeegpostBord.inhoud(bord.p)["tags"] as Array).size(), 2, "het pakje en rechts een kaartje")
	_druk(_foute_knop(int(v2["goed"]), v2["liever"]))
	gelijk(str(_stand().get("stap", "")), "v2", "dezelfde vraag")
	waar(not bool(_params().get("zegel", true)), "geen zegel na een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_kies(int(v2["goed"]))
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("missers", 0)), 2, "twee missers")
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	_af()

## Both kinds of card 2 of groep 5 play through (a day of each).
func test_beide_soorten_in_groep_5() -> void:
	alleen_spellen([SPEL])
	var gehad := {}
	for dag in range(2, 30):
		var b := Beurt.maak(7, 5, dag)
		var soort := str(b["soort"])
		if gehad.has(soort):
			continue
		gehad[soort] = true
		_op()
		_wereld(7, 5, dag)
		waar(Games.start(SPEL), "%s: het spel start" % soort)
		_kies(int(b["vragen"][0]["goed"]))
		await _wacht(Spel.SOM_S + 0.1)
		gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, str(b["vragen"][1]["zin"])], "%s: de vraag" % soort)
		var bord := _bord()
		if bord != null:
			gelijk(str(WeegpostBord.inhoud(bord.p)["tags"][1]), WeegpostBord.tag_zij(bord.p), "%s: rechts" % soort)
		_kies(int(b["vragen"][1]["goed"]))
		await _wacht_op_stap("af", 15.0)
		gelijk(str(_stand().get("stap", "")), "af", "%s: af" % soort)
		_af()
		if gehad.size() == 2:
			break
	gelijk(gehad.size(), 2, "tot en gram gespeeld")

func test_een_beurt_in_groep_3() -> void:
	alleen_spellen([SPEL])
	groep3()
	_op()
	_wereld(2, 3, 2)
	var b := Beurt.maak(2, 3, 2)
	waar(Games.start(SPEL), "het spel start")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht_op_stap("af", 15.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt loopt rond")
	_af()

func test_niets_voor_een_goed_antwoord() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(7, 5, 2)
	var b := Beurt.maak(7, 5, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	for i in 3:
		_druk(_foute_knop(int(b["vragen"][0]["goed"]), b["vragen"][0]["liever"]))
		await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(int(State.s["sterren"]), sterren, "geen ster na missers")
	waar(not bool(_params().get("zegel", true)), "geen zegel")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(int(State.s["sterren"]), sterren, "na de eerste vraag nog geen ster")
	_druk(_foute_knop(int(b["vragen"][1]["goed"]), b["vragen"][1]["liever"]))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	waar(not bool(_params().get("zegel", true)), "ook niet na een misser op de tweede")
	gelijk(int(_params().get("kar", 0)), -1, "en geen kar")
	gelijk(int(_stand().get("kar", 0)), 0, "en niets onderweg")
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht_op_stap("af", 15.0)
	gelijk(int(State.s["sterren"]), sterren + 1, "pas na de laatste goede: de ster")
	_af()

func test_herladen_geeft_dezelfde_vraag() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var gast := str(_stand().get("gast", ""))
	var b := Beurt.maak(4, 4, 2)
	var keuzes := _strook()
	_druk(_foute_knop(int(b["vragen"][0]["goed"])))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	State.start_gekozen()
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(typeof(_stand()["missers"]), TYPE_INT, "JSON gaf komma-getallen; ze zijn weer geheel")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is er nog")
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde klerk")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag staat er")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.KAR_EERST + Spel.KAR_S * 1.5)
	var half := int(_stand().get("kar", 0))
	waar(half > 0 and half < Spel.KAR_N, "het pakje half onderweg (%d)" % half)
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(str(_stand().get("stap", "")), "kar", "de kar gaat verder")
	waar(int(_stand().get("kar", 0)) >= half, "vanaf waar hij was")
	waar(bool(_params().get("zegel", false)), "de zegel zit er nog op")
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("kar", 0)), Spel.KAR_N, "en is af")
	Games.stop()
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.remove("dierenhotel.json")
		dir.remove("dierenhotel.json.tmp")
	State.nieuw_spel()
	_af()

## R2: a question answered wrong comes back UNCHANGED after ⬅ Terug, a new day,
## another band, another hotel size and the animal on the game bar.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	for stap in ["v1", "v2"]:
		_op()
		var gasten := _wereld(7, 5, 2)
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		var b := Beurt.maak(7, 5, 2)
		if stap == "v2":
			_kies(int(b["vragen"][0]["goed"]))
			await _wacht(Spel.SOM_S + 0.1)
		var goed := int(b["vragen"][0 if stap == "v1" else 1]["goed"])
		var regel := _kaart_tekst("Kolom/Regel")
		var keuzes := _strook()
		var klerk := str(_stand().get("gast", ""))
		var ander := ""
		for i in 4:
			if str(gasten[i]["id"]) != klerk:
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
		gelijk(str(_stand().get("gast", "")), ander, "%s: het gekozen dier is de klerk" % stap)
		_kies(goed)
		waar(str(_stand().get("stap", "")) != stap, "%s: nu goed" % stap)
		Games.stop()
		State.s.erase("speler")
		_af()

## A turn whose answers were right is not thrown away: another animal after a
## right first answer takes over at the SECOND question; a turn stopped while
## the cart is on its way comes back after a new day and ends with its star.
func test_een_goed_antwoord_blijft_staan() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(4, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := Beurt.maak(4, 4, 2)
	var klerk := str(_stand().get("gast", ""))
	var ander := ""
	for g in gasten:
		if str(g["id"]) != klerk:
			ander = str(g["id"])
			break
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(str(_stand().get("stap", "")), "v2", "de tweede vraag")
	Games.stop()
	State.s["speler"] = ander
	waar(Games.start(SPEL), "het gekozen dier neemt het over")
	gelijk(str(_stand().get("stap", "")), "v2", "de eerste vraag komt niet terug")
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier is de klerk")
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.KAR_EERST + Spel.KAR_S * 0.5)
	gelijk(str(_stand().get("stap", "")), "kar", "het pakje gaat op weg")
	Games.stop()
	State.s.erase("speler")
	Hotel.morgen()
	waar(Games.start(SPEL), "een nieuwe dag")
	gelijk(str(_stand().get("stap", "")), "kar", "de kar gaat verder")
	gelijk(int(_stand().get("dag", 0)), 2, "met de eigen dag van de beurt")
	await _wacht_op_stap("af", 15.0)
	gelijk(int(State.s["sterren"]), sterren + 1, "en de ster komt")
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

# ------------------------------------------------------- op vier schermen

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
			gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % wat)
			_keur_bord("%s vraag" % wat)
			var b := Beurt.maak(8, band, 2)
			_kies(int(b["vragen"][0]["goed"]))
			await _wacht(Spel.SOM_S + 0.1)
			for _f in 3:
				await boom.process_frame
			_keur(kader.size, "%s tweede vraag" % wat)
			_keur_bord("%s tweede vraag" % wat)
			_kies(int(b["vragen"][1]["goed"]))
			await _wacht_op_stap("af", 15.0)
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

## The board is there, big enough to read a mark, never over the clerk, the
## card or the strip.
func _keur_bord(wat: String) -> void:
	var dbg := Hits.debug()
	var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
	waar(dbg.has(BORD), "%s: het bord staat er" % wat)
	if not dbg.has(BORD) or _bord() == null:
		return
	var br: Rect2 = dbg[BORD]["rect"]
	var c := WeegpostBord.cellen(_bord().p)
	var u := minf(br.size.x / c.x, br.size.y / c.y)
	var straal := WeegpostBord.straal(_bord().p) * u
	var binnen := straal - maxf(2.0, u * 0.06)
	_naald_vrij(_bord(), binnen, int(_bord().p.get("band", 4)), "%s: de wijzer" % wat)
	waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5 and br.size.y / c.y >= Spel.CEL_MIN - 0.5,
		"%s: het bord is groot genoeg (%s)" % [wat, str(br)])
	if dier.size.x > 0.0:
		waar(not br.has_point(dier.get_center()),
			"%s: het bord staat niet over de klerk (%s, %s)" % [wat, str(br), str(dier)])
	for id in [KAART, STROOK]:
		if dbg.has(id):
			var andere: Rect2 = dbg[id]["rect"]
			var snij := br.intersection(andere)
			waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
				"%s: het bord ligt niet over %s (%s, %s)" % [wat, id, str(br), str(andere)])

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

## R1: every tap is an answer — reken 2 (3 with a miss), spel 0 — in every
## group and for a small and a large hotel; `Reken.beurt()` agrees.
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
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := Beurt.maak(n, band, 2)
		if mis:
			teller["reken"] += 1
			_druk(_foute_knop(int(b["vragen"][0]["goed"])))
			gelijk(str(_stand().get("stap", "")), "v1", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		teller["reken"] += 1
		_kies(int(b["vragen"][0]["goed"]))
		await _wacht(Spel.SOM_S + 0.1)
		teller["reken"] += 1
		_kies(int(b["vragen"][1]["goed"]))
		await _wacht_op_stap("af", 15.0)
		gelijk(str(_stand().get("stap", "")), "af", "%s: de beurt is af" % wat)
		waar(int(teller["reken"]) >= int(teller["spel"]) + 1, "%s: R1" % wat)
		_va_eind("weegpost " + wat, teller, va_b)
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
	waar(int(b["goed"]) >= 1, "%s: Reken.goed() vuurde" % wat)
	waar(Reken.budget() > budget_voor, "%s: het budget steeg (%d -> %d)" % [wat, budget_voor,
		Reken.budget()])

# ------------------------------------------------------- de staande telefoon

## An upright phone (2026-12-22): the scale stands beside the clerk over the whole
## height, its dial more than twice as big as before; a kilo on it is a step
## of a finger's width and a miss does not make the board jump.
func test_staande_telefoon() -> void:
	for band in [4, 5]:
		for maat in Telefoonproef.SCHERMEN:
			await Telefoonproef.speel(self, SPEL, maat, func() -> void: _wereld(8, band), func(wat: String) -> void:
				var w := "%s groep %d" % [wat, band]
				var gast := str(_stand().get("gast", ""))
				Telefoonproef.bord_vrij(self, BORD, gast, w)
				var r := Telefoonproef.vak(BORD)
				var u := r.size.x / WeegpostBord.cellen(_bord().p).x
				var straal := WeegpostBord.straal(_bord().p) * u
				waar(straal >= 85.0, "%s: de wijzerplaat is groot (%.1f px)" % [w, straal])
				var tik := float(_bord().wijzer_maten(straal - 2.0, band)["tik"])
				var plaat: Dictionary = Beurt.PLAAT[band]
				var stap := deg_to_rad(270.0) * tik * float(plaat["streep"]) / float(plaat["max"])
				waar(stap >= 12.0, "%s: van streep naar streep is te tellen (%.1f px)" % [w, stap])
				_druk(_foute_knop(int(Beurt.maak(8, band, 2)["vragen"][0]["goed"])))
				await Telefoonproef.frames(6)
				gelijk(Telefoonproef.vak(BORD), r, "%s: na een misser staat het bord waar het stond" % w))
