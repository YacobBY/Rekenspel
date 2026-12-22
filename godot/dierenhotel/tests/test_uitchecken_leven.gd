extends Proef
## Levendig, the checkout and the morning (2026-12-17; owner 2026-12-15: "extra
## animaties en geluid om het allemaal levendig te laten voelen").  A guest who
## goes home walks to his place at the desk, pays, the coins hop onto the till,
## he says goodbye and WALKS OUT through the front door — while the save is
## final the moment the bill is paid.  In the morning the guests get up beside
## their beds one by one.  Decoration only: with the sfeer off (the runner's
## default) every guest is where the hotel always put him.

func _voor() -> void:
	alleen_spellen([])
	Rooms.herstel()
	State.nieuw_spel()
	State.start_gekozen()
	Econ.rekening_stop()
	State.s["taken"] = []
	Hotel.bord_dicht()

## `n` guests in real beds (as test_hotel.gd `_gasten`), in the world in their
## beds, the receptie in view.
func _gasten(n: int, kamer := "") -> Array:
	var pool := State.gasten_pool()
	if not kamer.is_empty():
		# all of them in one bedroom: as many beds there as it takes
		while Rooms.slots(kamer, "bed").size() < n:
			var p := State.bed_plek(kamer)
			if p.is_empty() or Rooms.meubel_zet(kamer, "bed", float(p["x"]), float(p["z"])).is_empty():
				break
	var bedden: Array = []
	for b in State.alle_bedden():
		if kamer.is_empty() or str(b["kamer"]) == kamer:
			bedden.append(b)
	var uit: Array = []
	for i in n:
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = g["kamer"]
		g["nachten"] = 100
		uit.append(g)
	State.s["gasten"] = uit
	Hotel.herstel_wereld()
	World.naar("receptie")
	return uit

## Tonight these guests go home: one night, slept, on the checkout list.
func _gaan_naar_huis(gasten: Array) -> void:
	var lijst: Array = []
	for g in gasten:
		g["nachten"] = 1
		g["geslapen"] = 1
		g["prijs"] = 4
		g["betaald"] = 4
		lijst.append(str(g["id"]))
	State.s["uitcheck"] = lijst

## Every coin of the purse onto the counter: exactly the bill.
func _leg_alles() -> void:
	for i in 8:
		if (Econ.rekening_stand().get("hand", []) as Array).is_empty():
			return
		Econ.leg_neer()

func _aan(v: bool) -> void:
	if v:
		World.sfeer.aan = true
	else:
		World.sfeer_voor_test()

func _tik(n: int) -> void:
	for i in n:
		World._tik()

## Every guest in the world is a guest of the save (or walking out).
func _geen_spook(wat: String) -> void:
	var ids := {}
	for g in Hotel.alle_dieren():
		ids[str(g["id"])] = true
	for d in World.dieren():
		waar(ids.has(str(d.id)) or World.vertrekt(str(d.id)),
			"%s: %s staat niet in de opslag" % [wat, str(d.id)])

func _bij(id: String, p: Dictionary, marge := 2.5) -> bool:
	var d = World.dier(id)
	return d != null and d.kamer == str(p.get("kamer", d.kamer)) \
		and Vector2(d.x, d.z).distance_to(Vector2(float(p["x"]), float(p["z"]))) <= marge \
		and (d.punten as Array).is_empty() and (d.route as Array).is_empty()

## Tick until guest `id` stands at his place `i` at the desk; the ticks it took.
func _tot_aan_balie(id: String, i: int, max_tik := 600) -> int:
	var p := Hotel.balieplek(i)
	for t in max_tik:
		if _bij(id, p):
			return t
		World._tik()
	return -1

# ------------------------------------------------------------- zonder leven

## The sfeer off (the runner, reduced motion): the morning puts every guest
## beside his bed in one frame and the camera at the desk, and a paid guest is
## gone from the world with the bill — exactly as before.
func test_zonder_leven_zoals_altijd() -> void:
	_voor()
	var gasten := _gasten(3)
	waar(not World.levendig(), "de runner zet het leven uit")
	Hotel.morgen()
	gelijk(World.kamer_nu(), "receptie", "de morgen begint aan de balie")
	for g in gasten:
		var id := str(g["id"])
		var sb := Rooms.slot(str(g["kamer"]), str(g["bed"]))
		var d = World.dier(id)
		waar(d != null and not World.slaapt(id), "%s is wakker" % id)
		waar(not World.staat_op(id), "%s staat niet op: hij staat al" % id)
		if d != null:
			waar(Vector2(d.x, d.z).distance_to(Vector2(float(sb["sx"]), float(sb["sz"]))) < 0.01,
				"%s staat meteen naast zijn bed" % id)
	# the bill: no desk wait, no walk out, gone at once
	_gaan_naar_huis([gasten[0]])
	var id0 := str(gasten[0]["id"])
	Hotel.avondronde()
	Hotel.reken_af(id0)
	waar(not World.wacht_aan_balie(id0), "zonder leven wacht de balie niet")
	await Econ.som_ok(4)
	_leg_alles()
	await Econ.klaar_met_tellen()
	waar(State.gast_van(id0).is_empty(), "naar huis in de opslag")
	waar(World.dier(id0) == null, "en meteen weg uit de wereld, zoals altijd")
	waar(not World.vertrekt(id0), "niemand loopt naar buiten")

# --------------------------------------------------------------- de balie

## Levendig: the tap on the family sends the guest to the desk from his room,
## three times as fast off screen, and there he waits — he does not wander off
## in the twenty seconds a child may think.
func test_de_gast_komt_naar_de_balie_en_blijft() -> void:
	_voor()
	var gasten := _gasten(2)
	_aan(true)
	if World.rust():
		_aan(false)
		return
	_gaan_naar_huis(gasten)
	Hotel.avondronde()
	gelijk(World.kamer_nu(), "receptie", "de avond is aan de balie")
	var id0 := str(gasten[0]["id"])
	Hotel.reken_af(id0)
	waar(World.wacht_aan_balie(id0), "de balie wacht op hem")
	var t := _tot_aan_balie(id0, 0)
	waar(t >= 0, "hij staat aan de balie (%d tikken)" % t)
	waar(t <= 9 * 15, "binnen negen seconden, ook van boven (%d tikken)" % t)
	var d = World.dier(id0)
	gelijk(str(d.staat), "wacht", "hij wacht")
	_tik(400)
	waar(_bij(id0, Hotel.balieplek(0)), "na 26 s staat hij er nog")
	gelijk(int(State.s["munten"]), 0, "en er is nog niets betaald")
	Econ.rekening_stop()
	_aan(false)

## A miss on the bill moves nobody and pays nothing: no coins hop, the guest
## stays at the desk and in the save.
func test_een_misser_verandert_niets() -> void:
	_voor()
	var gasten := _gasten(1)
	_aan(true)
	if World.rust():
		_aan(false)
		return
	_gaan_naar_huis(gasten)
	var id0 := str(gasten[0]["id"])
	Hotel.avondronde()
	Hotel.reken_af(id0)
	waar(_tot_aan_balie(id0, 0) >= 0, "aan de balie")
	var d = World.dier(id0)
	var plek := Vector2(d.x, d.z)
	await Econ.som_ok(5)
	gelijk(int(Econ.rekening_stand()["pogingen"]), 1, "een misser")
	_tik(30)
	waar(Vector2(d.x, d.z).distance_to(plek) < 0.5, "hij blijft staan")
	waar(not World.vertrekt(id0), "hij gaat niet weg")
	waar(not State.gast_van(id0).is_empty(), "hij is nog gast")
	gelijk(int(State.s["munten"]), 0, "geen munt")
	var munten := 0
	for q in World.sfeer.deeltjes:
		if q["soort"] == "munt":
			munten += 1
	gelijk(munten, 0, "er springen geen muntjes")
	Econ.rekening_stop()
	_aan(false)

## Up to eight guests go home on one evening (two bedrooms of four beds).  The
## queue at the desk is three places (`Hotel.balieplek(0..2)`); the others wait
## off the desk and come when a place is free — nobody stands on another,
## while they come, after every bill and when the queue moves up.
func test_de_rij_aan_de_balie_tot_acht() -> void:
	for n in [4, 8]:
		_voor()
		for kamer in ["kamer1", "kamer2"]:
			while Rooms.slots(kamer, "bed").size() < 4:
				var p := State.bed_plek(kamer)
				if p.is_empty() or Rooms.meubel_zet(kamer, "bed", float(p["x"]), float(p["z"])).is_empty():
					break
		var gasten := _gasten(n)
		_aan(true)
		if World.rust():
			_aan(false)
			return
		_gaan_naar_huis(gasten)
		Hotel.avondronde()
		_tik_zonder_botsing(400, "%d gasten, de avond" % n)
		for i in 3:
			waar(_bij(str(gasten[i]["id"]), Hotel.balieplek(i)),
				"%d gasten: %s op plek %d aan de balie" % [n, gasten[i]["id"], i])
		for k in n:
			var id := str(gasten[k]["id"])
			Hotel.reken_af(id)
			_tik_zonder_botsing(200, "%d gasten, %s naar de kassa" % [n, id])
			await Econ.som_ok(4)
			_leg_alles()
			await Econ.klaar_met_tellen()
			if Econ.rekening_bezig():
				fout("%d gasten: de rekening van %s is niet klaar" % [n, id])
				break
			_tik_zonder_botsing(World.VERTREK_MAX + 300, "%d gasten, na de rekening van %s" % [n, id])
			for i in mini(3, n - k - 1):
				waar(_bij(str(gasten[k + 1 + i]["id"]), Hotel.balieplek(i)),
					"%d gasten, na %s: %s schuift op naar plek %d" % [n, id, gasten[k + 1 + i]["id"], i])
		gelijk((State.s["gasten"] as Array).size(), 0, "%d gasten: iedereen is naar huis" % n)
		Econ.rekening_stop()
		_aan(false)

## Tick `n` times; in every tick no two guests of the receptie who stand still
## (arrived, not walking out) stand on one another.
func _tik_zonder_botsing(n: int, wat: String) -> void:
	for t in n:
		World._tik()
		var staan: Array = []
		for d in World.dieren("receptie"):
			if (d.punten as Array).is_empty() and (d.route as Array).is_empty() \
					and not World.vertrekt(str(d.id)):
				staan.append(d)
		for a in staan.size():
			for b in range(a + 1, staan.size()):
				var af := Vector2(staan[a].x, staan[a].z).distance_to(Vector2(staan[b].x, staan[b].z))
				if af < 10.0:
					fout("%s: %s en %s staan op elkaar (%.1f voxels, tik %d)" % [wat, staan[a].id,
						staan[b].id, af, t])
					return

# ------------------------------------------------------------ naar buiten

## The right answer: the coins hop onto the till, the save is final at once —
## out of `gasten`, bed free, coins paid — while the guest is still in the
## world; he walks to the front door and is gone on its threshold.  The next
## guest in the queue moves up to the till.
func test_betaald_en_dan_naar_buiten() -> void:
	_voor()
	var gasten := _gasten(2)
	_aan(true)
	if World.rust():
		_aan(false)
		return
	_gaan_naar_huis(gasten)
	var id0 := str(gasten[0]["id"])
	var id1 := str(gasten[1]["id"])
	var kamer := str(gasten[0]["kamer"])
	var bed := str(gasten[0]["bed"])
	Hotel.avondronde()
	Hotel.reken_af(id0)
	# the queue: the second guest comes to his own place beside the first
	Hotel.toon_avond()
	waar(_tot_aan_balie(id0, 0) >= 0, "de eerste aan de balie")
	await Econ.som_ok(4)
	_leg_alles()
	# not awaited: the coins hop now, the goodbye comes 1.1 s later
	Econ.klaar_met_tellen.call()
	if Econ.rekening_bezig():
		fout("de rekening is niet klaar: %s" % str(Econ.rekening_stand()))
		Econ.rekening_stop()
		_aan(false)
		return
	var munten := 0
	for q in World.sfeer.deeltjes:
		if q["soort"] == "munt":
			munten += 1
	waar(munten > 0, "muntjes springen van de gast naar de kassa (%d)" % munten)
	var kassa := false
	for i in 20:
		World._tik()
		kassa = kassa or World.sfeer.geluiden.has("kassa")
	waar(kassa, "en de kassa rinkelt als de eerste landt")
	await Econ.rekening_klaar
	waar(State.gast_van(id0).is_empty(), "uit de gasten in de opslag")
	waar(not (State.s["uitcheck"] as Array).has(id0), "en van het lijstje")
	waar(State.gast_in_bed(kamer, bed).is_empty(), "zijn bed is vrij")
	gelijk(int(State.s["munten"]), 4, "de munten zijn binnen")
	var d = World.dier(id0)
	waar(d != null, "maar hij staat nog in de wereld")
	waar(World.vertrekt(id0), "en loopt zo naar buiten")
	_geen_spook("na de rekening")
	var ing := Rooms.ingang("receptie")
	var drempel := Vector2(float(ing["dx"]), float(ing["dz"]))
	var begin := Vector2(d.x, d.z).distance_to(drempel)
	var laatst := Vector2(d.x, d.z)
	var gelopen := false
	for t in World.VERTREK_MAX + 30:
		World._tik()
		var nu = World.dier(id0)
		if nu == null:
			break
		laatst = Vector2(nu.x, nu.z)
		gelopen = gelopen or str(nu.staat) == "loop"
	waar(gelopen, "hij loopt")
	waar(World.dier(id0) == null, "en is weg na de wandeling")
	waar(laatst.distance_to(drempel) < 3.0,
		"op de drempel van de voordeur (%.1f, begon op %.1f)" % [laatst.distance_to(drempel), begin])
	waar(not World.vertrekt(id0), "niemand loopt meer naar buiten")
	waar(_tot_aan_balie(id1, 0) >= 0, "de volgende schuift op naar de kassa")
	_geen_spook("na het weglopen")
	Econ.rekening_stop()
	_aan(false)

## A new morning while he walks out: he went home overnight — gone at once.
func test_morgen_tijdens_het_weglopen() -> void:
	_voor()
	var gasten := _gasten(2)
	_aan(true)
	if World.rust():
		_aan(false)
		return
	_gaan_naar_huis([gasten[0]])
	var id0 := str(gasten[0]["id"])
	Hotel.avondronde()
	Hotel.reken_af(id0)
	_tot_aan_balie(id0, 0)
	await Econ.som_ok(4)
	_leg_alles()
	await Econ.klaar_met_tellen()
	waar(World.vertrekt(id0), "hij loopt naar buiten")
	_tik(12)
	Hotel.morgen()
	waar(World.dier(id0) == null, "na de nacht is hij weg")
	waar(not World.vertrekt(id0), "en loopt niemand meer")
	_geen_spook("de morgen")
	_tik(120)
	_geen_spook("de morgen, later")
	_aan(false)

## A reload while he walks out: the save has nothing of him any more, and the
## world put back from it has no ghost at the door.
func test_herladen_tijdens_het_weglopen() -> void:
	_voor()
	var gasten := _gasten(2)
	_aan(true)
	if World.rust():
		_aan(false)
		return
	_gaan_naar_huis([gasten[0]])
	var id0 := str(gasten[0]["id"])
	Hotel.avondronde()
	Hotel.reken_af(id0)
	_tot_aan_balie(id0, 0)
	await Econ.som_ok(4)
	_leg_alles()
	await Econ.klaar_met_tellen()
	_tik(14)
	waar(World.dier(id0) != null and World.vertrekt(id0), "halverwege de deur")
	State.lees()
	waar(State.gast_van(id0).is_empty(), "de opslag kent hem niet meer")
	gelijk(int(State.s["munten"]), 4, "de munten zijn bewaard")
	waar(State.s["rekening"] == null, "geen halve rekening")
	Hotel.herstel_wereld()
	waar(World.dier(id0) == null, "geen spook in de wereld")
	_geen_spook("na herladen")
	_aan(false)

## Another order takes the walker over (a game, a test): he is no guest, so he
## goes at once — nobody stays standing in the doorway.
func test_onderbroken_wandeling_laat_niemand_staan() -> void:
	_voor()
	var gasten := _gasten(1)
	_aan(true)
	if World.rust():
		_aan(false)
		return
	_gaan_naar_huis(gasten)
	var id0 := str(gasten[0]["id"])
	Hotel.avondronde()
	Hotel.reken_af(id0)
	_tot_aan_balie(id0, 0)
	await Econ.som_ok(4)
	_leg_alles()
	await Econ.klaar_met_tellen()
	_tik(Hotel.TOT_ZIENS_TIKKEN + 4)
	waar(World.dier(id0) != null, "hij loopt")
	World.ga(id0, 30.0, 30.0)
	waar(World.dier(id0) == null, "een andere opdracht: meteen weg")
	_aan(false)

# --------------------------------------------------------------- de morgen

## Levendig: the morning opens in the bedroom where they slept; everybody lies
## in bed a beat, gets up one after the other (staggered over ±1.5 s), with a
## stretch, and then does what the morning always made him do.  After the last
## one the lift goes down to the desk.
func test_de_ochtend_staat_op() -> void:
	_voor()
	var gasten := _gasten(3, "kamer1")
	_aan(true)
	if World.rust():
		_aan(false)
		return
	Hotel.morgen()
	var slaapkamer := str(gasten[0]["kamer"])
	gelijk(World.kamer_nu(), slaapkamer, "de morgen begint in de slaapkamer")
	# a reload in the middle of the wake-up opens at the desk with its bell,
	# never in the bedroom (its ride down is a timer that does not survive)
	gelijk(str(State.lees_hotel(State.hotel).get("kamerNu", "")), "receptie",
		"de opslag houdt de balie vast")
	var op := {}
	var strek := {}
	var klaar := {}
	for g in gasten:
		var id := str(g["id"])
		waar(World.slaapt(id), "%s ligt nog even in bed" % id)
		waar(World.staat_op(id), "%s staat zo op" % id)
	for t in 120:
		World._tik()
		for g in gasten:
			var id := str(g["id"])
			var d = World.dier(id)
			if not op.has(id) and not World.slaapt(id):
				op[id] = t + 1
			if d != null and str(d.pose) == "strek":
				strek[id] = true
			if op.has(id) and not World.staat_op(id) and not klaar.has(id):
				klaar[id] = true
				# the morning's own order, now: beside his bed, or on his way to his wish
				var sb := Rooms.slot(str(g["kamer"]), str(g["bed"]))
				var p := Hotel.plek_van_behoefte(g)
				if not p.is_empty() and str(p["kamer"]) != str(g["kamer"]):
					gelijk(str(d.reis_doel), str(p["kamer"]), "%s gaat naar zijn wens" % id)
				else:
					waar(Vector2(d.x, d.z).distance_to(Vector2(float(sb["sx"]), float(sb["sz"]))) < 0.01,
						"%s staat naast zijn bed" % id)
	var tikken: Array = []
	for g in gasten:
		var id := str(g["id"])
		waar(op.has(id), "%s is opgestaan" % id)
		waar(strek.has(id), "%s rekt zich uit" % id)
		waar(not World.staat_op(id), "%s is klaar met opstaan" % id)
		tikken.append(int(op.get(id, -1)))
	tikken.sort()
	waar(tikken[0] >= Hotel.OPSTA_EERST, "de eerste pas als de zon verbleekt (%s)" % str(tikken))
	waar(tikken[0] < tikken[1] and tikken[1] < tikken[2], "één voor één (%s)" % str(tikken))
	waar(tikken[2] - tikken[0] <= 23, "binnen anderhalve seconde (%s)" % str(tikken))
	await Econ.wacht(Hotel.OCHTEND_S + 0.2)
	gelijk(World.kamer_nu(), "receptie", "en dan met de lift naar de balie")
	_aan(false)

## The child goes somewhere else during the morning: the lift does not take
## the camera away from the room it chose.
func test_de_ochtend_laat_een_keuze_staan() -> void:
	_voor()
	_gasten(2)
	_aan(true)
	if World.rust():
		_aan(false)
		return
	Hotel.morgen()
	Hotel.naar_kamer("tuin")
	await Econ.wacht(Hotel.OCHTEND_S + 0.2)
	gelijk(World.kamer_nu(), "tuin", "de tuin blijft in beeld")
	_aan(false)

# ---------------------------------------------------- de bubbel aan de balie

const SCHERMEN := [Vector2i(1024, 768), Vector2i(412, 915), Vector2i(915, 412),
	Vector2i(360, 740)]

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
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	(h["vp"] as SubViewport).queue_free()
	await boom.process_frame
	Ui.registreer_lagen(null, null, null)
	State.nieuw_spel()

## The families hang on their guests at the desk — inside the frame on the
## tablet and on both phones, beside or over the guest's own box — and with
## levendig the guests really stand there.
func test_de_familie_hangt_aan_de_gast() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	for maat in SCHERMEN:
		var h := await _hotel_op(maat)
		alleen_spellen([])
		var gasten := _gasten(3)
		_gaan_naar_huis(gasten)
		_aan(true)
		var leeft := World.levendig()
		Hotel.avondronde()
		if leeft:
			for i in 3:
				waar(_tot_aan_balie(str(gasten[i]["id"]), i) >= 0,
					"%s: %s staat aan de balie" % [str(maat), gasten[i]["id"]])
		for _f in 3:
			await boom.process_frame
		var kader := World.kader_rect()
		var dbg := Hits.debug()
		for i in 3:
			var id := str(gasten[i]["id"])
			var l: Dictionary = dbg.get("av_" + id, {})
			waar(not l.is_empty(), "%s: de bubbel van %s" % [str(maat), id])
			if l.is_empty():
				continue
			var r: Rect2 = l["rect"]
			waar(kader.grow(1.0).encloses(r), "%s: %s in beeld (%s in %s)" % [str(maat), id, r, kader])
			var vak := World.vlak_in_rust(id, float(Hotel.balieplek(i)["x"]),
				float(Hotel.balieplek(i)["z"]))
			waar((l["vlak"] as Rect2).is_equal_approx(vak), "%s: %s hangt aan de gast" % [str(maat), id])
			if Ui.staand():       # an upright phone: a tile in the panel (`Hotel._familie_tegel`)
				gelijk(str(l["op"]), "paneel", "%s: %s staat in het paneel" % [str(maat), id])
				continue
			# near its guest: within two bubble heights of his box
			var af := maxf(0.0, maxf(vak.position.y - r.end.y, r.position.y - vak.end.y))
			waar(af <= r.size.y * 2.0 + 1.0, "%s: %s dichtbij de gast (%.0f)" % [str(maat), id, af])
		# the 💰 coin of a paid bill leaves from the till, inside the world frame
		Hotel._munt_van_kassa()
		var laag := Ui.knoplaag.get_global_rect()
		waar(laag.grow(1.0).has_point(UiHud._munt_van),
			"%s: de munt vliegt vanaf de kassa (%s in %s)" % [str(maat), UiHud._munt_van, laag])
		_aan(false)
		await _hotel_af(h)
