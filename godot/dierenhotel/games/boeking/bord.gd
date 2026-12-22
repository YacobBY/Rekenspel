class_name BoekingBord
extends Control
## Het grote maandbord van het boekingsbord (gang, 2026-12-11), zolang er
## gespeeld wordt.  Zeven kolommen ma … zo, de datums erin, de naam van de
## maand erboven.  Groep 3/4: de hele maand.  Groep 5: de laatste twee weken
## van de maand en de eerste twee van de volgende (die in een andere kleur, met
## zijn naam bij de 1e), zodat te zien is waar de maand ophoudt.
##
## Vóór het antwoord: alleen het vlaggetje op de aankomstdag, op kaart 1 de
## nachten in de kop (een maantje en het getal: "5", twee weken "7 + 7" — het
## getal van de som staat in de wereld, review golf3).  Groep 5: de volgende
## maand is dan nog een DICHTE bladzijde met zijn naam, zonder vakjes (review
## golf3: anders telde een kind de vakjes vanaf de vlag en hoefde het de lengte
## van de maand nooit te weten); op kaart 2 staat daarop de deur met de
## vertrekdag (die hoort bij de vraag).  Na het goede antwoord pas: de volgende
## maand open, de balk van aankomst tot vertrek en een maantje per nacht TUSSEN
## twee vakjes (`zet_balk(true)`).  Geen knop: een tik gaat erdoorheen.

const KL_PAPIER := Color("#FFF7E4")
const KL_KOP := Color("#E07A5F")
const KL_KOP2 := Color("#5DA9E9")
const KL_VAK := Color("#FFFFFF")
const KL_VAK2 := Color("#E4F1FB")         ## the next month
const KL_INKT := Color("#4A3B33")
const KL_RAND := Color("#7E6255")
const KL_VLAG := Color("#F2C14E")
const KL_BALK := Color(0.36, 0.66, 0.91, 0.55)
const KL_MAAN := Color("#F5D76E")
const KL_DEUR := Color("#8A5A3C")

## Width / height of the board (7 columns; a title, a weekday row and up to six
## weeks).
const VORM := 7.0 / 8.2
const KOP_CEL := 1.75        ## the title and the weekdays over the weeks, in cells, and an edge under them

var meet: Callable = Callable()
## The dates on the board, in order: [{m, d, kol, rij}].
var vakjes: Array = []
var titel := ""
var aankomst := -1            ## index in `vakjes`
var vertrek := -1
var toon_vertrek := false     ## card 2: the leaving day is part of the question
var balk := false
## The payoff (2026-12-17, "levendig"): while the bar grows night by night, how
## many nights it shows now; -1 = the whole stay (as always).
var balk_nachten := -1
## Groep 5 before the right answer: the next month is a closed page.
var dicht := false
## Card 1: the nights beside a moon in the title ("5", "7 + 7"); "" on card 2.
var nachten_label := ""
var rijen := 1
static var _font: Font = null

func _init() -> void:
	name = "BoekingBord"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	resized.connect(queue_redraw)

static func verhouding() -> float:
	return VORM

## The same for the weeks this turn's month really has: on an upright phone no
## empty band under a month of five weeks — there `🔄 Nog een keer` finds its
## place, beside the animal instead of over the dates.
static func verhouding_van(b: Dictionary) -> float:
	return 7.0 / (KOP_CEL + float(rijen_van(b)))

## How many weeks (rows) the board of this turn has.
static func rijen_van(b: Dictionary) -> int:
	var lengte := BoekingBeurt.lengte_van(int(b.get("maand", 1)))
	var groep5 := int(b.get("band", 4)) >= 5
	var van := lengte - 13 if groep5 else 1
	var aantal := 28 if groep5 else lengte
	var kol0 := posmod(int(b.get("eerste", 0)) + van - 1, 7)
	return floori(float(kol0 + aantal - 1) / 7.0) + 1

func inhoud_maat() -> Vector2:
	if meet.is_valid():
		custom_minimum_size = Vector2.ZERO
	var m: Vector2 = meet.call() if meet.is_valid() else custom_minimum_size
	return Vector2(maxf(48.0, m.x), maxf(48.0, m.y))

## The board of a turn's card `kaart` (1 or 2).
func zet(b: Dictionary, kaart := 1) -> void:
	var maand := int(b.get("maand", 1))
	var eerste := int(b.get("eerste", 0))
	var lengte := BoekingBeurt.lengte_van(maand)
	var band := int(b.get("band", 4))
	var van := 1
	var aantal := lengte
	if band >= 5:
		van = lengte - 13
		aantal = 28
	vakjes = []
	var kol0 := posmod(eerste + van - 1, 7)
	var volgende := BoekingBeurt.volgende_maand(maand)
	for i in aantal:
		var d := van + i
		var m := maand
		if d > lengte:
			d -= lengte
			m = volgende
		vakjes.append({"m": m, "d": d, "kol": (kol0 + i) % 7, "rij": floori(float(kol0 + i) / 7.0)})
	rijen = int((vakjes.back() as Dictionary)["rij"]) + 1
	titel = str(BoekingBeurt.MAANDEN[maand - 1])
	if band >= 5:
		titel += " / " + str(BoekingBeurt.MAANDEN[volgende - 1])
	var a := int(b.get("aankomst" if kaart == 1 else "aankomst2", 0))
	var v := int(b.get("vertrek" if kaart == 1 else "vertrek2", 0))
	aankomst = _index(a)
	vertrek = _index(v)
	toon_vertrek = kaart == 2
	balk = false
	dicht = band >= 5
	nachten_label = ""
	if kaart == 1:
		nachten_label = "7 + 7" if str(b.get("soort", "")) == "weken" \
			else str(int(b.get("nachten", 0)))
	queue_redraw()

## After the right answer: the bar and the moons, and the next month opens.
func zet_balk(aan: bool) -> void:
	balk = aan
	if aan:
		dicht = false
	queue_redraw()

func _index(c: int) -> int:
	for i in vakjes.size():
		var vk: Dictionary = vakjes[i]
		if BoekingBeurt.code(int(vk["m"]), int(vk["d"])) == c:
			return i
	return -1

func _vak_rect(i: int) -> Rect2:
	var vk: Dictionary = vakjes[i]
	var cel := size.x / 7.0
	var hoog := minf(cel, (size.y - cel * 1.6) / float(maxi(1, rijen)))
	var top := cel * 1.6
	return Rect2(Vector2(float(vk["kol"]) * cel, top + float(vk["rij"]) * hoog), Vector2(cel, hoog))

func _draw() -> void:
	if size.x < 40.0 or vakjes.is_empty():
		return
	var f := _letter()
	draw_rect(Rect2(Vector2.ZERO, size), KL_PAPIER)
	var cel := size.x / 7.0
	# the title, on card 1 with the nights: a moon and the number
	var kop := Rect2(Vector2.ZERO, Vector2(size.x, cel * 0.85))
	draw_rect(kop, KL_KOP)
	if nachten_label.is_empty():
		_tekst(f, kop, titel, Color.WHITE)
	else:
		_tekst(f, Rect2(kop.position, Vector2(size.x * 0.6, kop.size.y)), titel, Color.WHITE)
		var straal := kop.size.y * 0.3
		var c := Vector2(size.x * 0.6 + straal * 1.4, kop.size.y * 0.5)
		draw_circle(c, straal, KL_MAAN)
		draw_circle(c + Vector2(straal * 0.45, -straal * 0.25), straal * 0.8, KL_KOP)
		var x0 := c.x + straal * 1.1
		_tekst(f, Rect2(Vector2(x0, 0.0), Vector2(maxf(1.0, size.x - x0), kop.size.y)), nachten_label,
			Color.WHITE)
	# the weekdays
	for k in 7:
		_tekst(f, Rect2(Vector2(float(k) * cel, cel * 0.85), Vector2(cel, cel * 0.75)),
			str(BoekingBeurt.DAGEN_KORT[k]), KL_INKT)
	var m0 := int((vakjes[0] as Dictionary)["m"])
	for i in vakjes.size():
		var r := _vak_rect(i).grow(-maxf(1.0, cel * 0.04))
		var vk: Dictionary = vakjes[i]
		if dicht and int(vk["m"]) != m0:
			continue
		var kl := KL_VAK if int(vk["m"]) == m0 else KL_VAK2
		if i == aankomst:
			kl = KL_VLAG
		draw_rect(r, kl)
		var woord := str(vk["d"])
		if int(vk["m"]) != m0 and int(vk["d"]) == 1:
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.25)), KL_KOP2)
		if i == aankomst:
			# the number moves left, a little flag stands in the right corner
			_tekst(f, Rect2(r.position, Vector2(r.size.x * 0.74, r.size.y)), woord, KL_INKT)
			var p := r.position + Vector2(r.size.x * 0.78, r.size.y * 0.1)
			draw_line(p, p + Vector2(0, r.size.y * 0.6), KL_DEUR, maxf(1.0, cel * 0.04))
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(r.size.x * 0.18, r.size.y * 0.09),
				p + Vector2(0, r.size.y * 0.18)]), KL_KOP)
		else:
			_tekst(f, r, woord, KL_INKT)
		if i == vertrek and (toon_vertrek or balk):
			# a door on the leaving day
			var dr := Rect2(r.position + Vector2(r.size.x * 0.7, r.size.y * 0.45),
				Vector2(r.size.x * 0.22, r.size.y * 0.45))
			draw_rect(dr, KL_DEUR)
	if dicht:
		_dichte_maand(f, cel, m0)
	if balk and aankomst >= 0 and vertrek > aankomst:
		var eind := vertrek if balk_nachten < 0 else mini(vertrek, aankomst + balk_nachten)
		for i in range(aankomst, eind + 1):
			var r := _vak_rect(i)
			draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.62), Vector2(r.size.x, r.size.y * 0.16)),
				KL_BALK)
		# a moon per night, on the line between two days
		for i in range(aankomst, eind):
			var r := _vak_rect(i)
			var c := Vector2(r.end.x, r.position.y + r.size.y * 0.3)
			if int((vakjes[i] as Dictionary)["kol"]) == 6:
				c.x = r.end.x - r.size.x * 0.15
			var straal := r.size.x * 0.16
			draw_circle(c, straal, KL_MAAN)
			draw_circle(c + Vector2(straal * 0.45, -straal * 0.25), straal * 0.8, KL_VAK2)
	draw_rect(Rect2(Vector2.ZERO, size), KL_RAND, false, maxf(1.0, cel * 0.05))

## The next month as one closed page: a band per row over its days (no boxes
## to count), its name in the widest band, and on card 2 the door with the
## leaving day beside it.
func _dichte_maand(f: Font, cel: float, m0: int) -> void:
	var rijen_kol := {}
	var m1 := 0
	for vk in vakjes:
		if int(vk["m"]) == m0:
			continue
		m1 = int(vk["m"])
		var rij := int(vk["rij"])
		var k := int(vk["kol"])
		if not rijen_kol.has(rij):
			rijen_kol[rij] = Vector2i(k, k)
		var oud: Vector2i = rijen_kol[rij]
		rijen_kol[rij] = Vector2i(mini(oud.x, k), maxi(oud.y, k))
	if rijen_kol.is_empty():
		return
	var rand := maxf(1.0, cel * 0.04)
	var hoog := minf(cel, (size.y - cel * 1.6) / float(maxi(1, rijen)))
	var breedst := Rect2()
	var eerste := true
	for rij in rijen_kol.keys():
		var kk: Vector2i = rijen_kol[rij]
		var r := Rect2(Vector2(float(kk.x) * cel, cel * 1.6 + float(rij) * hoog),
			Vector2(float(kk.y - kk.x + 1) * cel, hoog)).grow(-rand)
		draw_rect(r, KL_VAK2)
		if eerste:
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.25)), KL_KOP2)
			eerste = false
		if r.size.x > breedst.size.x:
			breedst = r
	var naam := str(BoekingBeurt.MAANDEN[posmod(m1 - 1, 12)])
	if toon_vertrek and vertrek >= 0:
		var links := Rect2(breedst.position, Vector2(breedst.size.x * 0.62, breedst.size.y))
		_tekst(f, links, naam, KL_INKT)
		var vak := Rect2(Vector2(links.end.x, breedst.position.y),
			Vector2(breedst.size.x - links.size.x, breedst.size.y))
		var dr := Rect2(vak.position + Vector2(vak.size.x * 0.08, vak.size.y * 0.2),
			Vector2(vak.size.x * 0.22, vak.size.y * 0.65))
		draw_rect(dr, KL_DEUR)
		_tekst(f, Rect2(Vector2(dr.end.x, vak.position.y), Vector2(vak.end.x - dr.end.x, vak.size.y)),
			str((vakjes[vertrek] as Dictionary)["d"]), KL_INKT)
	else:
		_tekst(f, breedst, naam, KL_INKT)

func _tekst(f: Font, vak: Rect2, t: String, kl: Color) -> void:
	if f == null:
		return
	var fs := 64
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var schaal := minf(vak.size.x * 0.8 / maxf(1.0, w), vak.size.y * 0.6 / float(fs))
	fs = maxi(8, int(floor(float(fs) * schaal)))
	var bw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var y := vak.get_center().y - f.get_height(fs) * 0.5 + f.get_ascent(fs)
	draw_string(f, Vector2(vak.get_center().x - bw * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, kl)

static func _letter() -> Font:
	if _font == null:
		_font = UiThema.laad_font(true)
	return _font
