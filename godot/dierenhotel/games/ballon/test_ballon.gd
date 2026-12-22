extends Proef
## De luchtballon — kamer 2 (2026-12-15), headless.
##
## Phase 1: the pure turn logic of `BallonBeurt` per group and per day — the
## scale rule, reading between the marks, the jumps across the ten / hundred,
## the known slips, the real strip (`Afleiders.vier`, `spreid`) with exactly one
## right answer and never the answer as the middle of three evenly spaced
## numbers, what the board shows before each tap, and the text rules (HOTEL.md
## §9).  Phase 2: the turn in kamer 2 with the real Rekenwacht (R1, R2), on
## four screens.

const SPEL := "ballon"
const KAMER := "kamer2"
const KAART := "bl_kaart"
const STROOK := "bl_kaart_keuzes"
const BORD := "bl_bord"
const BALLON := "bl_ballon"
const LEEG := "bl_leeg"
const Beurt := preload("res://games/ballon/beurt.gd")
const Modellen := preload("res://games/ballon/modellen.gd")
const Spel := preload("res://games/ballon/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## Every N (1 … 8) and sixty days of one group: same day, same turn; two
## questions, distinct plausible slips, the real strip of four holds the answer
## exactly once, nothing outside the meter.
func _elke(band: int, fn: Callable) -> void:
	var s := Beurt.schaal(band)
	var plafond := int(s["max"])
	var vloer := 10 if band >= 5 else 1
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
				waar(goed >= vloer and goed <= plafond, "%s, %s: antwoord %d in %d … %d" % [wat, v["soort"], goed, vloer, plafond])
				gelijk(int(v["max"]), plafond, "%s: het plafond van de strook" % wat)
				gelijk(int(v["min"]), vloer, "%s: de vloer van de strook" % wat)
				waar(liever.size() >= 3, "%s, %s: minstens drie afleiders" % [wat, v["soort"]])
				var gezien := {}
				for l in liever:
					waar(int(l) >= vloer and int(l) != goed and int(l) <= plafond,
						"%s, %s: afleider %d in %d … %d en niet %d" % [wat, v["soort"], int(l), vloer, plafond, goed])
					waar(not gezien.has(int(l)), "%s, %s: afleider %d één keer" % [wat, v["soort"], int(l)])
					waar(not gezien.has(2 * goed - int(l)), "%s, %s: geen afleiders op gelijke afstand (%s)" % [wat, v["soort"], str(liever)])
					gezien[int(l)] = true
				var onder := 0
				var boven := 0
				for l in liever:
					if int(l) < goed:
						onder += 1
					else:
						boven += 1
				waar(onder >= 3 or goed - 3 * int(s["fijn"]) < vloer, "%s, %s: drie afleiders eronder (%s)" % [wat, v["soort"], str(liever)])
				waar(boven >= 3 or goed + 4 * int(s["fijn"]) > plafond, "%s, %s: drie afleiders erboven (%s)" % [wat, v["soort"], str(liever)])
				var strook := _getallen(v, i, dag)
				gelijk(strook.size(), 4, "%s, %s: een strook van vier" % [wat, v["soort"]])
				gelijk(strook.count(goed), 1, "%s, %s: het antwoord precies één keer" % [wat, v["soort"]])
				var uniek := {}
				for g in strook:
					uniek[g] = true
					waar(g >= vloer and g <= plafond, "%s, %s: %d op de strook in %d … %d" % [wat, v["soort"], g, vloer, plafond])
					waar(liever.has(g) or g == goed, "%s, %s: %d op de strook is een genoemde fout (%s)" % [wat, v["soort"], g, str(strook)])
				gelijk(uniek.size(), 4, "%s: vier verschillende" % wat)
				gelijk(str(strook), str(_getallen(v, i, dag)), "%s: dezelfde strook na een misser" % wat)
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

## Is the answer the middle of three evenly spaced numbers on the strip?
static func _midden(strook: Array[int], goed: int) -> bool:
	for x in strook:
		if x < goed and strook.has(2 * goed - x):
			return true
	return false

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
			print("[ballon] groep %d kaart %d: plekken %s" % [band, i + 1, str(plek)])
			for p in 4:
				var deel := float(plek[p]) / float(totaal)
				waar(deel >= 0.10 and deel <= 0.45,
					"groep %d, kaart %d: plek %d heeft %.0f %% (%s)" % [band, i + 1, p + 1, deel * 100.0, str(plek)])

## The review of 2026-12-15: a strip like 33, 37, 41 or 360, 380, 400 gives the
## answer away as the middle of three evenly spaced numbers.  Measured over
## N = 1 … 8 × 120 days × two turns a day on the real strip: never.
func test_nooit_het_midden_van_drie() -> void:
	for band in [3, 4, 5]:
		if band == 3:
			groep3()
		for i in 2:
			var midden := 0
			var totaal := 0
			for n in range(1, 9):
				for dag in range(1, 121):
					for nr in 2:
						var v: Dictionary = (Beurt.maak(n, band, dag, nr)["vragen"] as Array)[i]
						var strook := _getallen(v, i, dag, nr)
						totaal += 1
						if _midden(strook, int(v["goed"])):
							midden += 1
			print("[ballon] groep %d kaart %d: midden van drie %d van %d" % [band, i + 1, midden, totaal])
			gelijk(midden, 0, "groep %d, kaart %d: het antwoord is nooit het midden van drie" % [band, i + 1])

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

## Groep 4 (the floor): H = 6·N + 25 + r on the meter to 100, never on a ten;
## a third on a half mark (no magnifier); card 2 always across the ten.
func test_groep4_tussen_de_streepjes() -> void:
	var soorten := {}
	var tel := {"half": 0, "loep": 0}
	_elke(4, func(n: int, b: Dictionary) -> void:
		var h := int(b["H"])
		var j := int(b["J"])
		var a := int(b["uitkomst"])
		gelijk(int(b["max"]), 100, "groep 4: de meter tot 100")
		# r = 0 … 11, a ten moved 3 up, a half mark moved at most 5
		waar(h >= 6 * n + 20 and h <= 6 * n + 45, "groep 4: H = 6·N + 25 + r (%d, %d)" % [n, h])
		waar(h % 10 != 0, "groep 4: nooit op een getal van de meter (%d)" % h)
		gelijk(bool(b["loep"]), h % 5 != 0, "groep 4: een vergroting tenzij op een streepje (%d)" % h)
		if h % 5 == 0:
			tel["half"] += 1
		else:
			tel["loep"] += 1
		gelijk(int(b["vragen"][0]["goed"]), h, "groep 4: kaart 1 is de hoogte")
		gelijk(int(b["vragen"][1]["goed"]), a, "groep 4: kaart 2 is de nieuwe hoogte")
		waar(a % 10 != 0, "groep 4: de nieuwe hoogte is geen getal van de meter (%d)" % a)
		waar(a >= 11 and a <= 95, "groep 4: de nieuwe hoogte %d in 11 … 95" % a)
		waar(j >= 11 and j <= 39 and j != a, "groep 4: de sprong %d in 11 … 39, niet het antwoord" % j)
		var soort := str(b["soort"])
		soorten[soort] = true
		if soort == Beurt.STIJG:
			gelijk(a, h + j, "groep 4: stijgen")
			waar(h % 10 + j % 10 > 10, "groep 4: %d + %d gaat over het tiental" % [h, j])
			gelijk(str(b["vragen"][1]["icoon"]), Beurt.ICOON_OP, "groep 4: de pijl omhoog")
		elif soort == Beurt.DAAL:
			gelijk(a, h - j, "groep 4: dalen")
			waar(j % 10 > h % 10, "groep 4: %d − %d gaat over het tiental" % [h, j])
			gelijk(str(b["vragen"][1]["icoon"]), Beurt.ICOON_NEER, "groep 4: de pijl omlaag")
		else:
			fout("groep 4: onbekende soort %s" % soort)
		gelijk(str(b["vragen"][1]["zin"]), Beurt.T_NU, "groep 4: hoe hoog nu?"))
	waar(soorten.has(Beurt.STIJG) and soorten.has(Beurt.DAAL), "groep 4: stijgen en dalen (%s)" % str(soorten))
	waar(int(tel["half"]) > 80 and int(tel["loep"]) > 200, "groep 4: op een streepje en ertussen (%s)" % str(tel))
	gelijk(str(Beurt.liever_lees(37, 4).slice(0, 3)), str([33, 47, 36]),
		"37: van het verkeerde getal, het tiental erboven, een streepje mis")
	gelijk(str(Beurt.liever_lees(65, 4).slice(0, 3)), str([61, 75, 60]),
		"65: het halve streepje als één, het tiental erboven, het getal eronder")
	gelijk(str(Beurt.liever_sprong({"band": 4, "soort": Beurt.STIJG, "H": 37, "J": 25,
		"uitkomst": 62}).slice(0, 3)), str([52, 12, 63]), "37 + 25: onthouden vergeten, de verkeerde kant op")
	gelijk(str(Beurt.liever_sprong({"band": 4, "soort": Beurt.DAAL, "H": 62, "J": 25,
		"uitkomst": 37}).slice(0, 4)), str([43, 47, 87, 36]), "62 − 25: per kolom, lenen vergeten, de verkeerde kant op")

## Groep 5: H = 80·N + 100 + 10·r on the meter to 1000, never on a hundred;
## card 2 a jump across the hundred or "how far to 1000".
func test_groep5_tot_duizend() -> void:
	var soorten := {}
	var tel := {"half": 0}
	_elke(5, func(n: int, b: Dictionary) -> void:
		var h := int(b["H"])
		var j := int(b["J"])
		var a := int(b["uitkomst"])
		gelijk(int(b["max"]), 1000, "groep 5: de meter tot 1000")
		gelijk(h % 10, 0, "groep 5: H in tientallen (%d)" % h)
		waar(h % 100 != 0, "groep 5: nooit op een honderdtal (%d)" % h)
		waar(h >= 80 * n + 50 and h <= 80 * n + 300, "groep 5: H = 80·N + 100 + r (%d, %d)" % [n, h])
		if h % 50 == 0:
			tel["half"] += 1
		gelijk(a % 10, 0, "groep 5: het antwoord in tientallen (%d)" % a)
		waar(a % 100 != 0, "groep 5: het antwoord is geen getal van de meter (%d)" % a)
		var soort := str(b["soort"])
		soorten[soort] = true
		if soort == Beurt.STIJG:
			gelijk(a, h + j, "groep 5: stijgen")
			waar(h % 100 + j % 100 > 100, "groep 5: %d + %d gaat over de honderd" % [h, j])
			waar(a <= 950, "groep 5: ruimte boven het antwoord (%d)" % a)
		elif soort == Beurt.DAAL:
			gelijk(a, h - j, "groep 5: dalen")
			waar(j % 100 > h % 100, "groep 5: %d − %d gaat over de honderd" % [h, j])
			waar(a >= 100 and a != j, "groep 5: %d − %d = %d" % [h, j, a])
		elif soort == Beurt.TOT:
			gelijk(a, 1000 - h, "groep 5: tot 1000")
			gelijk(j, 0, "groep 5: geen sprong")
			gelijk(str(b["vragen"][1]["zin"]), Beurt.T_TOT, "groep 5: hoeveel nog tot 1000?")
		else:
			fout("groep 5: onbekende soort %s" % soort)
		if soort != Beurt.TOT:
			waar(j >= 110 and j <= 290 and j % 10 == 0, "groep 5: de sprong %d" % j))
	gelijk(soorten.size(), 3, "groep 5: stijgen, dalen en tot 1000 (%s)" % str(soorten))
	waar(int(tel["half"]) > 80, "groep 5: soms op een streepje van 50 (%d)" % int(tel["half"]))
	gelijk(str(Beurt.liever_lees(380, 5).slice(0, 4)), str([308, 320, 480, 370]),
		"380: streepjes als enen, van het verkeerde getal, het honderdtal erboven, een streepje mis")
	gelijk(str(Beurt.liever_lees(450, 5).slice(0, 3)), str([410, 550, 400]),
		"450: het streepje als tien, het honderdtal erboven, het getal eronder")
	gelijk(str(Beurt.liever_sprong({"band": 5, "soort": Beurt.STIJG, "H": 380, "J": 150,
		"uitkomst": 530}).slice(0, 3)), str([430, 230, 540]), "380 + 150")
	gelijk(str(Beurt.liever_sprong({"band": 5, "soort": Beurt.DAAL, "H": 720, "J": 250,
		"uitkomst": 470}).slice(0, 4)), str([530, 570, 970, 460]), "720 − 250")
	gelijk(str(Beurt.liever_sprong({"band": 5, "soort": Beurt.TOT, "H": 380, "J": 0,
		"uitkomst": 620}).slice(0, 3)), str([720, 380, 610]), "1000 − 380: elk cijfer tot tien, het getal dat je ziet")

## Groep 3 (only as a floor, `groep3()`): the meter to 100, H up to about 50,
## the jump within the ten.
func test_groep3_binnen_het_tiental() -> void:
	groep3()
	_elke(3, func(_n: int, b: Dictionary) -> void:
		var h := int(b["H"])
		var a := int(b["uitkomst"])
		waar(h <= 55, "groep 3: hooguit 55 (%d)" % h)
		@warning_ignore("integer_division")
		gelijk(a / 10, h / 10, "groep 3: binnen het tiental (%d → %d)" % [h, a]))

## No answer can be read off the board before its tap: card 1 shows no tag, the
## meter's numbers and the magnifier's two ends are never H; card 2 shows H and
## the jump, never the new height (and the new height is never a number of the
## meter); the jump sits in a tag beside the height, pointing nowhere.
func test_het_bord_verklapt_niets() -> void:
	for band in [4, 5]:
		var getallen := Beurt.meter_getallen(band)
		for n in range(1, 9):
			for dag in range(1, 61):
				var b := Beurt.maak(n, band, dag)
				var h := int(b["H"])
				var a := int(b["uitkomst"])
				var q := {"band": band, "H": h, "J": int(b["J"]), "soort": str(b["soort"]),
					"uitkomst": a, "stap": "v1", "vlieg": 0}
				var v1 := BallonBord.inhoud(q)
				gelijk((v1["tags"] as Array).size(), 0, "groep %d: kaart 1 heeft geen labels" % band)
				waar(not getallen.has(h), "groep %d: %d is geen getal van de meter" % [band, h])
				gelijk(bool(v1["fijn"]), bool(b["loep"]), "groep %d: de vergroting staat er als de beurt zegt" % band)
				if bool(b["loep"]):
					var ven: Array = v1["venster"]
					waar(int(ven[0]) < h and int(ven[1]) > h, "groep %d: de vergroting om %d (%s)" % [band, h, str(ven)])
					waar(not ven.has(h), "groep %d: de vergroting noemt %d niet" % [band, h])
				waar(is_equal_approx(BallonBord.hoogte(q), float(h)), "groep %d: de ballon hangt op %d" % [band, h])
				q["stap"] = "v2"
				var v2 := BallonBord.inhoud(q)
				waar(not (v2["tags"] as Array).has(Beurt.T_M % a), "groep %d: kaart 2 toont %d niet (%s)" % [band, a, str(v2["tags"])])
				waar((v2["tags"] as Array).has(Beurt.T_M % h), "groep %d: kaart 2 toont de hoogte van kaart 1" % band)
				waar(not bool(v2["fijn"]), "groep %d: op kaart 2 geen vergroting" % band)
				waar(not getallen.has(a), "groep %d: de nieuwe hoogte %d is geen getal van de meter" % [band, a])
				waar(is_equal_approx(BallonBord.hoogte(q), float(h)), "groep %d: de ballon staat nog op %d" % [band, h])
				q["stap"] = "vlieg"
				q["vlieg"] = BallonBord.VLIEG_N
				var doel := 1000.0 if str(b["soort"]) == Beurt.TOT else float(a)
				waar(is_equal_approx(BallonBord.hoogte(q), doel), "groep %d: na het goede antwoord naar %d" % [band, int(doel)])

func test_zinnen_volgen_de_tekstregels() -> void:
	var iconen := [Beurt.ICOON, Beurt.ICOON_OP, Beurt.ICOON_NEER, Beurt.ICOON_ZWAAI, Beurt.ICOON_AF]
	for zin in Beurt.vragen():
		for icoon in iconen:
			var heel := "%s %s" % [icoon, zin]
			waar(Ui.keur_regel(SPEL, heel), "keur_regel: %s" % heel)
	for zin in Beurt.zinnen() + iconen + ["🛏"]:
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

func _ballon() -> Dictionary:
	return World.decor_plek(BALLON, KAMER)

## Has the balloon outside the window moved on (it floats past only after both
## answers were right)?
func _gevlogen() -> bool:
	var b := _ballon()
	return b.is_empty() or int(float(b.get("z", 0.0))) != Spel.BALLON_Z

func _bord() -> BallonBord:
	return _knoop(BORD) as BallonBord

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

## The balloon hangs in the window on the left wall (z 59..85) just in front of
## the glass, floats along the wall and up, and stays inside the room; the
## guest's spot in the lane is clear of all four bed places and of the window.
func test_de_ballon_bakt() -> void:
	var vox := Modellen.ballon({})
	waar(vox.size() > 0, "de ballon heeft voxels")
	var r := Rooms.get_kamer(KAMER)
	for stap: int in [0, Spel.VLIEG_N]:
		var z0: int = Spel.BALLON_Z + Spel.VLIEG_DZ * stap
		var y0: int = Spel.BALLON_Y + Spel.VLIEG_DY * stap
		for v in vox:
			var wx := Spel.BALLON_X + int(v["x"])
			var wz: int = z0 + int(v["z"])
			var wy: int = y0 + int(v["y"])
			waar(wx >= 1 and wx <= 8, "vlak voor de muur (%d)" % wx)
			waar(wz >= 1 and wz < r.d, "binnen kamer 2 (%d)" % wz)
			waar(wy >= 26 and wy <= 43, "in de hoogte van het glas (%d)" % wy)
			waar(wz >= 58 and wz <= 86, "binnen het raam (%d)" % wz)
	for bed in r.bedden:
		var bx := float(bed[0])
		var bz := float(bed[1])
		var vrij := absf(Spel.GAST_X - bx) >= 14.0 or absf(Spel.GAST_Z - bz) >= 24.0
		waar(vrij, "de kijker staat niet op de bedplek (%s)" % str(bed))

# ------------------------------------------------------------- aanmelding

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt ballon")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De luchtballon", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in kamer 2")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), Spel.ANKER, "de ingang hangt aan het raam")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	waar(Art.heeft_model(Spel.MODEL), "Art kent de ballon")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen kijker")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in kamer 2")
	waar(not d.has("wens"), "het spel vervult geen wens")
	gelijk(HotelLeerlijnen.van(SPEL), "getallenlijn", "leerlijn getallenlijn")
	var raam_er := false
	for o in Rooms.get_kamer(KAMER).decor:
		if str(o.get("n", "")) == Spel.ANKER:
			raam_er = true
			gelijk(int(o["x"]), Spel.RAAM_X, "het raam hangt op x %d" % Spel.RAAM_X)
			gelijk(int(o["z"]), Spel.RAAM_Z, "het raam hangt op z %d" % Spel.RAAM_Z)
	waar(raam_er, "kamer 2 heeft het raam")

# ------------------------------------------------------------- beurten

## Groep 4: read the height, a miss first: the guest sulks, nothing moves; then
## the jump across the ten; the balloon floats past, the guests wave.
func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := 3
	_op()
	_wereld(4, 4, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in kamer 2")
	gelijk(str(_stand().get("stap", "")), "v1", "eerst de eerste vraag")
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de kijker is in kamer 2")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "voor het raam")
	gelijk(Games.speler(), gast, "de kijker staat op de spelbalk")
	waar(not _ballon().is_empty(), "de ballon hangt in het raam")
	waar(not _gevlogen(), "en vliegt nog niet")
	waar(_bord() != null, "de lucht staat groot in beeld")
	var b4 := Beurt.maak(4, 4, dag)
	var v1: Dictionary = (b4["vragen"] as Array)[0]
	var v2: Dictionary = (b4["vragen"] as Array)[1]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_HOOG], "de eerste vraag")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "de hoogte en haar fouten, gebouwd zoals het scherm")
	var h := int(v1["goed"])
	var voor := beeld(SPEL)
	_druk(_foute_knop(h, v1["liever"]))
	waar(is_sip(gast), "de kijker is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets en geeft niets")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "geen hulpregel")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "groep 4")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "dezelfde vier getallen")
	_kies(h)
	gelijk(str(_stand().get("stap", "")), "v2", "nu de tweede vraag")
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [str(v2["icoon"]), Beurt.T_NU], "de tweede vraag")
	gelijk(str(_strook()), str(_namen(v2, 1, dag)), "de nieuwe hoogte en haar fouten")
	var bord := _bord()
	if bord != null:
		waar((BallonBord.inhoud(bord.p)["tags"] as Array).has(Beurt.T_M % h), "de hoogte staat er nu bij")
		waar(not BallonBord.loep(bord.p), "de vergroting is weg")
	waar(not _gevlogen(), "de ballon vliegt nog niet na de eerste")
	var signaal := (State.s["signaal"] as Array).size()
	var goed_gehoord := await _hoor(0.0, func() -> void: _kies(int(v2["goed"])))
	waar(goed_gehoord.has("ja"), "dat klopt! (%s)" % str(goed_gehoord))
	gelijk(str(_stand().get("stap", "")), "vlieg", "de ballon gaat vliegen")
	gelijk(int(State.s["sterren"]), sterren, "de ster komt aan het eind")
	await _wacht(Spel.SOM_S + 0.15)
	d = World.dier(gast)
	waar(d != null and str(d.pose) == "zwaai", "de kijker zwaait naar de ballon (%s)" % (str(d.pose) if d != null else "-"))
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_ZWAAI, Beurt.T_ZWAAI], "de ballon zweeft langs")
	var later := await _luister_tot("af", 15.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	waar(later.has("hoera"), "hoera (%s)" % str(later))
	waar(_ballon().is_empty(), "de ballon is langs het raam gevlogen en weg")
	gelijk(int(_stand().get("vlieg", 0)), Spel.VLIEG_N, "helemaal")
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

## Groep 5 (seven guests: the band needs them): the meter to 1000, then the
## jump across the hundred or the way to 1000.
func test_een_beurt_in_groep_5() -> void:
	alleen_spellen([SPEL])
	var dag := 4
	_op()
	_wereld(7, 5, dag)
	var b := Beurt.maak(7, 5, dag)
	waar(Games.start(SPEL), "het spel start")
	var bord := _bord()
	waar(bord != null and int(bord.p.get("band", 0)) == 5, "groep 5: de meter tot 1000")
	var v1: Dictionary = b["vragen"][0]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_HOOG], "hoe hoog")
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
	waar(not _gevlogen(), "de ballon vliegt niet na een misser")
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
	waar(not _gevlogen(), "de ballon vliegt niet")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(int(State.s["sterren"]), sterren, "na de eerste vraag nog geen ster")
	_druk(_foute_knop(int(b["vragen"][1]["goed"]), b["vragen"][1]["liever"]))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	waar(not _gevlogen(), "ook niet na een misser op de tweede")
	gelijk(int(_stand().get("vlieg", 0)), 0, "en niets gevlogen")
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
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde kijker")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag staat er")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.VLIEG_EERST + Spel.VLIEG_S * 1.5)
	var half := int(_stand().get("vlieg", 0))
	waar(half > 0 and half < Spel.VLIEG_N, "half gevlogen (%d)" % half)
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(str(_stand().get("stap", "")), "vlieg", "het vliegen gaat verder")
	waar(int(_stand().get("vlieg", 0)) >= half, "vanaf waar het was")
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("vlieg", 0)), Spel.VLIEG_N, "en is af")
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
		gelijk(str(_stand().get("gast", "")), ander, "%s: het gekozen dier is de kijker" % stap)
		_kies(goed)
		waar(str(_stand().get("stap", "")) != stap, "%s: nu goed" % stap)
		Games.stop()
		State.s.erase("speler")
		_af()

## A turn whose answers were right is not thrown away: another animal after a
## right first answer takes over at the SECOND question; a turn stopped while
## the balloon flies comes back after a new day and ends with its star.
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
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier is de kijker")
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.VLIEG_EERST + Spel.VLIEG_S * 0.5)
	gelijk(str(_stand().get("stap", "")), "vlieg", "het vliegen begint")
	Games.stop()
	State.s.erase("speler")
	Hotel.morgen()
	waar(Games.start(SPEL), "een nieuwe dag")
	gelijk(str(_stand().get("stap", "")), "vlieg", "het vliegen gaat verder")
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

## The board is there, big enough to see the balloon, never over the collector,
## the card or the strip.
func _keur_bord(wat: String) -> void:
	var dbg := Hits.debug()
	var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
	waar(dbg.has(BORD), "%s: het bord staat er" % wat)
	if not dbg.has(BORD) or _bord() == null:
		return
	var br: Rect2 = dbg[BORD]["rect"]
	var c := BallonBord.cellen(_bord().p)
	waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5 and br.size.y / c.y >= Spel.CEL_MIN - 0.5,
		"%s: het bord is groot genoeg (%s)" % [wat, str(br)])
	if dier.size.x > 0.0:
		waar(not br.has_point(dier.get_center()),
			"%s: het bord staat niet over de kijker (%s, %s)" % [wat, str(br), str(dier)])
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
		_va_eind("ballon " + wat, teller, va_b)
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

## Upright the board has everything beside the window and the guest: every ten is
## numbered, the guest is whole, and from card 2 on the window is free, where the
## balloon floats past.
func test_staand_de_meter_is_te_lezen() -> void:
	for maat in STAAND:
		for band in [4, 5]:
			await _staand_op(maat, 4 if band == 4 else 7, band)
			var wat := "%s groep %d" % [str(maat), band]
			var spel = _draaiend()
			var wie := str(_stand()["gast"])
			var dier := World.vlak_van_dier(wie)
			waar(_in_de_kamer(dier), "%s: het dier staat heel in beeld (%s)" % [wat, str(dier)])
			var raam := World.vlak_van("raamz", float(Spel.RAAM_X), float(Spel.RAAM_Z), 25.0)
			var stap_was := str(spel.S["stap"])
			for stap in ["v1", "v2"]:
				spel.S["stap"] = stap
				spel._teken()
				await _beelden(4)
				var r: Rect2 = Hits.debug()[BORD]["rect"]
				waar(_in_de_kamer(r) and not r.intersects(dier), "%s %s: het bord dekt het dier niet (%s, %s)"
					% [wat, stap, str(r), str(dier)])
				var u: float = r.size.x / BallonBord.cellen(spel.bord_params()).x
				var tussen := u * (BallonBord.OV_H - BallonBord.TOP - BallonBord.GROND) / 10.0
				waar(tussen >= BallonBord.LETTER_STAAND * 1.1, "%s %s: elk tiental heeft zijn getal (%.1f)" % [wat, stap, tussen])
				if stap == "v2":
					waar(not r.intersects(raam), "%s: het raam is vrij (%s, %s)" % [wat, str(r), str(raam)])
			spel.S["stap"] = stap_was
			await _staand_af()

func _draaiend() -> Node:
	for k in Games.get_children():
		if k is MiniGame and bool(k.get("actief")):
			return k
	return null
