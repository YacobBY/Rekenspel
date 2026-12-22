extends Proef
## De zonnebloem — de kas (2026-12-15), headless.
##
## Phase 1: the pure turn logic of `GroeiBeurt` per group and per day — the
## scale rule, the questions with their known slips, the real strip
## (`Afleiders.vier`, `spreid`) with exactly one right answer, what the board
## shows before each tap, and the text rules (HOTEL.md §9).  Phase 2: the turn
## in the kas with the real Rekenwacht (R1, R2), on four screens.

const SPEL := "groei"
const KAMER := "kas"
const KAART := "gr_kaart"
const STROOK := "gr_kaart_keuzes"
const BORD := "gr_bord"
const LAT := "gr_lat"
const LEEG := "gr_leeg"
const Telefoonproef := preload("res://tests/telefoonproef.gd")
const Beurt := preload("res://games/groei/beurt.gd")
const Modellen := preload("res://games/groei/modellen.gd")
const Spel := preload("res://games/groei/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## Every N (1 … 8) and sixty days of one group: same day, same turn; two
## questions, three distinct plausible slips each, the real strip of four holds
## the answer exactly once, nothing above 200.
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
				waar(goed > 0 and goed <= 200, "%s, %s: antwoord %d in 1 … 200" % [wat, v["soort"], goed])
				waar(int(v["max"]) <= 200, "%s, %s: de strook gaat niet boven 200" % [wat, v["soort"]])
				gelijk(liever.size(), 3, "%s, %s: drie afleiders" % [wat, v["soort"]])
				var gezien := {}
				for l in liever:
					waar(int(l) > 0 and int(l) != goed, "%s, %s: afleider %d > 0 en niet %d" % [wat, v["soort"], int(l), goed])
					waar(not gezien.has(int(l)), "%s, %s: afleider %d één keer" % [wat, v["soort"], int(l)])
					gezien[int(l)] = true
				var i := vragen.find(v)
				var strook := _getallen(v, i, dag)
				gelijk(strook.size(), 4, "%s, %s: een strook van vier" % [wat, v["soort"]])
				gelijk(strook.count(goed), 1, "%s, %s: het antwoord precies één keer" % [wat, v["soort"]])
				var uniek := {}
				for s in strook:
					uniek[s] = true
					waar(s >= 1 and s <= 200, "%s, %s: %d op de strook ligt in 1 … 200" % [wat, v["soort"], s])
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

## Groep 4 (the floor): H = 6·N + 30 + (0 … 9), never on a ten; the growth is
## across the ten (63 − 47), at least 11, the earlier mark at least 10.
func test_groep4_aflezen_en_groeien() -> void:
	var tien := {}
	_elke(4, func(n: int, b: Dictionary) -> void:
		var h := int(b["H"])
		var g := int(b["G"])
		var d := int(b["groei"])
		gelijk(int(b["lat"]), 100, "groep 4: de lat tot 100 cm")
		waar(h >= 6 * n + 25 and h <= 6 * n + 42, "groep 4: H = 6·N + 30 + r (%d, %d)" % [n, h])
		waar(h % 10 != 0, "groep 4: H staat nooit op een tiental (%d)" % h)
		waar(h < 100, "groep 4: H onder de meter")
		gelijk(g, h - d, "groep 4: G = H − groei")
		waar(g >= 10, "groep 4: het streepje van eerder ≥ 10 (%d)" % g)
		waar(g % 10 != 0, "groep 4: G staat ook niet op een tiental (%d)" % g)
		waar(d >= 11, "groep 4: minstens 11 cm gegroeid (%d)" % d)
		waar(h % 10 < g % 10, "groep 4: %d − %d gaat over het tiental" % [h, g])
		tien[d >= 20] = true
		gelijk(str(b["vragen"][0]["soort"]), "lang", "groep 4: eerst aflezen")
		gelijk(int(b["vragen"][0]["goed"]), h, "groep 4: kaart 1 is H")
		gelijk(str(b["vragen"][0]["zin"]), Beurt.T_LANG, "groep 4: hoe lang?")
		gelijk(str(b["vragen"][1]["soort"]), "groei", "groep 4: dan het groeien")
		gelijk(int(b["vragen"][1]["goed"]), d, "groep 4: kaart 2 is H − G")
		var vn := Beurt.venster(h)
		waar(vn.x <= h and h <= vn.y and vn.y - vn.x == 30 and vn.x % 10 == 0 and vn.y <= 100,
			"groep 4: de vergroting %s toont de kop %d" % [str(vn), h]))
	waar(tien.has(true) and tien.has(false), "groep 4: tienertjes en twintigers gegroeid")
	gelijk(str(Beurt.liever_lees(47)), str([57, 43, 46]), "47: een tiental te veel, terug vanaf 50, één streepje")
	gelijk(str(Beurt.liever_groei(63, 47)), str([24, 26, 15]), "63 − 47: per kolom, lenen vergeten, de buur")

## Groep 5: the stick to 2 m, a sign "1 m 35 cm"; card 1 in cm, card 2 how much
## longer than a second flower (under or over a metre); all ≤ 200.
func test_groep5_meters_en_centimeters() -> void:
	var soorten := {}
	_elke(5, func(n: int, b: Dictionary) -> void:
		var h := int(b["H"])
		var k := int(b["K"])
		gelijk(int(b["lat"]), 200, "groep 5: de lat tot 2 m")
		waar(h > 100 and h <= 200, "groep 5: boven de meter, hooguit 2 m (%d)" % h)
		waar(h >= 8 * n + 100 and h <= 8 * n + 124, "groep 5: H = 8·N + 100 + r (%d, %d)" % [n, h])
		waar(k > 0 and h - k >= 11, "groep 5: de tweede is minstens 11 cm kleiner (%d, %d)" % [h, k])
		soorten[k >= 100] = true
		gelijk(int(b["verschil"]), h - k, "groep 5: het verschil")
		gelijk(str(b["vragen"][0]["zin"]), Beurt.T_CM % Beurt.maat(h), "groep 5: hoeveel cm is 1 m 35 cm?")
		gelijk(int(b["vragen"][0]["goed"]), h, "groep 5: kaart 1 is H in cm")
		gelijk(str(b["vragen"][1]["zin"]), Beurt.T_LANGER, "groep 5: hoeveel langer?")
		gelijk(int(b["vragen"][1]["goed"]), h - k, "groep 5: kaart 2 is H − K"))
	waar(soorten.has(true) and soorten.has(false), "groep 5: een tweede bloem onder en boven de meter")
	gelijk(Beurt.maat(135), "1 m 35 cm", "135 = 1 m 35 cm")
	gelijk(Beurt.maat(108), "1 m 8 cm", "108 = 1 m 8 cm")
	gelijk(Beurt.maat(48), "48 cm", "48 cm")
	gelijk(Beurt.maat(200), "2 m", "2 m")
	gelijk(str(Beurt.liever_cm(135)), str([36, 145, 35]), "135: 1 + 35, een tiental te veel, de meter vergeten")
	gelijk(str(Beurt.liever_cm(108)), str([9, 18, 180]), "1 m 8 cm: 9, 18 en 180")
	gelijk(str(Beurt.liever_langer(135, 48)), str([97, 13, 86]), "135 − 48: lenen vergeten, de meter vergeten, de buur")
	gelijk(str(Beurt.liever_langer(135, 112)), str([33, 22, 25]), "135 − 112: een tiental te veel, de buren")

## Groep 3 (only as a floor, `groep3()`): a short flower, growing within the ten.
func test_groep3_binnen_het_tiental() -> void:
	groep3()
	_elke(3, func(_n: int, b: Dictionary) -> void:
		var h := int(b["H"])
		var g := int(b["G"])
		waar(h <= 60, "groep 3: hooguit 60 cm (%d)" % h)
		waar(g % 10 >= 1 and h % 10 > g % 10, "groep 3: %d − %d binnen het tiental" % [h, g]))

## No answer can be read off the board before its tap: card 1 of groep 4 has no
## number at the head (a ten is never the answer, the magnifier has numbers only
## on the tens); from card 2 on there are no cm ticks and the growth is not
## written anywhere; in groep 5 the cm of card 1 is not on the board, the
## difference never.
func test_het_bord_verklapt_niets() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 31):
				var b := Beurt.maak(n, band, dag)
				var h := int(b["H"])
				var d := int(b["vragen"][1]["goed"])
				var q := {"band": band, "lat": int(b["lat"]), "H": h, "G": int(b["G"]), "K": int(b["K"])}
				q["stap"] = "v1"
				var v1 := GroeiBord.inhoud(q)
				for t in v1["tags"]:
					waar(not _noemt(str(t), h), "groep %d: kaart 1, %s noemt %d niet" % [band, t, h])
				q["stap"] = "v2"
				var v2 := GroeiBord.inhoud(q)
				waar(not bool(v2["cm_streepjes"]), "groep %d: bij kaart 2 geen cm-streepjes om te tellen" % band)
				for t in v2["tags"]:
					waar(not _noemt(str(t), d), "groep %d: kaart 2, %s noemt %d niet" % [band, t, d])
				if band == 4:
					waar(bool(v1["cm_streepjes"]), "groep 4: kaart 1 heeft de cm-streepjes")
					waar(h % 10 != 0, "groep 4: geen getal bij de kop")
					gelijk(str(v2["tags"]), str([Beurt.T_EERST % int(b["G"]), Beurt.T_NU % h]),
						"groep 4: kaart 2 toont eerst en nu")
				else:
					gelijk(str(v1["tags"]), str([Beurt.maat(h)]), "groep 5: het bordje in m en cm")
					gelijk(str(v2["tags"]), str(["%d cm" % h, Beurt.maat(int(b["K"]))]),
						"groep 5: kaart 2: de grote in cm, de kleine op zijn bordje")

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
		for icoon in [Beurt.ICOON, Beurt.ICOON_GROEI, Beurt.ICOON_WATER, Beurt.ICOON_AF]:
			var heel := "%s %s" % [icoon, zin]
			waar(Ui.keur_regel(SPEL, heel), "keur_regel: %s" % heel)
	for zin in Beurt.zinnen() + [Beurt.ICOON, Beurt.ICOON_GROEI, Beurt.ICOON_WATER, Beurt.ICOON_AF, "🛏"]:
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

func _lat() -> Dictionary:
	return World.decor_plek(LAT, KAMER)

func _bord() -> GroeiBord:
	return _knoop(BORD) as GroeiBord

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

## The stick stands between the pot (x 2..9) and the first vegetable bed
## (x 13..43) against the back wall; the watering can in front of the pot.
func test_de_lat_bakt() -> void:
	for gieter in [false, true]:
		var vox := Modellen.lat({"gieter": gieter})
		waar(vox.size() > 0, "de lat heeft voxels")
		var gezien := {}
		for v in vox:
			var sl := Vector3i(int(v["x"]), int(v["y"]), int(v["z"]))
			gezien[sl] = true
			var wx := Spel.LAT_X + int(v["x"])
			var wz := Spel.LAT_Z + int(v["z"])
			waar(wx >= 1 and wz >= 1, "binnen de kas (%d, %d)" % [wx, wz])
			if wz <= 16:
				waar(wx <= 12, "niet in de moesbak (%d, %d)" % [wx, wz])
			if wx <= 9 and wz <= 9:
				fout("in de pot zonnebloemen (%d, %d)" % [wx, wz])
	waar(Modellen.lat({"gieter": true}).size() > Modellen.lat({}).size(), "de gieter komt erbij")

# ------------------------------------------------------------- aanmelding

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt groei")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De zonnebloem", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "in de kas")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), Spel.ANKER, "de ingang hangt aan de zonnebloemen")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	waar(Art.heeft_model(Spel.MODEL_LAT), "Art kent de lat")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen tuinier")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de kas")
	waar(not d.has("wens"), "het spel vervult geen wens")
	gelijk(HotelLeerlijnen.van(SPEL), "meten", "leerlijn meten")
	var decor_er := false
	for o in Rooms.get_kamer(KAMER).decor:
		if str(o.get("n", "")) == Spel.ANKER:
			decor_er = true
			gelijk(int(o["x"]), Spel.ZON_X, "de pot staat op x %d" % Spel.ZON_X)
			gelijk(int(o["z"]), Spel.ZON_Z, "de pot staat op z %d" % Spel.ZON_Z)
	waar(decor_er, "de kas heeft de zonnebloemen")

# ------------------------------------------------------------- beurten

## Groep 4: read the height on the magnifier, a miss first: the gardener sulks,
## nothing moves; then the earlier mark joins and the growth is asked.
func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := 3
	_op()
	_wereld(4, 4, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is in de kas")
	gelijk(str(_stand().get("stap", "")), "v1", "eerst de eerste vraag")
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de tuinier is in de kas")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "bij de zonnebloemen")
	gelijk(Games.speler(), gast, "de tuinier staat op de spelbalk")
	waar(not bool(_lat().get("params", {}).get("gieter", true)), "nog geen gieter")
	var bord := _bord()
	waar(bord != null, "de lat staat groot in beeld")
	if bord != null:
		waar(GroeiBord.loep(bord.p), "met de vergroting")
	var b4 := Beurt.maak(4, 4, dag)
	var v1: Dictionary = (b4["vragen"] as Array)[0]
	var v2: Dictionary = (b4["vragen"] as Array)[1]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_LANG], "de eerste vraag")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "H en zijn fouten, gebouwd zoals het scherm")
	var h := int(v1["goed"])
	waar(_strook().has("Kn%d" % h), "%d staat op de strook" % h)
	var voor := beeld(SPEL)
	_druk(_foute_knop(h, v1["liever"]))
	waar(is_sip(gast), "de tuinier is teleurgesteld")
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
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_GROEI, Beurt.T_GROEI], "de tweede vraag")
	gelijk(str(_strook()), str(_namen(v2, 1, dag)), "de groei en zijn fouten")
	bord = _bord()
	if bord != null:
		waar(not GroeiBord.loep(bord.p), "de vergroting is weg")
		gelijk(str(GroeiBord.inhoud(bord.p)["tags"]), str([Beurt.T_EERST % int(b4["G"]), Beurt.T_NU % h]),
			"eerst en nu staan erbij")
	waar(not bool(_lat().get("params", {}).get("gieter", true)), "nog geen gieter na de eerste")
	var signaal := (State.s["signaal"] as Array).size()
	var goed_gehoord := await _hoor(0.0, func() -> void: _kies(int(v2["goed"])))
	waar(goed_gehoord.has("ja"), "dat klopt! (%s)" % str(goed_gehoord))
	gelijk(str(_stand().get("stap", "")), "giet", "de zonnebloem krijgt water")
	gelijk(int(State.s["sterren"]), sterren, "de ster komt aan het eind")
	var later := await _luister_tot("af", 15.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	waar(later.has("hoera"), "hoera (%s)" % str(later))
	waar(bool(_lat().get("params", {}).get("gieter", false)), "de gieter staat bij de lat")
	gelijk(int(_stand().get("giet", 0)), Spel.GIET_N, "vier keer water")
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

## Groep 5 (seven guests: the band needs them): "hoeveel cm is 1 m 35 cm?",
## then the second flower and "hoeveel langer?".
func test_een_beurt_in_groep_5() -> void:
	alleen_spellen([SPEL])
	var dag := 4
	_op()
	_wereld(7, 5, dag)
	var b := Beurt.maak(7, 5, dag)
	waar(Games.start(SPEL), "het spel start")
	var bord := _bord()
	waar(bord != null and not GroeiBord.loep(bord.p), "groep 5: geen vergroting")
	var v1: Dictionary = b["vragen"][0]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_CM % Beurt.maat(int(b["H"]))], "in cm")
	waar(_strook().has("Kn%d" % int(v1["goed"])), "het antwoord staat erop")
	_druk(_foute_knop(int(v1["goed"]), v1["liever"]))
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_kies(int(v1["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	var v2: Dictionary = b["vragen"][1]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, Beurt.T_LANGER], "hoeveel langer")
	bord = _bord()
	if bord != null:
		gelijk((GroeiBord.inhoud(bord.p)["tags"] as Array).size(), 2, "twee bordjes")
	_druk(_foute_knop(int(v2["goed"]), v2["liever"]))
	gelijk(str(_stand().get("stap", "")), "v2", "dezelfde vraag")
	waar(not bool(_lat().get("params", {}).get("gieter", true)), "geen gieter na een misser")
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
	waar(not bool(_lat().get("params", {}).get("gieter", true)), "geen gieter")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(int(State.s["sterren"]), sterren, "na de eerste vraag nog geen ster")
	_druk(_foute_knop(int(b["vragen"][1]["goed"]), b["vragen"][1]["liever"]))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	waar(not bool(_lat().get("params", {}).get("gieter", true)), "ook niet na een misser op de tweede")
	gelijk(int(_stand().get("giet", 0)), 0, "en geen water")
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
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde tuinier")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag staat er")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.GIET_EERST + Spel.GIET_S * 1.5)
	var half := int(_stand().get("giet", 0))
	waar(half > 0 and half < Spel.GIET_N, "het water half gegeven (%d)" % half)
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(str(_stand().get("stap", "")), "giet", "het water geven gaat verder")
	waar(int(_stand().get("giet", 0)) >= half, "vanaf waar het was")
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("giet", 0)), Spel.GIET_N, "en is af")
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
		gelijk(str(_stand().get("gast", "")), ander, "%s: het gekozen dier is de tuinier" % stap)
		_kies(goed)
		waar(str(_stand().get("stap", "")) != stap, "%s: nu goed" % stap)
		Games.stop()
		State.s.erase("speler")
		_af()

## A turn whose answers were right is not thrown away: another animal after a
## right first answer takes over at the SECOND question; a turn stopped while
## the can pours comes back after a new day and ends with its star.
func test_een_goed_antwoord_blijft_staan() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(4, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := Beurt.maak(4, 4, 2)
	var tuinier := str(_stand().get("gast", ""))
	var ander := ""
	for g in gasten:
		if str(g["id"]) != tuinier:
			ander = str(g["id"])
			break
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(str(_stand().get("stap", "")), "v2", "de tweede vraag")
	Games.stop()
	State.s["speler"] = ander
	waar(Games.start(SPEL), "het gekozen dier neemt het over")
	gelijk(str(_stand().get("stap", "")), "v2", "de eerste vraag komt niet terug")
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier is de tuinier")
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.GIET_EERST + Spel.GIET_S * 0.5)
	gelijk(str(_stand().get("stap", "")), "giet", "het water komt")
	Games.stop()
	State.s.erase("speler")
	Hotel.morgen()
	waar(Games.start(SPEL), "een nieuwe dag")
	gelijk(str(_stand().get("stap", "")), "giet", "het water geven gaat verder")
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

## The board is there, big enough to read a centimetre, never over the
## gardener, the card or the strip.
func _keur_bord(wat: String) -> void:
	var dbg := Hits.debug()
	var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
	waar(dbg.has(BORD), "%s: het bord staat er" % wat)
	if not dbg.has(BORD) or _bord() == null:
		return
	var br: Rect2 = dbg[BORD]["rect"]
	var c := GroeiBord.cellen(_bord().p)
	waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5 and br.size.y / c.y >= Spel.CEL_MIN - 0.5,
		"%s: het bord is groot genoeg (%s)" % [wat, str(br)])
	if dier.size.x > 0.0:
		waar(not br.has_point(dier.get_center()),
			"%s: het bord staat niet over de tuinier (%s, %s)" % [wat, str(br), str(dier)])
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
		_va_eind("groei " + wat, teller, va_b)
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

## An upright phone (2026-12-22): the board stands beside the gardener over the
## whole height.  A centimetre in the magnifier can be counted, every ten on the
## stick has its number, and a miss does not make the board jump.
func test_staande_telefoon() -> void:
	for maat in Telefoonproef.SCHERMEN:
		await Telefoonproef.speel(self, SPEL, maat, func() -> void: _wereld(4, 4), func(wat: String) -> void:
			var gast := str(_stand().get("gast", ""))
			Telefoonproef.bord_vrij(self, BORD, gast, wat)
			var r := Telefoonproef.vak(BORD)
			waar(r.size.x >= 230.0, "%s: het bord neemt de breedte naast het dier (%s)" % [wat, str(r)])
			var m := GroeiBord.maten(_bord().p)
			var u := r.size.x / GroeiBord.cellen(_bord().p).x
			var cm := (float(m["ov_h"]) - 2.0 * float(m["loep_rand"]) - 0.2) * u / float(Beurt.VENSTER)
			waar(cm >= 7.8, "%s: een centimeter is te tellen (%.1f px)" % [wat, cm])
			var tien := (float(m["ov_h"]) - GroeiBord.TOP - GroeiBord.GROND4) * u / 10.0
			waar(tien >= float(m["fs"]) * u * 1.1, "%s: elk tiental heeft zijn getal (%.1f px)" % [wat, tien])
			waar(float(m["fs"]) * u >= 12.0, "%s: de cijfers zijn leesbaar" % wat)
			var v: Dictionary = Beurt.maak(4, 4, 2)["vragen"][0]
			_druk(_foute_knop(int(v["goed"])))
			await Telefoonproef.frames(6)
			gelijk(Telefoonproef.vak(BORD), r, "%s: na een misser staat het bord waar het stond" % wat))
