extends Proef
## De knikkerverzameling — kamer 1 (2026-12-15), headless.
##
## Phase 1: the pure turn logic of `KnikkersBeurt` per group and per day — the
## scale rule, place value, the jumps across the ten / hundred, the known
## slips, the real strip (`Afleiders.vier`, `spreid`) with exactly one right
## answer, what the board shows before each tap, and the text rules (HOTEL.md
## §9).  Phase 2: the turn in kamer 1 with the real Rekenwacht (R1, R2), on
## four screens.

const SPEL := "knikkers"
const KAMER := "kamer1"
const KAART := "kn_kaart"
const STROOK := "kn_kaart_keuzes"
const BORD := "kn_bord"
const KLEED := "kn_kleed"
const LEEG := "kn_leeg"
const Beurt := preload("res://games/knikkers/beurt.gd")
const Modellen := preload("res://games/knikkers/modellen.gd")
const Spel := preload("res://games/knikkers/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## Every N (1 … 8) and sixty days of one group: same day, same turn; two
## questions, three distinct plausible slips each, the real strip of four holds
## the answer exactly once, nothing above the group's ceiling.
func _elke(band: int, fn: Callable) -> void:
	var plafond := Beurt.MAX5 if band >= 5 else Beurt.MAX4
	for n in range(1, 9):
		for dag in range(1, 61):
			var b := Beurt.maak(n, band, dag)
			var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
			gelijk(str(b), str(Beurt.maak(n, band, dag)), "%s: dezelfde dag, dezelfde beurt" % wat)
			var vragen: Array = b["vragen"]
			gelijk(vragen.size(), 2, "%s: twee vragen" % wat)
			for i in 2:
				var v: Dictionary = vragen[i]
				var goed := int(v["goed"])
				var liever: Array = v["liever"]
				waar(goed > 0 and goed <= plafond, "%s, %s: antwoord %d in 1 … %d" % [wat, v["soort"], goed, plafond])
				gelijk(int(v["max"]), plafond, "%s: het plafond van de strook" % wat)
				gelijk(liever.size(), 3, "%s, %s: drie afleiders" % [wat, v["soort"]])
				var gezien := {}
				for l in liever:
					waar(int(l) > 0 and int(l) != goed and int(l) <= plafond,
						"%s, %s: afleider %d > 0, ≤ %d en niet %d" % [wat, v["soort"], int(l), plafond, goed])
					waar(not gezien.has(int(l)), "%s, %s: afleider %d één keer" % [wat, v["soort"], int(l)])
					gezien[int(l)] = true
				var strook := _getallen(v, i, dag)
				gelijk(strook.size(), 4, "%s, %s: een strook van vier" % [wat, v["soort"]])
				gelijk(strook.count(goed), 1, "%s, %s: het antwoord precies één keer" % [wat, v["soort"]])
				var uniek := {}
				for s in strook:
					uniek[s] = true
					waar(s >= 1 and s <= plafond, "%s, %s: %d op de strook in 1 … %d" % [wat, v["soort"], s, plafond])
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

## Groep 4 (the floor): A = 7·N + 20 + r ≤ 99 from tubes and loose ones
## (sometimes more than ten loose); card 2 always across the ten.
func test_groep4_kokers_en_los() -> void:
	var soorten := {}
	var tel := {"veel_los": 0, "met_koker": 0}
	_elke(4, func(n: int, b: Dictionary) -> void:
		var a := int(b["totaal"])
		var t := int(b["kokers"])
		var l := int(b["los"])
		var r := int(b["uitkomst"])
		gelijk(int(b["dozen"]), 0, "groep 4: geen dozen")
		waar(a >= 7 * n + 20 and a <= 7 * n + 34, "groep 4: A = 7·N + 20 + r (%d, %d)" % [n, a])
		gelijk(10 * t + l, a, "groep 4: %d kokers en %d los is %d" % [t, l, a])
		waar(l >= 1 and l <= 15, "groep 4: 1 … 15 los (%d)" % l)
		waar(t >= 1, "groep 4: minstens één koker")
		if l >= 10:
			tel["veel_los"] += 1
		gelijk(int(b["vragen"][0]["goed"]), a, "groep 4: kaart 1 is het totaal")
		gelijk(int(b["vragen"][1]["goed"]), r, "groep 4: kaart 2 is de uitkomst")
		waar(r >= 11 and r <= 99, "groep 4: de uitkomst %d in 11 … 99" % r)
		var soort := str(b["soort"])
		soorten[soort] = true
		if soort == Beurt.BIJ:
				var m := int(b["bij_los"])
				waar(int(b["bij_kokers"]) >= 1 and int(b["bij_kokers"]) <= 2, "groep 4: 1 of 2 kokers erbij")
				gelijk(r, a + 10 * int(b["bij_kokers"]) + m, "groep 4: erbij")
				waar(a % 10 + m >= 10, "groep 4: %d + %d gaat over het tiental" % [a, r - a])
				gelijk(str(b["vragen"][1]["zin"]), Beurt.T_NU, "groep 4: hoeveel nu?")
		elif soort == Beurt.WEG:
				var w := int(b["weg"])
				gelijk(r, a - w, "groep 4: weg")
				waar(w % 10 > a % 10, "groep 4: %d − %d gaat over het tiental" % [a, w])
				waar(w != r, "groep 4: het getal op de zak is niet de uitkomst")
				if w >= 10:
					tel["met_koker"] += 1
				gelijk(str(b["vragen"][1]["zin"]), Beurt.T_OVER, "groep 4: hoeveel over?")
		else:
				fout("groep 4: onbekende soort %s" % soort))
	waar(soorten.has(Beurt.BIJ) and soorten.has(Beurt.WEG), "groep 4: erbij en weg (%s)" % str(soorten))
	waar(int(tel["veel_los"]) > 20, "groep 4: soms meer dan tien los (%d)" % int(tel["veel_los"]))
	waar(int(tel["met_koker"]) > 10, "groep 4: soms gaat er ook een koker weg (%d)" % int(tel["met_koker"]))
	gelijk(str(Beurt.liever_tel({"band": 4, "dozen": 0, "kokers": 6, "los": 7, "totaal": 67})),
		str([76, 13, 77]), "67: omgedraaid, kokers als één, een koker te veel")
	gelijk(str(Beurt.liever_tel({"band": 4, "dozen": 0, "kokers": 4, "los": 12, "totaal": 52})),
		str([42, 16, 53]), "4 kokers 12 los: niet ingewisseld, 4 + 12, de buur (niet ook 62)")
	gelijk(str(Beurt.liever_sprong({"band": 4, "soort": Beurt.WEG, "totaal": 67, "weg": 9,
		"uitkomst": 58})), str([62, 68, 57]), "67 − 9: per kolom, lenen vergeten, de buur")
	gelijk(str(Beurt.liever_sprong({"band": 4, "soort": Beurt.BIJ, "totaal": 67, "bij_kokers": 2,
		"bij_los": 5, "uitkomst": 92})), str([82, 74, 93]), "67 + 25: onthouden vergeten, kokers als één")

## Groep 5: C = 80·N + 120 + r from boxes, tubes and loose ones, with a nought
## now and then; card 2 a jump of 10 or 100, the tens jumps across a hundred.
func test_groep5_dozen_kokers_en_los() -> void:
	var soorten := {}
	var nul := {"n": 0}
	_elke(5, func(n: int, b: Dictionary) -> void:
		var c := int(b["totaal"])
		var h := int(b["dozen"])
		var t := int(b["kokers"])
		var l := int(b["los"])
		var r := int(b["uitkomst"])
		gelijk(100 * h + 10 * t + l, c, "groep 5: %d dozen, %d kokers, %d los is %d" % [h, t, l, c])
		waar(h >= 2 and h <= 8 and t >= 0 and t <= 9 and l >= 0 and l <= 9, "groep 5: echte plaatswaarde (%d)" % c)
		waar(c >= 80 * n + 120 - 100 and c <= 80 * n + 219 + 100, "groep 5: C = 80·N + 120 + r (%d, %d)" % [n, c])
		waar(not (t == 0 and l == 0), "groep 5: nooit een rond honderdtal (%d)" % c)
		if t == 0 or l == 0:
			nul["n"] += 1
		waar(r >= 100 and r <= 1000, "groep 5: de uitkomst %d ≤ 1000" % r)
		var soort := str(b["soort"])
		soorten[soort] = true
		if soort == Beurt.KOKER_BIJ:
				gelijk(r, c + 10, "groep 5: een koker erbij")
				@warning_ignore("integer_division")
				waar(r / 100 == c / 100 + 1, "groep 5: %d + 10 gaat over de honderd" % c)
		elif soort == Beurt.KOKER_WEG:
				gelijk(r, c - 10, "groep 5: een koker weg")
				gelijk(t, 0, "groep 5: geen kokers — de nul")
				gelijk(int(b["weg"]), 10, "groep 5: 10 op de zak")
		elif soort == Beurt.DOOS_BIJ:
				gelijk(r, c + 100, "groep 5: een doos erbij")
		elif soort == Beurt.DOOS_WEG:
				gelijk(r, c - 100, "groep 5: een doos weg")
				gelijk(int(b["weg"]), 100, "groep 5: 100 op de zak")
		else:
				fout("groep 5: onbekende soort %s" % soort))
	gelijk(soorten.size(), 4, "groep 5: alle vier de sprongen (%s)" % str(soorten))
	waar(int(nul["n"]) > 120, "groep 5: vaak een nul (%d van 480)" % int(nul["n"]))
	gelijk(str(Beurt.liever_tel({"band": 5, "dozen": 3, "kokers": 4, "los": 8, "totaal": 348})),
		str([384, 448, 338]), "348: kokers en los omgedraaid, een doos, een koker")
	gelijk(str(Beurt.liever_tel({"band": 5, "dozen": 3, "kokers": 0, "los": 6, "totaal": 306})),
		str([36, 360, 406]), "306: de nul vergeten, omgedraaid, een doos")
	gelijk(str(Beurt.liever_sprong({"band": 5, "soort": Beurt.KOKER_BIJ, "totaal": 395,
		"uitkomst": 405})), str([305, 495, 415]), "395 + 10: niet doorgeteld, een doos")
	gelijk(str(Beurt.liever_sprong({"band": 5, "soort": Beurt.KOKER_WEG, "totaal": 702,
		"uitkomst": 692})), str([792, 602, 712]), "702 − 10: de honderd vergeten, een doos")

## Groep 3 (only as a floor, `groep3()`): tubes and loose ones up to 50, one
## tube more.
func test_groep3_een_koker_erbij() -> void:
	groep3()
	_elke(3, func(_n: int, b: Dictionary) -> void:
		waar(int(b["totaal"]) <= 50, "groep 3: hooguit 50 (%d)" % int(b["totaal"]))
		gelijk(int(b["uitkomst"]), int(b["totaal"]) + 10, "groep 3: één koker erbij"))

## No answer can be read off the board before its tap: card 1 shows only "10"
## and "100" on the labels (the total is never 10 or 100) and no tube holds
## countable marbles; from card 2 on the board shows the total of card 1 and
## the number on a friend's bag, never the new total.
func test_het_bord_verklapt_niets() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 31):
				var b := Beurt.maak(n, band, dag)
				var q := {"stap": "v1", "rol": 0}
				for k in ["band", "dozen", "kokers", "los", "totaal", "bij_dozen", "bij_kokers",
						"bij_los", "weg", "uitkomst"]:
					q[k] = int(b[k])
				q["soort"] = str(b["soort"])
				var a := int(b["totaal"])
				var r := int(b["uitkomst"])
				var v1: Array = KnikkersBord.inhoud(q)["getallen"]
				waar(not v1.has(a), "groep %d: kaart 1 toont %d niet (%s)" % [band, a, str(v1)])
				for g in v1:
					waar(int(g) in [10, 100], "groep %d: kaart 1 toont alleen 10 en 100 (%s)" % [band, str(v1)])
				q["stap"] = "v2"
				var v2: Array = KnikkersBord.inhoud(q)["getallen"]
				waar(not v2.has(r), "groep %d: kaart 2 toont %d niet (%s)" % [band, r, str(v2)])
				waar(v2.has(a), "groep %d: kaart 2 toont het totaal van kaart 1" % band)
				# the board draws exactly the collection
				var o := KnikkersBord.opbouw(q)
				var tel := {"doos": 0, "koker": 0, "knikker": 0}
				for it in o["items"]:
					if str(it["groep"]) == "eigen" and tel.has(str(it["soort"])):
						tel[str(it["soort"])] += 1
				gelijk(tel["doos"], int(b["dozen"]), "groep %d: elke doos getekend" % band)
				gelijk(tel["koker"], int(b["kokers"]), "groep %d: elke koker getekend" % band)
				gelijk(tel["knikker"], int(b["los"]), "groep %d: elke losse knikker getekend" % band)

## Card 1 has no empty band over the collection (speeltest 2026-12-17): the
## tallest section reaches the top margin, the collection stands in the middle
## of the board's height, and a tube is still a tube (taller than wide).
func test_kaart1_vult_het_bord() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 31):
				var b := Beurt.maak(n, band, dag)
				var q := {"stap": "v1", "rol": 0}
				for k in ["band", "dozen", "kokers", "los", "totaal", "bij_dozen", "bij_kokers",
						"bij_los", "weg", "uitkomst"]:
					q[k] = int(b[k])
				q["soort"] = str(b["soort"])
				var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
				var o := KnikkersBord.opbouw(q)
				var eigen: Rect2 = o["eigen"]
				var maat: Vector2 = o["maat"]
				var boven := eigen.position.y
				var onder := maat.y - eigen.end.y
				gelijk(snappedf(boven, 0.01), KnikkersBord.PAD, "%s: niets leeg boven de verzameling" % wat)
				waar(absf(boven - onder) <= KnikkersBord.VOET + 0.01,
					"%s: de verzameling staat in het midden (%.2f boven, %.2f onder)" % [wat, boven, onder])
	waar(KnikkersBord.KOKER_H >= 4.0 * KnikkersBord.KOKER_W, "een koker is een hoge koker")

func test_zinnen_volgen_de_tekstregels() -> void:
	for zin in Beurt.vragen():
		for icoon in [Beurt.ICOON, Beurt.ICOON_BIJ, Beurt.ICOON_WEG, Beurt.ICOON_ROL, Beurt.ICOON_AF]:
			var heel := "%s %s" % [icoon, zin]
			waar(Ui.keur_regel(SPEL, heel), "keur_regel: %s" % heel)
	for zin in Beurt.zinnen() + [Beurt.ICOON, Beurt.ICOON_BIJ, Beurt.ICOON_WEG, Beurt.ICOON_ROL,
			Beurt.ICOON_AF, "🛏"]:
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

func _kleed() -> Dictionary:
	return World.decor_plek(KLEED, KAMER)

func _nieuw() -> bool:
	return bool(_kleed().get("params", {}).get("nieuw", false))

func _bord() -> KnikkersBord:
	return _knoop(BORD) as KnikkersBord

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

## The rug stands right of the toy blocks in the front-left corner, clear of
## bed2 (x 13..47, z 67..84), the fourth bed place (x 67..101, z 90..107) and
## the blocks themselves; the collector's spot is free too.
func test_het_kleed_bakt() -> void:
	for nieuw in [false, true]:
		var vox := Modellen.verzameling({"nieuw": nieuw})
		waar(vox.size() > 0, "het kleed heeft voxels")
		for v in vox:
			var wx := Spel.KLEED_X + int(v["x"])
			var wz := Spel.KLEED_Z + int(v["z"])
			waar(wx >= 1 and wz >= 1 and wx < 114 and wz < 114, "binnen kamer 1 (%d, %d)" % [wx, wz])
			waar(wz > 86, "niet in bed2 (%d, %d)" % [wx, wz])
			waar(wx < 66, "niet op de vierde bedplek (%d, %d)" % [wx, wz])
			waar(wx > Spel.BLOK_X + 4, "niet in de blokken (%d, %d)" % [wx, wz])
			waar(absf(wx - Spel.GAST_X) + absf(wz - Spel.GAST_Z) > 4.0, "niet op de plek van de verzamelaar")
	waar(Modellen.verzameling({"nieuw": true}).size() > Modellen.verzameling({}).size(), "de nieuwe doos komt erbij")

# ------------------------------------------------------------- aanmelding

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt knikkers")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De knikkerverzameling", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in kamer 1")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), Spel.ANKER, "de ingang hangt aan de blokken")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	waar(Art.heeft_model(Spel.MODEL), "Art kent de verzameling")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen verzamelaar")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in kamer 1")
	waar(not d.has("wens"), "het spel vervult geen wens")
	gelijk(HotelLeerlijnen.van(SPEL), "getallenlijn", "leerlijn getallenlijn")
	var decor_er := false
	for o in Rooms.get_kamer(KAMER).decor:
		if str(o.get("n", "")) == Spel.ANKER:
			decor_er = true
			gelijk(int(o["x"]), Spel.BLOK_X, "de blokken staan op x %d" % Spel.BLOK_X)
			gelijk(int(o["z"]), Spel.BLOK_Z, "de blokken staan op z %d" % Spel.BLOK_Z)
	waar(decor_er, "kamer 1 heeft de blokken")

# ------------------------------------------------------------- beurten

## Groep 4: count the collection, a miss first: the collector sulks, nothing
## moves; then the jump across the ten.
func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := 3
	_op()
	_wereld(4, 4, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in kamer 1")
	gelijk(str(_stand().get("stap", "")), "v1", "eerst de eerste vraag")
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de verzamelaar is in kamer 1")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "bij het kleed")
	gelijk(Games.speler(), gast, "de verzamelaar staat op de spelbalk")
	waar(not _nieuw(), "nog geen nieuwe doos")
	waar(_bord() != null, "de verzameling staat groot in beeld")
	var b4 := Beurt.maak(4, 4, dag)
	var v1: Dictionary = (b4["vragen"] as Array)[0]
	var v2: Dictionary = (b4["vragen"] as Array)[1]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_HOEVEEL], "de eerste vraag")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "het totaal en zijn fouten, gebouwd zoals het scherm")
	var a := int(v1["goed"])
	var voor := beeld(SPEL)
	_druk(_foute_knop(a, v1["liever"]))
	waar(is_sip(gast), "de verzamelaar is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets en geeft niets")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "geen hulpregel")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "groep 4")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "dezelfde vier getallen")
	_kies(a)
	gelijk(str(_stand().get("stap", "")), "v2", "nu de tweede vraag")
	await _wacht(Spel.SOM_S + 0.1)
	var weg := str(b4["soort"]) == Beurt.WEG
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_WEG if weg else Beurt.ICOON_BIJ,
		Beurt.T_OVER if weg else Beurt.T_NU], "de tweede vraag")
	gelijk(str(_strook()), str(_namen(v2, 1, dag)), "de uitkomst en zijn fouten")
	var bord := _bord()
	if bord != null:
		waar((KnikkersBord.inhoud(bord.p)["getallen"] as Array).has(a), "het totaal staat er nu bij")
	waar(not _nieuw(), "nog geen nieuwe doos na de eerste")
	var signaal := (State.s["signaal"] as Array).size()
	var goed_gehoord := await _hoor(0.0, func() -> void: _kies(int(v2["goed"])))
	waar(goed_gehoord.has("ja"), "dat klopt! (%s)" % str(goed_gehoord))
	gelijk(str(_stand().get("stap", "")), "rol", "de knikkers rollen in de doos")
	gelijk(int(State.s["sterren"]), sterren, "de ster komt aan het eind")
	var later := await _luister_tot("af", 15.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	waar(later.has("hoera"), "hoera (%s)" % str(later))
	waar(_nieuw(), "de nieuwe doos staat bij het kleed")
	gelijk(int(_stand().get("rol", 0)), Spel.ROL_N, "alles is gerold")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	var sig: Array = State.s["signaal"]
	gelijk(sig.size(), mini(signaal + 1, State.SIGNAAL_MAX), "één keer geteld (State.tel)")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF], "de slotzin")
	waar(_knoop(STROOK) == null, "geen strook meer")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "de volgende beurt is een andere")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel is vanzelf dicht")
	gelijk(int(State.s["sterren"]), sterren + 1, "nog steeds één ster")
	_af()

## Groep 5 (seven guests: the band needs them): boxes, tubes and loose ones,
## then the jump of 10 or 100.
func test_een_beurt_in_groep_5() -> void:
	alleen_spellen([SPEL])
	var dag := 4
	_op()
	_wereld(7, 5, dag)
	var b := Beurt.maak(7, 5, dag)
	waar(Games.start(SPEL), "het spel start")
	var bord := _bord()
	waar(bord != null and int(bord.p.get("dozen", 0)) == int(b["dozen"]), "groep 5: de dozen staan erop")
	var v1: Dictionary = b["vragen"][0]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_HOEVEEL], "hoeveel")
	waar(_strook().has("Kn%d" % int(v1["goed"])), "het antwoord staat erop")
	_druk(_foute_knop(int(v1["goed"]), v1["liever"]))
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_kies(int(v1["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	var v2: Dictionary = b["vragen"][1]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [str(v2["icoon"]), str(v2["zin"])], "de sprong")
	_druk(_foute_knop(int(v2["goed"]), v2["liever"]))
	gelijk(str(_stand().get("stap", "")), "v2", "dezelfde vraag")
	waar(not _nieuw(), "geen nieuwe doos na een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_kies(int(v2["goed"]))
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("missers", 0)), 2, "twee missers")
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	_af()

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
	waar(not _nieuw(), "geen nieuwe doos")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(int(State.s["sterren"]), sterren, "na de eerste vraag nog geen ster")
	_druk(_foute_knop(int(b["vragen"][1]["goed"]), b["vragen"][1]["liever"]))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	waar(not _nieuw(), "ook niet na een misser op de tweede")
	gelijk(int(_stand().get("rol", 0)), 0, "en niets gerold")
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
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde verzamelaar")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag staat er")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.ROL_EERST + Spel.ROL_S * 1.5)
	var half := int(_stand().get("rol", 0))
	waar(half > 0 and half < Spel.ROL_N, "half gerold (%d)" % half)
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(str(_stand().get("stap", "")), "rol", "het rollen gaat verder")
	waar(int(_stand().get("rol", 0)) >= half, "vanaf waar het was")
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("rol", 0)), Spel.ROL_N, "en is af")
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
		var wie := str(_stand().get("gast", ""))
		var ander := ""
		for i in 4:
			if str(gasten[i]["id"]) != wie:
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
		gelijk(str(_stand().get("gast", "")), ander, "%s: het gekozen dier is de verzamelaar" % stap)
		_kies(goed)
		waar(str(_stand().get("stap", "")) != stap, "%s: nu goed" % stap)
		Games.stop()
		State.s.erase("speler")
		_af()

## A turn whose answers were right is not thrown away: another animal after a
## right first answer takes over at the SECOND question; a turn stopped while
## the marbles roll comes back after a new day and ends with its star.
func test_een_goed_antwoord_blijft_staan() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(4, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := Beurt.maak(4, 4, 2)
	var wie := str(_stand().get("gast", ""))
	var ander := ""
	for g in gasten:
		if str(g["id"]) != wie:
			ander = str(g["id"])
			break
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(str(_stand().get("stap", "")), "v2", "de tweede vraag")
	Games.stop()
	State.s["speler"] = ander
	waar(Games.start(SPEL), "het gekozen dier neemt het over")
	gelijk(str(_stand().get("stap", "")), "v2", "de eerste vraag komt niet terug")
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier is de verzamelaar")
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.ROL_EERST + Spel.ROL_S * 0.5)
	gelijk(str(_stand().get("stap", "")), "rol", "het rollen begint")
	Games.stop()
	State.s.erase("speler")
	Hotel.morgen()
	waar(Games.start(SPEL), "een nieuwe dag")
	gelijk(str(_stand().get("stap", "")), "rol", "het rollen gaat verder")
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

## The board is there, big enough to see a marble, never over the collector,
## the card or the strip.
func _keur_bord(wat: String) -> void:
	var dbg := Hits.debug()
	var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
	waar(dbg.has(BORD), "%s: het bord staat er" % wat)
	if not dbg.has(BORD) or _bord() == null:
		return
	var br: Rect2 = dbg[BORD]["rect"]
	var c := KnikkersBord.cellen(_bord().p)
	waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5 and br.size.y / c.y >= Spel.CEL_MIN - 0.5,
		"%s: het bord is groot genoeg (%s)" % [wat, str(br)])
	if dier.size.x > 0.0:
		waar(not br.has_point(dier.get_center()),
			"%s: het bord staat niet over de verzamelaar (%s, %s)" % [wat, str(br), str(dier)])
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
		_va_eind("knikkers " + wat, teller, va_b)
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

## Upright every marble can be counted and every "10" can be read, on both cards
## of every turn: card 2 stands as a cupboard of two shelves.
func test_staand_elke_knikker_is_te_tellen() -> void:
	for maat in STAAND:
		await _staand_op(maat, 4, 4)
		var spel = _draaiend()
		var wie := str(_stand()["gast"])
		var dier := World.vlak_in_rust(wie, Spel.GAST_X, Spel.GAST_Z)
		waar(_in_de_kamer(dier), "%s: de verzamelaar staat heel in beeld (%s)" % [str(maat), str(dier)])
		var r: Rect2 = Hits.debug()[BORD]["rect"]
		waar(_in_de_kamer(r) and not r.intersects(World.vlak_van_dier(wie)),
			"%s: het bord dekt hem niet (%s)" % [str(maat), str(r)])
		var b_was: Dictionary = spel.B
		var stap_was := str(spel.S["stap"])
		for band in [4, 5]:
			for n in range(1, 9):
				for dag in range(1, 9):
					spel.B = Beurt.maak(n, band, dag, 0)
					for stap in ["v1", "v2"]:
						spel.S["stap"] = stap
						var p: Dictionary = spel.bord_params()
						_bord().zet(p)
						var u: float = spel._bord_maat().x / KnikkersBord.cellen(p).x
						waar(2.0 * KnikkersBord.KNIKKER_R * u >= 9.9, "%s groep %d N=%d dag %d %s: een knikker is 10 breed (%.1f)"
							% [str(maat), band, n, dag, stap, 2.0 * KnikkersBord.KNIKKER_R * u])
						waar(spel._bord_regio().grow(0.5).size.y >= spel._bord_maat().y, "%s %s: het bord past" % [str(maat), stap])
						gelijk(KnikkersBord.opbouw(p).has("bodem2"), stap == "v2", "%s: twee planken alleen op kaart 2" % stap)
		spel.B = b_was
		spel.S["stap"] = stap_was
		# a right answer: the old picture keeps its own paper until the next one
		_bord().zet(spel.bord_params())
		await _beelden(4)
		var voor: Rect2 = Hits.debug()[BORD]["rect"]
		spel.S["stap"] = "v2"
		await _beelden(4)
		waar(voor.is_equal_approx(Hits.debug()[BORD]["rect"]), "%s: het bord wacht op zijn nieuwe plaat" % str(maat))
		spel._teken()
		await _beelden(4)
		waar(not voor.is_equal_approx(Hits.debug()[BORD]["rect"]), "%s: en dan komt de kast" % str(maat))
		await _staand_af()

## The cupboard holds what the wide board holds, and nothing touches.
func test_staand_de_kast_toont_hetzelfde() -> void:
	for band in [4, 5]:
		for dag in range(1, 13):
			var b := Beurt.maak(5, band, dag, 0)
			var q := b.duplicate(true)
			q["stap"] = "v2"
			var weg := str(b["soort"]) in [Beurt.WEG, Beurt.KOKER_WEG, Beurt.DOOS_WEG]
			var kast := KnikkersBord._opbouw_stapel(q, weg)
			var tel := {}
			for it in kast["items"]:
				tel[str(it["soort"]) + str(it["groep"])] = int(tel.get(str(it["soort"]) + str(it["groep"]), 0)) + 1
				var heel := Rect2(Vector2.ZERO, kast["maat"])
				waar(heel.encloses(it["r"]), "groep %d dag %d: %s ligt op het bord" % [band, dag, str(it["soort"])])
			for paar in [["doos", "dozen"], ["koker", "kokers"], ["knikker", "los"]]:
				gelijk(int(tel.get(paar[0] + "eigen", 0)), int(b[paar[1]]), "groep %d dag %d: %s" % [band, dag, paar[1]])
				gelijk(int(tel.get(paar[0] + "bij", 0)), 0 if weg else int(b["bij_" + paar[1]]),
					"groep %d dag %d: erbij %s" % [band, dag, paar[1]])
			gelijk(int(tel.get("zakweg", 0)), 1 if weg else 0, "groep %d dag %d: het zakje" % [band, dag])

func _draaiend() -> Node:
	for k in Games.get_children():
		if k is MiniGame and bool(k.get("actief")):
			return k
	return null
