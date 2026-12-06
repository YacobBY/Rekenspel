extends Proef
## Nothing in the lobby flickers (owner, 2026-12-06: "In de lobby lijkt er een
## bug te zijn dat het af en toe begint te flickeren").
##
## Found in a browser recording on a phone held sideways: while a guest waited
## at the desk for the check-in sum, the 🍬 Snoeppot button jumped between the
## jar and the top of the frame every one or two frames.  `Hits.plaats()` lays
## every button out again each frame; a button that hangs on a thing standing
## still must keep ONE place while nothing but a waiting guest breathes, blinks
## and wags.  Every visible element of the lobby is watched here, not only the
## buttons the tests already knew, on every screen the owner uses.

const SCHERMEN_EEN := [Vector2i(412, 915)]
const SCHERMEN := [Vector2i(1024, 768), Vector2i(915, 412), Vector2i(740, 360),
	Vector2i(768, 1024), Vector2i(360, 740), Vector2i(412, 915)]

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

func _hotel_op(maat: Vector2i) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = maat
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_boom().root.add_child(vp)
	var shell := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	shell.set_meta("geen_start", true)     # never touch the save from a test
	vp.add_child(shell)
	await _frames(4)
	State.nieuw_spel()
	_vier_gasten()
	Hotel.start()
	await _frames(4)
	return {"vp": vp, "shell": shell}

## The hotel `tools/speel.js --band 4` seeds: four guests in the two bedrooms,
## so every game of the lobby (the 🍬 snoeppot too) hangs its entry button.
func _vier_gasten() -> void:
	var pool: Array = State.gasten_pool()
	var bedden := [["kamer1", "bed1"], ["kamer1", "bed2"], ["kamer2", "bed1"], ["kamer2", "bed2"]]
	var gasten: Array = []
	for i in 4:
		var g: Dictionary = (pool[i] as Dictionary).duplicate(true)
		g["kamer"] = bedden[i][0]
		g["bed"] = bedden[i][1]
		g["waar"] = bedden[i][0]
		g["nachten"] = 100
		g["behoefte"] = "eten"
		gasten.append(g)
	State.s["gasten"] = gasten
	State.s["wachtlijst"] = pool.slice(4)
	State.s["ronde"] = "vrij"

func _hotel_af(h: Dictionary) -> void:
	Ui.blad_dicht()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	(h["vp"] as SubViewport).queue_free()
	await _boom().process_frame
	Ui.registreer_lagen(null, null, null)
	State.nieuw_spel()

## Every visible hotspot's rectangle, right now.
func _rechthoeken() -> Dictionary:
	var uit := {}
	for id in Hits.debug().keys():
		var s := Hits.spot(id)
		if s != null and is_instance_valid(s.knoop) and s.knoop.visible:
			uit[id] = s.knoop.get_global_rect()
	return uit

## A guest rings, walks to the desk and waits there with the check-in sum on
## the glass.  From the moment he stands still, no element of the lobby may go
## to a place and come back again (A → B → A): that is a flicker.  A name plate
## walks with its guest and is not counted.
func test_niets_flikkert_terwijl_een_gast_aan_de_balie_wacht() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(false)
	for maat in SCHERMEN:
		var h: Dictionary = await _hotel_op(maat)
		Hotel.bord_dicht()
		await _frames(6)
		Hotel.bel()
		var gast := str((State.s["nieuweGast"] as Dictionary).get("id", "")) \
			if State.s["nieuweGast"] != null else ""
		waar(not gast.is_empty(), "%s: er komt een gast binnen" % str(maat))
		# walk in to the desk: the think tick by hand, one per frame
		for _f in 260:
			World._tik()
			await _frames(1)
		var d := World.dier(gast)
		waar(d != null and d.punten.is_empty(), "%s: de gast staat aan de balie" % str(maat))
		var geschiedenis := {}     # id -> Array[Rect2], one per frame
		for _f in 300:
			World._tik()
			await _frames(1)
			var nu := _rechthoeken()
			if OS.get_environment("DH_FLIKKER_LOG") != "":
				if _f >= 44 and _f <= 49:
					for kid in nu.keys(): print("[r] %d %s %s %s" % [_f, str(maat), kid, str(nu[kid])])
				print("[f] %d %s staat=%s xz=%.2f,%.2f staand=%d sn=%s pb=%s" % [_f, str(maat), d.staat, d.x, d.z, Hits._staande_vak.size(), str(nu.get("spel_snoeppot", "")), str(nu.get("prikbord", ""))])
			for id in nu.keys():
				if str(id).begins_with(Ui.PLAAT):
					continue
				if not geschiedenis.has(id):
					geschiedenis[id] = []
				(geschiedenis[id] as Array).append(nu[id])
		for id in geschiedenis.keys():
			var r: Array = geschiedenis[id]
			var heen := 0
			for i in range(2, r.size()):
				var a: Rect2 = r[i - 2]
				var b: Rect2 = r[i - 1]
				var c: Rect2 = r[i]
				if not a.is_equal_approx(b) and a.is_equal_approx(c):
					heen += 1
					if heen <= 6:
						print("[flikker] %s %s f%d: %s <-> %s" % [str(maat), id, i, str(a), str(b)])
			gelijk(heen, 0, "%s: %s springt niet heen en weer" % [str(maat), id])
		await _hotel_af(h)
	Ui.zet_rust_modus(rust)
	State.s = bewaard
