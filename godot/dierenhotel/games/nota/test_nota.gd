extends Proef
## nota — Stip en de nota in de postkamer, headless.
##
## Phase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days: three lines of three kinds, one wrong line with a
## classic slip (or about one turn in four everything right), the repair strip
## and the groep-5 total line, every sentence within the card rules and the font.

const SPEL := "nota"
const Telefoonproef := preload("res://tests/telefoonproef.gd")
const Beurt := preload("res://games/nota/beurt.gd")

func _zin_ok(zin: String) -> bool:
	var woorden := zin.strip_edges().split(" ", false)
	return woorden.size() <= 8 and zin.length() <= 40

## Recompute a line's right amount from its own parts (never trust `goed`).
func _reken(r: Dictionary) -> int:
	match str(r["soort"]):
		"keer":
			return int(r["a"]) * int(r["p"])
		"plus":
			return int(r["x"]) + int(r["y"])
		"min":
			return int(r["s"]) - int(r["x"])
	return -1

func _alle(band: int) -> Array:
	var uit: Array = []
	for n in range(1, 9):
		for dag in 60:
			uit.append(Beurt.maak(n, band, dag))
	return uit

# ------------------------------------------------------------- het rekenen

## The examples of the design: a fixed day gives fixed numbers, the shape of
## every line per band.
func test_de_voorbeelden_uit_het_ontwerp() -> void:
	var b4 := Beurt.maak(4, 4, 3)
	var r4: Array = b4["regels"]
	gelijk(r4.size(), 3, "groep 4: drie regels")
	gelijk([str(r4[0]["soort"]), str(r4[1]["soort"]), str(r4[2]["soort"])], ["keer", "plus", "min"],
		"groep 4: keer, plus, min")
	gelijk(int(r4[0]["a"]), 4, "groep 4, vier gasten: 4 × een bed")
	waar(str(r4[0]["som"]).begins_with("4 × €"), "groep 4: de keer-regel heet 4 × €p (%s)" % r4[0]["som"])
	waar(str(r4[2]["som"]).begins_with("€") and str(r4[2]["som"]).contains(" − €"),
		"groep 4: de min-regel met het echte minteken (%s)" % r4[2]["som"])
	gelijk(Beurt.regel_tekst({"icoon": "🛏", "som": "4 × €6", "staat": 28}), "🛏 4 × €6 = €28",
		"een regel zoals de nota hem toont")
	# the slips of the design: 4 × €6 → 10 (plus) or 30 (one bed too many)
	var keer := {"soort": "keer", "a": 4, "p": 6, "goed": 24}
	gelijk(Beurt.vergissingen(keer).slice(0, 2), [10, 30], "4 × €6: plus i.p.v. keer, één bed te veel")
	var plus := {"soort": "plus", "x": 35, "y": 27, "goed": 62}
	gelijk(Beurt.vergissingen(plus).slice(0, 2), [52, 72], "€35 + €27: het tiental vergeten / te veel")
	var min := {"soort": "min", "s": 50, "x": 18, "goed": 32}
	gelijk(Beurt.vergissingen(min).slice(0, 2), [48, 42], "€50 − €18: kleinste van grootste (48), tien te veel")
	var her := Beurt.herstel_keuzes({"soort": "min", "s": 50, "x": 18, "goed": 32, "staat": 48})
	gelijk(her.size(), 4, "vier bedragen")
	waar(her.has(32) and not her.has(48), "het goede bedrag erin, het foute van de nota niet: %s" % [her])
	# groep 5: tafels 6 … 9, terug van €100, a total line
	var b5 := Beurt.maak(6, 5, 3)
	var r5: Array = b5["regels"]
	gelijk(int(r5[0]["a"]), 6, "groep 5, zes gasten: 6 bedden (één per gast)")
	waar(int(r5[0]["p"]) >= 6 and int(r5[0]["p"]) <= 9, "groep 5: tafels van 6 … 9")
	gelijk(int(r5[2]["s"]), 100, "groep 5: terug van €100")
	var t5: Dictionary = b5["totaal"]
	gelijk(int(t5["goed"]), int(r5[0]["goed"]) + int(r5[1]["goed"]) + int(r5[2]["goed"]),
		"groep 5: de totaalregel telt de drie goede bedragen op")
	waar(str(t5["vraag"]).ends_with(" = __"), "groep 5: het hokje in de som (%s)" % t5["vraag"])

func test_dezelfde_argumenten_dezelfde_beurt() -> void:
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in [0, 1, 7, 33]:
				gelijk(Beurt.maak(n, band, dag), Beurt.maak(n, band, dag), "groep %d N %d dag %d" % [band, n, dag])
	var anders := 0
	for dag in 20:
		if Beurt.maak(4, 4, dag)["regels"] != Beurt.maak(4, 4, dag + 1)["regels"]:
			anders += 1
	waar(anders >= 18, "elke dag een andere nota (%d van 20)" % anders)
	waar(Beurt.maak(4, 4, 5, 0) != Beurt.maak(4, 4, 5, 1), "een tweede beurt op een dag: een andere nota")

## Every band, N 1..8, sixty days: the lines compute, the wrong one is wrong,
## the bill shows three different amounts, the ranges of the band hold.
func test_elke_beurt_klopt() -> void:
	for band in [3, 4, 5]:
		for b in _alle(band):
			var wat := "groep %d N %d dag %d" % [band, int(b["n"]), int(b["dag"])]
			var regels: Array = b["regels"]
			gelijk(regels.size(), 3, wat + ": drie regels")
			var fout := int(b["fout"])
			waar(fout >= -1 and fout <= 2, wat + ": fout -1 … 2")
			var bedragen := {}
			for i in 3:
				var r: Dictionary = regels[i]
				gelijk(str(r["soort"]), Beurt.SOORTEN[i], wat + ": soort")
				gelijk(int(r["goed"]), _reken(r), wat + ": de regel rekent")
				bedragen[int(r["staat"])] = true
				if i == fout:
					waar(int(r["staat"]) != int(r["goed"]), wat + ": de foute regel is fout")
					waar(int(r["staat"]) >= 1 and int(r["staat"]) <= (20 if band == 3 else 100),
						wat + ": het foute bedrag past in de groep (%d)" % int(r["staat"]))
					waar(Beurt.vergissingen(r).slice(0, 2).has(int(r["staat"])),
						wat + ": een klassieke vergissing (%d voor %d)" % [int(r["staat"]), int(r["goed"])])
				else:
					gelijk(int(r["staat"]), int(r["goed"]), wat + ": een goede regel")
			gelijk(bedragen.size(), 3, wat + ": drie verschillende bedragen op de nota")
			gelijk(str(b["goed_id"]), Beurt.KLOPT if fout < 0 else "r%d" % fout, wat + ": het goede antwoord")
			var keer: Dictionary = regels[0]
			var plus: Dictionary = regels[1]
			var mn: Dictionary = regels[2]
			match band:
				3:
					waar(int(keer["goed"]) <= 20 and int(plus["goed"]) <= 20 and int(mn["s"]) <= 20,
						wat + ": tot 20")
					waar(str(keer["som"]).contains("+") and not str(keer["som"]).contains("×"),
						wat + ": groep 3 telt herhaald op (%s)" % keer["som"])
				4:
					waar(int(keer["a"]) >= 2 and int(keer["a"]) <= 8, wat + ": 2 … 8 bedden")
					waar(int(keer["p"]) >= 3 and int(keer["p"]) <= 9, wat + ": tafels 3 … 9")
					waar(int(plus["goed"]) <= 99 and int(plus["x"]) % 10 + int(plus["y"]) % 10 >= 10,
						wat + ": plus over het tiental tot 100 (%s)" % plus["som"])
					waar(int(mn["s"]) % 10 == 0 and int(mn["s"]) >= 30 and int(mn["s"]) <= 90 and int(mn["x"]) % 10 != 0,
						wat + ": min van een tiental, lenen (%s)" % mn["som"])
					waar((b["totaal"] as Dictionary).is_empty(), wat + ": geen totaal in groep 4")
				5:
					waar(int(keer["p"]) >= 6 and int(keer["p"]) <= 9 and int(keer["a"]) >= 3, wat + ": tafels 6 … 9")
					gelijk(int(mn["s"]), 100, wat + ": terug van €100")
					waar(int(mn["x"]) % 10 != 0, wat + ": lenen")
					var t: Dictionary = b["totaal"]
					waar(not t.is_empty() and int(t["goed"]) <= 200, wat + ": een totaal tot €200")
			# the cards
			var kk := Beurt.kies_keuzes(b)
			gelijk(kk.size(), 4, wat + ": vier keuzes")
			var raak := 0
			for k in kk:
				if Beurt.keur_kies(b, str(k["id"])):
					raak += 1
			gelijk(raak, 1, wat + ": precies één goede keuze")
			gelijk(str(kk[3]["id"]), Beurt.KLOPT, wat + ": 👍 Alles klopt als vierde")
			var kaarten := Beurt.kaarten(b)
			gelijk(kaarten[0], "kies", wat + ": eerst zoeken")
			gelijk(kaarten.has("herstel"), fout >= 0, wat + ": herstellen alleen als er een fout is")
			gelijk(kaarten.has("totaal"), band == 5, wat + ": het totaal alleen in groep 5")
			for soort in ["herstel", "totaal"]:
				var h: Dictionary = b[soort]
				if h.is_empty():
					continue
				var ks: Array = h["keuzes"]
				gelijk(ks.size(), 4, wat + ": %s vier bedragen" % soort)
				var gesorteerd := ks.duplicate()
				gesorteerd.sort()
				gelijk(ks, gesorteerd, wat + ": %s klein naar groot" % soort)
				var uniek := {}
				var goed := 0
				for v in ks:
					uniek[int(v)] = true
					waar(int(v) >= 1, wat + ": %s geen nul of min" % soort)
					waar(absi(int(v) - int(h["goed"])) <= maxi(30, int(h["goed"])),
						wat + ": %s aannemelijk (%d bij %d)" % [soort, int(v), int(h["goed"])])
					if int(v) == int(h["goed"]):
						goed += 1
				gelijk(uniek.size(), 4, wat + ": %s vier verschillende" % soort)
				gelijk(goed, 1, wat + ": %s precies één goed" % soort)
				waar(soort == "totaal" or not ks.has(int(h["staat"])),
					wat + ": het foute bedrag van de nota staat niet op de strook")

## About one turn in four everything is right; every line is sometimes the
## wrong one, so there is no place to remember.
## Groep 5: the total row may not give the answers away.  Before the bill is
## right (card 1 found the line, card 2 fixed it) the row shows no addends, so
## the right amount of the wrong line is nowhere on the bill (review golf3).
func test_de_totaalregel_verraadt_niets() -> void:
	var blad := NotaBlad.new()
	for b in _alle(5):
		if (b.get("totaal", {}) as Dictionary).is_empty():
			continue
		var wat := "N %d dag %d" % [int(b["n"]), int(b["dag"])]
		for st in [{}, {"gevonden": true}]:
			blad.zet(b, st)
			var rij := str(blad.tekst_regels()[3])
			gelijk(rij, "%s … = __" % Beurt.ICOON, wat + ": een lege totaalregel")
		blad.zet(b, {"gevonden": true, "hersteld": true})
		waar(str(blad.tekst_regels()[3]).contains(str(b["totaal"]["som"])), wat + ": na het herstel de optelling")
	blad.free()

func test_alles_klopt_ongeveer_een_op_vier() -> void:
	for band in [4, 5]:
		var tel := {-1: 0, 0: 0, 1: 0, 2: 0}
		var alle := _alle(band)
		for b in alle:
			tel[int(b["fout"])] += 1
		var deel := float(tel[-1]) / float(alle.size())
		waar(deel >= 0.15 and deel <= 0.35, "groep %d: alles klopt in %.2f van de beurten" % [band, deel])
		for i in 3:
			waar(int(tel[i]) >= alle.size() / 6, "groep %d: regel %d is %d keer fout" % [band, i + 1, int(tel[i])])

## Groep 3 is only a fallback (the hotel's floor is band 4); `groep3()` lowers it.
func test_groep_3_als_vangnet() -> void:
	groep3()
	var b := State.band()
	waar(b >= 3, "de band met de lage vloer (%d)" % b)
	var t := Beurt.maak(3, 3, 2)
	gelijk(int(t["band"]), 3, "groep 3")
	gelijk(str(t["regels"][0]["som"]).split(" + ").size(), 3, "groep 3, drie gasten: €p + €p + €p")
	waar((t["totaal"] as Dictionary).is_empty(), "groep 3: geen totaal")
	gelijk(Beurt.maak(3, 1, 2)["band"], 3, "band 1 wordt groep 3")
	gelijk(Beurt.maak(3, 9, 2)["band"], 5, "band 9 wordt groep 5")
	gelijk(Beurt.maak(0, 4, 2)["n"], 1, "N 0 wordt 1")
	# verifier 2026-12-11 (minor): `€5 + €5 + €5 + €5 = €20` broke the 8-word
	# rule at N ≥ 4; groep 3 stops at three terms
	for n in range(1, 9):
		for dag in 60:
			for r in (Beurt.maak(n, 3, dag)["regels"] as Array):
				var zin := Beurt.regel_tekst(r)
				waar(Ui.keur_regel("nota_test", zin), "groep 3, N %d dag %d: %s" % [n, dag, zin])
	gelijk(Beurt.maak(12, 4, 2)["n"], 8, "N 12 wordt 8")

## After a nap the repair strip shows the right amount and three NEW wrong ones.
## Verifier 2026-12-11 (major 1 + 2): the right amount stood third on every
## groep-5 total strip and never first or last on the repair strip.  Over
## N = 1..8 × 60 days per band, each of the four places holds the right amount
## in 15–35 % of the turns — the strip as the screen shows it (`keuzes`).
func test_de_plek_van_het_goede_bedrag_wisselt() -> void:
	for band in [4, 5]:
		for soort in ["herstel", "totaal"]:
			if soort == "totaal" and band < 5:
				continue  # the total line is groep 5 only
			var plek := [0, 0, 0, 0]
			var midden := 0
			var totaal := 0
			for n in range(1, 9):
				for dag in 60:
					var h: Dictionary = Beurt.maak(n, band, dag)[soort]
					if h.is_empty():
						continue
					var ks: Array = h["keuzes"]
					var i := ks.find(int(h["goed"]))
					waar(i >= 0, "het goede bedrag staat op de strook")
					plek[i] += 1
					totaal += 1
					var g := int(h["goed"])
					if ks.has(g - 10) and ks.has(g + 10):
						midden += 1
			waar(totaal > 100, "band %d %s: genoeg beurten (%d)" % [band, soort, totaal])
			for i in 4:
				var deel := float(plek[i]) / float(totaal)
				waar(deel >= 0.15 and deel <= 0.35,
					"band %d %s: plek %d in %d van %d (%s)" % [band, soort, i + 1, plek[i], totaal, plek])
			waar(float(midden) / float(totaal) < 0.5,
				"band %d %s: niet steeds het midden van ± 10 (%d van %d)" % [band, soort, midden, totaal])

func test_na_een_dutje_andere_foute_bedragen() -> void:
	for band in [4, 5]:
		for b in _alle(band):
			for soort in ["herstel", "totaal"]:
				var h: Dictionary = b[soort]
				if h.is_empty():
					continue
				var oud: Array = h["keuzes"]
				var mijd: Array = []
				for v in oud:
					if int(v) != int(h["goed"]):
						mijd.append(int(v))
				var nieuw := Beurt.herstel_keuzes(h, mijd)
				gelijk(nieuw.size(), 4, "vier bedragen na het dutje")
				waar(nieuw.has(int(h["goed"])), "het goede bedrag blijft")
				for v in nieuw:
					waar(int(v) == int(h["goed"]) or not mijd.has(int(v)), "geen fout bedrag van voor het dutje")
				gelijk(Beurt.herstel_keuzes(h, mijd), nieuw, "na het dutje ook vast")

func test_elke_zin_past() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	for kaart in ["kies", "herstel", "totaal"]:
		var z := Beurt.zin(kaart)
		waar(Ui.keur_regel(SPEL, z), "past: %s" % z)
		waar(_zin_ok(z), "≤ 8 woorden en ≤ 40 tekens: %s" % z)
	gelijk(Beurt.zin("kies"), "👀 Welke regel klopt niet?", "de zin van het ontwerp, letterlijk")
	gelijk(Beurt.zin("herstel"), "💶 Wat moet er staan?", "de herstelzin")
	gelijk(Beurt.zin("totaal"), "🧾 Hoeveel is het samen?", "de totaalzin")
	waar(Ui.keur_taak(SPEL, Beurt.T_TAAK), "het briefje: %s" % Beurt.T_TAAK)
	for zin in Beurt.alle_teksten():
		gelijk(Ui.mist_tekens(str(zin)).size(), 0, "elk teken staat in de fontsubset: %s" % zin)
	for band in [3, 4, 5]:
		for dag in 12:
			var b := Beurt.maak(5, band, dag)
			for r in b["regels"]:
				var tekst := Beurt.regel_tekst(r)
				gelijk(Ui.mist_tekens(tekst).size(), 0, "de regel in de letters: %s" % tekst)
			for k in Beurt.kies_keuzes(b):
				var kt := "%s %s" % [k["icoon"], k["tekst"]]
				gelijk(Ui.mist_tekens(kt).size(), 0, "de keuze in de letters: %s" % kt)
			for soort in ["herstel", "totaal"]:
				var h: Dictionary = b[soort]
				if not h.is_empty():
					gelijk(Ui.mist_tekens(str(h["vraag"])).size(), 0, "de som in de letters: %s" % h["vraag"])
					waar(str(h["vraag"]).length() <= 40, "de som past op een regel: %s" % h["vraag"])

# =================================================================== fase 2
# The game itself, driven the way a child drives it: an answer is a `pressed`
# on a button of the real strip under the card.

const KAMER := "postkamer"
const KIES := "no_kies"
const HERSTEL := "no_herstel"
const TOTAAL := "no_totaal"
const BLAD := "no_blad"
const DESK := "no_lessenaar"
const RUST := "rust_no_lessenaar"
const Spel := preload("res://games/nota/spel.gd")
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

func _stand() -> Dictionary:
	var d = State.spel_data(SPEL).get("stand", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _spel() -> Node:
	return Games._knoop if Games.actief() == SPEL else null

func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _blad() -> NotaBlad:
	return _knoop(BLAD) as NotaBlad

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

## The card of the step the turn is on.
func _kaart_id() -> String:
	match str(_stand().get("stap", "")):
		"herstel":
			return HERSTEL
		"totaal":
			return TOTAAL
	return KIES

func _strook() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(_kaart_id() + "_keuzes")
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(str(k.name))
	return uit

func _strook_teksten() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(_kaart_id() + "_keuzes")
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(Proef._wat_er_staat(k as Control) if k is Control else str(k.name))
	return uit

func _kaart_tekst(deel: String) -> String:
	var k := _knoop(_kaart_id())
	if k == null:
		return ""
	var l := k.get_node_or_null(deel) as Label
	return "" if l == null else l.text

func _druk(naam: String) -> bool:
	var strook := _knoop(_kaart_id() + "_keuzes")
	if strook == null:
		fout("er is geen antwoordstrook (%s)" % _kaart_id())
		return false
	var k := strook.get_node_or_null("Rij/" + naam)
	if k == null:
		fout("%s staat niet op de strook (%s)" % [naam, str(_strook())])
		return false
	(k as BaseButton).pressed.emit()
	return true

## The button of the right answer on the card that is open now.
func _goed_knop() -> String:
	var b := _beurt()
	match str(_stand().get("stap", "")):
		"herstel":
			return "Ke%d" % int(b["herstel"]["goed"])
		"totaal":
			return "Ke%d" % int(b["totaal"]["goed"])
	return "K" + str(b["goed_id"])

func _fout_knop() -> String:
	var goed := _goed_knop()
	for k in _strook():
		if k != goed:
			return k
	return ""

## The first day from `van` whose bill has a wrong line (`fout` true) or is
## all right (`fout` false).
func _dag_met(n: int, band: int, met_fout: bool, van := 2) -> int:
	for dag in range(van, van + 60):
		if (int(Beurt.maak(n, band, dag)["fout"]) >= 0) == met_fout:
			return dag
	return van

func test_de_definitie_in_de_postkamer() -> void:
	var def := Games.definitie(SPEL)
	gelijk(str(def.get("kamer", "")), KAMER, "in de postkamer")
	var h: Dictionary = def.get("hotspot", {})
	gelijk(str(h.get("icoon", "")), Beurt.ICOON, "de ingang heeft het pictogram")
	gelijk(str(h.get("label", "")), Beurt.T_KNOP, "en het woord")
	waar(not bool(def.get("stub", true)), "geen stub")
	waar(def.has("taak"), "een takenbriefje")
	var unlock: Callable = def["unlock"]
	waar(not unlock.call(0, 4) and unlock.call(1, 4), "open vanaf één gast")
	waar(Art.heeft_model(Spel.MODEL), "de lessenaar is een model")
	waar(NotaModellen.lessenaar({}).size() > 20 and NotaModellen.lessenaar({"af": true}).size() >
		NotaModellen.lessenaar({}).size(), "de lessenaar, met stempel als het af is")

## A whole turn per band with a miss on every card: the animal sulks, the bill
## does not change and marks nothing, the same strip; right moves on.
func test_een_beurt_per_band() -> void:
	for geval in [[4, 4, true], [4, 4, false], [7, 5, true], [7, 5, false], [3, 3, true]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var dag := _dag_met(n, band, geval[2])
		var wat := "groep %d N %d dag %d" % [band, n, dag]
		_op()
		_wereld(n, band, dag, band == 5)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), wat + ": het spel start")
		gelijk(World.kamer_nu(), KAMER, wat + ": in de postkamer")
		waar(not World.decor_plek(DESK, KAMER).is_empty(), wat + ": de lessenaar staat er")
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, dag, 0), wat + ": de beurt komt uit het zaad")
		var gast := str(_stand().get("gast", ""))
		var dg = World.dier(gast)
		waar(dg != null and absf(dg.x - Spel.GAST_X) + absf(dg.z - Spel.GAST_Z) <= 3.0, wat + ": voor de lessenaar")
		var kaarten := Beurt.kaarten(b)
		for kaart in kaarten:
			gelijk(str(_stand().get("stap", "")), kaart, wat + ": nu " + kaart)
			gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(kaart), wat + ": de vraag van " + kaart)
			var keuzes := _strook()
			gelijk(keuzes.size(), 4, wat + ": vier keuzes op " + kaart)
			if kaart == "kies":
				gelijk(keuzes, ["Kr0", "Kr1", "Kr2", "Kklopt"] as Array[String], wat + ": drie regels en 👍")
			else:
				var namen: Array[String] = []
				for v in (b[kaart]["keuzes"] as Array):
					namen.append("Ke%d" % int(v))
				gelijk(keuzes, namen, wat + ": de bedragen van " + kaart)
			var bl := _blad()
			waar(bl != null, wat + ": de nota staat groot in beeld")
			var voor_blad: Array = bl.tekst_regels() if bl != null else []
			var voor_mark := bl.gemarkeerd() if bl != null else -9
			var voor := beeld(SPEL)
			var missers := int(_stand().get("missers", 0))
			_druk(_fout_knop())
			gelijk(str(_stand().get("stap", "")), kaart, wat + ": een misser, dezelfde vraag")
			gelijk(int(_stand().get("missers", 0)), missers + 1, wat + ": de misser is geteld")
			waar(is_sip(gast), wat + ": het dier is teleurgesteld")
			waar(mis_wolk(_kaart_id(), gast), wat + ": 🔄 Nog een keer")
			gelijk(_kaart_tekst("Kolom/Hulp"), "", wat + ": geen hulpregel")
			gelijk(int(State.s["sterren"]), sterren, wat + ": een misser geeft niets")
			waar(not State.ster_gehad(SPEL), wat + ": geen vinkje na een misser")
			await _wacht(Ui.MIS_PAUZE + 0.25)
			niets_erbij(voor, beeld(SPEL), wat)
			gelijk(_strook(), keuzes, wat + ": dezelfde vier in dezelfde volgorde")
			if bl != null:
				gelijk(bl.tekst_regels(), voor_blad, wat + ": de nota blijft gelijk na een misser")
				gelijk(bl.gemarkeerd(), voor_mark, wat + ": niets aangewezen na een misser")
			var hoor := Snd.luister(func() -> void: _druk(_goed_knop()))
			waar(hoor.has("ja"), wat + ": goed, hoorbaar")
			if kaart == "kies" and bl != null:
				gelijk(bl.gemarkeerd(), int(b["fout"]), wat + ": pas nu de foute regel omkaderd")
			if kaart == "herstel" and bl != null:
				waar(str(bl.tekst_regels()[int(b["fout"])]).ends_with(Beurt.euro(int(b["herstel"]["goed"]))),
					wat + ": Stip schrijft het goede bedrag erbij")
			if kaart != kaarten.back():
				gelijk(int(State.s["sterren"]), sterren, wat + ": nog geen ster tussen de kaarten")
				await _wacht(Spel.STAP_S + 0.2)
		gelijk(str(_stand().get("stap", "")), "af", wat + ": de nota klopt")
		gelijk(int(State.s["sterren"]), sterren + 1, wat + ": één ster voor het meedoen")
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, wat + ": één keer geteld voor het niveau")
		gelijk(int((sig.back() as Dictionary)["g"]), 0, wat + ": niet meteen goed")
		gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, wat + ": de volgende beurt is een andere")
		await _wacht(Spel.STAP_S + 0.2)
		waar(bool((World.decor_plek(DESK, KAMER).get("params", {}) as Dictionary).get("af", false)),
			wat + ": de stempel op de lessenaar")
		await _wacht(Spel.AF_S + 0.3)
		gelijk(Games.actief(), "", wat + ": het spel sluit zichzelf")
		_af()

## R1 with the REAL Rekenwacht: every tap is a maths tap.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[2, 3, false], [1, 4, false], [4, 4, true], [6, 4, false], [7, 5, true], [8, 5, false]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var mis: bool = geval[2]
		var dag := _dag_met(n, band, true)
		var wat := "groep %d, %d gasten" % [band, n]
		_op()
		_wereld(n, band, dag, band == 5)
		Reken.voor_test()
		for _i in Reken.BUDGET_MAX - 6:
			Reken.tik("spel", "test:va")
		var budget_voor := Reken.budget()
		waar(Games.start(SPEL), wat + ": het spel start")
		var kaarten := Beurt.kaarten(_beurt())
		var tikken := 0
		for kaart in kaarten:
			if mis:
				_druk(_fout_knop())
				tikken += 1
				await _wacht(Ui.MIS_PAUZE + 0.25)
				mis = false
			_druk(_goed_knop())
			tikken += 1
			await _wacht(Spel.STAP_S + 0.2)
		gelijk(str(_stand().get("stap", "")), "af", wat + ": klaar")
		await _wacht(Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", wat + ": het spel sloot zichzelf, zonder tik")
		var rb := Reken.beurt()
		print("[VA] nota %s: reken=%d spel=%d goed=%d" % [wat, int(rb["reken"]), int(rb["spel"]), int(rb["goed"])])
		var r := int(rb["reken"])
		var s := int(rb["spel"])
		waar(r >= s + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, r, s])
		gelijk(int(rb["reken"]), tikken, wat + ": elke tik is een rekentik")
		gelijk(int(rb["spel"]), 0, wat + ": geen andere tik")
		gelijk(int(rb["goed"]), kaarten.size(), wat + ": Reken.goed één keer per goed antwoord")
		waar(Reken.budget() > budget_voor, wat + ": het budget steeg")
		_af()

## R2: a question answered wrong comes back UNCHANGED after every exit, and
## nothing is won before the right answer.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var dag := _dag_met(5, 4, true)
	var gasten := _wereld(5, 4, dag)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	# card 1 right, then a miss on the repair
	_druk(_goed_knop())
	await _wacht(Spel.STAP_S + 0.2)
	gelijk(str(_stand().get("stap", "")), "herstel", "nu herstellen")
	var regel := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	var teksten := _strook_teksten()
	var wie := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != wie:
			ander = str(gasten[i]["id"])
			break
	_druk(_fout_knop())
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "herladen", "een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"herladen":
				State.s = JSON.parse_string(JSON.stringify(State.s))
			"een nieuwe dag":
				State.s["dag"] = dag + 1
				World.zet_dag(dag + 1)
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
		Games.stop()
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "herstel", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde nota" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(_strook(), keuzes, "%s: dezelfde vier bedragen" % stap)
		gelijk(_strook_teksten(), teksten, "%s: in dezelfde volgorde" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
		var bl := _blad()
		if bl != null:
			gelijk(bl.gemarkeerd(), int(b["fout"]), "%s: de gevonden regel blijft omkaderd" % stap)
			waar(not bool(bl.staat.get("hersteld", true)), "%s: nog niet hersteld" % stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier, dezelfde nota")
	_druk(_goed_knop())
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	await _wacht(Spel.STAP_S + 0.2)
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	_af()

## Review golf3: another animal on the game bar after card 1 (no miss) replayed
## card 1 of the SAME bill — its answer already framed — and paid it back a
## second time.  The new animal takes over the bill at the step it is on.
func test_een_ander_dier_na_kaart_1_vraagt_kaart_1_niet_opnieuw() -> void:
	alleen_spellen([SPEL])
	_op()
	var dag := _dag_met(5, 4, true)
	var gasten := _wereld(5, 4, dag)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	_druk(_goed_knop())
	await _wacht(Spel.STAP_S + 0.2)
	gelijk(str(_stand().get("stap", "")), "herstel", "kaart 1 goed: nu herstellen")
	var goed_voor := int(Reken.beurt()["goed"])
	var wie := str(_stand().get("gast", ""))
	var ander := ""
	for g in gasten:
		if str(g["id"]) != wie:
			ander = str(g["id"])
			break
	Games.stop()
	State.s["speler"] = ander
	waar(Games.start(SPEL), "het spel start met het andere dier")
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier")
	gelijk(str(_stand().get("stap", "")), "herstel", "dezelfde stap: geen kaart 1 opnieuw")
	gelijk(_beurt(), b, "dezelfde nota")
	gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin("herstel"), "de herstelkaart staat")
	var bl := _blad()
	if bl != null:
		gelijk(bl.gemarkeerd(), int(b["fout"]), "de gevonden regel blijft omkaderd")
	_druk(_goed_knop())
	gelijk(str(_stand().get("stap", "")), "af", "na het herstel is de nota af")
	gelijk(int(Reken.beurt()["goed"]), 1, "in deze beurt alleen het herstel betaald (kaart 1 niet opnieuw)")
	waar(goed_voor >= 1, "kaart 1 was de vorige beurt betaald")
	State.s.erase("speler")
	_af()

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

## The four screens: everything inside the frame, the bill large and never over
## the animal, the desk, the card or the strip.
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
			var n := 8 if band == 5 else 4
			_wereld(n, band, _dag_met(n, band, true), true)
			Hotel.start()
			for _f in 4:
				await boom.process_frame
			var wat := "%s groep %d" % [str(maat), band]
			waar(Games.start(SPEL), "%s: het spel start" % wat)
			for _f in 6:
				await boom.process_frame
			var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
			_keur(kader.size, wat)
			gelijk(_strook().size(), 4, "%s: vier keuzes" % wat)
			var dbg := Hits.debug()
			for id in [KIES, KIES + "_keuzes", BLAD]:
				if dbg.has(id):
					print("[probe] nota ", wat, " ", id, " rect=", dbg[id]["rect"], " krap=", dbg[id]["krap"],
						" balk=", Ui.balk_aan(), " kader=", kader.size)
			waar(dbg.has(BLAD), "%s: de nota staat groot in beeld" % wat)
			if dbg.has(BLAD):
				var g: Rect2 = dbg[BLAD]["rect"]
				waar(g.size.x >= Spel.BLAD_MIN - 0.5, "%s: de nota is groot (%s)" % [wat, str(g)])
				var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
				if dier.size.x > 0.0:
					waar(not g.has_point(dier.get_center()), "%s: het dier staat niet achter de nota (%s, %s)" % [wat, str(g), str(dier)])
				for id in [KIES, KIES + "_keuzes"]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := g.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: de nota ligt niet over %s (%s, %s)" % [wat, id, str(g), str(andere)])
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

# ------------------------------------------------------------ de beloning

## The payoff (2026-12-17, "levendig"): the bill is right, so it is paid —
## coins hop from the animal onto the desk when the stamp lands.  Never after
## a miss, nothing of the game stays after `stop()`, and with levendig off the
## turn ends exactly as before.
func _munten() -> int:
	var n := 0
	for q in World.sfeer.deeltjes:
		if str(q.get("soort", "")) == "munt":
			n += 1
	return n

## A groep-4 turn whose bill has a wrong line, up to its last card; one miss
## on every card on the way (no payoff may come of it).
func _tot_de_laatste_kaart(levendig: bool) -> Array:
	_op()
	if levendig:
		Ui.zet_rust_modus(false)
		World.sfeer.aan = true
	var dag := _dag_met(4, 4, true)
	_wereld(4, 4, dag)
	waar(Games.start(SPEL), "het spel start")
	var kaarten := Beurt.kaarten(_beurt())
	for kaart in kaarten:
		# levendig: the animal walks up to the desk first, then the card comes
		var eind := Time.get_ticks_msec() + 8000
		while Time.get_ticks_msec() < eind and _knoop(_kaart_id() + "_keuzes") == null:
			await (Engine.get_main_loop() as SceneTree).process_frame
		_druk(_fout_knop())
		await _wacht(Ui.MIS_PAUZE + 0.25)
		gelijk(int(_spel().feest_n()), 0, kaart + ": na een misser wordt er niet betaald")
		gelijk(_munten(), 0, kaart + ": geen munt")
		if kaart == kaarten.back():
			break
		_druk(_goed_knop())
		await _wacht(Spel.STAP_S + 0.2)
	return kaarten

func test_beloning_de_nota_wordt_betaald() -> void:
	await _tot_de_laatste_kaart(true)
	var spel := _spel()
	_druk(_goed_knop())
	gelijk(int(spel.feest_n()), 0, "eerst de stempel")
	await _wacht(Spel.STAP_S + 0.1)
	waar(bool((World.decor_plek(DESK, KAMER).get("params", {}) as Dictionary).get("af", false)),
		"de stempel staat erop")
	gelijk(int(spel.feest_n()), 1, "dan wordt er betaald")
	waar(_munten() > 0, "munten springen naar de lessenaar")
	var gast = World.dier(str(_stand().get("gast", "")))
	for q in World.sfeer.deeltjes:
		if str(q.get("soort", "")) == "munt":
			gelijk(q["naar"], Vector3(Spel.DESK_X, Spel.DESK_TOP, Spel.DESK_Z), "op de lessenaar")
			if gast != null:
				var van: Vector3 = q["van"]
				waar(Vector2(van.x - gast.x, van.z - gast.z).length() < 3.0,
					"uit de poten van het dier (%s, hij staat op %.0f, %.0f)" % [str(van), gast.x, gast.z])
			break
	await _wacht(Spel.AF_S + 0.3)
	gelijk(Games.actief(), "", "het spel sluit wanneer het altijd sloot")
	World.sfeer_voor_test()
	_af()

func test_beloning_stop_laat_niets_achter() -> void:
	await _tot_de_laatste_kaart(true)
	_druk(_goed_knop())
	await _wacht(Spel.STAP_S + 0.1)
	waar(_munten() > 0, "de munten zijn onderweg")
	Games.stop()
	await _wacht(0.5)
	gelijk(World.decor_lijst(KAMER).filter(func(d): return d["door"] == SPEL).size(), 0,
		"geen eigen decor blijft achter")
	for id in [BLAD, KIES, HERSTEL, TOTAAL, DESK]:
		waar(Hits.spot(id) == null, "hotspot %s is opgeruimd" % id)
	World.sfeer_voor_test()
	_af()

func test_beloning_niet_levendig_zoals_vroeger() -> void:
	await _tot_de_laatste_kaart(false)
	waar(not World.levendig(), "niet levendig")
	var spel := _spel()
	_druk(_goed_knop())
	await _wacht(Spel.STAP_S + 0.3)
	waar(bool((World.decor_plek(DESK, KAMER).get("params", {}) as Dictionary).get("af", false)),
		"de stempel zoals altijd")
	gelijk(int(spel.feest_n()), 0, "geen betaling")
	gelijk(_munten(), 0, "geen munt")
	await _wacht(Spel.AF_S + 0.1)
	gelijk(Games.actief(), "", "het spel sluit zoals vroeger")
	_af()

# ------------------------------------------------------- de staande telefoon

## An upright phone (2026-12-22): the bill has the whole width and stands over the
## animal and the desk, in letters of 18 and more, and a miss does not move it.
func test_staande_telefoon() -> void:
	for band in [4, 5]:
		for maat in Telefoonproef.SCHERMEN:
			await Telefoonproef.speel(self, SPEL, maat, func() -> void: _wereld(8 if band == 5 else 4, band), func(wat: String) -> void:
				var w := "%s groep %d" % [wat, band]
				Telefoonproef.bord_vrij(self, BLAD, str(_stand().get("gast", "")), w)
				var r := Telefoonproef.vak(BLAD)
				waar(r.size.x >= Ui.kamer_deel().size.x - 14.0, "%s: de nota neemt de hele breedte (%s)" % [w, str(r)])
				waar(r.size.y / (float(NotaBlad.rijen(_beurt())) + 1.0) * 0.52 >= 18.0,
					"%s: de regels zijn groot (%s)" % [w, str(r)])
				var p := Spel.desk_plek()
				waar(not Telefoonproef.raakt(r, World.vlak_van(Spel.MODEL, p.x, p.y, 0.0, {})), "%s: de lessenaar is te zien" % w)
				_druk(_fout_knop())
				await Telefoonproef.frames(6)
				gelijk(Telefoonproef.vak(BLAD), r, "%s: na een misser hangt de nota waar hij hing" % w))
