extends Proef
## The lift between the floors (owner, 2026-09-24: "Ik wil de winkels op een
## andere etage. Het is de bedoeling dat het hotel heel groot en hoog aanvoelt
## net als Habbo Hotel. Op de begane grond zijn enkel de buiten dingen als het
## zwembad en de tuin"; stairs from 2026-09-25, a flight up and a flight down
## from 2026-10-01, and the lift with its panel of floors again since
## 2026-11-19: "Ik wil de trap weghalen en weer vervangen voor een selectie
## menu").  The floors themselves are data and `test_rooms.gd` holds them; this
## is what the child meets, on the real shell: ONE lift opening on every floor,
## with one sign, a tap opens the lift's panel (the tower of the map), a room
## tapped there is where you go — any floor in one ride, the camera and the
## lift's hum going that way — and a guest takes the lift as one step.

## The shells of the suite: tablet landscape and portrait, phone portrait and
## landscape.
const SCHERMEN := [Vector2i(1024, 768), Vector2i(768, 1024), Vector2i(360, 740),
	Vector2i(740, 360)]

## The room the lift stops in on every floor, top down.
const LIFTKAMERS := ["raketbasis", "berghut", "klokzolder", "glijbaan", "dakterras", "speelzaal",
	"winkels", "gang", "receptie", "wasserij", "liftkamer"]

var _gevraagd: Array[String] = []

func _boom() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _frames(n: int) -> void:
	for _f in n:
		await _boom().process_frame

## The whole shell in a SubViewport, with a fresh hotel — as `test_hits.gd`
## builds it: the camera only moves when a viewport is registered.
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
	Hotel.start()
	await _frames(4)
	var kader: Control = shell.get_node("Scherm/Kolom/Middenrij/Kaderdoos/Kader")
	return {"vp": vp, "shell": shell, "kader": kader}

func _hotel_af(h: Dictionary) -> void:
	Ui.blad_dicht()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	(h["vp"] as SubViewport).queue_free()
	await _boom().process_frame
	Ui.registreer_lagen(null, null, null)
	State.nieuw_spel()

func _naar(kamer: String) -> void:
	Hotel.naar_kamer(kamer)
	await _frames(3)

## Until the camera has stopped sliding (a headless frame can be much shorter
## than a drawn one), at most a few hundred frames.
func _tot_stil() -> void:
	for _f in 400:
		if not World.reist():
			break
		await _boom().process_frame
	await _frames(3)

## The tower on the open sheet, or null.
func _toren() -> UiPlattegrond:
	if Ui.bladlaag == null:
		return null
	var gevonden := Ui.bladlaag.find_children("*", "UiPlattegrond", true, false)
	return null if gevonden.is_empty() else gevonden[0] as UiPlattegrond

# ------------------------------------------------------------------ de lift

## The lift stops once on every floor, in the room it always stopped in, and
## nowhere else; the stairs are gone from the data altogether.
func test_de_lift_komt_een_keer_op_elke_verdieping() -> void:
	gelijk(Rooms.lift_kamers(), LIFTKAMERS as Array[String], "de lift, van boven naar beneden")
	gelijk(Rooms.lift_kamers().size(), Rooms.etages().size(), "één liftkamer per verdieping")
	for kamer in Rooms.lijst():
		var r := Rooms.get_kamer(kamer)
		waar(r.get("trap") == null, "%s: geen trap meer" % kamer)
		waar(LIFTKAMERS.has(kamer) == (not r.lift.is_empty()), "%s: een lift precies waar hij stopt" % kamer)
		waar(Rooms.lift_punt(kamer).is_empty() == r.lift.is_empty(), "%s: een liftpunt bij de lift" % kamer)

## The lift is ONE opening in a wall of its room: inside the wall, clear of every
## door in that wall (a frame post on each side).
func test_de_lift_is_een_opening_in_de_wand() -> void:
	for kamer in Rooms.lift_kamers():
		var r := Rooms.get_kamer(kamer)
		var gat: Dictionary = r.lift
		var a := float(gat["at"])
		var b := a + float(gat["breed"])
		var lang := float(r.w) if str(gat["wand"]) == "z" else float(r.d)
		waar(a >= 2.0 and b <= lang - 2.0, "%s: in de wand (%s..%s van %s)" % [kamer, a, b, lang])
		waar(not gat.has("op") and not gat.has("af"), "%s: geen vluchten, één opening" % kamer)
		for dr in r.deuren:
			if str(dr["wand"]) != str(gat["wand"]):
				continue
			var p := float(dr["at"])
			var q := p + float(dr["breed"])
			waar(b + 2.0 <= p or q + 2.0 <= a, "%s: de lift en de deur naar %s staan niet in elkaar"
				% [kamer, str(dr["naar"])])

## Every floor is ONE ride from every other: from every lift room to every other,
## however many floors apart, the way is one step, by lift, from its one point.
func test_elke_verdieping_is_een_rit() -> void:
	for van in Rooms.lift_kamers():
		var lp := Rooms.lift_punt(van)
		for naar in Rooms.lift_kamers():
			if van == naar:
				continue
			gelijk(Rooms.pad(van, naar).size(), 2, "%s -> %s: één keer de lift" % [van, naar])
			waar(Rooms.via_lift(van, naar), "%s -> %s gaat met de lift" % [van, naar])
			var dp := Rooms.deur(van, naar)
			gelijk(Vector2(dp.get("ix", -1.0), dp.get("iz", -1.0)), Vector2(lp.get("ix", -2.0), lp.get("iz", -2.0)),
				"%s -> %s: vanuit de lift" % [van, naar])
	waar(not Rooms.via_lift("receptie", "tuin"), "naar de tuin loop je, zonder lift")

# ------------------------------------------------------------------ de knop

## One sign on every lift — `🛗 Lift` — and none elsewhere, no old flight signs
## and no door sign per floor.  It is a door sign (`hotdeur`) that hangs at its
## opening (on a tablet ON it, the door sign rule), inside the frame, and no
## button of the room overlaps another, on every screen.
func test_elke_lift_heeft_een_bordje() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	for maat in SCHERMEN:
		var h: Dictionary = await _hotel_op(maat)
		var kader: Control = h["kader"]
		var tablet: bool = mini(maat.x, maat.y) >= 400
		for kamer in Rooms.lijst():
			await _naar(kamer)
			var wat := "%s %s" % [str(maat), kamer]
			for oud in ["trap_" + kamer, "trap_op_" + kamer, "trap_af_" + kamer]:
				waar(Hits.spot(oud) == null, "%s: geen trapbordje meer (%s)" % [wat, oud])
			for ander in Rooms.lift_kamers():
				waar(Hits.spot("deur_%s_%s" % [kamer, ander]) == null or not Rooms.via_lift(kamer, ander),
					"%s: geen deurknop per verdieping (%s)" % [wat, ander])
			var id := Hotel.lift_knop_id(kamer)
			var s := Hits.spot(id)
			waar((s != null) == LIFTKAMERS.has(kamer), "%s: een liftbordje precies waar de lift is" % wat)
			var dbg := Hits.debug()
			if s != null:
				waar(s.klas.contains("hotdeur"), "%s: %s is een deurbordje" % [wat, id])
				waar(s.knoop != null and s.knoop.visible, "%s: %s staat in beeld" % [wat, id])
				var knop := s.knoop as Button
				gelijk(knop.text if knop != null else "", "🛗 Lift", "%s: pictogram én woord" % wat)
				gelijk(Ui.mist_tekens("🛗 Lift"), [] as Array[String], "%s: elk teken bestaat in de letters" % wat)
				var vlak := World.vlak_van_lift(kamer)
				waar(vlak.size.x > 0.0 and vlak.size.y > 0.0, "%s: de lift heeft een vlak" % wat)
				var r: Rect2 = (dbg.get(id, {}) as Dictionary).get("rect", Rect2())
				var plek := str((dbg.get(id, {}) as Dictionary).get("deurplek", ""))
				waar(Hits.DEURPLEK.has(plek), "%s: %s staat op zijn opening of erboven (%s)" % [wat, id, plek])
				if tablet:
					gelijk(plek, "deur", "%s: op een tablet hangt %s midden op de lift" % [wat, id])
				var hart := vlak.get_center().x
				waar(r.position.x <= hart and r.end.x >= hart,
					"%s: %s hangt bij de lift (%s, lift %s)" % [wat, id, str(r), str(vlak)])
				waar(r.position.x >= -0.5 and r.end.x <= kader.size.x + 0.5,
					"%s: %s staat binnen het kader" % [wat, id])
			# nothing in the room overlaps anything else
			var rechthoeken := {}
			for k in dbg.keys():
				var sp := Hits.spot(k)
				if sp != null and is_instance_valid(sp.knoop) and sp.knoop.visible:
					rechthoeken[k] = dbg[k]["rect"]
					waar(not bool(dbg[k]["krap"]), "%s: %s heeft ruimte" % [wat, k])
			var ids: Array = rechthoeken.keys()
			for i in ids.size():
				for j in range(i + 1, ids.size()):
					var p: Rect2 = rechthoeken[ids[i]]
					var q: Rect2 = rechthoeken[ids[j]]
					waar(not p.grow(-0.5).intersects(q.grow(-0.5)),
						"%s: %s en %s overlappen niet (%s, %s)" % [wat, ids[i], ids[j], str(p), str(q)])
		await _hotel_af(h)
	Ui.zet_rust_modus(rust)
	State.s = bewaard

## A tap on the lift asks the shell for its panel, and the shell opens the tower
## under the lift's own title; a room tapped there is where you go — straight
## to any floor, the top from the cellar in one ride — and the panel closes.
## From every lift room, as a child rides the tower: cellar to roof and back.
func test_de_liftknop_opent_het_keuzemenu() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(false)
	var wakker: bool = Snd.get("_wakker")
	var uit: bool = Snd.get("_uit")
	Snd.set("_wakker", true)
	Snd.set("_uit", false)
	_gevraagd.clear()
	var h: Dictionary = await _hotel_op(SCHERMEN[0])
	rekenwacht_uit()                  # seven rides are fourteen free taps, two over the budget
	var luister := func(k: String) -> void: _gevraagd.append(k)
	Hotel.lift_gevraagd.connect(luister)
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	Snd.gespeeld.connect(hoor)
	await _naar("wasserij")
	await _tot_stil()
	# [from, to]: up five floors at once, down to a room that is not a lift room,
	# on to the lobby — and the whole tower (2026-12-31): from the machine room
	# under the cellar to the rocket, and back
	for rit in [["wasserij", "dakterras"], ["dakterras", "kamer1"], ["gang", "winkels"],
			["winkels", "receptie"], ["receptie", "liftkamer"], ["liftkamer", "raketbasis"],
			["raketbasis", "liftkamer"]]:
		var van: String = rit[0]
		var naar: String = rit[1]
		var wat := "%s -> %s" % [van, naar]
		if World.kamer_nu() != van:
			await _naar(van)
		await _tot_stil()
		gelijk(World.kamer_nu(), van, "%s: hier staan we" % wat)
		var s := Hits.spot(Hotel.lift_knop_id(van))
		waar(s != null and is_instance_valid(s.knoop), "%s: het liftbordje is er" % wat)
		if s == null or not is_instance_valid(s.knoop):
			break
		_gevraagd.clear()
		(s.knoop as BaseButton).emit_signal("pressed")
		await _frames(3)
		gelijk(_gevraagd, [van] as Array[String], "%s: de tik vraagt om de lift" % wat)
		gelijk(World.kamer_nu(), van, "%s: nog niet weg: eerst kiezen" % wat)
		waar(Ui.blad_open_nu(), "%s: het liftblad staat open" % wat)
		var kaart := _toren()
		waar(kaart != null, "%s: in het blad staat de toren" % wat)
		if kaart == null:
			break
		for kamer in Rooms.lijst():
			waar(kaart.knop_van(kamer) != null, "%s: %s staat op het liftblad" % [wat, kamer])
		waar(kaart.in_beeld().encloses(kaart.knop_van(van).get_rect()),
			"%s: het liftblad opent op de verdieping waar je staat" % wat)
		gehoord.clear()
		kaart.knop_van(naar).emit_signal("pressed")
		var zij: Vector2 = World.get("_reis_zij")
		gelijk(World.kamer_nu(), naar, "%s: in één rit" % wat)
		waar(World.reist(), "%s: de camera beweegt" % wat)
		var op := Rooms.etage(naar) > Rooms.etage(van)
		if op:
			waar(zij.x == 0.0 and zij.y < 0.0, "%s: omhoog komt de verdieping van boven (%s)" % [wat, str(zij)])
			waar(gehoord.has("lift_op") and not gehoord.has("lift_af"), "%s: de lift zoemt omhoog (%s)" % [wat, str(gehoord)])
		else:
			waar(zij.x == 0.0 and zij.y > 0.0, "%s: omlaag komt de verdieping van onder (%s)" % [wat, str(zij)])
			waar(gehoord.has("lift_af") and not gehoord.has("lift_op"), "%s: de lift zoemt omlaag (%s)" % [wat, str(gehoord)])
		await _frames(3)
		waar(not Ui.blad_open_nu(), "%s: het blad gaat dicht" % wat)
		if naar == "kamer1":
			await _tot_stil()
			await _naar("gang")
	await _tot_stil()
	Snd.gespeeld.disconnect(hoor)
	Hotel.lift_gevraagd.disconnect(luister)
	for p in Snd.get("_spelers"):
		(p as AudioStreamPlayer).stop()
		(p as AudioStreamPlayer).stream = null
	Snd._sfeer_stop()
	Snd.set("_wakker", wakker)
	Snd.set("_uit", uit)
	await _hotel_af(h)
	Ui.zet_rust_modus(rust)
	State.s = bewaard

## Where no lift stops there is nothing to ask for.
func test_geen_lift_waar_hij_niet_stopt() -> void:
	_gevraagd.clear()
	var luister := func(k: String) -> void: _gevraagd.append(k)
	Hotel.lift_gevraagd.connect(luister)
	waar(not Hotel.vraag_lift("tuin"), "in de tuin is geen lift")
	waar(not Hotel.vraag_lift("kamer1"), "in kamer 1 ook niet")
	waar(Hotel.vraag_lift("receptie"), "in de lobby wel")
	gelijk(_gevraagd, ["receptie"] as Array[String], "alleen de lobby vroeg erom")
	Hotel.lift_gevraagd.disconnect(luister)
	Ui.blad_dicht()

# ------------------------------------------------------------------ de rit

## To another floor by the room bar or the map you ride the lift as well: the
## new floor slides in from ABOVE going up and from BELOW going down, with the
## lift humming up or down; on the same floor it is the sideways slide and the
## door as always.
func test_een_andere_verdieping_is_een_liftrit() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(false)
	var wakker: bool = Snd.get("_wakker")
	var uit: bool = Snd.get("_uit")
	Snd.set("_wakker", true)
	Snd.set("_uit", false)
	var h: Dictionary = await _hotel_op(SCHERMEN[0])
	await _naar("receptie")
	await _frames(40)
	# what starts playing, straight from the signal: `gehoord()` keeps only the
	# last 32, so after a long suite its length says nothing
	var gehoord: Array[String] = []
	var hoor := func(naam: String) -> void: gehoord.append(naam)
	Snd.gespeeld.connect(hoor)
	# [from, to, up (+1) / down (-1) / same floor (0)]
	for rit in [["receptie", "winkels", 1], ["winkels", "wasserij", -1],
			["wasserij", "gang", 1], ["gang", "kamer1", 0], ["kamer1", "gang", 0],
			["gang", "receptie", -1], ["receptie", "tuin", 0]]:
		await _naar(str(rit[0]))
		await _frames(40)             # the last slide is done
		gehoord.clear()
		Hotel.naar_kamer(str(rit[1]))
		var zij: Vector2 = World.get("_reis_zij")
		var wat := "%s -> %s" % [rit[0], rit[1]]
		waar(World.reist(), "%s: de camera beweegt" % wat)
		match int(rit[2]):
			1:
				waar(zij.x == 0.0 and zij.y < 0.0, "%s: omhoog, de verdieping komt van boven (%s)" % [wat, str(zij)])
				waar(gehoord.has("lift_op") and not gehoord.has("lift_af"),
					"%s: de lift omhoog (%s)" % [wat, str(gehoord)])
			-1:
				waar(zij.x == 0.0 and zij.y > 0.0, "%s: omlaag, de verdieping komt van onder (%s)" % [wat, str(zij)])
				waar(gehoord.has("lift_af") and not gehoord.has("lift_op"),
					"%s: de lift omlaag (%s)" % [wat, str(gehoord)])
			_:
				waar(zij.y == 0.0 and zij.x != 0.0, "%s: op de verdieping schuift hij opzij (%s)" % [wat, str(zij)])
				waar(gehoord.has("deur") and not gehoord.has("lift_op") and not gehoord.has("lift_af"),
					"%s: een deur, geen lift (%s)" % [wat, str(gehoord)])
	await _frames(40)
	waar(not World.reist(), "de rit is voorbij")
	Snd.gespeeld.disconnect(hoor)
	for p in Snd.get("_spelers"):
		(p as AudioStreamPlayer).stop()
		(p as AudioStreamPlayer).stream = null
	Snd._sfeer_stop()
	Snd.set("_wakker", wakker)
	Snd.set("_uit", uit)
	await _hotel_af(h)
	Ui.zet_rust_modus(rust)
	State.s = bewaard

## `Snd.lift(op)`: a soft hum that glides up (or down) for the ride, then a
## ding-dong at `Snd.LIFT_DING` — two struck tones, the second later, rising
## going up and falling going down.  It fits its buffer, never clips, and has
## no noise in it, so it sounds the same every time.
func test_het_liftgeluid() -> void:
	waar(Snd.has_method("lift"), "Snd.lift() bestaat")
	waar(not Snd.has_method("trap"), "de voetstappen van de trap zijn weg")
	for naam in ["lift_op", "lift_af"]:
		waar(not Snd.namen().has(naam), "%s staat niet in de tabel van de HTML" % naam)
		var b := Snd.monster(naam)
		gelijk(b.size(), int(float(Snd.LENGTE[naam]) * Snd.SR) + 64, "%s: zo lang als LENGTE zegt" % naam)
		waar(Snd.monster(naam) == b, "%s: twee keer precies hetzelfde" % naam)
		waar(not Snd.is_ruis(naam), "%s: zonder ruis" % naam)
		var piek := _hard(b, 0.0, float(Snd.LENGTE[naam]))
		waar(piek > 0.05 and piek < 1.0, "%s: hoorbaar en zonder knip (%.3f)" % [naam, piek])
		# the hum: it starts at once and glides the right way
		waar(_hard(b, 0.0, 0.06) > 0.0, "%s: het zoemen begint meteen" % naam)
		var begin := _toon(b, 0.05, 0.15)
		var eind := _toon(b, 0.25, 0.36)
		if naam == "lift_op":
			waar(eind > begin * 1.08, "%s: het zoemen gaat omhoog (%.0f -> %.0f Hz)" % [naam, begin, eind])
		else:
			waar(eind < begin / 1.08, "%s: het zoemen zakt (%.0f -> %.0f Hz)" % [naam, begin, eind])
		# the chime: loud at LIFT_DING and again 0.36 s later
		var ding := _hard(b, Snd.LIFT_DING, Snd.LIFT_DING + 0.05)
		var dong := _hard(b, Snd.LIFT_DING + 0.36, Snd.LIFT_DING + 0.41)
		waar(ding > piek * 0.5, "%s: ding bij aankomst" % naam)
		waar(dong > piek * 0.4, "%s: en dong erna" % naam)

## The loudest sample between two moments, in seconds.
func _hard(b: PackedFloat32Array, van: float, tot: float) -> float:
	var uit := 0.0
	for i in range(int(van * Snd.SR), mini(b.size(), int(tot * Snd.SR))):
		uit = maxf(uit, absf(b[i]))
	return uit

## The pitch between two moments, in Hz, from the zero crossings.
func _toon(b: PackedFloat32Array, van: float, tot: float) -> float:
	var eerste := -1
	var laatste := -1
	var n := 0
	for i in range(int(van * Snd.SR) + 1, mini(b.size(), int(tot * Snd.SR))):
		if (b[i - 1] < 0.0) != (b[i] < 0.0):
			if eerste < 0:
				eerste = i
			laatste = i
			n += 1
	if n < 2:
		return 0.0
	return float(n - 1) * 0.5 * float(Snd.SR) / float(laatste - eerste)

# ------------------------------------------------------------------ een gast

## A guest on his way from the lobby to a room upstairs walks into the lift and
## steps out of it on the guest floor — the lift is one step of his route.
func test_een_gast_neemt_de_lift() -> void:
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	World.zet("t_lift", "receptie", 72.0, 90.0, {"kind": "hond"})
	var route := World.reis("t_lift", "kamer2", {"x": 60.0, "z": 60.0, "na": "wacht"})
	gelijk(route, ["receptie", "gang", "kamer2"], "met de lift naar de gang, dan de kamer in")
	var d := World.dier("t_lift")
	gelijk(d.kamer, "kamer2", "hij is er")
	World.weg("t_lift")
	# and from the shops to the pool: down in the lift, out the back door
	World.zet("t_lift", "winkels", 60.0, 60.0, {"kind": "poes"})
	gelijk(World.reis("t_lift", "zwembad"), ["winkels", "receptie", "tuin", "zwembad"],
		"de winkels uit, met de lift omlaag, de tuin door")
	World.weg("t_lift")
	Ui.zet_rust_modus(rust)

## On the think tick, step by step: the last place he stood in the room he
## leaves is the lift's point there, and the first in the room he enters the
## lift's point of that floor — up or down, however many floors.
func test_hij_stapt_in_en_uit_de_lift() -> void:
	Rooms.herstel()
	var was: bool = Ui.rust_modus()
	Ui.set("_rust", false)
	for rit in [["receptie", "gang"], ["speelzaal", "receptie"], ["winkels", "wasserij"],
			["wasserij", "dakterras"]]:
		var van: String = rit[0]
		var naar: String = rit[1]
		var wat := "%s -> %s" % [van, naar]
		var start := Vector2(Rooms.get_kamer(van).plekken[0][0], Rooms.get_kamer(van).plekken[0][1])
		var d := World.zet("t_rit", van, start.x, start.y, {"kind": "konijn"})
		var route := World.reis("t_rit", naar, {"na": "wacht"})
		gelijk(route, [van, naar], "%s: één keer de lift" % wat)
		var weg := Vector2.INF
		var aan := Vector2.INF
		var vorig := Vector2(d.x, d.z)
		var t := 0
		while d.kamer == van and t < 3000:
			vorig = Vector2(d.x, d.z)
			World._tik()
			t += 1
		weg = vorig
		if d.kamer == naar:
			aan = Vector2(d.x, d.z)
		gelijk(d.kamer, naar, "%s: hij nam de lift" % wat)
		var uit_lp := Rooms.lift_punt(van)
		var in_lp := Rooms.lift_punt(naar)
		var uit_p := Vector2(uit_lp["ix"], uit_lp["iz"])
		var in_p := Vector2(in_lp["ix"], in_lp["iz"])
		waar(weg.distance_to(uit_p) <= 3.0, "%s: hij liep de lift in (%s, lift %s)" % [wat, str(weg), str(uit_p)])
		waar(aan.distance_to(in_p) <= 3.0, "%s: hij komt uit de lift (%s, lift %s)" % [wat, str(aan), str(in_p)])
		World.weg("t_rit")
	Ui.set("_rust", was)
	World.naar("receptie")
