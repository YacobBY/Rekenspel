extends Proef
## Hoe geef je antwoord?  (2026-12-28, `hotel/antwoord.gd`, `UiKeuzes`; owner: "Ik
## wil het bord met krijt graag als standaard optie".)  A number card's strip is a
## BOARD where it docks — a slate the child writes the answer on — and four
## buttons where it floats, where the board has no room, and for a hotel that
## chose buttons.  One answer path for a tapped, a written and a said number.

const TABLET := Vector2(990, 637)        ## the tall bar: the board beside the card
const TABLET_STAAND := Vector2(734, 788)
const ZIJ := Vector2(676, 320)           ## a phone on its side: the column
const TELEFOON := Vector2(360, 536)      ## an upright phone (the S23 in a Chrome tab): the panel
const KLEIN := Vector2(558, 289)         ## short and narrow: no room for a board
const KADERS := [TABLET, TABLET_STAAND, ZIJ, TELEFOON]

var _laag: Control = null
var _bewaard: Dictionary = {}
var _rust_voor := false

func _op(kader: Vector2, wijze := "schrijf") -> void:
	_bewaard = State.s.duplicate(true)
	_rust_voor = Ui.rust_modus()
	Ui.zet_rust_modus(true)
	State.nieuw_spel()
	State.s["gasten"] = []
	World.sync([])
	Ui.zet_antwoord_proef(wijze)
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = kader
	boom.root.add_child(_laag)
	Ui.registreer_lagen(_laag, _laag, _laag, _laag, _laag)
	World.meet(Rect2(Vector2.ZERO, kader))

func _af() -> void:
	Hits.wis_alles()
	Ui.naamplaten_leeg()
	Ui.zet_rust_modus(_rust_voor)
	Ui.antwoord_voor_test()
	if _laag != null:
		_laag.queue_free()
		_laag = null
	Ui.registreer_lagen(null, null, null)
	if not _bewaard.is_empty():
		State.s = _bewaard
		_bewaard = {}

func _frames(n := 3) -> void:
	for _f in n:
		await (Engine.get_main_loop() as SceneTree).process_frame

func _kaart(goed: int, uit: Array, o := {}) -> Ui.Kaart:
	var opties := {"id": "proef", "icoon": "🍪", "regel": "🍪 Hoeveel koekjes zijn dat?",
		"goed": goed, "max": int(o.get("max", 2)),
		"on_ok": func(n: int, _k) -> void: uit.append(n)}
	for sleutel in o:
		opties[sleutel] = o[sleutel]
	return Ui.somkaart({"x": 20.0, "z": 20.0}, str(o.get("som", "6 × 7 =")), opties)

func _strook() -> UiKeuzes:
	var s := Hits.spot("proef_keuzes")
	return null if s == null or not is_instance_valid(s.knoop) else s.knoop as UiKeuzes

func _vak(id: String) -> Rect2:
	var dbg := Hits.debug()
	return dbg[id]["rect"] if dbg.has(id) else Rect2()

## Where the board stands against its card.  On the panel of an upright screen it
## stands IN the card's sum line, where the answer box was ("6 × 7 =" and then
## the slate, 2026-12-28): inside the card, exactly on the box's place, beside the
## sum and under the sentence.  Everywhere else the two do not touch.
func _naast_of_in_de_som(kader: Vector2, kaart: Rect2, bord: Rect2, naam: String) -> void:
	var wat := str(kader)
	gelijk(Ui.balk_inlijn(), kader == TELEFOON, "%s: in de somregel op het paneel" % wat)
	if kader != TELEFOON:
		var deel := kaart.intersection(bord)
		waar(deel.size.x < 0.5 or deel.size.y < 0.5, "%s: de kaart en %s raken elkaar niet (%s, %s)" % [wat, naam, str(kaart), str(bord)])
		return
	waar(kaart.grow(0.5).encloses(bord), "%s: %s staat in de kaart (%s in %s)" % [wat, naam, str(bord), str(kaart)])
	var k := Ui.balk_kaart_node()
	var hier := func(c: Control) -> Rect2:
		return Rect2(c.global_position - k.global_position + kaart.position, c.size)
	var vak: Rect2 = hier.call(k.vak_label)
	waar(k.vak_label.visible, "%s: het antwoordvak houdt de plek vrij" % wat)
	waar(vak.grow(1.5).encloses(bord), "%s: %s staat op de plek van het antwoordvak (%s op %s)" % [wat, naam, str(bord), str(vak)])
	waar(not bord.grow(-1.0).intersects(hier.call(k.som_label)), "%s: de som staat ernaast" % wat)
	waar(not bord.grow(-1.0).intersects(hier.call(k.regel_label)), "%s: de zin staat erboven" % wat)
	waar((hier.call(k.som_label) as Rect2).end.x <= bord.position.x + 1.0, "%s: eerst de som, dan %s" % [wat, naam])

func _schrijf(getal: int) -> Dictionary:
	var v := _strook().vlak() as UiSchrijfvlak
	v.klok_uit = true
	v.proef_schrijf(str(getal).lpad(v.hokjes))
	return v.oordeel_nu()

# ------------------------------------------------------------------ het veld

func test_het_veld_in_de_opslag() -> void:
	var s := State.standaard()
	gelijk(str(s["antwoord"]), "schrijf", "een nieuw hotel schrijft")
	var oud := s.duplicate(true)
	oud.erase("antwoord")
	gelijk(str(_lees(oud).get("antwoord", "")), "schrijf", "een hotel van voor het veld schrijft ook")
	for w in ["schrijf", "zeg", "knop"]:
		oud["antwoord"] = w
		gelijk(str(_lees(oud)["antwoord"]), w, "%s blijft %s" % [w, w])
	oud["antwoord"] = "toetsen"
	gelijk(str(_lees(oud)["antwoord"]), "schrijf", "onzin wordt schrijven")
	oud["antwoord"] = 7
	gelijk(str(_lees(oud)["antwoord"]), "schrijf", "een getal ook")
	gelijk(Antwoord.hokjes(7, 2), 2, "een 7 in een vak van twee cijfers: twee hokjes")
	gelijk(Antwoord.hokjes(135, 2), 3, "nooit minder hokjes dan het antwoord cijfers heeft")
	gelijk(Antwoord.hokjes(1350, 4), 4, "vier hokjes")

func _lees(s: Dictionary) -> Dictionary:
	return State.ontleed(JSON.stringify({"v": State.VERSIE, "s": s}))

func test_zeggen_zonder_oor_is_schrijven() -> void:
	var bewaard: Dictionary = State.s.duplicate(true)
	Ui.zet_antwoord_proef("")
	State.s["antwoord"] = "zeg"
	if not Ui.oor_kan():
		gelijk(Ui.antwoord_wijze(), "schrijf", "geen oor: het bord")
	State.s["antwoord"] = "knop"
	gelijk(Ui.antwoord_wijze(), "knop", "het hotel koos knoppen")
	State.s = bewaard
	Ui.antwoord_voor_test()
	gelijk(Ui.antwoord_wijze(), "knop", "een proef tikt knoppen, tenzij hij anders zegt")

# ------------------------------------------------------------------ het bord

func test_een_bord_waar_de_kaart_vastligt() -> void:
	for kader in KADERS:
		var wat := str(kader)
		_op(kader)
		var uit: Array = []
		_kaart(42, uit)
		await _frames()
		var st := _strook()
		waar(st != null, "%s: de strook is er" % wat)
		if st == null:
			_af()
			continue
		gelijk(Ui.balk_kaart(), "proef", "%s: de kaart ligt in de balk" % wat)
		waar(st.heeft_vlak(), "%s: de strook is een bord" % wat)
		if not st.heeft_vlak():
			_af()
			continue
		var v := st.vlak() as UiSchrijfvlak
		waar(v != null and v.lei, "%s: een lei om op te schrijven" % wat)
		gelijk(v.hokjes, 2, "%s: twee hokjes" % wat)
		waar(st.get_node_or_null("Rij") == null, "%s: geen knoppen ernaast" % wat)
		var kaart := _vak("proef")
		var bord := _vak("proef_keuzes")
		var balk := Ui.balk_rect()
		waar(balk.grow(0.5).encloses(bord), "%s: het bord staat op het papier (%s in %s)" % [wat, str(bord), str(balk)])
		waar(balk.grow(0.5).encloses(kaart), "%s: de kaart staat op het papier (%s in %s)" % [wat, str(kaart), str(balk)])
		_naast_of_in_de_som(kader, kaart, bord, "het bord")
		gelijk(Ui.balk_naast(), kader == TABLET or kader == TABLET_STAAND, "%s: naast de kaart op een tablet" % wat)
		for i in v.hokjes:
			var h := v.hokje_rect(i)
			waar(h.size.x >= UiKeuzes.HOKJE_SMAL and h.size.y >= (UiKeuzes.HOKJE_MIN_STAAND if kader == TELEFOON else UiKeuzes.HOKJE_MIN) - 1.5,
				"%s: hokje %d is groot genoeg om in te schrijven (%s)" % [wat, i, str(h.size)])
			waar(Rect2(Vector2.ZERO, v.size).grow(0.5).encloses(h), "%s: hokje %d ligt op de lei" % [wat, i])
		if kader == TABLET:
			waar(v.hokje_rect(0).size.y >= 96.0, "op een tablet zijn de hokjes ruim (%s)" % str(v.hokje_rect(0).size))
		_af()

func test_schrijven_is_antwoorden() -> void:
	for kader in KADERS:
		var wat := str(kader)
		_op(kader)
		var uit: Array = []
		var k := _kaart(42, uit)
		await _frames()
		if _strook() == null or not _strook().heeft_vlak():
			fout("%s: geen bord" % wat)
			_af()
			continue
		var voor := Reken.totaal()
		var mis := _schrijf(24)
		gelijk(str(mis.get("soort", "")), "mis", "%s: 24 is een ander getal" % wat)
		gelijk(uit, [24], "%s: het spel hoort de 24" % wat)
		waar(k.pauze, "%s: de kaart wacht even na een misser" % wat)
		waar(mis_wolk("proef"), "%s: nog een keer" % wat)
		gelijk(int(Reken.totaal()["reken"]) - int(voor["reken"]), 1, "%s: een geschreven antwoord is een rekentik" % wat)
		# during the pause nothing can be written
		waar(_strook().heeft_vlak(), "%s: na de misser staat het bord er nog (%s / %s)" % [wat, str(_vak("proef")), str(Ui.balk_rect())])
		if not _strook().heeft_vlak():
			_af()
			continue
		waar(not bool((_strook().vlak() as UiSchrijfvlak).mag.call()), "%s: in de pauze schrijf je niet" % wat)
		await (Engine.get_main_loop() as SceneTree).create_timer(maxf(Ui.MIS_PAUZE, UiSchrijfvlak.MIS_S) + 0.3).timeout
		waar(not k.pauze, "%s: daarna mag het weer" % wat)
		waar(_strook().heeft_vlak(), "%s: het bord staat er nog" % wat)
		if not _strook().heeft_vlak():
			_af()
			continue
		(_strook().vlak() as UiSchrijfvlak).verstrijk(UiSchrijfvlak.MIS_S + 0.5)
		var goed := _schrijf(42)
		gelijk(str(goed.get("soort", "")), "goed", "%s: 42 is goed" % wat)
		gelijk(uit, [24, 42], "%s: het spel hoort de 42" % wat)
		gelijk(int(Reken.totaal()["reken"]) - int(voor["reken"]), 2, "%s: twee rekentikken" % wat)
		gelijk(int(Reken.totaal()["spel"]) - int(voor["spel"]), 0, "%s: geen speeltik" % wat)
		waar((_strook().vlak() as UiSchrijfvlak).is_dicht(), "%s: het bord is dicht, het antwoord staat er" % wat)
		_af()

func test_een_krabbel_is_geen_antwoord() -> void:
	_op(TABLET)
	var uit: Array = []
	_kaart(42, uit)
	await _frames()
	var v := _strook().vlak() as UiSchrijfvlak
	v.klok_uit = true
	var voor := Reken.totaal()
	var r := v.hokje_rect(1)
	var krabbel := PackedVector2Array()
	for i in 40:
		krabbel.append(r.position + Vector2(r.size.x * (0.15 + 0.7 * fmod(i * 0.37, 1.0)), r.size.y * (0.15 + 0.7 * fmod(i * 0.61, 1.0))))
	v.proef_schrijf(" 4", func(_c: String, _r: Rect2) -> Array: return [krabbel])
	var u := v.oordeel_nu()
	waar(str(u.get("soort", "")) != "goed", "een krabbel is niet goed")
	if str(u.get("soort", "")) == "onleesbaar":
		gelijk(uit, [], "het spel hoort niets van een krabbel")
		gelijk(Reken.totaal(), voor, "en de rekenwacht ook niet")
		waar(not mis_wolk("proef"), "geen misser")
	_af()

func test_knoppen_voor_wie_knoppen_koos() -> void:
	for kader in KADERS:
		_op(kader, "knop")
		var uit: Array = []
		_kaart(42, uit)
		await _frames()
		var st := _strook()
		waar(st != null and not st.heeft_vlak(), "%s: vier knoppen" % str(kader))
		waar(st != null and st.get_node_or_null("Rij") != null, "%s: de rij knoppen" % str(kader))
		gelijk(Ui.balk_naast(), false, "%s: de strook onder de kaart" % str(kader))
		_af()

func test_zwevend_blijven_het_knoppen() -> void:
	# a card that may not dock, and a frame without room for a board
	_op(TABLET)
	var uit: Array = []
	_kaart(42, uit, {"balk": false})
	await _frames()
	waar(_strook() != null and not _strook().heeft_vlak(), "een zwevende kaart heeft knoppen")
	waar(_strook().get_node_or_null("Rij") != null, "de rij knoppen")
	_af()
	_op(KLEIN)
	_kaart(42, uit)
	await _frames()
	waar(_strook() != null and not _strook().heeft_vlak(), "%s: geen plaats voor een bord, dus knoppen" % str(KLEIN))
	waar(_strook().get_node_or_null("Rij") != null, "%s: de rij knoppen" % str(KLEIN))
	_af()

func test_grote_getallen() -> void:
	for kader in KADERS:
		var wat := str(kader)
		_op(kader)
		var uit: Array = []
		_kaart(135, uit, {"max": 3, "som": "9 × 15 ="})
		await _frames()
		var st := _strook()
		if st != null and st.heeft_vlak():
			var v := st.vlak() as UiSchrijfvlak
			gelijk(v.hokjes, 3, "%s: drie hokjes" % wat)
			waar(v.hokje_rect(0).size.x >= UiKeuzes.HOKJE_SMAL, "%s: breed genoeg (%s)" % [wat, str(v.hokje_rect(0).size)])
			gelijk(str(_schrijf(135).get("soort", "")), "goed", "%s: 135 geschreven" % wat)
			gelijk(uit, [135], "%s: het spel hoort 135" % wat)
		else:
			waar(st != null and st.get_node_or_null("Rij") != null, "%s: anders knoppen" % wat)
		_af()
	# four digits: a board on a tablet
	_op(TABLET)
	var uit4: Array = []
	_kaart(1350, uit4, {"max": 4, "som": "1 kg 350 g ="})
	await _frames()
	waar(_strook().heeft_vlak(), "vier cijfers passen op het bord van een tablet")
	gelijk((_strook().vlak() as UiSchrijfvlak).hokjes, 4, "vier hokjes")
	gelijk(str(_schrijf(1350).get("soort", "")), "goed", "1350 geschreven")
	_af()
	# five digits: never a board
	_op(TABLET)
	_kaart(12500, uit4, {"max": 5, "som": "25 × 500 ="})
	await _frames()
	waar(not _strook().heeft_vlak(), "vijf cijfers: knoppen")
	_af()

func test_een_kaart_met_eigen_keuzes_blijft_knoppen() -> void:
	_op(TABLET)
	var gekozen: Array = []
	Ui.somkaart({"x": 20.0, "z": 20.0}, "", {"id": "proef", "regel": "🐶 Wie krijgt het pakje?",
		"reken": true, "keuzes": [
			{"id": "a", "icoon": "🐶", "tekst": "Boef", "kies": func(_i, _k) -> void: gekozen.append("a")},
			{"id": "b", "icoon": "🐱", "tekst": "Muis", "kies": func(_i, _k) -> void: gekozen.append("b")}]})
	await _frames()
	waar(_strook() != null and not _strook().heeft_vlak(), "namen kies je, die schrijf je niet")
	_af()

func test_de_volgende_vraag_is_een_schoon_bord() -> void:
	_op(TABLET)
	var uit: Array = []
	_kaart(42, uit)
	await _frames()
	_schrijf(42)
	await _frames()
	_kaart(56, uit, {"som": "7 × 8 ="})
	await _frames()
	var v := _strook().vlak() as UiSchrijfvlak
	waar(v != null and not v.is_dicht() and v.is_leeg(), "de volgende som: een leeg, open bord")
	gelijk(v.goed, 56, "voor het nieuwe antwoord")
	gelijk(str(_schrijf(56).get("soort", "")), "goed", "en dat schrijf je")
	gelijk(uit, [42, 56], "het spel hoorde beide")
	_af()

# ------------------------------------------------------------------ zeggen

func _zeg(alternatieven: Array) -> void:
	var v := _strook().vlak() as UiZegvlak
	v.klok_uit = true
	v.tik()
	Ui.spraak.proef_hoor(alternatieven)

func test_zeggen_is_antwoorden() -> void:
	for kader in KADERS:
		var wat := str(kader)
		doe_alsof_oor()
		_op(kader, "zeg")
		var uit: Array = []
		var k := _kaart(42, uit)
		await _frames()
		var st := _strook()
		waar(st != null and st.heeft_vlak() and st.vlak() is UiZegvlak, "%s: de strook is een microfoon" % wat)
		if st == null or not (st.vlak() is UiZegvlak):
			_af()
			continue
		var bord := _vak("proef_keuzes")
		waar(Ui.balk_rect().grow(0.5).encloses(bord), "%s: de microfoon staat op het papier (%s in %s)" % [wat, str(bord), str(Ui.balk_rect())])
		_naast_of_in_de_som(kader, _vak("proef"), bord, "de microfoon")
		var voor := Reken.totaal()
		_zeg(["vierentwintig", "24"])
		gelijk(uit, [24], "%s: het spel hoort de 24" % wat)
		waar(k.pauze and mis_wolk("proef"), "%s: een ander getal is een misser" % wat)
		await (Engine.get_main_loop() as SceneTree).create_timer(maxf(Ui.MIS_PAUZE, UiZegvlak.MIS_S) + 0.3).timeout
		if _strook() == null or not (_strook().vlak() is UiZegvlak):
			fout("%s: na de misser is de microfoon weg" % wat)
			_af()
			continue
		(_strook().vlak() as UiZegvlak).verstrijk(UiZegvlak.MIS_S + 0.5)
		_zeg(["tweeënveertig", "42"])
		gelijk(uit, [24, 42], "%s: het spel hoort de 42" % wat)
		gelijk(int(Reken.totaal()["reken"]) - int(voor["reken"]), 2, "%s: twee rekentikken, de tik op de microfoon telt niet" % wat)
		gelijk(int(Reken.totaal()["spel"]) - int(voor["spel"]), 0, "%s: geen speeltik" % wat)
		waar((_strook().vlak() as UiZegvlak).is_dicht(), "%s: het antwoord staat er" % wat)
		_af()

func test_niet_verstaan_wordt_schrijven() -> void:
	doe_alsof_oor()
	_op(TABLET, "zeg")
	var uit: Array = []
	_kaart(42, uit)
	await _frames()
	var voor := Reken.totaal()
	for _i in UiZegvlak.OP_NA:
		if _strook().vlak() is UiZegvlak:
			var v := _strook().vlak() as UiZegvlak
			v.klok_uit = true
			v.tik()
			Ui.spraak.proef_stil()
	await _frames(4)
	gelijk(uit, [], "stilte is geen antwoord")
	gelijk(Reken.totaal(), voor, "en geen tik voor de rekenwacht")
	waar(not mis_wolk("proef"), "geen misser")
	waar(_strook().heeft_vlak() and _strook().vlak() is UiSchrijfvlak, "twee keer niet verstaan: deze vraag krijgt het krijtbord")
	gelijk(str(_schrijf(42).get("soort", "")), "goed", "en daar schrijf je het")
	gelijk(uit, [42], "het spel hoort de 42")
	_af()

func test_zeggen_zonder_oor_schrijft() -> void:
	_op(TABLET, "")
	State.s["antwoord"] = "zeg"
	var uit: Array = []
	_kaart(42, uit)
	await _frames()
	waar(_strook().heeft_vlak() and _strook().vlak() is UiSchrijfvlak, "het hotel wil zeggen, dit apparaat hoort niet: het krijtbord")
	_af()

func test_een_opnieuw_getekende_kaart_toont_wat_het_bord_las() -> void:
	# a game that draws its card again after a miss (the check-in does): the new
	# board shows what the old one read, for the rest of its time
	_op(TABLET)
	var uit: Array = []
	_kaart(42, uit)
	await _frames()
	_schrijf(24)
	_kaart(42, uit)
	await _frames()
	var v := _strook().vlak() as UiSchrijfvlak
	waar(v != null and v.is_dicht(), "het nieuwe bord toont nog even wat er gelezen is")
	v.klok_uit = true
	v.verstrijk(UiSchrijfvlak.MIS_S + 0.2)
	waar(not v.is_dicht() and v.is_leeg(), "en is daarna leeg en open")
	_af()

# ------------------------------------------------------------------ de vinger

## A real finger on the board of a card: down, along and up through the board's
## own input — the chalk is heard, and a "1" written that way is the answer.
func test_een_echte_vinger_op_het_bord_van_een_kaart() -> void:
	_op(TABLET)
	var uit: Array = []
	_kaart(11, uit, {"som": "5 + 6 ="})
	await _frames()
	var v := _strook().vlak() as UiSchrijfvlak
	v.klok_uit = true
	waar(v.wenk, "het lege bord wenkt: hier schrijf je")
	var gehoord := Snd.luister(func() -> void:
		for i in 2:
			var r := v.hokje_rect(i)
			var van := Vector2(r.get_center().x, r.position.y + r.size.y * 0.2)
			var tot := Vector2(r.get_center().x, r.position.y + r.size.y * 0.8)
			var neer := InputEventMouseButton.new()
			neer.button_index = MOUSE_BUTTON_LEFT
			neer.pressed = true
			neer.position = van
			v._gui_input(neer)
			for stap in 8:
				var m := InputEventMouseMotion.new()
				m.position = van.lerp(tot, (stap + 1) / 8.0)
				v._gui_input(m)
			var op := InputEventMouseButton.new()
			op.button_index = MOUSE_BUTTON_LEFT
			op.pressed = false
			op.position = tot
			v._gui_input(op))
	waar(gehoord.has("krijt"), "het krijt is te horen (%s)" % str(gehoord))
	waar(not v.is_leeg(), "de vinger schreef")
	v.verstrijk(1.0)
	gelijk(uit, [11], "elf, met een echte vinger geschreven")
	_af()
