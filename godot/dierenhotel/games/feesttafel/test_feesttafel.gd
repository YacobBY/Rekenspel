extends Proef
## Tafels aan elkaar — het dakterras (golf3, 2026-12-11), headless.
##
## Phase 1: the pure turn logic of `FeesttafelBeurt` per group and per day —
## the growing pattern k·t + 2, the scale rule, the questions with their known
## slips, the real strip (`Afleiders.vier`) with exactly one right answer, the
## seat order, and the text rules (HOTEL.md §9).

const SPEL := "feesttafel"
const KAMER := "dakterras"
const KAART := "ft_kaart"
const STROOK := "ft_kaart_keuzes"
const BORD := "ft_bord"
const RIJ := "ft_rij"
const RUST := "rust_ft_stapel"
const LEEG := "ft_leeg"
const Beurt := preload("res://games/feesttafel/beurt.gd")
const Modellen := preload("res://games/feesttafel/modellen.gd")
const Spel := preload("res://games/feesttafel/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

## Every N (1 … 8) and sixty days of one group: same day, same turn; two
## questions, three distinct plausible slips each, and the real strip of four
## holds the answer exactly once.
func _elke(band: int, fn: Callable) -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var b := Beurt.maak(n, band, dag)
			var wat := "groep %d, %d gasten, dag %d" % [band, n, dag]
			gelijk(str(b), str(Beurt.maak(n, band, dag)), "%s: dezelfde dag, dezelfde beurt" % wat)
			var k := int(b["k"])
			waar(k == 2 or k == 4, "%s: 2 of 4 erbij per tafel" % wat)
			gelijk(str(b["rij"]), str([k + 2, 2 * k + 2, 3 * k + 2]), "%s: het bord 1, 2, 3 tafels" % wat)
			gelijk(int(b["stoelen"]), k * int(b["t"]) + 2, "%s: k·t + 2" % wat)
			waar(int(b["t"]) > 3, "%s: de vraag gaat verder dan het bord" % wat)
			var vragen: Array = b["vragen"]
			gelijk(vragen.size(), 2, "%s: twee vragen" % wat)
			for v in vragen:
				var goed := int(v["goed"])
				var liever: Array = v["liever"]
				gelijk(liever.size(), 3, "%s, %s: drie afleiders" % [wat, v["soort"]])
				var gezien := {}
				for l in liever:
					waar(int(l) > 0 and int(l) != goed, "%s, %s: afleider %d > 0 en niet %d" % [wat, v["soort"], int(l), goed])
					waar(not gezien.has(int(l)), "%s, %s: afleider %d één keer" % [wat, v["soort"], int(l)])
					gezien[int(l)] = true
					waar(absi(int(l) - goed) <= maxi(10, goed * 2), "%s: %d is een denkbare fout bij %d" % [wat, int(l), goed])
				var strook := _getallen(v, vragen.find(v), dag)
				gelijk(strook.size(), 4, "%s, %s: een strook van vier" % [wat, v["soort"]])
				gelijk(strook.count(goed), 1, "%s, %s: het antwoord precies één keer" % [wat, v["soort"]])
				var uniek := {}
				for s in strook:
					uniek[s] = true
				gelijk(uniek.size(), 4, "%s: vier verschillende" % wat)
				gelijk(str(strook), str(_getallen(v, vragen.find(v), dag)),
					"%s: dezelfde strook na een misser" % wat)
				var genoemd := 0
				for l in liever:
					if strook.has(int(l)):
						genoemd += 1
				waar(genoemd >= 1, "%s, %s: een genoemde fout staat op de strook" % [wat, v["soort"]])
				waar(Ui.keur_regel(SPEL, "%s %s" % [Beurt.ICOON, str(v["zin"])]), "%s: kaartzin %s" % [wat, v["zin"]])
			fn.call(n, b)

## The strip of question `i` (0 = v1, 1 = v2) on day `dag`, built exactly as the
## game screen builds it (`spel.gd::_kaart_neer` → `Ui._getal_keuzes`).
func _getallen(v: Dictionary, i: int, dag: int, nr := 0) -> Array[int]:
	var stap := "v1" if i == 0 else "v2"
	var zaad: int = Beurt.kaart_zaad(KAART + stap, dag, nr)
	return Afleiders.vier(int(v["goed"]), zaad, {"liever": v["liever"], "min": int(v["min"]),
		"max": int(v["max"]), "spreid": true})

## The button names of that strip (`Kn<getal>`), as `_strook()` reads them.
func _namen(v: Dictionary, i: int, dag: int) -> Array[String]:
	var uit: Array[String] = []
	for g in _getallen(v, i, dag):
		uit.append("Kn%d" % g)
	return uit

## Blind check 2026-12-11: the right answer sat on the second button on every
## band-4 card 2 and band-5 card 1.  Over N = 1 … 8 × 60 days per band each of
## the four places holds the right answer in 15–35 % of the turns, per card —
## band-4 card 1 too, since it asks the stools at 4 tables (fix round
## 2026-12-13; "erbij per tafel" had answer 2 above a floor of 1).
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
				waar(deel >= 0.15 and deel <= 0.35,
					"groep %d, kaart %d: plek %d heeft %.0f %% (%s)" % [band, i + 1, p + 1, deel * 100.0, str(plek)])

## A day has more than one turn: the number of finished turns (`beurt_nr`) is in
## the seed, so the second turn of a day is (almost always) another one, while
## the same number gives the same turn (R2).  Review theme 2026-12-13.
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
				if str(a["vragen"]) == str(b["vragen"]) \
						and str(_getallen(a["vragen"][1], 1, dag, 0)) == str(_getallen(b["vragen"][1], 1, dag, 1)):
					zelfde += 1
		waar(float(zelfde) / float(totaal) <= 0.25,
			"groep %d: de tweede beurt van een dag is meestal een andere (%d van %d gelijk)" % [band, zelfde, totaal])

## Groep 4 (the floor): square or long tables, t = 5 … 12; first "how many
## more per table", then "how many seats at t tables" — T = k·N + r.
func test_groep4_stoelen_bij_t_tafels() -> void:
	var vormen := {}
	_elke(4, func(n: int, b: Dictionary) -> void:
		vormen[str(b["vorm"])] = true
		var t := int(b["t"])
		waar(t >= 5 and t <= 12, "groep 4: 5 … 12 tafels (%d)" % t)
		var r := t - n
		waar(r >= 3 and r <= 5 or t == 5 or t == 12, "groep 4: t = N + 3 … 5 (%d, %d)" % [n, t])
		waar(int(b["stoelen"]) <= 50, "groep 4: hooguit 50 stoelen")
		gelijk(str(b["vragen"][0]["soort"]), "volgende", "groep 4: eerst de rij na het bord")
		gelijk(str(b["vragen"][0]["zin"]), "Hoeveel stoelen bij 4 tafels?", "groep 4: vier tafels")
		gelijk(int(b["vragen"][0]["goed"]), 4 * int(b["k"]) + 2, "groep 4: 4·k + 2")
		gelijk(str(b["vragen"][1]["soort"]), "stoelen", "groep 4: dan de stoelen")
		gelijk(int(b["vragen"][1]["goed"]), int(b["stoelen"]), "groep 4: k·t + 2"))
	waar(vormen.has("vierkant") and vormen.has("lang"), "groep 4: vierkante en lange tafels")
	# the example of the brief: 7 square tables seat 16
	gelijk(Beurt.stoelen(7, 2), 16, "7 vierkante tafels: 16 stoelen")
	gelijk(str(Beurt.liever_stoelen(7, 2)), str([14, 28, 18]), "de koppen vergeten, elke tafel 4, de koppen dubbel")
	gelijk(str(Beurt.liever_erbij(2)), str([4, 1, 3]), "erbij: één tafel heeft er 4")
	gelijk(Beurt.stoelen(7, 4), 30, "7 lange tafels: 30 stoelen")
	gelijk(str(Beurt.liever_stoelen(7, 4)), str([28, 42, 32]), "lang: 28, 42, 32")
	gelijk(str(Beurt.liever_erbij(4)), str([6, 2, 3]), "erbij lang: één tafel heeft er 6")
	var dag := _dag_voor(4, 4, 7, 2)
	var b := Beurt.maak(4, 4, dag)
	gelijk(str(b["vragen"][1]["zin"]), "Hoeveel stoelen bij 7 tafels?", "de kaartzin noemt de 7")
	gelijk(int(b["vragen"][1]["goed"]), 16, "4 gasten, 7 tafels: 16")

## Groep 5: the board also says "10 tafels: 22 stoelen"; first the far
## question (20 or 30 tables), then the inverse "how many tables for d animals".
func test_groep5_ver_en_omgekeerd() -> void:
	var verre := {}
	_elke(5, func(_n: int, b: Dictionary) -> void:
		var k := int(b["k"])
		gelijk(int(b["basis"]), 10, "groep 5: de regel voor tien")
		gelijk(int(b["basis_stoelen"]), 10 * k + 2, "groep 5: tien tafels")
		verre[int(b["ver"])] = true
		gelijk(int(b["ver_stoelen"]), int(b["ver"]) * k + 2, "groep 5: k·ver + 2")
		gelijk(str(b["vragen"][0]["soort"]), "ver", "groep 5: eerst ver weg")
		gelijk(int(b["vragen"][0]["goed"]), int(b["ver_stoelen"]), "groep 5: de verre vraag")
		gelijk(str(b["vragen"][1]["soort"]), "tafels", "groep 5: dan omgekeerd")
		gelijk(int(b["vragen"][1]["goed"]), int(b["t"]), "groep 5: t tafels")
		gelijk(int(b["dieren"]), int(b["stoelen"]), "groep 5: zoveel dieren als stoelen")
		# the sign "10 tafels: 22 stoelen" stands on the board during card 2:
		# it may never be the question (review 2026-12-11, answer leak)
		waar(int(b["t"]) != int(b["basis"]), "groep 5: nooit %d tafels (het bordje)" % int(b["basis"]))
		waar(int(b["dieren"]) != int(b["basis_stoelen"]) and int(b["dieren"]) != int(b["ver_stoelen"]),
			"groep 5: de dieren staan niet op het bord (%d)" % int(b["dieren"])))
	waar(verre.has(20) and verre.has(30), "groep 5: 20 en 30 tafels")
	gelijk(Beurt.stoelen(20, 2), 42, "20 tafels: 42")
	gelijk(str(Beurt.liever_ver(20, 2)), str([44, 40, 80]), "het dubbele van 22, de koppen vergeten, elke tafel 4")
	gelijk(str(Beurt.liever_tafels(9, 2)), str([10, 5, 8]), "20 dieren: 10 = 20 : 2, 5 = 20 : 4, 8")
	gelijk(str(Beurt.liever_tafels(7, 4)), str([5, 8, 6]), "30 dieren aan lange tafels: 5 = 30 : 6, 8, 6")
	var dag := _dag_voor(6, 5, 9, 2)
	var b := Beurt.maak(6, 5, dag)
	gelijk(str(b["vragen"][1]["zin"]), "Hoeveel tafels voor 20 dieren?", "de kaartzin noemt de 20")
	gelijk(int(b["vragen"][1]["goed"]), 9, "20 dieren: 9 tafels")

## Groep 3 (only as a floor, `groep3()`): square tables, 4 … 6 of them.
func test_groep3_kleine_rij() -> void:
	groep3()
	_elke(3, func(_n: int, b: Dictionary) -> void:
		gelijk(int(b["k"]), 2, "groep 3: vierkante tafels")
		waar(int(b["t"]) >= 4 and int(b["t"]) <= 6, "groep 3: 4 … 6 tafels")
		waar(int(b["stoelen"]) <= 14, "groep 3: hooguit 14 stoelen"))
	var b := Beurt.maak(2, 3, _dag_voor(2, 3, 5, 2))
	gelijk(int(b["stoelen"]), 12, "5 tafels: 12 stoelen")

## The seats run once round the row in the order a child counts: the left
## head, the back from left to right, the right head, the front back — every
## seat once, k/2 per long side of a table.
func test_de_stoelen_rond_de_rij() -> void:
	for k in [2, 4]:
		for t in range(1, 13):
			var gezien := {}
			var s := Beurt.stoelen(t, k)
			for i in s:
				var p := Beurt.stoel(i, t, k)
				var sleutel := "%.2f,%.2f" % [p.x, p.y]
				waar(not gezien.has(sleutel), "k %d, t %d: stoel %d één keer" % [k, t, i])
				gezien[sleutel] = true
				waar(p.x >= 0.0 and p.x <= float(t) and p.y >= 0.0 and p.y <= 1.0, "k %d, t %d: aan de rij" % [k, t])
			gelijk(Beurt.stoel(0, t, k), Vector2(0.0, 0.5), "de linkerkop eerst")
			gelijk(Beurt.stoel(1 + (k >> 1) * t, t, k), Vector2(float(t), 0.5), "k %d, t %d: de rechterkop" % [k, t])
			var achter := 0
			for i in s:
				if Beurt.stoel(i, t, k).y == 0.0:
					achter += 1
			gelijk(achter, (k >> 1) * t, "k %d, t %d: k/2 per tafel aan de achterkant" % [k, t])

func test_zinnen_volgen_de_tekstregels() -> void:
	for zin in Beurt.vragen():
		for icoon in [Beurt.ICOON, Beurt.ICOON_TEL, Beurt.ICOON_AF]:
			var heel := "%s %s" % [icoon, zin]
			waar(Ui.keur_regel(SPEL, heel), "keur_regel: %s" % heel)
	for zin in Beurt.zinnen() + [Beurt.ICOON, Beurt.ICOON_TEL, Beurt.ICOON_AF, "🛏"]:
		gelijk(str(Ui.mist_tekens(zin)), "[]", "elk teken in de fonts: %s" % zin)
		for woord in ["fout", "nee", "jammer", "snel"]:
			waar(not zin.to_lower().contains(woord), "%s: niets straffends (%s)" % [zin, woord])
	waar(Ui.keur_taak(SPEL, Beurt.TAAK), "het briefje heeft ≤ 6 woorden")

## The first day (from 1) on which `n` guests in group `band` get `t` tables
## of `k` more per table.
func _dag_voor(n: int, band: int, t: int, k: int) -> int:
	for dag in range(1, 400):
		var b := Beurt.maak(n, band, dag)
		if int(b["t"]) == t and int(b["k"]) == k:
			return dag
	fout("geen dag met %d tafels (k %d) voor %d gasten in groep %d" % [t, k, n, band])
	return 1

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

func _rij() -> Dictionary:
	return World.decor_plek(RIJ, KAMER)

func _bord() -> FeesttafelBord:
	return _knoop(BORD) as FeesttafelBord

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

## The row bakes for every size: one stool per seat, no voxel twice, the
## stack shrinks, and the longest row with its stack stays on the party floor
## (x 56..112, z 16..56; tmp/golf3/plekken.md).
func test_de_rij_bakt() -> void:
	for k in [2, 4]:
		for t in range(0, 13):
			var vox := Modellen.rij({"t": t, "k": k, "gezet": t, "kruk": Beurt.stoelen(t, k),
				"taart": true, "stapel": 4})
			var gezien := {}
			var krukken := 0
			for v in vox:
				var sl := Vector3i(int(v["x"]), int(v["y"]), int(v["z"]))
				waar(not gezien.has(sl), "k %d, t %d: voxel %s één keer" % [k, t, str(sl)])
				gezien[sl] = true
				if v["k"] == Modellen.KRUK:
					krukken += 1
				var wx := Spel.RIJ_X + int(v["x"])
				var wz := Spel.RIJ_Z + int(v["z"])
				waar(wx >= 56 and wx <= 112 and wz >= 16 and wz <= 56,
					"k %d, t %d: op de feestvloer (%d, %d)" % [k, t, wx, wz])
			gelijk(krukken, Beurt.stoelen(t, k), "k %d, t %d: een kruk per stoel" % [k, t])
	var rust := Modellen.rij(Spel.RUST_PARAMS)
	waar(rust.size() > 0, "in rust staat de stapel")
	var leeg := Modellen.rij({"t": 7, "k": 2, "gezet": 0, "kruk": 0, "stapel": 0})
	gelijk(leeg.size(), 0, "geen tafel, geen kruk, geen stapel: niets")
	# the host stands beside the row, never on it
	waar(Spel.GAST_X > float(Spel.RIJ_X + 2 * 12 + 2), "de gastheer staat naast de rij")

# ------------------------------------------------------------- aanmelding

func test_aanmelding() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt feesttafel")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "Tafels aan elkaar", "naam")
	gelijk(str(d.get("kamer", "")), KAMER, "op het dakterras")
	gelijk(bool(d.get("stub", true)), false, "geen stub: speelbaar")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), RUST, "de ingang hangt aan de stapel")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "icoon")
	gelijk(str(hs.get("label", "")), Beurt.KNOP, "label: pictogram én woord")
	var modellen: Dictionary = d.get("modellen", {})
	for m in [Spel.MODEL_RIJ, Spel.MODEL_STAPEL]:
		waar(modellen.has(m), "%s wordt aangemeld" % m)
		waar(Art.heeft_model(m), "en Art kent %s" % m)
	gelijk((d.get("rust", []) as Array).size(), 1, "één rustspul: de stapel")
	var kan: Callable = d["kan"]
	waar(not kan.call({"gasten": []}), "zonder gasten geen gastheer")
	waar(kan.call({"gasten": [{"bed": ""}, {"bed": "bed1"}]}), "een gast met een bed wel")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: op het dakterras")
	waar(not d.has("wens"), "het spel vervult geen wens")
	gelijk(str((d["rust"] as Array)[0]["model"]), Spel.MODEL_STAPEL, "in rust: de stapel klaptafels")

# ------------------------------------------------------------- beurten

## Groep 4: 4 guests, 7 square tables.  "Stoelen bij 4 tafels?" 10, then "stoelen
## bij 7 tafels?" 16 — a miss first: the host sulks, nothing moves.
func test_een_beurt_in_groep_4() -> void:
	alleen_spellen([SPEL])
	var dag := _dag_voor(4, 4, 7, 2)
	_op()
	_wereld(4, 4, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	gelijk(World.kamer_nu(), KAMER, "de camera is op het dakterras")
	gelijk(str(_stand().get("stap", "")), "v1", "eerst de eerste vraag")
	var gast := str(_stand().get("gast", ""))
	var d = World.dier(gast)
	waar(d != null and d.kamer == KAMER, "de gastheer is op het dakterras")
	if d != null:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 1.0, "bij de stapel")
	gelijk(Games.speler(), gast, "de gastheer staat op de spelbalk")
	var rp: Dictionary = _rij().get("params", {})
	gelijk(int(rp.get("gezet", -1)), 0, "nog geen tafel")
	gelijk(int(rp.get("stapel", 0)), 4, "de volle stapel")
	var bord := _bord()
	waar(bord != null, "het patroon staat groot in beeld")
	if bord != null:
		gelijk(FeesttafelBord.rijen(bord.p).size(), 3, "1, 2 en 3 tafels")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s Hoeveel stoelen bij 4 tafels?" % Beurt.ICOON, "de eerste vraag")
	var b4 := Beurt.maak(4, 4, dag)
	var v1: Dictionary = (b4["vragen"] as Array)[0]
	var v2: Dictionary = (b4["vragen"] as Array)[1]
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "10 en zijn fouten, gebouwd zoals het scherm")
	waar(_strook().has("Kn10"), "10 staat op de strook")
	var voor := beeld(SPEL)
	_druk(_foute_knop(10, v1["liever"]))
	waar(is_sip(gast), "de gastheer is teleurgesteld")
	waar(mis_wolk(KAART, gast), "🔄 Nog een keer")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser is geteld")
	gelijk(int(State.s["sterren"]), sterren, "een misser kost niets en geeft niets")
	gelijk(_kaart_tekst("Kolom/Hulp"), "", "geen hulpregel")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	niets_erbij(voor, beeld(SPEL), "groep 4")
	gelijk(str(_strook()), str(_namen(v1, 0, dag)), "dezelfde vier getallen")
	gelijk(int(_rij().get("params", {}).get("gezet", -1)), 0, "nog steeds geen tafel")
	_kies(10)
	gelijk(str(_stand().get("stap", "")), "v2", "nu de tweede vraag")
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(_kaart_tekst("Kolom/Regel"), "%s Hoeveel stoelen bij 7 tafels?" % Beurt.ICOON, "de tweede vraag")
	gelijk(str(_strook()), str(_namen(v2, 1, dag)), "16 en zijn fouten, gebouwd zoals het scherm")
	waar(_strook().has("Kn16"), "16 staat op de strook")
	gelijk(int(_rij().get("params", {}).get("gezet", -1)), 0, "nog geen tafel na de eerste")
	var signaal := (State.s["signaal"] as Array).size()
	var goed_gehoord := await _hoor(0.0, func() -> void: _kies(16))
	waar(goed_gehoord.has("ja"), "dat klopt! (%s)" % str(goed_gehoord))
	gelijk(str(_stand().get("stap", "")), "tel", "de tafels gaan erbij")
	gelijk(int(State.s["sterren"]), sterren, "de ster komt aan het eind")
	var later := await _luister_tot("af", 15.0)
	gelijk(str(_stand().get("stap", "")), "af", "de beurt is af")
	for i in range(1, 17):
		waar(later.has("plop%d" % i), "kruk %d hoorbaar geteld" % i)
	waar(later.has("hoera"), "hoera (%s)" % str(later))
	rp = _rij().get("params", {})
	gelijk(int(rp.get("gezet", 0)), 7, "zeven tafels")
	gelijk(int(rp.get("kruk", 0)), 16, "zestien krukjes")
	waar(bool(rp.get("taart", false)), "op elke tafel een cakeje")
	gelijk(int(rp.get("stapel", -1)), 0, "de stapel is op")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster voor het meedoen")
	var sig: Array = State.s["signaal"]
	gelijk(sig.size(), mini(signaal + 1, State.SIGNAAL_MAX), "één keer geteld (State.tel)")
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON_AF, Beurt.T_AF], "de slotzin")
	gelijk(_kaart_tekst("Kolom/Rij/Vak"), "16", "met het aantal stoelen")
	waar(_knoop(STROOK) == null, "geen strook meer")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "de volgende beurt is een andere")
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel is vanzelf dicht")
	gelijk(int(State.s["sterren"]), sterren + 1, "nog steeds één ster")
	_af()

## Groep 5 (seven guests: the band needs them): the board also shows the row
## of ten under its sign; "stoelen bij 20 of 30 tafels?" (44 = the double of
## 22), then "tafels voor 24 dieren?" 11 (never 10: the sign says 22).
func test_een_beurt_in_groep_5() -> void:
	alleen_spellen([SPEL])
	var dag := _dag_voor(7, 5, 11, 2)
	_op()
	_wereld(7, 5, dag)
	var b := Beurt.maak(7, 5, dag)
	waar(Games.start(SPEL), "het spel start")
	var bord := _bord()
	waar(bord != null and FeesttafelBord.rijen(bord.p).size() == 4, "het bord heeft ook de rij van tien")
	var v1: Dictionary = b["vragen"][0]
	gelijk(_kaart_tekst("Kolom/Regel"), "%s %s" % [Beurt.ICOON, str(v1["zin"])], "de verre vraag")
	waar(_strook().has("Kn%d" % int(v1["goed"])), "het antwoord staat erop")
	_druk(_foute_knop(int(v1["goed"]), v1["liever"]))
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_kies(int(v1["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(_kaart_tekst("Kolom/Regel"), "%s Hoeveel tafels voor 24 dieren?" % Beurt.ICOON, "omgekeerd")
	waar(_strook().has("Kn11"), "11 staat op de strook (%s)" % str(_strook()))
	_druk(_foute_knop(11, (b["vragen"] as Array)[1]["liever"]))
	gelijk(str(_stand().get("stap", "")), "v2", "dezelfde vraag")
	gelijk(int(_rij().get("params", {}).get("gezet", -1)), 0, "geen tafel na een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	_kies(11)
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_rij().get("params", {}).get("gezet", 0)), 11, "elf tafels")
	gelijk(int(_rij().get("params", {}).get("kruk", 0)), 24, "vierentwintig krukjes")
	gelijk(int(_stand().get("missers", 0)), 2, "twee missers")
	_af()

func test_een_beurt_in_groep_3() -> void:
	alleen_spellen([SPEL])
	groep3()
	_op()
	_wereld(2, 3, 2)
	var b := Beurt.maak(2, 3, 2)
	waar(Games.start(SPEL), "het spel start")
	_kies(2)
	await _wacht(Spel.SOM_S + 0.1)
	_kies(int(b["stoelen"]))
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
	gelijk(int(_rij().get("params", {}).get("gezet", -1)), 0, "geen tafel")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(int(State.s["sterren"]), sterren, "na de eerste vraag nog geen ster")
	gelijk(int(_rij().get("params", {}).get("gezet", -1)), 0, "en nog geen tafel")
	_druk(_foute_knop(int(b["vragen"][1]["goed"]), b["vragen"][1]["liever"]))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	gelijk(int(_rij().get("params", {}).get("gezet", -1)), 0, "ook niet na een misser op de tweede")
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
	gelijk(str(_stand().get("gast", "")), gast, "dezelfde gastheer")
	gelijk(str(_stand().get("stap", "")), "v1", "dezelfde vraag staat er")
	gelijk(str(_strook()), str(keuzes), "met dezelfde vier getallen in dezelfde volgorde")
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.TAFEL_EERST + Spel.TAFEL_S * 2.5)
	var half := int(_stand().get("gezet", 0))
	waar(half > 0 and half < int(b["t"]), "de tafels staan half (%d)" % half)
	waar(State.bewaar(), "de opslag is geschreven")
	Games.stop()
	State.s = State.standaard()
	waar(State.lees(), "en teruggelezen")
	World.sync(State.s["gasten"])
	waar(Games.start(SPEL), "het spel start opnieuw")
	gelijk(str(_stand().get("stap", "")), "tel", "het tellen gaat verder")
	waar(int(_stand().get("gezet", 0)) >= half, "vanaf de tafels die staan")
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("kruk", 0)), int(b["stoelen"]), "en alle krukjes staan")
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
		var gastheer := str(_stand().get("gast", ""))
		var ander := ""
		for i in 4:
			if str(gasten[i]["id"]) != gastheer:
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
		gelijk(str(_stand().get("gast", "")), ander, "%s: het gekozen dier is de gastheer" % stap)
		_kies(goed)
		waar(str(_stand().get("stap", "")) != stap, "%s: nu goed" % stap)
		Games.stop()
		State.s.erase("speler")
		_af()

## Review 2026-12-11: a turn whose answers were right is not thrown away.
## Another animal on the game bar after a right first answer takes over at the
## SECOND question; a turn stopped while its tables go out comes back after a
## new day and ends with its star.
func test_een_goed_antwoord_blijft_staan() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(4, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := Beurt.maak(4, 4, 2)
	var gastheer := str(_stand().get("gast", ""))
	var ander := ""
	for g in gasten:
		if str(g["id"]) != gastheer:
			ander = str(g["id"])
			break
	_kies(int(b["vragen"][0]["goed"]))
	await _wacht(Spel.SOM_S + 0.1)
	gelijk(str(_stand().get("stap", "")), "v2", "de tweede vraag")
	Games.stop()
	State.s["speler"] = ander
	waar(Games.start(SPEL), "het gekozen dier neemt het over")
	gelijk(str(_stand().get("stap", "")), "v2", "de eerste vraag komt niet terug")
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier is de gastheer")
	_kies(int(b["vragen"][1]["goed"]))
	await _wacht(Spel.SOM_S + Spel.TAFEL_EERST + Spel.TAFEL_S * 1.5)
	gelijk(str(_stand().get("stap", "")), "tel", "de tafels gaan erbij")
	Games.stop()
	State.s.erase("speler")
	Hotel.morgen()
	waar(Games.start(SPEL), "een nieuwe dag")
	gelijk(str(_stand().get("stap", "")), "tel", "het tellen gaat verder")
	gelijk(int(_stand().get("dag", 0)), 2, "met de eigen dag van de beurt")
	await _wacht_op_stap("af", 15.0)
	gelijk(int(_stand().get("kruk", 0)), int(b["stoelen"]), "alle krukjes staan")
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
			var dbg := Hits.debug()
			var gast := str(_stand().get("gast", ""))
			var dier := World.vlak_van_dier(gast)
			waar(dbg.has(BORD), "%s: het bord staat er" % wat)
			if dbg.has(BORD):
				var br: Rect2 = dbg[BORD]["rect"]
				var c := FeesttafelBord.cellen(_bord().p)
				waar(br.size.x / c.x >= Spel.CEL_MIN - 0.5,
					"%s: een tafel op het bord is groot genoeg (%s)" % [wat, str(br)])
				if dier.size.x > 0.0:
					waar(not br.has_point(dier.get_center()),
						"%s: het bord staat niet over de gastheer (%s, %s)" % [wat, str(br), str(dier)])
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := br.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: het bord ligt niet over %s (%s, %s)" % [wat, id, str(br), str(andere)])
			var b := Beurt.maak(8, band, 2)
			_kies(int(b["vragen"][0]["goed"]))
			await _wacht(Spel.SOM_S + 0.1)
			for _f in 3:
				await boom.process_frame
			_keur(kader.size, "%s tweede vraag" % wat)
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
		_va_eind("feesttafel " + wat, teller, va_b)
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

func test_staand_staan_de_rijen_naast_elkaar() -> void:
	for maat in STAANDE:
		await _staand_op(maat)
		for band in [4, 5]:
			var wat := "%s groep %d" % [str(maat), band]
			waar(await _staand_beurt(5 if band == 4 else 7, band), "%s: het spel start" % wat)
			var gast := str(_stand().get("gast", ""))
			_keur_staand(BORD, gast, wat)
			var spel = Games._knoop
			var bord := _bord()
			if bord != null:
				waar(bord.staand, "%s: de staande indeling" % wat)
				var lay := FeesttafelBord.staand_maat(spel.bord_params(), bord.size)
				# under each other the row of ten had tables of 14 and stools of 5 units
				waar(float(lay["cel"]) >= 24.0, "%s: een stoel is te tellen (tafel %.1f)" % [wat, float(lay["cel"])])
			# the party row at the end: the longest one there is
			spel.S["stap"] = "tel"
			spel.S["gezet"] = int(spel.B["t"])
			spel.S["kruk"] = int(spel.B["stoelen"])
			spel._teken()
			_keur_staand(BORD, gast, wat + ", het feest")
		await _staand_af()
	# the longest party of all, on the smallest place
	for k in [2, 4]:
		var q := {"k": k, "basis": 10, "basis_stoelen": FeesttafelBeurt.stoelen(10, k), "t": 12,
			"gezet": 12, "kruk": FeesttafelBeurt.stoelen(12, k), "af": true}
		var lay := FeesttafelBord.staand_maat(q, Vector2(348, 220))
		var maat: Vector2 = lay["maat"]
		waar(maat.x <= 348.0 and maat.y <= 220.0, "k %d: past (%s)" % [k, str(maat)])
		waar(float(lay["feest"]) * (12.0 + 2.0 * FeesttafelBord.KOP) <= 348.0, "k %d: de feestrij past in de breedte" % k)
