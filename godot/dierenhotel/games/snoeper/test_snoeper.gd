extends Proef
## snoeper — Wie heeft er gesnoept? (keuken), headless.
##
## Phase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days — the sums, the slips on the strip, determinism, and
## every sentence against the text rules and the font subset.

const SPEL := "snoeper"
const KAMER := "keuken"
const KAART := "sn_som"
const STROOK := "sn_som_keuzes"
const VIEW := "sn_view"
const TAG := "sn_tal"
const PLAAT := "sn_plaat"
const TAFEL := "keukentafel"
const Beurt := preload("res://games/snoeper/beurt.gd")
const Spel := preload("res://games/snoeper/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false
var _teller := {"reken": 0, "spel": 0}

func _eenheden_over(t: int, weg: int) -> bool:
	return weg % 10 > t % 10

# ------------------------------------------------------------------ de som

func test_de_voorbeelden_uit_het_ontwerp() -> void:
	# groep 4: 80 − 53 = 27 — over het tiental, de slips 33 / 37 / 53.
	gelijk(Beurt.slips_min(80, 53), [33, 37, 53], "80 − 53: kleiner-van-groter, tiental vergeten, wat over is")
	waar(Beurt.over_het_tiental(80, 12, 49).has(27), "80 − 27 gaat over het tiental")
	waar(not Beurt.over_het_tiental(80, 12, 49).has(30), "80 − 30 gaat niet over het tiental")
	gelijk(Beurt.blok(53), {"rijen": 5, "los": 3}, "53 ligt als 5 rijen van tien en 3 los")
	# groep 5: 6 × 8 = 48, dan 48 − 29 = 19.
	gelijk(Beurt.slips_keer(6, 8), [40, 54, 14], "6 × 8: een rij te weinig, een kolom te veel, opgeteld")
	gelijk(Beurt.slips_min(48, 29), [21, 29], "48 − 29: kleiner-van-groter 21, 29 = 19 + 10 = wat over is")
	waar(Beurt.over_het_tiental(48, 11, 37) == [19, 29], "48: alleen 19 en 29 gaan over het tiental")

func test_vaste_beurten_per_band() -> void:
	# Vaste getallen: dezelfde N, groep en dag geven altijd deze beurt.
	var b4 := Beurt.maak(6, 4, 2)
	var b5 := Beurt.maak(4, 5, 2)
	groep3()
	var b3 := Beurt.maak(5, 3, 2)
	# groep 4, N 6, dag 2: 85 − __ = 38 → 47 (7·6 + 43; over het tiental: 5 < 8).
	gelijk([b4["totaal"], b4["weg"], b4["over"]], [85, 47, 38], "groep 4: 85 − 38 = 47")
	gelijk(b4["stappen"][0]["som"], "85 − __ = 38", "groep 4: de somregel")
	# (kern 2026-12-13: the seed is mixed before it draws the place — every
	# `spreid` strip moved once; here the answer is last, the slip below it first)
	gelijk(Beurt.keuzes(b4["stappen"][0]), [38, 45, 46, 47], "groep 4: wat over is, twee buren, goed")
	# groep 5, N 4, dag 2: 6 × 9 = 54, dan 54 − __ = 29 → 25.
	gelijk([b5["rijen"], b5["breed"], b5["totaal"], b5["weg"], b5["over"]], [6, 9, 54, 25, 29], "groep 5: 6 × 9 = 54, 54 − 29 = 25")
	gelijk(b5["stappen"][0]["som"], "6 × 9 = __", "groep 5: eerst de plaat")
	# (review 2026-12-13: `spreid`, the place from the seed — here the answer is last)
	gelijk(Beurt.keuzes(b5["stappen"][0]), [15, 45, 48, 54], "groep 5: opgeteld, een rij minder, een kolom minder, goed")
	gelijk(Beurt.keuzes(b5["stappen"][1]), [23, 24, 25, 35], "groep 5: de tweede kaart (+1 vergeten, goed, tiental vergeten)")
	# groep 3 (vloer), N 5, dag 2: 15 − __ = 8 → 7, de gaten blijven.
	gelijk([b3["totaal"], b3["weg"], b3["over"]], [15, 7, 8], "groep 3: 15 − 8 = 7")
	gelijk(Beurt.keuzes(b3["stappen"][0]), [6, 7, 13, 17], "groep 3: de strook")
	gelijk((b5["stappen"] as Array).size(), 2, "groep 5: twee kaarten")
	gelijk(b5["rijen"], 6, "groep 5, N 4: zes rijen")
	gelijk((b3["stappen"] as Array).size(), 1, "groep 3: één kaart")
	waar(bool(b3["gaten"]), "groep 3: de gaten blijven")

func test_dezelfde_argumenten_dezelfde_beurt() -> void:
	for band in [3, 4, 5]:
		for n in [1, 4, 8]:
			var a := Beurt.maak(n, band, 7, 1)
			var b := Beurt.maak(n, band, 7, 1)
			gelijk(a, b, "groep %d N %d: dezelfde beurt" % [band, n])
			for i in (a["stappen"] as Array).size():
				gelijk(Beurt.keuzes(a["stappen"][i]), Beurt.keuzes(b["stappen"][i]),
					"groep %d N %d stap %d: dezelfde vier getallen in dezelfde volgorde" % [band, n, i])
	var anders := 0
	for dag in range(1, 11):
		if Beurt.maak(5, 4, dag)["weg"] != Beurt.maak(5, 4, dag + 1)["weg"]:
			anders += 1
	waar(anders >= 5, "elke dag een andere vraag (%d van 10)" % anders)

func test_bereik_voor_elke_n_en_dag() -> void:
	for n in range(1, 9):
		for dag in range(1, 61):
			var wat := "N %d dag %d" % [n, dag]
			var b3 := Beurt.maak(n, 3, dag)
			waar(int(b3["totaal"]) <= 20 and int(b3["weg"]) >= 2 and int(b3["weg"]) <= 9,
				"groep 3 %s: T ≤ 20, weg 2…9" % wat)
			waar(int(b3["over"]) >= 2, "groep 3 %s: er blijft wat over" % wat)
			var b4 := Beurt.maak(n, 4, dag)
			var t4 := int(b4["totaal"])
			var r4 := t4 - 7 * n
			waar(r4 >= 35 and r4 <= 44, "groep 4 %s: T = 7·N + r, r 35…44 (T %d)" % [wat, t4])
			waar(t4 >= 42 and t4 <= 100, "groep 4 %s: T 42…100" % wat)
			waar(int(b4["weg"]) >= 12 and int(b4["weg"]) <= 49 and int(b4["over"]) >= 12,
				"groep 4 %s: weg 12…49, over ≥ 12" % wat)
			waar(_eenheden_over(t4, int(b4["weg"])), "groep 4 %s: %d − %d over het tiental" % [wat, t4, int(b4["over"])])
			gelijk((b4["stappen"] as Array).size(), 1, "groep 4 %s: één kaart" % wat)
			var b5 := Beurt.maak(n, 5, dag)
			var t5 := int(b5["totaal"])
			gelijk(int(b5["rijen"]), clampi(n + 2, 5, 9), "groep 5 %s: rijen = N + 2" % wat)
			waar(int(b5["breed"]) >= 6 and int(b5["breed"]) <= 9, "groep 5 %s: rijen van 6…9" % wat)
			gelijk(t5, int(b5["rijen"]) * int(b5["breed"]), "groep 5 %s: T = rijen × breed" % wat)
			waar(int(b5["weg"]) >= 11 and int(b5["over"]) >= 11, "groep 5 %s: weg en over ≥ 11" % wat)
			waar(_eenheden_over(t5, int(b5["weg"])), "groep 5 %s: %d − %d over het tiental" % [wat, t5, int(b5["over"])])
			gelijk((b5["stappen"] as Array).size(), 2, "groep 5 %s: twee kaarten" % wat)
			gelijk(int(b5["stappen"][0]["goed"]), t5, "groep 5 %s: eerst de plaat" % wat)
			for b in [b3, b4, b5]:
				gelijk(int(b["totaal"]) - int(b["over"]), int(b["weg"]), "%s: T − over = weg" % wat)
				gelijk(int(b["stappen"].back()["goed"]), int(b["weg"]), "%s: de laatste kaart vraagt wat weg is" % wat)

func test_precies_een_goed_antwoord_en_echte_slips() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var b := Beurt.maak(n, band, dag)
				for stap in b["stappen"]:
					var wat := "groep %d N %d dag %d %s" % [band, n, dag, stap["id"]]
					var k := Beurt.keuzes(stap)
					gelijk(k.size(), 4, wat + ": vier keuzes")
					gelijk(k.count(int(stap["goed"])), 1, wat + ": precies één goed")
					var uniek := {}
					for g in k:
						uniek[g] = true
						waar(g >= 1 and g <= 99, wat + ": %d binnen 1…99" % g)
					gelijk(uniek.size(), 4, wat + ": vier verschillende getallen")
					var gesorteerd := k.duplicate()
					gesorteerd.sort()
					gelijk(k, gesorteerd, wat + ": van klein naar groot")
					# `spreid` takes the slips per side: every wrong number is a named
					# one (never a ±10 neighbour fetched to fill a side)
					for g in k:
						if g != int(stap["goed"]):
							waar((stap["liever"] as Array).has(g), wat + ": %d is een genoemde slip %s" % [g, str(stap["liever"])])
					waar(Beurt.keur(stap, int(stap["goed"])), wat + ": keur het goede")

# ------------------------------------------------------------------ de zinnen

func test_elke_zin_past() -> void:
	for zin in Beurt.zinnen():
		gelijk(Ui.mist_tekens(str(zin)).size(), 0, "elk teken staat in de fontsubset: %s" % zin)
		waar(str(zin).unicode_at(0) > 0x2000, "pictogram eerst: %s" % zin)
		waar(str(zin).split(" ", false).size() <= 8 and str(zin).length() <= 40, "≤ 8 woorden, ≤ 40 tekens: %s" % zin)
	for regel in [Beurt.T_WEG, Beurt.T_PLAAT]:
		waar(Ui.keur_regel(SPEL, "%s %s" % [Beurt.KOEKJE, regel]), "kaart past: %s" % regel)
	waar(Ui.keur_taak(SPEL, "%s %s" % [Beurt.ICOON, Beurt.T_TAAK]), "takenbriefje past")
	for band in [3, 4, 5]:
		for n in [1, 8]:
			var b := Beurt.maak(n, band, 3)
			for stap in b["stappen"]:
				gelijk(Ui.mist_tekens(str(stap["som"])).size(), 0, "somregel: %s" % stap["som"])
				waar(str(stap["som"]).contains("__"), "het vakje in de som: %s" % stap["som"])
				waar(Ui.keur_regel(SPEL, Beurt.zin(stap)), "kaart: %s" % Beurt.zin(stap))
				for g in Beurt.keuzes(stap):
					gelijk(Ui.mist_tekens("%s %d" % [Beurt.KOEKJE, g]).size(), 0, "knop %d" % g)

## Review 2026-12-13 (the place on the strip): over N 1..8 × 60 days the right
## number stands on each of the four places in 15–35 % of the cards (`spreid`:
## the weg card never had it last, the plaat card never first); the strip never
## holds weg − 10, weg and weg + 10 together; a ten-pair does not always have the
## answer as the lower one; and where three share the answer's last digit the
## answer is not mostly the middle one.
func test_geen_plek_of_patroon_om_te_onthouden() -> void:
	for band in [4, 5]:
		for idx in (2 if band == 5 else 1):
			var plek := [0, 0, 0, 0]
			var totaal := 0
			var lager := 0
			var paren := 0
			var beide := 0
			var trio := 0
			var midden := 0
			var genoemd := 0
			for n in range(1, 9):
				for dag in range(1, 61):
					var b := Beurt.maak(n, band, dag)
					var stap: Dictionary = b["stappen"][idx]
					var k := Beurt.keuzes(stap)
					var goed := int(stap["goed"])
					plek[k.find(goed)] += 1
					totaal += 1
					for g in k:
						if g != goed and absi(g - goed) == 10:
							paren += 1
							if goed < g:
								lager += 1
					if k.has(goed - 10) and k.has(goed + 10):
						beide += 1
					var zelfde: Array = k.filter(func(v): return int(v) % 10 == goed % 10)
					if zelfde.size() >= 3:
						trio += 1
						if goed != zelfde.min() and goed != zelfde.max():
							midden += 1
					var echt: Array = Beurt.slips_min(int(b["totaal"]), int(b["over"])) if str(stap["id"]) == "weg" \
						else Beurt.slips_keer(int(b["rijen"]), int(b["breed"]))
					for g in k:
						if echt.has(g):
							genoemd += 1
							break
			var wat := "groep %d stap %d" % [band, idx]
			print("  snoeper %s: plek %s, tienparen %d (goed lager %d), ±10 samen %d, trio %d (midden %d), echte slip %d" % [
				wat, str(plek), paren, lager, beide, trio, midden, genoemd])
			for i in 4:
				var deel: float = 100.0 * int(plek[i]) / totaal
				waar(deel >= 15.0 and deel <= 35.0, "%s: plek %d heeft %.1f %% (%s)" % [wat, i + 1, deel, str(plek)])
			gelijk(beide, 0, wat + ": nooit goed − 10, goed en goed + 10 samen")
			if paren >= totaal * 0.05:
				waar(lager < paren and lager > 0, wat + ": niet altijd de lagere van een tienpaar (%d van %d)" % [lager, paren])
			waar(midden <= totaal * 0.05 or float(midden) / trio <= 0.55,
				"%s: drie met hetzelfde eindcijfer — het middelste is %d van %d keer goed" % [wat, midden, trio])
			waar(genoemd >= totaal * 0.6, "%s: een echte vergissing staat op de meeste stroken (%d van %d)" % [wat, genoemd, totaal])

# ================================================================== fase 2: het spel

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
			State.vloer = State.BAND_MIN
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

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

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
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

func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _view() -> SnoeperPlaat:
	return _knoop(VIEW) as SnoeperPlaat

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## Wait (at most `max_s`) until the turn stands on `stap` and its card is up.
func _tot(stap: String, max_s := 3.0) -> bool:
	var boom := Engine.get_main_loop() as SceneTree
	var t := 0.0
	while t < max_s:
		if str(_stand().get("stap", "")) == stap and (stap == "af" or not _strook().is_empty()):
			return true
		await boom.create_timer(0.05).timeout
		t += 0.05
	return false

func _goed_van(stap: String) -> int:
	for st in _beurt().get("stappen", []):
		if str(st["id"]) == stap:
			return int(st["goed"])
	return -1

func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

func test_de_definitie_in_de_keuken() -> void:
	var d: Dictionary = Games.definitie(SPEL)
	waar(not d.is_empty(), "het spel staat in het register")
	gelijk(str(d.get("kamer", "")), KAMER, "in de keuken")
	gelijk(str(d["hotspot"]["icoon"]), Beurt.ICOON, "het pictogram op de knop")
	gelijk(str(d["hotspot"]["label"]), Beurt.T_KNOP, "het woord op de knop")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	waar((d["unlock"] as Callable).call(1, 4), "open vanaf één gast")
	waar(not (d["unlock"] as Callable).call(0, 4), "dicht zonder gasten")
	gelijk(str(d["taak"]["tekst"]), Beurt.T_TAAK, "het takenbriefje")
	var m := Art.model(Spel.MODEL, {"koekjes": 12})
	waar(m is Array and (m as Array).size() > 0, "het model van de bakplaat")

## Review 2026-12-13: the tray on the kitchen table never tells a number of its
## own — during the whole turn it carries a heap (no countable grid of cookies),
## a big one before the lights go out, a smaller one with crumbs after.
func test_de_bakplaat_op_tafel_telt_niet_mee() -> void:
	for p in [Spel.HOOP_VOL, Spel.HOOP_OVER, Spel.HOOP_TERUG]:
		waar(not (p as Dictionary).has("koekjes"), "geen aantal koekjes in %s" % str(p))
		waar(SnoeperModellen.plaat(p).size() > SnoeperModellen.plaat({"koekjes": 0}).size(),
			"de hoop ligt erop: %s" % str(p))
	waar(SnoeperModellen.plaat(Spel.HOOP_VOL).size() > SnoeperModellen.plaat(Spel.HOOP_OVER).size(),
		"na het licht is de hoop kleiner")
	for band in [4, 5]:
		_op()
		_wereld(5 if band == 4 else 7, band, 2, band == 5)
		waar(Games.start(SPEL), "groep %d: het spel start" % band)
		var b := _beurt()
		var stappen: Array = ["plaat", "weg"] if band >= 5 else ["weg"]
		for stap in stappen:
			waar(await _tot(stap), "groep %d: %s" % [band, stap])
			var params: Dictionary = World.decor_plek(PLAAT, KAMER).get("params", {})
			waar(int(params.get("hoop", 0)) > 0 and not params.has("koekjes"),
				"groep %d %s: een hoop op tafel, geen telbaar aantal (%s)" % [band, stap, str(params)])
			_druk("Kn%d" % _goed_van(stap))
		await _wacht(Spel.TERUG_S + 0.2)
		var na: Dictionary = World.decor_plek(PLAAT, KAMER).get("params", {})
		gelijk(na, Spel.HOOP_TERUG, "groep %d: na het goede antwoord de volle hoop met kruimels" % band)
		waar(int(b["weg"]) > 0, "groep %d: er was iets weg" % band)
		_af()

## Review 2026-12-13: the nibbler belongs to the turn — chosen when it begins,
## kept in the save, the same after a reload, and never the animal of the turn
## while another guest has a bed.
func test_de_snoeper_hoort_bij_de_beurt() -> void:
	_op()
	_wereld(4, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	waar(await _tot("weg"), "de vraag")
	var dader := str(_stand().get("dader", ""))
	waar(not dader.is_empty(), "een snoeper gekozen")
	waar(dader != str(_stand().get("gast", "")), "niet het dier van de beurt zelf")
	Games.stop()
	State.s = JSON.parse_string(JSON.stringify(State.s))
	waar(Games.start(SPEL), "weer open")
	waar(await _tot("weg"), "dezelfde vraag")
	gelijk(str(_stand().get("dader", "")), dader, "na herladen dezelfde snoeper")
	_druk("Kn%d" % _goed_van("weg"))
	await _wacht(Spel.TERUG_S + 0.2)
	var wolk := Hits.spot(Spel.WOLK_ID)
	var naam := str(State.gast_van(dader).get("naam", ""))
	var zin := Proef._wat_er_staat(wolk.knoop as Control) if wolk != null and is_instance_valid(wolk.knoop) else ""
	waar(zin.contains(naam), "de wolk noemt %s (%s)" % [naam, zin])
	_af()

## A whole turn per band, with one miss: nothing moves on a miss, the star
## and the eaten cookies only after the right answer.
func test_een_beurt_per_band() -> void:
	for geval in [[2, 3], [4, 4], [7, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var wat := "groep %d" % band
		_op()
		_wereld(n, band, 2, n > 4)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		gelijk(World.kamer_nu(), KAMER, "%s: de camera staat in de keuken" % wat)
		waar(not World.decor_plek(PLAAT, KAMER).is_empty(), "%s: de bakplaat ligt op tafel" % wat)
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2, 0), "%s: de beurt komt uit n, band en dag" % wat)
		var gast := str(_stand().get("gast", ""))
		var dg = World.dier(gast)
		waar(dg != null and dg.kamer == KAMER, "%s: het dier van de beurt is in de keuken" % wat)
		if band >= 5:
			waar(await _tot("plaat"), "%s: eerst de plaat" % wat)
			var v := _view()
			waar(v != null and v.fase == "vol" and not v.bord, "%s: de volle plaat, nog geen bordje" % wat)
			if v != null:
				gelijk(v.zichtbaar(), int(b["totaal"]), "%s: elk koekje ligt op de plaat" % wat)
			gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b["stappen"][0]), "%s: de vraag" % wat)
			_druk(_foute_keuze(int(b["totaal"])))
			gelijk(str(_stand().get("stap", "")), "plaat", "%s: een misser, dezelfde vraag" % wat)
			waar(is_sip(gast), "%s: het dier is teleurgesteld" % wat)
			gelijk(int(State.s["sterren"]), sterren, "%s: een misser geeft niets" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
			_druk("Kn%d" % int(b["totaal"]))
		waar(await _tot("weg"), "%s: het licht was uit, nu de vraag wat weg is" % wat)
		var v2 := _view()
		waar(v2 != null and v2.fase == "over" and v2.bord, "%s: wat over is, met het bordje" % wat)
		if v2 != null:
			gelijk(v2.zichtbaar(), int(b["over"]), "%s: alleen wat over is ligt er" % wat)
		gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b["stappen"].back()), "%s: de vraag" % wat)
		var keuzes := _strook()
		var goed := int(b["weg"])
		var mis := _foute_keuze(goed)
		_druk(mis)
		gelijk(str(_stand().get("stap", "")), "weg", "%s: een misser, dezelfde vraag" % wat)
		waar(is_sip(gast), "%s: sip" % wat)
		waar(mis_wolk(KAART, gast), "%s: 🔄 Nog een keer" % wat)
		gelijk(int(State.s["sterren"]), sterren, "%s: geen ster na een misser" % wat)
		waar(not State.ster_gehad(SPEL), "%s: geen vinkje na een misser" % wat)
		waar(Hits.spot(TAG) == null, "%s: geen getal na een misser" % wat)
		if v2 != null:
			gelijk(v2.fase, "over", "%s: niets komt terug na een misser" % wat)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		gelijk(_strook(), keuzes, "%s: dezelfde vier getallen in dezelfde volgorde" % wat)
		var hoor := Snd.luister(func() -> void: _druk("Kn%d" % goed))
		waar(hoor.has("ja"), "%s: goed, hoorbaar" % wat)
		gelijk(str(_stand().get("stap", "")), "af", "%s: af" % wat)
		gelijk(_kaart_tekst("Kolom/Rij/Som"), str(b["stappen"].back()["som"]).replace("__", str(goed)),
			"%s: de hele som blijft op de kaart" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: één ster voor het meedoen" % wat)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "%s: één keer geteld voor het niveau" % wat)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "%s: niet de eerste keer goed" % wat)
		await _wacht(Spel.TERUG_S + 0.2)
		var v3 := _view()
		waar(v3 != null and v3.fase == "terug", "%s: nu pas komen de koekjes terug" % wat)
		var tag := Hits.spot(TAG)
		waar(tag != null, "%s: nu pas het getal" % wat)
		if tag != null:
			var staat := Proef._wat_er_staat(tag.knoop as Control)
			waar(staat.begins_with(str(goed)), "%s: %d weg (%s)" % [wat, goed, staat])
		await _wacht(0.22 * 4 + Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", "%s: het spel sluit zichzelf" % wat)
		waar(World.decor_plek(PLAAT, KAMER).is_empty(), "%s: de bakplaat is weer weg, de keuken leeg" % wat)
		_af()

## R1 with the real Rekenwacht: only answer taps, the rest plays by itself.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	# the band follows the hotel: groep 5 from seven guests (`State.band`)
	for geval in [[1, 3, true], [3, 3, false], [1, 4, false], [6, 4, true], [7, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_teller = {"reken": 0, "spel": 0}
		_op()
		_wereld(n, band, 2, n > 4)
		Reken.voor_test()
		for _i in Reken.BUDGET_MAX - 6:
			Reken.tik("spel", "test:va")
		var budget_voor := Reken.budget()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		var b := _beurt()
		if band >= 5:
			waar(await _tot("plaat"), "%s: de plaat" % wat)
			_tel("reken")
			_druk("Kn%d" % int(b["totaal"]))
		waar(await _tot("weg"), "%s: de vraag" % wat)
		if mis:
			_tel("reken")
			_druk(_foute_keuze(int(b["weg"])))
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk("Kn%d" % int(b["weg"]))
		gelijk(str(_stand().get("stap", "")), "af", "%s: af" % wat)
		await _wacht(Spel.TERUG_S + 0.22 * 4 + Spel.AF_S + 0.5)
		gelijk(Games.actief(), "", "%s: het spel sloot zichzelf, zonder tik" % wat)
		var rb := Reken.beurt()
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		print("[VA] snoeper %s: reken=%d spel=%d goed=%d" % [wat, r, s, int(rb["goed"])])
		waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(r, int(_teller["reken"]), "%s: Reken.beurt().reken = de teller" % wat)
		gelijk(s, int(_teller["spel"]), "%s: Reken.beurt().spel = de teller" % wat)
		gelijk(int(rb["goed"]), 2 if band >= 5 else 1, "%s: Reken.goed() per goed antwoord" % wat)
		waar(Reken.budget() > budget_voor, "%s: het budget steeg" % wat)
		_af()

## R2: a missed question comes back unchanged after ⬅ Terug, a reload (JSON),
## a new day, another band, a guest less and the animal on the game bar.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	for band in [4, 5]:
		_op()
		var gasten := _wereld(5 if band == 4 else 7, band, 2, band == 5)
		var sterren := int(State.s["sterren"])
		waar(Games.start(SPEL), "groep %d: het spel start" % band)
		var b := _beurt()
		var eerste := "plaat" if band >= 5 else "weg"
		waar(await _tot(eerste), "groep %d: de vraag" % band)
		var goed := _goed_van(eerste)
		var regel := _kaart_tekst("Kolom/Regel")
		var keuzes := _strook()
		var wie := str(_stand().get("gast", ""))
		var ander := ""
		for g in gasten:
			if str(g["id"]) != wie and not str(g.get("bed", "")).is_empty():
				ander = str(g["id"])
				break
		_druk(_foute_keuze(goed))
		gelijk(int(_stand().get("missers", 0)), 1, "groep %d: een misser" % band)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder",
				"het dier op de balk"]:
			Games.stop()
			var wat := "groep %d, %s" % [band, stap]
			match stap:
				"herladen":
					State.s = JSON.parse_string(JSON.stringify(State.s))
				"een nieuwe dag":
					State.s["dag"] = 3
					World.zet_dag(3)
					Hotel.morgen()
				"een andere band":
					State.s["kunnen"] = 4 if band == 5 else 5
				"een gast minder":
					(State.s["gasten"] as Array).pop_back()
					World.sync(State.s["gasten"])
				"het dier op de balk":
					State.s["speler"] = ander
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			waar(await _tot(eerste), "%s: de vraag staat nog open" % wat)
			gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % wat)
			gelijk(_beurt(), b, "%s: dezelfde plaat" % wat)
			gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % wat)
			gelijk(_strook(), keuzes, "%s: dezelfde vier getallen" % wat)
			gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % wat)
			waar(Hits.spot(TAG) == null, "%s: nog geen getal" % wat)
		gelijk(str(_stand().get("gast", "")), ander, "groep %d: het gekozen dier, dezelfde plaat" % band)
		_druk("Kn%d" % goed)
		if band >= 5:
			waar(await _tot("weg"), "groep 5: dan de tweede kaart")
			_druk("Kn%d" % int(b["weg"]))
		gelijk(str(_stand().get("stap", "")), "af", "groep %d: nu goed" % band)
		gelijk(int(State.s["sterren"]), sterren + 1, "groep %d: pas nu de ster" % band)
		Games.stop()
		State.s.erase("speler")
		_af()

## The keuken with the voerkar and this game on the four screens: every spot
## inside the frame, a real place, nothing over a thing or over each other;
## while playing the large tray covers neither the animal, the card nor the strip.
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
			_wereld(8 if band == 5 else 4, band, 2, true)
			Hotel.start()
			World.naar(KAMER)
			for _f in 6:
				await boom.process_frame
			var wat := "%s groep %d" % [str(maat), band]
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			var dbg := Hits.debug()
			var knop := ""
			for id in dbg.keys():
				var sp := Hits.spot(id)
				if sp != null and str(id) == "spel_" + SPEL:
					knop = str(id)
			waar(not knop.is_empty(), "%s: de knop 😋 Snoeper staat er" % wat)
			if not knop.is_empty():
				var r: Rect2 = dbg[knop]["rect"]
				waar(r.position.x >= -0.01 and r.position.y >= -0.01 and r.end.x <= kader.size.x + 0.01
					and r.end.y <= kader.size.y + 0.01, "%s: de knop binnen het kader (%s)" % [wat, str(r)])
				waar(not bool(dbg[knop]["krap"]), "%s: de knop vond een echte plek" % wat)
				for id in dbg.keys():
					if id == knop:
						continue
					var s2: Rect2 = r.intersection(dbg[id]["rect"])
					gelijk(maxf(0.0, s2.size.x) * maxf(0.0, s2.size.y), 0.0,
						"%s: de knop en %s overlappen niet" % [wat, id])
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			waar(await _tot("plaat" if band >= 5 else "weg"), "%s: de vraag" % wat)
			for _f in 6:
				await boom.process_frame
			dbg = Hits.debug()
			gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % wat)
			for id in [KAART, STROOK, VIEW]:
				waar(dbg.has(id), "%s: %s staat er" % [wat, id])
				if dbg.has(id):
					var r2: Rect2 = dbg[id]["rect"]
					waar(r2.position.x >= -0.01 and r2.position.y >= -0.01 and r2.end.x <= kader.size.x + 0.01
						and r2.end.y <= kader.size.y + 0.01, "%s: %s binnen het kader (%s)" % [wat, id, str(r2)])
					print("[probe] snoeper ", wat, " ", id, " rect=", r2, " krap=", dbg[id]["krap"])
			if dbg.has(VIEW):
				var g: Rect2 = dbg[VIEW]["rect"]
				var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
				if dier.size.x > 0.0:
					waar(not g.has_point(dier.get_center()), "%s: het dier staat niet achter de plaat" % wat)
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var snij := g.intersection(dbg[id]["rect"])
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: de plaat ligt niet over %s (%s, %s)" % [wat, id, str(g), str(dbg[id]["rect"])])
				var c := SnoeperPlaat.cellen(_beurt())
				var cel := minf(g.size.x / c.x, g.size.y / c.y)
				waar(cel >= 6.0, "%s: een koekje is te zien (%.1f)" % [wat, cel])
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

# ------------------------------------------- de staande telefoon (2026-12-21)

## An upright phone (`Ui.staand`): the camera stands so that the animal and the
## kitchen table are at the foot of the room part (`DICHTBIJ`), the tray has the
## whole width over him and the sign with T steps beside it when that gives
## bigger cookies.
func test_staand_de_plaat_boven_het_dier() -> void:
	alleen_spellen([SPEL])
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for geval in [[Vector2i(360, 660), 4, 4, 1], [Vector2i(360, 660), 8, 5, 2], [Vector2i(360, 780), 8, 5, 3]]:
		var maat: Vector2i = geval[0]
		var wat := "%s, %d gasten, groep %d, dag %d" % [str(maat), geval[1], geval[2], geval[3]]
		var vp := SubViewport.new()
		vp.size = maat
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		boom.root.add_child(vp)
		var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		shell.set_meta("geen_start", true)
		vp.add_child(shell)
		for _f in 4:
			await boom.process_frame
		_wereld(geval[1], geval[2], geval[3], true)
		Hotel.start()
		for _f in 4:
			await boom.process_frame
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		waar(await _tot("plaat" if int(geval[2]) >= 5 else "weg"), "%s: de vraag" % wat)
		for _f in 8:
			await boom.process_frame
		waar(Ui.staand(), "%s: een staande telefoon" % wat)
		var kamer := Ui.kamer_deel().size
		var gast := str(_stand().get("gast", ""))
		var dier := World.vlak_van_dier(gast)
		waar(dier.size.x > 0.0 and dier.position.x >= 0.0 and dier.end.x <= kamer.x
			and dier.end.y <= kamer.y + 2.0, "%s: het dier staat heel in het kamerdeel (%s)" % [wat, str(dier)])
		var dbg := Hits.debug()
		waar(dbg.has(VIEW), "%s: het grote bord staat er" % wat)
		if dbg.has(VIEW):
			var r: Rect2 = dbg[VIEW]["rect"]
			waar(r.position.x >= -0.01 and r.position.y >= -0.01 and r.end.x <= kamer.x + 0.01
				and r.end.y <= kamer.y + 0.01, "%s: het bord blijft boven het paneel (%s)" % [wat, str(r)])
			waar(not r.intersects(dier), "%s: het bord ligt niet over het dier (%s, %s)" % [wat, str(r), str(dier)])
			var c := SnoeperPlaat.cellen(_beurt(), _spel()._bord_naast())
			var cel := minf(r.size.x / c.x, r.size.y / c.y)
			print("[probe] snoeper staand ", wat, " cel=%.1f bord=%s dier=%s" % [cel, str(r), str(dier)])
			waar(cel >= 15.0, "%s: een koekje is te tellen (%.1f)" % [wat, cel])
		var plaatje: Rect2 = dbg.get(Ui.PLAAT + gast, {}).get("rect", Rect2())
		waar(not plaatje.has_point(dier.get_center()), "%s: zijn naam staat niet over zijn snuit" % wat)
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
