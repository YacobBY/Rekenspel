extends Proef
## The glitter over the THING a game hangs on (`UiGlinster`, `Hits.PIPS`; owner
## 2026-12-29: "De icoontjes bij elke opdracht zijn misschien een beetje saai …
## als die een beetje glitteren, zodat er geen icoontjes bij hoeven").  On an
## upright screen every tile's thing in the room glitters and carries no round
## pictogram any more; the thing itself still takes the tap.

const KAMERS := ["keuken", "kas", "tuin"]

func _frames(n: int) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

## Four guests in their beds, so that the rooms' games are open.
func _vier_gasten() -> void:
	State.nieuw_spel()
	State.s["taken"] = []
	State.s["kunnen"] = 5
	State.s["dag"] = 2
	var pool := State.gasten_pool()
	var bedden := State.alle_bedden()
	var uit: Array = []
	for i in 4:
		var g: Dictionary = pool[i]
		g["kamer"] = str(bedden[i]["kamer"])
		g["bed"] = str(bedden[i]["slot"])
		g["waar"] = str(g["kamer"])
		g["nachten"] = 100
		g["behoefte"] = "eten"
		g["blij"] = false
		uit.append(g)
	State.s["gasten"] = uit
	World.sync(uit)

## The real shell on a screen of this size, in `kamer`; `fn(wat)` looks.
func _in_de_schil(maat: Vector2i, kamer: String, fn: Callable) -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	var rust_voor := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var boom := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = maat
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(vp)
	var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)
	vp.add_child(shell)
	await _frames(4)
	_vier_gasten()
	Hotel.start()
	World.naar(kamer)
	await _frames(6)
	Hotel.render()
	await _frames(4)
	await fn.call("%s %s" % [str(maat), kamer])
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	vp.queue_free()
	await boom.process_frame
	Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

func test_staand_glinstert_het_ding_van_elke_tegel() -> void:
	waar(not Hits.PIPS, "de ronde pictogrammen staan uit")
	for maat in [Vector2i(360, 660), Vector2i(360, 780), Vector2i(480, 640)]:
		for kamer in KAMERS:
			await _in_de_schil(maat, kamer, func(wat: String) -> void:
				waar(Ui.staand(), "%s: een staand scherm" % wat)
				var deel := Rect2(Vector2.ZERO, Ui.kamer_deel().size)
				var dbg := Hits.debug()
				var n := 0
				for id in dbg.keys():
					var s = Hits.spot(str(id))
					if s == null or str(dbg[id].get("op", "")) != "paneel":
						continue
					if s.pip == null or not is_instance_valid(s.pip) or not s.pip.visible:
						continue
					n += 1
					waar(s.pip is UiGlinster, "%s: %s draagt glitter, geen pictogram" % [wat, id])
					var r := Rect2(s.pip.position, s.pip.size)
					waar(deel.grow(0.5).encloses(r), "%s: de glitter van %s blijft in het kamerdeel (%s)" % [wat, id, str(r)])
					waar((s.vlak_nu as Rect2).grow(1.5).encloses(r),
						"%s: de glitter van %s ligt op zijn ding (%s in %s)" % [wat, id, str(r), str(s.vlak_nu)])
					waar(s.vangvlak != null and is_instance_valid(s.vangvlak) and s.vangvlak.visible,
						"%s: het ding van %s neemt de tik zelf" % [wat, id])
				waar(n >= 2, "%s: minstens twee dingen glinsteren (%d)" % [wat, n]))

func test_liggend_glinstert_er_niets() -> void:
	await _in_de_schil(Vector2i(1024, 768), "keuken", func(wat: String) -> void:
		waar(not Ui.staand(), "%s: een liggend scherm" % wat)
		for id in Hits.debug().keys():
			var s = Hits.spot(str(id))
			waar(s == null or s.pip == null or not is_instance_valid(s.pip) or not s.pip.visible,
				"%s: %s heeft geen glitter, de knop hangt aan het ding" % [wat, id]))

## The stars are a pure function of the seed, the box and the time.
func test_de_sterren_blijven_op_het_ding() -> void:
	for maat in [Vector2(20, 14), Vector2(64, 48), Vector2(140, 96)]:
		var n := UiGlinster.aantal(maat)
		waar(n >= UiGlinster.MIN_STERREN and n <= UiGlinster.MAX_STERREN, "%s: %d sterren" % [str(maat), n])
		for stil in [false, true]:
			var aan := 0
			var stappen := 0
			for k in 60:
				var t := float(k) * 0.11
				for i in n:
					var s := UiGlinster.ster(7, i, maat, t, stil)
					var p: Vector2 = s["p"]
					waar(Rect2(Vector2.ZERO, maat).has_point(p), "%s: ster %d ligt in het vak (%s)" % [str(maat), i, str(p)])
					waar(float(s["a"]) >= 0.0 and float(s["a"]) <= 1.0, "helderheid tussen 0 en 1")
					stappen += 1
					if float(s["a"]) > 0.3:
						aan += 1
			# never a thing without a light: on average well over a third are alight
			waar(aan * 3 > stappen, "%s stil=%s: genoeg sterren aan (%d van %d)" % [str(maat), str(stil), aan, stappen])
		# standing still (reduced motion): the same stars every time
		gelijk(UiGlinster.ster(7, 0, maat, 0.0, true), UiGlinster.ster(7, 0, maat, 9.0, true), "stil: tijd doet er niet toe")
