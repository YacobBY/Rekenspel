extends Proef
## Het PERSONEEL (owner 2026-12-20: "kan je misschien wat dieren bij elke kamer
## toevoegen het voelt allemaal erg leeg. Dus dieren achter balies die dingen
## verkopen of badmeester dier etcetera" — "Dat zijn niet de dieren van de
## speler maar extra dieren allemaal met een passend kostuum voor de kamer"):
## `WereldPersoneel` (who stands where), `ArtPersoneel` (coat and costume),
## `World.personeel` (keeping and moving them), `scenes/kamer.gd` (drawing).
##
## The runner switches the staff OFF before every test; these switch it on.

const SLAAPKAMERS := ["kamer1", "kamer2"]

func _aan() -> void:
	World.zet_personeel(true)

func _staf(id: String) -> World.Staf:
	return World.personeel_dier(id) as World.Staf

# ------------------------------------------------------------------ de tabel

func test_de_runner_zet_het_personeel_uit() -> void:
	waar(not World.personeel_aan(), "uit voor elke test")
	gelijk(World.personeel().size(), 0, "dan staat er niemand")
	waar(World.personeel_dier("p_kok") == null, "en is niemand op te vragen")
	_aan()
	gelijk(World.personeel().size(), WereldPersoneel.LIJST.size(), "aan: iedereen van de tabel")

func test_elke_regel_van_de_tabel_klopt() -> void:
	var gezien := {}
	for def in WereldPersoneel.LIJST:
		var id := str(def["id"])
		waar(id.begins_with("p_") and not gezien.has(id), "%s: een eigen id" % id)
		gezien[id] = true
		var r := Rooms.get_kamer(str(def["kamer"]))
		waar(r != null, "%s: de kamer %s bestaat" % [id, def["kamer"]])
		if r == null:
			continue
		var kind := str(def["kind"])
		waar(ArtPersoneel.SOORTEN.has(kind), "%s: %s is een dier dat personeel kan zijn" % [id, kind])
		var vacht := str(def.get("vacht", ""))
		waar(ArtPersoneel.VACHT.has(vacht) and vacht.begins_with(kind + "_"),
			"%s: de vacht %s hoort bij een %s" % [id, vacht, kind])
		waar(ArtPersoneel.PAK.has(str(def.get("pak", ""))), "%s: het pak %s bestaat" % [id, def.get("pak", "")])
		for stuk in def.get("acc", []):
			waar(ArtGasten.ACC_NAMEN.has(stuk), "%s: %s komt uit de garderobe" % [id, stuk])
		waar(float(def["x"]) > 0.0 and float(def["x"]) < float(r.w), "%s: x in de kamer" % id)
		waar(float(def["z"]) > 0.0 and float(def["z"]) < float(r.d), "%s: z in de kamer" % id)
		waar(int(def.get("kijk", 1)) in [1, -1], "%s: kijkt langs x of langs z" % id)
		for prop in def.get("prop", []):
			waar(Art.heeft_model(str(prop["n"])), "%s: het model %s bestaat" % [id, prop["n"]])
		for spel in def.get("spel", []):
			waar(not Games.definitie(str(spel)).is_empty(), "%s: het spel %s bestaat" % [id, spel])
			gelijk(str(Games.definitie(str(spel)).get("kamer", "")), str(def["kamer"]),
				"%s: het spel %s is in zijn kamer" % [id, spel])

func test_in_elke_kamer_staat_personeel_behalve_in_de_slaapkamers() -> void:
	_aan()
	for kamer in Rooms.lijst():
		var n: int = World.personeel(kamer).size()
		if kamer in SLAAPKAMERS:
			gelijk(n, 0, "%s is van de gasten zelf" % kamer)
		else:
			waar(n >= 1, "%s: er staat iemand (%d)" % [kamer, n])

## Nobody stands where a guest has to be: on the standing place of a door or the
## lift, in the water, in the lane of the front door, on a bed place — and no
## two of them on top of each other.
func test_niemand_staat_in_de_weg() -> void:
	_aan()
	for d in World.personeel():
		var r := Rooms.get_kamer(d.kamer)
		var p := Vector2(d.x, d.z)
		for naar in r.deur_punten:
			var dp: Dictionary = r.deur_punten[naar]
			waar(p.distance_to(Vector2(float(dp["x"]), float(dp["z"]))) >= 14.0,
				"%s staat niet voor de deur naar %s" % [d.id, naar])
		if not r.bad.is_empty():
			waar(not (d.x > r.bad["x0"] and d.x < r.bad["x1"] and d.z > r.bad["z0"] and d.z < r.bad["z1"]),
				"%s staat niet in het water" % d.id)
		# the front door is in the FRONT edge: its lane is the strip before it
		if not r.ingang.is_empty() and d.z > float(r.d) - 40.0:
			var at := float(r.ingang["at"])
			waar(d.x < at - 8.0 or d.x > at + float(r.ingang["breed"]) + 8.0,
				"%s staat niet in de voordeur" % d.id)
		for bed in r.bedden:
			waar(p.distance_to(bed) >= 20.0, "%s staat niet op een bedplek" % d.id)
		for ander in World.personeel(d.kamer):
			if ander != d:
				waar(p.distance_to(Vector2(ander.x, ander.z)) >= 16.0,
					"%s en %s staan niet op elkaar" % [d.id, ander.id])

# ------------------------------------------------------------ geen gasten

func test_personeel_is_geen_gast() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	State.nieuw_spel()
	var n: int = State.n_gasten()
	var voor: int = World.dieren().size()
	_aan()
	gelijk(World.dieren().size(), voor, "niet in de lijst van de gasten")
	gelijk(World.dieren("keuken").size(), 0, "ook niet in die van de kamer")
	waar(World.dier("p_kok") == null, "niet op te vragen als gast")
	gelijk(State.n_gasten(), n, "N telt hem niet")
	gelijk(World.personeel("keuken").size(), 2, "de keuken heeft er twee")
	World.sync(State.s.get("gasten", []))
	gelijk(World.personeel().size(), WereldPersoneel.LIJST.size(), "`sync` ruimt hem niet op")
	State.s = bewaard

func test_een_gast_wandelt_niet_naar_waar_personeel_staat() -> void:
	_aan()
	World.zet("t_gast", "keuken", 60.0, 60.0, {"kind": "hond", "naam": "Test"})
	var d = World.dier("t_gast")
	for i in 60:
		var p: Vector2 = World._vrije_plek(d)
		for s in World.personeel("keuken"):
			waar(p == Vector2(d.x, d.z) or p.distance_to(Vector2(s.x, s.z)) >= WereldPersoneel.AFSTAND,
				"plek %s ligt niet bij %s" % [str(p), s.id])
	World.weg("t_gast")

# -------------------------------------------------------------- kostuums

func test_een_gast_zonder_pak_is_wat_hij_was() -> void:
	for kind in ArtGasten.SOORTEN:
		for acc in ["", "hoedje", "pet,sjaaltje"]:
			var a: Array = ArtGasten.bouw(kind, "rust", acc)
			var b: Array = ArtGasten.bouw(kind, "rust", acc, "", "")
			gelijk(JSON.stringify(a.size()), JSON.stringify(b.size()), "%s %s: even veel blokjes" % [kind, acc])
			var c: Array = ArtGasten.bouw(kind, "rust", acc, "bestaat_niet", "ook_niet")
			gelijk(c.size(), a.size(), "%s %s: een onbekend pak is geen pak" % [kind, acc])

func test_een_vacht_verandert_alleen_de_kleur() -> void:
	for vacht in ArtPersoneel.VACHT:
		var kind := str(vacht).split("_")[0]
		var kaal: Array = ArtGasten.bouw(kind, "rust", "")
		var anders: Array = ArtGasten.bouw(kind, "rust", "", "", vacht)
		gelijk(anders.size(), kaal.size(), "%s: dezelfde vorm" % vacht)
		var verschil := 0
		for i in mini(kaal.size(), anders.size()):
			if kaal[i]["k"] != anders[i]["k"]:
				verschil += 1
			if kaal[i]["x"] != anders[i]["x"] or kaal[i]["y"] != anders[i]["y"] or kaal[i]["z"] != anders[i]["z"]:
				fout("%s: blokje %d staat ergens anders" % [vacht, i])
				break
		waar(verschil > kaal.size() / 4, "%s: een andere kleur (%d van %d)" % [vacht, verschil, kaal.size()])

## Every costume fits every kind, in every frame the staff shows: it builds,
## nothing hangs under the floor, it is seen (something changed), and the eyes
## stay the animal's own — a hat never covers or repaints them.
func test_elk_pak_past_elk_dier() -> void:
	for kind in ArtPersoneel.SOORTEN:
		waar(ArtGasten.SOORTEN.has(kind), "%s is een dier" % kind)
	for pak in ArtPersoneel.PAK:
		for kind in ArtPersoneel.SOORTEN:
			for pose in ["rust", "blijA", "snuif", "hap2", "kijk"]:
				var kaal: Array = ArtGasten.bouw(kind, pose, "")
				var aan: Array = ArtGasten.bouw(kind, pose, "", pak)
				var wat := "%s op %s (%s)" % [pak, kind, pose]
				waar(aan.size() >= kaal.size(), wat + ": er gaat niets af")
				var anders := aan.size() - kaal.size()
				var ogen_kaal := 0
				var ogen_aan := 0
				for i in kaal.size():
					if kaal[i]["k"] != aan[i]["k"]:
						anders += 1
					if kaal[i]["k"] == ArtGasten.OOG:
						ogen_kaal += 1
					if aan[i]["k"] == ArtGasten.OOG:
						ogen_aan += 1
				waar(anders >= 6, wat + ": het is te zien (%d blokjes)" % anders)
				gelijk(ogen_aan, ogen_kaal, wat + ": de ogen blijven van het dier")
				for p in aan:
					if int(p["y"]) < 0:
						fout(wat + ": er hangt iets onder de vloer")
						break

func test_het_personeel_draagt_zijn_pak() -> void:
	_aan()
	for d in World.personeel():
		var s := d as World.Staf
		gelijk(str(s.params.get("pak", "")), str(s.def["pak"]), "%s: zijn pak" % s.id)
		gelijk(str(s.params.get("vacht", "")), str(s.def["vacht"]), "%s: zijn vacht" % s.id)
		waar(Art.plaat(World.gast_model(s.kind), 3, s.params) != null, "%s: zijn plaat bakt" % s.id)

# ------------------------------------------------------------- wat ze doen

func test_het_personeel_blijft_staan_en_doet_af_en_toe_iets() -> void:
	_aan()
	var oud := World.kamer_nu()
	World.naar("keuken")
	var kok := _staf("p_kok")
	var plek := Vector2(kok.x, kok.z)
	var beelden := {}
	for i in 400:
		World._tik()
		beelden[str(kok.params["pose"])] = true
		gelijk(kok.pose, "rust", "de logische pose blijft rust")
	gelijk(Vector2(kok.x, kok.z), plek, "hij blijft op zijn plek")
	waar(beelden.has("rust"), "hij staat")
	waar(beelden.size() >= 3, "en doet af en toe iets (%s)" % str(beelden.keys()))
	# wie niet in beeld is, wordt niet bewogen
	var ober := _staf("p_ober")
	var voor: Dictionary = ober.params.duplicate()
	for i in 200:
		World._tik()
	gelijk(ober.params, voor, "buiten beeld staat het personeel stil")
	World.naar(oud)

func test_in_rustmodus_doet_niemand_iets() -> void:
	_aan()
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var oud := World.kamer_nu()
	World.naar("bakkerij")
	var bakker := _staf("p_bakker")
	for i in 300:
		World._tik()
		gelijk(str(bakker.params["pose"]), "rust", "geen beweging in rustmodus")
		gelijk(bakker.hup, 0, "en geen sprong")
	World.naar(oud)
	Ui.zet_rust_modus(rust_voor)

func test_het_personeel_groet_wie_binnenkomt_en_juicht_mee() -> void:
	_aan()
	World.sfeer.aan = true
	var oud := World.kamer_nu()
	World.naar("receptie")
	World.naar("keuken")
	var kok := _staf("p_kok")
	gelijk(kok.actie, "blij", "de kok groet")
	var sprong := false
	for i in 60:
		World._tik()
		sprong = sprong or kok.hup > 0
	waar(sprong, "met een sprongetje")
	# (what he does next is clockwork on the world's tick counter: after the
	# greeting he may already be looking round — only the greeting is over)
	waar(kok.actie != "blij", "daarna is de groet voorbij (%s)" % kok.actie)
	World.zet("t_gast", "keuken", 60.0, 60.0, {"kind": "hond", "naam": "Test"})
	World.juich("t_gast")
	gelijk(kok.actie, "blij", "een goed antwoord: de kok juicht mee")
	gelijk(_staf("p_bakker").actie, "", "de bakker in de andere kamer niet")
	World.weg("t_gast")
	World.naar(oud)
	World.sfeer_voor_test()

func test_zonder_levendig_geen_groet() -> void:
	_aan()
	var oud := World.kamer_nu()
	World.naar("receptie")
	_staf("p_kok").actie = ""
	_staf("p_kok").actie_t = 0
	World.naar("keuken")
	gelijk(_staf("p_kok").actie, "", "de sfeer staat uit: geen groet")
	World.naar(oud)

## A stall hides whoever stands in it, so its vendor stands in front of it —
## and steps behind the counter, out of sight, when a customer comes for HIS
## stall: the animal of the turn has the front of the stall to itself.
func test_de_verkoper_gaat_achter_zijn_kraam_als_er_een_klant_is() -> void:
	_aan()
	var hoeden := _staf("p_hoeden")
	var sjaals := _staf("p_sjaals")
	waar(not World.staf_weg(hoeden), "geen spel: hij staat voor zijn kraam")
	var oud = Games.get("_actief")
	Games.set("_actief", "hoeden")
	waar(World.staf_weg(hoeden), "het hoedenspel: de hoedenverkoper is achter de toonbank")
	waar(not World.staf_weg(sjaals), "de sjaalverkoper blijft staan")
	waar(not World.staf_weg(_staf("p_kok")), "wie geen kraam heeft ook")
	Games.set("_actief", oud)
	# elke kraam heeft zijn verkoper naast de plek van de klant, niet erop
	for id in ["hoeden", "sjaals", "schoenen", "kraam"]:
		var verkoper: World.Staf = null
		for d in World.personeel("winkels"):
			if ((d as World.Staf).def.get("spel", []) as Array).has(id):
				verkoper = d
		waar(verkoper != null, "%s heeft een verkoper" % id)

# ---------------------------------------------------------- in de kamer

func test_de_kamer_tekent_het_personeel_zonder_naamplaat() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var boom := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 768)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(vp)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)     # never touch the save from a test
	vp.add_child(shell)
	for _f in 4:
		await boom.process_frame
	State.nieuw_spel()
	Hotel.start()
	World.naar("receptie")
	for _f in 4:
		await boom.process_frame
	var kamer = World.get("_kamerscene")
	waar(kamer != null and kamer.staf_beeld("p_balie") == null, "uit: niemand achter de balie")
	var vakken: int = Hits._dieren_vak.size()
	_aan()
	World.naar("zwembad")
	for _f in 4:
		await boom.process_frame
	var beeld = kamer.staf_beeld("p_badmeester") if kamer != null else null
	waar(beeld != null and (beeld as CanvasItem).visible, "de badmeester staat bij het zwembad")
	waar(kamer.staf_beeld("p_balie") == null, "de receptionist is in een andere kamer")
	waar(kamer.get_node_or_null("Objecten/prop_p_badmeester_personeel_uitkijk") != null,
		"met zijn uitkijkpost")
	waar(Ui.naamplaat_van("p_badmeester") == null, "zonder naamplaat")
	waar(Hits.spot("p_badmeester") == null, "en zonder knop")
	World.naar("receptie")
	for _f in 4:
		await boom.process_frame
	waar(kamer.staf_beeld("p_balie") != null, "de receptionist staat achter de balie")
	waar(Ui.naamplaat_van("p_balie") == null and Ui.naamplaat_van("p_piccolo") == null,
		"ook hier geen naamplaten")
	gelijk(Hits._dieren_vak.size(), vakken, "de knoppenlaag rekent niet met het personeel")
	World.zet_personeel(false)
	for _f in 3:
		await boom.process_frame
	waar(kamer.staf_beeld("p_balie") == null, "uit: weer niemand")
	Ui.blad_dicht()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	vp.queue_free()
	await boom.process_frame
	Ui.registreer_lagen(null, null, null)
	State.s = bewaard
