extends Proef
## sjoel — De sjoelbak in de speelzaal (golf3), headless.
##
## Fase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days — the score rule, the cards, the distractors, the
## sentences.

const SPEL := "sjoel"
const KAMER := "speelzaal"
const KAART := "sj_som"
const STROOK := "sj_som_keuzes"
const BORD := "sj_bord"
const BAK := "sj_bak"
const RUST := "rust_sj_bak"
const Beurt := preload("res://games/sjoel/beurt.gd")
const Spel := preload("res://games/sjoel/spel.gd")

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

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

## The names of the buttons on the strip, in order.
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

func _bord() -> SjoelBord:
	return _knoop(BORD) as SjoelBord

## The turn the running game asks, as the game itself rebuilt it.
func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""


## Every card of a turn, with a label for the messages.
func _kaarten(b: Dictionary) -> Array:
	return b["kaarten"]

# ------------------------------------------------------------- het rekenen

## The real sjoelbak: 2 · 3 · 4 · 1, a row of one in each gate is 20.
## The research's own examples (MINIGAMES-RESEARCH §1 #6).
func test_de_telregel_van_de_sjoelbak() -> void:
	gelijk(Beurt.WAARDEN, [2, 3, 4, 1], "de poortjes van links naar rechts")
	gelijk(Beurt.punten([4, 3, 5, 2]), [8, 9, 20, 2], "aantal × waarde per vakje")
	gelijk(Beurt.score([4, 3, 5, 2], false), 39, "zonder rijtjes: 8 + 9 + 20 + 2")
	gelijk(Beurt.rijtjes_in([4, 3, 5, 2]), 2, "twee volle rijtjes")
	gelijk(Beurt.score([4, 3, 5, 2], true), 59, "2 rijtjes (40) + 19")
	gelijk(Beurt.score([8, 7, 9, 4], true), 117, "4 rijtjes (80) + 37")
	gelijk(Beurt.score([1, 1, 1, 1], true), 20, "één rijtje is 20")
	gelijk(Beurt.score([1, 1, 1, 1], false), 10, "zonder bonus 2 + 3 + 4 + 1")
	gelijk(Beurt.rijtjes_in([3, 0, 2, 5]), 0, "een leeg vakje: geen rijtje")
	gelijk(Beurt.som_samen([2, 3, 7, 0]), "4 + 9 + 28 =", "de som zonder het lege vakje")

## Concrete turns per band, pinned: a change to the generator shows up here.
func test_concrete_beurten_per_groep() -> void:
	groep3()
	var b3 := Beurt.maak(3, 3, 2)
	gelijk(_kaarten(b3).size(), 1, "groep 3: één kaart")
	gelijk(str(Beurt.kaart(b3, 0)["soort"]), "samen", "groep 3: samen")
	gelijk(Beurt.schijven(b3), 4, "groep 3, N 3: 3 + N/3 schijven")
	gelijk(int(b3["totaal"]), Beurt.score(b3["vakken"], false), "groep 3: geen rijtjes")
	gelijk(str(Beurt.kaart(b3, 0)["som"]), Beurt.som_samen(b3["vakken"]), "groep 3: de som staat eronder")
	var b4 := Beurt.maak(6, 4, 2)
	gelijk(_kaarten(b4).size(), 2, "groep 4: twee kaarten")
	gelijk(str(Beurt.kaart(b4, 0)["soort"]), "vak", "groep 4: eerst één vakje")
	gelijk(str(Beurt.kaart(b4, 1)["soort"]), "samen", "groep 4: dan samen")
	var vv: int = int(b4["vraag_vak"])
	gelijk(int(Beurt.kaart(b4, 0)["goed"]), int(b4["vakken"][vv]) * int(Beurt.WAARDEN[vv]), "groep 4: tel × waarde")
	gelijk(int(b4["totaal"]), Beurt.score(b4["vakken"], false), "groep 4: zonder bonus")
	var b5 := Beurt.maak(8, 5, 2)
	gelijk(_kaarten(b5).size(), 2, "groep 5: twee kaarten")
	gelijk(str(Beurt.kaart(b5, 0)["soort"]), "rijtjes", "groep 5: eerst de rijtjes")
	gelijk(int(Beurt.kaart(b5, 0)["goed"]), 20 * int(b5["rijtjes"]), "groep 5: 20 per rijtje")
	gelijk(int(b5["totaal"]), Beurt.score(b5["vakken"], true), "groep 5: met bonus")
	# pinned (2026-12-11): the generator's own examples
	gelijk(b3["vakken"], [0, 2, 1, 1], "groep 3, N 3, dag 2: de vakjes")
	gelijk(int(b3["totaal"]), 11, "groep 3: 6 + 4 + 1 = 11")
	gelijk(b4["vakken"], [5, 4, 4, 4], "groep 4, N 6, dag 2: de vakjes")
	gelijk(int(Beurt.kaart(b4, 0)["goed"]), 12, "groep 4: vakje 3, 4 × 3 = 12")
	gelijk(str(Beurt.kaart(b4, 1)["som"]), "10 + 12 + 16 + 4 =", "groep 4: de som")
	gelijk(int(b4["totaal"]), 42, "groep 4: samen 42")
	gelijk(b5["vakken"], [6, 6, 9, 7], "groep 5, N 8, dag 2: de vakjes")
	gelijk(int(Beurt.kaart(b5, 0)["goed"]), 120, "groep 5: 6 rijtjes = 120")
	gelijk(int(b5["totaal"]), 133, "groep 5: 120 + 12 + 1 = 133")
	print("  sjoel voorbeelden: g3 %s → %d | g4 %s vak %d → %d, samen %s %d | g5 %s rijtjes %d → %d, samen %d" % [
		str(b3["vakken"]), int(b3["totaal"]), str(b4["vakken"]), int(Beurt.WAARDEN[vv]),
		int(Beurt.kaart(b4, 0)["goed"]), str(Beurt.kaart(b4, 1)["som"]), int(b4["totaal"]),
		str(b5["vakken"]), int(b5["rijtjes"]), int(Beurt.kaart(b5, 0)["goed"]), int(b5["totaal"])])

## Same N, band, day and turn → the same turn; the days differ.
func test_zelfde_dag_zelfde_beurt() -> void:
	for band in [3, 4, 5]:
		var anders := 0
		for n in range(1, 9):
			for dag in 20:
				var a := Beurt.maak(n, band, dag)
				var b := Beurt.maak(n, band, dag)
				gelijk(a, b, "groep %d N %d dag %d: dezelfde beurt" % [band, n, dag])
				if dag > 0 and a["vakken"] != Beurt.maak(n, band, dag - 1)["vakken"]:
					anders += 1
		waar(anders > 100, "groep %d: de dagen verschillen (%d van 152)" % [band, anders])
	gelijk(Beurt.maak(4, 4, 3, 1), Beurt.maak(4, 4, 3, 1), "ook met een beurtnummer")
	waar(Beurt.maak(4, 4, 3, 1)["vakken"] != Beurt.maak(4, 4, 3, 0)["vakken"]
		or Beurt.maak(5, 4, 3, 1)["vakken"] != Beurt.maak(5, 4, 3, 0)["vakken"],
		"een tweede beurt op een dag is een andere")

## N = 1..8, sixty days, every band: the scale rule, the ranges of the band, the
## answer is what the board shows, the strip holds it exactly once.
func test_elke_groep_elke_dag_klopt() -> void:
	groep3()
	var vragen := {}
	var rijtjes := {}
	var lege := {}
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in 60:
				var b := Beurt.maak(n, band, dag)
				var wat := "groep %d, N %d, dag %d %s" % [band, n, dag, str(b["vakken"])]
				var vak: Array = b["vakken"]
				var s := Beurt.schijven(b)
				gelijk(vak.size(), 4, wat + ": vier vakjes")
				for c in vak:
					waar(int(c) >= 0 and int(c) <= Beurt.MAX_VAK, wat + ": 0 … 10 per vakje")
				waar(int(b["terug"]) >= 1 and int(b["terug"]) <= 3, wat + ": een paar gleden terug")
				match band:
					3:
						gelijk(s, 3 + n / 3, wat + ": S = 3 + N/3")
						waar(int(b["totaal"]) <= 20, wat + ": tot 20")
						for c in vak:
							waar(int(c) <= 3, wat + ": hooguit 3 per vakje")
					4:
						waar(s >= 2 * n + 4 and s <= 2 * n + 6, wat + ": S = 2N + 4..6")
						waar(int(b["totaal"]) <= 100, wat + ": tot 100")
						var vv := int(b["vraag_vak"])
						waar(vv == 1 or vv == 2, wat + ": het vakje van 3 of van 4")
						vragen[vv] = true
						waar(int(vak[vv]) >= 3 and int(vak[vv]) <= 9, wat + ": 3 … 9 schijven in het vraagvakje")
						for c in vak:
							waar(int(c) >= 1, wat + ": elk vakje heeft er een")
						gelijk(int(b["totaal"]), Beurt.score(vak, false), wat + ": samen = de vakjes")
					5:
						# at least two rows + two over (blind check 2026-12-11): N = 1 may go to 10
						waar(s >= 3 * n + 3 and s <= maxi(3 * n + 6, 4 * int(b["rijtjes"]) + 2),
							wat + ": S = 3N + 3..6 (of 2 rijtjes + 2)")
						var r := int(b["rijtjes"])
						gelijk(r, Beurt.rijtjes_in(vak), wat + ": de rijtjes zijn het kleinste vakje")
						waar(r >= 1 and r <= 6, wat + ": 1 … 6 rijtjes")
						rijtjes[r] = true
						waar(int(b["totaal"]) <= 150, wat + ": tot ongeveer 150 (%d)" % int(b["totaal"]))
						gelijk(int(b["totaal"]), Beurt.score(vak, true), wat + ": samen met de bonus")
						waar(Beurt.score(vak, false) != int(b["totaal"]), wat + ": zonder bonus is fout")
						var over := 0
						for i in vak.size():
							over += int(vak[i]) - r
							if int(vak[i]) == r:
								lege[i] = true
						waar(over >= 2, wat + ": er blijft iets over na de rijtjes")
				for k in b["kaarten"].size():
					var kaart: Dictionary = b["kaarten"][k]
					var goed := int(kaart["goed"])
					var w2 := wat + " kaart %d (%s)" % [k, kaart["soort"]]
					waar(goed >= 1, w2 + ": minstens één")
					waar(Beurt.keur(kaart, goed), w2 + ": het goede antwoord keurt")
					waar(not Beurt.keur(kaart, goed + 1), w2 + ": één meer keurt niet")
					var liever: Array = kaart["liever"]
					waar(liever.size() >= 1, w2 + ": er zijn afleiders")
					for l in liever:
						waar(int(l) > 0 and int(l) != goed, w2 + ": afleider %d deugt" % int(l))
						waar(absi(int(l) - goed) <= maxi(goed, 20), w2 + ": afleider %d ligt in de buurt" % int(l))
					var vier := Afleiders.vier(goed, int(b["dag"]) * 7 + k, {"min": 1,
						"max": Beurt.plafond(goed), "liever": liever})
					gelijk(vier.size(), 4, w2 + ": vier getallen")
					gelijk(vier.count(goed), 1, w2 + ": het goede precies één keer")
					var uniek := {}
					for v in vier:
						uniek[v] = true
					gelijk(uniek.size(), 4, w2 + ": vier verschillende")
	gelijk(vragen.size(), 2, "groep 4: het vakje van 3 en van 4 komen allebei voor")
	waar(rijtjes.size() >= 4, "groep 5: veel verschillende aantallen rijtjes (%d)" % rijtjes.size())
	gelijk(lege.size(), 4, "groep 5: elk vakje kan het kleinste zijn")

## The classic slips are on the strip: the disc count, no bonus, one bonus.
func test_de_afleiders_zijn_echte_vergissingen() -> void:
	groep3()
	for n in range(1, 9):
		for dag in 30:
			var b4 := Beurt.maak(n, 4, dag)
			var vak := Beurt.kaart(b4, 0)
			var vv := int(b4["vraag_vak"])
			var c := int(b4["vakken"][vv])
			var v := int(Beurt.WAARDEN[vv])
			waar((vak["liever"] as Array).has(c + v), "groep 4: plus in plaats van keer (%d + %d)" % [c, v])
			waar((vak["liever"] as Array).has(c * v - v), "groep 4: één schijf te weinig")
			var samen4: Array = Beurt.kaart(b4, 1)["liever"]
			var g4 := int(b4["totaal"])
			waar(samen4.has(g4 + 10) != samen4.has(g4 - 10),
				"groep 4 samen: precies één tiental ernaast (%d: %s)" % [g4, str(samen4)])
			var kleinste := 1 << 30
			for p in Beurt.punten(b4["vakken"]):
				if int(p) > 0:
					kleinste = mini(kleinste, int(p))
			waar(samen4.has(g4 - kleinste) or g4 - kleinste == g4 + (10 if samen4.has(g4 - 10) else -10),
				"groep 4 samen: een vakje vergeten (%d − %d)" % [g4, kleinste])
			var b5 := Beurt.maak(n, 5, dag)
			var samen := Beurt.kaart(b5, 1)
			var g5 := int(b5["totaal"])
			waar((samen["liever"] as Array).has(Beurt.score(b5["vakken"], false)),
				"groep 5: zonder bonus is een keuze")
			waar((samen["liever"] as Array).has(g5 + 10) != (samen["liever"] as Array).has(g5 - 10),
				"groep 5 samen: precies één tiental ernaast")
			var rij := Beurt.kaart(b5, 0)
			waar((rij["liever"] as Array).has(10 * int(b5["rijtjes"])), "groep 5: 10 per rijtje (2 + 3 + 4 + 1)")
			var b3 := Beurt.maak(n, 3, dag)
			var s3 := Beurt.schijven(b3)
			if s3 != int(b3["totaal"]):
				waar((Beurt.kaart(b3, 0)["liever"] as Array).has(s3), "groep 3: alleen geteld")

## HOTEL.md §9: every sentence pictogram first, ≤ 8 words, ≤ 40 characters,
## every glyph in the bundled fonts.
func test_elke_zin_past_en_heeft_zijn_letters() -> void:
	groep3()
	var zinnen := {}
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for dag in 10:
				for kaart in Beurt.maak(n, band, dag)["kaarten"]:
					zinnen[Beurt.zin(kaart)] = true
					gelijk(str(kaart["som"]).length() <= 40, true, "de som past: %s" % kaart["som"])
					gelijk(Ui.mist_tekens(str(kaart["som"])).size(), 0, "som-tekens: %s" % kaart["som"])
	zinnen[Beurt.zin_regel()] = true
	for zin in zinnen:
		waar(str(zin).begins_with(Beurt.ICOON + " "), "pictogram eerst: %s" % zin)
		waar(Ui.keur_regel(SPEL, str(zin)), "past: %s" % zin)
		gelijk(Ui.mist_tekens(str(zin)).size(), 0, "elk teken staat in de fonts: %s" % zin)
	waar(Ui.keur_taak(SPEL, Beurt.zin_taak()), "het briefje: %s" % Beurt.zin_taak())
	for t in [Beurt.zin_taak(), Beurt.ICOON + " " + Beurt.T_KNOP, Beurt.T_LEEG]:
		gelijk(Ui.mist_tekens(str(t)).size(), 0, "elk teken: %s" % t)
	waar(zinnen.size() >= 5, "alle soorten zinnen gezien (%d)" % zinnen.size())

# ------------------------------------------------------------- het spel

func test_de_definitie_in_de_speelzaal() -> void:
	var d := Games.definitie(SPEL)
	waar(not d.is_empty(), "het spel staat in het register")
	gelijk(str(d.get("kamer", "")), KAMER, "in de speelzaal")
	gelijk(str((d["hotspot"] as Dictionary)["icoon"]), Beurt.ICOON, "de ingang met pictogram")
	gelijk(str((d["hotspot"] as Dictionary)["label"]), Beurt.T_KNOP, "en een woord")
	gelijk(str((d["taak"] as Dictionary)["tekst"]), Beurt.T_TAAK, "het takenbriefje")
	waar(not bool(d.get("vrij", false)), "een rekenspel")
	waar(Art.heeft_model("sjoel_bak"), "het model is er")
	var vox: Array = SjoelModellen.bak({"vakken": [3, 2, 5, 1], "terug": 2})
	waar(vox.size() > 100, "de sjoelbak heeft voxels (%d)" % vox.size())
	for v in vox:
		var dv: Dictionary = v
		waar(int(dv["x"]) >= -9 and int(dv["x"]) <= 9 and int(dv["z"]) >= -20 and int(dv["z"]) <= 20,
			"binnen de claim: %s" % str(dv))
		if int(dv["x"]) < -9 or int(dv["x"]) > 9 or int(dv["z"]) < -20 or int(dv["z"]) > 20:
			break

## A whole turn per band, the way a child plays it: a miss on the first card
## (sulk, same strip, nothing shown), right, the reveal, the second card, right,
## the score, one star, and it closes by itself.
func test_een_beurt_per_band() -> void:
	for geval in [[2, 3], [4, 4], [8, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var wat := "band %d" % band
		_op()
		_wereld(n, band)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), wat + ": het spel start")
		gelijk(World.kamer_nu(), KAMER, wat + ": de camera staat in de speelzaal")
		waar(not World.decor_plek(BAK, KAMER).is_empty(), wat + ": de sjoelbak ligt er")
		waar(World.decor_plek(RUST, KAMER).is_empty(), wat + ": de rustende bak is weg")
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2, 0), wat + ": de beurt komt uit het zaad")
		var gast := str(_stand().get("gast", ""))
		var d = World.dier(gast)
		waar(d != null and d.kamer == KAMER, wat + ": het dier is in de speelzaal")
		if d != null:
			waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) <= 3.0, wat + ": bij de bak")
		var bord := _bord()
		waar(bord != null, wat + ": het bord groot in beeld")
		if bord != null:
			gelijk(bord.in_vakken(), b["vakken"], wat + ": dezelfde schijven als de beurt")
			waar(not bord.punten_zichtbaar(), wat + ": nog geen punten per vakje")
			gelijk(bord.bordje(), band >= 5, wat + ": het bordje 20 alleen in groep 5")
			gelijk(bord.score(), -1, wat + ": nog geen score")
		var kaarten: Array = b["kaarten"]
		for k in kaarten.size():
			var kaart: Dictionary = kaarten[k]
			var goed := int(kaart["goed"])
			var w2 := wat + " kaart %d" % k
			gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(kaart), w2 + ": de vraag op de kaart")
			var keuzes := _strook()
			gelijk(keuzes.size(), 4, w2 + ": vier getallen (%s)" % str(keuzes))
			waar(keuzes.has("Kn%d" % goed), w2 + ": het goede getal staat erbij")
			if k == 0:
				var voor := beeld(SPEL)
				_druk(_foute_keuze(goed))
				gelijk(int(_stand().get("missers", 0)), 1, w2 + ": de misser is geteld")
				gelijk(int(_stand().get("kaart", -1)), 0, w2 + ": dezelfde kaart")
				waar(is_sip(gast), w2 + ": het dier is teleurgesteld")
				waar(mis_wolk(KAART, gast), w2 + ": Nog een keer")
				gelijk(_kaart_tekst("Kolom/Hulp"), "", w2 + ": geen hulpregel")
				gelijk(int(State.s["sterren"]), sterren, w2 + ": een misser kost niets en geeft niets")
				if bord != null:
					waar(not bord.punten_zichtbaar(), w2 + ": de misser toont geen punten")
					gelijk(bord.rijtjes_op_bordje(), 1 if band >= 5 else 0, w2 + ": geen rijtjes geschoven")
				await _wacht(Ui.MIS_PAUZE + 0.25)
				niets_erbij(voor, beeld(SPEL), w2)
				gelijk(str(_strook()), str(keuzes), w2 + ": dezelfde vier getallen")
			_druk("Kn%d" % goed)
			if k + 1 < kaarten.size():
				gelijk(int(State.s["sterren"]), sterren, w2 + ": nog geen ster na de eerste kaart")
				gelijk(int(_stand().get("kaart", -1)), k + 1, w2 + ": door naar de volgende kaart")
				if bord != null:
					if band == 4:
						waar(bord.punten_zichtbaar(), w2 + ": nu de punten per vakje")
					if band >= 5:
						gelijk(bord.rijtjes_op_bordje(), int(b["rijtjes"]), w2 + ": de rijtjes op het bordje")
						var rest: Array = []
						for c in b["vakken"]:
							rest.append(int(c) - int(b["rijtjes"]))
						gelijk(bord.in_vakken(), rest, w2 + ": de rest blijft in de vakjes")
				await _wacht(Spel.TUSSEN_S + 0.25)
		gelijk(str(_stand().get("stap", "")), "af", wat + ": klaar")
		gelijk(int(State.s["sterren"]), sterren + 1, wat + ": één ster voor het meedoen")
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, wat + ": één keer geteld voor het niveau")
		gelijk(int((sig.back() as Dictionary)["g"]), 0, wat + ": niet de eerste keer goed")
		if bord != null:
			gelijk(bord.score(), int(b["totaal"]), wat + ": de score op de rozet")
		await _wacht(Spel.AF_S + 0.3)
		gelijk(Games.actief(), "", wat + ": het spel sluit zichzelf")
		waar(not World.decor_plek(RUST, KAMER).is_empty(), wat + ": de bak rust weer")
		_af()

## Reload between the two cards: the same board, the second card, what the
## first right answer showed still shown; the JSON floats are numbers again.
func test_herladen_tussen_de_kaarten() -> void:
	for band in [4, 5]:
		_op()
		_wereld(4 if band == 4 else 7, band)
		waar(Games.start(SPEL), "band %d: start" % band)
		var b := _beurt()
		_druk("Kn%d" % int(Beurt.kaart(b, 0)["goed"]))
		Games.stop()
		State.s = JSON.parse_string(JSON.stringify(State.s))
		waar(Games.start(SPEL), "band %d: weer open" % band)
		gelijk(_beurt(), b, "band %d: dezelfde bak" % band)
		gelijk(int(_stand().get("kaart", -1)), 1, "band %d: de tweede kaart" % band)
		gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(Beurt.kaart(b, 1)), "band %d: de tweede vraag" % band)
		var bord := _bord()
		if bord != null:
			if band == 4:
				waar(bord.punten_zichtbaar(), "band 4: de punten staan er nog")
			else:
				gelijk(bord.rijtjes_op_bordje(), int(b["rijtjes"]), "band 5: de rijtjes liggen er nog")
		_druk("Kn%d" % int(Beurt.kaart(b, 1)["goed"]))
		gelijk(str(_stand().get("stap", "")), "af", "band %d: klaar" % band)
		_af()

func test_zonder_gasten() -> void:
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	gelijk(_strook().size(), 0, "geen vraag")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en dicht")
	_af()

# ------------------------------------------------------------- vier schermen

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
		waar(dbg.has(BORD), "%s: het bord staat er" % str(maat))
		if dbg.has(BORD):
			var b: Rect2 = dbg[BORD]["rect"]
			waar(b.size.x >= Spel.BORD_MIN - 0.5, "%s: het bord is groot (%s)" % [str(maat), str(b)])
			var gast := str(_stand().get("gast", ""))
			var dier := World.vlak_van_dier(gast)
			if dier.size.x > 0.0:
				waar(not b.has_point(dier.get_center()),
					"%s: het dier staat niet achter het bord (%s, %s)" % [str(maat), str(b), str(dier)])
			var bak := World.vlak_van(Spel.MODEL, Spel.BAK_X, Spel.BAK_Z, 0.0)
			if bak.size.x > 0.0:
				waar(not b.has_point(bak.get_center()),
					"%s: de bak staat niet achter het bord (%s, %s)" % [str(maat), str(b), str(bak)])
			for id in [KAART, STROOK]:
				if dbg.has(id):
					var andere: Rect2 = dbg[id]["rect"]
					var snij := b.intersection(andere)
					waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
						"%s: het bord ligt niet over %s (%s, %s)" % [str(maat), id, str(b), str(andere)])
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

# ------------------------------------------------------------- R1, R2

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

## R1 with the REAL Rekenwacht: per band a small and a large hotel, with and
## without a miss; only answer taps, the rest runs by itself.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [3, 3, false], [1, 4, false], [6, 4, true], [7, 5, true],
			[8, 5, false]]:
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
		for k in (b["kaarten"] as Array).size():
			var goed := int(Beurt.kaart(b, k)["goed"])
			if mis and k == 0:
				_tel("reken")
				_druk(_foute_keuze(goed))
				await _wacht(Ui.MIS_PAUZE + 0.25)
			_tel("reken")
			_druk("Kn%d" % goed)
			if k + 1 < (b["kaarten"] as Array).size():
				await _wacht(Spel.TUSSEN_S + 0.25)
		gelijk(str(_stand().get("stap", "")), "af", "%s: klaar" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("sjoel " + wat, _teller, va_b)
		_af()

## R2: a missed question comes back UNCHANGED after a new day, another band,
## a guest less and the animal on the game bar; after ⬅ Terug (stop) too.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var regel := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	var speler := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != speler:
			ander = str(gasten[i]["id"])
			break
	_druk(_foute_keuze(int(Beurt.kaart(b, 0)["goed"])))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["terug", "Hotel.morgen", "een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"terug":
				pass
			"Hotel.morgen":
				Hotel.morgen()
			"een nieuwe dag":
				State.s["dag"] = int(State.s["dag"]) + 1
				World.zet_dag(int(State.s["dag"]))
			"een andere band":
				groep3()
				State.s["kunnen"] = 2
				gelijk(State.band(), 3, "nu groep 3")
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			_:
				State.s["speler"] = ander
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde bak" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(str(_strook()), str(keuzes), "%s: dezelfde vier getallen" % stap)
		gelijk(int(State.s["sterren"]) >= 0, true, stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier speelt, dezelfde bak")
	_druk("Kn%d" % int(Beurt.kaart(b, 0)["goed"]))
	await _wacht(Spel.TUSSEN_S + 0.25)
	_druk("Kn%d" % int(Beurt.kaart(b, 1)["goed"]))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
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


## Blind check 2026-12-11 (blocker): the right answer may not be learnt from its
## PLACE on the strip.  The strip built as the game screen builds it (`spreid`,
## the card's own seed, `min` 1, the plafond): over N = 1..8 × 60 days per band
## each of the four places holds the right answer in 15–35 % of the cards.
## Review 2026-12-13 adds: per CARD, and the strip never holds goed − 10, goed
## and goed + 10 together (the middle of three numbers with the same last digit
## would be the answer), and where three share the answer's last digit the
## answer is not mostly the middle one.
func test_de_plek_van_het_goede_antwoord_wisselt() -> void:
	for band in [4, 5]:
		for k in 2:
			var plek := [0, 0, 0, 0]
			var totaal := 0
			var beide := 0
			var trio := 0
			var midden := 0
			for n in range(1, 9):
				for dag in range(1, 61):
					var b := Beurt.maak(n, band, dag)
					var goed := int(Beurt.kaart(b, k)["goed"])
					var vier := _vier(b, k)
					plek[vier.find(goed)] += 1
					totaal += 1
					if vier.has(goed - 10) and vier.has(goed + 10):
						beide += 1
					var zelfde: Array = vier.filter(func(v): return int(v) % 10 == goed % 10)
					if zelfde.size() >= 3:
						trio += 1
						if goed != zelfde.min() and goed != zelfde.max():
							midden += 1
			var wat := "groep %d kaart %d" % [band, k]
			for i in 4:
				var deel: float = 100.0 * int(plek[i]) / totaal
				waar(deel >= 15.0 and deel <= 35.0, "%s: plek %d heeft %.1f %% (%s)" % [wat, i + 1, deel, str(plek)])
			print("  sjoel %s: plek %s, ±10 samen %d, drie gelijke eindcijfers %d (midden goed %d)" % [
				wat, str(plek), beide, trio, midden])
			gelijk(beide, 0, wat + ": nooit goed − 10, goed en goed + 10 samen")
			# a rule "tap the middle one" pays off on at most 5 % of the cards, or
			# is no better than a coin
			waar(midden <= totaal * 0.05 or float(midden) / trio <= 0.55,
				"%s: drie met hetzelfde eindcijfer — het middelste is %d van %d keer goed" % [wat, midden, trio])

## The four numbers the card of `k` shows, built as `spel.gd` builds them.
func _vier(b: Dictionary, k: int) -> Array[int]:
	var kaart: Dictionary = b["kaarten"][k]
	var goed := int(kaart["goed"])
	var zaad: int = (hash(KAART) % 100003) + int(b["dag"]) * 17 + k * 7 + int(b["nr"]) * 3
	return Afleiders.vier(goed, zaad, {"min": 1, "max": Beurt.plafond(goed),
		"liever": kaart["liever"], "spreid": true})

## Review 2026-12-13: the strip ON THE SCREEN is the spread one (the test above
## builds it itself and could not see a lost `spreid`) — both cards, both bands.
func test_de_echte_strook_is_de_gespreide() -> void:
	for geval in [[2, 4, 3], [6, 4, 11], [7, 5, 5], [8, 5, 17]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var dag: int = geval[2]
		_op()
		_wereld(n, band, dag)
		waar(Games.start(SPEL), "het spel start")
		var b := _beurt()
		for k in (b["kaarten"] as Array).size():
			var wat := "groep %d N %d dag %d kaart %d" % [band, n, dag, k]
			var verwacht: Array[String] = []
			for g in _vier(b, k):
				verwacht.append("Kn%d" % g)
			gelijk(_strook(), verwacht, wat + ": de strook op het scherm")
			_druk("Kn%d" % int(Beurt.kaart(b, k)["goed"]))
			if k + 1 < (b["kaarten"] as Array).size():
				await _wacht(Spel.TUSSEN_S + 0.25)
		_af()

## Review 2026-12-13 (rule 4, no reading): groep 5 shows what "a row" is — the
## plate's discs carry 2 3 4 1, one row is outlined across the gates, the
## bubble stays while the rows card is open (also after a miss); after card 1
## the points of what is left stand under the gates.
func test_groep_5_toont_wat_een_rijtje_is() -> void:
	_op()
	_wereld(7, 5)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var bord := _bord()
	waar(bord != null, "het bord")
	if bord == null:
		_af()
		return
	waar(bord.voorbeeld_rij(), "één rijtje omlijnd over de vier vakjes")
	gelijk(bord.pillen(), [], "nog geen punten onder de vakjes")
	waar(Hits.spot(Spel.REGEL_ID) != null, "de regel staat erbij")
	_druk(_foute_keuze(int(Beurt.kaart(b, 0)["goed"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	waar(Hits.spot(Spel.REGEL_ID) != null, "na een misser staat de regel er nog")
	waar(bord.voorbeeld_rij(), "en het omlijnde rijtje")
	_druk("Kn%d" % int(Beurt.kaart(b, 0)["goed"]))
	waar(Hits.spot(Spel.REGEL_ID) == null, "na het goede antwoord gaat de regel weg")
	waar(not bord.voorbeeld_rij(), "de rijtjes liggen nu op het bordje")
	var s := int(b["rijtjes"])
	var verwacht: Array = []
	for i in 4:
		verwacht.append((int(b["vakken"][i]) - s) * int(Beurt.WAARDEN[i]))
	gelijk(bord.pillen(), verwacht, "de punten van wat er over is")
	var som := s * Beurt.RIJTJE
	for p in verwacht:
		som += int(p)
	gelijk(som, int(b["totaal"]), "bordje + de punten onder de vakjes = de score")
	_af()

## Review 2026-12-13: the sjoelbak in the room shows every disc of the turn,
## so the room and the large board never tell two numbers.
func test_de_bak_in_de_kamer_telt_als_het_bord() -> void:
	for vakken in [[7, 3, 10, 2], [0, 5, 6, 1], [10, 10, 10, 10]]:
		var vox: Array = SjoelModellen.bak({"vakken": vakken, "terug": 2})
		var per := [0, 0, 0, 0]
		for v in vox:
			var dv: Dictionary = v
			if Color(dv["k"]) != SjoelModellen.SCHIJF or int(dv["z"]) > -9:
				continue
			per[floori(float(int(dv["x"]) + 8) / 4.0)] += 1
		gelijk(per, vakken, "elke schijf ligt in zijn vakje: %s" % str(vakken))
		for v in vox:
			var dv: Dictionary = v
			waar(int(dv["x"]) >= -9 and int(dv["x"]) <= 9 and int(dv["z"]) >= -20 and int(dv["z"]) <= 20,
				"binnen de claim: %s" % str(dv))
			if int(dv["x"]) < -9 or int(dv["x"]) > 9 or int(dv["z"]) < -20 or int(dv["z"]) > 20:
				break

## Blind check 2026-12-11 (major): band 5 never asks for ONE row — the plate shows
## "een rijtje is 20", so a one-row card would ask for the number on the plate.
func test_groep_5_vraagt_minstens_twee_rijtjes() -> void:
	for n in range(1, 9):
		# review 2026-12-13: at N = 1 and 2 card 1 was 40 every turn
		var antwoorden := {}
		for dag in range(1, 61):
			antwoorden[int(Beurt.kaart(Beurt.maak(n, 5, dag), 0)["goed"])] = true
		waar(antwoorden.size() >= 2, "N %d: kaart 1 heeft %d verschillende antwoorden in 60 dagen (%s)" % [
			n, antwoorden.size(), str(antwoorden.keys())])
		for dag in range(1, 61):
			var b := Beurt.maak(n, 5, dag)
			waar(int(b["rijtjes"]) >= 2, "N %d dag %d: %d rijtjes" % [n, dag, int(b["rijtjes"])])
			waar(int(Beurt.kaart(b, 0)["goed"]) != Beurt.RIJTJE, "N %d dag %d: niet het getal van het bordje" % [n, dag])
			gelijk(Beurt.rijtjes_in(b["vakken"]), int(b["rijtjes"]), "N %d dag %d: de rijtjes kloppen" % [n, dag])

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

func test_staand_is_de_bak_breed_en_het_dier_te_zien() -> void:
	for maat in STAANDE:
		await _staand_op(maat)
		for band in [4, 5]:
			var wat := "%s groep %d" % [str(maat), band]
			waar(await _staand_beurt(5 if band == 4 else 7, band), "%s: het spel start" % wat)
			_keur_staand(BORD, str(_stand().get("gast", "")), wat)
			var bord := _bord()
			if bord != null:
				waar(bord.is_breed(), "%s: de brede bak (%s)" % [wat, str(bord.size)])
				# in the corner beside the bak a disc was 10 (8 in groep 5) across
				waar(bord.schijf_straal() * 2.0 >= 17.0, "%s: een schijf is te tellen (%.1f)" % [wat, bord.schijf_straal() * 2.0])
				var d := bord.indeling()
				for naam in d:
					if naam == "bordje" and band == 4:
						continue
					waar(Rect2(Vector2.ZERO, bord.size).encloses((d[naam] as Rect2).grow(-0.5)), "%s: %s past op het bord" % [wat, naam])
				waar(not (d["baan"] as Rect2).grow(-0.5).intersects(d["bordje"]) or band == 4, "%s: het bordje ligt naast de losse schijven" % wat)
		await _staand_af()
