extends Proef
## The room bar (`ui/kamerbalk.gd`) carries the rooms the hotel HAS — twenty-five
## since 2026-12-31 — plus the map chip, and counts them from `Rooms.lijst()`,
## never from this file.
##
## The bar names no number anywhere; this file is what keeps that honest.  It
## lays the bar out exactly as `scenes/main.gd::_zet_balk` does, on the four
## screens of the ticket, and then does it again with two rooms that do not
## exist yet — because that is the day a shape has to give way, and a room is
## added in a later batch by someone who will not be reading this file.
##
## The three shapes (architecture.md §4.5): the wrapping grid, the three-column
## rail beside the frame in the compact landscape shell, and one scrolling row
## on a phone in portrait.

## The four screens, in CSS px.
const SCHERMEN := [Vector2(1024, 768), Vector2(768, 1024), Vector2(360, 740),
	Vector2(740, 360)]
## The world frames they produce, measured on the real shell by
## `test_ui.gd::test_shell_op_vijf_schermen` (it prints them on every run) and
## pasted here so this file does not have to build a window.  They decide the
## font sizes, so they are not guessed.
const KADERS := [Vector2(990, 637), Vector2(734, 788), Vector2(326, 558),
	Vector2(558, 289)]
## What the compact shell has left for the rail at 740 x 360: 360 units minus
## the 4 + 4 safe area, minus the 49 unit chrome (measured in the same print)
## and the 8 units of column separation.
const RAIL_HOOGTE := 295.0
## Two rooms the hotel does not have yet, so the bar is measured at its future
## size today (it began as the two rooms of §3.5, which opened long ago).
const EXTRA := [["zolder", "🧸", "Zolder"], ["serre", "🪴", "Serre"]]

var _laag: Control = null
var _balk: UiKamerbalk = null

# ------------------------------------------------------------------ opbouw

## The bar as the shell builds it for this screen.  `extra` adds the rooms of
## §3.5 as chips: `vul()` reads `Rooms`, and this test must not touch `Rooms`
## (a room is added in a later batch), so it borrows the bar's own chip maker.
func _op(scherm: Vector2, kader: Vector2, extra := false) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = scherm
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	Ui.zet_scherm(scherm)
	World.meet(Rect2(Vector2.ZERO, kader))
	_balk = UiKamerbalk.new()
	_laag.add_child(_balk)
	_balk.bouw(Ui.maten)
	if extra:
		for rij in EXTRA:
			_balk._chips[rij[0]] = _balk._chip(rij[0], rij[1], rij[2],
				UiTekst.ga_naar(rij[2]))

func _af() -> void:
	Hits.wis_alles()
	Ui.registreer_lagen(null, null, null)
	Ui.vergeet_scherm()
	if _laag != null:
		_laag.queue_free()
		_laag = null
	_balk = null

## Is this screen compact landscape / a portrait phone?  The ladder of
## `scenes/main.gd::_pas_shell`, and the width the bar is handed there.
func _rail(scherm: Vector2) -> bool:
	return scherm.x > scherm.y and scherm.y < 450.0

func _strook(scherm: Vector2) -> bool:
	return scherm.x <= scherm.y and scherm.x < 520.0

## The rail gets its own three columns; every other shape gets the screen minus
## the shell's 12 unit margins.  Measured: 1000, 744, 336 and 152 units.
func _breedte(scherm: Vector2) -> float:
	return _balk.rail_breedte(scherm.x - 24.0) if _rail(scherm) else scherm.x - 24.0

## Lay the bar out and give it the rectangle the shell would give it: its own
## minimum height, and the width it was measured for.
func _leg_uit(scherm: Vector2, hoogte: float) -> void:
	var breedte := _breedte(scherm)
	_balk.pas_aan(breedte, _rail(scherm), hoogte, _strook(scherm))
	_balk.position = Vector2.ZERO
	_balk.size = Vector2(breedte, _balk.get_combined_minimum_size().y)
	var boom := Engine.get_main_loop() as SceneTree
	for _f in 2:
		await boom.process_frame

# ------------------------------------------------------------------- de rij

func test_de_balk_draagt_elke_kamer() -> void:
	_op(SCHERMEN[0], KADERS[0])
	await _leg_uit(SCHERMEN[0], 0.0)
	gelijk(_balk.chips().size(), Rooms.lijst().size() + 1,
		"een chip per kamer plus de plattegrond")
	for id in Rooms.lijst():
		var b: Button = _balk.chips().get(id)
		waar(b != null, "de balk kent " + id)
		if b == null:
			continue
		gelijk(b.name, "C" + id, "de chip heet C<kamer>")
		var r := Rooms.get_kamer(id)
		var ic: Label = b.get_node_or_null("Rij/Icoon")
		var nm: Label = b.get_node_or_null("Rij/Naam")
		waar(ic != null and ic.text == r.icoon, "%s draagt zijn plaatje" % id)
		waar(nm != null and nm.text == r.naam, "%s draagt zijn woord" % id)
	waar(_balk.chips().has(""), "en de plattegrondchip staat er ook")
	_af()

# ------------------------------------------------------------------ de maat

## Every chip stands inside the bar it was laid out in, on every screen — with
## and without the two rooms of §3.5.
func test_de_chips_passen_op_elk_scherm() -> void:
	for extra in [false, true]:
		for i in SCHERMEN.size():
			var scherm: Vector2 = SCHERMEN[i]
			_op(scherm, KADERS[i], extra)
			var hoogte := RAIL_HOOGTE if _rail(scherm) else 0.0
			await _leg_uit(scherm, hoogte)
			_keur(scherm, extra)
			_af()

func _keur(scherm: Vector2, extra: bool) -> void:
	var wat := "%s%s" % [str(scherm), " + 2 kamers" if extra else ""]
	var balk := _balk.get_global_rect()
	var tap := UiThema.tap_van(minf(scherm.x, scherm.y))
	# An axis the bar scrolls (the phone row sideways, a rail with more rooms
	# than it can show up and down) may overflow — but only by scrolling: a chip
	# that is bigger than the bar on that axis can never come fully into view.
	var rol_x := _balk.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	var rol_y := _balk.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	print("[maat] kamerbalk %s: chips %d kolommen %d rijen %d balk %s rolt %s/%s"
		% [wat, _balk.chips().size(), _balk.kolommen(), _balk.rijen(), str(_balk.size),
			str(rol_x), str(rol_y)])
	waar(_balk.kolommen() >= 1, "%s: minstens één kolom" % wat)
	waar(_balk.rijen() * _balk.kolommen() >= _balk.chips().size(),
		"%s: het raster heeft plaats voor elke chip" % wat)
	for id in _balk.chips():
		var b: Button = _balk.chips()[id]
		var r := b.get_global_rect()
		waar(r.size.x >= tap and r.size.y >= tap,
			"%s: chip %s is een tikdoel (%s)" % [wat, id, str(r.size)])
		if rol_x:
			waar(r.size.x <= balk.size.x + 0.5,
				"%s: chip %s rolt nooit in beeld, hij is te breed (%s)"
					% [wat, id, str(r.size)])
		else:
			waar(r.position.x >= balk.position.x - 0.5 and r.end.x <= balk.end.x + 0.5,
				"%s: chip %s staat in de balk (%s in %s)" % [wat, id, str(r), str(balk)])
		if rol_y:
			waar(r.size.y <= balk.size.y + 0.5,
				"%s: chip %s rolt nooit in beeld, hij is te hoog (%s)"
					% [wat, id, str(r.size)])
		else:
			waar(r.position.y >= balk.position.y - 0.5 and r.end.y <= balk.end.y + 0.5,
				"%s: chip %s staat in de balk (%s in %s)" % [wat, id, str(r), str(balk)])
		for naam in ["Icoon", "Naam"]:
			var l: Label = b.get_node_or_null("Rij/" + naam)
			waar(l != null and not l.text.strip_edges().is_empty(),
				"%s: chip %s heeft een %s" % [wat, id, naam])
			if l == null:
				continue
			waar(l.get_theme_font_size("font_size") >= UiThema.VLOER,
				"%s: %s van %s blijft leesbaar (%d)"
					% [wat, naam, id, l.get_theme_font_size("font_size")])
			waar(r.grow(0.5).encloses(l.get_global_rect()),
				"%s: %s van %s staat in de chip (%s in %s)"
					% [wat, naam, id, str(l.get_global_rect()), str(r)])
	# the floor badges stand in the bar like the chips, and stay readable
	for e in _balk.merken():
		var m: Control = _balk.merken()[e]
		var r := m.get_global_rect()
		if not rol_x:
			waar(r.position.x >= balk.position.x - 0.5 and r.end.x <= balk.end.x + 0.5,
				"%s: etage %s staat in de balk (%s in %s)" % [wat, str(e), str(r), str(balk)])
		if not rol_y:
			waar(r.position.y >= balk.position.y - 0.5 and r.end.y <= balk.end.y + 0.5,
				"%s: etage %s staat in de balk (%s in %s)" % [wat, str(e), str(r), str(balk)])
		var t: Label = m.get_node_or_null("Teken")
		waar(t != null and t.get_theme_font_size("font_size") >= UiThema.VLOER,
			"%s: het teken van etage %s blijft leesbaar" % [wat, str(e)])

## The width the bar's one row needs at full size with this padding, laid out
## on a screen wide enough for it — the number the ladder below is about.
func _rij_nodig(vulling: int) -> float:
	_balk.pas_aan(100000.0, false, 0.0, false)
	var breedtes: Array[float] = _balk._chip_breedtes(vulling)
	return _balk._rij_breedte(breedtes, breedtes.size())

## R3: a second row would take a whole band of height from the world frame
## (990 × 637 became 990 × 585 and the check-in card lost its guest,
## test_hits).  So a row that overflows first takes the tighter padding, and a
## row that fits keeps its padding exactly as it was.  Measured against the
## bar's own width (it began as eleven chips on the 1000 unit tablet, which
## needed 1029 units at the normal padding; the hotel counts its own rooms).
func test_elf_chips_op_een_rij_op_de_tablet() -> void:
	_op(SCHERMEN[0], KADERS[0])
	var vol := _rij_nodig(UiKamerbalk.VULLING)
	var krap := _rij_nodig(UiKamerbalk.VULLING_KRAP)
	waar(krap < vol, "de krappe vulling maakt de rij smaller (%.0f < %.0f)" % [krap, vol])
	gelijk(_balk.chips().size(), Rooms.lijst().size() + 1, "elke kamer en de kaart")
	# a row that just fits keeps the normal padding
	_balk.pas_aan(vol, false, 0.0, false)
	gelijk(_balk.rijen(), 1, "een rij die past (%.0f)" % vol)
	var rij: Control = (_balk.chips()["kas"] as Button).get_node("Rij")
	gelijk(rij.offset_left, float(UiKamerbalk.VULLING), "met de gewone vulling")
	# a row a little too wide takes the tight padding instead of a second row
	_balk.pas_aan(krap, false, 0.0, false)
	gelijk(_balk.rijen(), 1, "een rij die net te breed is (%.0f van %.0f)" % [krap, vol])
	rij = (_balk.chips()["kas"] as Button).get_node("Rij")
	gelijk(rij.offset_left, float(UiKamerbalk.VULLING_KRAP), "met de krappe vulling")
	waar(not _balk.rolt_zijwaarts(), "en die rij rolt niet")
	_af()
	# the tablet held sideways: always ONE row (it scrolls when it must)
	_op(SCHERMEN[0], KADERS[0])
	await _leg_uit(SCHERMEN[0], 0.0)
	gelijk(_balk.rijen(), 1, "één rij op de tablet")
	_af()
	# a tablet upright needs two rows anyway, and keeps them: with sixteen chips
	# (2026-10-07) the steps of the ladder kept a third row — and a band of the
	# world frame — away, with twenty-six the two rows scroll; every word still whole, never under the
	# 12 px floor
	_op(SCHERMEN[1], KADERS[1])
	await _leg_uit(SCHERMEN[1], 0.0)
	gelijk(_balk.rijen(), 2, "rechtop blijven het twee rijen")
	for id in _balk.chips():
		var b: Button = _balk.chips()[id]
		var w: Label = b.get_node("Rij/Naam")
		waar(w.get_theme_font_size("font_size") >= UiThema.VLOER, "%s: het woord nooit onder de vloer" % id)
		waar(w.get_minimum_size().x <= b.custom_minimum_size.x, "%s: het woord past in de chip" % id)
	_af()

## Twelve chips with the shopping arcade (2026-09-24): on the 1000 unit tablet
## the row takes a step smaller pictures (and words, never under the floor)
## before it wraps — a second row would take a band of height from the world
## frame.  Where there is room, the full sizes stay.  Sixteen since 2026-10-07:
## not even the smallest step fits the tablet any more, and the row keeps that
## step and scrolls (`test_de_balk_rolt_in_plaats_van_te_groeien`).
func test_twaalf_chips_op_een_rij_op_de_tablet() -> void:
	_op(SCHERMEN[0], KADERS[0])
	await _leg_uit(SCHERMEN[0], 0.0)
	gelijk(_balk.chips().size(), Rooms.lijst().size() + 1, "elke kamer en de kaart")
	waar(_balk.chips().size() >= 12, "met de winkels zijn het er minstens twaalf")
	gelijk(_balk.rijen(), 1, "één rij op de tablet")
	var ic: Label = (_balk.chips()["winkels"] as Button).get_node("Rij/Icoon")
	var nm: Label = (_balk.chips()["winkels"] as Button).get_node("Rij/Naam")
	waar(ic.get_theme_font_size("font_size") < int(Ui.maten["icoon"]), "een stap kleinere plaatjes")
	waar(nm.get_theme_font_size("font_size") >= UiThema.VLOER, "het woord nooit onder de vloer")
	for id in _balk.chips():
		var b: Button = _balk.chips()[id]
		var w: Label = b.get_node("Rij/Naam")
		waar(w.get_minimum_size().x <= b.custom_minimum_size.x, "%s: het woord past in de chip" % id)
	# a screen with room for the whole row keeps the full sizes
	var vol := _rij_nodig(UiKamerbalk.VULLING)
	_balk.pas_aan(vol, false, 0.0, false)
	gelijk(_balk.rijen(), 1, "één rij waar hij past (%.0f)" % vol)
	ic = (_balk.chips()["winkels"] as Button).get_node("Rij/Icoon")
	gelijk(ic.get_theme_font_size("font_size"), int(Ui.maten["icoon"]), "met de gewone plaatjes")
	_af()

## 2026-10-07: the chips do not fit the 1000 unit tablet row even at the smallest
## step.  Held sideways the screen has no height to spare, so the row does not
## wrap: it stays ONE row of chips at that smallest step and scrolls like the
## phone's row — the bar keeps the height of one chip.  Upright, where there is
## height, it takes a second row; 2026-12-31, with twenty-six chips: never a
## third, two rows scroll too (four of them took a hundred units of the world
## frame).  Whatever the shape, the room you are in is in view and clear of the
## map chip, and every chip can be brought into view.
func test_de_balk_rolt_in_plaats_van_te_groeien() -> void:
	for geval in [[0, 1], [1, UiKamerbalk.RIJEN_MAX]]:
		var i: int = geval[0]
		var scherm: Vector2 = SCHERMEN[i]
		_op(scherm, KADERS[i])
		await _leg_uit(scherm, 0.0)
		var nodig := _balk._rij_breedte(_balk._chip_breedtes(UiKamerbalk.VULLING_KRAP - 1),
			_balk.kolommen())
		gelijk(_balk.rijen(), int(geval[1]), "%s: zoveel rijen en niet meer" % str(scherm))
		gelijk(_balk.rolt_zijwaarts(), nodig > _breedte(scherm),
			"%s: de rij rolt als hij niet past (%.0f, %.0f)" % [str(scherm), nodig, _breedte(scherm)])
		waar(_balk.rolt_zijwaarts(), "%s: en met vijfentwintig kamers past hij niet" % str(scherm))
		var hoogst := 0.0
		for id in _balk.chips():
			hoogst = maxf(hoogst, (_balk.chips()[id] as Button).get_combined_minimum_size().y)
		var hoog := hoogst * int(geval[1]) + UiKamerbalk.GAT * (int(geval[1]) - 1)
		waar(_balk.get_combined_minimum_size().y <= hoog + 0.5,
			"%s: de balk is zo hoog als zijn rijen (%.0f, %.0f)"
				% [str(scherm), _balk.get_combined_minimum_size().y, hoog])
		await _in_beeld_vanaf(scherm, 0.0)
		_af()

## ... and the rail of a phone on its side, and the phone's row.
func test_de_kamer_waar_je_bent_staat_in_beeld() -> void:
	for i in [2, 3]:
		_op(SCHERMEN[i], KADERS[i])
		var hoogte := RAIL_HOOGTE if _rail(SCHERMEN[i]) else 0.0
		await _leg_uit(SCHERMEN[i], hoogte)
		await _in_beeld_vanaf(SCHERMEN[i], hoogte)
		_af()

## Ride through the hotel: in every room, wherever the bar had rolled to, the
## chip of that room is whole in the bar and not under the map chip, and the map
## chip stands where it always stands.
func _in_beeld_vanaf(scherm: Vector2, _hoogte: float) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var was := World.kamer_nu()
	var kaart: Button = _balk.chips()[""]
	var balk := _balk.get_global_rect()
	for id in ["raketbasis", "receptie", "aquarium", "winkels", "liftkamer", "tuin"]:
		World.naar(id)
		_balk.ververs()
		for _f in 3:
			await boom.process_frame
		var hier: Button = _balk.chips()[id]
		waar(balk.grow(0.5).encloses(hier.get_global_rect()), "%s: %s staat in beeld (%s in %s)"
			% [str(scherm), id, str(hier.get_global_rect()), str(balk)])
		waar(not kaart.get_global_rect().grow(-0.5).intersects(hier.get_global_rect()),
			"%s: %s ligt niet onder de kaart" % [str(scherm), id])
		waar(kaart.get_global_rect().position.distance_to(balk.position) < 0.5,
			"%s: de kaart staat vooraan, ook bij %s (%s)" % [str(scherm), id, str(kaart.get_global_rect())])
		# no half word right after the map: the first chip after it is a whole one
		# (or hidden under it altogether)
		var as_n := 1 if _rail(scherm) else 0
		for ander in _balk.chips():
			if ander == "":
				continue
			var r := (_balk.chips()[ander] as Button).get_global_rect()
			var rand := kaart.get_global_rect().end[as_n] + 1.0
			var vast := r.position[as_n] < rand and r.end[as_n] > rand + 1.0
			# (at the very end of the row it can roll no further)
			var eind := _balk._raster.size[as_n] - _balk.size[as_n] \
				- float(_balk.scroll_horizontal if as_n == 0 else _balk.scroll_vertical)
			waar(not vast or eind <= 1.5, "%s bij %s: %s komt niet half onder de kaart uit (%s)"
				% [str(scherm), id, ander, str(r)])
	World.naar(was)

## The map chip does not roll away with the row, and a tap on it is the map's —
## not that of the room that rolled under it — proven with a real tap through the
## viewport.  (With twenty-five rooms the last place of the row, where it stood,
## was a place no child got to.)
func test_de_kaart_blijft_staan_als_de_rij_rolt() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var scherm: Vector2 = SCHERMEN[0]
	var was := World.kamer_nu()
	var vp := SubViewport.new()
	vp.size = Vector2i(scherm)
	boom.root.add_child(vp)
	_laag = Control.new()
	_laag.size = scherm
	vp.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	Ui.zet_scherm(scherm)
	World.meet(Rect2(Vector2.ZERO, KADERS[0]))
	_balk = UiKamerbalk.new()
	_laag.add_child(_balk)
	_balk.bouw(Ui.maten)
	await _leg_uit(scherm, 0.0)
	World.naar("raketbasis")
	_balk.ververs()
	await _beelden(3)
	waar(_balk.scroll_horizontal > 100, "de rij is gerold (%d)" % _balk.scroll_horizontal)
	var kaart: Button = _balk.chips()[""]
	var eronder := 0
	for id in _balk.chips():
		if id != "" and (_balk.chips()[id] as Button).get_global_rect().intersects(kaart.get_global_rect()):
			eronder += 1
	waar(eronder > 0, "er ligt een kamer onder de kaart")
	gelijk(_balk.get_child(_balk.get_child_count() - 1), kaart, "de kaart ligt bovenop")
	var geteld: Array = [0]
	var gekozen: Array[String] = []
	_balk.kaart_gevraagd.connect(func() -> void: geteld[0] += 1)
	_balk.kamer_gekozen.connect(func(k: String) -> void: gekozen.append(k))
	await _tik_op(vp, kaart.get_global_rect().get_center())
	gelijk(geteld[0], 1, "een tik op de kaart vraagt de kaart")
	gelijk(gekozen, [] as Array[String], "en gaat naar geen kamer")
	World.naar(was)
	_af()
	vp.queue_free()
	await boom.process_frame

# ---------------------------------------------------------------- de etages

## The bar read from left to right (top to bottom in the rail): a chip is its
## room id ("kaart" for the map), a floor badge is "#" and its sign.
func _rij_van(balk: UiKamerbalk) -> Array[String]:
	var uit: Array[String] = []
	for c in balk._cellen():
		var delen: Array[Node] = []
		if c is Button:
			delen.append(c)
		elif c == balk._kaartcel:
			delen.append(balk.chips()[""])       # it lies over its cell
		elif c == balk._kaartcel2:
			continue                             # ... and in the rail over this one too
		else:
			delen.append_array(c.get_children())
		for k in delen:
			if k is Button:
				uit.append(str(k.name).substr(1))
			elif k.name == "Merk":
				var t: Label = k.get_node_or_null("Teken")
				uit.append("#" + (t.text if t != null else "?"))
	return uit

func _heeft_knop(k: Node) -> bool:
	if k is BaseButton:
		return true
	for kind in k.get_children():
		if _heeft_knop(kind):
			return true
	return false

## Owner, 2026-09-24: the hotel is a tower ("net als Habbo Hotel"), and the
## room bar shows it.  The chips come per floor — the ground floor first, so
## the receptie where the child starts stays the first room, then up the tower,
## then the cellars — with the map before them all — and every floor after the first opens with a
## small badge carrying the floor's sign as the tower writes it.  The badge is
## no button and looks like none, takes no finger and no focus, and it is glued
## to its floor's first chip: beside it in a row, above it in the rail — on
## every screen, so a wrapped bar never leaves a badge alone at a row's end.
func test_de_chips_staan_per_etage() -> void:
	var volgorde := UiKamerbalk.etage_volgorde()
	var alle := Rooms.etages()
	gelijk(volgorde.size(), alle.size(), "elke etage staat er één keer in")
	for e in alle:
		waar(volgorde.has(e), "etage %d staat in de volgorde" % e)
	gelijk(volgorde[0], 0, "de begane grond eerst")
	for i in range(1, volgorde.size()):
		var a: int = volgorde[i - 1]
		var b: int = volgorde[i]
		if b >= 0:
			waar(a >= 0 and b > a, "omhoog door de toren (%d na %d)" % [b, a])
		else:
			waar(a >= 0 or b < a, "de kelder na de bovenste etage, en dieper (%d na %d)" % [b, a])
	# the bar as it must read: the floors in that order, a badge before every
	# floor after the first, the rooms of a floor in `Rooms.lijst()` order
	var verwacht: Array[String] = ["kaart"]
	var n_merken := 0
	for e in volgorde:
		var ids := Rooms.op_etage(e)
		if ids.is_empty():
			continue
		if verwacht.size() > 1:
			verwacht.append("#" + Rooms.etage_teken(e))
			n_merken += 1
		verwacht.append_array(ids)
	waar(n_merken >= 1, "het hotel heeft meer dan één etage")
	waar(verwacht.has("#K"), "de kelder schrijft zich K")
	for i in SCHERMEN.size():
		var scherm: Vector2 = SCHERMEN[i]
		var wat := str(scherm)
		_op(scherm, KADERS[i])
		await _leg_uit(scherm, RAIL_HOOGTE if _rail(scherm) else 0.0)
		var rij := _rij_van(_balk)
		gelijk(rij, verwacht, "%s: de chips staan per etage" % wat)
		gelijk(rij[1], "receptie", "%s: na de plattegrond blijft de receptie de eerste chip" % wat)
		gelijk(_balk.merken().size(), n_merken, "%s: een bordje per etage na de eerste" % wat)
		for e in _balk.merken():
			var m: Control = _balk.merken()[e]
			var naam := "%s: etage %s" % [wat, Rooms.etage_teken(e)]
			var t: Label = m.get_node_or_null("Teken")
			waar(t != null and t.text == Rooms.etage_teken(e), "%s draagt zijn teken" % naam)
			waar(not _heeft_knop(m), "%s is geen knop" % naam)
			gelijk(m.focus_mode, Control.FOCUS_NONE, "%s krijgt geen focus" % naam)
			for deel: Control in [m, m.get_node("Rond"), t]:
				gelijk(deel.mouse_filter, Control.MOUSE_FILTER_IGNORE,
					"%s: %s vangt geen vinger" % [naam, deel.name])
			# quiet, not a key: see-through, a thin outline, no key edge, no shadow
			var sb := (m.get_node("Rond") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
			waar(sb != null and sb.bg_color.a < 1.0 and sb.border_width_bottom <= 1
				and sb.shadow_size == 0, "%s is een rustig rondje" % naam)
			var rm := m.get_global_rect()
			waar(absf(rm.size.x - rm.size.y) < 0.5 and rm.size.x < UiThema.HOT,
				"%s is een klein rondje (%s)" % [naam, str(rm.size)])
			# glued to its floor's first chip
			var eerste: Button = _balk.chips()[Rooms.op_etage(e)[0]]
			gelijk(m.get_parent(), eerste.get_parent(), "%s deelt de cel met zijn eerste chip" % naam)
			var rc := eerste.get_global_rect()
			if _rail(scherm):
				waar(rm.end.y <= rc.position.y + 0.5 and absf(rm.get_center().x - rc.get_center().x) <= 1.0,
					"%s staat boven zijn eerste chip (%s, %s)" % [naam, str(rm), str(rc)])
			else:
				waar(rm.end.x <= rc.position.x + 0.5 and rc.position.x - rm.end.x <= UiKamerbalk.GAT
					and absf(rm.get_center().y - rc.get_center().y) <= 1.0,
					"%s staat vlak voor zijn eerste chip (%s, %s)" % [naam, str(rm), str(rc)])
		# the upright tablet wraps anyway, in two rows; when a few columns less
		# give the same two rows with every row opening on a floor, the bar
		# takes them.  Since the guest rooms are the first floor (owner,
		# 2026-10-01: "Maak de kamers de eerste verdieping") no split of these
		# cells into two rows opens on a floor at this width — the ground floor
		# and the first floor are four cells each — so the first floor runs on
		# into the second row; until then the top floor (the gang) opened it.
		if scherm == SCHERMEN[1]:
			gelijk(_balk.rijen(), 2, "%s: twee rijen, zoals altijd" % wat)
			var n_cellen := _balk._cellen().size()
			var kan := false
			for k in range(_balk.kolommen(), 0, -1):
				if ceili(n_cellen / float(k)) != _balk.rijen():
					break
				kan = kan or _balk._rijen_op_etage(k)
			if kan:
				var tweede: Control = _balk._cellen()[_balk.kolommen()]
				waar(tweede is BoxContainer, "%s: de tweede rij begint met een etage (%s)"
					% [wat, tweede.name])
		# a chip that shares a floor's cell is still found where it is in the
		# grid (the scrolling row brings the current room into view by it)
		for id in _balk.chips():
			var b: Button = _balk.chips()[id]
			var plek := _balk._in_raster(b)
			var echt := b.get_global_position() - _balk._raster.get_global_position()
			waar(plek.position.distance_to(echt) < 0.5,
				"%s: chip %s staat in het raster op %s (%s)" % [wat, id, str(plek.position), str(echt)])
		_af()

## The badges cost the tablet row 72 units, and a waiting guest's counter
## (`Wacht`) makes its chip 18 units wider.  When the shell lays the bar out
## again with counters showing (a game starts, the game bar takes the room
## bar's footprint) the row must stay ONE row, or the world frame loses a band
## (test_terug_blijft_tijdens_de_som_van_een_spel): four counters still fit.
func test_wachtende_gasten_duwen_de_rij_niet_om() -> void:
	_op(SCHERMEN[0], KADERS[0])
	await _leg_uit(SCHERMEN[0], 0.0)
	gelijk(_balk.rijen(), 1, "één rij op de tablet")
	var ids: Array = ["kamer1", "keuken", "zwembad", "wasserij"]
	for n in ids.size():
		var b: Button = _balk.chips()[ids[n]]
		var tel: Label = b.get_node("Rij/Wacht")
		tel.text = "1"
		tel.visible = true
		await _leg_uit(SCHERMEN[0], 0.0)
		gelijk(_balk.rijen(), 1, "met %d wachtende gasten blijft het één rij" % (n + 1))
		for id in _balk.chips():
			var c: Button = _balk.chips()[id]
			var rij: Control = c.get_node("Rij")
			waar(rij.get_combined_minimum_size().x <= c.size.x - 2 * rij.offset_left + 0.5,
				"%d wachtend: %s past in zijn chip (%s in %s, vulling %s)" % [n + 1, id,
					str(rij.get_combined_minimum_size()), str(c.size), str(rij.offset_left)])
			var nm: Label = c.get_node("Rij/Naam")
			waar(nm.get_theme_font_size("font_size") >= UiThema.VLOER,
				"%d wachtend: het woord van %s blijft leesbaar" % [n + 1, id])
	_af()

## The shell lays the bar out again whenever a game starts or ends.  Godot 4.7
## reports a Label's old width the first time after its text size changed, so
## the second layout of a tablet row used to put full-size words in chips cut
## for the smaller step (every other layout, found 2026-09-24).  Every layout
## of the same bar must give the same chips, each big enough for what it shows.
func test_een_nieuwe_opmaak_geeft_dezelfde_chips() -> void:
	_op(SCHERMEN[0], KADERS[0])
	var eerst := {}
	for ronde in 3:
		await _leg_uit(SCHERMEN[0], 0.0)
		gelijk(_balk.rijen(), 1, "opmaak %d: één rij" % ronde)
		for id in _balk.chips():
			var b: Button = _balk.chips()[id]
			var rij: Control = b.get_node("Rij")
			waar(rij.get_combined_minimum_size().x <= b.size.x - 2 * rij.offset_left + 0.5,
				"opmaak %d: %s past in zijn chip (%s in %s)"
					% [ronde, id, str(rij.get_combined_minimum_size()), str(b.size)])
			var maat := [b.size, (b.get_node("Rij/Icoon") as Label).get_theme_font_size("font_size"),
				(b.get_node("Rij/Naam") as Label).get_theme_font_size("font_size")]
			if ronde == 0:
				eerst[id] = maat
			else:
				gelijk(maat, eerst[id], "opmaak %d: %s is dezelfde chip" % [ronde, id])
	_af()

# ------------------------------------------------------------------- de rail

## The rail costs the world width, never height: it must fit in the height the
## compact shell hands it, at nine chips and at eleven.  What gives way is the
## picture and, at the last step, the word — down to the 12 px floor, never
## below it, and never cut (`_meet_rail`).
func test_de_rail_blijft_binnen_zijn_hoogte() -> void:
	var scherm: Vector2 = SCHERMEN[3]
	for extra in [false, true]:
		_op(scherm, KADERS[3], extra)
		await _leg_uit(scherm, RAIL_HOOGTE)
		var nodig := _balk.get_combined_minimum_size().y
		print("[maat] rail %d chips: %.0f van %.0f units, %d rijen"
			% [_balk.chips().size(), nodig, RAIL_HOOGTE, _balk.rijen()])
		gelijk(_balk.kolommen(), UiKamerbalk.RAIL_KOLOMMEN, "de rail is twee kolommen")
		waar(nodig <= RAIL_HOOGTE,
			"%d chips passen in %.0f units (nodig: %.0f)"
				% [_balk.chips().size(), RAIL_HOOGTE, nodig])
		# 740 wide: the narrow columns, the 152 units the rail always took
		gelijk(_balk.rail_breedte(scherm.x - 24.0),
			2.0 * UiKamerbalk.RAIL_BREED_SMAL + UiKamerbalk.GAT,
			"en hij kost de wereld 152 units breedte")
		for id in _balk.chips():
			var b: Button = _balk.chips()[id]
			gelijk(b.custom_minimum_size.x, float(UiKamerbalk.RAIL_BREED_SMAL),
				"chip %s houdt de railbreedte" % id)
		gelijk((_balk.chips()[""] as Button).size.x, _balk.rail_breedte(scherm.x - 24.0),
			"de plattegrond neemt de hele eerste rij")
		var rolt := _balk.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
		# R2: with the playroom the hotel has ten chips today and the 295-unit
		# rail needs the scroll fallback `_meet_rail` was built for (the height
		# itself is checked above); the scroll path is verified below — the
		# last chip must come into view.
		# A rail that had to scroll must still bring its last chip into view, or
		# the room that was added would be the room nobody can reach.
		if rolt:
			var sleutels: Array = _balk.chips().keys()
			var laatste: Button = _balk.chips()[sleutels[sleutels.size() - 1]]
			_balk.ensure_control_visible(laatste)
			var boom := Engine.get_main_loop() as SceneTree
			await boom.process_frame
			waar(_balk.get_global_rect().grow(0.5).encloses(laatste.get_global_rect()),
				"de laatste chip rolt in beeld (%s in %s)"
					% [str(laatste.get_global_rect()), str(_balk.get_global_rect())])
		_af()

# ------------------------------------------------------- een som in beeld

## The whole shell in a SubViewport with a fresh hotel in the receptie — the
## same fixture as `test_hits.gd::_hotel_op`: the room bar, the frame and the
## door signs are only real in the real shell.
func _schil_op(maat: Vector2i) -> Dictionary:
	var boom := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = maat
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	boom.root.add_child(vp)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var shell := scene.instantiate()
	shell.set_meta("geen_start", true)     # never touch the save from a test
	vp.add_child(shell)
	await _beelden(4)
	State.nieuw_spel()
	Hotel.start()
	await _beelden(4)
	return {"vp": vp, "shell": shell}

func _schil_af(h: Dictionary) -> void:
	Games.stop()
	Ui.naamplaten_leeg()
	Hits.wis_alles()
	(h["vp"] as SubViewport).queue_free()
	await _beelden(1)
	Ui.registreer_lagen(null, null, null)
	Ui.vergeet_scherm()
	State.nieuw_spel()

func _beelden(n: int) -> void:
	var boom := Engine.get_main_loop() as SceneTree
	for _f in n:
		await boom.process_frame

## A real tap, through the viewport's own input path: a disabled chip with
## `MOUSE_FILTER_IGNORE` must not be reachable by a finger at all, which an
## `emit_signal("pressed")` would never prove.
func _tik_op(vp: SubViewport, punt: Vector2) -> void:
	for druk in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = druk
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if druk else 0
		ev.position = punt
		ev.global_position = punt
		vp.push_input(ev, true)
		await _beelden(1)

## The hotel's door signs in a room: every hotspot with the `hotdeur` class.
func _deurbordjes(kamer: String) -> Array[String]:
	var uit: Array[String] = []
	for id in Hits.lijst():
		var s := Hits.spot(id)
		if s != null and s.kamer == kamer and s.klas.contains("hotdeur"):
			uit.append(id)
	return uit

func _op_het_glas(id: String) -> bool:
	var s := Hits.spot(id)
	return s != null and is_instance_valid(s.knoop) and s.zichtbaar \
		and s.knoop.is_visible_in_tree()

## Every chip is back: on the glass, tappable, focusable.
func _chips_terug(balk: UiKamerbalk, wat: String) -> void:
	waar(not balk.verstopt(), "%s: de kamerbalk is terug" % wat)
	gelijk(balk.modulate.a, 1.0, "%s: de chips zijn weer te zien" % wat)
	for id in balk.chips():
		var b: Button = balk.chips()[id]
		# PASS since 2026-09-24: the chip takes its tap AND lets the row be
		# swiped on a phone
		waar(not b.disabled and b.mouse_filter == Control.MOUSE_FILTER_PASS
			and b.focus_mode == Control.FOCUS_ALL,
			"%s: chip %s is weer te tikken" % [wat, id if id != "" else "kaart"])

## Owner, 2026-09-24: "Kan je tijdens een rekensom de hotkeys voor mappen
## verbergen".  The check-in in the receptie: while its two sums are up the
## room chips (the map chip too) and the door signs step aside — invisible,
## not tappable, not focusable — and the world frame does not move by a unit.
## The room question after them asks no sum: everything is back, and a tap on
## a chip goes to that room again.
func test_tijdens_een_som_wijken_de_kamerknoppen() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(true)                 # a walk is a teleport: no waiting
	var h: Dictionary = await _schil_op(Vector2i(1024, 768))
	var vp: SubViewport = h["vp"]
	var shell: Node = h["shell"]
	var balk: UiKamerbalk = shell.kamerbalk
	var kader: Control = shell.kader
	gelijk(World.kamer_nu(), "receptie", "we staan in de receptie")
	var kader_voor := kader.size
	var wereld_voor := World.kader_rect()
	var balk_voor := balk.get_global_rect()
	var merken_voor := {}
	for e in balk.merken():
		merken_voor[e] = (balk.merken()[e] as Control).get_global_rect()
	waar(not merken_voor.is_empty(), "de balk heeft etagebordjes")
	var deuren := _deurbordjes("receptie")
	waar(deuren.size() >= 2, "de receptie heeft deurbordjes (%s)" % str(deuren))
	waar(not Ui.som_in_beeld(), "nog geen som")
	_chips_terug(balk, "voor de bel")
	for d in deuren:
		waar(_op_het_glas(d), "voor de bel: %s staat er" % d)

	# vraag 1 van de check-in is een som
	Hotel.bel()
	await _beelden(4)
	var v = State.s["checkin"]
	waar(v != null, "er checkt iemand in")
	if v == null:
		await _schil_af(h)
		Ui.zet_rust_modus(rust)
		State.s = bewaard
		return
	waar(Ui.is_som("ci_som"), "vraag 1 is een som")
	gelijk(Ui.som_kaart_in_beeld(), "ci_som", "en het is de check-in die hem stelt")
	waar(balk.verstopt(), "de kamerbalk wijkt")
	gelijk(balk.modulate.a, 0.0, "de chips zijn niet te zien")
	gelijk(balk.mouse_filter, Control.MOUSE_FILTER_IGNORE, "de balk laat de vinger door")
	for id in balk.chips():
		var b: Button = balk.chips()[id]
		var naam: String = id if id != "" else "kaart"
		waar(b.disabled, "chip %s staat uit" % naam)
		gelijk(b.mouse_filter, Control.MOUSE_FILTER_IGNORE, "chip %s vangt geen vinger" % naam)
		gelijk(b.focus_mode, Control.FOCUS_NONE, "chip %s krijgt geen focus" % naam)
		waar(not b.has_focus(), "chip %s heeft geen focus" % naam)
	for d in deuren:
		waar(Hits.spot(d) != null, "%s bestaat nog (een spel mag hem lenen)" % d)
		waar(not _op_het_glas(d), "tijdens de som: %s is weg" % d)
	# nothing moved: the chips keep their place, the frame keeps its size
	gelijk(kader.size, kader_voor, "de wereld houdt haar kader")
	gelijk(World.kader_rect(), wereld_voor, "World meet hetzelfde kader")
	gelijk(balk.get_global_rect(), balk_voor, "de kamerbalk houdt zijn plek")
	# the floor badges step aside with the chips (they fade with the bar) and
	# keep their place too
	for e in merken_voor:
		var m: Control = balk.merken()[e]
		gelijk(m.get_global_rect(), merken_voor[e], "etage %s houdt zijn plek" % str(e))
		gelijk(m.mouse_filter, Control.MOUSE_FILTER_IGNORE, "etage %s vangt geen vinger" % str(e))
		waar(balk.is_ancestor_of(m), "etage %s vervaagt met de balk" % str(e))
		await _tik_op(vp, m.get_global_rect().get_center())
		gelijk(World.kamer_nu(), "receptie", "een tik op etage %s doet niets" % str(e))
	# a real tap on the hidden gang chip goes nowhere
	var gang: Button = balk.chips()["gang"]
	await _tik_op(vp, gang.get_global_rect().get_center())
	gelijk(World.kamer_nu(), "receptie", "een tik op een verstopte chip doet niets")
	waar(Hits.spot("ci_som") != null, "en de som hangt er nog")
	# no game bar: the check-in is no game, answering its sum is the way on
	waar(not shell.spelbalk.visible, "geen spelbalk tijdens de check-in")

	# vraag 2 is ook een som
	v["invoer"] = str(int(v["nieuw"]))
	Hotel.antwoord1()
	await _beelden(3)
	gelijk(int(v["stap"]), 2, "vraag 2")
	waar(Ui.is_som("ci_som"), "vraag 2 is een som")
	waar(balk.verstopt(), "de kamerbalk blijft weg")
	for d in deuren:
		waar(not _op_het_glas(d), "vraag 2: %s is weg" % d)

	# de kamervraag is geen som: alles komt terug
	Hotel.antwoord2(Sommen.vergelijk(int(v["dagen"]), int(v["nieuw"]), int(v["voorraad"])))
	await _beelden(3)
	gelijk(int(v["stap"]), 3, "nu de kamer")
	waar(Hits.spot("ci_som") != null, "de kamervraag hangt er")
	waar(not Ui.is_som("ci_som"), "maar dat is geen som")
	waar(not Ui.som_in_beeld(), "er staat geen som meer")
	_chips_terug(balk, "na de som")
	for d in deuren:
		waar(_op_het_glas(d), "na de som: %s staat er weer" % d)
	gelijk(kader.size, kader_voor, "de wereld houdt haar kader, ook na de som")
	gelijk(balk.get_global_rect(), balk_voor, "de kamerbalk staat nog op zijn plek")
	for e in merken_voor:
		gelijk((balk.merken()[e] as Control).get_global_rect(), merken_voor[e],
			"na de som: etage %s staat nog op zijn plek" % str(e))
	# and a real tap on a chip works again
	gang = balk.chips()["gang"]
	await _tik_op(vp, gang.get_global_rect().get_center())
	gelijk(World.kamer_nu(), "gang", "een tik op de gang-chip gaat weer naar de gang")
	Hotel.naar_kamer("receptie")
	await _beelden(2)
	await _schil_af(h)
	Ui.zet_rust_modus(rust)
	State.s = bewaard

## The same on the other three shapes of the bar — two rows on the upright
## tablet, the scrolling row on the phone, the rail beside the frame in the
## compact landscape shell: the chips step aside, and neither the bar nor the
## world frame moves by a unit.
func test_de_som_verschuift_geen_enkele_balkvorm() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	for maat in [Vector2i(768, 1024), Vector2i(360, 740), Vector2i(740, 360)]:
		var h: Dictionary = await _schil_op(maat)
		var shell: Node = h["shell"]
		var balk: UiKamerbalk = shell.kamerbalk
		var kader: Control = shell.kader
		var kader_voor := kader.size
		var balk_voor := balk.get_global_rect()
		Hotel.bel()
		await _beelden(4)
		waar(State.s["checkin"] != null, "%s: er checkt iemand in" % str(maat))
		waar(Ui.som_in_beeld(), "%s: de som staat in beeld" % str(maat))
		waar(balk.verstopt(), "%s: de kamerbalk wijkt" % str(maat))
		gelijk(kader.size, kader_voor, "%s: de wereld houdt haar kader" % str(maat))
		gelijk(balk.get_global_rect(), balk_voor, "%s: de balk houdt zijn plek" % str(maat))
		for id in balk.chips():
			var b: Button = balk.chips()[id]
			waar(b.disabled and b.mouse_filter == Control.MOUSE_FILTER_IGNORE
				and b.focus_mode == Control.FOCUS_NONE,
				"%s: chip %s is niet te tikken" % [str(maat), id if id != "" else "kaart"])
		for d in _deurbordjes("receptie"):
			waar(not _op_het_glas(d), "%s: %s is weg" % [str(maat), d])
		await _schil_af(h)
	Ui.zet_rust_modus(rust)
	State.s = bewaard

## The child is never stuck behind a sum.  In a game the sum's way out is the
## game bar's `⬅ Terug`, which never steps aside: the beds game of the
## check-in asks a sum at the desk, `⬅ Terug` is on the glass and tappable,
## and a tap on it brings the check-in back to its room question
## (`Hotel.checkin_terug`) — with the room chips back.
func test_terug_blijft_tijdens_de_som_van_een_spel() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	var rust := Ui.rust_modus()
	Ui.zet_rust_modus(true)
	var h: Dictionary = await _schil_op(Vector2i(1024, 768))
	var vp: SubViewport = h["vp"]
	var shell: Node = h["shell"]
	var balk: UiKamerbalk = shell.kamerbalk
	var kader_voor: Vector2 = (shell.kader as Control).size
	Hotel.bel()
	await _beelden(3)
	var v = State.s["checkin"]
	waar(v != null, "er checkt iemand in")
	waar(not Games.definitie("bedden").is_empty(), "het beddenspel is er")
	if v == null or Games.definitie("bedden").is_empty():
		await _schil_af(h)
		Ui.zet_rust_modus(rust)
		State.s = bewaard
		return
	v["stap"] = 3
	Hotel.paint_checkin()
	await _beelden(2)
	var kamer: String = str(State.kamers_met_plek()[0])
	waar(Hotel.kies_kamer(kamer), "een kamer gekozen: het beddenspel begint")
	var boom := Engine.get_main_loop() as SceneTree
	var t := 0.0
	while t < 3.0 and Hits.spot("bd_som") == null:
		await boom.create_timer(0.05).timeout
		t += 0.05
	await _beelden(3)
	gelijk(Games.actief(), "bedden", "het beddenspel loopt")
	waar(Ui.is_som("bd_som"), "de beddenvraag is een som")
	waar(Ui.som_in_beeld(), "er staat een som in beeld")
	var terug: Button = shell.spelbalk.terug_knop
	waar(shell.spelbalk.visible and terug != null and terug.is_visible_in_tree(),
		"⬅ Terug staat op het glas")
	if terug != null:
		waar(not terug.disabled and terug.mouse_filter == Control.MOUSE_FILTER_STOP,
			"en is te tikken")
		gelijk((shell.kader as Control).size, kader_voor, "de spelbalk houdt het kader")
		await _tik_op(vp, terug.get_global_rect().get_center())
		await _beelden(3)
	gelijk(Games.actief(), "", "⬅ Terug stopt het spel")
	v = State.s["checkin"]
	waar(v != null and int(v["stap"]) == 3, "de check-in staat weer bij de kamervraag")
	waar(Hits.spot("ci_som") != null and not Ui.som_in_beeld(),
		"de kamervraag hangt er, en die is geen som")
	_chips_terug(balk, "na ⬅ Terug")
	await _schil_af(h)
	Ui.zet_rust_modus(rust)
	State.s = bewaard

## Owner, 2026-09-24: "Op mobile kan ik de map shortcuts niet swipen onderaan
## het scherm."  Godot's ScrollContainer only scrolls under a finger when the
## touch reaches IT, so every chip passes it on (MOUSE_FILTER_PASS), the row has
## a small dead zone so a trembling tap stays a tap, and the chip under the
## finger that ends a swipe does not navigate.  (The swipe itself only happens
## where the device has a touch screen; it is played in the web export with
## `tools/speel.js --doe "veeg chip:receptie -250"`.)
func test_de_rij_laat_zich_vegen() -> void:
	var balk := UiKamerbalk.new()
	var boom := Engine.get_main_loop() as SceneTree
	boom.root.add_child(balk)
	balk.bouw(Ui.maten)
	waar(balk.scroll_deadzone >= 8, "een trillende tik is geen veeg (%d)" % balk.scroll_deadzone)
	for id in balk.chips():
		var b: Button = balk.chips()[id]
		gelijk(b.mouse_filter, Control.MOUSE_FILTER_PASS,
			"chip %s geeft de vinger door aan de rij" % (id if id != "" else "kaart"))
	var gekozen: Array[String] = []
	balk.kamer_gekozen.connect(func(k: String) -> void: gekozen.append(k))
	var chip: Button = balk.chips()["gang"]
	# a swipe that ends on the chip: no room
	balk.scroll_started.emit()
	chip.pressed.emit()
	gelijk(gekozen.size(), 0, "het einde van een veeg is geen tik")
	balk.scroll_ended.emit()
	await boom.process_frame
	waar(not balk.veegt(), "na de veeg is de rij weer gewoon")
	# and a plain tap still goes to the room
	chip.pressed.emit()
	gelijk(gekozen, ["gang"] as Array[String], "een gewone tik gaat naar de kamer")
	balk.queue_free()
	await boom.process_frame

## A swipe may start on a floor badge (2026-09-24): the badge takes no finger,
## so the touch lands on the grid behind it and goes on to the ScrollContainer,
## exactly like a touch between two chips — proven with a real press through
## the viewport's own input path on the phone row (the drag itself needs a
## touch screen, see above).  A tap on a badge goes to no room.
func test_een_veeg_mag_op_een_etagebordje_beginnen() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var scherm: Vector2 = SCHERMEN[2]
	var vp := SubViewport.new()
	vp.size = Vector2i(scherm)
	boom.root.add_child(vp)
	_laag = Control.new()
	_laag.size = scherm
	vp.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	Ui.zet_scherm(scherm)
	World.meet(Rect2(Vector2.ZERO, KADERS[2]))
	_balk = UiKamerbalk.new()
	_laag.add_child(_balk)
	_balk.bouw(Ui.maten)
	await _leg_uit(scherm, 0.0)
	waar(_balk.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED,
		"op de telefoon is de balk een rij die rolt")
	var gehoord: Array[Vector2] = []
	_balk.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			gehoord.append((ev as InputEventMouseButton).position))
	var gekozen: Array[String] = []
	_balk.kamer_gekozen.connect(func(k: String) -> void: gekozen.append(k))
	waar(not _balk.merken().is_empty(), "er staan etagebordjes in de rij")
	for e in _balk.merken():
		var m: Control = _balk.merken()[e]
		# nothing between the badge and the row stops the finger
		var k: Node = m
		while k != _balk:
			waar(not (k is Control) or (k as Control).mouse_filter != Control.MOUSE_FILTER_STOP,
				"etage %s: %s houdt de vinger niet vast" % [Rooms.etage_teken(e), k.name])
			k = k.get_parent()
		_balk.ensure_control_visible(m)
		await _beelden(2)
		var r := m.get_global_rect()
		waar(_balk.get_global_rect().grow(0.5).encloses(r),
			"etage %s rolt in beeld (%s)" % [Rooms.etage_teken(e), str(r)])
		var voor := gehoord.size()
		await _tik_op(vp, r.get_center())
		gelijk(gehoord.size(), voor + 1,
			"etage %s: de druk komt aan bij de rij, die er een veeg van kan maken"
				% Rooms.etage_teken(e))
	gelijk(gekozen.size(), 0, "een tik op een etagebordje gaat nergens heen")
	_af()
	vp.queue_free()
	await boom.process_frame

## A phone of 800 units and wider has the width to spare: two columns of 84,
## every room name whole on one line (2026-12-17; "Recep/tie" before).
func test_de_ruime_rail_houdt_elke_naam_heel() -> void:
	var scherm := Vector2(915, 412)
	_op(scherm, Vector2(713, 340), false)
	gelijk(_balk.rail_breedte(scherm.x - 24.0), 2.0 * UiKamerbalk.RAIL_BREED + UiKamerbalk.GAT,
		"de ruime rail is 172 units")
	gelijk(_balk.rail_breedte(800.0 - 24.0), 172.0, "ook op een telefoon van 800 breed")
	gelijk(_balk.rail_breedte(740.0 - 24.0), 152.0, "de smalle van 740 houdt 152")
	_balk.rail_breedte(scherm.x - 24.0)
	await _leg_uit(scherm, 340.0)
	for id in _balk.chips():
		var b: Button = _balk.chips()[id]
		var nm: Label = b.get_node_or_null("Rij/Naam")
		if nm == null:
			continue
		var f := nm.get_theme_font("font")
		var breed := f.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			nm.get_theme_font_size("font_size")).x
		waar(breed <= float(UiKamerbalk.RAIL_BREED - 2 * UiKamerbalk.VULLING) + 0.5,
			"%s past op één regel (%.0f)" % [nm.text, breed])
	_af()

## A child who comes back in a room at the far end of the row (a reload on the rocket base)
## sees that room in the bar, also after a game.  With a bought bed in the save every chip
## is made anew while the hotel loads, and the bar rolled by where those stood before they
## were laid out: nowhere (play round of 2026-12-31).
func test_na_het_laden_en_na_een_spel_staat_de_kamer_in_beeld() -> void:
	var boom := Engine.get_main_loop() as SceneTree
	var bewaard: Dictionary = State.s.duplicate(true)
	var scherm_terug = Ui.get("_scherm")
	for maat: Vector2i in [Vector2i(1024, 768), Vector2i(915, 412)]:
		for geval in [["raketbasis", "aftellen"], ["berghut", "ijswand"], ["aquarium", "peilglas"]]:
			var vp := SubViewport.new()
			vp.size = maat
			boom.root.add_child(vp)
			var shell = (load("res://scenes/main.tscn") as PackedScene).instantiate()
			shell.set_meta("geen_start", true)
			vp.add_child(shell)
			await _beelden(4)
			State.nieuw_spel()
			var g := (State.gasten_pool()[0] as Dictionary).duplicate(true)
			g["bed"] = "bed1"; g["kamer"] = "kamer1"; g["waar"] = "kamer1"; g["nachten"] = 5
			State.s["gasten"] = [g]
			State.s["meubels"] = [{"id": "m1_bed", "kamer": "kamer1", "type": "bed", "x": 57, "z": 57, "rot": 0, "soort": "bed"}]
			State.s["meubelNr"] = 1
			State.s["kamerNu"] = geval[0]
			Hotel.start()
			await _beelden(6)
			_kamer_in_beeld(shell.kamerbalk, geval[0], "%s na het laden" % str(maat))
			Ui.zet_rust_modus(true)
			waar(Games.start(geval[1]), "het spel start")
			await _beelden(6)
			Games.stop()
			await _beelden(6)
			_kamer_in_beeld(shell.kamerbalk, geval[0], "%s na een spel" % str(maat))
			Hits.wis_alles()
			vp.queue_free()
			await boom.process_frame
			Ui.registreer_lagen(null, null, null)
	State.s = bewaard
	Ui.set("_scherm", scherm_terug)

func _kamer_in_beeld(balk: UiKamerbalk, id: String, wat: String) -> void:
	var r: Rect2 = (balk.chips()[id] as Button).get_global_rect()
	waar(balk.is_visible_in_tree() and balk.get_global_rect().grow(0.5).encloses(r),
		"%s: %s staat in de balk (%s in %s)" % [wat, id, str(r), str(balk.get_global_rect())])
