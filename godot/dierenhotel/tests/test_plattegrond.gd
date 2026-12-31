extends Proef
## The map sheet (`ui/plattegrond.gd`), opened exactly as `scenes/main.gd`
## opens it, on six frames.
##
## What shipped broken and what these assertions hold on to: the cells were
## stretched into 530 unit columns and every word was drawn half a sheet to the
## right of its own cell, because a `Button` never sorts an anchored child.  So
## nothing here trusts the node tree: every assertion is on `get_global_rect()`
## — of the button of every room `Rooms` has, and of the two labels inside each
## of them.

## The big frame, a phone's, a phone's on its side; and the three the tower was
## drawn for: the S23 in a Chrome tab, an upright tablet in its units, a phone
## on its side of 412 high.
const FRAMES := [Vector2(1000, 648), Vector2(326, 402), Vector2(534, 289), Vector2(360, 660),
	Vector2(480, 640), Vector2(915, 412)]

var _laag: Control = null

var _gekozen: Array[String] = []

func _op(kader: Vector2) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Ui.blad_dicht()
	Hits.wis_alles()
	Ui.registreer_lagen(null, null, null)
	if _laag != null:
		_laag.queue_free()
		_laag = null

## The sheet as `scenes/main.gd::_plattegrond` builds it, three frames later.
func _open(kader: Vector2) -> Array:
	_op(kader)
	var kaart := UiPlattegrond.new()
	kaart.bouw(Ui.maten)
	kaart.kamer_gekozen.connect(func(id: String) -> void:
		_gekozen.append(id))
	var blad := Ui.blad_open({"titel": UiTekst.KAART_TITEL, "hint": UiTekst.KAART_HINT,
		"inhoud": [kaart], "knoppen": [{"id": "sluit", "tekst": UiTekst.SLUITEN}]})
	var boom := Engine.get_main_loop() as SceneTree
	for _f in 3:
		await boom.process_frame
	return [blad, kaart]

# ------------------------------------------------------------------ de maat

func test_acht_kamers_op_hun_plek() -> void:
	for kader in FRAMES:
		var uit: Array = await _open(kader)
		var blad: UiBlad = uit[0]
		var kaart: UiPlattegrond = uit[1]
		waar(blad != null, "het blad opent bij %s" % str(kader))
		if blad == null:
			_af()
			continue
		var tafel := UiPlattegrond.kaart()
		gelijk(tafel.size(), Rooms.lijst().size(),
			"de tabel heeft een vak per kamer van het hotel")
		# every room of the hotel, not every row of the table: a room added
		# without its cell has to fail here (R1)
		for id in Rooms.lijst():
			waar(tafel.has(id), "%s staat in de tabel" % id)
			gelijk(kaart.plek_van(id), tafel.get(id, Vector2i.ZERO),
				"%s staat op de kaart waar de tabel zegt" % id)
			var knop: Button = kaart.knop_van(id)
			waar(knop != null, "%s heeft een cel bij %s" % [id, str(kader)])
			if knop != null:
				gelijk(knop.text, "", "de knop tekent zelf geen tekst (%s)" % id)
				gelijk(knop.tooltip_text, UiTekst.ga_naar(Rooms.get_kamer(id).naam),
					"de cel zegt waar hij heen gaat (%s)" % id)
		_af()

## The tower rolls in a window of its own (2026-12-31: eleven floors fit no
## screen).  The SHEET fits: its title, the window and its button stand on the
## glass together and the sheet itself never scrolls.  The plan is as wide as the
## window allows, every cell in it a tap target with its picture and its whole
## word inside it.
func test_cellen_passen_op_het_blad() -> void:
	for kader in FRAMES:
		var uit: Array = await _open(kader)
		var blad: UiBlad = uit[0]
		var kaart: UiPlattegrond = uit[1]
		if blad == null:
			_af()
			continue
		var paneel: Control = blad.get_node("Midden/Blad")
		var rol: Control = blad.get_node("Midden/Blad/Rol")
		var kolom: Control = blad.get_node("Midden/Blad/Rol/Kolom")
		var vel := kaart.vel()
		var pr := paneel.get_global_rect().grow(0.5)
		var vr := kaart.get_global_rect()
		print("[maat] plattegrond %s: cel %s gat %.0f schacht %.0f toren %s venster %s blad %s rol %s"
			% [str(kader), str(kaart.celmaat()), kaart.gat(), kaart.schacht(), str(vel.size),
				str(vr.size), str(kolom.size), str(rol.size)])
		waar(Rect2(Vector2.ZERO, kader).grow(0.5).encloses(pr.grow(-0.5)),
			"het vel staat op het scherm bij %s (%s)" % [str(kader), str(pr)])
		waar(kolom.size.y <= rol.size.y + 0.5, "het blad zelf hoeft niet te rollen bij %s (%s in %s)"
			% [str(kader), str(kolom.size), str(rol.size)])
		var sluit := blad.find_child("Ksluit", true, false) as Control
		for deel: Control in [kaart, sluit]:
			waar(pr.encloses(deel.get_global_rect()), "%s staat heel op het vel bij %s (%s in %s)"
				% [deel.name, str(kader), str(deel.get_global_rect()), str(pr)])
		waar(vr.size.y >= UiPlattegrond.VENSTER_MIN - 0.5, "het venster laat meer dan een etage zien bij %s (%s)"
			% [str(kader), str(vr.size)])
		waar(vel.size.y > vr.size.y, "en de toren is hoger dan het venster bij %s" % str(kader))
		waar(vel.get_global_rect().position.x >= vr.position.x - 0.5 and vel.get_global_rect().end.x <= vr.end.x + 0.5,
			"de toren past in de breedte bij %s (%s in %s)" % [str(kader), str(vel.get_global_rect()), str(vr)])
		waar(kaart.lijnen() >= UiPlattegrond.rijen(),
			"elke etage heeft minstens een regel bij %s" % str(kader))
		# the lift shaft stays a narrow column: every floor button left of the
		# first room column, inside the tower
		var eerste := INF
		for id in Rooms.lift_kamers():
			eerste = minf(eerste, kaart.knop_van(id).position.x)
		for e in Rooms.etages():
			var lk := kaart.etage_knop(e)
			waar(lk.size.x >= 20.0, "etage %s heeft een etageknop bij %s (%s)" % [e, str(kader), str(lk)])
			waar(lk.position.x >= 0.0 and lk.end.x <= eerste,
				"de etageknop van etage %s staat in de liftschacht bij %s (%s, kolom 1 op %.1f)"
					% [e, str(kader), str(lk), eerste])
		var toren := Rect2(Vector2.ZERO, vel.size)
		for id in Rooms.lijst():
			var knop: Button = kaart.knop_van(id)
			if knop == null:
				continue
			var kr := knop.get_global_rect()
			waar(kr.size.x >= 48.0 and kr.size.y >= 48.0,
				"%s is een tikdoel bij %s (%s)" % [id, str(kader), str(kr.size)])
			waar(toren.encloses(knop.get_rect()), "%s staat in de toren bij %s (%s in %s)"
				% [id, str(kader), str(knop.get_rect()), str(toren)])
			for naam in ["Icoon", "Naam"]:
				var l: Label = knop.get_node_or_null(naam)
				waar(l != null, "%s heeft een %s" % [id, naam])
				if l == null:
					continue
				waar(not l.text.strip_edges().is_empty(), "%s: %s is geen lege regel" % [id, naam])
				waar(l.get_theme_font_size("font_size") >= UiThema.VLOER, "%s: %s blijft leesbaar bij %s"
					% [id, naam, str(kader)])
				waar(kr.grow(0.5).encloses(l.get_global_rect()),
					"%s: %s staat in de cel bij %s (%s in %s)"
						% [id, naam, str(kader), str(l.get_global_rect()), str(kr)])
		_af()

## The map opens on the floor the child is on, in the middle of the window as far
## as the tower reaches — from the deepest cellar to the rocket — and, when a room
## just opened, on that one.  Every room can be rolled into the window, and where
## the tower goes on behind an edge the map says so.
func test_de_toren_opent_bij_het_kind() -> void:
	var was := World.kamer_nu()
	var aan := Avontuur.aan
	for kader in [Vector2(360, 660), Vector2(1000, 648), Vector2(915, 412)]:
		for id in ["receptie", "raketbasis", "aquarium", "winkels", "klokzolder"]:
			World.naar(id)
			var uit: Array = await _open(kader)
			var kaart: UiPlattegrond = uit[1]
			gelijk(kaart.doel_kamer(), id, "%s: de kaart gaat naar %s" % [str(kader), id])
			_in_het_midden(kaart, id, "%s %s" % [str(kader), id])
			gelijk(kaart.meer_boven(), kaart.in_beeld().position.y > 1.0, "%s %s: boven is er meer, of niet" % [str(kader), id])
			waar(kaart.meer_boven() or kaart.meer_onder(), "%s %s: de toren loopt door" % [str(kader), id])
			if id == "raketbasis":
				waar(not kaart.meer_boven() and kaart.meer_onder(), "%s: bij de raket is het dak eraf" % str(kader))
			_af()
	# the room that opened last and was not visited yet goes first
	Avontuur.aan = true
	var bewaard := State.s.duplicate(true)
	World.naar("receptie")
	State.s["avontuur"] = {"ster": 12, "open": ["zwembad", "kas", "liftkamer"], "vrij": false, "nieuw": "liftkamer"}
	var uit2: Array = await _open(Vector2(360, 660))
	gelijk((uit2[1] as UiPlattegrond).doel_kamer(), "liftkamer", "een nieuwe kamer staat in het midden")
	_in_het_midden(uit2[1], "liftkamer", "nieuw")
	_af()
	State.s = bewaard
	Avontuur.aan = aan
	World.naar(was)

func _in_het_midden(kaart: UiPlattegrond, id: String, wat: String) -> void:
	var knop := kaart.knop_van(id).get_rect()
	var zicht := kaart.in_beeld()
	waar(zicht.encloses(knop), "%s: de kamer staat heel in beeld (%s in %s)" % [wat, str(knop), str(zicht)])
	var af := absf(knop.get_center().y - zicht.get_center().y)
	var eind := zicht.position.y < 1.0 or zicht.end.y > kaart.vel().size.y - 1.0
	waar(af <= 1.5 or eind, "%s: in het midden, of de toren is op (%.1f ernaast)" % [wat, af])

## A finger that rolls the tower picks no room: not the cell it started on, and
## not the one under the touch that stops a tower still rolling.
func test_een_veeg_kiest_geen_kamer() -> void:
	var uit: Array = await _open(Vector2(360, 660))
	var kaart: UiPlattegrond = uit[1]
	_gekozen.clear()
	var knop := kaart.knop_van("tuin")
	var rol := knop.get_parent().get_parent() as ScrollContainer
	waar(rol != null and rol.scroll_deadzone >= 8, "een trillende tik is geen veeg")
	gelijk(knop.mouse_filter, Control.MOUSE_FILTER_PASS, "een cel geeft de vinger door aan het venster")
	rol.scroll_started.emit()
	knop.pressed.emit()
	gelijk(_gekozen.size(), 0, "het einde van een veeg is geen tik")
	knop.button_down.emit()                  # a touch while it still rolls ...
	rol.scroll_ended.emit()                  # ... stops it
	await (Engine.get_main_loop() as SceneTree).process_frame
	knop.pressed.emit()
	gelijk(_gekozen.size(), 0, "en de tik die hem stilzet ook niet")
	knop.button_down.emit()
	knop.pressed.emit()
	gelijk(_gekozen, ["tuin"] as Array[String], "daarna is een tik weer een tik")
	_af()

## The map is a tower (owner, 2026-09-24): every floor is one row, a higher
## floor is higher on the sheet, the stairs' rooms stand in the first room
## column one above the other, and every floor button sits in the shaft on the
## middle of its own row.
func test_de_plattegrond_is_een_toren() -> void:
	var uit: Array = await _open(Vector2(1000, 648))
	var kaart: UiPlattegrond = uit[1]
	var vorige := -INF
	var lift_x := NAN
	for e in Rooms.etages():
		var ids := Rooms.op_etage(e)
		waar(not ids.is_empty(), "etage %s heeft kamers" % e)
		if ids.is_empty():
			continue
		var y0 := kaart.knop_van(ids[0]).get_global_rect().position.y
		for id in ids:
			var r := kaart.knop_van(id).get_global_rect()
			waar(absf(r.position.y - y0) <= 0.5,
				"%s staat op de rij van etage %s (%.1f vs %.1f)" % [id, e, r.position.y, y0])
			gelijk(kaart.plek_van(id).y, Rooms.etages().find(e) + 1,
				"%s staat in de rij van zijn etage" % id)
		waar(y0 > vorige + 0.5, "etage %s staat onder de etage erboven (%.1f > %.1f)"
			% [e, y0, vorige])
		vorige = y0
		var lift := Rooms.lift_kamer(e)
		if not lift.is_empty():
			gelijk(kaart.plek_van(lift).x, 1, "de lift van etage %s staat vooraan (%s)" % [e, lift])
			var lx := kaart.knop_van(lift).position.x
			if is_nan(lift_x):
				lift_x = lx
			waar(absf(lx - lift_x) <= 0.5, "%s staat in de liftkolom (%.1f vs %.1f)"
				% [lift, lx, lift_x])
			var cel := kaart.knop_van(lift).get_rect()
			var knop := kaart.etage_knop(e)
			waar(absf(knop.get_center().y - cel.get_center().y) <= 0.5,
				"de etageknop van etage %s staat midden op zijn rij" % e)
			waar(knop.end.x <= cel.position.x, "en links van %s, in de liftschacht" % lift)
	# the building reads top-down: the guest rooms over the lobby, the lobby on the
	# ground, the laundry in the cellar
	var gang := kaart.knop_van("gang").get_global_rect()
	var receptie := kaart.knop_van("receptie").get_global_rect()
	var wasserij := kaart.knop_van("wasserij").get_global_rect()
	waar(gang.end.y <= receptie.position.y, "de gang ligt boven de receptie")
	waar(wasserij.position.y >= receptie.end.y, "de wasserij ligt onder de receptie")
	# on the big screen no floor wraps: every floor is one row of the tower
	gelijk(kaart.per_lijn(), UiPlattegrond.kolommen(), "op het grote scherm loopt geen etage door")
	gelijk(kaart.lijnen(), UiPlattegrond.rijen(), "een regel per etage")
	# 2026-10-07: the bakery behind the kitchen ends the first floor, the post
	# room behind the glass house ends the ground floor
	gelijk(UiPlattegrond.rij_van(1),
		["gang", "kamer1", "kamer2", "keuken", "bakkerij"] as Array[String],
		"de eerste verdieping: de gang bij de lift, dan de kamers erlangs, de bakkerij achter de keuken")
	gelijk(UiPlattegrond.rij_van(0),
		["receptie", "tuin", "zwembad", "kas", "postkamer"] as Array[String],
		"de begane grond: receptie, tuin, en door de tuin naar buiten, de postkamer achter de kas")
	gelijk(UiPlattegrond.rij_van(3), ["speelzaal", "muziekkamer"] as Array[String],
		"de speelzaal bij de lift, de muziekkamer ernaast")
	# 2026-12-31: the fair and the circus on the roof, the slim tower over it with
	# a room a floor, and the cellars
	gelijk(UiPlattegrond.rij_van(4), ["dakterras", "kermis", "circus"] as Array[String],
		"op het dak: het terras bij de lift, dan de kermis en het circus")
	gelijk(UiPlattegrond.rij_van(-1), ["wasserij", "kelder", "badhuis"] as Array[String], "de kelder")
	gelijk(UiPlattegrond.rij_van(-2), ["liftkamer", "aquarium"] as Array[String], "en de kelder daaronder")
	gelijk(kaart.dak_etage(), 4, "het dakterras is het dak")
	for e in Rooms.etages():
		gelijk(kaart.in_toren(e), e > 4, "etage %d staat in de slanke toren of niet" % e)
	for id in ["raketbasis", "berghut", "klokzolder", "glijbaan"]:
		waar(kaart.knop_van(id).get_rect().end.x <= kaart.toren_breed(), "%s staat in de slanke toren" % id)
	waar(kaart.toren_breed() < kaart.vel().size.x * 0.5, "die maar een deel van de lucht vult (%.0f van %.0f)"
		% [kaart.toren_breed(), kaart.vel().size.x])
	# the ground lies between the ground floor and the cellars, the roof edge under
	# the roof's own floor
	waar(kaart.grond_y() >= kaart.knop_van("receptie").get_rect().end.y
		and kaart.grond_y() < kaart.knop_van("wasserij").position.y, "het gras ligt tussen de begane grond en de kelder")
	waar(kaart.dak_y() >= kaart.knop_van("dakterras").get_rect().end.y
		and kaart.dak_y() < kaart.knop_van("speelzaal").position.y, "de dakrand ligt onder het dakterras")
	# what the picture is drawn from: every floor a slice of the building, top down,
	# no gap between them but the roof edge and the grass
	var maten := kaart.beeld_maten()
	gelijk((maten["rijen"] as Array).size(), Rooms.etages().size(), "een plak per etage")
	var onder := 0.0
	for r in maten["rijen"]:
		waar(float(r["top"]) >= onder - 0.5 and float(r["top"]) - onder <= UiPlattegrond.DAK + 0.5,
			"etage %d sluit aan op die erboven (%.0f na %.0f)" % [int(r["e"]), float(r["top"]), onder])
		for id in r["kamers"]:
			waar((r["kamers"][id] as Rect2).position.y >= float(r["top"]) - 0.5
				and (r["kamers"][id] as Rect2).end.y <= float(r["vloer"]) + 0.5, "%s staat op zijn etage" % id)
		for vak: Rect2 in r["leeg"]:
			for id in Rooms.lijst():
				waar(not vak.intersects(kaart.knop_van(id).get_rect()), "een raam staat niet achter %s" % id)
		onder = float(r["vloer"])
	# every door between two cells side by side, once per pair: on the first floor
	# gang|kamer1 (kamer 2 and the kitchen also open onto the gang but cannot
	# stand beside it in one row) and bakkerij|keuken, on the ground floor
	# receptie|tuin, the gate tuin|zwembad and kas|postkamer (the tuin's door
	# to the kas is not a neighbour), on the third muziekkamer|speelzaal, on the
	# roof the two gates of the fair, and three in the cellars; the floors of one
	# room have none, and the lift is the shaft, not a door
	gelijk(kaart.deursleutels(), ["aquarium|liftkamer", "badhuis|kelder", "bakkerij|keuken", "circus|kermis",
		"dakterras|kermis", "gang|kamer1", "kas|postkamer", "kelder|wasserij", "muziekkamer|speelzaal",
		"receptie|tuin", "tuin|zwembad"] as Array[String], "de deuren die de toren tekent")
	gelijk(kaart.deurparen(), 11, "elf deuren tussen buren")
	# the floor in view wears the band
	gelijk(kaart.band_rij(), Rooms.etages().find(Rooms.etage(World.kamer_nu())) + 1
		if Rooms.bestaat(World.kamer_nu()) else 0, "de etage in beeld heeft de zonnige band")
	_af()

## 2026-10-07: five rooms on the ground floor and five on the first do not fit
## the phone's sheet in one row (five cells of 56 and the shaft need 322 of its
## 274 units), so a floor goes on over a second line: under its first, in its
## own band, the stairs' room still first.  Every room keeps a whole word and a
## whole tap target, the floors keep their order top-down, and the tower stays
## exactly as wide as the sheet.
func test_een_etage_loopt_door_op_een_smal_blad() -> void:
	var uit: Array = await _open(Vector2(326, 402))
	var kaart: UiPlattegrond = uit[1]
	waar(kaart.per_lijn() < UiPlattegrond.kolommen(),
		"op de telefoon passen niet alle kamers van een etage op een regel (%d < %d)"
			% [kaart.per_lijn(), UiPlattegrond.kolommen()])
	waar(kaart.per_lijn() >= 2, "maar wel meer dan een")
	waar(kaart.lijnen() > UiPlattegrond.rijen(), "dus een etage loopt door op een tweede regel")
	var vorige_onder := -INF
	for e in Rooms.etages():
		var ids := UiPlattegrond.rij_van(e)
		var boven := INF
		var onder := -INF
		for i in ids.size():
			var r := kaart.knop_van(ids[i]).get_rect()
			boven = minf(boven, r.position.y)
			onder = maxf(onder, r.end.y)
			# line by line, left to right: cell i is in column i % k of line i / k
			var eerste := kaart.knop_van(ids[i - i % kaart.per_lijn()]).get_rect()
			waar(absf(r.position.y - eerste.position.y) <= 0.5,
				"%s staat op de regel van %s" % [ids[i], ids[i - i % kaart.per_lijn()]])
			if i % kaart.per_lijn() == 0 and i > 0:
				var boven_buur := kaart.knop_van(ids[i - kaart.per_lijn()]).get_rect()
				waar(r.position.y > boven_buur.end.y and absf(r.position.x - boven_buur.position.x) <= 0.5,
					"%s begint de volgende regel van etage %d, onder %s" % [ids[i], e, ids[i - kaart.per_lijn()]])
			var nm: Label = kaart.knop_van(ids[i]).get_node("Naam")
			var f := nm.get_theme_font("font")
			waar(f.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_CENTER, -1,
				nm.get_theme_font_size("font_size")).x <= nm.size.x + 0.5,
				"%s: het woord past heel op een regel (%s)" % [ids[i], nm.text])
		waar(boven > vorige_onder, "etage %d staat onder de etage erboven" % e)
		vorige_onder = onder
		var lift := Rooms.lift_kamer(e)
		if not lift.is_empty():
			gelijk(ids[0], lift, "etage %d begint bij de lift" % e)
			var knop := kaart.etage_knop(e)
			var cel := kaart.knop_van(lift).get_rect()
			waar(absf(knop.get_center().y - cel.get_center().y) <= 0.5,
				"de etageknop van etage %d staat midden op zijn eerste regel" % e)
	_af()

## The tap: `scenes/main.gd` closes the sheet and walks to the room, so the
## signal is the whole contract.
func test_tik_kiest_de_kamer() -> void:
	_gekozen.clear()
	var uit: Array = await _open(Vector2(1000, 648))
	var knop: Button = uit[1].knop_van("tuin")
	knop.emit_signal("pressed")
	gelijk(_gekozen.size(), 1, "één tik, één keus")
	gelijk(_gekozen[0] if not _gekozen.is_empty() else "", "tuin",
		"een tik op de tuin kiest de tuin")
	_af()
