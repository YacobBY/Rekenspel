extends Proef
## groepsfoto — De groepsfoto op het dakterras (golf3), headless.
##
## Fase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days — the division is right, exactly one answer on every
## strip is right, the slips are real slips, every sentence fits the card.

const SPEL := "groepsfoto"
const KAMER := "dakterras"
const KAART := "gf_som"
const STROOK := "gf_som_keuzes"
const KAART2 := "gf_rest"
const STROOK2 := "gf_rest_keuzes"
const BEELD := "gf_beeld"
const CAMERA := "gf_camera"
const RUST := "rust_gf_camera"
const Beurt := preload("res://games/groepsfoto/beurt.gd")
const Spel := preload("res://games/groepsfoto/spel.gd")
const DAGEN := 60
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

func _zin_ok(zin: String) -> bool:
	var woorden := zin.strip_edges().split(" ", false)
	return woorden.size() <= 8 and zin.length() <= 40

## The strip of four the card will hold for a `goed: n` question, built as the
## screen builds it (`spel.gd::_toon` → `Ui._getal_keuzes` → `Afleiders.vier`
## with `spreid`, the turn's own seed; card 2 of `rest` one more).
func _vier_van(goed: int, liever: Array, laag := 1, zaad := 17) -> Array[int]:
	return Afleiders.vier(goed, zaad, {"min": laag, "max": 99, "liever": liever, "spreid": true})

func _strook_van(b: Dictionary, tweede := false) -> Array[int]:
	var zaad := Beurt.kaart_zaad(int(b["dag"]), int(b["nr"]), int(b["n"])) + (1 if tweede else 0)
	if tweede:
		return _vier_van(int(b["goed2"]), b["liever2"], 0, zaad)
	return _vier_van(int(b["goed"]), b["liever"], int(b["min"]), zaad)

# ------------------------------------------------------------- het rekenen

## Concrete numbers per band: the turns a child really meets.
func test_concrete_sommen_per_band() -> void:
	# groep 4 (eind groep 4): rows of q with a rest; turn 0 how many FULL rows,
	# turn 1 how many beside the photo
	var a := Beurt.maak(5, 4, 0, 0)
	gelijk(a["soort"], "volle", "groep 4, beurt 0: hoeveel volle rijen")
	gelijk(int(a["T"]), int(a["rijen"]) * int(a["per"]) + int(a["rest"]), "groep 4: T = rijen × per + rest")
	waar(int(a["rest"]) >= 1 and int(a["rest"]) < int(a["per"]), "groep 4: een echte rest, kleiner dan een rij")
	gelijk(a["som"], "%d : %d = __ rest …" % [int(a["T"]), int(a["per"])], "groep 4: de som met het echte deelteken")
	gelijk(int(a["goed"]), int(a["rijen"]), "groep 4: het antwoord is het aantal volle rijen")
	gelijk(a["regel"], Beurt.T_VOLLE % int(a["per"]), "groep 4: rijen van q")
	var b := Beurt.maak(5, 4, 1, 1)
	gelijk(b["soort"], "over", "groep 4, beurt 1: hoeveel naast de foto")
	gelijk(int(b["goed"]), int(b["rest"]), "groep 4: het antwoord is de rest")
	gelijk(b["som"], "%d : %d = … rest __" % [int(b["T"]), int(b["per"])], "groep 4: de rest in het gat")
	gelijk(int(b["min"]), 0, "groep 4: 0 mag op de strook (gaat precies op)")
	# groep 5: turn 0 `rest`, turn 1 `niet`
	var c := Beurt.maak(6, 5, 0, 0)
	gelijk(c["soort"], "rest", "groep 5, beurt 0: delen met rest")
	gelijk(int(c["T"]), int(c["rijen"]) * int(c["per"]) + int(c["rest"]), "groep 5: T = rijen × per + rest")
	waar(int(c["rest"]) >= 1 and int(c["rest"]) < int(c["rijen"]), "groep 5: de rest is kleiner dan een rij")
	gelijk(c["som"], "%d : %d = __ rest …" % [int(c["T"]), int(c["rijen"])], "groep 5: kaart 1")
	gelijk(c["som2"], "%d : %d = %d rest __" % [int(c["T"]), int(c["rijen"]), int(c["per"])], "groep 5: kaart 2")
	var d := Beurt.maak(6, 5, 1, 1)
	gelijk(d["soort"], "niet", "groep 5, dag 1: welke rijen passen niet")
	gelijk((d["keuzes"] as Array).size(), 4, "groep 5: vier delingen op de strook")
	waar(int(d["T"]) % int(d["goed"]) != 0, "groep 5: het goede antwoord gaat niet op")
	# groep 3 (the floor, only through `groep3()`): halving to 20
	groep3()
	var e := Beurt.maak(3, 3, 0)
	gelijk(e["soort"], "half", "groep 3: halveren")
	gelijk(int(e["rijen"]), 2, "groep 3: twee rijen")
	waar(int(e["T"]) <= 20 and int(e["T"]) % 2 == 0, "groep 3: een even aantal tot 20")
	gelijk(int(e["goed"]) * 2, int(e["T"]), "groep 3: de helft")

## The worked examples of the spec, through the public helpers.
func test_de_voorbeelden_van_de_spec() -> void:
	gelijk(Beurt.opstelling(56, 7), {"rijen": 7, "per": 8, "rest": 0}, "56 : 7 = 8")
	gelijk(Beurt.opstelling(50, 6), {"rijen": 6, "per": 8, "rest": 2}, "50 : 6 = 8 rest 2")
	gelijk(Beurt.wachtrij(56), {"tientallen": 5, "los": 6}, "56 wachten als 5 tientallen en 6 los")
	gelijk(Beurt.delers(36, 3), [3, 4, 6, 9], "36 in 3, 4, 6 of 9 even lange rijen")
	gelijk(Beurt.niet_delers(36), [5, 7, 8, 10], "36 niet in 5, 7, 8 of 10")
	var b := {"T": 36, "soort": "niet"}
	gelijk(Beurt.knop_tekst(b, 5), "36 : 5", "een knop is de deling zelf")
	waar(Beurt.rijk().has(36) and Beurt.rijk().has(60) and not Beurt.rijk().has(49),
		"36 en 60 hebben genoeg delers, 49 niet")

## Every band, N 1..8, sixty days and two turn numbers: the sum is right and
## inside the band.
func test_elke_groep_elke_dag_een_kloppende_som() -> void:
	var gezien := {}
	var tafels_d := {}
	var tafels_q := {}
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in DAGEN:
				for nr in 2:
					_kloppend(Beurt.maak(n, band, dag, nr), band, n, dag, gezien, tafels_d, tafels_q)
	for s in ["half", "volle", "over", "rest", "niet"]:
		waar(gezien.has(s), "soort %s komt voor" % s)
	for k in [3, 4, 5, 6, 7, 8, 9, 10]:
		waar(tafels_d.has(k), "groep 4: %d volle rijen komen voor" % k)
	for k in [3, 4, 5, 6, 7, 8, 9, 10]:
		waar(tafels_q.has(k), "groep 4: rijen van %d komen voor" % k)

func _kloppend(b: Dictionary, band: int, n: int, dag: int, gezien: Dictionary,
		tafels_d: Dictionary, tafels_q: Dictionary) -> void:
	var wat := "groep %d, N %d, dag %d (%s)" % [band, n, dag, b["soort"]]
	gezien[b["soort"]] = true
	var t := int(b["T"])
	var d := int(b["rijen"])
	var q := int(b["per"])
	var r := int(b["rest"])
	gelijk(t, d * q + r, wat + ": T = rijen × per + rest")
	waar(t >= n, wat + ": minstens zoveel dieren als gasten (%d)" % t)
	waar(t <= (20 if band == 3 else 100), wat + ": T binnen de groep (%d)" % t)
	waar(d >= 2 and d <= 10 and q >= 2 and q <= 10, wat + ": deeltafels tot 10 × 10")
	match str(b["soort"]):
		"half":
			gelijk(d, 2, wat + ": twee rijen")
			gelijk(r, 0, wat + ": geen rest")
			gelijk(int(b["goed"]), q, wat)
		"volle", "over":
			waar(r >= 1 and r < q, wat + ": een echte rest, kleiner dan een rij")
			waar(d * q >= Beurt.T_MIN_4, wat + ": minstens %d in de rijen" % Beurt.T_MIN_4)
			gelijk(int(b["goed"]), d if str(b["soort"]) == "volle" else r, wat)
			tafels_d[d] = true
			tafels_q[q] = true
		"rest":
			waar(r >= 1 and r < d, wat + ": een echte rest")
			gelijk(int(b["goed"]), q, wat)
			gelijk(int(b["goed2"]), r, wat + ": kaart 2 is de rest")
			waar(Beurt.keur2(b, r) and not Beurt.keur2(b, r + 1), wat + ": de rest keurt")
		"niet":
			gelijk(t % int(b["goed"]), r, wat + ": de rest van het foute aantal")
			waar(r > 0, wat + ": het goede antwoord gaat NIET op")
	waar(Beurt.keur(b, int(b["goed"])), wat + ": het goede antwoord keurt")
	waar(not Beurt.keur(b, int(b["goed"]) + 1), wat + ": één te veel keurt niet")

## Exactly one right answer on every strip; the slips are distinct, plausible
## and never the answer.
func test_precies_een_goed_antwoord_en_echte_afleiders() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in DAGEN:
				_een_goed(Beurt.maak(n, band, dag, posmod(dag + n, 2)), band, n, dag)

func _een_goed(b: Dictionary, band: int, n: int, dag: int) -> void:
	var wat := "groep %d, N %d, dag %d (%s)" % [band, n, dag, b["soort"]]
	var goed := int(b["goed"])
	if str(b["soort"]) == "niet":
		var k: Array = b["keuzes"]
		gelijk(k.size(), 4, wat + ": vier keuzes")
		var gaat_niet := 0
		var uniek := {}
		for x in k:
			uniek[int(x)] = true
			waar(int(x) >= 2 and int(x) <= 10, wat + ": %d rijen kan" % int(x))
			if int(b["T"]) % int(x) != 0:
				gaat_niet += 1
		gelijk(gaat_niet, 1, wat + ": precies één deling gaat niet op")
		gelijk(uniek.size(), 4, wat + ": vier verschillende")
		waar(k.has(goed), wat + ": het goede staat erbij")
		var klein := k.duplicate()
		klein.sort()
		gelijk(k, klein, wat + ": klein naar groot, als een getallenlijn")
		return
	var liever: Array = b["liever"]
	waar(liever.size() >= 1 and liever.size() <= 3, wat + ": één tot drie afleiders")
	for l in liever:
		waar(int(l) > 0 and int(l) != goed, wat + ": afleider %d deugt" % int(l))
		waar(absi(int(l) - goed) <= 10 or int(l) == int(b["T"]),
			wat + ": afleider %d ligt in de buurt" % int(l))
	var vier := _strook_van(b)
	gelijk(vier.size(), 4, wat + ": vier getallen")
	gelijk(vier.count(goed), 1, wat + ": precies één goed")
	if str(b["soort"]) == "rest":
		waar(not liever.has(int(b["rest"])), wat + ": de rest is geen afleider van kaart 1")
	if b.has("goed2"):
		var goed2 := int(b["goed2"])
		for l in b["liever2"]:
			waar(int(l) > 0 and int(l) != goed2, wat + ": afleider 2 %d deugt" % int(l))
		var vier2 := _strook_van(b, true)
		gelijk(vier2.count(goed2), 1, wat + ": kaart 2: precies één goed")
		waar((b["liever2"] as Array).has(int(b["rijen"]) - goed2) or int(b["rijen"]) - goed2 == goed2,
			wat + ": de aanvulling tot een rij is een keuze")

## A nap (the dutje): the same row count that does not fit, new wrong ones
## where the photo has them, still exactly one that does not fit.
func test_na_een_dutje_nieuwe_foute_keuzes() -> void:
	var nieuw := 0
	for n in range(1, 9):
		for dag in range(1, DAGEN, 2):
			var b := Beurt.maak(n, 5, dag, 1)
			var wat := "N %d, dag %d" % [n, dag]
			gelijk(Beurt.keuzes_na_dutje(b, 0), b["keuzes"], wat + ": zonder dutje dezelfde strook")
			for w in [1, 2]:
				var k := Beurt.keuzes_na_dutje(b, w)
				gelijk(k.size(), 4, wat + ": vier keuzes na dutje %d" % w)
				waar(k.has(int(b["goed"])), wat + ": dezelfde goede")
				var gaat_niet := 0
				for x in k:
					if int(b["T"]) % int(x) != 0:
						gaat_niet += 1
				gelijk(gaat_niet, 1, wat + ": nog steeds precies één die niet opgaat")
				gelijk(Beurt.keuzes_na_dutje(b, w), k, wat + ": vast per dutje")
				if k != b["keuzes"]:
					nieuw += 1
	waar(nieuw > 0, "na een dutje komen er nieuwe foute keuzes")

func test_dezelfde_dag_dezelfde_vraag() -> void:
	for band in [4, 5]:
		for dag in [0, 1, 7, 42]:
			for nr in [0, 1, 5]:
				gelijk(Beurt.maak(4, band, dag, nr), Beurt.maak(4, band, dag, nr),
					"groep %d dag %d beurt %d: dezelfde beurt" % [band, dag, nr])
	waar(Beurt.maak(4, 4, 0) != Beurt.maak(4, 4, 2), "een andere dag, een andere foto")
	waar(Beurt.maak(4, 4, 3, 0) != Beurt.maak(4, 4, 3, 2), "een tweede beurt op een dag, een andere foto")
	gelijk(Beurt.soort(4, 0), "volle", "groep 4 beurt 0")
	gelijk(Beurt.soort(4, 1), "over", "groep 4 beurt 1")
	gelijk(Beurt.soort(5, 0), "rest", "groep 5 beurt 0")
	gelijk(Beurt.soort(5, 1), "niet", "groep 5 beurt 1")
	# review 2026-12-11: one photo a day moves day AND number by one; the kind
	# may not stand still
	for band in [4, 5]:
		var soorten := {}
		for i in 4:
			soorten[str(Beurt.maak(4, band, 5 + i, i)["soort"])] = true
		gelijk(soorten.size(), 2, "groep %d: één foto per dag geeft beide soorten" % band)

## Theme 4 of the fix round (2026-12-13): the right answer may not be found by
## its place.  Over N 1..8 × 60 days × two turn numbers, built as the screen
## builds the strip (`spreid`), every place holds the answer in 10–45 % of the
## cards, per card kind; `niet` (own choices, small to large) the same.
func test_de_plek_van_het_antwoord_wisselt() -> void:
	var plekken := {}
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, DAGEN + 1):
				for nr in 2:
					var b := Beurt.maak(n, band, dag, nr)
					var soort := str(b["soort"])
					if soort == "niet":
						_tel_plek(plekken, soort, (b["keuzes"] as Array).find(int(b["goed"])))
						continue
					_tel_plek(plekken, soort, _strook_van(b).find(int(b["goed"])))
					if b.has("goed2"):
						_tel_plek(plekken, soort + " 2", _strook_van(b, true).find(int(b["goed2"])))
	for soort in ["volle", "over", "rest", "rest 2", "niet"]:
		waar(plekken.has(soort), "%s komt voor" % soort)
		if not plekken.has(soort):
			continue
		var p: Array = plekken[soort]
		print("[plek] groepsfoto %s: %s" % [soort, str(p)])
		var totaal := 0
		for x in p:
			totaal += int(x)
		for i in 4:
			var deel := float(p[i]) / float(maxi(1, totaal))
			waar(deel >= 0.10 and deel <= 0.45, "%s: plek %d heeft %.0f %% (%s)" % [soort, i + 1, deel * 100.0, str(p)])

func _tel_plek(plekken: Dictionary, soort: String, i: int) -> void:
	if not plekken.has(soort):
		plekken[soort] = [0, 0, 0, 0]
	waar(i >= 0, "%s: het antwoord staat op de strook" % soort)
	if i >= 0:
		plekken[soort][i] += 1

## A fuller hotel takes longer rows (the scale rule).
func test_meer_gasten_langere_rijen() -> void:
	waar(Beurt.q_min(8, 4) > Beurt.q_min(1, 4), "N 8 begint bij langere rijen dan N 1")
	var som1 := 0
	var som8 := 0
	for dag in DAGEN:
		som1 += int(Beurt.maak(1, 4, dag)["T"])
		som8 += int(Beurt.maak(8, 4, dag)["T"])
	waar(som8 > som1, "met 8 gasten gemiddeld grotere foto's (%d > %d)" % [som8, som1])

# ------------------------------------------------------------------ teksten

func test_elke_zin_past() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	var zinnen: Array = [Beurt.T_PER_RIJ % 10, Beurt.T_PER_RIJ % 2, Beurt.T_VOLLE % 10,
		Beurt.T_REST, Beurt.T_NIET]
	for zin in zinnen:
		var heel := Beurt.zin(zin)
		waar(Ui.keur_regel(SPEL, heel), "past met pictogram: %s" % heel)
		waar(_zin_ok(heel), "kort genoeg: %s" % heel)
		waar(heel.begins_with(Beurt.ICOON + " "), "pictogram eerst: %s" % heel)
	waar(Ui.keur_taak(SPEL, Beurt.T_TAAK), "het briefje: %s" % Beurt.T_TAAK)
	var alles: Array = zinnen + [Beurt.ICOON, Beurt.T_NAAM, Beurt.T_KNOP, Beurt.T_TAAK, Beurt.T_LEEG,
		"🛏", "0123456789 : = rest …"]
	for band in [3, 4, 5]:
		for dag in 4:
			var b := Beurt.maak(5, band, dag, dag)
			alles.append(Beurt.zin(str(b["regel"])))
			alles.append(str(b["som"]))
			if b.has("som2"):
				alles.append(Beurt.zin(str(b["regel2"])))
				alles.append(str(b["som2"]))
			for x in b["keuzes"]:
				alles.append(Beurt.knop_tekst(b, int(x)))
	for zin in alles:
		gelijk(Ui.mist_tekens(str(zin)).size(), 0, "elk teken staat in de fontsubset: %s" % zin)
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in DAGEN:
				var b := Beurt.maak(n, band, dag, dag)
				var z := Beurt.zin(str(b["regel"]))
				waar(_zin_ok(z), "groep %d N %d dag %d: %s" % [band, n, dag, z])
				waar(not str(b["regel"]).contains(Beurt.ICOON), "de kaart zet het pictogram er zelf voor")

# ------------------------------------------------------------------ harnas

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
		_band(band)
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

## The band the test asks for, whatever N is: groep 5 lifts the floor for
## this test only (the runner puts `State.vloer` back), groep 3 lowers it.
func _band(band: int) -> void:
	State.vloer = band if band != 4 else State.BAND_MIN
	State.s["kunnen"] = band - 1

func _knoop(id: String) -> Control:
	var sp := Hits.spot(id)
	return null if sp == null or not is_instance_valid(sp.knoop) else sp.knoop

func _druk(naam: String, strook := STROOK) -> bool:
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

func _strook(strook := STROOK) -> Array[String]:
	var uit: Array[String] = []
	var st := _knoop(strook)
	var rij := st.get_node_or_null("Rij") if st != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _kaart_tekst(deel: String, kaart := KAART) -> String:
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

func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _beeld() -> GroepsfotoBeeld:
	return _knoop(BEELD) as GroepsfotoBeeld

func _wacht(t: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(t).timeout

## The name of the right button on the open strip, and of a wrong one.
func _goed_knop(b: Dictionary, tweede := false) -> String:
	if str(b["soort"]) == "niet":
		return "Kd%d" % int(b["goed"])
	return "Kn%d" % int(b["goed2"] if tweede else b["goed"])

func _foute_knop(b: Dictionary, tweede := false) -> String:
	var goed := _goed_knop(b, tweede)
	for k in _strook(STROOK2 if tweede else STROOK):
		if k != goed:
			return k
	return ""

# -------------------------------------------------------------- aanmelding

func test_de_definitie_op_het_dakterras() -> void:
	var def := Games.definitie(SPEL)
	waar(not def.is_empty(), "de scan vindt het spel")
	gelijk(str(def.get("kamer", "")), KAMER, "op het dakterras")
	gelijk(str(def["hotspot"]["icoon"]), Beurt.ICOON, "📸 op de knop")
	gelijk(str(def["hotspot"]["label"]), Beurt.T_KNOP, "met een woord")
	gelijk(str(def["taak"]["tekst"]), Beurt.T_TAAK, "het briefje")
	waar(not bool(def.get("vrij", false)), "een rekenspel, nooit geweigerd")
	waar((def["unlock"] as Callable).call(1, 4), "vanaf één gast")
	waar(not (def["unlock"] as Callable).call(0, 4), "zonder gasten niet")
	if not Art.heeft_model(Spel.MODEL):
		Art.registreer_model(Spel.MODEL, Callable(preload("res://games/groepsfoto/modellen.gd"), "camera"))
	waar(Art.model(Spel.MODEL).size() > 50, "de camera is een voxelmodel")
	waar(Art.plaat(Spel.MODEL, 6) != null, "de camera bakt")

# ------------------------------------------------------------ een hele beurt

## A whole turn per kind through the real strip: one miss first — the animal
## sulks, nothing moves, the same four choices come back — then the right one.
func test_een_beurt_per_soort() -> void:
	for geval in [[4, 4, 2, 0, "volle"], [5, 4, 3, 1, "over"], [6, 5, 2, 0, "rest"], [8, 5, 3, 1, "niet"]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var dag: int = geval[2]
		var nr: int = geval[3]
		var wat := "groep %d %s" % [band, geval[4]]
		_op()
		_wereld(n, band, dag)
		State.spel_data(SPEL)["beurt_nr"] = nr
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), wat + ": het spel start")
		gelijk(World.kamer_nu(), KAMER, wat + ": op het dak")
		waar(not World.decor_plek(CAMERA, KAMER).is_empty(), wat + ": de camera staat er")
		waar(World.decor_plek(RUST, KAMER).is_empty(), wat + ": de rustende camera is weg")
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, dag, nr), wat + ": de beurt komt uit het zaad")
		gelijk(str(b["soort"]), geval[4], wat + ": de soort")
		var gast := str(_stand().get("gast", ""))
		var d = World.dier(gast)
		waar(d != null and d.kamer == KAMER, wat + ": de fotograaf is op het dak")
		gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(str(b["regel"])), wat + ": de vraag")
		var beeld := _beeld()
		waar(beeld != null, wat + ": het grote beeld")
		if beeld != null:
			gelijk(beeld.aantal_dieren(), int(b["T"]), wat + ": alle T dieren in beeld")
			gelijk(beeld.aantal_in_rijen(), 0, wat + ": nog niemand in de rijen")
			if GroepsfotoBeeld.een_bank(str(b["soort"])):
				gelijk(beeld.banken(), {"banken": 1, "plekken": int(b["per"])}, wat + ": één bank met q plekken")
			elif str(b["soort"]) != "niet":
				gelijk(beeld.banken(), {"banken": int(b["rijen"]), "plekken": 0}, wat + ": d lege banken")
		var keuzes := _strook()
		gelijk(keuzes.size(), 4, wat + ": vier keuzes (%s)" % str(keuzes))
		waar(keuzes.has(_goed_knop(b)), wat + ": het goede staat erbij")
		if str(b["soort"]) != "niet":
			var namen: Array[String] = []
			for g in _strook_van(b):
				namen.append("Kn%d" % g)
			gelijk(str(keuzes), str(namen), wat + ": de strook zoals de test hem bouwt (spreid)")
		var voor := beeld(SPEL)
		_druk(_foute_knop(b))
		gelijk(str(_stand().get("stap", "")), "vraag", wat + ": een misser, dezelfde vraag")
		gelijk(int(_stand().get("missers", 0)), 1, wat + ": geteld")
		waar(is_sip(gast), wat + ": het dier is teleurgesteld")
		waar(mis_wolk(KAART, gast), wat + ": 🔄 Nog een keer")
		gelijk(_kaart_tekst("Kolom/Hulp"), "", wat + ": geen hulpregel")
		gelijk(int(State.s["sterren"]), sterren, wat + ": een misser kost niets en geeft niets")
		if beeld != null:
			gelijk(beeld.aantal_in_rijen(), 0, wat + ": na een misser beweegt niemand")
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), wat)
		gelijk(str(_strook()), str(keuzes), wat + ": dezelfde vier keuzes")
		var hoor := Snd.luister(func() -> void: _druk(_goed_knop(b)))
		waar(hoor.has("ja"), wat + ": het klopt, hoorbaar")
		if str(b["soort"]) == "rest":
			gelijk(str(_stand().get("stap", "")), "rest", wat + ": nu de rest")
			gelijk(int(State.s["sterren"]), sterren, wat + ": nog geen ster")
			if beeld != null:
				gelijk(beeld.aantal_in_rijen(), 0, wat + ": nog niemand opgesteld")
			gelijk(_kaart_tekst("Kolom/Regel", KAART2), Beurt.zin(str(b["regel2"])), wat + ": kaart 2")
			gelijk(_strook(STROOK2).size(), 4, wat + ": vier getallen voor de rest")
			_druk(_foute_knop(b, true), STROOK2)
			gelijk(str(_stand().get("stap", "")), "rest", wat + ": misser op de rest")
			await _wacht(Ui.MIS_PAUZE + 0.25)
			_druk(_goed_knop(b, true), STROOK2)
		gelijk(str(_stand().get("stap", "")), "af", wat + ": goed")
		gelijk(int(State.s["sterren"]), sterren + 1, wat + ": één ster voor het meedoen")
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, wat + ": één keer geteld")
		gelijk(int((sig.back() as Dictionary)["g"]), 0, wat + ": niet de eerste keer goed")
		if beeld != null:
			waar(beeld.opgesteld(), wat + ": iedereen in de rijen")
			gelijk(beeld.aantal_in_rijen() + beeld.aantal_ernaast(), int(b["T"]), wat + ": niemand weg")
			gelijk(beeld.aantal_ernaast(), int(b["rest"]), wat + ": de rest naast de foto")
		gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), nr + 1, wat + ": de volgende beurt is een andere")
		await _wacht(Spel.AF_S + 0.3)
		gelijk(Games.actief(), "", wat + ": het spel sluit zichzelf")
		waar(not World.decor_plek(RUST, KAMER).is_empty(), wat + ": de camera rust weer")
		_af()

## Review 2026-12-11 (major): one photo a day — the normal pattern of the task
## card — gave the same kind for ever.  Four days, one finished photo each, per
## band: both kinds of the band come up.
func test_een_foto_per_dag_geeft_beide_soorten() -> void:
	alleen_spellen([SPEL])
	for band in [4, 5]:
		_op()
		_wereld(6, band, 2)
		var soorten := {}
		for dag in 4:
			waar(Games.start(SPEL), "groep %d, dag %d: het spel start" % [band, dag])
			var b := _beurt()
			soorten[str(b["soort"])] = true
			_druk(_goed_knop(b))
			if str(b["soort"]) == "rest":
				_druk(_goed_knop(b, true), STROOK2)
			gelijk(str(_stand().get("stap", "")), "af", "groep %d, dag %d: de foto is af" % [band, dag])
			Games.stop()
			Hotel.morgen()
		gelijk(soorten.size(), 2, "groep %d: beide soorten in vier dagen (%s)" % [band, str(soorten.keys())])
		_af()

## A reload in the middle of a question: the same photo, the same four.
func test_herladen_dezelfde_foto() -> void:
	_op()
	_wereld(4, 5, 3)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var keuzes := _strook()
	_druk(_foute_knop(b))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	var json := JSON.stringify(State.s)
	State.s = JSON.parse_string(json)
	waar(Games.start(SPEL), "na herladen")
	gelijk(_beurt(), b, "dezelfde foto")
	gelijk(str(_strook()), str(keuzes), "dezelfde vier")
	gelijk(int(_stand().get("missers", 0)), 1, "met de misser")
	_af()

# ------------------------------------------------------------ R1 en R2

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

const VA_BUDGET := 6

func _va_begin() -> int:
	Reken.voor_test()
	for _i in Reken.BUDGET_MAX - VA_BUDGET:
		Reken.tik("spel", "test:va")
	return Reken.budget()

## R1 with the real `Reken.beurt()`: per band, a small and a large N, with and
## without a miss.  The entry tap is not counted; everything else runs alone.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, 2, true, 0], [6, 3, 3, false, 1], [1, 4, 2, false, 0], [8, 4, 3, true, 1],
			[2, 5, 2, true, 0], [8, 5, 2, false, 0], [1, 5, 3, false, 1], [7, 5, 3, true, 1]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var dag: int = geval[2]
		var mis: bool = geval[3]
		var nr: int = geval[4]
		var wat := "groep %d, %d gasten, dag %d, beurt %d" % [band, n, dag, nr]
		_teller = {"reken": 0, "spel": 0}
		_op()
		if band == 3:
			groep3()
		_wereld(n, band, dag)
		State.spel_data(SPEL)["beurt_nr"] = nr
		var va_b := _va_begin()
		waar(Games.start(SPEL), wat + ": het spel start")
		var b := _beurt()
		if mis:
			_tel("reken")
			_druk(_foute_knop(b))
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk(_goed_knop(b))
		if str(b["soort"]) == "rest":
			_tel("reken")
			_druk(_goed_knop(b, true), STROOK2)
		gelijk(str(_stand().get("stap", "")), "af", wat + ": klaar")
		var rb := Reken.beurt()
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		print("[VA] groepsfoto %s: reken=%d spel=%d goed=%d" % [wat, r, s, int(rb["goed"])])
		waar(r >= s + 1, wat + ": R1 reken %d >= spel %d + 1" % [r, s])
		gelijk(r, int(_teller["reken"]), wat + ": Reken.beurt().reken = de teller")
		gelijk(s, int(_teller["spel"]), wat + ": Reken.beurt().spel = de teller")
		waar(int(rb["goed"]) >= 1, wat + ": Reken.goed() vuurde")
		waar(Reken.budget() > va_b, wat + ": het budget steeg")
		_af()

## R2: a missed question comes back unchanged after ⬅ Terug, a new day,
## another band, a guest less and the animal on the game bar.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	for geval in [[2, 0], [3, 1]]:
		var dag: int = geval[0]
		_op()
		var gasten := _wereld(5, 5, dag)
		State.spel_data(SPEL)["beurt_nr"] = geval[1]
		waar(Games.start(SPEL), "het spel start")
		var b := _beurt()
		var regel := _kaart_tekst("Kolom/Regel")
		var keuzes := _strook()
		var foto := str(_stand().get("gast", ""))
		var ander := ""
		for i in 4:
			if str(gasten[i]["id"]) != foto:
				ander = str(gasten[i]["id"])
				break
		_druk(_foute_knop(b))
		await _wacht(Ui.MIS_PAUZE + 0.25)
		for stap in ["terug", "een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
			Games.stop()
			match stap:
				"terug":
					pass
				"een nieuwe dag":
					State.s["dag"] = dag + 5
					World.zet_dag(dag + 5)
					Hotel.morgen()
				"een andere band":
					_band(4)
					gelijk(State.band(), 4, "nu groep 4")
				"een gast minder":
					(State.s["gasten"] as Array).pop_back()
					World.sync(State.s["gasten"])
				_:
					State.s["speler"] = ander
			waar(Games.start(SPEL), "%s: het spel start" % stap)
			gelijk(str(_stand().get("stap", "")), "vraag", "%s: de vraag staat nog open" % stap)
			gelijk(_beurt(), b, "%s: dezelfde foto" % stap)
			gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
			gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier keuzes" % stap)
			gelijk(int(State.s["sterren"]) >= 0, true, "%s" % stap)
		_druk(_goed_knop(b))
		if str(b["soort"]) == "rest":
			_druk(_goed_knop(b, true), STROOK2)
		gelijk(str(_stand().get("stap", "")), "af", "nu goed")
		Games.stop()
		State.s.erase("speler")
		waar(Games.start(SPEL), "na het goede antwoord")
		gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
		_af()

# ------------------------------------------------------------ vier schermen

func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		var vp := SubViewport.new()
		vp.size = maat
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		boom.root.add_child(vp)
		var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		shell.set_meta("geen_start", true)
		vp.add_child(shell)
		for _f in 4:
			await boom.process_frame
		_wereld(4, 4)
		Hotel.start()
		for _f in 4:
			await boom.process_frame
		waar(Games.start(SPEL), "%s: het spel start" % str(maat))
		for _f in 6:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		_keur(kader.size, str(maat))
		gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % str(maat))
		var dbg := Hits.debug()
		waar(dbg.has(BEELD), "%s: het beeld staat er" % str(maat))
		if dbg.has(BEELD):
			var r: Rect2 = dbg[BEELD]["rect"]
			waar(r.size.x >= Spel.BEELD_MIN - 0.5, "%s: het beeld is groot (%s)" % [str(maat), str(r)])
			var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
			if dier.size.x > 0.0:
				waar(not r.has_point(dier.get_center()), "%s: het dier staat niet achter het beeld" % str(maat))
			for id in [KAART, STROOK]:
				if dbg.has(id):
					var snij := r.intersection(dbg[id]["rect"])
					waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
						"%s: het beeld ligt niet over %s (%s, %s)" % [str(maat), id, str(r), str(dbg[id]["rect"])])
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
		waar(not bool(d["krap"]), "%s: %s vond een echte plek" % [wat, id])
		waar(r.position.x >= -0.01 and r.position.y >= -0.01
			and r.end.x <= kader.x + 0.01 and r.end.y <= kader.y + 0.01,
			"%s: %s staat binnen het kader (%s)" % [wat, id, str(r)])
		if spot.kind == "tag" or int(d["laag"]) == Hits.Laag.VAST:
			continue
		waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: %s is een tikdoel" % [wat, id])
	waar(eigen >= 2, "%s: het spel staat op het scherm (%d)" % [wat, eigen])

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

func test_staand_is_elke_knuffel_te_tellen() -> void:
	for maat in STAANDE:
		await _staand_op(maat)
		for band in [4, 5]:
			var wat := "%s groep %d" % [str(maat), band]
			waar(await _staand_beurt(5 if band == 4 else 7, band), "%s: het spel start" % wat)
			_keur_staand(BEELD, str(_stand().get("gast", "")), wat)
			var b := _beeld()
			if b != null:
				waar(b.smal, "%s: de smalle indeling" % wat)
				waar(b.knuffel_maat() >= 12.0, "%s: een knuffel is te zien (%.1f)" % [wat, b.knuffel_maat()])
				for op in [false, true]:
					b.set("_opgesteld", op)
					for m in b._wachtend() + b._in_rijen() + b._ernaast():
						var q: Vector2 = m
						waar(q.x >= 0.45 and q.x <= GroepsfotoBeeld.KOLOMMEN_SMAL - 0.45 and q.y <= GroepsfotoBeeld.RIJEN - 0.4,
							"%s: elk dier staat op het beeld (%s)" % [wat, str(q)])
					for m in b._wachtend():
						waar((m as Vector2).x + 0.46 <= GroepsfotoBeeld.FOTO_X_SMAL, "%s: wie wacht staat naast de foto" % wat)
		await _staand_af()
