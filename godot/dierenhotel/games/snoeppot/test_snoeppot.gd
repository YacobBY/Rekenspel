extends Proef
## snoeppot — De snoeppot op de balie van de receptie, headless.
##
## The pure turn logic of `beurt.gd` for every band, every number of guests and
## many turns; the large view (`SnoeppotGlas`) through its public getters; the
## jar's voxel model; and whole turns driven the way a child drives them: an
## answer is a `pressed` on a button of the real strip under the card.

const SPEL := "snoeppot"
const KAMER := "receptie"
const KAART := "sp_som"
const STROOK := "sp_som_keuzes"
const GLAS := "sp_glas"
const TAG := "sp_tal"
const LEEG := "sp_leeg"
const POT := "sp_pot"
const RUST := "rust_sp_pot"
const Beurt := preload("res://games/snoeppot/beurt.gd")
const Spel := preload("res://games/snoeppot/spel.gd")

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
## cap so the band really is the band the test asks for (groep 3 lowers the
## band floor for this test, `groep3()`).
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
			State.vloer = State.BAND_MIN    # an earlier case of this test may have lowered it
		gelijk(State.band(), band, "de band is %d bij %d gasten" % [band, n])
	return uit

## A grown hotel (groep 5 comes at seven guests): every bed place in both
## guest rooms has its bed, so every guest sleeps in one and nobody is left
## standing in the lobby — the hotel a child really has by then.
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

## The rooms back to the furniture of the save the test started from.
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

## What the buttons of the strip say, in order.
func _strook_teksten() -> Array[String]:
	var uit: Array[String] = []
	var strook := _knoop(STROOK)
	var rij := strook.get_node_or_null("Rij") if strook != null else null
	if rij == null:
		return uit
	for k in rij.get_children():
		uit.append(Proef._wat_er_staat(k as Control) if k is Control else str(k.name))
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

func _glas() -> SnoeppotGlas:
	return _knoop(GLAS) as SnoeppotGlas

## The turn the running game asks, as the game itself rebuilt it.
func _beurt() -> Dictionary:
	var spel := _spel()
	return spel.beurt() if spel != null else {}

func _wacht(s: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	await boom.create_timer(s).timeout

func _knopnamen(b: Dictionary) -> Array[String]:
	var uit: Array[String] = []
	for g in (b["keuzes"] as Array):
		uit.append("Kn%d" % int(g))
	return uit

func _foute_keuze(goed: int) -> String:
	for k in _strook():
		if k != "Kn%d" % goed:
			return k
	return ""

func _zin_ok(zin: String) -> bool:
	var woorden := zin.strip_edges().split(" ", false)
	return woorden.size() <= 8 and zin.length() <= 40

# ------------------------------------------------------------- het rekenen

## The three examples of the design (§A5), on the exact ladders.
func test_de_voorbeelden_uit_het_ontwerp() -> void:
	gelijk(Beurt.ladder(10, 1), [5, 10, 20, 40], "groep 3: echt 11 → 5 / 10 / 20 / 40")
	gelijk(Beurt.ladder(40, 1), [20, 40, 80, 160], "groep 4: echt 43 → 20 / 40 / 80 / 160")
	gelijk(Beurt.ladder(300, 2), [75, 150, 300, 600], "groep 5: echt 317 → 75 / 150 / 300 / 600")
	gelijk(Beurt.dichtst([5, 10, 20, 40], 11), 10, "11 ligt het dichtst bij 10")
	gelijk(Beurt.dichtst([20, 40, 80, 160], 43), 40, "43 ligt het dichtst bij 40")
	gelijk(Beurt.dichtst([75, 150, 300, 600], 317), 300, "317 ligt het dichtst bij 300")
	gelijk(Beurt.ladder(30, 2), [], "geen halve snoepjes: 30 / 4 is geen heel getal")
	gelijk(Beurt.maat(4), {"soort": "beker", "inhoud": 10}, "groep 4: een bekertje van 10")
	gelijk(Beurt.maat(5), {"soort": "zak", "inhoud": 100}, "groep 5: een zakje van 100")
	gelijk(Beurt.maat(3), {"soort": "bakje", "inhoud": 5}, "groep 3: een bakje van 5")
	# the scale rule T = k·N + r with concrete numbers
	for nr in 6:
		var b4 := Beurt.maak(4, 4, nr, Beurt.ZAAD + 2)
		gelijk(int(b4["goed"]), 40, "groep 4, vier gasten: 10 · 4 = 40")
		waar(int(b4["echt"]) >= 41 and int(b4["echt"]) <= 49, "groep 4: echt 41 … 49 (%d)" % int(b4["echt"]))
		var b5 := Beurt.maak(5, 6, nr, Beurt.ZAAD + 2)
		gelijk(int(b5["goed"]), 300, "groep 5, zes gasten: 50 · 6 = 300")
		waar(int(b5["echt"]) >= 301 and int(b5["echt"]) <= 330, "groep 5: echt 301 … 330 (%d)" % int(b5["echt"]))
		var b3 := Beurt.maak(3, 2, nr, Beurt.ZAAD + 2)
		gelijk(int(b3["goed"]), 10, "groep 3, twee gasten: 5 · 2 = 10")
		waar(int(b3["echt"]) >= 11 and int(b3["echt"]) <= 12, "groep 3: echt 11 … 12 (%d)" % int(b3["echt"]))
		gelijk(int(b3["inhoud"]), 5, "groep 3: het bakje van 5 staat ernaast")

## Every band, 1..8 guests, twelve turns, three seeds: four numbers each twice
## the one before, smallest first, the right one among them and the ONLY one
## nearest to the real number (with a clear margin), the right one on every
## place of the strip somewhere, both jar shapes, every number in the font.
func test_elke_beurt_heeft_een_eerlijk_beste_antwoord() -> void:
	var plekken := {3: {}, 4: {}, 5: {}}
	var vormen := {}
	for band in [3, 4, 5]:
		for n in range(1, 9):
			for nr in 12:
				for zaad in [Beurt.ZAAD, Beurt.ZAAD + 1, Beurt.ZAAD + 2]:
					var b := Beurt.maak(band, n, nr, zaad)
					var wat := "groep %d, N %d, beurt %d, zaad %d" % [band, n, nr, zaad]
					var k: Array = b["keuzes"]
					var goed := int(b["goed"])
					var echt := int(b["echt"])
					gelijk(k.size(), 4, wat + ": vier getallen")
					gelijk(goed, Beurt.per(band) * n, wat + ": goed = k · N")
					gelijk(echt, goed + int(b["rest"]), wat + ": echt = k · N + r")
					waar(int(b["rest"]) >= 1 and int(b["rest"]) <= Beurt.rest_max(band, n), wat + ": r past")
					waar(echt * 4 <= goed * 5, wat + ": echt hooguit 1,25 · goed (%d, %d)" % [echt, goed])
					for i in range(1, k.size()):
						gelijk(int(k[i]), int(k[i - 1]) * 2, wat + ": elk getal ×2 (%s)" % str(k))
					waar(k.has(goed), wat + ": het goede getal staat erbij (%s)" % str(k))
					gelijk(k.find(goed), int(b["plek"]), wat + ": op zijn plek")
					gelijk(Beurt.dichtst(k, echt), goed, wat + ": %d ligt het dichtst bij %d (%s)" % [echt, goed, str(k)])
					# the next-best is clearly further: at least half of goed
					for g in k:
						if int(g) != goed:
							waar(2 * (absi(int(g) - echt) - absi(goed - echt)) >= goed,
								wat + ": %d ligt duidelijk verder dan %d" % [int(g), goed])
					waar(int(k[0]) >= 1, wat + ": geen nul of minder")
					waar(int(k[3]) <= int(Beurt.PLAFOND[band]), wat + ": onder het plafond (%s)" % str(k))
					waar(Beurt.keur(b, goed), wat + ": het goede antwoord keurt")
					waar(not Beurt.keur(b, echt), wat + ": het precieze getal is niet de keuze")
					(plekken[band] as Dictionary)[int(b["plek"])] = true
					vormen[str(b["vorm"])] = true
					for g in k:
						gelijk(Ui.mist_tekens("%s %d" % [Beurt.ICOON, int(g)]).size(), 0, wat + ": %d in de letters" % int(g))
	for band in [4, 5]:
		for p in 4:
			waar((plekken[band] as Dictionary).has(p), "groep %d: het goede getal staat ook eens op plek %d" % [band, p + 1])
	waar(vormen.has("hoog") and vormen.has("breed"), "de pot is hoog en breed (%s)" % str(vormen.keys()))

## THE DAY RULE (2026-12-11): concrete turns per band with k from the day.
func test_de_dagregel_met_echte_getallen() -> void:
	var b4 := Beurt.maak(4, 5, 0, Beurt.ZAAD + 2, 16)
	gelijk(int(b4["goed"]), 80, "groep 4, vijf gasten, 16 per gast: 16 · 5 = 80")
	waar(int(b4["echt"]) >= 81 and int(b4["echt"]) <= 89, "groep 4: echt 81 … 89 (%d)" % int(b4["echt"]))
	gelijk(Beurt.ladder(80, 2), [20, 40, 80, 160], "groep 4: 85 → 20 / 40 / 80 / 160")
	var b4b := Beurt.maak(4, 8, 0, Beurt.ZAAD + 2, 25)
	gelijk(int(b4b["goed"]), 200, "groep 4, acht gasten, 25 per gast = 200")
	waar((b4b["keuzes"] as Array).has(200) and int((b4b["keuzes"] as Array)[3]) <= 400, "groep 4: 200 op een ladder tot 400")
	var b5 := Beurt.maak(5, 4, 0, Beurt.ZAAD + 2, 60)
	gelijk(int(b5["goed"]), 240, "groep 5, vier gasten, 60 per gast: 60 · 4 = 240")
	waar(int(b5["echt"]) >= 241 and int(b5["echt"]) <= 270, "groep 5: echt 241 … 270 (%d)" % int(b5["echt"]))
	gelijk(Beurt.ladder(240, 3), [30, 60, 120, 240], "groep 5: 255 → 30 / 60 / 120 / 240")
	gelijk(Beurt.per_kandidaten(3, 4), [5], "groep 3 (de vloer) houdt k = 5")
	# a turn without k is the OLD rule: the same jar as before the day rule
	gelijk(int(Beurt.maak(4, 5, 0, Beurt.ZAAD + 2)["goed"]), 50, "zonder k: de oude regel 10 · 5")
	gelijk(int(Beurt.maak(5, 6, 0, Beurt.ZAAD + 2)["goed"]), 300, "zonder k: de oude regel 50 · 6")

## N = 2, 5, 8 over 30 days, per band: k in the band's range (groep 5 always
## above groep 4), R = k·N in the jar, the answer varies with the day, exactly
## one nearest, the ×2 ladder within 1000, R on at least two places (the nap
## can move it), the "slips" are the other rungs: half, double, four times.
func test_de_dagregel_over_dertig_dagen() -> void:
	for band in [4, 5]:
		var bereik: Array = Beurt.K_BEREIK[band]
		for n in [2, 5, 8]:
			var antwoorden := {}
			var plekken := {}
			for dag in range(1, 31):
				var zaad := Beurt.ZAAD + dag
				var k := Beurt.per_van_dag(band, n, zaad, 0)
				var wat := "groep %d, N %d, dag %d" % [band, n, dag]
				waar(k >= int(bereik[0]) and k <= int(bereik[1]), wat + ": k %d in %s" % [k, str(bereik)])
				var b := Beurt.maak(band, n, 0, zaad, k)
				var goed := int(b["goed"])
				var echt := int(b["echt"])
				var kz: Array = b["keuzes"]
				gelijk(goed, k * n, wat + ": goed = k · N")
				waar(goed <= int(Beurt.R_MAX[band]), wat + ": %d past in de pot" % goed)
				if band == 5:
					waar(goed > 25 * n, wat + ": groep 5 boven elke groep 4 (%d)" % goed)
				waar(echt > goed and echt * 4 <= goed * 5, wat + ": echt %d tussen goed en 1,25 · goed" % echt)
				gelijk(kz.size(), 4, wat + ": vier getallen")
				for i in range(1, 4):
					gelijk(int(kz[i]), int(kz[i - 1]) * 2, wat + ": ×2 (%s)" % str(kz))
				waar(int(kz[0]) >= 1 and int(kz[3]) <= 1000, wat + ": 1 … 1000 (%s)" % str(kz))
				waar(int(kz[3]) <= int(Beurt.PLAFOND_DAG[band]), wat + ": onder het plafond (%s)" % str(kz))
				var dichtst := 0
				for g in kz:
					if absi(int(g) - echt) == absi(goed - echt):
						dichtst += 1
					elif int(g) != goed:
						waar(2 * (absi(int(g) - echt) - absi(goed - echt)) >= goed, wat + ": %d duidelijk verder" % int(g))
				gelijk(dichtst, 1, wat + ": precies één antwoord het dichtst bij (%s, echt %d)" % [str(kz), echt])
				gelijk(Beurt.dichtst(kz, echt), goed, wat + ": goed ligt het dichtst bij")
				waar((b["plekken"] as Array).size() >= 2, wat + ": goed kan op twee plekken staan")
				for g in kz:
					gelijk(Ui.mist_tekens("%s %d" % [Beurt.ICOON, int(g)]).size(), 0, wat + ": %d in de letters" % int(g))
				gelijk(b, Beurt.maak(band, n, 0, zaad, k), wat + ": hetzelfde zaad, dezelfde beurt")
				antwoorden[goed] = true
				plekken[int(b["plek"])] = true
			print("[dagregel] groep %d N %d: %d antwoorden %s" % [band, n, antwoorden.size(), str(antwoorden.keys())])
			waar(antwoorden.size() >= 3, "groep %d, N %d: het antwoord hangt aan de dag (%s)" % [band, n,
				str(antwoorden.keys())])
			waar(plekken.size() >= 2, "groep %d, N %d: goed staat op meer plekken (%s)" % [band, n, str(plekken.keys())])

## R2 across the change of rule: a turn saved BEFORE the day rule (no `per` in
## `stand`) with a miss comes back unchanged — the old k, the old jar, the same
## strip — and only the next turn uses the day rule.
func test_een_oude_open_vraag_blijft_de_oude() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	var oud := {"gast": str(gasten[0]["id"]), "dag": 2, "N": 5, "band": 4, "nr": 0,
		"zaad": Beurt.ZAAD + 2, "stap": "som", "missers": 1, "ster": 0}
	State.spel_data(SPEL)["stand"] = JSON.parse_string(JSON.stringify(oud))
	var verwacht := Beurt.maak(4, 5, 0, Beurt.ZAAD + 2)
	gelijk(int(verwacht["goed"]), 50, "de oude regel: 10 · 5 = 50")
	waar(Games.start(SPEL), "het spel start met de oude vraag")
	gelijk(_beurt(), verwacht, "dezelfde pot als voor de dagregel")
	gelijk(_strook(), _knopnamen(verwacht), "dezelfde vier getallen in dezelfde volgorde")
	gelijk(int(_stand().get("per", -1)), 0, "de oude beurt krijgt geen k van de dag")
	Games.stop()
	waar(Games.start(SPEL), "herladen")
	gelijk(_beurt(), verwacht, "na herladen nog steeds de oude pot")
	_druk("Kn50")
	gelijk(str(_stand().get("stap", "")), "af", "50 is goed")
	Games.stop()
	waar(Games.start(SPEL), "de volgende beurt")
	var k := int(_stand().get("per", 0))
	waar(k >= 10 and k <= 25, "de volgende beurt heeft een k van de dag (%d)" % k)
	gelijk(int(_beurt()["goed"]), k * 5, "en goed = k · N")
	_af()

func test_dezelfde_argumenten_dezelfde_beurt() -> void:
	var a := Beurt.maak(4, 3, 5, Beurt.ZAAD + 9)
	var b := Beurt.maak(4, 3, 5, Beurt.ZAAD + 9)
	gelijk(a, b, "dezelfde argumenten geven dezelfde beurt")
	# another day is another jar: over a week the shape changes at least once
	var vormen := {}
	for dag in range(1, 8):
		vormen[str(Beurt.maak(4, 3, 0, Beurt.ZAAD + dag)["vorm"])] = true
	gelijk(vormen.size(), 2, "in een week is de pot hoog en breed")

func test_de_snoepjes_liggen_in_rijen_van_tien() -> void:
	gelijk(Beurt.rijen(43, 4), {"blokken": 0, "rijen": 4, "los": 3}, "43: vier rijen van tien en 3")
	gelijk(Beurt.rijen(317, 5), {"blokken": 3, "rijen": 1, "los": 7}, "317: drie blokken van honderd, een rij en 7")
	gelijk(Beurt.rijen(11, 3), {"blokken": 0, "rijen": 1, "los": 1}, "11: een rij van tien en 1")
	gelijk(Beurt.rijen(130, 4), {"blokken": 0, "rijen": 13, "los": 0}, "groep 4 krijgt geen blokken")

# -------------------------------------------------------------- aanmelding

## The directory scan finds the game; it lives in the receptie, its button
## hangs on the resting jar on the desk, it brings its own model, and its task
## card is short.
func test_de_definitie_in_de_receptie() -> void:
	waar(Games.lijst().has(SPEL), "de mapscan vindt de snoeppot")
	var d := Games.definitie(SPEL)
	gelijk(str(d.get("naam", "")), "De snoeppot", "de naam")
	gelijk(str(d.get("kamer", "")), KAMER, "het spel staat in de receptie")
	gelijk(d.get("stub", true), false, "geen stub")
	waar(not bool(d.get("vrij", false)), "een rekenspel, geen vrij spel")
	var hs: Dictionary = d.get("hotspot", {})
	gelijk(str(hs.get("obj", "")), RUST, "de knop hangt aan de pot")
	gelijk(str(hs.get("rust", "")), RUST, "aan de rustende pot")
	gelijk(str(hs.get("icoon", "")), Beurt.ICOON, "pictogram")
	gelijk(str(hs.get("label", "")), Beurt.T_KNOP, "pictogram én woord")
	waar((d.get("modellen", {}) as Dictionary).has(Spel.MODEL), "het potmodel wordt aangemeld")
	waar(Art.heeft_model(Spel.MODEL), "en Art kent het")
	var rust: Array = d.get("rust", [])
	gelijk(rust.size(), 1, "één rustspul: de pot")
	gelijk(str((rust[0] as Dictionary).get("id", "")), RUST, "met het id van de knop")
	gelijk(float((rust[0] as Dictionary).get("y", 0.0)), Spel.POT_Y, "op het blad van de balie")
	var taak: Dictionary = d.get("taak", {})
	gelijk(str(taak.get("id", "")), SPEL, "taak id")
	gelijk(str(taak.get("kamer", "")), KAMER, "het briefje zegt: in de receptie")
	waar(Ui.keur_taak(SPEL, str(taak.get("tekst", ""))), "het briefje heeft ≤ 6 woorden")
	var unlock: Callable = d["unlock"]
	waar(not unlock.call(0, 4), "zonder gasten niet")
	waar(unlock.call(1, 4), "vanaf de eerste gast")

## The jar stands on the desk top, between the bell and the till, clear of
## both, in all its shapes; it bakes at every scale.
func test_de_pot_staat_op_de_balie() -> void:
	var r := Rooms.get_kamer(KAMER)
	var balie: Dictionary = r.balie
	for params in [{}, {"vorm": "hoog"}, {"vorm": "breed"}, {"vorm": "hoog", "om": true},
			{"vorm": "breed", "om": true}]:
		var v: Array = SnoeppotModellen.pot(params)
		waar(v.size() > 30, "%s: de pot heeft voxels (%d)" % [str(params), v.size()])
		var x0 := 999
		var x1 := -999
		var z0 := 999
		var z1 := -999
		var hoog := 0
		for vox in v:
			x0 = mini(x0, int(vox["x"]))
			x1 = maxi(x1, int(vox["x"]))
			z0 = mini(z0, int(vox["z"]))
			z1 = maxi(z1, int(vox["z"]))
			hoog = maxi(hoog, int(vox["y"]))
			waar(int(vox["y"]) >= 0, "%s: niets onder het blad" % str(params))
		var wx0 := Spel.POT_X + x0
		var wx1 := Spel.POT_X + x1
		waar(wx0 > 39.0 and wx1 < 55.0, "%s: tussen de bel (x 33…39) en de kassa (x 55…65): %d … %d"
			% [str(params), int(wx0), int(wx1)])
		waar(Spel.POT_Z + z0 >= float(balie["z0"]) and Spel.POT_Z + z1 <= float(balie["z1"]),
			"%s: op het blad (z %d … %d)" % [str(params), int(Spel.POT_Z + z0), int(Spel.POT_Z + z1)])
		waar(hoog <= 14, "%s: niet hoger dan een gast (%d)" % [str(params), hoog])
		for g in [2, 3, 4]:
			var p = Art.plaat(Spel.MODEL, g, params)
			waar(p != null and p.w > 0 and p.h > 0, "%s: bakt op g=%d" % [str(params), g])
	waar(Spel.POT_Y == 14.0, "het blad van de balie is 14 hoog")

# ------------------------------------------------------------- het glas

## The large view shows exactly the candies of the turn in the jar, the
## measure with exactly its number, and after pouring the rows of ten.
func test_het_glas_toont_de_pot_en_de_maat() -> void:
	for geval in [[3, 2], [4, 1], [4, 4], [4, 8], [5, 1], [5, 6], [5, 8]]:
		for nr in 4:
			var b := Beurt.maak(geval[0], geval[1], nr, Beurt.ZAAD + 5)
			var wat := "groep %d, N %d, beurt %d (%s, echt %d)" % [geval[0], geval[1], nr, b["vorm"], b["echt"]]
			var glas := SnoeppotGlas.new()
			var verhouding := SnoeppotGlas.verhouding(b)
			waar(verhouding > 0.3 and verhouding < 4.0, wat + ": een redelijke vorm (%.2f)" % verhouding)
			glas.meet = func() -> Vector2: return Vector2(420.0, floorf(420.0 / verhouding))
			glas.zet(b)
			gelijk(glas.aantal_in_pot(), int(b["echt"]), wat + ": elk snoepje zit in de pot")
			gelijk(glas.aantal_in_maat(), int(b["inhoud"]), wat + ": de maat is precies vol")
			gelijk(glas.maat_soort(), str(b["maat"]), wat + ": de maat van de groep")
			gelijk(glas.pot_vorm(), str(b["vorm"]), wat + ": de vorm van de dag")
			waar(not glas.gestort(), wat + ": nog niet uitgestort")
			var v := glas.vlakken()
			var binnen := Rect2(Vector2.ZERO, glas.size).grow(1.0)
			waar(binnen.encloses(v["glas"]), wat + ": de pot binnen de rand")
			waar(binnen.encloses(v["maat"]), wat + ": de maat binnen de rand")
			waar(not (v["glas"] as Rect2).intersects(v["maat"]), wat + ": pot en maat los van elkaar")
			gelijk(int(v["rijen"]), int(b["echt"]), wat + ": voor elk snoepje een plek in de rijen")
			var rj := glas.rijen()
			gelijk(int(rj["blokken"]) * 100 + int(rj["rijen"]) * 10 + int(rj["los"]), int(b["echt"]),
				wat + ": blokken, rijen en los samen")
			glas.stort()
			waar(glas.gestort(), wat + ": uitgestort (headless meteen)")
			var rp := glas.rij_plekken()
			var c2: float = rp["cel"]
			var cellen := SnoeppotGlas.cellen(b)
			var cel := minf(glas.size.x / cellen.x, glas.size.y / cellen.y)
			waar(c2 >= cel * 0.45, wat + ": de rijen zijn te zien (%.1f, een snoepje in de pot %.1f)" % [c2, cel])
			var maat: Rect2 = v["maat"]
			for p in (rp["punten"] as Array):
				var q: Vector2 = p
				waar(binnen.has_point(q), wat + ": elk snoepje in de rijen ligt binnen de rand (%s)" % str(q))
				waar(not maat.grow(c2 * 0.4).has_point(q), wat + ": geen snoepje in de rijen ligt op de maat")
			glas.free()

func test_het_glas_is_geen_knop() -> void:
	var glas := SnoeppotGlas.new()
	gelijk(glas.mouse_filter, Control.MOUSE_FILTER_IGNORE, "een tik gaat erdoorheen")
	glas.meet = func() -> Vector2: return Vector2(300.0, 180.0)
	gelijk(glas.inhoud_maat(), Vector2(300.0, 180.0), "Hits vraagt de maat aan het spel")
	glas.free()

# ------------------------------------------------------------- de zinnen

## Every sentence the child reads fits the card rules (HOTEL.md §9), every
## character is in the font subset, and it is never "raden".
func test_elke_zin_past() -> void:
	if Ui.thema == null or Ui.thema.default_font == null:
		Ui._bouw_thema(17)
	waar(Ui.keur_regel(SPEL, Beurt.T_VRAAG), "past: %s" % Beurt.T_VRAAG)
	var heel := "%s %s" % [Beurt.ICOON, Beurt.T_VRAAG]
	waar(_zin_ok(heel), "past met pictogram: %s" % heel)
	gelijk(heel, "🍬 Hoeveel snoepjes zijn het ongeveer?", "de zin van het ontwerp, letterlijk")
	waar(Ui.keur_taak(SPEL, Beurt.T_TAAK), "het briefje: %s" % Beurt.T_TAAK)
	var alles: Array = [Beurt.ICOON, Beurt.T_VRAAG, Beurt.T_KNOP, Beurt.T_TAAK, Beurt.T_LEEG,
		Beurt.T_STROOK, "🛏", "0123456789"]
	for zin in alles:
		gelijk(Ui.mist_tekens(str(zin)).size(), 0, "elk teken staat in de fontsubset: %s" % zin)
		waar(not str(zin).to_lower().contains("raad") and not str(zin).to_lower().contains("gok"),
			"nooit raden of gokken: %s" % zin)

# ------------------------------------------------------------ een hele beurt

## A whole turn per band through the real strip: the animal stands at the desk,
## the view shows the jar and the measure, the card asks; one wrong number first
## — the animal sulks, nothing tips, no number, the same four come back — then
## the right one: one star, the jar tips, the rows, ONLY THEN the number tag,
## every guest in the receptie bites, the adaptive signal, and it closes.
func test_een_beurt_per_band() -> void:
	for geval in [[2, 3], [4, 4], [7, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		_op()
		_wereld(n, band)
		# a guest who waits at the desk too: he gets a candy as well
		var ander := str((State.s["gasten"][n - 1] as Dictionary)["id"])
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "band %d: het spel start" % band)
		gelijk(World.kamer_nu(), KAMER, "band %d: de camera staat in de receptie" % band)
		waar(not World.decor_plek(POT, KAMER).is_empty(), "band %d: de pot staat op de balie" % band)
		waar(World.decor_plek(RUST, KAMER).is_empty(), "band %d: de rustende pot is weg" % band)
		gelijk(str(_stand().get("stap", "")), "som", "band %d: de vraag" % band)
		var b := _beurt()
		var k_dag := Beurt.per_van_dag(band, n, Beurt.ZAAD + 2, 0)
		gelijk(int(_stand().get("per", 0)), k_dag, "band %d: de beurt bewaart haar k van de dag" % band)
		gelijk(b, Beurt.maak(band, n, 0, Beurt.ZAAD + 2, k_dag), "band %d: de beurt komt uit het zaad" % band)
		gelijk(int(b["goed"]), k_dag * n, "band %d: goed = k · N" % band)
		gelijk(str((World.decor_plek(POT, KAMER).get("params", {}) as Dictionary).get("vorm", "")),
			str(b["vorm"]), "band %d: de pot heeft de vorm van de dag" % band)
		var gast := str(_stand().get("gast", ""))
		if ander == gast:
			ander = str((State.s["gasten"][0] as Dictionary)["id"])
		var dg = World.dier(gast)
		waar(dg != null and dg.kamer == KAMER, "band %d: het dier van de beurt is in de receptie" % band)
		if dg != null:
			waar(absf(dg.x - Spel.GAST_X) + absf(dg.z - Spel.GAST_Z) <= 3.0, "band %d: voor de balie" % band)
		World.zet(ander, KAMER, 90.0, 60.0, {})
		gelijk(Games.speler(), gast, "band %d: de spelbalk toont het dier" % band)
		gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b), "band %d: de vraag op de kaart" % band)
		gelijk(_kaart_tekst("Kolom/Rij/Som"), "", "band %d: geen som: de pot is de som" % band)
		var glas := _glas()
		waar(glas != null, "band %d: de pot staat groot in beeld" % band)
		if glas != null:
			gelijk(glas.aantal_in_pot(), int(b["echt"]), "band %d: alle snoepjes in de pot" % band)
			gelijk(glas.aantal_in_maat(), int(b["inhoud"]), "band %d: de maat ernaast" % band)
			waar(not glas.gestort(), "band %d: nog niet uitgestort" % band)
		var keuzes := _strook()
		var goed := int(b["goed"])
		gelijk(keuzes, _knopnamen(b), "band %d: de vier getallen, klein naar groot (%s)" % [band, str(keuzes)])
		waar(Hits.spot(TAG) == null, "band %d: het precieze getal staat er nog niet" % band)
		# one miss: the animal sulks, nothing else changes
		var voor := beeld(SPEL)
		_druk(_foute_keuze(goed))
		gelijk(str(_stand().get("stap", "")), "som", "band %d: een misser, dezelfde vraag" % band)
		gelijk(int(_stand().get("missers", 0)), 1, "band %d: de misser is geteld" % band)
		waar(is_sip(gast), "band %d: het dier is teleurgesteld" % band)
		waar(mis_wolk(KAART, gast), "band %d: 🔄 Nog een keer" % band)
		gelijk(_kaart_tekst("Kolom/Hulp"), "", "band %d: geen hulpregel" % band)
		gelijk(int(State.s["sterren"]), sterren, "band %d: een misser kost niets en geeft niets" % band)
		waar(not State.ster_gehad(SPEL), "band %d: geen ster en geen vinkje na een misser" % band)
		await _wacht(Ui.MIS_PAUZE + 0.25)
		niets_erbij(voor, beeld(SPEL), "band %d" % band)
		gelijk(_strook(), keuzes, "band %d: dezelfde vier getallen in dezelfde volgorde" % band)
		waar(Hits.spot(TAG) == null, "band %d: na een misser geen getal" % band)
		if glas != null:
			waar(not glas.gestort(), "band %d: de pot gaat niet om na een misser" % band)
		gelijk(bool((World.decor_plek(POT, KAMER).get("params", {}) as Dictionary).get("om", false)), false,
			"band %d: de pot op de balie staat nog" % band)
		# the right one
		var hoor := Snd.luister(func() -> void: _druk("Kn%d" % goed))
		waar(hoor.has("ja"), "band %d: het klopt, hoorbaar (%s)" % [band, str(hoor)])
		gelijk(str(_stand().get("stap", "")), "af", "band %d: goed geschat" % band)
		gelijk(int(State.s["sterren"]), sterren + 1, "band %d: één ster voor het meedoen" % band)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "band %d: één keer geteld voor het niveau" % band)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "band %d: niet de eerste keer goed" % band)
		gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 1, "band %d: de volgende beurt is een andere" % band)
		gelijk(_kaart_tekst("Kolom/Rij/Som"), str(goed), "band %d: de schatting blijft op de kaart" % band)
		if glas != null:
			waar(glas.gestort(), "band %d: de snoepjes liggen in rijen" % band)
		waar(bool((World.decor_plek(POT, KAMER).get("params", {}) as Dictionary).get("om", false)),
			"band %d: de pot op de balie ligt om" % band)
		await _wacht(Spel.TAG_S + 0.15)
		var tag := Hits.spot(TAG)
		waar(tag != null, "band %d: nu pas het precieze getal" % band)
		if tag != null:
			var staat := Proef._wat_er_staat(tag.knoop as Control)
			waar(staat.begins_with(str(int(b["echt"])) + " "), "band %d: het echte aantal (%s)" % [band, staat])
		for id in [gast, ander]:
			var d = World.dier(id)
			waar(d != null and str(d.pose) in ["hap1", "hap2", "rust"] and str(d.staat) in ["pose", "blij"],
				"band %d: %s krijgt een snoepje (%s, %s)" % [band, id, d.pose if d else "-", d.staat if d else "-"])
		await _wacht(Spel.HAP_S * Spel.HAPPEN + Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", "band %d: het spel sluit zichzelf" % band)
		waar(not World.decor_plek(RUST, KAMER).is_empty(), "band %d: de pot rust weer op de balie" % band)
		_af()

## First time right: the adaptive signal says so.  The star is paid once a
## day; a second turn the same day still asks, ticks and counts.
func test_meteen_goed_en_een_tweede_beurt() -> void:
	_op()
	_wereld(4, 4)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var eerste := str(_stand().get("gast", ""))
	_druk("Kn%d" % int(b["goed"]))
	var sig: Array = State.s["signaal"]
	gelijk(int((sig.back() as Dictionary)["g"]), 1, "meteen goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	await _wacht(Spel.TAG_S + Spel.HAP_S * Spel.HAPPEN + Spel.AF_S + 0.5)
	gelijk(Games.actief(), "", "dicht")
	waar(Games.start(SPEL), "nog een keer")
	var tweede := str(_stand().get("gast", ""))
	waar(tweede != eerste, "nu komt een ander dier (%s, %s)" % [eerste, tweede])
	var nu = World.dier(tweede)
	waar(nu != null and absf(nu.x - Spel.GAST_X) + absf(nu.z - Spel.GAST_Z) <= 3.0,
		"%s staat bij de pot" % tweede)
	var d = World.dier(eerste)
	if d != null and d.kamer == KAMER:
		waar(absf(d.x - Spel.GAST_X) + absf(d.z - Spel.GAST_Z) >= 2.0,
			"%s staat niet op dezelfde plek (%s, %s)" % [eerste, d.x, d.z])
	var b2 := _beurt()
	gelijk(int(b2["beurt_nr"]), 1, "de tweede beurt")
	_druk("Kn%d" % int(b2["goed"]))
	gelijk(int(State.s["sterren"]), sterren + 1, "geen tweede ster op één dag")
	gelijk(str(_stand().get("stap", "")), "af", "maar wel goed geschat")
	_af()

## A reload in the middle of a question shows the same jar and asks the same
## question with the same four numbers in the same order; floats from the JSON
## are numbers again; the next day is another jar.
func test_herladen_toont_dezelfde_pot() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var keuzes := _strook()
	var teksten := _strook_teksten()
	_druk(_foute_keuze(int(b["goed"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	gelijk(str(_stand().get("stap", "")), "som", "de vraag is bewaard")
	gelijk(int(_stand().get("missers", 0)), 1, "met zijn misser")
	var tekst := JSON.stringify(State.s)
	var terug = JSON.parse_string(tekst)
	waar(typeof(terug) == TYPE_DICTIONARY, "de opslag is JSON")
	State.s["spel"] = (terug as Dictionary).get("spel", State.s.get("spel", {}))
	gelijk(typeof(_stand().get("N", 0)), TYPE_FLOAT, "na JSON is N een kommagetal")
	waar(Games.start(SPEL), "opnieuw gestart")
	gelijk(typeof(_stand()["N"]), TYPE_INT, "N is weer een geheel getal")
	gelijk(_beurt(), b, "dezelfde beurt")
	gelijk(_kaart_tekst("Kolom/Regel"), Beurt.zin(b), "dezelfde vraag")
	gelijk(_strook(), keuzes, "dezelfde vier getallen in dezelfde volgorde")
	gelijk(_strook_teksten(), teksten, "met dezelfde woorden")
	var glas := _glas()
	waar(glas != null and glas.aantal_in_pot() == int(b["echt"]) and not glas.gestort(),
		"dezelfde volle pot")
	gelijk(int(_stand().get("missers", 0)), 1, "de misser telt nog mee")
	_druk("Kn%d" % int(b["goed"]))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed geschat")
	Games.stop()
	State.s["dag"] = 3
	waar(Games.start(SPEL), "de volgende dag")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	gelijk(int(_stand().get("zaad", 0)), Beurt.ZAAD + 3, "met de pot van vandaag")
	_af()

## Nobody with a bed: the jar says there are no guests yet and closes.
func test_zonder_gasten() -> void:
	_op()
	State.nieuw_spel()
	State.s["gasten"] = []
	World.sync([])
	waar(Games.start(SPEL), "het spel start")
	waar(_knoop(LEEG) != null, "het wolkje zegt dat er nog geen gasten zijn")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en het spel sluit zichzelf")
	_af()

## The resting jar stands on the desk while nobody plays and the entry hangs
## ON it; a turn takes it away and puts its own there; afterwards it rests
## again.  Without a guest there is no jar and no entry.
func test_de_rustende_pot() -> void:
	_op()
	State.nieuw_spel()
	State.s["gasten"] = []
	World.sync([])
	World.naar(KAMER)
	Games.hersteek()
	waar(World.decor_plek(RUST, KAMER).is_empty(), "zonder gasten staat er geen pot")
	_wereld(3, 4)
	World.naar(KAMER)
	Games.hersteek()
	var rust := World.decor_plek(RUST, KAMER)
	waar(not rust.is_empty(), "de pot staat op de balie als er niet gespeeld wordt")
	gelijk(float(rust.get("x", 0)), Spel.POT_X, "op zijn plek")
	gelijk(float(rust.get("hoog", 0)), Spel.POT_Y, "op het blad")
	var knop := Hits.spot("spel_" + SPEL)
	waar(knop != null, "de knop hangt in de receptie")
	if knop != null:
		gelijk(knop.obj, RUST, "aan de pot")
	waar(Games.start(SPEL), "het spel start")
	waar(World.decor_plek(RUST, KAMER).is_empty(), "het rustspul gaat weg")
	waar(not World.decor_plek(POT, KAMER).is_empty(), "de eigen pot staat er")
	Games.stop()
	waar(World.decor_plek(POT, KAMER).is_empty(), "na het spel is de eigen pot weg")
	waar(not World.decor_plek(RUST, KAMER).is_empty(), "en rust de pot er weer")
	_af()

# ------------------------------------------------------- op vier schermen

## The real shell on the four screens: every element of the game is inside the
## frame and finds a real place, the view stands clear of the card and its
## strip, and neither the animal of the turn nor the jar hides behind it.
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
			gelijk(State.alle_bedden().size() >= (8 if band == 5 else 4), true, "%s: genoeg bedden" % str(maat))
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
			var dbg := Hits.debug()
			for id in [KAART, STROOK, GLAS]:
				if dbg.has(id):
					print("[probe] snoeppot ", wat, " ", id, " rect=", dbg[id]["rect"], " krap=",
						dbg[id]["krap"], " op=", dbg[id].get("op", ""), " balk=", Ui.balk_aan(),
						" kader=", kader.size)
			if dbg.has(STROOK) and bool(dbg[STROOK]["krap"]):
				for id in dbg.keys():
					print("[probe] snoeppot krap ", wat, " ", id, " ", dbg[id]["rect"], " vlak=", dbg[id]["vlak"],
						" laag=", dbg[id]["laag"], " prio=", Hits.spot(id).prio if Hits.spot(id) else -1)
			waar(dbg.has(GLAS), "%s: de pot staat groot in beeld" % wat)
			if dbg.has(GLAS):
				var g: Rect2 = dbg[GLAS]["rect"]
				waar(maxf(g.size.x, g.size.y) >= Spel.GLAS_MIN - 0.5, "%s: het glas is groot (%s)" % [wat, str(g)])
				var gast := str(_stand().get("gast", ""))
				var dier := World.vlak_van_dier(gast)
				if dier.size.x > 0.0:
					waar(not g.has_point(dier.get_center()),
						"%s: het dier staat niet achter het glas (%s, %s)" % [wat, str(g), str(dier)])
				var pot := World.vlak_van(Spel.MODEL, Spel.POT_X, Spel.POT_Z, Spel.POT_Y,
					World.decor_plek(POT, KAMER).get("params", {}))
				# upright (`Ui.staand`, 2026-12-22) the view shows the jar itself in the
				# large and may stand over the desk; the animal stays free (above)
				if pot.size.x > 0.0 and not Ui.staand():
					waar(not g.has_point(pot.get_center()),
						"%s: de pot op de balie staat niet achter het glas (%s, %s)" % [wat, str(g), str(pot)])
				for id in [KAART, STROOK]:
					if dbg.has(id):
						var andere: Rect2 = dbg[id]["rect"]
						var snij := g.intersection(andere)
						waar(snij.size.x <= 0.5 or snij.size.y <= 0.5,
							"%s: het glas ligt niet over %s (%s, %s)" % [wat, id, str(g), str(andere)])
				var gl := _glas()
				if gl != null:
					# a candy is big enough to see: at least 4 frame units
					var c := SnoeppotGlas.cellen(_beurt())
					var cel := minf(g.size.x / c.x, g.size.y / c.y)
					print("[probe] snoeppot cel ", wat, " vorm=", gl.pot_vorm(), " echt=", int(_beurt()["echt"]),
						" glas=", g.size, " cel=", snappedf(cel, 0.1))
					waar(cel >= 4.0, "%s: een snoepje is te zien (%.1f)" % [wat, cel])
			# right: the view stays where it stood while the animal moves on
			_druk("Kn%d" % int(_beurt()["goed"]))
			for _f in 4:
				await boom.process_frame
			var voor: Rect2 = Hits.debug()[GLAS]["rect"] if Hits.debug().has(GLAS) else Rect2()
			World.zet(str(_stand().get("gast", "")), KAMER, 96.0, 96.0, {})
			World.vuil()
			for _f in 4:
				await boom.process_frame
			var na: Rect2 = Hits.debug()[GLAS]["rect"] if Hits.debug().has(GLAS) else Rect2()
			waar(voor.size.x > 0.0 and voor.is_equal_approx(na),
				"%s: het glas blijft staan na het goede antwoord (%s, %s)" % [wat, str(voor), str(na)])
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

## The lobby with every game of the receptie unlocked (Sleutels, Boek and the
## jar) on the four screens: the jar's entry button finds a real place inside
## the frame, it is a tap target, it hangs by its jar (one band, one column,
## unless the bands round it were full), and no button of the lobby covers
## another or stands on a thing.
func test_de_ingang_past_in_de_volle_receptie() -> void:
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
		_wereld(5, 4)
		State.s["munten"] = 20
		Hotel.start()
		World.naar(KAMER)
		Games.hersteek()
		for _f in 6:
			await boom.process_frame
		var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
		var dbg := Hits.debug()
		var wat := "receptie %s" % str(maat)
		for moet in ["spel_" + SPEL, "spel_sleutels", "spel_meubels", "bel", "prikbord"]:
			waar(dbg.has(moet), "%s: %s staat er (%s)" % [wat, moet, str(dbg.keys())])
		var id := "spel_" + SPEL
		if dbg.has(id):
			var d: Dictionary = dbg[id]
			var r: Rect2 = d["rect"]
			var vlak: Rect2 = d["vlak"]
			waar(not bool(d["krap"]), "%s: de snoeppot vond een echte plek" % wat)
			waar(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: een tikdoel (%s)" % [wat, str(r)])
			waar(vlak.size.x > 0.0, "%s: de knop kent zijn pot" % wat)
			if not bool(d.get("gestapeld", false)):
				var gat := maxf(0.0, maxf(vlak.position.y - r.end.y, r.position.y - vlak.end.y))
				waar(gat <= Hits.RIJ + 0.01, "%s: bij zijn pot (%.0f)" % [wat, gat])
				waar(absf(r.get_center().x - vlak.get_center().x) <= vlak.size.x + Hits.KOL + 0.01,
					"%s: naast zijn pot (%.0f)" % [wat, absf(r.get_center().x - vlak.get_center().x)])
			print("[probe] snoeppot ingang ", wat, " rect=", r, " pot=", vlak,
				" gestapeld=", d.get("gestapeld", false))
		_keur_alles(kader.size, wat)
		Ui.naamplaten_leeg()
		Hits.wis_alles()
		vp.queue_free()
		await boom.process_frame
		Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

## Every spot of the game: inside the frame, never `krap`, and a real tap target.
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

## Every spot of the lobby (the `tests/test_hits.gd` rule): inside the frame,
## a real place, no button on any thing, no two elements over each other.
func _keur_alles(kader: Vector2, wat: String) -> void:
	var dbg := Hits.debug()
	var ids: Array = dbg.keys()
	for i in ids.size():
		var a: Dictionary = dbg[ids[i]]
		var ra: Rect2 = a["rect"]
		waar(ra.position.x >= -0.01 and ra.position.y >= -0.01
			and ra.end.x <= kader.x + 0.01 and ra.end.y <= kader.y + 0.01,
			"%s: %s binnen het kader %s" % [wat, ids[i], str(kader)])
		waar(not a["krap"], "%s: %s vond een echte plek" % [wat, ids[i]])
		if int(a["laag"]) != Hits.Laag.VAST:
			for j in ids.size():
				var v: Rect2 = dbg[ids[j]]["vlak"]
				if v.size.x <= 0.0:
					continue
				if str(a.get("op", "")) == "aan" and v.is_equal_approx(a["vlak"]):
					continue
				if str(a.get("deurplek", "")) != "" and str(ids[j]).begins_with(Ui.PLAAT):
					continue
				var snij := ra.intersection(v)
				gelijk(maxf(0.0, snij.size.x) * maxf(0.0, snij.size.y), 0.0,
					"%s: %s dekt voorwerp van %s" % [wat, ids[i], ids[j]])
		for j in range(i + 1, ids.size()):
			var rb: Rect2 = dbg[ids[j]]["rect"]
			var s2 := ra.intersection(rb)
			gelijk(maxf(0.0, s2.size.x) * maxf(0.0, s2.size.y), 0.0,
				"%s: %s en %s overlappen" % [wat, ids[i], ids[j]])

# ------------------------------------------- rekenen eerst (R1, R2)

var _teller := {"reken": 0, "spel": 0}

## Every tap the test performs, labelled the way R1 counts it: an answer on a
## maths strip is "reken", everything else "spel".
func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

## R1 (owner: "rekenen moet minstens 50% van de interactie zijn"): in a whole
## turn — from the start, the entry tap not counted — the maths taps outnumber
## everything else by at least one, in every group and for a small and a large
## hotel.  A turn at the jar needs one tap: the answer on the strip (a miss is a
## maths tap too); the pouring, the number and the candies play by themselves.
func test_rekenaandeel() -> void:
	alleen_spellen([SPEL])
	for geval in [[1, 3, true], [3, 3, false], [1, 4, false], [4, 4, true], [6, 4, false],
			[7, 5, true], [8, 5, false]]:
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
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat er" % wat)
		if mis:
			_tel("reken")
			_druk(_foute_keuze(int(b["goed"])))
			gelijk(str(_stand().get("stap", "")), "som", "%s: een misser rondt niets af" % wat)
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk("Kn%d" % int(b["goed"]))
		gelijk(str(_stand().get("stap", "")), "af", "%s: het goede antwoord rondt af" % wat)
		await _wacht(Spel.TAG_S + Spel.HAP_S * Spel.HAPPEN + Spel.AF_S + 0.4)
		gelijk(Games.actief(), "", "%s: het spel sloot zichzelf, zonder tik" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("snoeppot " + wat, _teller, va_b)
		_af()

## R2: a question that was answered wrong comes back UNCHANGED after any exit —
## ⬅ Terug, a new day, another band, another hotel size, the animal on the game
## bar — until it is answered right; only then is the next turn new.  And
## nothing is won before it: no star, no ticked task, no number.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var regel := _kaart_tekst("Kolom/Regel")
	var keuzes := _strook()
	var teksten := _strook_teksten()
	var wie := str(_stand().get("gast", ""))
	var ander := ""
	for i in 4:
		if str(gasten[i]["id"]) != wie:
			ander = str(gasten[i]["id"])
			break
	_druk(_foute_keuze(int(b["goed"])))
	gelijk(int(_stand().get("missers", 0)), 1, "een misser")
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"een nieuwe dag":
				State.s["dag"] = 3
				World.zet_dag(3)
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
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat nog open" % stap)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: met zijn misser" % stap)
		gelijk(_beurt(), b, "%s: dezelfde pot" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(_strook(), keuzes, "%s: dezelfde vier getallen" % stap)
		gelijk(_strook_teksten(), teksten, "%s: in dezelfde volgorde, met dezelfde woorden" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
		waar(Hits.spot(TAG) == null, "%s: nog geen getal" % stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier schat, dezelfde pot")
	_druk("Kn%d" % int(b["goed"]))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	gelijk(int(_stand().get("dag", -1)), int(State.s["dag"]), "van vandaag")
	_af()

# ------------------------------------------- VA: de echte Rekenwacht (R1)

## Next to the in-test counter, the REAL classifier.  Every turn starts from a
## fresh Rekenwacht with half a budget (so a right answer has room to pay
## back); after the turn `Reken.beurt()` must hold R1 by itself, agree with the
## counter tap for tap, and show that a right answer paid back (`Reken.goed`
## fired once and the budget rose over the turn).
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
	gelijk(int(b["goed"]), 1, "%s: Reken.goed() vuurde precies één keer" % wat)
	waar(Reken.budget() > budget_voor, "%s: het budget steeg (%d -> %d)" % [wat, budget_voor,
		Reken.budget()])

## After a nap against guessing (`ui/dutje.gd`, owner 2026-11-19: "1 na dutje")
## the same jar comes back with the right number on another rung of the ladder:
## the four numbers differ, the right one is among them and still the nearest,
## and building the card again (a reload) gives that same new strip.
func test_na_een_dutje_een_andere_ladder() -> void:
	_op()
	_wereld(4, 4)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var voor := _strook_teksten()
	Games.stop()
	Ui.dutje.wissels[KAART] = {"n": 1, "gezien": []}
	waar(Games.start(SPEL), "het spel start opnieuw, na een dutje")
	var na := _strook_teksten()
	waar(na != voor, "een andere strook (%s, was %s)" % [str(na), str(voor)])
	gelijk(na.size(), 4, "vier getallen")
	var getallen: Array = []
	for naam in _strook():
		getallen.append(int(str(naam).trim_prefix("K").trim_prefix("n")))
	waar(getallen.has(int(b["goed"])), "het goede getal staat erop")
	gelijk(Beurt.dichtst(getallen, int(b["echt"])), int(b["goed"]), "en ligt nog steeds het dichtst bij")
	Games.stop()
	waar(Games.start(SPEL), "nog een keer gebouwd (herladen)")
	gelijk(_strook_teksten(), na, "dezelfde nieuwe strook")
	Ui.dutje.wissels = {}
	_af()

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

## Upright the view has the whole room part but the animal's corner: every candy
## of every jar is 8 units or more (493 of them, eight guests), in groep 4 it is
## 12; the animal is whole, and after the right answer the exact number stands in
## the view itself.
func test_staand_de_pot_is_groot() -> void:
	for maat in STAAND:
		await _staand_op(maat, 4, 4)
		var spel := _spel()
		var wie := str(_stand()["gast"])
		var dier := World.vlak_van_dier(wie)
		waar(_in_de_kamer(dier), "%s: het dier staat heel in beeld (%s)" % [str(maat), str(dier)])
		var b_was: Dictionary = spel.B
		for band in [4, 5]:
			for n in range(1, 9):
				for nr in 6:
					spel.B = Beurt.maak(band, n, nr, Beurt.ZAAD + nr,
						Beurt.per_van_dag(band, n, Beurt.ZAAD + nr, nr))
					var plek: Dictionary = spel._glas_plek()
					var m: Vector2 = plek["maat"]
					var r := Rect2(plek["mid"] - m * 0.5, m)
					var c := SnoeppotGlas.cellen(spel.B)
					var cel := minf(m.x / c.x, m.y / c.y)
					var wat := "%s groep %d N=%d nr %d (%d, %s)" % [str(maat), band, n, nr, int(spel.B["echt"]), str(spel.B["vorm"])]
					waar(cel >= (12.0 if band == 4 else 8.0), "%s: een snoepje is %.1f breed" % [wat, cel])
					waar(_in_de_kamer(r) and not r.intersects(dier), "%s: het glas dekt het dier niet (%s)" % [wat, str(r)])
		spel.B = b_was
		waar(_druk("Kn%d" % int(_beurt()["goed"])), "%s: het goede getal" % str(maat))
		await _wacht(Spel.TAG_S + 0.5)
		var glas := _glas()
		waar(glas != null and glas.getal == int(_beurt()["echt"]), "%s: het precieze getal staat bij de rijen" % str(maat))
		waar(Hits.spot(TAG) == null, "%s: en niet nog eens op de balie" % str(maat))
		if glas != null:
			var cel := glas._cel()
			var vak := glas.getal_vak(cel)
			for p in (glas.rij_plekken()["punten"] as Array):
				waar(not vak.has_point(p), "%s: het getal ligt niet op een snoepje" % str(maat))
		await _staand_af()
