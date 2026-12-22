extends Proef
## wip — De wip in de speelzaal, headless.
##
## Phase 1: the pure turn logic of `beurt.gd` for every band, every number of
## guests and sixty days — the concrete numbers per band, determinism, the
## scale rule, exactly one right answer on the strip, plausible slips and every
## child sentence against the text rules (HOTEL.md §9).

const Beurt := preload("res://games/wip/beurt.gd")
const Spel := preload("res://games/wip/spel.gd")

const SPEL := "wip"
const KAMER := "speelzaal"
const KAART := "wip_som"
const STROOK := "wip_som_keuzes"
const WIP := "wip_plank"
const RUST := "rust_wip"
const TAG_L := "wip_tag_l"
const TAG_R := "wip_tag_r"
const LEEG := "wip_leeg"

const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

# ------------------------------------------------------------------ helpers

func _alle(band: int) -> Array:
	var uit: Array = []
	for n in range(1, 9):
		for dag in range(1, 61):
			uit.append(Beurt.maak(n, band, dag))
	return uit

# ------------------------------------------------------------------ the numbers

## End of groep 4: four bags of 7 kilo against an animal of 19: `28 = 19 + __`
## crosses the ten; the slips sit below and above the 9.
func test_groep4_voorbeeld() -> void:
	var t: Dictionary = Beurt.maak(4, 4, 2)
	gelijk(str(t["soort"]), "plus", "groep 4 is plus")
	gelijk(str(t["som"]), "4 × 7 = 19 + __", "de somregel")
	gelijk(int(t["goed"]), 9, "28 − 19")
	waar((t["keuzes"] as Array).has(9), "de strook heeft het antwoord")
	waar(t["liever"].has(28), "het totaal links is een slip")
	waar(Beurt.gelijk(t, 9), "met 9 hangt de wip recht")
	waar(not Beurt.gelijk(t, 19), "19 (het geleende tiental vergeten) is fout")
	var g: Dictionary = Beurt.maak(8, 4, 1)
	gelijk(str(g["som"]), "8 × 7 = 29 + __", "grote N")
	gelijk(int(g["goed"]), 27, "56 − 29")
	waar((g["keuzes"] as Array).has(27), "de strook bij N 8 heeft het antwoord")

## Groep 5: both sides a product, or a bigger gap across the ten.
func test_groep5_voorbeelden() -> void:
	var k: Dictionary = Beurt.maak(4, 5, 2)
	gelijk(str(k["soort"]), "keer", "groep 5 keer")
	gelijk(str(k["som"]), "5 × 8 = 4 × __", "beide kanten een product")
	gelijk(int(k["goed"]), 10, "40 : 4")
	waar((k["keuzes"] as Array).has(10), "de strook keer heeft het antwoord")
	var k2: Dictionary = Beurt.maak(1, 5, 1)
	gelijk(str(k2["som"]), "4 × 9 = 3 × __", "keer bij N 1")
	gelijk(int(k2["goed"]), 12, "36 : 3")
	waar(k2["liever"].has(10), "optellend compenseren (9 + 1) staat erbij")
	waar(k2["liever"].has(36), "het totaal links staat erbij")
	var p: Dictionary = Beurt.maak(8, 5, 1)
	gelijk(str(p["soort"]), "plus", "groep 5 plus")
	gelijk(str(p["som"]), "9 × 9 = 58 + __", "een groter gat")
	gelijk(int(p["goed"]), 23, "81 − 58")

## Groep 3 (only the floor): repeated adding, no kilo, at most 20.
func test_groep3_voorbeeld() -> void:
	groep3()
	var t: Dictionary = Beurt.maak(4, 3, 2)
	gelijk(str(t["som"]), "2 + 2 + 2 + 2 = 7 + __", "groep 3 telt op")
	gelijk(int(t["goed"]), 1, "8 − 7")
	gelijk(str(t["regel"]), Beurt.T_VRAAG3, "geen kilo in groep 3")
	gelijk(Beurt.tag(3, 7), "7", "geen kg op het etiket")
	gelijk(Beurt.tag(4, 7), "7 kg", "kg vanaf groep 4")

# ------------------------------------------------------------------ rules

func test_vast_per_n_groep_en_dag() -> void:
	for b in [3, 4, 5]:
		for n in range(1, 9):
			for dag in [1, 2, 7, 33, 60]:
				gelijk(Beurt.maak(n, b, dag), Beurt.maak(n, b, dag), "vast b%d n%d d%d" % [b, n, dag])
				gelijk(Beurt.maak(n, b, dag, 2), Beurt.maak(n, b, dag, 2), "vast b%d n%d d%d beurt 3" % [b, n, dag])
	waar(Beurt.maak(4, 4, 2) != Beurt.maak(4, 4, 3), "een andere dag, een andere wip")

## Review 2026-12-11 (major 2): the sum came from N, band and day only, so the
## second turn of a day was the first one again — answered from memory, a fast
## "first try right" for the band and a refilled free-play budget.  Now the
## turn of the day is in the seed: the next turn is (nearly always) another sum.
func test_een_tweede_beurt_op_een_dag_is_een_andere_som() -> void:
	for b in [4, 5]:
		var anders := 0
		var totaal := 0
		for n in range(1, 9):
			for dag in range(1, 31):
				var een: Dictionary = Beurt.maak(n, b, dag, 0)
				var twee: Dictionary = Beurt.maak(n, b, dag, 1)
				gelijk(int(twee["nr"]), 1, "het nummer staat in de beurt")
				totaal += 1
				if str(een["som"]) != str(twee["som"]):
					anders += 1
		waar(anders * 10 >= totaal * 9, "groep %d: beurt 2 is een andere som (%d van %d)" % [b, anders, totaal])

## Review 2026-12-11 (major 1): one sentence for two readings.  Plus asks what
## goes ON, keer asks for ONE blue bag; the left total is then a real slip.
func test_de_vraag_zegt_welk_getal() -> void:
	for b in [4, 5]:
		for t in _alle(b):
			if str(t["soort"]) == "keer":
				gelijk(str(t["regel"]), Beurt.T_VRAAG_KEER, "keer: één zak " + str(t["som"]))
			else:
				gelijk(str(t["regel"]), Beurt.T_VRAAG, "plus: wat erbij moet " + str(t["som"]))
	gelijk(Beurt.vraag(Beurt.maak(4, 4, 2)), "⚖️ Hoeveel kilo moet erbij?", "groep 4, letterlijk")
	gelijk(Beurt.vraag(Beurt.maak(4, 5, 2)), "⚖️ Hoeveel kilo weegt één blauwe zak?", "groep 5 keer, letterlijk")
	for zin in [Beurt.T_VRAAG, Beurt.T_VRAAG_KEER, Beurt.T_VRAAG3]:
		waar(not zin.contains("gelijk"), "niet meer \"maakt de wip gelijk\": %s" % zin)

## Review 2026-12-11 (major 3): one "7 kg" over a heap of four bags said "left
## weighs 7".  The tags say each side as the sum does.
func test_de_etiketten_zeggen_de_som() -> void:
	gelijk(Beurt.tag_links(Beurt.maak(4, 4, 2)), "4 × 7 kg", "groep 4 links")
	gelijk(Beurt.tag_rechts(Beurt.maak(4, 4, 2), false), "19 kg", "groep 4 rechts")
	gelijk(Beurt.tag_rechts(Beurt.maak(4, 4, 2), true), "19 kg + 9 kg", "groep 4 rechts, goed")
	gelijk(Beurt.tag_links(Beurt.maak(4, 5, 2)), "5 × 8 kg", "groep 5 keer links")
	gelijk(Beurt.tag_rechts(Beurt.maak(4, 5, 2), false), "4 × ? kg", "groep 5 keer rechts")
	gelijk(Beurt.tag_rechts(Beurt.maak(4, 5, 2), true), "4 × 10 kg", "groep 5 keer rechts, goed")
	groep3()
	gelijk(Beurt.tag_links(Beurt.maak(4, 3, 2)), "2 + 2 + 2 + 2", "groep 3 links: optellen")
	gelijk(Beurt.tag_rechts(Beurt.maak(4, 3, 2), false), "7", "groep 3 rechts")
	for b in [3, 4, 5]:
		for t in _alle(b):
			var links := Beurt.tag_links(t)
			waar(links.contains(str(int(t["links_kg"]))), "het gewicht per zak: " + links)
			if b >= 4:
				waar(links.begins_with("%d × " % int(t["links_aantal"])), "het aantal zakken: " + links)
			gelijk(Ui.mist_tekens(links), [], "tekens: " + links)
			gelijk(Ui.mist_tekens(Beurt.tag_rechts(t, false)), [], "tekens: " + Beurt.tag_rechts(t, false))
			if str(t["soort"]) == "keer":
				waar(not Beurt.tag_rechts(t, false).contains(Beurt.T_KG % int(t["goed"])),
					"rechts staat het antwoord niet: " + Beurt.tag_rechts(t, false))

## The scale rule: the left side grows with the hotel.
func test_schaalregel() -> void:
	for n in range(1, 9):
		for dag in [1, 2, 3]:
			gelijk(int(Beurt.maak(n, 4, dag)["links_aantal"]), clampi(n, 3, 8), "groep 4 m bij N %d" % n)
			gelijk(int(Beurt.maak(n, 5, dag)["links_aantal"]), clampi(n + 1, 4, 9), "groep 5 m bij N %d" % n)

func test_bereik_groep4() -> void:
	var kruis := 0
	var alle := _alle(4)
	for t in alle:
		var naam := str(t["som"])
		gelijk(str(t["soort"]), "plus", naam)
		waar(int(t["links_kg"]) >= 6 and int(t["links_kg"]) <= 9, "tafels 6–9 " + naam)
		gelijk(int(t["links"]), int(t["links_aantal"]) * int(t["links_kg"]), "links " + naam)
		waar(int(t["links"]) <= 100, "≤ 100 " + naam)
		waar(int(t["goed"]) >= 4 and int(t["goed"]) <= 29, "gat 4–29 " + naam)
		waar(int(t["rechts_kg"]) >= 5, "het dier weegt minstens 5 " + naam)
		waar(int(t["rechts_kg"]) % 10 != 0 and int(t["goed"]) % 10 != 0, "niets rond " + naam)
		if int(t["rechts_kg"]) % 10 > int(t["links"]) % 10:
			kruis += 1
	waar(kruis * 10 >= alle.size() * 9, "minstens 90 procent over het tiental (%d van %d)" % [kruis, alle.size()])

func test_bereik_groep5() -> void:
	var soorten := {}
	for t in _alle(5):
		var naam := str(t["som"])
		soorten[str(t["soort"])] = true
		waar(int(t["links_kg"]) >= 6 and int(t["links_kg"]) <= 9, "tafels 6–9 " + naam)
		waar(int(t["links"]) <= 100, "≤ 100 " + naam)
		if str(t["soort"]) == "keer":
			var a := int(t["rechts_aantal"])
			waar(a >= 2 and a <= 9, "2–9 zakken rechts " + naam)
			waar(a != int(t["links_aantal"]) and a != int(t["links_kg"]), "geen omdraaiing " + naam)
			gelijk(a * int(t["goed"]), int(t["links"]), "keer klopt " + naam)
			waar(int(t["goed"]) >= 3 and int(t["goed"]) <= 40, "antwoord 3–40 " + naam)
		else:
			waar(int(t["goed"]) >= 12 and int(t["goed"]) <= 49, "groot gat " + naam)
	waar(soorten.has("keer") and soorten.has("plus"), "groep 5 heeft beide soorten")

func test_bereik_groep3() -> void:
	groep3()
	for t in _alle(3):
		var naam := str(t["som"])
		waar(int(t["links"]) <= 20, "≤ 20 " + naam)
		waar(int(t["goed"]) >= 1 and int(t["goed"]) <= 10, "gat 1–10 " + naam)
		waar(naam.find("×") < 0, "geen × in groep 3 " + naam)

## Exactly one right answer, four distinct sorted numbers, the slips
## plausible (never the answer, never out of range) — the very strip `Ui`
## draws from the same seed.
func test_strook_een_goed() -> void:
	for b in [3, 4, 5]:
		for t in _alle(b):
			var naam := "b%d %s" % [b, str(t["som"])]
			var k: Array = t["keuzes"]
			gelijk(k.size(), 4, "vier knoppen " + naam)
			var goed := 0
			for x in k:
				if Beurt.gelijk(t, int(x)):
					goed += 1
				waar(int(x) >= Beurt.MIN and int(x) <= Beurt.MAX, "binnen bereik " + naam)
			gelijk(goed, 1, "precies één goed " + naam)
			var s := k.duplicate()
			s.sort()
			gelijk(k, s, "op volgorde " + naam)
			var uniek := {}
			for x in k:
				uniek[int(x)] = true
			gelijk(uniek.size(), 4, "verschillend " + naam)
			waar(not t["liever"].has(int(t["goed"])), "geen slip is goed " + naam)
			var slip := false
			for x in t["liever"]:
				if k.has(int(x)):
					slip = true
			waar(slip, "een echte slip staat op de strook " + naam)
			gelijk(k, Array(Afleiders.vier(int(t["goed"]), int(t["zaad"]),
				{"min": Beurt.MIN, "max": Beurt.MAX, "liever": t["liever"], "spreid": true})),
				"zoals Ui hem bouwt " + naam)

## The strip exactly as the game screen asks `Ui` for it (`spreid: true`).
func _scherm_strook(t: Dictionary) -> Array:
	return Array(Afleiders.vier(int(t["goed"]), int(t["zaad"]),
		{"min": Beurt.MIN, "max": Beurt.MAX, "liever": t["liever"], "spreid": true}))

## Blind check 2026-12-11 (major): the right answer stood on each place of the
## sorted strip, but not equally often.  Over N 1..8 × 60 days per band every
## place holds it in 15–35 % of the turns.
func test_plek_van_het_goede_antwoord_wisselt() -> void:
	for b in [4, 5]:
		var plekken := [0, 0, 0, 0]
		var alle := _alle(b)
		for t in alle:
			plekken[_scherm_strook(t).find(int(t["goed"]))] += 1
		for i in 4:
			waar(plekken[i] * 100 >= alle.size() * 15 and plekken[i] * 100 <= alle.size() * 35,
				"groep %d: plek %d in 15–35 %% (%s)" % [b, i + 1, str(plekken)])

## Blind check 2026-12-11 (major): in band 4 a third of the strips held three
## numbers in a row with the answer always the TOP one.  Now no place in such a
## row wins in more than 15 % of the turns.
func test_geen_vaste_plek_in_een_rij_van_drie() -> void:
	for b in [4, 5]:
		var alle := _alle(b)
		var plek := [0, 0, 0]
		for t in alle:
			var k := _scherm_strook(t)
			var a := int(t["goed"])
			for s in [a - 2, a - 1, a]:
				if k.has(s) and k.has(s + 1) and k.has(s + 2):
					plek[a - s] += 1
		for i in 3:
			waar(plek[i] * 100 <= alle.size() * 15,
				"groep %d: rij van drie, plek %d (%s van %d)" % [b, i, str(plek), alle.size()])

## What a child who picks by the SHAPE of the strip alone wins, on average:
## among the numbers with a next-door number (`buur`), among the loners
## (`eenling`), the middle / top / bottom of three in a row, the one halfway
## between two others (`helft`), the middle of three with the same last digit
## (`eind`: 19 between 9 and 29).  Each falls back to any of the four when its
## rule finds nothing.
static func vorm_kansen(k: Array, g: int) -> Dictionary:
	var lijsten := {"buur": [], "eenling": [], "midden": [], "top": [], "bodem": [],
		"helft": [], "eind": []}
	for c in k:
		var v := int(c)
		(lijsten["buur" if (k.has(v - 1) or k.has(v + 1)) else "eenling"] as Array).append(v)
		if k.has(v - 1) and k.has(v + 1):
			(lijsten["midden"] as Array).append(v)
		if k.has(v - 1) and k.has(v - 2):
			(lijsten["top"] as Array).append(v)
		if k.has(v + 1) and k.has(v + 2):
			(lijsten["bodem"] as Array).append(v)
		if k.has(v - 10) and k.has(v + 10):
			(lijsten["eind"] as Array).append(v)
		for a in k:
			if int(a) < v and k.has(2 * v - int(a)) and not (lijsten["helft"] as Array).has(v):
				(lijsten["helft"] as Array).append(v)
	var uit := {}
	for regel in lijsten.keys():
		var pool: Array = lijsten[regel] if not (lijsten[regel] as Array).is_empty() else k
		uit[regel] = (1.0 / float(pool.size())) if pool.has(g) else 0.0
	return uit

## BRIEF 2026-12-13 (theme 4): no rule on the strip's shape alone wins more
## than 40 % (blind tapping: 25 %), over N 1..8 × 60 days × two turns a day.
func test_de_vorm_van_de_strook_verraadt_niets() -> void:
	for b in [4, 5]:
		var som := {}
		var totaal := 0
		for n in range(1, 9):
			for dag in range(1, 61):
				for nr in [0, 1]:
					var t: Dictionary = Beurt.maak(n, b, dag, nr)
					var kans := vorm_kansen(_scherm_strook(t), int(t["goed"]))
					for regel in kans.keys():
						som[regel] = float(som.get(regel, 0.0)) + float(kans[regel])
					totaal += 1
		print("[vorm] wip groep %d: %s van %d" % [b, str(som), totaal])
		for regel in som.keys():
			var pct := 100.0 * float(som[regel]) / float(totaal)
			waar(pct <= 40.0, "groep %d: de regel \"%s\" wint %.1f %%" % [b, regel, pct])

## Groep 3 (blind check, minor): the right answer was never the number on the
## right copied (`5 + 5 + 5 + 5 = 10 + __`).
func test_groep3_antwoord_is_niet_het_dier() -> void:
	groep3()
	var zelfde := 0
	var alle := _alle(3)
	for t in alle:
		if int(t["goed"]) == int(t["rechts_kg"]):
			zelfde += 1
	waar(zelfde * 20 <= alle.size(), "goed == rechts in %d van %d" % [zelfde, alle.size()])

# ------------------------------------------------------------------ text

func test_zinnen_volgen_de_regels() -> void:
	for zin in Beurt.zinnen():
		waar(Ui.keur_regel("wip", zin), "regel: " + zin)
		gelijk(Ui.mist_tekens(zin), [], "tekens: " + zin)
	for b in [3, 4, 5]:
		for n in [1, 8]:
			var t: Dictionary = Beurt.maak(n, b, 2)
			waar(Ui.keur_regel("wip", Beurt.vraag(t)), "kaart " + Beurt.vraag(t))
			gelijk(Ui.mist_tekens(str(t["som"])), [], "somregel " + str(t["som"]))
			gelijk(Ui.mist_tekens(Beurt.tag(b, int(t["links_kg"]))), [], "etiket")
			gelijk(Ui.mist_tekens(Beurt.tag_links(t)), [], "etiket links")
	gelijk(Ui.mist_tekens(Beurt.T_VRAAGTEKEN), [], "het vraagteken")

# ================================================================== fase 2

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

func _params() -> Dictionary:
	return World.decor_plek(WIP, KAMER).get("params", {})

func _tag(id: String) -> String:
	var t := Hits.spot(id)
	return "" if t == null or not is_instance_valid(t.knoop) else Proef._wat_er_staat(t.knoop as Control)

const KLAAR_S := Spel.ZWAAI_S * 4.0 + Spel.AF_S + 0.5

# ------------------------------------------------------------------ the model

func test_het_model() -> void:
	for params in [{}, {"blok": true}, {"l": 9, "kist": true, "blok": true},
			{"l": 4, "kist": true, "x": true, "blok": false},
			{"l": 6, "r": 4, "blok": true, "kant": 1}, {"l": 5, "r": 9, "x": true, "kant": -1}]:
		var v: Array = WipModellen.wip(params)
		waar(v.size() > 200, "het model heeft voxels %s" % str(params))
	var leeg: Array = WipModellen.wip({"l": 3, "kist": true})
	var met: Array = WipModellen.wip({"l": 3, "kist": true, "x": true})
	waar(met.size() > leeg.size(), "de zak van het antwoord ligt erop")
	var a := WipModellen.ARM
	gelijk(WipModellen.plank_y(-a, 1), WipModellen.PY - WipModellen.HELLING, "kant 1: links lager")
	gelijk(WipModellen.plank_y(a, 1), WipModellen.PY + WipModellen.HELLING, "kant 1: rechts hoger")
	gelijk(WipModellen.plank_y(a, 0), WipModellen.plank_y(-a, 0), "kant 0: recht")

func test_de_definitie_in_de_speelzaal() -> void:
	var d := Games.definitie(SPEL)
	waar(not d.is_empty(), "de wip staat in het register")
	gelijk(str(d.get("kamer", "")), KAMER, "in de speelzaal")
	gelijk(str((d.get("hotspot", {}) as Dictionary).get("label", "")), Beurt.T_KNOP, "de ingang")
	gelijk(str((d.get("hotspot", {}) as Dictionary).get("icoon", "")), Beurt.ICOON, "met pictogram")
	gelijk(str((d.get("taak", {}) as Dictionary).get("tekst", "")), Beurt.T_TAAK, "het briefje")
	var unlock: Callable = d.get("unlock", Callable())
	waar(unlock.is_valid() and unlock.call(1, 4) and not unlock.call(0, 4), "vanaf één gast")

# ------------------------------------------------------------------ whole turns

## A turn per band: a miss first (the seesaw wobbles symmetrically and stays
## blocked, the animal sulks, nothing is won, the same strip), then right
## (the bag on the seat, the blocks away, level, one star), and it closes.
func test_een_beurt_per_band() -> void:
	for geval in [[3, 3], [4, 4], [7, 5], [8, 5]]:
		var n: int = geval[0]
		var band: int = geval[1]
		var wat := "groep %d N %d" % [band, n]
		_op()
		_wereld(n, band)
		var sterren := int(State.s["sterren"])
		var signaal := (State.s["signaal"] as Array).size()
		waar(Games.start(SPEL), "%s: het spel start" % wat)
		gelijk(World.kamer_nu(), KAMER, "%s: in de speelzaal" % wat)
		waar(not World.decor_plek(WIP, KAMER).is_empty(), "%s: de wip staat er" % wat)
		waar(World.decor_plek(RUST, KAMER).is_empty(), "%s: de rustende wip is weg" % wat)
		var b := _beurt()
		gelijk(b, Beurt.maak(n, band, 2), "%s: de beurt komt uit N, band en dag" % wat)
		var gast := str(_stand().get("gast", ""))
		var dg = World.dier(gast)
		waar(dg != null and dg.kamer == KAMER, "%s: het dier is in de speelzaal" % wat)
		if dg != null:
			waar(absf(dg.x - Spel.GAST_X) + absf(dg.z - Spel.GAST_Z) <= 3.0, "%s: bij de wip" % wat)
		waar(_kaart_tekst("Kolom/Regel").contains(str(b["regel"])), "%s: de vraag (%s)" % [wat, _kaart_tekst("Kolom/Regel")])
		gelijk(_strook(), _knopnamen(b), "%s: de vier getallen" % wat)
		var p := _params()
		waar(bool(p.get("blok", false)) and int(p.get("kant", 0)) == 0, "%s: recht op de blokken" % wat)
		waar(not bool(p.get("x", false)), "%s: nog geen zak erbij" % wat)
		gelijk(int(p.get("l", 0)), int(b["links_aantal"]), "%s: m zakken links" % wat)
		waar(_tag(TAG_L).begins_with(Beurt.tag_links(b)), "%s: het etiket links zegt de som (%s)" % [wat, _tag(TAG_L)])
		waar(_tag(TAG_R).begins_with(Beurt.tag_rechts(b, false)), "%s: het etiket rechts (%s)" % [wat, _tag(TAG_R)])
		# a miss
		var hoek: Array = []
		_druk(_foute_keuze(int(b["goed"])))
		gelijk(str(_stand().get("stap", "")), "som", "%s: een misser, dezelfde vraag" % wat)
		gelijk(int(_stand().get("missers", 0)), 1, "%s: geteld" % wat)
		waar(is_sip(gast), "%s: het dier is teleurgesteld" % wat)
		waar(mis_wolk(KAART, gast), "%s: 🔄 Nog een keer" % wat)
		gelijk(int(State.s["sterren"]), sterren, "%s: een misser geeft niets" % wat)
		for _i in 6:
			hoek.append(int(_params().get("kant", 0)))
			await _wacht(Spel.WIEBEL_S)
		var som := 0
		for h in hoek:
			som += int(h)
			waar(absi(int(h)) <= 1, "%s: een klein wiebeltje" % wat)
		waar(absi(som) <= 1, "%s: het wiebelen is symmetrisch (%s)" % [wat, str(hoek)])
		await _wacht(Ui.MIS_PAUZE + 0.25)
		p = _params()
		gelijk(int(p.get("kant", 9)), 0, "%s: daarna weer recht" % wat)
		waar(bool(p.get("blok", false)) and not bool(p.get("x", false)), "%s: geen zak, de blokken staan" % wat)
		gelijk(_strook(), _knopnamen(b), "%s: dezelfde vier getallen" % wat)
		# right
		var hoor := Snd.luister(func() -> void: _druk("Kn%d" % int(b["goed"])))
		waar(hoor.has("ja"), "%s: hoorbaar goed (%s)" % [wat, str(hoor)])
		gelijk(str(_stand().get("stap", "")), "af", "%s: goed" % wat)
		gelijk(int(State.s["sterren"]), sterren + 1, "%s: één ster" % wat)
		var sig: Array = State.s["signaal"]
		gelijk(sig.size(), signaal + 1, "%s: één keer geteld" % wat)
		gelijk(int((sig.back() as Dictionary)["g"]), 0, "%s: niet de eerste keer goed" % wat)
		p = _params()
		waar(bool(p.get("x", false)) and not bool(p.get("blok", true)), "%s: de zak ligt erop, de blokken weg" % wat)
		waar(_tag(TAG_R).contains(str(int(b["goed"]))), "%s: rechts staat nu het antwoord (%s)" % [wat, _tag(TAG_R)])
		await _wacht(KLAAR_S)
		gelijk(Games.actief(), "", "%s: het spel sluit zichzelf" % wat)
		_af()

func test_meteen_goed() -> void:
	_op()
	_wereld(4, 4)
	var sterren := int(State.s["sterren"])
	waar(Games.start(SPEL), "het spel start")
	_druk("Kn%d" % int(_beurt()["goed"]))
	var sig: Array = State.s["signaal"]
	gelijk(int((sig.back() as Dictionary)["g"]), 1, "meteen goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "één ster")
	await _wacht(Spel.ZWAAI_S * 4.0 + 0.15)
	gelijk(int(_params().get("kant", 9)), 0, "de wip hangt recht")
	waar(not bool(_params().get("blok", true)), "zonder blokken")
	await _wacht(Spel.AF_S + 0.4)
	gelijk(Games.actief(), "", "dicht")
	waar(not World.decor_plek(RUST, KAMER).is_empty(), "de wip rust weer")
	_af()

func test_zonder_gasten() -> void:
	_op()
	_wereld(0, 0)
	waar(Games.start(SPEL), "het spel start")
	waar(Hits.spot(LEEG) != null, "nog geen gasten")
	waar(Hits.spot(KAART) == null, "geen vraag")
	await _wacht(Spel.LEEG_S + 0.3)
	gelijk(Games.actief(), "", "en dicht")
	_af()

## A reload in the middle of a question: the same sum and strip; the JSON
## floats are numbers again.
func test_herladen() -> void:
	_op()
	_wereld(5, 4)
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	var keuzes := _strook()
	_druk(_foute_keuze(int(b["goed"])))
	await _wacht(Ui.MIS_PAUZE + 0.25)
	Games.stop()
	State.s = JSON.parse_string(JSON.stringify(State.s))
	waar(Games.start(SPEL), "na herladen")
	gelijk(_beurt(), b, "dezelfde wip")
	gelijk(_strook(), keuzes, "dezelfde strook")
	gelijk(int(_stand().get("missers", 0)), 1, "met zijn misser")
	_af()

# ------------------------------------------- rekenen eerst (R1, R2)

var _teller := {"reken": 0, "spel": 0}

func _tel(soort: String) -> void:
	_teller[soort] = int(_teller.get(soort, 0)) + 1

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
	waar(Reken.budget() > budget_voor, "%s: het budget steeg" % wat)

## R1 with the real Rekenwacht: one maths tap per turn (two with a miss),
## nothing else — per band, a small and a large hotel.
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
		if mis:
			_tel("reken")
			_druk(_foute_keuze(int(b["goed"])))
			await _wacht(Ui.MIS_PAUZE + 0.25)
		_tel("reken")
		_druk("Kn%d" % int(b["goed"]))
		gelijk(str(_stand().get("stap", "")), "af", "%s: goed" % wat)
		await _wacht(KLAAR_S)
		gelijk(Games.actief(), "", "%s: dicht zonder tik" % wat)
		var reken := int(_teller["reken"])
		var spel := int(_teller["spel"])
		waar(reken >= spel + 1, "%s: R1 reken %d >= spel %d + 1" % [wat, reken, spel])
		_va_eind("wip " + wat, _teller, va_b)
		_af()

## R2: a missed question comes back UNCHANGED after ⬅ Terug, a new day,
## another band, a guest less and the animal on the game bar; nothing before
## the right answer.
func test_een_gemiste_vraag_komt_onveranderd_terug() -> void:
	alleen_spellen([SPEL])
	_op()
	var gasten := _wereld(5, 4, 2)
	var sterren := int(State.s["sterren"])
	# the fourth turn of the day: the open question keeps its own number too
	State.spel_data(SPEL)["beurt_nr"] = 3
	waar(Games.start(SPEL), "het spel start")
	var b := _beurt()
	gelijk(b, Beurt.maak(5, 4, 2, 3), "beurt 4 van de dag")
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
	await _wacht(Ui.MIS_PAUZE + 0.25)
	for stap in ["⬅ Terug", "een nieuwe dag", "een andere band", "een gast minder", "het dier op de balk"]:
		Games.stop()
		match stap:
			"een nieuwe dag":
				State.s["dag"] = 3
				World.zet_dag(3)
				Hotel.morgen()
			"een andere band":
				State.vloer = State.BAND_MIN
				State.s["kunnen"] = 5
				State.s["gasten"] = gasten.duplicate(true)
				World.sync(State.s["gasten"])
			"een gast minder":
				(State.s["gasten"] as Array).pop_back()
				World.sync(State.s["gasten"])
			"het dier op de balk":
				State.s["speler"] = ander
		Games.stop()
		waar(Games.start(SPEL), "%s: het spel start" % stap)
		gelijk(str(_stand().get("stap", "")), "som", "%s: de vraag staat nog open" % stap)
		gelijk(_beurt(), b, "%s: dezelfde som" % stap)
		gelijk(_kaart_tekst("Kolom/Regel"), regel, "%s: dezelfde vraag" % stap)
		gelijk(_strook(), keuzes, "%s: dezelfde vier getallen" % stap)
		gelijk(_strook_teksten(), teksten, "%s: dezelfde woorden" % stap)
		gelijk(int(State.s["sterren"]), sterren, "%s: nog geen ster" % stap)
		waar(not bool(_params().get("x", false)), "%s: geen zak erbij" % stap)
	gelijk(str(_stand().get("gast", "")), ander, "het gekozen dier, dezelfde som")
	_druk("Kn%d" % int(b["goed"]))
	gelijk(str(_stand().get("stap", "")), "af", "nu goed")
	gelijk(int(State.s["sterren"]), sterren + 1, "pas nu de ster")
	gelijk(int(State.spel_data(SPEL).get("beurt_nr", 0)), 4, "de volgende beurt van de dag")
	Games.stop()
	State.s.erase("speler")
	waar(Games.start(SPEL), "na het goede antwoord")
	gelijk(int(_stand().get("missers", -1)), 0, "een nieuwe beurt")
	gelijk(int(_stand().get("nr", -1)), 4, "met het volgende nummer")
	_af()

## Review 2026-12-11 (major 2), in the game: a finished turn, then the Wip
## again on the same day — another sum, not the one just answered.
func test_dezelfde_dag_nog_een_keer_is_een_nieuwe_som() -> void:
	alleen_spellen([SPEL])
	_op()
	_wereld(4, 4, 2)
	waar(Games.start(SPEL), "het spel start")
	var een := _beurt()
	gelijk(een, Beurt.maak(4, 4, 2, 0), "beurt 1")
	_druk("Kn%d" % int(een["goed"]))
	gelijk(str(_stand().get("stap", "")), "af", "goed")
	await _wacht(KLAAR_S)
	gelijk(Games.actief(), "", "dicht")
	waar(Games.start(SPEL), "nog een keer, dezelfde dag")
	var twee := _beurt()
	gelijk(int(_stand().get("nr", -1)), 1, "beurt 2 van de dag")
	gelijk(twee, Beurt.maak(4, 4, 2, 1), "uit N, band, dag en nummer")
	waar(str(twee["som"]) != str(een["som"]), "een andere som (%s, was %s)" % [str(twee["som"]), str(een["som"])])
	_af()

# ------------------------------------------------------------------ screens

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
	var ids: Array = []
	for id in dbg.keys():
		var spot := Hits.spot(id)
		if spot != null and spot.door == SPEL:
			ids.append(id)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var s2: Rect2 = (dbg[ids[i]]["rect"] as Rect2).intersection(dbg[ids[j]]["rect"])
			gelijk(maxf(0.0, s2.size.x) * maxf(0.0, s2.size.y), 0.0,
				"%s: %s en %s overlappen" % [wat, ids[i], ids[j]])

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
	State.s = bewaard
	_bedden_terug()
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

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


## The numbers of this game hang in the room: on an upright phone the camera
## stands closer, both tags hang over their own bags and in view, and the animal
## of the turn covers neither a tag nor the plank.
func test_staand_hangt_elk_kaartje_bij_zijn_zakken() -> void:
	for maat in STAANDE:
		await _staand_op(maat)
		for band in [4, 5]:
			var wat := "%s groep %d" % [str(maat), band]
			waar(await _staand_beurt(5 if band == 4 else 7, band), "%s: het spel start" % wat)
			Hits.plaats()
			waar(Ui.staand() and World.kijkt_dichtbij(), "%s: de camera staat dichterbij" % wat)
			var kamer := Ui.kamer_deel()
			var dier := World.vlak_van_dier(str(_stand().get("gast", "")))
			waar(kamer.grow(2.0).encloses(dier), "%s: het dier %s staat heel in de kamer" % [wat, str(dier)])
			var voor := World.mik_punt(Spel.WIP_X, Spel.WIP_Z, float(WipModellen.PY))
			waar(dier.position.y >= voor.y, "%s: zijn kop blijft onder de plank (%s, %s)" % [wat, str(dier), str(voor)])
			for id in [Spel.TAG_L, Spel.TAG_R]:
				var d: Dictionary = Hits.debug().get(id, {})
				waar(not d.is_empty(), "%s: %s hangt er" % [wat, id])
				if d.is_empty():
					continue
				var r: Rect2 = d["rect"]
				waar(kamer.encloses(r), "%s: %s %s in de kamer" % [wat, id, str(r)])
				waar(not r.intersects(dier), "%s: %s hangt niet voor het dier" % [wat, id])
				var arm := WipModellen.plek_links() if id == Spel.TAG_L else WipModellen.plek_rechts()
				var plank := World.mik_punt(Spel.WIP_X + arm.x, Spel.WIP_Z + arm.y, float(WipModellen.PY))
				waar(plank.y - r.end.y <= 60.0, "%s: %s hangt vlak boven zijn zakken (%.0f)" % [wat, id, plank.y - r.end.y])
		await _staand_af()
