extends Proef
## Het schrijfvlak (`ui/schrijfvlak.gd`): wanneer kijkt het, en wat doet het met
## wat er staat?  De hand is `proef_schrijf` (de cijfers van `core/cijfers.json`
## in de hokjes) of een nagemaakte kinderhand (`tests/kinderhand.gd`); de klok is
## `verstrijk`.

var _laag: Control = null
var _uit: Array = []

func _vlak(hokjes: int, goed: int) -> UiSchrijfvlak:
	var boom := Engine.get_main_loop() as SceneTree
	_laag = Control.new()
	_laag.size = Vector2(400, 300)
	boom.root.add_child(_laag)
	var v := UiSchrijfvlak.new()
	v.klok_uit = true
	_laag.add_child(v)
	v.position = Vector2(20, 20)
	v.size = Vector2(300, 160)
	_uit = []
	v.oordeel.connect(func(u: Dictionary) -> void: _uit.append(u))
	v.vraag(hokjes, goed)
	return v

func _af() -> void:
	if _laag != null:
		_laag.queue_free()
		_laag = null

func _soorten() -> String:
	var s: Array[String] = []
	for u in _uit:
		s.append(str(u["soort"]))
	return ",".join(s)

## The hand of a child in box `r`: wobbly, slanted, in pieces.
func _hand(zaad: int) -> Callable:
	var h := KinderHand.new(zaad)
	return func(c: String, _r: Rect2) -> Array: return h.teken(c)

func test_de_hokjes_passen() -> void:
	for n in [1, 2, 3]:
		var v := _vlak(n, 5)
		var vorige := -1.0
		for i in n:
			var r := v.hokje_rect(i)
			waar(Rect2(Vector2.ZERO, v.size).grow(0.5).encloses(r), "%d hokjes: hokje %d ligt op het vlak" % [n, i])
			waar(r.position.x > vorige, "%d hokjes: van links naar rechts" % n)
			vorige = r.end.x
			gelijk(UiSchrijfvlak.hokje_in(v.size, n, i), r, "de statische maat is dezelfde")
		_af()

func test_het_antwoord_is_meteen_goed() -> void:
	var v := _vlak(2, 42)
	v.proef_schrijf("42")
	v.verstrijk(UiSchrijfvlak.SNEL_S - 0.1)
	gelijk(_uit.size(), 0, "eerst even niets: de vinger kan nog terugkomen")
	v.verstrijk(0.2)
	gelijk(_soorten(), "goed", "na een halve tel is het goed")
	gelijk(int(_uit[0]["getal"]), 42, "het getal")
	waar(v.is_dicht(), "het vlak is dicht: het staat er in goud")
	v.proef_schrijf("11")
	v.verstrijk(3.0)
	gelijk(_uit.size(), 1, "op een dicht vlak gebeurt niets meer")
	_af()

func test_een_ander_getal_is_mis_na_het_wachten() -> void:
	var v := _vlak(2, 42)
	v.proef_schrijf("36")
	v.verstrijk(UiSchrijfvlak.OORDEEL_S - 0.2)
	gelijk(_uit.size(), 0, "nog niet: het kind kan nog schrijven")
	v.verstrijk(0.4)
	gelijk(_soorten(), "mis", "na het wachten is het mis")
	gelijk(int(_uit[0]["getal"]), 36, "het vlak zegt wat het las")
	waar(v.is_dicht(), "het laat even zien wat het las")
	v.verstrijk(UiSchrijfvlak.MIS_S + 0.1)
	waar(not v.is_dicht() and v.is_leeg(), "en wist zichzelf: het kind mag opnieuw")
	v.proef_schrijf("42")
	v.verstrijk(1.0)
	gelijk(_soorten(), "mis,goed", "daarna het goede")
	_af()

## 42: after the 4 the child thinks about the 2 — that is no miss, however long.
func test_een_goed_begin_wacht() -> void:
	var v := _vlak(2, 42)
	v.proef_schrijf("4")
	v.verstrijk(12.0)
	gelijk(_uit.size(), 0, "een goed begin wacht zo lang als nodig")
	v.proef_schrijf(" 2")
	v.verstrijk(1.0)
	gelijk(_soorten(), "goed", "met de 2 erbij is het goed")
	_af()
	# the units first (the 2 of 42 in the last box) is a good beginning too
	v = _vlak(2, 42)
	v.proef_schrijf(" 2")
	v.verstrijk(12.0)
	gelijk(_uit.size(), 0, "eerst de eenheden: ook een goed begin")
	_af()

## 540, and the child writes 54: no answer ever came.  Left in the boxes it may still
## be a beginning, so it waits long; in the last boxes it is a number, 54.
func test_een_vergeten_nul_blijft_niet_hangen() -> void:
	var v := _vlak(3, 540)
	v.proef_schrijf("54")
	v.verstrijk(UiSchrijfvlak.NUL_S - 1.0)
	gelijk(_uit.size(), 0, "eerst alle tijd voor de nul")
	v.verstrijk(1.2)
	gelijk(_soorten(), "mis", "dan staat er 54")
	gelijk(int(_uit[0]["getal"]), 54, "en dat las het")
	_af()
	v = _vlak(3, 540)
	v.proef_schrijf(" 54")
	v.verstrijk(UiSchrijfvlak.HALF_S + 0.2)
	gelijk(_soorten(), "mis", "in de laatste twee hokjes is het gewoon 54")
	_af()
	# the nought in time is still right, and a beginning without a nought waits on
	v = _vlak(3, 540)
	v.proef_schrijf("54")
	v.verstrijk(6.0)
	v.proef_schrijf("  0")
	v.verstrijk(1.0)
	gelijk(_soorten(), "goed", "met de nul erbij is het goed")
	_af()
	v = _vlak(3, 543)
	v.proef_schrijf("54")
	v.verstrijk(20.0)
	gelijk(_uit.size(), 0, "54 van 543: dat wacht")
	_af()

## A wrong first digit of a longer answer gets the long wait: the second digit
## may still come, and then the whole number is read.
func test_een_half_getal_krijgt_meer_tijd() -> void:
	var v := _vlak(2, 42)
	v.proef_schrijf("3")
	v.verstrijk(UiSchrijfvlak.OORDEEL_S + 0.5)
	gelijk(_uit.size(), 0, "een cijfer van de twee: nog geen oordeel")
	v.verstrijk(UiSchrijfvlak.HALF_S)
	gelijk(_soorten(), "mis", "na het lange wachten wel")
	gelijk(int(_uit[0]["getal"]), 3, "gelezen als 3")
	_af()

func test_vergevend_voor_wie_het_goede_bedoelt() -> void:
	# a 7 in the tens' box for the answer 7
	var v := _vlak(2, 7)
	v.proef_schrijf("7")
	v.verstrijk(1.0)
	gelijk(_soorten(), "goed", "een 7 in het verkeerde hokje is een 7")
	_af()
	# a nought in front
	v = _vlak(2, 7)
	v.proef_schrijf("07")
	v.verstrijk(UiSchrijfvlak.OORDEEL_S + 0.2)
	gelijk(_soorten(), "goed", "07 is 7")
	_af()
	# 84 at the left of three boxes
	v = _vlak(3, 84)
	v.proef_schrijf("84")
	v.verstrijk(1.0)
	gelijk(_soorten(), "goed", "84 links in drie hokjes is 84")
	_af()
	# mirror writing
	var om := func(c: String, _r: Rect2) -> Array:
		return Schrijver.streken(c).map(func(s: PackedVector2Array) -> PackedVector2Array:
			return Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO) * s)
	v = _vlak(1, 3)
	v.proef_schrijf("3", om)
	v.verstrijk(UiSchrijfvlak.OORDEEL_S + 0.2)
	gelijk(_soorten(), "goed", "een 3 in spiegelschrift is een 3")
	_af()

## But the digits the wrong way round are another number: 24 is not 42.
func test_omgedraaid_is_een_ander_getal() -> void:
	var v := _vlak(2, 42)
	v.proef_schrijf("24")
	v.verstrijk(UiSchrijfvlak.OORDEEL_S + 0.2)
	gelijk(_soorten(), "mis", "24 is geen 42")
	gelijk(int(_uit[0]["getal"]), 24, "gelezen als 24")
	_af()

func test_gekrabbel_is_nooit_een_misser() -> void:
	var v := _vlak(2, 42)
	var krab := func(_c: String, _r: Rect2) -> Array:
		var p := PackedVector2Array()
		for i in 16:
			p.append(Vector2(i * 6.0, 0.0 if i % 2 == 0 else 90.0))
		return [p]
	v.proef_schrijf("4")
	v.proef_schrijf(" x", krab)
	v.verstrijk(UiSchrijfvlak.OORDEEL_S + 0.2)
	gelijk(_soorten(), "onleesbaar", "een hokje dat het niet kan lezen")
	waar(not v.is_dicht(), "het vlak blijft open")
	waar(not v.is_leeg(), "de 4 blijft staan: alleen het ene hokje wist zichzelf")
	v.proef_schrijf(" 2")
	v.verstrijk(1.0)
	gelijk(_soorten(), "onleesbaar,goed", "met een nieuwe 2 is het goed")
	_af()

## `mag` shuts the board (the pause after a miss, the nap): a finger writes
## nothing then.
func test_als_het_niet_mag_schrijft_de_vinger_niets() -> void:
	var v := _vlak(2, 42)
	var open := [false]
	v.mag = func() -> bool: return open[0]
	var r := v.hokje_rect(0)
	_veeg(v, r.get_center() - Vector2(0, 30), r.get_center() + Vector2(0, 30))
	waar(v.is_leeg(), "dicht: er komt geen lijn")
	open[0] = true
	_veeg(v, r.get_center() - Vector2(0, 30), r.get_center() + Vector2(0, 30))
	waar(not v.is_leeg(), "open: de vinger schrijft")
	_af()

func _veeg(v: UiSchrijfvlak, van: Vector2, tot: Vector2) -> void:
	var neer := InputEventMouseButton.new()
	neer.button_index = MOUSE_BUTTON_LEFT
	neer.pressed = true
	neer.position = van
	v._gui_input(neer)
	for i in 8:
		var m := InputEventMouseMotion.new()
		m.position = van.lerp(tot, (i + 1) / 8.0)
		v._gui_input(m)
	var op := InputEventMouseButton.new()
	op.button_index = MOUSE_BUTTON_LEFT
	op.pressed = false
	op.position = tot
	v._gui_input(op)

## A real finger: a "1" is one stroke down, a touch is not a line.
func test_een_echte_vinger() -> void:
	var v := _vlak(2, 11)
	for i in 2:
		var r := v.hokje_rect(i)
		_veeg(v, Vector2(r.get_center().x, r.position.y + r.size.y * 0.2), Vector2(r.get_center().x, r.position.y + r.size.y * 0.8))
	v.verstrijk(1.0)
	gelijk(_soorten(), "goed", "twee streepjes zijn 11")
	_af()
	v = _vlak(2, 11)
	var r0 := v.hokje_rect(0)
	_veeg(v, r0.get_center(), r0.get_center() + Vector2(2, 2))
	waar(v.is_leeg(), "een tik is geen lijn")
	v.verstrijk(5.0)
	gelijk(_uit.size(), 0, "en er komt geen oordeel over")
	_af()

## Wobbly, slanted, in pieces: of sixty two-digit numbers by a child's hand
## nearly all are right at once, and NONE is a miss.
func test_een_kinderhand_wordt_gelezen() -> void:
	var goed := 0
	var mis := 0
	var keer := 0
	for g in [12, 27, 30, 36, 42, 48, 54, 56, 63, 64, 72, 81, 18, 24, 35, 40, 45, 49, 21, 16]:
		for zaad in 3:
			keer += 1
			var v := _vlak(2, g)
			v.proef_schrijf(str(g), _hand(g * 7 + zaad))
			v.verstrijk(UiSchrijfvlak.OORDEEL_S + 0.2)
			if _soorten() == "goed":
				goed += 1
			elif _soorten().contains("mis"):
				mis += 1
			_af()
	waar(goed >= int(keer * 0.9), "van %d getallen %d meteen goed" % [keer, goed])
	waar(mis <= 1, "een goed geschreven getal is (bijna) nooit een misser (%d)" % mis)

## ... and a child's hand that writes ANOTHER number is never right.
func test_een_ander_getal_van_een_kinderhand_is_nooit_goed() -> void:
	var goed := 0
	var keer := 0
	for g in [12, 27, 36, 42, 48, 56, 63, 72, 81, 24]:
		for ander in [g + 1, g - 1, g + 10, int(str(g).reverse()) if str(g)[0] != str(g)[1] else g + 3]:
			keer += 1
			var v := _vlak(2, g)
			v.proef_schrijf(str(ander).lpad(2), _hand(g * 13 + ander))
			v.verstrijk(UiSchrijfvlak.HALF_S + UiSchrijfvlak.OORDEEL_S)
			if _soorten().contains("goed"):
				goed += 1
			_af()
	gelijk(goed, 0, "van %d andere getallen geen enkele goedgekeurd" % keer)
