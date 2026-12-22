extends RefCounted
## One game in the REAL shell on an upright phone (`Ui.staand`), for the test of
## that game: the shell is built on a screen of this size, `wereld` puts the
## guests in the hotel, the game starts, `fn(wat)` looks and plays, and
## everything is put back.  Reduced motion, so the animal of the turn is there at
## once.  Used by `games/<id>/test_<id>.gd`, "de staande telefoon".

## The S23 in a Chrome tab and full screen: the lowest and the highest room part
## on a 360 wide phone.
const SCHERMEN := [Vector2i(360, 660), Vector2i(360, 780)]

static func speel(proef: Proef, spel: String, maat: Vector2i, wereld: Callable, fn: Callable) -> void:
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
	await frames(4)
	wereld.call()
	Hotel.start()
	await frames(4)
	proef.waar(Games.start(spel), "%s: het spel start" % str(maat))
	await frames(4)
	proef.waar(Ui.staand(), "%s: een staande telefoon" % str(maat))
	await fn.call(str(maat))
	Games.stop()
	await frames(2)
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	vp.queue_free()
	await boom.process_frame
	Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)
	Ui.zet_rust_modus(rust_voor)
	Games.hersteek()

static func frames(n: int) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

## Where `Hits` put this element down; an empty rectangle when it is not there.
static func vak(id: String) -> Rect2:
	var dbg := Hits.debug()
	return dbg[id]["rect"] if dbg.has(id) else Rect2()

## Two rectangles share a piece of the screen (a hair does not count).
static func raakt(a: Rect2, b: Rect2) -> bool:
	var s := a.intersection(b)
	return s.size.x > 0.5 and s.size.y > 0.5

## The big view `id` stands whole in the room part, and nowhere over the animal
## of the turn or his name plate.
static func bord_vrij(proef: Proef, id: String, gast: String, wat: String) -> void:
	var r := vak(id)
	proef.waar(r.size.x > 0.0, "%s: %s staat er" % [wat, id])
	proef.waar(Ui.kamer_deel().grow(0.5).encloses(r), "%s: %s staat heel in de kamer (%s)" % [wat, id, str(r)])
	var dier := World.vlak_van_dier(gast)
	proef.waar(dier.size.x > 0.0 and Ui.kamer_deel().grow(4.0).encloses(dier),
		"%s: het dier van de beurt is heel in beeld (%s)" % [wat, str(dier)])
	proef.waar(not raakt(r, dier), "%s: %s raakt het dier niet (%s, %s)" % [wat, id, str(r), str(dier)])
	var plaat := vak(Ui.PLAAT + gast)
	proef.waar(not raakt(r, plaat), "%s: %s raakt zijn naambordje niet (%s, %s)" % [wat, id, str(r), str(plaat)])
