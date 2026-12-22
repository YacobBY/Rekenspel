extends Proef
## The desk during a sum, and the desk in the evening (two play tests of
## 2026-12-17: "the reception in the evening has about 9 buttons plus 3 family
## labels, and the phone has 11 on a tiny room"; "the '👪 Boef gaat naar huis'
## bubble hangs under the next guest in line"; "the leaving guests at the desk
## still overlap"; "a departing guest also shows his day wish").
##
## 1. While a HOTEL sum is on the glass (the check-in, the bill, any sum card
##    that no running game owns) the hotel's game entries, the board on the
##    wall, the bell and the lamp step aside, like the door signs and the lift
##    (`Hits.plaats`, `Hits.SOM_WIJKT`) — and come back when it is gone.  What
##    a game borrowed, the evening's families and everything during a game stay.
## 2. The guests who go home stand in ONE row at the desk (`Hotel.balieplek`),
##    every family bubble hangs on its own guest and on no other, and a guest
##    who goes home wants nothing any more.

const KADERS := [Vector2(1000, 648), Vector2(360, 740), Vector2(733, 340), Vector2(558, 289)]
const SCHERMEN := [Vector2i(1024, 768), Vector2i(412, 915), Vector2i(915, 412),
	Vector2i(360, 740)]

var _laag: Control = null
var _papier: UiRekenbalk = null
var _bewaard: Dictionary = {}
var _rust := false

# ------------------------------------------------------------------ harnas

## A bare frame of exactly `kader` with the maths bar on it (as `test_balk.gd`).
func _op(kader: Vector2) -> void:
	_bewaard = State.s.duplicate(true)
	_rust = Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	_papier = UiRekenbalk.new()
	_papier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_laag.add_child(_papier)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag, _papier)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Games.stop()
	Econ.rekening_stop()
	Hits.voorrang("")
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	Ui.zet_rust_modus(_rust)
	Ui.registreer_lagen(null, null, null)
	if _papier != null:
		_papier.queue_free()
		_papier = null
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Rooms.herstel()
	if not _bewaard.is_empty():
		State.s = _bewaard
		_bewaard = {}
	Games.hersteek()

## `n` guests of the pool, each in a real bed, the receptie in view.
func _wereld(n: int) -> Array:
	Rooms.herstel()
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in mini(n, bedden.size()):
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = str(g["kamer"])
		g["nachten"] = 100
		uit.append(g)
	State.s["gasten"] = uit
	Hotel.herstel_wereld()
	Hotel.naar_kamer("receptie")
	_leg_uit()
	return uit

## Everything the hotel hangs up, laid out as one drawn frame would.
func _leg_uit() -> void:
	Hotel.render()
	Games.hersteek()
	Hits.plaats()
	Hits.plaats()

## The hotel buttons of the room in view that lead away from a sum: the game
## entries, the board, the bell, the lamp, the door signs and the lift.
func _uitgangen() -> Array[String]:
	var uit: Array[String] = []
	for id in Hits.lijst():
		var s := Hits.spot(id)
		if s == null or s.kamer != World.kamer_nu():
			continue
		if id.begins_with("spel_") or id in ["prikbord", "bel", "lamp"] \
				or s.klas.contains("hotdeur"):
			uit.append(id)
	return uit

## On the glass: placed this pass, visible, its catch area too, in the probe.
func _op_het_glas(id: String) -> bool:
	var s := Hits.spot(id)
	return s != null and s.zichtbaar and is_instance_valid(s.knoop) \
		and s.knoop.is_visible_in_tree() and Hits.debug().has(id)

## Off the glass: not drawn, no catch area, not reported, so not tappable and
## not focusable (an invisible Control takes neither).
func _weg(id: String) -> bool:
	var s := Hits.spot(id)
	if s == null:
		return true
	var vang_weg: bool = s.vangvlak == null or not is_instance_valid(s.vangvlak) \
		or not s.vangvlak.visible
	return not s.zichtbaar and is_instance_valid(s.knoop) and not s.knoop.is_visible_in_tree() \
		and not Hits.debug().has(id) and vang_weg

func _keur_weg(ids: Array[String], wat: String) -> void:
	for id in ids:
		waar(_weg(id), "%s: %s staat niet op het glas" % [wat, id])

func _keur_terug(ids: Array[String], wat: String) -> void:
	for id in ids:
		waar(_op_het_glas(id), "%s: %s staat er weer" % [wat, id])

# ----------------------------------------------------- 1. tijdens een hotelsom

## The check-in at the desk, on four frames: before the bell every way out is
## there; while its two sums are up none of them is; the room question (no sum)
## brings them all back — the bell excepted, which stands only while nobody is
## at the desk.
func test_tijdens_de_incheck_wijken_de_hotelknoppen() -> void:
	for kader in KADERS:
		_op(kader)
		_wereld(4)
		var wat := str(kader)
		var voor := _uitgangen()
		var spellen := voor.filter(func(id: String) -> bool: return id.begins_with("spel_"))
		waar(not spellen.is_empty(), "%s: er hangen spelknoppen in de receptie (%s)" % [wat, str(voor)])
		for id in ["prikbord", "bel", Hotel.lift_knop_id("receptie")]:
			waar(voor.has(id), "%s: %s hangt er voor de bel" % [wat, id])
		_keur_terug(voor, "%s, voor de bel" % wat)
		Hotel.bel()
		_leg_uit()
		var v = State.s["checkin"]
		waar(v != null, "%s: er checkt iemand in" % wat)
		if v == null:
			_af()
			continue
		waar(Ui.som_in_beeld(), "%s: de incheckvraag is een som" % wat)
		waar(Hits.debug().has("ci_som") and Hits.debug().has("ci_som_keuzes"),
			"%s: de vraag en haar strook staan er" % wat)
		_keur_weg(voor, "%s, vraag 1" % wat)
		# question 2 is a sum as well
		v["invoer"] = str(int(v["nieuw"]))
		Hotel.antwoord1()
		_leg_uit()
		gelijk(int(v["stap"]), 2, "%s: vraag 2" % wat)
		waar(Ui.som_in_beeld(), "%s: vraag 2 is een som" % wat)
		_keur_weg(voor, "%s, vraag 2" % wat)
		# the room question asks no sum: everything is back
		Hotel.antwoord2(Sommen.vergelijk(int(v["dagen"]), int(v["nieuw"]), int(v["voorraad"])))
		_leg_uit()
		gelijk(int(v["stap"]), 3, "%s: nu de kamer" % wat)
		waar(not Ui.som_in_beeld(), "%s: de kamervraag is geen som" % wat)
		var terug: Array[String] = []
		var tegels: Array[String] = []
		for id in voor:
			if id == "bel":
				continue
			# on an upright phone that question stands in the panel, where the
			# game entries are: they wait until it is answered
			if Ui.staand() and id.begins_with("spel_"):
				tegels.append(id)
			else:
				terug.append(id)
		_keur_terug(terug, "%s, na de som" % wat)
		_keur_weg(tegels, "%s, bij de kamervraag" % wat)
		_af()

## The bill in the evening: from its first card to its last coin the ways out
## are gone — also while the coins are counted onto the counter, when no sum
## card is up (blind check 2026-12-17: they came back over the counting and the
## family's bubble) — and they are back when the bill is paid.
func test_tijdens_de_rekening_wijken_ze_ook() -> void:
	for kader in KADERS:
		_op(kader)
		var gasten := _wereld(3)
		var wat := str(kader)
		var g0: Dictionary = gasten[0]
		g0["nachten"] = 1
		g0["geslapen"] = 1
		g0["prijs"] = 4
		g0["betaald"] = 4
		State.s["uitcheck"] = [str(g0["id"])]
		Hotel.avondronde()
		_leg_uit()
		var voor := _uitgangen()
		# (an upright phone has "🌙 Avond" lit at the thumb: no lamp button then)
		waar((voor.has("lamp") or Ui.staand()) and voor.has("prikbord"),
			"%s: de lamp en het prikbord hangen er (%s)" % [wat, str(voor)])
		Hotel.reken_af(str(g0["id"]))
		_leg_uit()
		waar(Ui.som_in_beeld(), "%s: de rekening is een som" % wat)
		gelijk(Ui.som_kaart_in_beeld(), "rek_som", "%s: en het is de rekening" % wat)
		_keur_weg(voor, "%s, de rekening" % wat)
		await Econ.som_ok(4)
		_leg_uit()
		# (an upright phone keeps the price in the box of an open card while the
		# coins are laid down, so Kaart stays away there: `HotelRekening._munten_staand`)
		gelijk(Ui.som_in_beeld(), Ui.staand(), "%s: tellen is geen somkaart" % wat)
		waar(Econ.rekening_bezig(), "%s: maar de rekening loopt nog" % wat)
		_keur_weg(voor.filter(func(id: String) -> bool: return Hits.spot(id) != null),
			"%s, tijdens het tellen" % wat)
		Econ.rekening_stop()
		_leg_uit()
		_keur_terug(voor.filter(func(id: String) -> bool: return Hits.spot(id) != null),
			"%s, na de rekening" % wat)
		_af()

## A button a sum's owner borrowed (`Hits.leen`) is its tool and stays; the
## evening's families stay too — tapping one is how the next bill begins.
func test_geleend_en_de_familie_blijven() -> void:
	_op(Vector2(1000, 648))
	var gasten := _wereld(3)
	var g0: Dictionary = gasten[0]
	State.s["uitcheck"] = [str(g0["id"])]
	Hotel.avondronde()
	_leg_uit()
	var spel := ""
	for id in _uitgangen():
		if id.begins_with("spel_"):
			spel = id
			break
	waar(spel != "", "er hangt een spelknop")
	waar(Hits.leen(spel, "proef", func(_s) -> void: pass), "de proef leent %s" % spel)
	Ui.somkaart({"x": 60.0, "z": 60.0}, "3 + 2 =", {"id": "proef_som", "door": "proef",
		"kamer": "receptie", "regel": "Hondje telt 3 + 2", "goed": 5})
	Hits.plaats()
	Hits.plaats()
	waar(Ui.som_in_beeld(), "er staat een som in beeld")
	waar(_op_het_glas(spel), "de geleende %s blijft" % spel)
	waar(_op_het_glas("av_" + str(g0["id"])), "de familie blijft")
	for id in ["prikbord", "lamp"]:
		waar(_weg(id), "%s wijkt" % id)
	Hits.geef_terug("proef")
	Hits.weg("proef_som")
	_af()

## During a GAME nothing changes: a game hides the hotel's buttons itself and
## keeps what the hotel hangs up for it (`data.spel`) — this rule may not take
## that away.  Without a game the same button steps aside.
func test_tijdens_een_spel_verandert_niets() -> void:
	_op(Vector2(1000, 648))
	_wereld(3)
	var maak := func() -> void:
		Hits.maak({"id": "spel_proefje", "door": Games.EIGENAAR, "kamer": "receptie",
			"x": 20.0, "z": 60.0, "y": 12.0, "icoon": "🧪", "label": "Proef",
			"klas": "hotgame", "data": {"spel": "proefspel"}})
	maak.call()
	Ui.somkaart({"x": 60.0, "z": 60.0}, "3 + 2 =", {"id": "proef_som", "door": "proefspel",
		"kamer": "receptie", "regel": "Hondje telt 3 + 2", "goed": 5})
	Hits.voorrang("proefspel")
	Hits.plaats()
	waar(Ui.som_in_beeld(), "de som van het spel staat in beeld")
	waar(_op_het_glas("spel_proefje"), "met een spel: wat het hotel voor het spel ophangt blijft")
	waar(_weg("prikbord"), "met een spel: het prikbord was al weg (het spel heeft voorrang)")
	Hits.voorrang("")
	Hits.plaats()
	waar(_weg("spel_proefje"), "zonder spel: dezelfde knop wijkt voor de som")
	Hits.weg("proef_som")
	Hits.plaats()
	waar(_op_het_glas("spel_proefje"), "zonder som: hij is terug")
	Hits.weg("spel_proefje")
	_af()

# --------------------------------------------------------- 2. de avond

## The queue in one row on the glass: guests of every kind, side by side at
## places 0-1-2, overlap by no more than a sliver.
func test_de_rij_aan_de_balie_overlapt_niet() -> void:
	_op(Vector2(1000, 648))
	_wereld(0)
	var kk := float(World.schaal().get("k", 1.0))
	var p0 := Hotel.balieplek(0)
	for i in 3:
		var p := Hotel.balieplek(i)
		gelijk(int(p["x"]) + int(p["z"]), int(p0["x"]) + int(p0["z"]),
			"plek %d staat op dezelfde rij op het glas" % i)
		var r := Rooms.get_kamer("receptie")
		waar(float(p["z"]) > float(r.balie["z1"]) + 10.0 and float(p["x"]) > 10.0,
			"plek %d staat vóór de balie, in de kamer (%s)" % [i, str(p)])
	for a in ArtGasten.SOORTEN:
		for b in ArtGasten.SOORTEN:
			for paar in [[0, 1], [1, 2], [0, 2]]:
				var pa := Hotel.balieplek(int(paar[0]))
				var pb := Hotel.balieplek(int(paar[1]))
				var va := World.vlak_van(World.gast_model(a), float(pa["x"]), float(pa["z"]), 0.0,
					{"pose": "rust", "acc": ""}, Art.DIER_ANKER)
				var vb := World.vlak_van(World.gast_model(b), float(pb["x"]), float(pb["z"]), 0.0,
					{"pose": "rust", "acc": ""}, Art.DIER_ANKER)
				var snij := va.intersection(vb)
				waar(snij.size.x <= 1.0 * kk or snij.size.y <= 0.0,
					"%s op plek %d en %s op plek %d overlappen (%.1f breed)"
						% [a, paar[0], b, paar[1], snij.size.x])
	_af()

## A guest who goes home tonight shows no wish in the evening; the others do,
## and during the day he does too.
func test_wie_naar_huis_gaat_wil_niets_meer() -> void:
	_op(Vector2(1000, 648))
	var gasten := _wereld(3)
	for i in 3:
		var g: Dictionary = gasten[i]
		g["behoefte"] = "bad" if i == 0 else "eten"
		g["blij"] = false
		g["gegeten"] = false
		g["waar"] = "receptie"
		var p := Hotel.balieplek(i)
		World.zet(str(g["id"]), "receptie", float(p["x"]), float(p["z"]))
	State.s["uitcheck"] = [str(gasten[0]["id"]), str(gasten[1]["id"])]
	State.s["ronde"] = "vrij"
	Hotel.hotspots()
	waar(Hits.spot("wens_" + str(gasten[0]["id"])) != null, "overdag wil hij nog in bad")
	State.s["ronde"] = "avond"
	Hotel.hotspots()
	for i in 2:
		waar(Hits.spot("wens_" + str(gasten[i]["id"])) == null,
			"'s avonds: %s gaat naar huis en wil niets" % gasten[i]["id"])
	waar(Hits.spot("wens_" + str(gasten[2]["id"])) != null, "wie blijft heeft zijn wens nog")
	_af()

# The real shell: the camera centres the receptie only in a viewport.
func _hotel_op(maat: Vector2i) -> Dictionary:
	var boom := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = maat
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(vp)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var shell := scene.instantiate()
	shell.set_meta("geen_start", true)     # never touch the save from a test
	vp.add_child(shell)
	for _f in 4:
		await boom.process_frame
	State.nieuw_spel()
	Hotel.start()
	Hotel.bord_dicht()
	for _f in 4:
		await boom.process_frame
	return {"vp": vp, "shell": shell}

func _hotel_af(h: Dictionary) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	Econ.rekening_stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	(h["vp"] as SubViewport).queue_free()
	await boom.process_frame
	Ui.registreer_lagen(null, null, null)
	State.nieuw_spel()

## How far apart two rectangles are (0 when they touch or overlap).
static func _gat(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(b.position.x - a.end.x, a.position.x - b.end.x))
	var dy := maxf(0.0, maxf(b.position.y - a.end.y, a.position.y - b.end.y))
	return maxf(dx, dy)

static func _snijdt(a: Rect2, b: Rect2) -> bool:
	var s := a.intersection(b)
	return s.size.x > 0.5 and s.size.y > 0.5

## One, two and three families on the tablet and both phones: each bubble
## touches its own guest (GAT of air) and lies on no other guest; and the bill's
## "👪 … gaat naar huis" hangs on the guest who pays, not on the next in line.
func test_elke_familie_hangt_aan_haar_eigen_gast() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var bewaard: Dictionary = State.s.duplicate(true)
	for maat in SCHERMEN:
		for n in [1, 2, 3]:
			var h := await _hotel_op(maat)
			alleen_spellen([])
			var wat := "%s, %d naar huis" % [str(maat), n]
			var pool := State.gasten_pool()
			var bedden := State.alle_bedden()
			var gasten: Array = []
			var lijst: Array = []
			for i in 3:
				var g: Dictionary = pool[i]
				g["kamer"] = str(bedden[i]["kamer"])
				g["bed"] = str(bedden[i]["slot"])
				g["waar"] = str(g["kamer"])
				g["nachten"] = 1 if i < n else 100
				g["geslapen"] = 1
				g["prijs"] = 4
				g["betaald"] = 4
				gasten.append(g)
				if i < n:
					lijst.append(str(g["id"]))
			State.s["gasten"] = gasten
			State.s["uitcheck"] = lijst
			Hotel.herstel_wereld()
			World.naar("receptie")
			Hotel.avondronde()
			# where levendig walks them: their places in the queue
			for i in n:
				var p := Hotel.balieplek(i)
				World.zet(str(gasten[i]["id"]), "receptie", float(p["x"]), float(p["z"]))
			for _f in 4:
				await boom.process_frame
			var kader := World.kader_rect()
			var dbg := Hits.debug()
			var vakken: Array[Rect2] = []
			for i in n:
				var p := Hotel.balieplek(i)
				vakken.append(World.vlak_in_rust(str(gasten[i]["id"]), float(p["x"]), float(p["z"])))
			for i in n:
				var id := str(gasten[i]["id"])
				var l: Dictionary = dbg.get("av_" + id, {})
				waar(not l.is_empty(), "%s: de familie van %s" % [wat, id])
				if l.is_empty():
					continue
				var r: Rect2 = l["rect"]
				waar(kader.grow(1.0).encloses(r), "%s: %s in beeld" % [wat, id])
				if Ui.staand():
					# an upright phone: the families are the first tiles of the
					# panel, and in the room he keeps his own name plate
					gelijk(str(l["op"]), "paneel", "%s: de familie van %s staat in het paneel" % [wat, id])
					waar(Ui.paneel_rect().encloses(r), "%s: %s binnen het paneel" % [wat, id])
					waar(dbg.has(Ui.PLAAT + id), "%s: %s houdt zijn naamplaatje" % [wat, id])
					continue
				waar(_gat(r, vakken[i]) <= float(Hits.GAT) + 1.0,
					"%s: de familie raakt %s (%s, gast %s)" % [wat, id, r, vakken[i]])
				for j in n:
					if j != i:
						waar(not _snijdt(r, vakken[j]), "%s: de familie van %s ligt niet op %s"
							% [wat, id, gasten[j]["id"]])
				# the bubble names him: no name plate pushed off somewhere else
				waar(not dbg.has(Ui.PLAAT + id), "%s: %s heeft geen tweede naamplaatje" % [wat, id])
			# the bill of the first in line: its 👪 on him, not on the others
			Hotel.reken_af(str(gasten[0]["id"]))
			for _f in 4:
				await boom.process_frame
			var rg: Dictionary = Hits.debug().get("rek_gast", {})
			waar(not rg.is_empty(), "%s: de rekening zegt wie naar huis gaat" % wat)
			if not rg.is_empty():
				var r: Rect2 = rg["rect"]
				var eigen := World.vlak_van_dier(str(gasten[0]["id"]))
				waar(_gat(r, eigen) <= float(Hits.GAT) + 1.0,
					"%s: '%s gaat naar huis' raakt hem (%s, gast %s)" % [wat, gasten[0]["id"], r, eigen])
				for j in range(1, n):
					waar(not _snijdt(r, World.vlak_van_dier(str(gasten[j]["id"]))),
						"%s: en ligt niet op %s" % [wat, gasten[j]["id"]])
			await _hotel_af(h)
	State.s = bewaard
