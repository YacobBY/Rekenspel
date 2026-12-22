extends Proef
## ranja — De ranjakraan bij het zwembad, headless.
##
## Fase 1: de pure beurt (`beurt.gd`) voor elke groep, elk aantal gasten en
## zestig dagen: de voorbeelden uit de spec, het bereik, precies één goed
## antwoord op elke strook, klassieke slips als foute keuzes, en elke zin past.

const SPEL := "ranja"
const Beurt := preload("res://games/ranja/beurt.gd")

# ------------------------------------------------------------------ helpers

## The four numbers the answer strip of card `i` shows (built the way Ui
## builds a `goed: n` strip: `Afleiders.vier` with the card's own `liever`,
## `min`, `max`, seeded with the turn's own day).
func _strook_van(t: Dictionary, i: int, nr: int = 0) -> Array[int]:
	var k: Dictionary = t["kaarten"][i]
	# the seed exactly as spel.gd passes it (`zaad`), and `spreid` as it asks
	var zaad := (hash(KAART) % 100003) + int(t["dag"]) * 17 + nr * 7 + i
	return Afleiders.vier(int(k["goed"]), zaad,
		{"liever": k["liever"], "min": k["min"], "max": k["max"], "spreid": true})

## Bevinding 1 en 2 (blinde controle 2026-12-11): met drie vaste slips stond het
## goede antwoord altijd op dezelfde knop (kaart 1 de derde, kaart 2 in groep 5
## een van de twee kleinste).  Nu loot het zaad de plek: over N 1..8 × 60 dagen
## staat het goede antwoord per kaart en per groep op elk van de vier plekken in
## 10–45 % van de beurten (kaart 2 groep 5 heeft daarvoor minstens 3 kannen).
## Bevinding 3: groep 4 vraagt ALLE tafels ≤ 10 × 10; de kap op 6 bekers per
## gast liet 7 × 7 … 9 × 9 nooit voorkomen.
func test_groep_4_vraagt_de_moeilijke_tafels() -> void:
	var gezien := {}
	for n in range(1, 9):
		for dag in range(1, 121):
			var t := Beurt.maak(n, 4, dag)
			gezien["%d×%d" % [n, int(t["per"])]] = true
	for som in ["7×7", "7×8", "8×8", "6×9", "7×9", "8×9"]:
		waar(gezien.has(som), "groep 4 vraagt ook %s" % som)

func test_de_plek_van_het_goede_antwoord_wisselt() -> void:
	for band in [4, 5]:
		for i in 2:
			var plek := [0, 0, 0, 0]
			var totaal := 0
			for n in range(1, 9):
				for dag in range(1, 61):
					var t := Beurt.maak(n, band, dag)
					var strook := _strook_van(t, i)
					var p := strook.find(int(t["kaarten"][i]["goed"]))
					waar(p >= 0, "groep %d, N %d, dag %d, kaart %d: goed staat erop" % [band, n, dag, i + 1])
					if p >= 0:
						plek[p] += 1
					totaal += 1
			# card 2 asks 2 … 9 jugs and the strip never goes below 1, so an
			# answer of 2 or 3 cannot stand last: 10 … 45 % (BRIEF fix-ronde)
			var lo := 0.10
			var hi := 0.45
			for p in 4:
				var deel := float(plek[p]) / float(totaal)
				waar(deel >= lo and deel <= hi,
					"groep %d, kaart %d: plek %d in %d van %d beurten (%s)" % [band, i + 1, p + 1, plek[p], totaal, str(plek)])

# ------------------------------------------------------------------ de som

func test_de_voorbeelden_uit_het_ontwerp() -> void:
	# afronden naar boven: wat niet past, krijgt een kan erbij
	gelijk(Beurt.kannen_voor(24, 5), 5, "24 bekers, kan van 5: 5 kannen")
	gelijk(Beurt.kannen_voor(30, 5), 6, "30 bekers, kan van 5: precies 6 kannen")
	gelijk(Beurt.kannen_voor(1500, 1000), 2, "1500 ml: 2 kannen van een liter")
	gelijk(Beurt.kannen_voor(2000, 1000), 2, "2000 ml: precies 2 liter")
	# groep 4: 6 × 6 = 36 bekers, kannen van 5 → 8 kannen, de laatste niet vol
	# (tot 2026-12-11 6 × 4 = 24; sinds de tafels tot 9 gaan valt dag 1 anders)
	var t := Beurt.maak(6, 4, 1)
	gelijk(int(t["per"]), 6, "groep 4, N 6, dag 1: elk 6 bekers")
	gelijk(int(t["bekers"]), 36, "6 × 6 = 36 bekers")
	gelijk(int(t["kan"]), 5, "een kan vult 5 bekers")
	gelijk(int(t["kannen"]), 8, "36 bekers: 8 kannen")
	gelijk(bool(t["past"]), false, "de laatste kan is niet vol")
	gelijk(int(t["over"]), 4, "in de laatste kan is plek voor 4 bekers")
	gelijk(str(t["kaarten"][0]["som"]), "6 × 6 =", "regel 2 van kaart 1")
	gelijk(str(t["kaarten"][1]["som"]), "36 bekers, 1 kan = 5 bekers", "regel 2 van kaart 2")
	gelijk(Beurt.vulling(t), [5, 5, 5, 5, 5, 5, 5, 1], "zo gaan de bekers in de kannen")
	# groep 4: 6 × 6 = 36 → kannen van 4: precies 9 kannen
	# (tot 2026-12-13 6 × 5 = 30 met een kan van 5: dat was het aantal rijen)
	t = Beurt.maak(6, 4, 2)
	gelijk([int(t["bekers"]), int(t["kan"]), int(t["kannen"]), bool(t["past"])],
		[36, 4, 9, true], "groep 4, N 6, dag 2: 36 bekers, 9 volle kannen")
	gelijk(str(t["kaarten"][1]["som"]), "36 bekers, 1 kan = 4 bekers", "regel 2, de kan van 4")
	# groep 4 met de kan van 10: 6 × 7 = 42 → 5 kannen, de laatste 2 bekers
	t = Beurt.maak(6, 4, 4)
	gelijk([int(t["bekers"]), int(t["kan"]), int(t["kannen"])], [42, 10, 5],
		"groep 4, N 6, dag 4: 42 bekers, kan van 10, 5 kannen")
	# groep 5: 16 × 200 ml = 3200 ml → 4 kannen van een liter
	t = Beurt.maak(8, 5, 2)
	gelijk([int(t["bekers"]), int(t["beker_ml"]), int(t["ml"]), int(t["kannen"])],
		[16, 200, 3200, 4], "groep 5, N 8, dag 2: 16 × 200 ml = 3200 ml, 4 kannen")
	gelijk(str(t["kaarten"][0]["som"]), "16 × 200 ml =", "regel 2 in ml")
	gelijk(str(t["kaarten"][1]["som"]), "3200 ml, kannen van 1 liter", "regel 2 in liter")
	gelijk(int(t["over"]), 800, "de laatste kan houdt 800 ml over")
	# groep 5: 16 × 250 ml = 4000 ml = 4 liter
	t = Beurt.maak(8, 5, 1)
	gelijk([int(t["ml"]), int(t["kannen"]), bool(t["past"])], [4000, 4, true],
		"groep 5, N 8, dag 1: 4000 ml is precies 4 liter")
	# groep 3 (de vloer, alleen via groep3()): 4 + 4 = 8 bekers → 2 kannen
	groep3()
	t = Beurt.maak(4, 3, 1)
	gelijk([int(t["bekers"]), int(t["kan"]), int(t["kannen"])], [8, 5, 2],
		"groep 3, N 4: 4 + 4 = 8 bekers, 2 kannen van 5")
	gelijk(str(t["kaarten"][0]["som"]), "4 + 4 =", "groep 3 rekent met plus")

func test_dezelfde_argumenten_dezelfde_beurt() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in [1, 7, 33]:
				gelijk(Beurt.maak(n, band, dag), Beurt.maak(n, band, dag),
					"groep %d, N %d, dag %d: dezelfde beurt" % [band, n, dag])
	# a different day may change the turn (the jug, the cups per guest)
	var anders := false
	for dag in range(1, 20):
		if Beurt.maak(6, 4, dag) != Beurt.maak(6, 4, 1):
			anders = true
	waar(anders, "groep 4: niet elke dag dezelfde beurt")

## Review 2026-12-11: `maak(N, band, dag)` alone gave a child who plays twice on
## one day the SAME sum with the same strip — two remembered taps.  The turn
## number of the day (`beurt_nr`, raised after a finished turn) is in the seed.
func test_een_tweede_beurt_op_een_dag_is_een_andere_som() -> void:
	var anders := 0
	var totaal := 0
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 21):
				var a := Beurt.maak(n, band, dag, 0)
				var b := Beurt.maak(n, band, dag, 1)
				gelijk(Beurt.maak(n, band, dag, 1), b, "dezelfde beurt_nr, dezelfde beurt")
				gelijk(Beurt.maak(n, band, dag), a, "zonder beurt_nr: beurt 0")
				totaal += 1
				if str(a["kaarten"][0]["som"]) != str(b["kaarten"][0]["som"]) \
						or str(a["kaarten"][1]["som"]) != str(b["kaarten"][1]["som"]):
					anders += 1
	waar(anders * 4 >= totaal * 3, "de tweede beurt vraagt meestal iets anders (%d van %d)" % [anders, totaal])

## Review 2026-12-11: 18 jugs in one row ran from x −8.5 (behind the wall) to
## 76.5.  Now 2 … 9 jugs (groep 5: 3 … 8), and every jug stands on the lawn in
## front of the table; the marks of a jug are whole cups.
func test_de_kannen_staan_op_het_gras() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 121):
				for nr in 2:
					var t := Beurt.maak(n, band, dag, nr)
					var wat := "groep %d, N %d, dag %d, beurt %d" % [band, n, dag, nr]
					var j := int(t["kannen"])
					waar(j <= int(Beurt.KANNEN_MAX[band]), wat + ": hooguit %d kannen (%d)" % [int(Beurt.KANNEN_MAX[band]), j])
					for i in j:
						var x := Spel.kan_x(j, i)
						waar(x >= 10.0 and x <= 56.0, wat + ": kan %d op x %.1f" % [i, x])
					var streep := Spel.strepen(t)
					waar(streep >= 1 and streep <= 10, wat + ": %d streepjes" % streep)
					if band >= 5:
						for v in Beurt.vulling(t):
							gelijk(int(v) % int(t["beker_ml"]), 0, wat + ": hele bekers in een kan")

func test_het_bereik_voor_elke_n_en_dag() -> void:
	for band in [3, 4, 5]:
		var met_rest := 0
		var precies := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				var t := Beurt.maak(n, band, dag)
				var wat := "groep %d, N %d, dag %d" % [band, n, dag]
				var k := int(t["per"])
				var bekers := int(t["bekers"])
				var kan := int(t["kan"])
				gelijk(bekers, k * n, wat + ": T = k·N")
				var inhoud := bekers * (int(t["beker_ml"]) if band >= 5 else 1)
				gelijk(int(t["kannen"]), ceili(float(inhoud) / float(kan)), wat + ": naar boven afgerond")
				gelijk(bool(t["past"]), inhoud % kan == 0, wat + ": past")
				waar(int(t["over"]) >= 0 and int(t["over"]) < kan, wat + ": wat over is, is minder dan een kan")
				var som := 0
				for v in Beurt.vulling(t):
					som += int(v)
					waar(int(v) >= 1 and int(v) <= kan, wat + ": geen kan te vol")
				gelijk(som, inhoud, wat + ": de kannen samen = alles")
				gelijk(Beurt.vulling(t).size(), int(t["kannen"]), wat + ": zoveel kannen")
				if bool(t["past"]):
					precies += 1
				else:
					met_rest += 1
				match band:
					3:
						gelijk([k, kan], [2, 5], wat + ": twee bekers elk, kan van 5")
					4:
						waar(k >= 2 and k <= 9, wat + ": 2 … 9 bekers per gast (%d)" % k)
						waar([4, 5, 6, 8, 10].has(kan), wat + ": kan van 4, 5, 6, 8 of 10")
						waar(bekers <= 100, wat + ": hooguit 100 bekers")
						waar(bekers >= 9, wat + ": minstens 9 bekers")
						waar(int(t["kannen"]) >= 2 and int(t["kannen"]) <= 9, wat + ": 2 … 9 kannen")
						# the jug is not N (the answer would be k) and not k (the rows)
						waar(kan != n and kan != k, wat + ": kaart 2 is een echte deling (kan %d)" % kan)
					5:
						gelijk(kan, Beurt.LITER, wat + ": een kan van een liter")
						waar([200, 250, 500].has(int(t["beker_ml"])), wat + ": beker van 200, 250 of 500 ml")
						waar(bekers >= 6 and bekers <= 20, wat + ": 6 … 20 bekers")
						gelijk(int(t["ml"]) % 50, 0, wat + ": hele milliliters, geen komma")
						waar(int(t["kannen"]) >= 3 and int(t["kannen"]) <= 8, wat + ": 3 … 8 kannen")
		if band >= 4:
			waar(precies >= 60 and met_rest >= 60,
				"groep %d: allebei komt vaak voor (precies %d, met rest %d)" % [band, precies, met_rest])

func test_precies_een_goed_antwoord_op_elke_strook() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var t := Beurt.maak(n, band, dag)
				for i in 2:
					var k: Dictionary = t["kaarten"][i]
					var wat := "groep %d, N %d, dag %d, kaart %d" % [band, n, dag, i + 1]
					var liever: Array = k["liever"]
					gelijk(liever.size(), 3, wat + ": drie foute keuzes")
					var strook := _strook_van(t, i)
					gelijk(strook.size(), 4, wat + ": vier keuzes")
					var goed := 0
					var gezien := {}
					for v in strook:
						if v == int(k["goed"]):
							goed += 1
						waar(not gezien.has(v), wat + ": %d staat er één keer" % v)
						gezien[v] = true
						waar(v >= 1, wat + ": geen 0 of minder")
					gelijk(goed, 1, wat + ": precies één goed antwoord")
					# `spreid`: the slips go first on their side; the place of the
					# right answer is drawn, so not every slip need be shown
					waar(Beurt.keur(t, i, int(k["goed"])), wat + ": keur")
					waar(not Beurt.keur(t, i, int(liever[0])), wat + ": een slip is fout")

func test_de_foute_keuzes_zijn_klassieke_slips() -> void:
	for band in [4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var t := Beurt.maak(n, band, dag)
				var wat := "groep %d, N %d, dag %d" % [band, n, dag]
				var kannen: Array = t["kaarten"][1]["liever"]
				var j := int(t["kannen"])
				if not bool(t["past"]) and j > 1:
					waar(kannen.has(j - 1), wat + ": de rest vergeten (%d) is een keuze" % (j - 1))
				waar(kannen.has(j + 1) or kannen.has(j - 1), wat + ": een buur is een keuze")
				var samen: Array = t["kaarten"][0]["liever"]
				if band == 4:
					var k := int(t["per"])
					var bekers := int(t["bekers"])
					waar(samen.has(bekers - k) or bekers - k < 1, wat + ": een rij te weinig")
					waar(samen.has(bekers + k), wat + ": een rij te veel")
				else:
					var c := int(t["beker_ml"])
					var ml := int(t["ml"])
					waar(samen.has(ml - c) and samen.has(ml + c), wat + ": een beker te weinig of te veel")
					@warning_ignore("integer_division")
					var honderd := ml / 100
					if honderd != j and honderd <= 99:
						waar(kannen.has(honderd), wat + ": 1 liter = 100 ml is een keuze (%d)" % honderd)

func test_elke_zin_past() -> void:
	for zin in [Beurt.T_BEKERS, Beurt.T_ML, Beurt.T_KANNEN]:
		var vol := "%s %s" % [Beurt.ICOON, zin]
		waar(Ui.keur_regel(SPEL, vol), "past (≤ 8 woorden, ≤ 40 tekens): %s" % vol)
		gelijk(Ui.mist_tekens(vol).size(), 0, "elk teken staat in de fonts: %s" % vol)
	for zin in ["%s %s" % [Beurt.ICOON, Beurt.T_KNOP], "%s %s" % [Beurt.ICOON, Beurt.T_TAAK],
			"%s %s" % [Beurt.ICOON_AF, Beurt.T_AF], Beurt.T_LEEG, Beurt.T_STROOK]:
		waar(zin.split(" ", false).size() <= 8 and zin.length() <= 40, "kort genoeg: %s" % zin)
		gelijk(Ui.mist_tekens(zin).size(), 0, "elk teken staat in de fonts: %s" % zin)
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in range(1, 61):
				var t := Beurt.maak(n, band, dag)
				for k in t["kaarten"]:
					var regel := Beurt.zin(k)
					waar(Ui.keur_regel(SPEL, regel), "regel past: %s" % regel)
					gelijk(Ui.mist_tekens(str(k["som"])).size(), 0, "som in de fonts: %s" % k["som"])
					waar(str(k["som"]).length() <= 30, "som kort genoeg: %s" % k["som"])
					for v in k["liever"]:
						gelijk(Ui.mist_tekens("%s %d" % [Beurt.ICOON, int(v)]).size(), 0, "getal in de fonts")

# ================================================================ fase 2: het spel

const KAMER := "zwembad"
const KAART := "ranja_som"
const STROOK := "ranja_som_keuzes"
const TAFEL := "ranja_tafel"
const RUST := "rust_ranja_tafel"
const Spel := preload("res://games/ranja/spel.gd")
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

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

func _knoop(id: String) -> Control:
	var s := Hits.spot(id)
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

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

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(KAART)
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _beurt() -> Dictionary:
	var spel: Node = Games._knoop if Games.actief() == SPEL else null
	return spel.beurt() if spel != null else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _goed(i: int) -> int:
	return int((_beurt()["kaarten"] as Array)[i]["goed"])

func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func _kannen() -> int:
	var n := 0
	for i in 20:
		if not World.decor_plek(Spel.KAN % i, KAMER).is_empty():
			n += 1
	return n

const SLUIT_S := Spel.DRINK_S * Spel.SLOKKEN + Spel.AF_S + 0.5

func test_de_definitie_bij_het_zwembad() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt de ranjakraan")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De ranjakraan", "de naam")
	gelijk(str(d.get("kamer", "")), KAMER, "het spel staat bij het zwembad")
	gelijk(d.get("stub", true), false, "geen stub")
	waar(not bool(d.get("vrij", false)), "een rekenspel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), RUST, "de knop hangt aan de tafel")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "pictogram")
	gelijk(str(hs.get("label", "")), Beurt.T_KNOP, "pictogram én woord")
	waar(Art.heeft_model(Spel.M_TAFEL) and Art.heeft_model(Spel.M_KAN), "Art kent de modellen")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	waar(Ui.keur_taak(SPEL, str(taak.get("tekst", ""))), "het briefje heeft ≤ 6 woorden")
	var unlock: Callable = d["unlock"]
	waar(not unlock.call(0, 4), "zonder gasten niet")
	waar(unlock.call(1, 4), "vanaf de eerste gast")
	# the models bake at every size the game draws
	for n in [1, 8]:
		for k in [2, 9]:
			waar(RanjaModellen.tafel({"rijen": n, "per": k, "vol": true}).size() > 50, "tafel %d × %d" % [n, k])
	for s in [4, 5, 6, 8]:
		waar(RanjaModellen.kan({"streep": s, "vul": s - 1}).size() > 20, "kan van %d" % s)

## A whole turn per band, with a miss on each card: the animal sulks, the same
## strip, nothing poured, no star; then right twice and the jugs stand there.
func test_een_beurt_per_band() -> void:
	for geval in [[2, 3], [6, 4], [8, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var wat := "groep %d" % band
		_op()
		_wereld(n, band)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		gelijk(World.kamer_nu(), KAMER, "%s: de camera bij het zwembad" % wat)
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2), "%s: de beurt van vandaag" % wat)
		var params: Dictionary = World.decor_plek(TAFEL, KAMER).get("params", {})
		gelijk([int(params.get("rijen", 0)), int(params.get("per", 0))], [n, int(b["per"])],
			"%s: één rij bekers per gast op de tafel" % wat)
		# the measure of card 2 stands in the world from the start: one empty jug
		var maat: Dictionary = World.decor_plek(Spel.MAAT, KAMER)
		waar(not maat.is_empty(), "%s: een lege kan naast de tafel" % wat)
		var mp: Dictionary = maat.get("params", {})
		gelijk([int(mp.get("streep", 0)), int(mp.get("vul", -1))], [Spel.strepen(b), 0],
			"%s: de kan toont haar maat en is leeg" % wat)
		var gast := str(_stand().get("gast", ""))
		for i in 2:
			var stap := "samen" if i == 0 else "kannen"
			gelijk(str(_stand().get("stap", "")), stap, "%s: kaart %d" % [wat, i + 1])
			gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b["kaarten"][i]), "%s: de vraag %d" % [wat, i + 1])
			var keuzes := _strook()
			gelijk(keuzes.size(), 4, "%s: vier getallen" % wat)
			waar(keuzes.has("Kn%d" % _goed(i)), "%s: het goede staat erop" % wat)
			var voor := beeld(SPEL)
			_druk(_foute_keuze(_goed(i)))
			gelijk(str(_stand().get("stap", "")), stap, "%s: een misser, dezelfde vraag" % wat)
			waar(is_sip(gast), "%s: het dier is teleurgesteld" % wat)
			waar(mis_wolk(KAART, gast), "%s: 🔄 Nog een keer" % wat)
			gelijk(int(State.s["sterren"]), sterren, "%s: een misser geeft niets" % wat)
			gelijk(_kannen(), 0, "%s: er is niets geschonken" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
			niets_erbij(voor, beeld(SPEL), wat)
			gelijk(_strook(), keuzes, "%s: dezelfde vier getallen" % wat)
			var hoor := Snd.luister(func() -> void: _druk("Kn%d" % _goed(i)))
			waar(hoor.has("ja"), "%s: goed, hoorbaar" % wat)
			if i == 0:
				gelijk(int(State.s["sterren"]), sterren, "%s: na kaart 1 nog geen ster" % wat)
				gelijk(_kannen(), 0, "%s: na kaart 1 nog niets geschonken" % wat)
				await _wacht(0.8)
		gelijk(str(_stand().get("stap", "")), "af", "%s: klaar" % wat)
		gelijk(int(_stand().get("missers", 0)), 2, "%s: twee missers geteld" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: één ster voor het meedoen" % wat)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "%s: één keer geteld" % wat)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "%s: niet meteen goed" % wat)
		await _wacht(0.1)
		gelijk(_kannen(), int(b["kannen"]), "%s: zoveel kannen staan er" % wat)
		await _wacht(SLUIT_S)
		gelijk(Games.actief(), "", "%s: het spel sluit zichzelf" % wat)
		_af()

## Review 2026-12-11: a second turn on the same day asked the same sum.  Now the
## finished turn raises `beurt_nr` and the next turn is built from it.
func test_een_tweede_beurt_op_dezelfde_dag() -> void:
	alleen_spellen([SPEL])
	# a day on which turn 0 and turn 1 differ (most do: the pure test above)
	var dag := 2
	while str(Beurt.maak(6, 4, dag, 0)["kaarten"]) == str(Beurt.maak(6, 4, dag, 1)["kaarten"]):
		dag += 1
	_op()
	_wereld(6, 4, dag)
	waar(Games.start(SPEL), "het spel start")
	var b1 := _beurt()
	gelijk(b1, Beurt.maak(6, 4, dag, 0), "de eerste beurt van de dag")
	_druk("Kn%d" % _goed(0))
	await _wacht(0.8)
	_druk("Kn%d" % _goed(1))
	gelijk(str(_stand().get("stap", "")), "af", "de eerste beurt is af")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "de beurt telt")
	await _wacht(SLUIT_S)
	gelijk(Games.actief(), "", "het spel is dicht")
	waar(Games.start(SPEL), "nog een keer, dezelfde dag")
	var b2 := _beurt()
	gelijk(int(_stand().get("nr", -1)), 1, "de tweede beurt van de dag")
	gelijk(b2, Beurt.maak(6, 4, dag, 1), "de beurt komt uit beurt 1")
	waar(str(b2["kaarten"]) != str(b1["kaarten"]), "een andere som dan de eerste")
	_af()

## R2: a question answered wrong comes back UNCHANGED after ⬅ Terug, a reload,
## a new day, another band, a guest less; nothing is won before the right one.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(6, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	_druk("Kn%d" % _goed(0))
	await _wacht(0.8)
	gelijk(str(_stand().get("stap", "")), "kannen", "kaart 2")
	var regel := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	_druk(_foute_keuze(_goed(1)))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder"]:
		Games.stop()
		match stap:
			"herladen":
				State.s = JSON.parse_string(JSON.stringify(State.s))
			"een nieuwe dag":
				State.s["dag"] = 3
				World.zet_dag(3)
				Hotel.morgen()
			"een andere band":
				groep3()
				State.s["kunnen"] = 2
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
		Games.stop()
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "kannen", "%s: de vraag staat nog open" % stap)
		gelijk(_beurt(), b, "%s: dezelfde beurt" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(_strook(), keuzes, "%s: dezelfde vier getallen" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
		gelijk(_kannen(), 0, "%s: niets geschonken" % stap)
	_druk("Kn%d" % int(b["kannen"]))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	_af()

## R1 with the real Rekenwacht: two maths taps (plus misses), no other.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 4, false], [4, 4, true], [6, 4, false], [7, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var wat := "groep %d, %d gasten" % [band, n]
		_op()
		_wereld(n, band, 2)
		Reken.voor_test()
		for _i in Reken.BUDGET_MAX - 6:
			Reken.tik("spel", "test:va")
		var budget_voor := Reken.budget()
		var reken := 0
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		for i in 2:
			if mis:
				reken += 1
				_druk(_foute_keuze(_goed(i)))
				await _wacht(Ui.MIS_PAUZE + 0.25)
			reken += 1
			_druk("Kn%d" % _goed(i))
			if i == 0:
				await _wacht(0.8)
		gelijk(str(_stand().get("stap", "")), "af", "%s: klaar" % wat)
		await _wacht(SLUIT_S)
		gelijk(Games.actief(), "", "%s: dicht zonder tik" % wat)
		var rb := Reken.beurt()
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		waar(r >= s + 1, "%s: Reken.beurt() reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(r, reken, "%s: reken = de teller" % wat)
		gelijk(s, 0, "%s: geen spel-tik" % wat)
		gelijk(int(rb["goed"]), 2, "%s: twee keer goed terugbetaald" % wat)
		waar(Reken.budget() > budget_voor, "%s: het budget steeg" % wat)
		_af()

func test_op_vier_schermen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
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
			_wereld(8 if band == 5 else 4, band, 2)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			var wat := "%s groep %d" % [str(maat), band]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 6:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, wat)
			gelijk(_strook().size(), 4, "%s: vier getallen op de strook" % wat)
			Games.stop()
			Ui.naamplaten_leeg()
			Hits.wis_alles()
			vp.queue_free()
			await boom.process_frame
			Ui.registreer_lagen(null, null, null)
	Rooms.herstel()
	Ui.zet_rust_modus(rust_voor)
	if "_scherm" in Ui:
		Ui.vergeet_scherm()
	State.s = bewaard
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
		for id2 in dbg.keys():
			if id2 == id:
				continue
			var s2: Rect2 = (dbg[id2]["rect"] as Rect2).intersection(r)
			gelijk(maxf(0.0, s2.size.x) * maxf(0.0, s2.size.y), 0.0, "%s: %s en %s overlappen" % [wat, id, id2])
	waar(eigen >= 2, "%s: het spel staat op het scherm (%d)" % [wat, eigen])

## The real shell on the S23 in a Chrome tab: a screen of 360 × 660, so a frame
## of 360 × 536 with a room of 318 (the camera needs the shell's own viewport).
var _telefoon: SubViewport = null

func _telefoon_op() -> void:
	_op()
	var boom := Engine.get_main_loop() as SceneTree
	_telefoon = SubViewport.new()
	_telefoon.size = Vector2i(360, 660)
	_telefoon.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(_telefoon)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	_telefoon.add_child(shell)
	for _f in 4:
		await boom.process_frame

func _telefoon_af() -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	_telefoon.queue_free()
	await (Engine.get_main_loop() as SceneTree).process_frame
	await _af()
	Ui.vergeet_scherm()

## An upright phone (2026-12-22, a frame of 360 × 536): the cups were three units
## there.  Now table, cups and jug are drawn twice as large on the open lawn: a
## cup is at least ten units, every cup, jug and the animal are in the picture,
## and he stands on no cup — for every table the game can ask.
func test_staand_elke_beker_is_te_tellen() -> void:
	await _telefoon_op()
	for n in range(1, 9):
		for band in [4, 5]:
			for dag in range(1, 13):
				var b := Beurt.maak(n, band, dag)
				_keur_staand(n, int(b["per"]), int(b["kannen"]), "%d × %d, %d kannen" % [n, int(b["per"]), int(b["kannen"])])
	await _telefoon_af()

func _keur_staand(n: int, per: int, kannen: int, wat: String) -> void:
	World.naar(KAMER)
	World.zet_dichtbij(Games.definitie(SPEL)["dichtbij"], KAMER)
	var k := float(World.schaal()["k"])
	waar(4.0 * float(Spel.GROOT) * k >= 10.0, "%s: een beker is minstens 10 breed (%.1f)" % [wat, 4.0 * float(Spel.GROOT) * k])
	var deel := Ui.kamer_deel()
	var m := RanjaModellen.maat(n, per)
	var gast := Spel.gast_staand(n, per)
	var voet := World.mik_punt(gast.x, gast.y)
	waar(voet.x <= deel.size.x - 24.0 and voet.y <= deel.size.y, "%s: het dier staat in beeld (%s)" % [wat, str(voet)])
	for r in n:
		for c in per:
			var p := Spel.TAFEL_STAAND + Vector2(-(m.x >> 1) + 2 + 2 * c, -(m.y >> 1) + 5 + 2 * r) * float(Spel.GROOT)
			var s := World.mik_punt(p.x, p.y, 10.0)
			waar(deel.grow(-4.0).has_point(s), "%s: beker %d-%d in beeld (%s)" % [wat, r, c, str(s)])
			waar(p.x < gast.x - 6.0, "%s: beker %d-%d ligt niet onder het dier" % [wat, r, c])
	for i in kannen:
		var q := Spel.kan_staand(n, per, i)
		var r := World.vlak_van(Spel.M_KAN, q.x, q.y, 0.0, {"streep": 5, "vul": 5, "groot": Spel.GROOT})
		waar(deel.grow(2.0).encloses(r), "%s: kan %d in beeld (%s)" % [wat, i, str(r)])
	World.zet_dichtbij({})
