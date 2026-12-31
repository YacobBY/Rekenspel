extends Proef
## Het zegvlak (`ui/zegvlak.gd`): het kind ZEGT het antwoord.  Het oor is het
## nagemaakte van `Proef.doe_alsof_oor()`; wat het hoort is
## `Ui.spraak.proef_hoor([...])`.  De klok is `verstrijk`.
##
## Het echte oor (`web/oor/`) geeft telwoorden met een zekerheid, en dan wil de
## regel (`core/zegregel.gd`, `tests/test_zegregel.gd`) een ander getal TWEE keer
## horen voor het een misser is: `_zeg(v, [...], 1.0)`.  Zonder zekerheid is het
## nagemaakte oor er een dat voor zijn woord instaat (één keer is genoeg): zo
## testen de toetsen die over iets anders gaan.

var _laag: Control = null
var _uit: Array = []
var _open := 0
var _op := 0

func _vlak(goed: int, hokjes := 2, maat := Vector2(260, 132), oor := true) -> UiZegvlak:
	if oor:
		doe_alsof_oor()
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = Vector2(400, 300)
	boom.root.add_child(_laag)
	var v := UiZegvlak.new()
	v.klok_uit = true
	v.lei = true
	_laag.add_child(v)
	v.position = Vector2(20, 30)
	v.size = maat
	_uit = []
	_open = 0
	_op = 0
	v.oordeel.connect(func(u: Dictionary) -> void: _uit.append(u))
	v.weer_open.connect(func() -> void: _open += 1)
	v.geeft_op.connect(func() -> void: _op += 1)
	v.vraag(hokjes, goed)
	return v

func _af() -> void:
	if _laag != null:
		_laag.free()
		_laag = null

func _soorten() -> String:
	var s: Array[String] = []
	for u in _uit:
		s.append(str(u["soort"]))
	return ",".join(s)

## A real finger on the microphone: down and up on its middle.
func _vinger(v: UiZegvlak, op := Vector2.INF) -> void:
	var plek := v.knop_rect().get_center()
	var neer := InputEventMouseButton.new()
	neer.button_index = MOUSE_BUTTON_LEFT
	neer.pressed = true
	neer.position = plek
	v._gui_input(neer)
	var los := InputEventMouseButton.new()
	los.button_index = MOUSE_BUTTON_LEFT
	los.pressed = false
	los.position = plek if op == Vector2.INF else op
	v._gui_input(los)

## Tap the microphone and say `alternatieven`: with a `zeker` as the real ear
## reports it, without one as an ear that vouches for what it heard.
func _zeg(v: UiZegvlak, alternatieven: Array, zeker := -1.0) -> void:
	_vinger(v)
	waar(v.luistert(), "na de tik luistert het (%s)" % str(alternatieven))
	Ui.spraak.proef_hoor(alternatieven, zeker)

func test_het_antwoord_is_meteen_goed() -> void:
	var v := _vlak(27)
	gelijk(v.stand(), UiZegvlak.RUST, "eerst wacht de microfoon")
	waar(not v.is_dicht(), "open")
	gelijk(Ui.spraak.gevraagd(), 0, "het luistert nooit uit zichzelf")
	_vinger(v)
	gelijk(v.stand(), UiZegvlak.LUISTERT, "een tik en het luistert")
	waar(Ui.spraak.bezig(), "het oor is aan")
	gelijk(_uit.size(), 0, "nog geen oordeel")
	Ui.spraak.proef_hoor(["27"])
	gelijk(_soorten(), "goed", "27 is goed")
	gelijk(int(_uit[0]["getal"]), 27, "het getal")
	waar(v.is_dicht(), "het vlak is dicht: het staat er in goud")
	gelijk(v.stand(), UiZegvlak.GOED, "de stand")
	_vinger(v)
	gelijk(Ui.spraak.gevraagd(), 1, "op een dicht vlak doet een tik niets meer")
	gelijk(_op, 0, "en het geeft niet op")
	_af()

func test_zoals_een_kind_het_zegt() -> void:
	for zin in ["zeven en twintig", "Zevenentwintig.", "het is 27", "eh 27", "27 koekjes",
			"7 en 20", "3 keer 9 is 27", "zevenentwintig toch"]:
		var v := _vlak(27)
		_zeg(v, [zin])
		gelijk(_soorten(), "goed", '"%s" is 27' % zin)
		_af()
	var v1 := _vlak(1, 1)
	_zeg(v1, ["een koekje"])
	gelijk(_soorten(), "goed", "een koekje is 1")
	_af()
	var v4 := _vlak(4, 1)
	_zeg(v4, ["voor"], 0.3)
	gelijk(_soorten(), "goed", "voor klinkt als vier")
	_af()
	var v0 := _vlak(0, 1)
	_zeg(v0, ["nul"])
	gelijk(_soorten(), "goed", "nul is 0")
	_af()
	var groot := _vlak(1350, 3)
	_zeg(groot, ["dertienhonderd vijftig"])
	gelijk(_soorten(), "goed", "dertienhonderd vijftig is 1350")
	_af()

## What the ear wrote at the END is what counts; its first impression (the
## second alternative) can only make it unsure.
func test_alleen_het_slot_telt() -> void:
	var v := _vlak(42)
	_zeg(v, ["tweeënveertig", "twee"], 1.0)
	gelijk(_soorten(), "goed", "eerst 'twee' gedacht, aan het slot 42: goed")
	_af()
	v = _vlak(42)
	_zeg(v, ["twaalf", "tweeënveertig"], 1.0)
	gelijk(_soorten(), "onleesbaar", "aan het slot 12: niet goed — en niet zeker, dus ook geen misser")
	gelijk(v.stand(), UiZegvlak.TWIJFEL, "het laat zien wat het hoorde")
	_af()

## 24 is not 42: another number, heard for certain, is a miss.
func test_een_ander_getal_is_mis() -> void:
	var v := _vlak(42)
	_zeg(v, ["24"])
	gelijk(_soorten(), "mis", "24 is geen 42")
	gelijk(int(_uit[0]["getal"]), 24, "het vlak zegt wat het hoorde")
	waar(v.is_dicht(), "het laat even zien wat het hoorde")
	gelijk(v.stand(), UiZegvlak.HOORDE, "de stand")
	_vinger(v)
	gelijk(Ui.spraak.gevraagd(), 1, "zolang luistert het niet")
	v.verstrijk(UiZegvlak.MIS_S - 0.2)
	gelijk(_open, 0, "nog niet open")
	v.verstrijk(0.4)
	gelijk(_open, 1, "daarna is het weer open")
	waar(not v.is_dicht(), "en mag het kind het nog eens zeggen")
	gelijk(v.stand(), UiZegvlak.RUST, "de microfoon wacht weer")
	_zeg(v, ["tweeënveertig"])
	gelijk(_soorten(), "mis,goed", "daarna het goede")
	gelijk(_op, 0, "een misser is geen opgeven")
	_af()

func test_stilte_en_onzin_zijn_nooit_een_misser() -> void:
	for geval in [[], ["ik weet het niet"], ["iets"], ["zes zeven"], ["zes iets zeven"], ["6 keer 7"]]:
		var v := _vlak(42)
		_vinger(v)
		if (geval as Array).is_empty():
			Ui.spraak.proef_stil()
		else:
			Ui.spraak.proef_hoor(geval, 1.0)
		gelijk(_soorten(), "onleesbaar", "%s: geen misser" % str(geval))
		waar(not v.is_dicht(), "het vlak blijft open")
		gelijk(v.stand(), UiZegvlak.NOG_EENS, "het vraagt het nog eens")
		gelijk(_op, 0, "één keer niet verstaan is nog geen opgeven")
		_zeg(v, ["tweeënveertig"], 1.0)
		gelijk(_soorten(), "onleesbaar,goed", "daarna gewoon goed")
		_af()

## The real ear: another number heard ONCE is never a miss.  It shows what it
## heard, asks again, and only the same number a second time — the ear sure of it
## both times — is a miss.
func test_een_ander_getal_eerst_nog_eens() -> void:
	var v := _vlak(42)
	_zeg(v, ["dertien"], 1.0)
	gelijk(_soorten(), "onleesbaar", "13 voor 42, één keer: geen misser")
	gelijk(v.stand(), UiZegvlak.TWIJFEL, "het laat zien wat het hoorde")
	waar(not v.is_dicht(), "en blijft open")
	gelijk(_open, 0, "er was geen misser, dus ook geen 'weer open'")
	v.verstrijk(UiZegvlak.HOORDE_S + 0.1)
	gelijk(v.stand(), UiZegvlak.NOG_EENS, "daarna vraagt het het nog eens")
	_zeg(v, ["dertien"], 1.0)
	gelijk(_soorten(), "onleesbaar,mis", "nog een keer 13, weer zeker: nu is het een misser")
	gelijk(int(_uit[1]["getal"]), 13, "van 13")
	waar(v.is_dicht(), "het vlak is even dicht")
	gelijk(v.stand(), UiZegvlak.HOORDE, "en laat de 13 zien")
	v.verstrijk(UiZegvlak.MIS_S + 0.1)
	gelijk(_open, 1, "daarna weer open")
	# after the miss the count starts again: 13 once more is heard, not a miss
	_zeg(v, ["dertien"], 1.0)
	gelijk(_soorten(), "onleesbaar,mis,onleesbaar", "na de misser telt het opnieuw")
	_zeg(v, ["tweeënveertig"], 1.0)
	gelijk(_soorten(), "onleesbaar,mis,onleesbaar,goed", "en het goede antwoord is goed")
	gelijk(_op, 0, "zonder opgeven")
	_af()
	# a tap while the number still stands there listens again at once
	v = _vlak(42)
	_zeg(v, ["dertien"], 1.0)
	_zeg(v, ["tweeënveertig"], 1.0)
	gelijk(_soorten(), "onleesbaar,goed", "meteen opnieuw zeggen mag")
	_af()

## ... and what never becomes a miss, however often it is heard.
func test_wat_nooit_een_misser_wordt() -> void:
	# the ear is not sure
	var v := _vlak(42)
	_zeg(v, ["dertien"], 0.8)
	_zeg(v, ["dertien"], 0.8)
	gelijk(_soorten(), "onleesbaar,onleesbaar", "twee keer 13, onzeker: geen misser")
	_af()
	# a number that looks like the answer (zes / zeven: the ear's own mistake)
	v = _vlak(37)
	_zeg(v, ["zesendertig"], 1.0)
	_zeg(v, ["zesendertig"], 1.0)
	gelijk(_soorten(), "onleesbaar,onleesbaar", "twee keer 36 voor 37: geen misser")
	_af()
	# two different numbers
	v = _vlak(42)
	_zeg(v, ["dertien"], 1.0)
	_zeg(v, ["eenenzestig"], 1.0)
	gelijk(_soorten(), "onleesbaar,onleesbaar", "13 en dan 61: geen misser")
	_af()
	# the same number, but with silence in between
	v = _vlak(42)
	_zeg(v, ["dertien"], 1.0)
	_vinger(v)
	Ui.spraak.proef_stil()
	gelijk(_op, 0, "twee keer geen antwoord is nog geen opgeven")
	_zeg(v, ["dertien"], 1.0)
	gelijk(_soorten(), "onleesbaar,onleesbaar,onleesbaar", "13, stilte, 13: niet twee keer achter elkaar")
	gelijk(_op, 1, "drie keer geen antwoord: het krijtbord")
	_af()

## `UiZegvlak.beoordeel` is `Zegregel.beoordeel` (its own tests: test_zegregel).
func test_de_regel_is_de_zegregel() -> void:
	var u := {"soort": "tekst", "alternatieven": [{"tekst": "dertien", "zeker": 1.0}], "onbekend": false}
	gelijk(str(UiZegvlak.beoordeel(u, 42)), str(Zegregel.beoordeel(u, 42, -1)), "één keer")
	gelijk(str(UiZegvlak.beoordeel(u, 42, 13)), str(Zegregel.beoordeel(u, 42, 13)), "de tweede keer")
	gelijk(str(UiZegvlak.beoordeel(u, 42, 13)["soort"]), "mis", "en dat is dan een misser")
	gelijk(str(UiZegvlak.beoordeel(u, 13)["soort"]), "goed", "het antwoord is goed")

## `mag` shuts the microphone (the pause after a miss, the nap): a tap does
## nothing then.
func test_als_het_niet_mag_is_de_microfoon_doof() -> void:
	var v := _vlak(42)
	var open := [false]
	v.mag = func() -> bool: return open[0]
	_vinger(v)
	gelijk(v.stand(), UiZegvlak.RUST, "dicht: het luistert niet")
	gelijk(Ui.spraak.gevraagd(), 0, "het oor is niet gevraagd")
	open[0] = true
	_vinger(v)
	gelijk(v.stand(), UiZegvlak.LUISTERT, "open: het luistert")
	# it is shut while the child speaks (the animal fell asleep): nothing counts
	open[0] = false
	Ui.spraak.proef_hoor(["24"])
	gelijk(_uit.size(), 0, "wat gezegd werd terwijl het dichtging telt niet")
	gelijk(v.stand(), UiZegvlak.RUST, "de microfoon wacht weer")
	_af()

func test_drie_keer_geen_antwoord_geeft_op() -> void:
	gelijk(UiZegvlak.OP_NA, 3, "drie keer: 'nog eens' en dan nog een kans voor het krijtbord komt")
	var v := _vlak(42)
	_vinger(v)
	Ui.spraak.proef_stil()
	gelijk(_op, 0, "na één keer nog niet")
	_zeg(v, ["bla"])
	gelijk(_op, 0, "na twee keer nog niet")
	_zeg(v, ["dertien"], 0.5)
	gelijk(_soorten(), "onleesbaar,onleesbaar,onleesbaar", "drie keer geen antwoord")
	gelijk(_op, 1, "het vlak geeft op: het schrijfbord mag komen")
	waar(v.is_dicht(), "en is dicht")
	gelijk(v.stand(), UiZegvlak.OP, "de stand")
	_vinger(v)
	gelijk(Ui.spraak.gevraagd(), 3, "een tik doet niets meer")
	gelijk(_op, 1, "en het zegt het maar één keer")
	_af()
	# a miss in between was understood: the count starts again
	v = _vlak(42)
	_vinger(v)
	Ui.spraak.proef_stil()
	_zeg(v, ["24"])
	v.verstrijk(UiZegvlak.MIS_S + 0.1)
	_vinger(v)
	Ui.spraak.proef_stil()
	_vinger(v)
	Ui.spraak.proef_stil()
	gelijk(_soorten(), "onleesbaar,mis,onleesbaar,onleesbaar", "niet verstaan, mis, twee keer niet verstaan")
	gelijk(_op, 0, "dat is niet drie keer achter elkaar")
	# and a new question starts again too
	v.vraag(2, 56)
	_vinger(v)
	Ui.spraak.proef_stil()
	gelijk(_op, 0, "een nieuwe vraag begint opnieuw te tellen")
	_af()

func test_een_fout_die_blijft_geeft_op() -> void:
	for code in ["laden", "herkenner", "not-allowed", "audio-capture"]:
		var v := _vlak(42)
		_vinger(v)
		Ui.spraak.proef_fout(code)
		gelijk(_op, 1, "%s: het vlak geeft op" % code)
		gelijk(_uit.size(), 0, "%s: zonder oordeel, dus zonder misser" % code)
		waar(v.is_dicht(), "%s: dicht" % code)
		_af()
	# an error that passes is only "not understood"
	for code in ["bezet", "microfoon", "weg", "aborted"]:
		var w := _vlak(42)
		_vinger(w)
		Ui.spraak.proef_fout(code)
		gelijk(_soorten(), "onleesbaar", "%s: niet verstaan" % code)
		gelijk(_op, 0, "%s: geen opgeven" % code)
		_af()

func test_zonder_oor_geeft_het_meteen_op() -> void:
	var v := _vlak(42, 2, Vector2(260, 132), false)
	_vinger(v)
	gelijk(_op, 1, "geen herkenner: meteen het schrijfbord")
	gelijk(_uit.size(), 0, "zonder oordeel")
	gelijk(Ui.spraak.gevraagd(), 0, "het oor is niet eens gevraagd")
	_af()
	# the microphone was refused on an earlier card: the next card gives up at once
	v = _vlak(42)
	_vinger(v)
	Ui.spraak.proef_fout("not-allowed")
	v.vraag(2, 56)
	_op = 0
	_vinger(v)
	gelijk(_op, 1, "na een weigering ook op de volgende vraag")
	_af()

## The ear never answers: after LUISTER_MAX that is "not understood", no miss.
func test_een_oor_dat_niet_antwoordt() -> void:
	var v := _vlak(42)
	_vinger(v)
	v.verstrijk(UiZegvlak.LUISTER_MAX - 0.5)
	gelijk(_uit.size(), 0, "het wacht nog")
	v.verstrijk(1.0)
	gelijk(_soorten(), "onleesbaar", "te lang: niet verstaan")
	waar(not Ui.spraak.bezig(), "het oor is weer vrij")
	gelijk(v.stand(), UiZegvlak.NOG_EENS, "het vraagt het nog eens")
	_af()

func test_een_vinger_die_wegglijdt_drukt_niets() -> void:
	var v := _vlak(42)
	_vinger(v, Vector2(-40, -40))
	gelijk(v.stand(), UiZegvlak.RUST, "losgelaten naast het vlak: niets")
	# a tap anywhere on the vlak presses the microphone
	var neer := InputEventMouseButton.new()
	neer.button_index = MOUSE_BUTTON_LEFT
	neer.pressed = true
	neer.position = Vector2(12, 12)
	v._gui_input(neer)
	var los := InputEventMouseButton.new()
	los.button_index = MOUSE_BUTTON_LEFT
	los.pressed = false
	los.position = Vector2(12, 12)
	v._gui_input(los)
	gelijk(v.stand(), UiZegvlak.LUISTERT, "een tik in de hoek van het vlak luistert ook")
	# while it listens another tap does nothing
	_vinger(v)
	gelijk(Ui.spraak.gevraagd(), 1, "tijdens het luisteren doet een tik niets")
	_af()

func test_toon_goed_en_een_nieuwe_vraag() -> void:
	var v := _vlak(42)
	v.toon_goed(42)
	waar(v.is_dicht(), "dicht")
	gelijk(v.stand(), UiZegvlak.GOED, "het antwoord staat er")
	_vinger(v)
	gelijk(Ui.spraak.gevraagd(), 0, "en de microfoon doet niets")
	v.vraag(2, 56)
	waar(not v.is_dicht(), "een nieuwe vraag is open")
	gelijk(v.stand(), UiZegvlak.RUST, "met de microfoon")
	# a new question while it listens: the ear is let go
	_vinger(v)
	waar(Ui.spraak.bezig(), "het luistert")
	v.vraag(2, 63)
	waar(not Ui.spraak.bezig(), "een nieuwe vraag laat het oor los")
	gelijk(_uit.size(), 0, "zonder oordeel")
	_af()

func test_een_vlak_dat_weggaat_laat_het_oor_los() -> void:
	var v := _vlak(42)
	_vinger(v)
	waar(Ui.spraak.bezig(), "het luistert")
	_af()
	waar(not Ui.spraak.bezig(), "het vlak is weg: het oor is vrij")
	waar(not Ui.spraak.proef_hoor(["24"]), "en wat er nog gezegd wordt hoort niemand")

func test_een_tweede_microfoon_neemt_het_oor_over() -> void:
	var a := _vlak(42)
	var laag_a := _laag
	_vinger(a)
	var b := UiZegvlak.new()
	b.klok_uit = true
	laag_a.add_child(b)
	b.position = Vector2(20, 170)
	b.size = Vector2(260, 120)
	var bij_b: Array = []
	b.oordeel.connect(func(u: Dictionary) -> void: bij_b.append(u))
	b.vraag(2, 24)
	_vinger(b)
	gelijk(a.stand(), UiZegvlak.RUST, "de eerste luistert niet meer")
	gelijk(b.stand(), UiZegvlak.LUISTERT, "de tweede wel")
	Ui.spraak.proef_hoor(["24"])
	gelijk(_uit.size(), 0, "de eerste hoort er niets van (24 was daar een misser geweest)")
	gelijk(bij_b.size(), 1, "de tweede wel")
	_af()

## The line `tools/speel.js` reads for `zeg <tekst>`.
func test_de_probe_regel() -> void:
	var v := _vlak(42)
	var regel := v.probe_regel()
	var re := RegEx.new()
	re.compile("^\\[probe\\] zegvlak dicht=(\\d) stand=(\\w+) knop=(-?\\d+),(-?\\d+),(\\d+),(\\d+)$")
	var m := re.search(regel)
	waar(m != null, "de vorm: %s" % regel)
	gelijk(m.get_string(1), "0", "open")
	gelijk(m.get_string(2), "rust", "de stand")
	var knop := Rect2(float(m.get_string(3)), float(m.get_string(4)), float(m.get_string(5)), float(m.get_string(6)))
	waar(v.get_global_rect().grow(1.0).encloses(knop), "de knop ligt op het vlak: %s in %s" % [knop, v.get_global_rect()])
	waar(knop.size.x >= 44.0, "en is groot genoeg voor een vinger (%d)" % int(knop.size.x))
	_vinger(v)
	waar(v.probe_regel().contains("stand=luistert"), "luistert: %s" % v.probe_regel())
	Ui.spraak.proef_hoor(["24"])
	waar(v.probe_regel().contains("dicht=1 stand=hoorde"), "hoorde: %s" % v.probe_regel())
	v.verstrijk(UiZegvlak.MIS_S + 0.1)
	_zeg(v, ["42"])
	waar(v.probe_regel().contains("dicht=1 stand=goed"), "goed: %s" % v.probe_regel())
	_af()

## It lies where the writing board lies: in the bar of a tablet, the side
## column of a phone (216 units), the panel of an upright phone, a floating card.
func test_het_past_waar_het_schrijfvlak_past() -> void:
	var v := _vlak(42)
	var schrijf := UiSchrijfvlak.new()
	gelijk(v.inhoud_maat(), schrijf.inhoud_maat(), "dezelfde maat als het schrijfvlak")
	schrijf.free()
	_af()
	var f: Font = UiThema.laad_font(true)
	for maat in [Vector2(260, 132), Vector2(216, 132), Vector2(190, 96), Vector2(196, 110),
			Vector2(336, 120), Vector2(336, 96), Vector2(460, 132)]:
		for met_lei in [true, false]:
			v = _vlak(42, 2, maat)
			v.lei = met_lei
			var k := v.knop_rect()
			var vlak := Rect2(Vector2.ZERO, maat)
			waar(vlak.encloses(k), "%s lei=%s: de microfoon ligt op het vlak (%s)" % [maat, met_lei, k])
			waar(k.size.x >= 44.0, "%s lei=%s: de microfoon is %d groot" % [maat, met_lei, int(k.size.x)])
			waar(is_equal_approx(k.size.x, k.size.y), "%s: rond" % maat)
			waar(v.woord_maat() >= UiThema.VLOER, "%s: de letters zijn %d" % [maat, v.woord_maat()])
			waar(k.end.y + 4.0 + v.woord_maat() * 1.35 <= maat.y + 0.5,
				"%s lei=%s: het woord past eronder" % [maat, met_lei])
			if f != null:
				for zin in [UiTekst.ZEG_KNOP, UiTekst.ZEG_LUISTER, UiTekst.ZEG_LAADT, UiTekst.ZEG_MAG]:
					var woord := UiZegvlak._delen(zin)[1]
					var breed := f.get_string_size(woord, HORIZONTAL_ALIGNMENT_LEFT, -1, v.woord_maat()).x
					waar(breed <= maat.x, '%s: "%s" past in de breedte (%d)' % [maat, woord, int(breed)])
			_af()

## Pictogram AND word, at most 8 words and 40 characters, every glyph in the fonts.
func test_de_teksten() -> void:
	for zin in [UiTekst.ZEG_KNOP, UiTekst.ZEG_LUISTER, UiTekst.ZEG_NOG_EENS, UiTekst.ZEG_SCHRIJF,
			UiTekst.ZEG_KEUZE, UiTekst.ZEG_LAADT, UiTekst.ZEG_MAG]:
		var delen := UiZegvlak._delen(zin)
		waar(not delen[0].is_empty() and delen[0].unicode_at(0) > 0x2000, '"%s" begint met een pictogram' % zin)
		waar(not delen[1].is_empty(), '"%s" heeft ook een woord' % zin)
		waar(zin.length() <= 40, '"%s" is hooguit 40 tekens' % zin)
		waar(delen[1].split(" ", false).size() <= 8, '"%s" is hooguit 8 woorden' % zin)
		gelijk(str(Ui.mist_tekens(zin)), "[]", '"%s": elk teken in de fonts' % zin)
	gelijk(str(Ui.mist_tekens(UiTekst.ZEG_HOORDE)), "[]", "het oor heeft een glyph")
	gelijk(str(Ui.mist_tekens(UiTekst.ZEG_OUDERS)), "[]", "de regel voor ouders ook")
	waar(UiTekst.ZEG_OUDERS.count(".") <= 2, "voor ouders: hooguit twee zinnen")
	waar(UiTekst.ZEG_OUDERS.contains("op dit toestel"), "en hij zegt dat de stem op het toestel blijft")
	waar(UiTekst.ZEG_OUDERS.contains("40 MB"), "en wat het spel de eerste keer ophaalt")
	waar(not UiTekst.ZEG_OUDERS.to_lower().contains("google") and not UiTekst.ZEG_OUDERS.to_lower().contains("spraakdienst"),
		"er is geen spraakdienst meer")

# ------------------------------------------------------------------ het oor komt binnen

## A vlak on screen asks for the ear's model at once, so that a tap listens
## without waiting — and only a vlak does: nothing else in the game asks.
func test_een_vlak_op_het_scherm_haalt_het_oor() -> void:
	doe_alsof_oor()
	gelijk(Ui.spraak.bereid_gevraagd(), 0, "zonder vlak vraagt niemand om het oor")
	var v := _vlak(42)
	await (Engine.get_main_loop() as SceneTree).process_frame
	gelijk(Ui.spraak.bereid_gevraagd(), 1, "het vlak vraagt erom zodra het er staat")
	gelijk(Ui.spraak.gevraagd(), 0, "maar het luistert niet uit zichzelf")
	gelijk(v.stand(), UiZegvlak.RUST, "de microfoon wacht")
	_af()
	# the only places in the game that ask the page for the ear: the vlak, and the ear itself
	var bronnen := 0
	for pad in _gd("res://"):
		if pad.begins_with("res://tests/") or pad == "res://ui/spraak.gd":
			continue
		var tekst := FileAccess.get_file_as_string(pad)
		if tekst.contains("spraak.bereid(") or tekst.contains(".bereid()"):
			bronnen += 1
			gelijk(pad, "res://ui/zegvlak.gd", "alleen het zegvlak haalt het oor op")
	gelijk(bronnen, 1, "één plek")

func _gd(map: String) -> Array[String]:
	var uit: Array[String] = []
	var d := DirAccess.open(map)
	if d == null:
		return uit
	for sub in d.get_directories():
		if sub.begins_with(".") or sub == "build" or sub == "web":
			continue
		uit.append_array(_gd(map.path_join(sub)))
	for f in d.get_files():
		if f.ends_with(".gd"):
			uit.append(map.path_join(f))
	return uit

## The first time the model has to come in: a tap waits ("⬇ Even wachten"), the
## ring fills, and the moment the ear listens the vlak says so.  What the child
## says is judged as ever.
func test_een_tik_wacht_op_het_oor() -> void:
	var v := _vlak(42)
	_vinger(v)
	gelijk(v.stand(), UiZegvlak.LUISTERT, "een oor dat er al is luistert meteen")
	Ui.spraak.stop()
	_af()
	# an ear that still has to come in: the pretended ear says so itself
	v = _vlak(42)
	v.tik()
	var gevraagd := Ui.spraak.gevraagd()
	# (the pretended ear said "luistert" at once; put the vlak back in its waiting state)
	v._zet(UiZegvlak.WACHT)
	Ui.spraak.proef_stand("laden", 0.3)
	gelijk(v.stand(), UiZegvlak.WACHT, "het model komt binnen: het wacht")
	waar(v.bezig(), "en het is bezig: een tweede tik doet niets")
	_vinger(v)
	gelijk(Ui.spraak.gevraagd(), gevraagd, "geen tweede verzoek")
	gelijk(v._regel(), UiTekst.ZEG_LAADT, "het zegt dat het even wacht")
	waar(v._komt_binnen(), "en de ring vult zich")
	gelijk(Ui.spraak.laad_deel(), 0.3, "op 30 %")
	Ui.spraak.proef_stand("laden", 0.9)
	gelijk(v.stand(), UiZegvlak.WACHT, "nog steeds")
	Ui.spraak.proef_stand("vraagt")
	gelijk(v._regel(), UiTekst.ZEG_MAG, "de browser vraagt of de microfoon mag")
	Ui.spraak.proef_stand("luistert")
	gelijk(v.stand(), UiZegvlak.LUISTERT, "nu luistert het")
	gelijk(v._regel(), UiTekst.ZEG_LUISTER, "en zegt het dat")
	waar(not v._komt_binnen(), "de ring is weg")
	Ui.spraak.proef_stand("stem")
	gelijk(v.stand(), UiZegvlak.LUISTERT, "het kind praat: het luistert nog")
	Ui.spraak.proef_hoor(["tweeënveertig"], 1.0)
	gelijk(_soorten(), "goed", "en wat het zegt is goed")
	_af()

## An ear that never comes in is nobody's miss: the vlak gives up, the slate comes.
func test_een_oor_dat_niet_binnenkomt() -> void:
	var v := _vlak(42)
	v.tik()
	v._zet(UiZegvlak.WACHT)
	Ui.spraak.proef_stand("laden", 0.1)
	v.verstrijk(UiZegvlak.WACHT_MAX - 1.0)
	gelijk(_op, 0, "het wacht nog")
	# every sign of life starts the wait again
	Ui.spraak.proef_stand("laden", 0.2)
	v.verstrijk(UiZegvlak.WACHT_MAX - 1.0)
	gelijk(_op, 0, "er kwam nog iets binnen: het wacht verder")
	v.verstrijk(2.0)
	gelijk(_op, 1, "daarna geeft het op")
	gelijk(_uit.size(), 0, "zonder oordeel, dus zonder misser")
	waar(not Ui.spraak.bezig(), "en het oor is vrij")
	_af()
	# the page says the model cannot come in
	v = _vlak(42)
	_vinger(v)
	Ui.spraak.proef_fout("laden")
	gelijk(_op, 1, "'laden': meteen het krijtbord")
	waar(not Ui.spraak.kan(), "en het oor rust even")
	_af()
